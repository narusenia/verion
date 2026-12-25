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


#line 29 "shaders/pathtrace.slang"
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
    uint device* guideGrid_0;
};


#line 135 "shaders/include/pt_core.slang"
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 135
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 3365
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 3365
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 3368
        return true;
    }

#line 3369
    uint _S2 = 3U * p_0;

#line 3369
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 3369
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 3371
        return true;
    }

#line 3372
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 3374
    float _S5 = pf_0(33U, kernelContext_1);

#line 3374
    return _S4 > (_S5 * max(mean_0, 0.05000000074505806f));
}


#line 94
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
    uint _S6 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S6].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S6].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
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
    float _S7 = q_0.y * fn_0;

#line 1105
    float _S8 = min(floor(_S7), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S8 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S7 - _S8)) );
}


#line 101
struct Rng_0
{
    uint state_0;
};


#line 104
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S9 = pcg_0(this_0->state_0);

#line 106
    this_0->state_0 = _S9;
    return float(_S9 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1128
    float _S10 = pf_0(2U, kernelContext_2);

#line 1128
    float _S11 = pf_0(105U, kernelContext_2);

#line 1128
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 1130
        float _S12 = pf_0(105U, kernelContext_2);

#line 1130
        pixelAspect_0 = _S12;

#line 1130
    }
    else
    {

#line 1130
        pixelAspect_0 = 1.0f;

#line 1130
    }
    float _S13 = float(fullW_0);

#line 1131
    float _S14 = float(fullH_0);

#line 1131
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 1132
    float _S16 = pf_0(39U, kernelContext_2);

#line 1132
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 1133
    float _S18 = pf_0(40U, kernelContext_2);

#line 1133
    float v_1 = (_S17 + _S18) * _S10;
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
    float _S19 = pf_0(3U, kernelContext_2);

#line 1135
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 1141
        float _S21 = pf_0(104U, kernelContext_2);

#line 1141
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 1142
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 1146
            lens_0 = lens_1;

#line 1146
            dc_0 = _S23;

#line 1142
        }
        else
        {

#line 1150
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 1150
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 1152
            lens_0 = lens_2;

#line 1152
            dc_0 = _S26;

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
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 1163
        float st_0 = _S28 * _S27;

#line 1163
        float _S29 = pf_0(9U, kernelContext_2);

#line 1163
        float _S30 = pf_0(13U, kernelContext_2);

#line 1163
        float _S31 = pf_0(17U, kernelContext_2);

#line 1170
        float3 _S32 = float3(_S29, _S30, _S31);

#line 1170
        float _S33 = pf_0(87U, kernelContext_2);

#line 1170
        float _S34 = pf_0(91U, kernelContext_2);

#line 1170
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 1169
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 1169
        float _S37 = pf_0(10U, kernelContext_2);

#line 1169
        float _S38 = pf_0(14U, kernelContext_2);

#line 1169
        float _S39 = pf_0(18U, kernelContext_2);

#line 1175
        float3 _S40 = float3(_S37, _S38, _S39);

#line 1175
        float _S41 = pf_0(88U, kernelContext_2);

#line 1175
        float _S42 = pf_0(92U, kernelContext_2);

#line 1175
        float _S43 = pf_0(96U, kernelContext_2);

#line 1174
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 1174
        float _S44 = pf_0(11U, kernelContext_2);

#line 1174
        float _S45 = pf_0(15U, kernelContext_2);

#line 1174
        float _S46 = pf_0(19U, kernelContext_2);

#line 1180
        float3 _S47 = float3(_S44, _S45, _S46);

#line 1180
        float _S48 = pf_0(89U, kernelContext_2);

#line 1180
        float _S49 = pf_0(93U, kernelContext_2);

#line 1180
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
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
            uint _S51 = 4U * r_1;

#line 1194
            uint _S52 = 8U + _S51;

#line 1194
            uint _S53 = 9U + _S51;

#line 1194
            uint _S54 = 10U + _S51;

#line 1194
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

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

#line 1215
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 1215
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 1215
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 1215
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 1215
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 1215
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 1085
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


#line 1219 "shaders/include/pt_core.slang"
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

#line 1228
        bool _S56 = ((&q_1)->next());

#line 1228
        if(_S56)
        {
        }
        else
        {

#line 1228
            break;
        }

#line 1228
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1230
    bool _S58 = _S57 == 1U;

#line 1230
    (&h_1)->hit_0 = _S58;

#line 1230
    uint _S59;
    if(_S58)
    {

#line 1231
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 1231
        _S59 = _S60;

#line 1231
    }
    else
    {

#line 1231
        _S59 = 0U;

#line 1231
    }

#line 1231
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 1232
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 1232
        _S59 = _S61;

#line 1232
    }
    else
    {

#line 1232
        _S59 = 0U;

#line 1232
    }

#line 1232
    (&h_1)->prim_0 = _S59;

#line 1232
    float _S62;
    if((&h_1)->hit_0)
    {

#line 1233
        float _S63 = ((&q_1)->get_committed_distance());

#line 1233
        _S62 = _S63;

#line 1233
    }
    else
    {

#line 1233
        _S62 = 0.0f;

#line 1233
    }

#line 1233
    (&h_1)->t_0 = _S62;

#line 1233
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 1234
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1234
        _S64 = _S65;

#line 1234
    }
    else
    {

#line 1234
        _S64 = float2(0.0f) ;

#line 1234
    }

#line 1234
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1255
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 1255
    float _S66 = pf_0(101U, kernelContext_4);

#line 1255
    float _S67 = pf_0(102U, kernelContext_4);

#line 1255
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1259
        _S68 = _S67 <= 0.0f;

#line 1259
    }
    else
    {

#line 1259
        _S68 = false;

#line 1259
    }

#line 1259
    if(_S68)
    {

#line 1259
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 1260
    float _S70 = pf_0(10U, kernelContext_4);

#line 1260
    float _S71 = pf_0(14U, kernelContext_4);

#line 1260
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1262
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1263
        tMin_1 = _S66 / _S73;

#line 1263
    }
    else
    {

#line 1263
        tMin_1 = 0.0f;

#line 1263
    }

#line 1263
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1264
        tMax_1 = _S67 / _S73;

#line 1264
    }
    else
    {

#line 1264
        tMax_1 = 1.00000001504746622e+30f;

#line 1264
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1268
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 1249
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 1249
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 1251
        rayMask_1 = 2U;

#line 1251
    }
    else
    {

#line 1251
        if(cls_1 == 1U)
        {

#line 1251
            rayMask_1 = 4U;

#line 1251
        }
        else
        {

#line 1251
            rayMask_1 = 8U;

#line 1251
        }

#line 1251
    }

#line 1251
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 72
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 64
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1496
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1496
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1884
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1887
    *(kernelContext_6->restir_0+(co_0 + 14U)) = _S76;
    *(kernelContext_6->restir_0+(co_0 + 27U)) = _S76;
    return;
}


#line 137
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_7)
{
    float limit_0 = (as_type<float>((kernelContext_7->params_0[int(83)])));

#line 139
    bool _S77;
    if(depth_0 > 0U)
    {

#line 140
        _S77 = limit_0 > 0.0f;

#line 140
    }
    else
    {

#line 140
        _S77 = false;

#line 140
    }

#line 140
    float3 _S78;

#line 140
    if(_S77)
    {
        float _S79 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S79 > limit_0)
        {

#line 143
            _S78 = c_0 * float3((limit_0 / _S79)) ;

#line 143
        }
        else
        {

#line 143
            _S78 = c_0;

#line 143
        }

#line 140
    }
    else
    {

#line 140
        _S78 = c_0;

#line 140
    }

#line 146
    return _S78;
}


#line 720
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_1)
{
    if(depth_1 == 0U)
    {

#line 723
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 722
    }
    else
    {

#line 724
        if(cls_2 == 0U)
        {

#line 725
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 724
        }
        else
        {

#line 726
            if(cls_2 == 1U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_2, KernelContext_0 thread* kernelContext_8)
{

#line 691
    float3 _S80 = clampIndirect_0(depth_2, c_2, kernelContext_8);


    this_2->total_0 = this_2->total_0 + _S80;
    if(lightingCompiled_0)
    {

#line 696
        Parts_file_0(this_2, depth_2, cls_3, _S80);

#line 695
    }

    return;
}


#line 346
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_9)
{

#line 346
    bool _S81;

    if(any(isnan(rad_0)))
    {

#line 348
        _S81 = true;

#line 348
    }
    else
    {

#line 348
        _S81 = any(isinf(rad_0));

#line 348
    }

#line 348
    if(_S81)
    {

#line 349
        return;
    }

#line 350
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S82 = kernelContext_9->lighting_0+o_0;

#line 351
    *_S82 = *_S82 + rad_0.x;
    float device* _S83 = kernelContext_9->lighting_0+(o_0 + 1U);

#line 352
    *_S83 = *_S83 + rad_0.y;
    float device* _S84 = kernelContext_9->lighting_0+(o_0 + 2U);

#line 353
    *_S84 = *_S84 + rad_0.z;
    return;
}


#line 407
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 400
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_1 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_2);
    return float3(kernelContext_11->envPixels_0[o_1], kernelContext_11->envPixels_0[o_1 + 1U], kernelContext_11->envPixels_0[o_1 + 2U]);
}


#line 313
float lum_0(float3 c_3)
{

#line 313
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 451
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_3;

#line 453
    thread uint j_2;

#line 453
    envCoords_0(d_1, &i_3, &j_2, kernelContext_12);

#line 453
    float3 _S85 = envTexel_0(i_3, j_2, kernelContext_12);

    float _S86 = lum_0(_S85);

#line 455
    float _S87 = pf_0(26U, kernelContext_12);

#line 455
    return _S86 * _S87;
}


#line 426
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    uint w_3 = kernelContext_13->params_0[int(24)];
    uint h_3 = kernelContext_13->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S88 = h_3 - 1U;

#line 433
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S88));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S89 = int(w_3);

#line 438
    int _S90 = i0_0 % _S89;

#line 438
    int _S91 = (_S90 + _S89) % _S89;

#line 438
    uint x0_0 = uint(_S91);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S88)));
    uint _S92 = min(y0_0 + 1U, _S88);

#line 441
    float3 _S93 = envTexel_0(x0_0, y0_0, kernelContext_13);

#line 441
    float3 _S94 = envTexel_0(x1_0, y0_0, kernelContext_13);

#line 441
    float3 _S95 = envTexel_0(x0_0, _S92, kernelContext_13);

#line 441
    float3 _S96 = envTexel_0(x1_0, _S92, kernelContext_13);

#line 446
    float3 _S97 = float3(tx_0) ;

#line 446
    return mix(mix(_S93, _S94, _S97), mix(_S95, _S96, _S97), float3(ty_0) );
}


#line 417
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 419
    thread uint j_3;

#line 419
    envCoords_0(d_3, &i_4, &j_3, kernelContext_14);

#line 419
    float3 _S98 = envTexel_0(i_4, j_3, kernelContext_14);

    return _S98;
}


#line 53 "shaders/include/guiding.slang"
uint guideCellHash_0(int3 c_4, uint thread* tag_0)
{
    uint ux_0 = (as_type<uint>((c_4.x)));
    uint uy_0 = (as_type<uint>((c_4.y)));
    uint uz_0 = (as_type<uint>((c_4.z)));
    uint h_4 = ((ux_0 * 73856093U) ^ (uy_0 * 19349663U)) ^ (uz_0 * 83492791U);

    uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

    uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;
    uint h_7 = h_6 ^ (h_6 >> 16U);
    uint t_1 = ((ux_0 * 2654435761U) ^ (uy_0 * 2246822519U)) ^ (uz_0 * 3266489917U);
    uint t_2 = t_1 ^ (t_1 >> 16U);

#line 65
    uint _S99;
    if(t_2 == 0U)
    {

#line 66
        _S99 = 1U;

#line 66
    }
    else
    {

#line 66
        _S99 = t_2;

#line 66
    }

#line 66
    *tag_0 = _S99;
    return h_7 & 16383U;
}


#line 29
float2 guideEqualAreaSphereToSquare_0(float3 d_4)
{
    float _S100 = d_4.x;

#line 31
    float x_1 = abs(_S100);
    float _S101 = d_4.y;

#line 32
    float y_0 = abs(_S101);
    float _S102 = d_4.z;
    float r_2 = sqrt(max(1.0f - min(abs(_S102), 1.0f), 0.0f));
    float _S103 = max(x_1, y_0);

#line 35
    float b_0;
    if(_S103 == 0.0f)
    {

#line 36
        b_0 = 0.0f;

#line 36
    }
    else
    {

#line 36
        b_0 = min(x_1, y_0) / _S103;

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
    if(_S102 < 0.0f)
    {


        float _S104 = 1.0f - u_1;

#line 46
        u_2 = 1.0f - v_3;

#line 46
        v_4 = _S104;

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
    if(_S100 < 0.0f)
    {

#line 48
        u_2 = - u_2;

#line 48
    }
    if(_S101 < 0.0f)
    {

#line 49
        v_4 = - v_4;

#line 49
    }
    return float2(saturate(0.5f * (u_2 + 1.0f)), saturate(0.5f * (v_4 + 1.0f)));
}


#line 70
uint guideDirBin_0(float3 dir_4)
{
    float2 uv_0 = guideEqualAreaSphereToSquare_0(dir_4);


    return min(uint(uv_0.y * 8.0f), 7U) * 8U + min(uint(uv_0.x * 8.0f), 7U);
}



void guideRecord_0(uint device* grid_0, uint writeHalf_0, float3 p_1, float3 dir_5, float invCellSize_0, float radLum_0)
{

#line 80
    bool _S105;

    if(!(radLum_0 > 9.9999997473787516e-06f))
    {

#line 82
        _S105 = true;

#line 82
    }
    else
    {

#line 82
        _S105 = isinf(radLum_0);

#line 82
    }

#line 82
    if(_S105)
    {

#line 82
        _S105 = true;

#line 82
    }
    else
    {

#line 82
        _S105 = isnan(radLum_0);

#line 82
    }

#line 82
    if(_S105)
    {

#line 83
        return;
    }
    thread uint tag_1;
    uint cell_0 = guideCellHash_0(int3(floor(p_1 * float3(invCellSize_0) )), &tag_1);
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
        _S105 = prevTag_0 != tag_1;

#line 90
    }
    else
    {

#line 90
        _S105 = false;

#line 90
    }

#line 90
    if(_S105)
    {

#line 91
        return;
    }

    uint _S106 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + guideDirBin_0(dir_5)))), clamp(uint(radLum_0 * 128.0f) + 1U, 1U, 32768U), memory_order_relaxed);
    uint _S107 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + 72U))), 1U, memory_order_relaxed);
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
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_15)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 163
float3 vertexPos_0(uint v_5, KernelContext_0 thread* kernelContext_16)
{

#line 163
    uint _S108 = 3U * v_5;

#line 163
    return float3(kernelContext_16->positions_0[_S108], kernelContext_16->positions_0[_S108 + 1U], kernelContext_16->positions_0[_S108 + 2U]);
}


#line 188
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_2)
{
    return float3(dot(xf_1->r0_0.xyz, p_2) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_2) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_2) + xf_1->r2_0.w);
}


#line 482
float3 sampleTexture_0(uint tex_0, float2 uv_1, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_1), level((lod_0)))).xyz;
}


#line 758
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_18)
{
    uint _S109 = instIdx_0 * 16U;

#line 760
    uint mi_0 = kernelContext_18->instances_0[_S109 + 2U] * 48U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 762
    bool _S110;
    if(tex_1 > 0U)
    {

#line 763
        _S110 = op_0 > 0.0f;

#line 763
    }
    else
    {

#line 763
        _S110 = false;

#line 763
    }

#line 763
    float op_1;

#line 763
    if(_S110)
    {
        uint tri_0 = kernelContext_18->instances_0[_S109 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_18->instances_0[_S109];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S111 = tri_0 + 1U;
        uint _S112 = tri_0 + 2U;

#line 769
        float3 _S113 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S111] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S111] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S112] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S112] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 769
        op_1 = op_0 * _S113.x;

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

#line 777
bool occluded_0(float3 o_2, float3 d_5, float tmax_0, KernelContext_0 thread* kernelContext_19)
{

#line 777
    bool _S114;

    if(!alphaCompiled_0)
    {

#line 779
        _S114 = true;

#line 779
    }
    else
    {

#line 779
        _S114 = kernelContext_19->params_0[int(81)] == 0U;

#line 779
    }

#line 779
    if(_S114)
    {
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = o_2;
        (&ray_1)->Direction_0 = d_5;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_19->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 788
            bool _S115 = ((&q_2)->next());

#line 788
            if(_S115)
            {
            }
            else
            {

#line 788
                break;
            }

#line 788
        }
        uint _S116 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 789
        return _S116 == 1U;
    }

#line 789
    uint layer_0 = 0U;

#line 789
    float3 _S117 = o_2;

#line 789
    float _S118 = tmax_0;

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
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S117;
        (&ray_2)->Direction_0 = d_5;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S118;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_19->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 800
            bool _S119 = ((&q_3)->next());

#line 800
            if(_S119)
            {
            }
            else
            {

#line 800
                break;
            }

#line 800
        }
        uint _S120 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 801
        if(_S120 != 1U)
        {

#line 802
            return false;
        }

#line 803
        uint _S121 = ((&q_3)->get_committed_instance_id());

#line 803
        uint _S122 = ((&q_3)->get_committed_primitive_id());

#line 803
        float2 _S123 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 803
        float _S124 = opacityAt_0(_S121, _S122, _S123, kernelContext_19);
        if(_S124 >= 1.0f)
        {

#line 805
            return true;
        }
        uint h_8 = (((((((as_type<uint>((_S117.x))) * 73856093U) ^ ((as_type<uint>((_S117.y))) * 19349663U)) ^ ((as_type<uint>((_S117.z))) * 83492791U)) ^ ((as_type<uint>((d_5.x))) * 2654435761U)) ^ ((as_type<uint>((d_5.y))) * 40503U)) ^ ((as_type<uint>((d_5.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_9 = (h_8 ^ (h_8 >> 16U)) * 2146121005U;

        uint h_10 = (h_9 ^ (h_9 >> 15U)) * 2221713035U;

        if((float((h_10 ^ (h_10 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S124)
        {

#line 814
            return true;
        }

#line 815
        float _S125 = ((&q_3)->get_committed_distance());

#line 815
        float adv_0 = _S125 + 9.9999997473787516e-05f;
        float3 _S126 = _S117 + d_5 * float3(adv_0) ;
        float _S127 = _S118 - adv_0;
        if(_S127 <= 0.0f)
        {

#line 819
            return false;
        }

#line 791
        layer_0 = layer_0 + 1U;

#line 791
        _S117 = _S126;

#line 791
        _S118 = _S127;

#line 791
    }

#line 821
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_3, float3 ng_0, float rayT_0)
{

    return p_3 + ng_0 * float3(max(max(max(abs(p_3.x), abs(p_3.y)), max(abs(p_3.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1497 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1497
    return pixel_4 * 80U + 56U;
}


#line 224
float3 vertexNormal_0(uint v_6, KernelContext_0 thread* kernelContext_20)
{

#line 224
    uint _S128 = 3U * v_6;

#line 224
    return float3(kernelContext_20->vnormals_0[_S128], kernelContext_20->vnormals_0[_S128 + 1U], kernelContext_20->vnormals_0[_S128 + 2U]);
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
    float3 _S129 = xf_2->r1_0.xyz;

#line 198
    float3 _S130 = xf_2->r2_0.xyz;

#line 198
    float3 c0_1 = cross(_S129, _S130);
    float3 _S131 = xf_2->r0_0.xyz;

#line 199
    float s_2;

#line 199
    if((dot(_S131, c0_1)) < 0.0f)
    {

#line 199
        s_2 = -1.0f;

#line 199
    }
    else
    {

#line 199
        s_2 = 1.0f;

#line 199
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_2)  * c0_1;
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S130, _S131);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S131, _S129);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_1)
{
    return float3(dot(nx_1->c0_0, n_1), dot(nx_1->c1_0, n_1), dot(nx_1->c2_0, n_1));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_6, float3 n_2)
{
    float l_0 = dot(n_2, n_2);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S132 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_6, _S132), 0.0f))  * _S132;
}

float3 shadingPointOffset_0(float3 p_4, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S133 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S134 = float3(b1_0) ;

#line 20
    float3 _S135 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S133 * n0_0 + _S134 * n1_0 + _S135 * n2_0, ng_1)) < 0.0f)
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
    return p_4 + _S133 * terminatorLift_0(p_4 - p0_0, float3(s_3)  * n0_0) + _S134 * terminatorLift_0(p_4 - p1_0, float3(s_3)  * n1_0) + _S135 * terminatorLift_0(p_4 - p2_0, float3(s_3)  * n2_0);
}


#line 75 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 327
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_21)
{

#line 327
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 20U + 5888U + 2U * inst_1 + 1U];
}


#line 326
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_22)
{

#line 326
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 20U + 5888U + 2U * inst_2];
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
    float _S136 = 1.0f - abs(x_2) - abs(y_1);

#line 844
    thread float3 n_3 = float3(x_2, y_1, _S136);
    if(_S136 < 0.0f)
    {

#line 845
        float _S137;

        if((n_3.x) >= 0.0f)
        {

#line 847
            _S137 = 1.0f;

#line 847
        }
        else
        {

#line 847
            _S137 = -1.0f;

#line 847
        }

#line 847
        float _S138;

#line 847
        if((n_3.y) >= 0.0f)
        {

#line 847
            _S138 = 1.0f;

#line 847
        }
        else
        {

#line 847
            _S138 = -1.0f;

#line 847
        }
        n_3.xy = (float2(1.0f)  - abs(n_3.yx)) * float2(_S137, _S138);

#line 845
    }

#line 850
    return normalize(n_3);
}


#line 873
float lightTreeImportance_0(uint treeBase_0, uint nodeIdx_0, float3 p_5, float3 n_4, bool isTransmissive_0, KernelContext_0 thread* kernelContext_23)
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

#line 886
        return 0.0f;
    }

#line 886
    float3 _S139 = float3(0.5f) ;


    float r_3 = length(_S139 * (bmax_0 - bmin_0)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S139 * (bmin_0 + bmax_0) - p_5;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S140 = max(dist2_0, r_3 * r_3);



    bool _S141 = dist_0 > r_3;

#line 899
    float cosU_0;

#line 899
    float sinU_0;

#line 899
    if(_S141)
    {
        float _S142 = min(r_3 * invDist_0, 1.0f);

#line 901
        cosU_0 = sqrt(max(0.0f, 1.0f - _S142 * _S142));

#line 901
        sinU_0 = _S142;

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
    bool _S143;

#line 906
    if(!isTransmissive_0)
    {

#line 906
        _S143 = _S141;

#line 906
    }
    else
    {

#line 906
        _S143 = false;

#line 906
    }

#line 906
    float cosIPrime_0;

#line 906
    if(_S143)
    {
        float cosI_0 = clamp(dot(n_4, ddir_0), -1.0f, 1.0f);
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

    if((flags_0 & 1U) == 0U)
    {

#line 919
        _S143 = _S141;

#line 919
    }
    else
    {

#line 919
        _S143 = false;

#line 919
    }

#line 919
    float emitFactor_0;

#line 919
    if(_S143)
    {

        if((flags_0 & 2U) != 0U)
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
            float _S144 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 930
            cosT1_0 = cosT1_1;

#line 930
            sinT1_0 = _S144;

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
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S140;
}


#line 983
float lightTreePdf_0(uint triIdx_0, float3 p_6, float3 n_5, bool isTransmissive_1, KernelContext_0 thread* kernelContext_24)
{
    uint emitterCount_0 = kernelContext_24->params_0[int(23)];
    uint treeNodes_0 = kernelContext_24->params_0[int(111)];

#line 986
    bool _S145;
    if(treeNodes_0 == 0U)
    {

#line 987
        _S145 = true;

#line 987
    }
    else
    {

#line 987
        _S145 = triIdx_0 >= emitterCount_0;

#line 987
    }

#line 987
    if(_S145)
    {

#line 988
        return 0.0f;
    }

#line 989
    uint treeBase_1 = 2U * emitterCount_0;

    uint _S146 = (as_type<uint>((kernelContext_24->emitCdf_0[treeBase_1 + treeNodes_0 * 16U + triIdx_0])));

#line 991
    uint node_0 = 0U;

#line 991
    uint step_0 = 0U;

#line 991
    float pdf_0 = 1.0f;

#line 991
    uint trail_0 = _S146;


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
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_24->emitCdf_0[o_4 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 999
            return pdf_0;
        }

#line 1000
        uint left_0 = (as_type<uint>((kernelContext_24->emitCdf_0[o_4 + 12U])));

#line 1000
        float _S147 = lightTreeImportance_0(treeBase_1, left_0, p_6, n_5, isTransmissive_1, kernelContext_24);

#line 1000
        float _S148 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_6, n_5, isTransmissive_1, kernelContext_24);



        float sum_0 = _S147 + _S148;
        if(sum_0 <= 0.0f)
        {

#line 1006
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_1 = pdf_0 * (_S148 / sum_0);

#line 1011
            node_0 = rightOrLeaf_0;

#line 1011
            pdf_0 = pdf_1;

#line 1009
        }
        else
        {

#line 1016
            float pdf_2 = pdf_0 * (_S147 / sum_0);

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
void basis_0(float3 n_6, float3 thread* t_3, float3 thread* b_1)
{

#line 282
    float3 a_1;

    if((abs(n_6.x)) > 0.89999997615814209f)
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
    float3 _S149 = normalize(cross(n_6, a_1));

#line 285
    *b_1 = _S149;
    *t_3 = cross(_S149, n_6);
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
    float _S150 = eta_0 * cost_0;

#line 275
    float rs_0 = (cosi_0 - _S150) / (cosi_0 + _S150);
    float _S151 = eta_0 * cosi_0;

#line 276
    float rp_0 = (_S151 - cost_0) / (_S151 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 324
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_25)
{

#line 324
    return (as_type<float>((kernelContext_25->lights_0[kernelContext_25->params_0[int(5)] * 20U + i_5])));
}


#line 525
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_26)
{
    float x_3 = saturate(cosO_0) * 31.0f;
    float y_2 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S152 = min(uint(x_3), 30U);
    uint _S153 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S152);
    float fy_1 = y_2 - float(_S153);
    uint _S154 = _S153 * 32U + _S152;

#line 533
    float _S155 = albedoAt_0(_S154, kernelContext_26);

#line 533
    float _S156 = albedoAt_0(_S154 + 1U, kernelContext_26);

#line 533
    float a_2 = mix(_S155, _S156, fx_1);
    uint _S157 = (_S153 + 1U) * 32U + _S152;

#line 534
    float _S158 = albedoAt_0(_S157, kernelContext_26);

#line 534
    float _S159 = albedoAt_0(_S157 + 1U, kernelContext_26);
    return mix(a_2, mix(_S158, _S159, fx_1), fy_1);
}


#line 552
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_1, bool outside_0, KernelContext_0 thread* kernelContext_27)
{
    float x_4 = saturate(cosO_1) * 15.0f;
    float y_3 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_1 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S160 = min(uint(x_4), 14U);
    uint _S161 = min(uint(y_3), 14U);
    uint z0_0 = uint(z_0);
    float _S162 = x_4 - float(_S160);
    float _S163 = y_3 - float(_S161);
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
    uint _S164 = k_0 * 16U * 16U;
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

        uint _S165 = 1280U + (_S164 + ((z0_0 + k_0) * 16U + _S161) * 16U + _S160);

#line 568
        float _S166 = albedoAt_0(_S165, kernelContext_27);

#line 568
        float _S167 = albedoAt_0(_S165 + 1U, kernelContext_27);

#line 568
        float a_3 = mix(_S166, _S167, _S162);
        uint _S168 = _S165 + 16U;

#line 569
        float _S169 = albedoAt_0(_S168, kernelContext_27);

#line 569
        float _S170 = albedoAt_0(_S168 + 1U, kernelContext_27);
        c_5[k_0] = mix(a_3, mix(_S169, _S170, _S162), _S163);

#line 565
        k_0 = k_0 + 1U;

#line 565
    }

#line 572
    return mix(c_5[int(0)], c_5[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_4, KernelContext_0 thread* kernelContext_28)
{
    float x_5 = saturate(cosO_2) * 15.0f;
    float y_4 = saturate(r_4) * 15.0f;
    uint _S171 = min(uint(x_5), 14U);
    uint _S172 = min(uint(y_4), 14U);
    float fx_2 = x_5 - float(_S171);
    float fy_2 = y_4 - float(_S172);
    uint _S173 = 1024U + _S172 * 16U + _S171;

#line 584
    float _S174 = albedoAt_0(_S173, kernelContext_28);

#line 584
    float _S175 = albedoAt_0(_S173 + 1U, kernelContext_28);

#line 584
    float a_4 = mix(_S174, _S175, fx_2);
    uint _S176 = 1024U + (_S172 + 1U) * 16U + _S171;

#line 585
    float _S177 = albedoAt_0(_S176, kernelContext_28);

#line 585
    float _S178 = albedoAt_0(_S176 + 1U, kernelContext_28);
    return mix(a_4, mix(_S177, _S178, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S179 = rgb_0.x;

#line 58
    float _S180 = rgb_0.y;

#line 58
    float _S181 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S179 - 0.014611000195145607f * _S180 + 0.039239998906850815f * _S181, -0.17695799469947815f * _S179 + 1.2392250299453735f * _S180 - 0.0622670017182827f * _S181, 0.048197001218795776f * _S179 - 0.034299999475479126f * _S180 + 0.98610299825668335f * _S181), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S182 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S182;
    float _S183 = n1_1 * cos1_0;

#line 110
    float _S184 = n2_1 * _S182;

#line 110
    *rs_1 = (_S183 - _S184) / max(_S183 + _S184, 9.99999997475242708e-07f);
    float _S185 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S185 - n1_1 * *cos2_0) / max(_S185 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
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
    float _S186 = lam_3 - 442.0f;

#line 22
    float _S187;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S187 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S187 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S186 * _S187;
    float _S188 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S187 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S187 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S188 * _S187;
    float _S189 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S187 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S187 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S189 * _S187;
    float x_6 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S190 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S187 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S187 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S190 * _S187;
    float _S191 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S187 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S187 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S191 * _S187;
    float y_5 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S192 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S187 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S187 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S192 * _S187;
    float _S193 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S187 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S187 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S193 * _S187;

    return float3(x_6, y_5, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S194 = xyz_0.x;

#line 43
    float _S195 = xyz_0.y;

#line 43
    float _S196 = xyz_0.z;



    return float3(3.2404541969299316f * _S194 - 1.5371384620666504f * _S195 - 0.49853140115737915f * _S196, -0.96926599740982056f * _S194 + 1.8760107755661011f * _S195 + 0.041556000709533691f * _S196, 0.055643398314714432f * _S194 - 0.20402589440345764f * _S195 + 1.057225227355957f * _S196) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_2, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_1, float3 albedo_0)
{

#line 177
    float3 _S197 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S197;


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
float3 transformPoint_0(uint base_1, float3 p_7, KernelContext_0 thread* kernelContext_29)
{

#line 212
    InstXform_0 _S198 = loadInstXform_0(base_1, kernelContext_29);

#line 212
    thread InstXform_0 _S199 = _S198;

#line 212
    float3 _S200 = xformPoint_0(&_S199, p_7);

    return _S200;
}


#line 1273
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_30)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_30->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_30->instances_0[inst_3];
    uint _S201 = inst_3 + 4U;

#line 1278
    float3 _S202 = vertexPos_0(kernelContext_30->indices_0[tri_1] + vo_1, kernelContext_30);

#line 1278
    float3 _S203 = transformPoint_0(_S201, _S202, kernelContext_30);

#line 1278
    float3 _S204 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 1U] + vo_1, kernelContext_30);

#line 1278
    float3 _S205 = transformPoint_0(_S201, _S204, kernelContext_30);

#line 1278
    float3 _S206 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 2U] + vo_1, kernelContext_30);

#line 1278
    float3 _S207 = transformPoint_0(_S201, _S206, kernelContext_30);


    float3 c_6 = cross(_S205 - _S203, _S207 - _S203);
    float l2_0 = dot(c_6, c_6);

#line 1282
    float3 _S208;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1283
        _S208 = c_6 * float3(rsqrt(l2_0)) ;

#line 1283
    }
    else
    {

#line 1283
        _S208 = float3(0.0f, 1.0f, 0.0f);

#line 1283
    }

#line 1283
    return _S208;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_31)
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
        float rem_0 = tMax_2 - walked_0;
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
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_4;
        (&q_4)->reset({ (r_6.Origin_0), (r_6.Direction_0), (r_6.TMin_0), (r_6.TMax_0) }, (kernelContext_31->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1317
            bool _S209 = ((&q_4)->next());

#line 1317
            if(_S209)
            {
            }
            else
            {

#line 1317
                break;
            }

#line 1317
        }
        uint _S210 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 1318
        if(_S210 != 1U)
        {

#line 1319
            return false;
        }

#line 1320
        float dt_0 = ((&q_4)->get_committed_distance());
        uint _S211 = ((&q_4)->get_committed_instance_id());

#line 1321
        if(_S211 == targetInst_0)
        {
            uint prim_2 = ((&q_4)->get_committed_primitive_id());

#line 1323
            float3 _S212 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_31);

            if((dot(rd_0, _S212)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S212;
                *exitPrim_0 = prim_2;
                float2 _S213 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 1330
                *exitBary_0 = _S213;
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
float3 transformNormal_0(uint base_2, float3 n_7, KernelContext_0 thread* kernelContext_32)
{

#line 219
    InstXform_0 _S214 = loadInstXform_0(base_2, kernelContext_32);

#line 219
    thread InstXform_0 _S215 = _S214;

#line 219
    NormalXform_0 _S216 = makeNormalXform_0(&_S215);

#line 219
    thread NormalXform_0 _S217 = _S216;

#line 219
    float3 _S218 = xformNormal_0(&_S217, n_7);

    return _S218;
}


#line 1341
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

#line 1351
    float3 _S219 = vertexNormal_0(i0_1, kernelContext_33);
    float3 _S220 = float3(b0_0)  * _S219;

#line 1352
    float3 _S221 = vertexNormal_0(i1_0, kernelContext_33);

#line 1352
    float3 _S222 = _S220 + float3(b1_1)  * _S221;

#line 1352
    float3 _S223 = vertexNormal_0(i2_0, kernelContext_33);

#line 1352
    float3 nsObj_0 = _S222 + float3(b2_1)  * _S223;

#line 1352
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1354
        float3 _S224 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_33);

        float3 ns_1 = normalize(_S224);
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
    uint mi_1 = kernelContext_33->instances_0[inst_4 + 2U] * 48U;
    uint texNm_0 = uint(kernelContext_33->materials_0[mi_1 + 13U]);

#line 1361
    bool _S225;
    if(texNm_0 > 0U)
    {

#line 1362
        _S225 = bumpWeight_0 > 0.0099999997764825821f;

#line 1362
    }
    else
    {

#line 1362
        _S225 = false;

#line 1362
    }

#line 1362
    if(_S225)
    {
        uint _S226 = inst_4 + 4U;

#line 1364
        float3 _S227 = vertexPos_0(i0_1, kernelContext_33);

#line 1364
        float3 _S228 = transformPoint_0(_S226, _S227, kernelContext_33);

#line 1364
        float3 _S229 = vertexPos_0(i1_0, kernelContext_33);

#line 1364
        float3 _S230 = transformPoint_0(_S226, _S229, kernelContext_33);

#line 1364
        float3 _S231 = vertexPos_0(i2_0, kernelContext_33);

#line 1364
        float3 _S232 = transformPoint_0(_S226, _S231, kernelContext_33);


        float3 e1_0 = _S230 - _S228;
        float3 e2_0 = _S232 - _S228;
        uint _S233 = 8U * i0_1;

#line 1369
        float2 uv0_1 = float2(kernelContext_33->uvs_0[_S233], kernelContext_33->uvs_0[_S233 + 1U]);
        uint _S234 = 8U * i1_0;
        uint _S235 = 8U * i2_0;
        float2 _S236 = float2(kernelContext_33->uvs_0[_S234], kernelContext_33->uvs_0[_S234 + 1U]) - uv0_1;

#line 1372
        float2 _S237 = float2(kernelContext_33->uvs_0[_S235], kernelContext_33->uvs_0[_S235 + 1U]) - uv0_1;

#line 1372
        float2 uv_2 = uv0_1 + float2(b1_1)  * _S236 + float2(b2_1)  * _S237;


        float _S238 = _S236.x;

#line 1375
        float _S239 = _S237.y;

#line 1375
        float _S240 = _S237.x;

#line 1375
        float _S241 = _S236.y;

#line 1375
        float det_0 = _S238 * _S239 - _S240 * _S241;

#line 1375
        float3 _S242 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S239)  - e2_0 * float3(_S241) ) / _S242;
        float3 dPdv_0 = (e2_0 * float3(_S238)  - e1_0 * float3(_S240) ) / _S242;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1379
            _S225 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1379
        }
        else
        {

#line 1379
            _S225 = false;

#line 1379
        }

#line 1379
        if(_S225)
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
            float3 _S243 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_33);

            float3 nt_0 = _S243 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_33->materials_0[mi_1 + 14U] * bumpWeight_0;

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



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_34)
{

#line 1410
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S244 = float3(1.0f) ;

#line 1413
    *rwThr_0 = _S244;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1414
    float3 _S245 = float3(1.0f) ;

    float3 sssAlpha_0 = _S245 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S246 = float3(9.9999997473787516e-05f) ;
    float3 _S247 = _S245 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S244 - sssAlpha_0), _S246)), float3(0.18000000715255737f) , _S244), _S246);


    float _S248 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S249 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S250 = - ngIn_0;

#line 1427
    thread float3 tIn_0;

#line 1427
    thread float3 bIn_0;
    basis_0(_S250, &tIn_0, &bIn_0);
    float _S251 = Rng_next_0(rng_2);

#line 1429
    float _S252 = Rng_next_0(rng_2);

#line 1429
    float3 dLoc_0 = cosineLocal_0(_S251, _S252);

#line 1429
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S250);

#line 1429
    uint step_1 = 0U;

#line 1429
    float3 pos_0 = _S249;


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
        float3 _S253 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S253.x + _S253.y + _S253.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1437
            return false;
        }

#line 1438
        float3 cpdf_0 = _S253 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S254 = cpdf_0.x;

#line 1440
        uint ch_0;

#line 1440
        if(uc_0 < _S254)
        {

#line 1440
            ch_0 = 0U;

#line 1440
        }
        else
        {

#line 1440
            if(uc_0 < (_S254 + cpdf_0.y))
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

        float _S255 = Rng_next_0(rng_2);

#line 1442
        float tStep_0 = - log(max(1.0f - _S255, 9.99999997475242708e-07f)) / _S247[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1447
        bool _S256 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_34);
        if(_S256)
        {
            float3 tr_0 = exp(- _S247 * float3(tHit_1) );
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
            float3 _S257 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S248, kernelContext_34);
            *nExitShade_0 = _S257;
            return true;
        }

#line 1458
        float3 _S258 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S258;
        float3 tr_1 = exp(- _S247 * _S258);
        float pdfScat_0 = dot(cpdf_0, _S247 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1465
            return false;
        }

#line 1466
        *rwThr_0 = *rwThr_0 * (_S247 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S259 = Rng_next_0(rng_2);

#line 1469
        float cosT_0 = 1.0f - 2.0f * _S259;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S260 = Rng_next_0(rng_2);

#line 1471
        float phi_3 = 6.2831854820251465f * _S260;
        float3 _S261 = float3(sinT_0 * cos(phi_3), sinT_0 * sin(phi_3), cosT_0);


        if(step_1 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S262 = Rng_next_0(rng_2);

#line 1478
            if(_S262 > pr_0)
            {

#line 1479
                return false;
            }

#line 1480
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1475
        }

#line 1432
        uint _S263 = step_1 + 1U;

#line 1432
        rd_1 = _S261;

#line 1432
        step_1 = _S263;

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
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_35)
{
    uint w_4 = kernelContext_35->params_0[int(0)];
    uint _S264 = pixel_5 / w_4;

#line 158
    uint _S265 = _S264 * 32U / kernelContext_35->params_0[int(1)];

#line 158
    uint _S266 = _S265 * 32U;

#line 158
    uint _S267 = pixel_5 % w_4;

#line 158
    uint _S268 = _S267 * 32U / w_4;

#line 158
    uint tile_0 = _S266 + _S268;
    return ((kernelContext_35->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1499
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1499
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1769
void restirGbuffer_0(uint pixel_6, float3 p_8, float3 n_8, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_36)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_36->params_0[int(6)] & 1U);
    *(kernelContext_36->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_36->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_36->restir_0+(co_1 + 8U)) = p_8.x;
    *(kernelContext_36->restir_0+(co_1 + 9U)) = p_8.y;
    *(kernelContext_36->restir_0+(co_1 + 10U)) = p_8.z;
    *(kernelContext_36->restir_0+(co_1 + 11U)) = n_8.x;
    *(kernelContext_36->restir_0+(co_1 + 12U)) = n_8.y;
    *(kernelContext_36->restir_0+(co_1 + 13U)) = n_8.z;
    *(kernelContext_36->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_36->restir_0+(co_1 + 15U)) = pHitT_0;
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
    float _S269 = Rng_next_0(rng_3);

#line 1530
    float angle_0 = _S269 * 6.2831854820251465f;
    float _S270 = Rng_next_0(rng_3);

#line 1531
    float rad_1 = sqrt(_S270) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1533
    bool _S271;
    if((*dx_0) != int(0))
    {

#line 1534
        _S271 = true;

#line 1534
    }
    else
    {

#line 1534
        _S271 = (*dy_0) != int(0);

#line 1534
    }

#line 1534
    return _S271;
}


#line 1502
bool restirCompatible_0(uint ro_1, float3 p_9, float3 n_9, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_37)
{
    if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1505
        return false;
    }
    if((dot(float3(*(kernelContext_37->restir_0+(ro_1 + 11U)), *(kernelContext_37->restir_0+(ro_1 + 12U)), *(kernelContext_37->restir_0+(ro_1 + 13U))), n_9)) < 0.89999997615814209f)
    {

#line 1508
        return false;
    }

#line 1509
    if((abs(*(kernelContext_37->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1510
        return false;
    }

#line 1511
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_37->restir_0+(ro_1 + 15U));

#line 1513
        bool _S272;

        if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1515
            _S272 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1515
        }
        else
        {

#line 1515
            _S272 = false;

#line 1515
        }

#line 1514
        return _S272;
    }


    return (length(float3(*(kernelContext_37->restir_0+(ro_1 + 8U)), *(kernelContext_37->restir_0+(ro_1 + 9U)), *(kernelContext_37->restir_0+(ro_1 + 10U))) - p_9)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 253
float DAniso_0(float3 h_11, float ax_0, float ay_0)
{
    float hx_0 = h_11.x / ax_0;
    float hy_0 = h_11.y / ay_0;
    float _S273 = h_11.z;

#line 257
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S273 * _S273;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 240
float G1Aniso_0(float3 v_7, float ax_1, float ay_1)
{
    float _S274 = max(abs(v_7.z), 9.9999997473787516e-06f);
    float _S275 = v_7.x;

#line 243
    float _S276 = v_7.y;

#line 243
    return 2.0f * _S274 / (_S274 + sqrt(ax_1 * ax_1 * _S275 * _S275 + ay_1 * ay_1 * _S276 * _S276 + _S274 * _S274));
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
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_38)
{
    if(kernelContext_38->params_0[int(29)] == 0U)
    {

#line 545
        return float3(1.0f) ;
    }

#line 545
    float3 _S277 = s_4->albedo_2;

#line 545
    float _S278 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_38);

    return float3(1.0f)  + _S277 * float3((1.0f / max(_S278, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_39)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S279 = max(dot(woL_0, hh_0), 0.0f);

#line 604
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 607
        core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / (4.0f * woL_0.z);

#line 607
    }
    else
    {

#line 608
        float _S280 = woL_0.z;

#line 608
        core_0 = D_0(hh_0.z, s_5->alpha_5) * G1_0(_S280, s_5->alpha_5) * G1_0(wiL_0.z, s_5->alpha_5) / (4.0f * _S280);

#line 607
    }

#line 607
    float t_4;

    if(transmissionCompiled_0)
    {

#line 609
        t_4 = s_5->transmission_1;

#line 609
    }
    else
    {

#line 609
        t_4 = 0.0f;

#line 609
    }

#line 609
    float3 _S281 = s_5->albedo_2;
    float3 fMetal_0 = schlick_0(s_5->albedo_2, _S279);

#line 610
    float _S282 = s_5->ior_2;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S279, s_5->ior_2)) ;

#line 611
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 612
        fDielTrans_0 = float3(fresnelDielectric_0(_S279, s_5->eta_2)) ;

#line 612
    }
    else
    {

#line 612
        fDielTrans_0 = fDielOpaque_0;

#line 612
    }

#line 612
    bool _S283;
    if(layeredBsdfCompiled_0)
    {

#line 613
        _S283 = (s_5->iridescence_0) > 0.0f;

#line 613
    }
    else
    {

#line 613
        _S283 = false;

#line 613
    }

#line 613
    float3 fMetal_1;

#line 613
    float3 fDielOpaque_1;

#line 613
    if(_S283)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S279, s_5->iridescenceIor_0, s_5->iridescenceThickness_0, _S282, s_5->metallic_2, _S281);
        float3 _S284 = float3(s_5->iridescence_0) ;
        float3 _S285 = mix(fDielOpaque_0, fIrid_0, _S284);
        float3 _S286 = mix(fDielTrans_0, fIrid_0, _S284);

#line 618
        fMetal_1 = mix(fMetal_0, fIrid_0, _S284);

#line 618
        fDielTrans_0 = _S286;

#line 618
        fDielOpaque_1 = _S285;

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
    float _S287 = s_5->metallic_2;
    float3 _S288 = float3(s_5->metallic_2)  * fMetal_1;

#line 621
    float _S289 = woL_0.z;

#line 621
    float3 _S290 = multiscatterFactor_0(s_5, _S289, kernelContext_39);
    float _S291 = 1.0f - _S287;

#line 622
    float _S292 = 1.0f - t_4;

#line 621
    (&l_1)->specular_1 = _S288 * _S290 * float3(core_0)  + float3(_S291)  * (float3(t_4)  * fDielTrans_0 * float3(s_5->tComp_0)  + float3(_S292)  * fDielOpaque_1) * float3(core_0) ;

    float _S293 = wiL_0.z;

#line 623
    (&l_1)->diffuse_0 = float3((_S291 * _S292 * (1.0f - s_5->fSelEval_0)))  * _S281 * float3((_S293 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 625
        _S283 = (s_5->sheenP_0) > 0.0f;

#line 625
    }
    else
    {

#line 625
        _S283 = false;

#line 625
    }

#line 625
    if(_S283)
    {

#line 625
        float3 _S294 = float3((1.0f - s_5->sheenP_0)) ;

        (&l_1)->specular_1 = _S294 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S289, _S293, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S294;

#line 625
    }

#line 630
    if(layeredBsdfCompiled_0)
    {

#line 630
        _S283 = (s_5->coat_0) > 0.0f;

#line 630
    }
    else
    {

#line 630
        _S283 = false;

#line 630
    }

#line 630
    if(_S283)
    {

#line 630
        float3 _S295 = float3((1.0f - s_5->coatAtten_0)) ;



        (&l_1)->specular_1 = _S295 * (&l_1)->specular_1 + float3((s_5->coat_0 * fresnelDielectric_0(_S279, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S289, s_5->coatAlpha_0) * G1_0(_S293, s_5->coatAlpha_0) / (4.0f * _S289)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S295;

#line 630
    }

#line 637
    return l_1;
}


#line 673
float3 evalReflective_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_40)
{

#line 673
    Lobes_0 _S296 = evalLobes_0(s_6, woL_1, wiL_1, kernelContext_40);


    return _S296.specular_1 + _S296.diffuse_0;
}


#line 1788
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_10, float3 n_10, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_41)
{
    uint w_5 = kernelContext_41->params_0[int(0)];
    uint _S297 = kernelContext_41->params_0[int(6)] & 1U;
    float _S298 = float(max(kernelContext_41->params_0[int(38)], 1U));



    float3 _S299 = float3(0.0f) ;

#line 1796
    bool hasHistory_0;



    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1800
        hasHistory_0 = true;

#line 1800
    }
    else
    {

#line 1800
        hasHistory_0 = kernelContext_41->params_0[int(99)] != 0U;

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

        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1803
            crossFrame_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1803
        }
        else
        {

#line 1803
            crossFrame_0 = false;

#line 1803
        }
        uint _S300 = pixel_7 % w_5;

#line 1804
        int nx_2 = int(_S300);
        uint _S301 = pixel_7 / w_5;

#line 1805
        int ny_0 = int(_S301);

#line 1805
        uint _S302;

        if(crossFrame_0)
        {

#line 1807
            _S302 = 0U;

#line 1807
        }
        else
        {

#line 1807
            _S302 = kernelContext_41->params_0[int(85)];

#line 1807
        }
        int _S303 = int(kernelContext_41->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1811
        pSel_0 = 0.0f;

#line 1811
        cSel_0 = _S299;

#line 1811
        xSel_0 = _S299;

#line 1811
        nSel_0 = _S299;

#line 1811
        lSel_0 = _S299;

#line 1811
        k_2 = 0U;

#line 1811
        mTotal_0 = 0.0f;

#line 1811
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1812
            if(k_2 < (1U + _S302))
            {
            }
            else
            {

#line 1812
                break;
            }

#line 1812
            bool _S304;

#line 1812
            bool _S305;

#line 1812
            int ny_1;

#line 1812
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1818
                thread int dy_1;
                bool _S306 = sampleDiskOffset_0(_S303, &nrng_0, &dx_1, &dy_1);

#line 1819
                if(!_S306)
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
                    _S304 = true;

#line 1823
                }
                else
                {

#line 1823
                    _S304 = nx_4 >= int(w_5);

#line 1823
                }

#line 1823
                if(_S304)
                {

#line 1823
                    _S305 = true;

#line 1823
                }
                else
                {

#line 1823
                    _S305 = ny_2 >= int(kernelContext_41->params_0[int(1)]);

#line 1823
                }

#line 1823
                if(_S305)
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
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_3), _S297 ^ 1U);

#line 1826
            float _S307 = surf_0->alpha_5;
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
            bool _S308 = restirCompatible_0(ro_2, p_10, n_10, pHitT_2, _S307, objMat_2, hasHistory_0, kernelContext_41);

#line 1827
            if(!_S308)
            {

#line 1828
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1829
            float _S309 = min(*(kernelContext_41->restir_0+(ro_2 + 26U)), _S298);
            if(_S309 <= 0.0f)
            {

#line 1831
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1832
            float mTotal_1 = mTotal_0 + _S309;
            if((as_type<uint>((*(kernelContext_41->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1833
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1835
            float3 pq_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 8U)), *(kernelContext_41->restir_0+(ro_2 + 9U)), *(kernelContext_41->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 16U)), *(kernelContext_41->restir_0+(ro_2 + 17U)), *(kernelContext_41->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_41->restir_0+(ro_2 + 19U)), *(kernelContext_41->restir_0+(ro_2 + 20U)), *(kernelContext_41->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_41->restir_0+(ro_2 + 22U)), *(kernelContext_41->restir_0+(ro_2 + 23U)), *(kernelContext_41->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_10;
            float dR_0 = length(toX_0);
            float3 wi_0 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_10, wi_0);
            float cosR_0 = abs(dot(n2_2, wi_0));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1846
                _S304 = true;

#line 1846
            }
            else
            {

#line 1846
                _S304 = dR_0 < 0.0010000000474974513f;

#line 1846
            }

#line 1846
            if(_S304)
            {

#line 1846
                _S305 = true;

#line 1846
            }
            else
            {

#line 1846
                _S305 = dQ_0 < 0.0010000000474974513f;

#line 1846
            }

#line 1846
            bool _S310;

#line 1846
            if(_S305)
            {

#line 1846
                _S310 = true;

#line 1846
            }
            else
            {

#line 1846
                _S310 = cosR_0 < 0.05000000074505806f;

#line 1846
            }

#line 1846
            bool _S311;

#line 1846
            if(_S310)
            {

#line 1846
                _S311 = true;

#line 1846
            }
            else
            {

#line 1846
                _S311 = cosQ_0 < 0.05000000074505806f;

#line 1846
            }

#line 1846
            if(_S311)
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
            bool _S312;
            if(jac_0 > 5.0f)
            {

#line 1849
                _S312 = true;

#line 1849
            }
            else
            {

#line 1849
                _S312 = jac_0 < 0.20000000298023224f;

#line 1849
            }

#line 1849
            if(_S312)
            {

#line 1849
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1812
            float3 _S313 = evalReflective_0(surf_0, woL_2, float3(dot(wi_0, T_0), dot(wi_0, B_0), cosT_2), kernelContext_41);

#line 1851
            float3 c_8 = _S313 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1852
            bool _S314;
            if(phat_0 <= 0.0f)
            {

#line 1853
                _S314 = true;

#line 1853
            }
            else
            {

#line 1853
                _S314 = !isfinite(phat_0);

#line 1853
            }

#line 1853
            bool _S315;

#line 1853
            if(_S314)
            {

#line 1853
                _S315 = true;

#line 1853
            }
            else
            {

#line 1853
                bool _S316 = occluded_0(p_10, wi_0, dR_0 * 0.99900001287460327f, kernelContext_41);

#line 1853
                _S315 = _S316;

#line 1853
            }

#line 1853
            if(_S315)
            {

#line 1853
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1855
            float wgt_0 = phat_0 * *(kernelContext_41->restir_0+(ro_2 + 25U)) * _S309 * jac_0;

#line 1855
            bool _S317;
            if(!isfinite(wgt_0))
            {

#line 1856
                _S317 = true;

#line 1856
            }
            else
            {

#line 1856
                _S317 = wgt_0 <= 0.0f;

#line 1856
            }

#line 1856
            if(_S317)
            {

#line 1856
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1858
            float wsum_1 = wsum_0 + wgt_0;
            float _S318 = Rng_next_0(rng_4);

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
            if((_S318 * wsum_1) < wgt_0)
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
        cSel_0 = _S299;

#line 1801
        xSel_0 = _S299;

#line 1801
        nSel_0 = _S299;

#line 1801
        lSel_0 = _S299;

#line 1801
        wsum_0 = 0.0f;

#line 1801
        mTotal_0 = 0.0f;

#line 1801
    }

#line 1869
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_41->restir_0+so_0) = wsum_0;
    *(kernelContext_41->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_41->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_41->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1873
        k_2 = k_2 + 1U;

#line 1873
    }

#line 1880
    *(kernelContext_41->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 99 "shaders/include/guiding.slang"
bool guideLookup_0(uint device* grid_1, uint readHalf_0, float3 p_11, float invCellSize_1, uint thread* cellBase_1, float thread* totalW_0)
{

    thread uint tag_2;
    uint cell_1 = guideCellHash_0(int3(floor(p_11 * float3(invCellSize_1) )), &tag_2);
    *cellBase_1 = readHalf_0 * 1245184U + cell_1 * 76U;
    *totalW_0 = 0.0f;
    if((*(grid_1+(*cellBase_1 + 73U))) != tag_2)
    {

#line 107
        return false;
    }

#line 108
    float _S319 = (as_type<float>((*(grid_1+(*cellBase_1 + 72U)))));

#line 108
    *totalW_0 = _S319;
    return _S319 > 0.0f;
}


#line 826 "shaders/include/pt_core.slang"
uint packOct16_0(float3 n_11)
{
    float _S320 = n_11.z;
    float2 p_12 = n_11.xy * float2((1.0f / max(abs(n_11.x) + abs(n_11.y) + abs(_S320), 9.99999993922529029e-09f))) ;

#line 829
    float2 p_13;
    if(_S320 < 0.0f)
    {

#line 830
        float _S321;

        if((p_12.x) >= 0.0f)
        {

#line 832
            _S321 = 1.0f;

#line 832
        }
        else
        {

#line 832
            _S321 = -1.0f;

#line 832
        }

#line 832
        float _S322;

#line 832
        if((p_12.y) >= 0.0f)
        {

#line 832
            _S322 = 1.0f;

#line 832
        }
        else
        {

#line 832
            _S322 = -1.0f;

#line 832
        }

#line 832
        p_13 = (float2(1.0f)  - abs(p_12.yx)) * float2(_S321, _S322);

#line 830
    }
    else
    {

#line 830
        p_13 = p_12;

#line 830
    }

#line 837
    return (uint(int(round(clamp(p_13.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_13.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 942
bool lightTreeSample_0(uint treeBase_2, float3 p_14, float3 n_12, bool isTransmissive_2, float u_5, uint thread* taggedId_0, float thread* pdf_3, KernelContext_0 thread* kernelContext_42)
{

    *pdf_3 = 1.0f;
    *taggedId_0 = 0U;

#line 946
    uint node_1 = 0U;

#line 946
    float _S323 = u_5;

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
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 951
            float _S324 = lightTreeImportance_0(treeBase_2, node_1, p_14, n_12, isTransmissive_2, kernelContext_42);


            if(_S324 <= 0.0f)
            {

#line 955
                return false;
            }

#line 956
            *taggedId_0 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 12U])));
            return true;
        }
        uint left_1 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 12U])));

#line 959
        float _S325 = lightTreeImportance_0(treeBase_2, left_1, p_14, n_12, isTransmissive_2, kernelContext_42);

#line 959
        float _S326 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_14, n_12, isTransmissive_2, kernelContext_42);



        float sum_1 = _S325 + _S326;
        if(sum_1 <= 0.0f)
        {

#line 965
            return false;
        }

#line 966
        float pl_0 = _S325 / sum_1;
        if(_S323 < pl_0)
        {
            float _S327 = min(_S323 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * pl_0;

#line 970
            node_1 = left_1;

#line 970
            _S323 = _S327;

#line 967
        }
        else
        {

#line 975
            float _S328 = 1.0f - pl_0;

#line 975
            float _S329 = min((_S323 - pl_0) / max(_S328, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * _S328;

#line 976
            node_1 = rightOrLeaf_1;

#line 976
            _S323 = _S329;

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
float iesFactor_0(uint po_0, float3 d_9, KernelContext_0 thread* kernelContext_43)
{
    float _S330 = dot(d_9, float3((as_type<float>((kernelContext_43->lights_0[po_0]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 2U])))));
    float _S331 = dot(d_9, float3((as_type<float>((kernelContext_43->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_9, float3((as_type<float>((kernelContext_43->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 363
    float ph_0;
    if((abs(_S330) + abs(_S331)) > 1.00000001168609742e-07f)
    {

#line 364
        ph_0 = degrees_0(atan2(_S331, _S330));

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

    uint _S332 = min(uint(th_0), 179U);
    uint _S333 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S332);

    uint t_5 = po_0 + 9U;
    uint _S334 = t_5 + _S333 * 181U + _S332;
    uint _S335 = t_5 + (_S333 + 1U) * 181U + _S332;
    return mix(mix((as_type<float>((kernelContext_43->lights_0[_S334]))), (as_type<float>((kernelContext_43->lights_0[_S334 + 1U]))), ft_0), mix((as_type<float>((kernelContext_43->lights_0[_S335]))), (as_type<float>((kernelContext_43->lights_0[_S335 + 1U]))), ft_0), ph_0 - float(_S333));
}


#line 642
float3 evalTransmissive_0(const Surface_0 thread* s_7, float3 woL_3, float3 wiL_2)
{

#line 642
    bool _S336;

    if(!transmissionCompiled_0)
    {

#line 644
        _S336 = true;

#line 644
    }
    else
    {

#line 644
        _S336 = (s_7->transmission_1) <= 0.0f;

#line 644
    }

#line 644
    if(_S336)
    {

#line 644
        _S336 = true;

#line 644
    }
    else
    {

#line 644
        _S336 = (s_7->metallic_2) >= 1.0f;

#line 644
    }

#line 644
    if(_S336)
    {

#line 644
        _S336 = true;

#line 644
    }
    else
    {

#line 644
        _S336 = (s_7->alpha_5) < 0.0020000000949949026f;

#line 644
    }

#line 644
    if(_S336)
    {

#line 644
        _S336 = true;

#line 644
    }
    else
    {

#line 644
        _S336 = (wiL_2.z) >= 0.0f;

#line 644
    }

#line 644
    if(_S336)
    {

#line 645
        return float3(0.0f) ;
    }

#line 645
    float _S337 = s_7->eta_2;
    if((abs(s_7->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 647
        return float3(0.0f) ;
    }

#line 648
    float3 ht_0 = - (woL_3 + float3(_S337)  * wiL_2);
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
        _S336 = true;

#line 657
    }
    else
    {

#line 657
        _S336 = lh_0 >= 0.0f;

#line 657
    }

#line 657
    if(_S336)
    {

#line 658
        return float3(0.0f) ;
    }

#line 659
    float denom_0 = vh_0 + _S337 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 662
        return float3(0.0f) ;
    }

#line 663
    float F_0 = fresnelDielectric_0(vh_0, _S337);

#line 663
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 665
        dg_1 = DAniso_0(ht_2, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_3, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_2, s_7->alphaX_0, s_7->alphaY_0);

#line 665
    }
    else
    {

#line 665
        dg_1 = D_0(ht_2.z, s_7->alpha_5) * G1_0(woL_3.z, s_7->alpha_5) * G1_0(abs(wiL_2.z), s_7->alpha_5);

#line 665
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S338 = (1.0f - s_7->metallic_2) * s_7->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 669
        dg_1 = (1.0f - s_7->sheenP_0) * (1.0f - s_7->coatAtten_0);

#line 669
    }
    else
    {

#line 669
        dg_1 = 1.0f;

#line 669
    }
    return s_7->albedo_2 * float3((_S338 * dg_1 * s_7->tComp_0 * btdfCos_0)) ;
}


#line 735
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S339 = max(dot(woL_4, hh_1), 0.0f);

#line 738
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 740
        spec_0 = G1Aniso_0(woL_4, s_8->alphaX_0, s_8->alphaY_0) * DAniso_0(hh_1, s_8->alphaX_0, s_8->alphaY_0) / (4.0f * woL_4.z);

#line 740
    }
    else
    {

#line 741
        float _S340 = woL_4.z;

#line 741
        spec_0 = G1_0(_S340, s_8->alpha_5) * D_0(hh_1.z, s_8->alpha_5) / (4.0f * _S340);

#line 740
    }

#line 740
    float t_6;

    if(transmissionCompiled_0)
    {

#line 742
        t_6 = s_8->transmission_1;

#line 742
    }
    else
    {

#line 742
        t_6 = 0.0f;

#line 742
    }

#line 742
    float _S341 = s_8->metallic_2;
    float _S342 = 1.0f - s_8->metallic_2;

#line 743
    float q_5;

#line 743
    if(transmissionCompiled_0)
    {

#line 743
        q_5 = fresnelDielectric_0(_S339, s_8->eta_2);

#line 743
    }
    else
    {

#line 743
        q_5 = 0.0f;

#line 743
    }

#line 743
    float _S343 = 1.0f - t_6;
    float _S344 = wiL_3.z;
    float q_6 = (_S341 + _S342 * (t_6 * q_5 + _S343 * s_8->fSel_0)) * spec_0 + _S342 * _S343 * (1.0f - s_8->fSel_0) * _S344 / 3.1415927410125732f;

#line 745
    bool _S345;
    if(layeredBsdfCompiled_0)
    {

#line 746
        _S345 = (s_8->sheenP_0) > 0.0f;

#line 746
    }
    else
    {

#line 746
        _S345 = false;

#line 746
    }

#line 746
    if(_S345)
    {

#line 746
        q_5 = (1.0f - s_8->sheenP_0) * q_6 + s_8->sheenP_0 * _S344 / 3.1415927410125732f;

#line 746
    }
    else
    {

#line 746
        q_5 = q_6;

#line 746
    }

    if(layeredBsdfCompiled_0)
    {

#line 748
        _S345 = (s_8->coat_0) > 0.0f;

#line 748
    }
    else
    {

#line 748
        _S345 = false;

#line 748
    }

#line 748
    if(_S345)
    {
        float _S346 = woL_4.z;

#line 750
        q_5 = (1.0f - s_8->coatP_0) * q_5 + s_8->coatP_0 * (G1_0(_S346, s_8->coatAlpha_0) * D_0(hh_1.z, s_8->coatAlpha_0) / (4.0f * _S346));

#line 748
    }

#line 753
    return q_5;
}


#line 113 "shaders/include/guiding.slang"
float guidePdf_0(uint device* grid_2, uint cellBase_2, float totalW_1, float3 wi_1)
{


    return (as_type<float>((*(grid_2+(cellBase_2 + guideDirBin_0(wi_1)))))) / max(totalW_1, 9.999999960041972e-13f) * 5.0929579734802246f;
}


#line 458 "shaders/include/pt_core.slang"
uint sampleAlias_0(float device* table_0, uint base_3, uint n_13, float u_6)
{
    float x_7 = u_6 * float(n_13);
    uint _S347 = min(uint(x_7), n_13 - 1U);

    uint _S348 = base_3 + 2U * _S347;

#line 463
    uint _S349;

#line 463
    if((x_7 - float(_S347)) < table_0[_S348])
    {

#line 463
        _S349 = _S347;

#line 463
    }
    else
    {

#line 463
        _S349 = (as_type<uint>((table_0[_S348 + 1U])));

#line 463
    }

#line 463
    return _S349;
}

float3 envSample_0(float u1_2, float u2_2, float u3_0, float u4_0, float thread* pdf_4, float3 thread* le_0, KernelContext_0 thread* kernelContext_44)
{
    uint w_6 = kernelContext_44->params_0[int(24)];
    uint h_12 = kernelContext_44->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_44->envMarginal_0, 0U, h_12, u1_2);
    uint i_6 = sampleAlias_0(kernelContext_44->envCond_0, j_4 * w_6 * 2U, w_6, u2_2);
    float phi_4 = ((float(i_6) + u3_0) / float(w_6) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_12) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 474
    float3 _S350 = envTexel_0(i_6, j_4, kernelContext_44);
    *le_0 = _S350;
    float _S351 = lum_0(_S350);

#line 476
    float _S352 = pf_0(26U, kernelContext_44);

#line 476
    *pdf_4 = _S351 * _S352;
    return float3(st_1 * sin(phi_4), cos(theta_0), - st_1 * cos(phi_4));
}


#line 77
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

#line 700
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_9, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_45)
{
    if(depth_3 > 0U)
    {

#line 702
        float3 _S353 = clampIndirect_0(depth_3, c_9, kernelContext_45);


        this_3->total_0 = this_3->total_0 + _S353;
        if(lightingCompiled_0)
        {

#line 707
            Parts_file_0(this_3, depth_3, cls_4, _S353);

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
void addSlot_0(uint pixel_8, uint slot_0, float3 u_7, float3 s_9, float3 wi_2, float lit_0, float r_7, KernelContext_0 thread* kernelContext_46)
{

#line 379
    bool _S354;

    if(any(isnan(u_7)))
    {

#line 381
        _S354 = true;

#line 381
    }
    else
    {

#line 381
        _S354 = any(isinf(u_7));

#line 381
    }

#line 381
    if(_S354)
    {

#line 381
        _S354 = true;

#line 381
    }
    else
    {

#line 381
        _S354 = any(isnan(s_9));

#line 381
    }

#line 381
    if(_S354)
    {

#line 381
        _S354 = true;

#line 381
    }
    else
    {

#line 381
        _S354 = any(isinf(s_9));

#line 381
    }

#line 381
    if(_S354)
    {

#line 382
        return;
    }

#line 383
    uint o_6 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_7 = lum_0(u_7);
    float wd_0 = w_7 + lum_0(s_9);
    float device* _S355 = kernelContext_46->lighting_0+o_6;

#line 386
    *_S355 = *_S355 + u_7.x;
    float device* _S356 = kernelContext_46->lighting_0+(o_6 + 1U);

#line 387
    *_S356 = *_S356 + u_7.y;
    float device* _S357 = kernelContext_46->lighting_0+(o_6 + 2U);

#line 388
    *_S357 = *_S357 + u_7.z;
    float device* _S358 = kernelContext_46->lighting_0+(o_6 + 3U);

#line 389
    *_S358 = *_S358 + w_7;
    float device* _S359 = kernelContext_46->lighting_0+(o_6 + 4U);

#line 390
    *_S359 = *_S359 + w_7 * r_7;
    float device* _S360 = kernelContext_46->lighting_0+(o_6 + 5U);

#line 391
    *_S360 = *_S360 + s_9.x;
    float device* _S361 = kernelContext_46->lighting_0+(o_6 + 6U);

#line 392
    *_S361 = *_S361 + s_9.y;
    float device* _S362 = kernelContext_46->lighting_0+(o_6 + 7U);

#line 393
    *_S362 = *_S362 + s_9.z;
    float device* _S363 = kernelContext_46->lighting_0+(o_6 + 8U);

#line 394
    *_S363 = *_S363 + wd_0 * wi_2.x;
    float device* _S364 = kernelContext_46->lighting_0+(o_6 + 9U);

#line 395
    *_S364 = *_S364 + wd_0 * wi_2.y;
    float device* _S365 = kernelContext_46->lighting_0+(o_6 + 10U);

#line 396
    *_S365 = *_S365 + wd_0 * wi_2.z;
    float device* _S366 = kernelContext_46->lighting_0+(o_6 + 11U);

#line 397
    *_S366 = *_S366 + wd_0 * lit_0;
    return;
}


#line 1540
bool restirLight_0(uint e_0, uint recv_0, float3 x_8, float3 p_15, float3 n_14, float3 thread* wi_3, float thread* dist_1, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_47)
{
    uint o_7 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_47->emitters_0[o_7], kernelContext_47->emitters_0[o_7 + 1U], kernelContext_47->emitters_0[o_7 + 2U]);
    float3 b_2 = float3(kernelContext_47->emitters_0[o_7 + 3U], kernelContext_47->emitters_0[o_7 + 4U], kernelContext_47->emitters_0[o_7 + 5U]);
    float3 c_10 = float3(kernelContext_47->emitters_0[o_7 + 6U], kernelContext_47->emitters_0[o_7 + 7U], kernelContext_47->emitters_0[o_7 + 8U]);
    float3 toL_0 = x_8 - p_15;
    float d2_0 = dot(toL_0, toL_0);
    float _S367 = sqrt(d2_0);

#line 1548
    *dist_1 = _S367;
    float3 _S368 = toL_0 / float3(max(_S367, 9.99999997475242708e-07f)) ;

#line 1549
    *wi_3 = _S368;
    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_10 - a_6)), _S368));
    *cosi_1 = dot(n_14, _S368);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_47->emitters_0[o_7 + 15U]);
    *g_0 = float3(kernelContext_47->emitters_0[o_7 + 9U], kernelContext_47->emitters_0[o_7 + 10U], kernelContext_47->emitters_0[o_7 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_47->emitters_0[o_7 + 13U] * d2_0 / (max(kernelContext_47->emitters_0[o_7 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1556
    bool _S369;

    if((*cosi_1) > 0.0f)
    {

#line 1558
        _S369 = cosl_0 > 9.9999997473787516e-06f;

#line 1558
    }
    else
    {

#line 1558
        _S369 = false;

#line 1558
    }

#line 1558
    if(_S369)
    {

#line 1558
        _S369 = sp_0 > 0.0f;

#line 1558
    }
    else
    {

#line 1558
        _S369 = false;

#line 1558
    }

#line 1558
    if(_S369)
    {

#line 1558
        _S369 = d2_0 > 9.999999960041972e-13f;

#line 1558
    }
    else
    {

#line 1558
        _S369 = false;

#line 1558
    }

#line 1558
    if(_S369)
    {

#line 1558
        _S369 = ((as_type<uint>((kernelContext_47->emitters_0[o_7 + 14U]))) & recv_0) != 0U;

#line 1558
    }
    else
    {

#line 1558
        _S369 = false;

#line 1558
    }

#line 1558
    return _S369;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1562
    float _S370 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S371 = plsa_1 * plsa_1;

#line 1565
    return _S371 / max(_S371 + _S370 * _S370, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_16, float3 n_15, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_48)
{

#line 1582
    uint selE_0;

#line 1582
    float q_7;

#line 1582
    float phat_1;

#line 1582
    float selPhat_0;

#line 1582
    float3 selX_0;

#line 1582
    bool hasHistory_1;

    uint w_8 = kernelContext_48->params_0[int(0)];
    uint cur_0 = kernelContext_48->params_0[int(6)] & 1U;
    uint _S372 = kernelContext_48->params_0[int(23)];
    float _S373 = float(max(kernelContext_48->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_48->params_0[int(37)], 1U));



    float3 _S374 = float3(0.0f) ;

#line 1592
    uint selE_1 = 0U;

#line 1592
    float selPhat_1 = 0.0f;

#line 1592
    float3 selX_1 = _S374;

#line 1592
    uint k_3 = 0U;

#line 1592
    float mTotal_2 = 0.0f;

#line 1592
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1594
        if(k_3 < (max(kernelContext_48->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_48->emitCdf_0, 0U, _S372, ue_0);
        uint o_8 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_10 = float3(kernelContext_48->emitters_0[o_8], kernelContext_48->emitters_0[o_8 + 1U], kernelContext_48->emitters_0[o_8 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_48->emitters_0[o_8 + 3U], kernelContext_48->emitters_0[o_8 + 4U], kernelContext_48->emitters_0[o_8 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_48->emitters_0[o_8 + 6U], kernelContext_48->emitters_0[o_8 + 7U], kernelContext_48->emitters_0[o_8 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_48->emitters_0[o_8 + 12U];
        if(area_0 > 0.0f)
        {

#line 1607
            q_7 = kernelContext_48->emitters_0[o_8 + 13U] / area_0;

#line 1607
        }
        else
        {

#line 1607
            q_7 = 0.0f;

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

        if(q_7 > 0.0f)
        {

#line 1611
            bool _S375 = restirLight_0(lo_0, recv_1, x_10, p_16, n_15, &wi_4, &dist_2, &cosi_2, &g_1, &plsa_2, kernelContext_48);

#line 1611
            hasHistory_1 = _S375;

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
            float3 _S376 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_48);
            float _S377 = lum_0(_S376 * g_1);

#line 1614
            float _S378 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1614
            phat_1 = _S377 * _S378;

#line 1611
        }
        else
        {

#line 1611
            phat_1 = 0.0f;

#line 1611
        }

#line 1616
        float wgt_1 = phat_1 / max(q_7, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S379 = Rng_next_0(rng_5);

#line 1621
            if((_S379 * wsum_3) < wgt_1)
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
    if(kernelContext_48->params_0[int(6)] > 0U)
    {

#line 1630
        hasHistory_1 = true;

#line 1630
    }
    else
    {

#line 1630
        hasHistory_1 = kernelContext_48->params_0[int(99)] != 0U;

#line 1630
    }

#line 1630
    uint k_4;

#line 1630
    bool crossFrame_1;

#line 1630
    bool _S380;

#line 1630
    bool _S381;

#line 1630
    bool _S382;

#line 1630
    int ny_3;

#line 1630
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_48->params_0[int(6)] == 0U)
        {

#line 1633
            crossFrame_1 = kernelContext_48->params_0[int(99)] != 0U;

#line 1633
        }
        else
        {

#line 1633
            crossFrame_1 = false;

#line 1633
        }
        uint _S383 = pixel_9 % w_8;

#line 1634
        int nx_6 = int(_S383);
        uint _S384 = pixel_9 / w_8;

#line 1635
        int ny_4 = int(_S384);



        if(crossFrame_1)
        {

#line 1639
            k_3 = 0U;

#line 1639
        }
        else
        {

#line 1639
            k_3 = kernelContext_48->params_0[int(85)];

#line 1639
        }
        int _S385 = int(kernelContext_48->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_48->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_48->params_0[int(43)] * 1759714724U)));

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
                bool _S386 = sampleDiskOffset_0(_S385, &nrng_1, &dx_2, &dy_2);

#line 1652
                if(!_S386)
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
                    _S380 = true;

#line 1656
                }
                else
                {

#line 1656
                    _S380 = ny_5 < int(0);

#line 1656
                }

#line 1656
                if(_S380)
                {

#line 1656
                    _S381 = true;

#line 1656
                }
                else
                {

#line 1656
                    _S381 = nx_7 >= int(w_8);

#line 1656
                }

#line 1656
                if(_S381)
                {

#line 1656
                    _S382 = true;

#line 1656
                }
                else
                {

#line 1656
                    _S382 = ny_5 >= int(kernelContext_48->params_0[int(1)]);

#line 1656
                }

#line 1656
                if(_S382)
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
            float _S387 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1660
                _S380 = k_4 == 0U;

#line 1660
            }
            else
            {

#line 1660
                _S380 = false;

#line 1660
            }

#line 1660
            bool _S388 = restirCompatible_0(ro_3, p_16, n_15, pHitT_3, _S387, objMat_3, _S380, kernelContext_48);

#line 1660
            if(!_S388)
            {

#line 1661
                k_4 = k_4 + 1U;

#line 1645
                continue;
            }

#line 1662
            float _S389 = min(*(kernelContext_48->restir_0+(ro_3 + 5U)), _S373);
            if(_S389 <= 0.0f)
            {

#line 1664
                k_4 = k_4 + 1U;

#line 1645
                continue;
            }

#line 1665
            uint ei_0 = (as_type<uint>((*(kernelContext_48->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S389;
            if(ei_0 == 0U)
            {

#line 1667
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1645
                continue;
            }

#line 1669
            float3 xc_0 = float3(*(kernelContext_48->restir_0+(ro_3 + 1U)), *(kernelContext_48->restir_0+(ro_3 + 2U)), *(kernelContext_48->restir_0+(ro_3 + 3U)));
            thread float3 wi_5;

#line 1670
            thread float3 g_2;
            thread float dist_3;

#line 1671
            thread float cosi_3;

#line 1671
            thread float plsa_3;

#line 1671
            bool _S390 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_16, n_15, &wi_5, &dist_3, &cosi_3, &g_2, &plsa_3, kernelContext_48);

            if(_S390)
            {
                float3 wiL_6 = float3(dot(wi_5, T_1), dot(wi_5, B_1), cosi_3);

#line 1675
                float3 _S391 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_48);
                float _S392 = lum_0(_S391 * g_2);

#line 1676
                float _S393 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1676
                q_7 = _S392 * _S393;

#line 1673
            }
            else
            {

#line 1673
                q_7 = 0.0f;

#line 1673
            }

#line 1678
            float wgt_2 = q_7 * *(kernelContext_48->restir_0+(ro_3 + 4U)) * _S389;
            if(wgt_2 > 0.0f)
            {

#line 1679
                _S381 = isfinite(wgt_2);

#line 1679
            }
            else
            {

#line 1679
                _S381 = false;

#line 1679
            }

#line 1679
            if(_S381)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S394 = Rng_next_0(rng_5);

#line 1682
                if((_S394 * wsum_4) < wgt_2)
                {

#line 1682
                    selE_0 = ei_0;

#line 1682
                    phat_1 = q_7;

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


        uint _S395 = selE_1 - 1U;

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
        bool _S396 = restirLight_0(_S395, recv_1, selX_1, p_16, n_15, &wi_6, &dist_4, &cosi_4, &g_3, &plsa_4, kernelContext_48);

#line 1700
        bool _S397 = occluded_0(p_16, wi_6, dist_4 * 0.99900001287460327f, kernelContext_48);

        (&r_8)->occ_0 = _S397;
        if(!_S397)
        {

#line 1709
            if(hasHistory_1)
            {
                if(kernelContext_48->params_0[int(6)] == 0U)
                {

#line 1711
                    crossFrame_1 = kernelContext_48->params_0[int(99)] != 0U;

#line 1711
                }
                else
                {

#line 1711
                    crossFrame_1 = false;

#line 1711
                }
                uint _S398 = pixel_9 % w_8;

#line 1712
                int nx_8 = int(_S398);
                uint _S399 = pixel_9 / w_8;

#line 1713
                int ny_6 = int(_S399);
                if(crossFrame_1)
                {

#line 1714
                    k_3 = 0U;

#line 1714
                }
                else
                {

#line 1714
                    k_3 = kernelContext_48->params_0[int(85)];

#line 1714
                }
                int _S400 = int(kernelContext_48->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_48->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_48->params_0[int(43)] * 1759714724U)));

#line 1717
                k_4 = 0U;

#line 1717
                q_7 = mInit_0;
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
                        bool _S401 = sampleDiskOffset_0(_S400, &nrng_2, &dx_3, &dy_3);

#line 1725
                        if(!_S401)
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
                            _S380 = true;

#line 1729
                        }
                        else
                        {

#line 1729
                            _S380 = nx_9 >= int(w_8);

#line 1729
                        }

#line 1729
                        if(_S380)
                        {

#line 1729
                            _S381 = true;

#line 1729
                        }
                        else
                        {

#line 1729
                            _S381 = ny_7 >= int(kernelContext_48->params_0[int(1)]);

#line 1729
                        }

#line 1729
                        if(_S381)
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
                    float _S402 = surf_2->alpha_5;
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
                    bool _S403 = restirCompatible_0(ro_4, p_16, n_15, pHitT_3, _S402, objMat_3, hasHistory_1, kernelContext_48);

#line 1733
                    if(!_S403)
                    {

#line 1734
                        k_4 = k_4 + 1U;

#line 1718
                        continue;
                    }

#line 1735
                    float _S404 = min(*(kernelContext_48->restir_0+(ro_4 + 5U)), _S373);
                    if(_S404 <= 0.0f)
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
                        _S380 = k_4 == 0U;

#line 1738
                    }
                    else
                    {

#line 1738
                        _S380 = false;

#line 1738
                    }

#line 1738
                    if(_S380)
                    {

#line 1738
                        selX_0 = p_16;

#line 1738
                    }
                    else
                    {

#line 1738
                        selX_0 = float3(*(kernelContext_48->restir_0+(ro_4 + 8U)), *(kernelContext_48->restir_0+(ro_4 + 9U)), *(kernelContext_48->restir_0+(ro_4 + 10U)));

#line 1738
                    }
                    if(crossFrame_1)
                    {

#line 1739
                        _S381 = k_4 == 0U;

#line 1739
                    }
                    else
                    {

#line 1739
                        _S381 = false;

#line 1739
                    }

#line 1739
                    float3 qn_0;

#line 1739
                    if(_S381)
                    {

#line 1739
                        qn_0 = n_15;

#line 1739
                    }
                    else
                    {

#line 1739
                        qn_0 = float3(*(kernelContext_48->restir_0+(ro_4 + 11U)), *(kernelContext_48->restir_0+(ro_4 + 12U)), *(kernelContext_48->restir_0+(ro_4 + 13U)));

#line 1739
                    }
                    if((length(selX_0 - p_16)) < 9.9999997473787516e-05f)
                    {

#line 1740
                        q_7 = q_7 + _S404;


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
                    bool _S405 = restirLight_0(_S395, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_48);

                    if(_S405)
                    {

#line 1748
                        bool _S406 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_48);

#line 1748
                        _S382 = !_S406;

#line 1748
                    }
                    else
                    {

#line 1748
                        _S382 = false;

#line 1748
                    }

#line 1747
                    if(_S382)
                    {

#line 1747
                        phat_1 = q_7 + _S404;

#line 1747
                    }
                    else
                    {

#line 1747
                        phat_1 = q_7;

#line 1747
                    }

#line 1747
                    q_7 = phat_1;

#line 1718
                    k_4 = k_4 + 1U;

#line 1718
                }

#line 1709
            }
            else
            {

#line 1709
                q_7 = mInit_0;

#line 1709
            }

#line 1754
            float wOut_0 = wsum_2 / max(q_7 * selPhat_1, 1.00000000317107685e-30f);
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
    *(kernelContext_48->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_48->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_48->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_48->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S407 = kernelContext_48->restir_0+(co_2 + 4U);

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
    *_S407 = selPhat_1;
    *(kernelContext_48->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_8;
}


#line 152
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_49)
{

#line 152
    float _S408 = pf_0(45U, kernelContext_49);

#line 152
    float _S409 = pf_0(46U, kernelContext_49);

#line 152
    float _S410 = pf_0(47U, kernelContext_49);

#line 152
    float _S411 = pf_0(48U, kernelContext_49);

#line 152
    return float4(_S408, _S409, _S410, _S411);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_17, KernelContext_0 thread* kernelContext_50)
{

#line 53
    float4 _S412 = nrcBounds_0(kernelContext_50);

#line 53
    return saturate((p_17 - _S412.xyz) * float3(_S412.w) );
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

    float3 s_10 = u_8 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_10);
    float3 t_7 = s_10 - f_0;
    uint _S413 = k_5 & 1U;

#line 47
    uint _S414 = (k_5 >> 1U) & 1U;

#line 47
    uint _S415 = (k_5 >> 2U) & 1U;
    uint3 c_12 = uint3(f_0) + uint3(_S413, _S414, _S415);

#line 48
    float _S416;
    if(_S413 != 0U)
    {

#line 49
        _S416 = t_7.x;

#line 49
    }
    else
    {

#line 49
        _S416 = 1.0f - t_7.x;

#line 49
    }

#line 49
    float _S417;

#line 49
    if(_S414 != 0U)
    {

#line 49
        _S417 = t_7.y;

#line 49
    }
    else
    {

#line 49
        _S417 = 1.0f - t_7.y;

#line 49
    }

#line 49
    float _S418 = _S416 * _S417;

#line 49
    if(_S415 != 0U)
    {

#line 49
        _S416 = t_7.z;

#line 49
    }
    else
    {

#line 49
        _S416 = 1.0f - t_7.z;

#line 49
    }

#line 49
    *w_9 = _S418 * _S416;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_12, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_11)
{

#line 55
    float _S419;

#line 55
    if(x_11 > 20.0f)
    {

#line 55
        _S419 = x_11;

#line 55
    }
    else
    {

#line 55
        _S419 = log(1.0f + exp(x_11));

#line 55
    }

#line 55
    return _S419;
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
NrcAct_0 nrcForward_0(float3 p_18, float3 n_16, KernelContext_0 thread* kernelContext_51)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S420 = nrcUnit_0(p_18, kernelContext_51);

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
            nrcCorner_0(_S420, l_3, k_6, &slot_2, &w_10);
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
        uint _S421 = 2U * l_3;

#line 72
        (&a_7)->x_12[_S421] = f0_1;
        (&a_7)->x_12[_S421 + 1U] = f1_0;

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
        (&a_7)->x_12[16U + k_6] = n_16[k_6];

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
        float device* _S422 = kernelContext_51->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S422;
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
            float s_11 = f0_1 + *(kernelContext_51->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_12[k_6];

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
        float device* _S423 = kernelContext_51->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S423;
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
        float device* _S424 = kernelContext_51->restir_0+(526080U + o_9);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S424;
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
        (&a_7)->y_6[o_9] = nrcSoftplus_0(f0_1);

#line 91
        o_9 = o_9 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_19, float3 n_17, KernelContext_0 thread* kernelContext_52)
{

#line 102
    NrcAct_0 _S425 = nrcForward_0(p_19, n_17, kernelContext_52);

#line 102
    return _S425.y_6;
}


#line 290 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S426 = vh_1.x;

#line 293
    float _S427 = vh_1.y;

#line 293
    float lensq_0 = _S426 * _S426 + _S427 * _S427;

#line 293
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 294
        t1_1 = float3(- _S427, _S426, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_14 = 0.5f * (1.0f + vh_1.z);
    float _S428 = 1.0f - a_8 * a_8;

#line 301
    float b_3 = (1.0f - s_14) * sqrt(_S428) + s_14 * (r_9 * sin(phi_5));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_3)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S428 - b_3 * b_3)))  * vh_1;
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
    float _S429;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S429 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S429 = 1.0f;

#line 22
    }

#line 22
    float _S430 = r_10 * r_10;

#line 22
    float z_1 = _S429 * (1.0f - _S430);
    float rad_2 = r_10 * sqrt(max(2.0f - _S430, 0.0f));
    if(u_9 < 0.0f)
    {

#line 24
        _S429 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S429 = 1.0f;

#line 24
    }

#line 24
    float x_13 = _S429 * abs(cos(phi_6)) * rad_2;
    if(v_8 < 0.0f)
    {

#line 25
        _S429 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S429 = 1.0f;

#line 25
    }
    return normalize(float3(x_13, _S429 * abs(sin(phi_6)) * rad_2, z_1));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_5, float u2_5, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S431;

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
        float _S432 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S432)
        {

#line 131
            _S431 = true;

#line 131
        }
        else
        {

#line 131
            _S431 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S431)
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
        accY_0 = _S432;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_5 * rowW_0;



    uint _S433 = cellBase_3 + ry_0 * 8U;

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
        float bw_0 = (as_type<float>((*(grid_3+(_S433 + x_14)))));
        float _S434 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S434)
        {

#line 149
            _S431 = true;

#line 149
        }
        else
        {

#line 149
            _S431 = x_14 == 7U;

#line 149
        }

#line 149
        if(_S431)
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
        accX_0 = _S434;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1023 "shaders/include/pt_core.slang"
struct ShadowRay_0
{
    bool valid_1;
    float3 org_4;
    float tmax_1;
    float3 dir_6;
    float3 contrib_0;
};


#line 1895
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, KernelContext_0 thread* kernelContext_53)
{

#line 1895
    bool _S435;

#line 1895
    uint k_7;

#line 1900
    shadowOut_0->valid_1 = false;
    float3 _S436 = float3(0.0f) ;

#line 1901
    shadowOut_0->org_4 = _S436;
    shadowOut_0->tmax_1 = 0.0f;
    shadowOut_0->dir_6 = _S436;
    shadowOut_0->contrib_0 = _S436;

#line 1904
    float _S437 = pf_0(20U, kernelContext_53);

#line 1904
    float _S438 = pf_0(21U, kernelContext_53);

#line 1904
    float _S439 = pf_0(22U, kernelContext_53);
    float3 _S440 = float3(_S437, _S438, _S439);

#line 1905
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1906
        alive_0 = kernelContext_53->params_0[int(28)] != 0U;

#line 1906
    }
    else
    {

#line 1906
        alive_0 = false;

#line 1906
    }
    uint _S441 = kernelContext_53->params_0[int(5)];
    uint emitterCount_1 = kernelContext_53->params_0[int(23)];
    bool hasEnv_0 = kernelContext_53->params_0[int(24)] > 0U;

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
    (&rng_6)->state_0 = st_2->rng_0;

#line 1913
    uint cls_5 = st_2->cls_0;

#line 1913
    float3 dir_7 = st_2->dir_0;

#line 1913
    float3 org_5 = st_2->org_0;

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
                _S435 = depth_4 == 0U;

#line 1924
            }
            else
            {

#line 1924
                _S435 = false;

#line 1924
            }

#line 1924
            if(_S435)
            {

#line 1924
                _S435 = kernelContext_53->params_0[int(36)] != 0U;

#line 1924
            }
            else
            {

#line 1924
                _S435 = false;

#line 1924
            }

#line 1924
            if(_S435)
            {

#line 1924
                restirClear_0(pixel_10, kernelContext_53);

#line 1924
            }


            bool _S442 = depth_4 == 0U;

#line 1927
            if(_S442)
            {

#line 1927
                _S435 = kernelContext_53->params_0[int(42)] != 0U;

#line 1927
            }
            else
            {

#line 1927
                _S435 = false;

#line 1927
            }

#line 1927
            if(_S435)
            {

#line 1927
                alive_0 = false;


                break;
            }

            float3 _S443 = thr_1 * _S440;

#line 1933
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S443, kernelContext_53);
            if(alive_0)
            {

#line 1934
                addLightGroup_0(pixel_10, kernelContext_53->params_0[int(110)] & 7U, _S443, kernelContext_53);

#line 1934
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1941
                        _S435 = depth_4 == 1U;

#line 1941
                    }
                    else
                    {

#line 1941
                        _S435 = false;

#line 1941
                    }
                    if(_S435)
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
                    float _S444 = envPdf_0(dir_7, kernelContext_53);

                    float pl_1 = envPickP_0 * _S444;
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
                if(_S442)
                {

#line 1948
                    float3 _S445 = envRadianceBilinear_0(dir_7, kernelContext_53);

#line 1948
                    envCol_0 = _S445;

#line 1948
                }
                else
                {

#line 1948
                    float3 _S446 = envRadiance_0(dir_7, kernelContext_53);

#line 1948
                    envCol_0 = _S446;

#line 1948
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1949
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, envContrib_0, kernelContext_53);

                if(alive_0)
                {

#line 1951
                    addLightGroup_0(pixel_10, kernelContext_53->params_0[int(110)] & 7U, envContrib_0, kernelContext_53);

#line 1951
                }

#line 1936
            }

#line 1955
            if(depth_4 >= 1U)
            {

#line 1955
                alive_0 = (kernelContext_53->params_0[int(114)] & 4U) != 0U;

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
                    float3 _S447 = envRadiance_0(dir_7, kernelContext_53);

#line 1957
                    envCol_0 = _S447;

#line 1957
                }
                else
                {

#line 1957
                    envCol_0 = _S436;

#line 1957
                }

#line 1957
                float3 incBg_0 = _S440 + envCol_0;
                uint writeHalf_1 = ((kernelContext_53->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 1958
                float _S448 = pf_0(115U, kernelContext_53);
                guideRecord_0(guideGrid_1, writeHalf_1, org_5, dir_7, _S448, lum_0(incBg_0));

#line 1955
            }

#line 1955
            alive_0 = false;

#line 1962
            break;
        }

#line 1962
        uint _S449 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S450 = inst_5 + 3U;

#line 1966
        uint instFlags_0 = kernelContext_53->instances_0[_S450] >> 24U;
        bool _S451 = depth_4 == 0U;

#line 1967
        if(_S451)
        {

#line 1967
            _S435 = (instFlags_0 & 32U) != 0U;

#line 1967
        }
        else
        {

#line 1967
            _S435 = false;

#line 1967
        }

#line 1967
        if(_S435)
        {

#line 1967
            alive_0 = false;



            break;
        }

#line 1971
        uint _S452 = hq_0->prim_0;

        uint tri_3 = kernelContext_53->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_53->instances_0[inst_5];
        uint i0_2 = kernelContext_53->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_53->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_53->indices_0[tri_3 + 2U] + vo_3;

#line 1977
        InstXform_0 _S453 = loadInstXform_0(inst_5 + 4U, kernelContext_53);

#line 1977
        float3 _S454 = vertexPos_0(i0_2, kernelContext_53);

#line 1977
        thread InstXform_0 _S455 = _S453;

#line 1977
        float3 _S456 = xformPoint_0(&_S455, _S454);

#line 1977
        float3 _S457 = vertexPos_0(i1_1, kernelContext_53);

#line 1977
        thread InstXform_0 _S458 = _S453;

#line 1977
        float3 _S459 = xformPoint_0(&_S458, _S457);

#line 1977
        float3 _S460 = vertexPos_0(i2_1, kernelContext_53);

#line 1977
        thread InstXform_0 _S461 = _S453;

#line 1977
        float3 _S462 = xformPoint_0(&_S461, _S460);

#line 1983
        float3 e1_1 = _S459 - _S456;
        float3 e2_1 = _S462 - _S456;
        float3 _S463 = cross(e1_1, e2_1);

#line 1985
        float3 nOut_0 = normalize(_S463);
        float3 wo_2 = - dir_7;
        float _S464 = dot(nOut_0, wo_2);

#line 1987
        bool outside_1 = _S464 > 0.0f;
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
        float _S465 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_5 + dir_7 * float3(_S465) ;

#line 1991
        float b1_2;

#line 1991
        float b2_2;

#line 1997
        if(hq_0->hasBary_0)
        {

            float _S466 = hq_0->bary_0.y;

#line 2000
            b1_2 = hq_0->bary_0.x;

#line 2000
            b2_2 = _S466;

#line 1997
        }
        else
        {

#line 2004
            float3 e3_0 = hit_1 - _S456;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S467 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S468 = dot(e3_0, e1_1);

#line 2009
            float _S469 = dot(e3_0, e2_1);
            float _S470 = (d11_0 * _S469 - d12_0 * _S468) / _S467;

#line 2010
            b1_2 = (d22_0 * _S468 - d12_0 * _S469) / _S467;

#line 2010
            b2_2 = _S470;

#line 1997
        }

#line 2012
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2012
        bool _S471;

        if(alphaCompiled_0)
        {

#line 2014
            _S471 = kernelContext_53->params_0[int(81)] != 0U;

#line 2014
        }
        else
        {

#line 2014
            _S471 = false;

#line 2014
        }

#line 2014
        bool _S472;

#line 2014
        uint texCoat_0;

#line 2014
        float3 ns_2;

#line 2014
        float3 p_20;

#line 2014
        float3 n_18;

#line 2014
        float3 albedo_3;

#line 2014
        if(_S471)
        {

#line 2014
            float _S473 = opacityAt_0(_S449, _S452, float2(b1_2, b2_2), kernelContext_53);


            if(_S473 < 1.0f)
            {

#line 2017
                float _S474 = Rng_next_0(&rng_6);

#line 2017
                _S472 = _S474 >= _S473;

#line 2017
            }
            else
            {

#line 2017
                _S472 = false;

#line 2017
            }

#line 2017
            if(_S472)
            {
                uint miPass_0 = kernelContext_53->instances_0[inst_5 + 2U] * 48U;
                float volDens_0 = kernelContext_53->materials_0[miPass_0 + 31U];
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
                    float3 volAbs_0 = float3(kernelContext_53->materials_0[miPass_0 + 28U], kernelContext_53->materials_0[miPass_0 + 29U], kernelContext_53->materials_0[miPass_0 + 30U]);
                    float3 _S475 = float3(1.0f) ;

#line 2024
                    float3 sigmaA_0 = ((_S475 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S476 = hit_1 + dir_7 * float3(9.9999997473787516e-05f) ;

#line 2025
                    k_7 = 0U;

#line 2025
                    ns_2 = _S476;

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
                        (&wRay_0)->Direction_0 = dir_7;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_53->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2037
                            bool _S477 = ((&wq_0)->next());

#line 2037
                            if(_S477)
                            {
                            }
                            else
                            {

#line 2037
                                break;
                            }

#line 2037
                        }
                        uint _S478 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2038
                        if(_S478 != 1U)
                        {

#line 2038
                            alive_0 = false;
                            break;
                        }

#line 2040
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S479 = ((&wq_0)->get_committed_instance_id());

#line 2042
                        uint _S480 = ((&wq_0)->get_committed_primitive_id());

#line 2042
                        float2 _S481 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2042
                        float _S482 = opacityAt_0(_S479, _S480, _S481, kernelContext_53);
                        if(_S482 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_7 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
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
                        p_20 = exp(- sigmaA_0 * float3(envPickP_0) );

#line 2051
                    }
                    else
                    {

#line 2051
                        p_20 = _S436;

#line 2051
                    }
                    if(hasEnv_0)
                    {

#line 2052
                        float3 _S483 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_53);

#line 2052
                        n_18 = _S483;

#line 2052
                    }
                    else
                    {

#line 2052
                        n_18 = _S440;

#line 2052
                    }

#line 2052
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2055
                        if(texCoat_0 < _S441)
                        {
                        }
                        else
                        {

#line 2055
                            albedo_3 = _S436;

#line 2055
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_53->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 7U])))));
                            float _S484 = sWi_0.y;

#line 2061
                            if(_S484 > 0.0f)
                            {

#line 2061
                                bool _S485 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_53);

#line 2061
                                _S435 = !_S485;

#line 2061
                            }
                            else
                            {

#line 2061
                                _S435 = false;

#line 2061
                            }

#line 2061
                            if(_S435)
                            {

#line 2061
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_53->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S484)) , _S436, float3(0.2800000011920929f) );

#line 2061
                            }
                            else
                            {

#line 2061
                                albedo_3 = _S436;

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
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S475 - p_20) * (volAbs_0 * (float3(0.045000001788139343f)  * n_18 + albedo_3)), kernelContext_53);

#line 2071
                    if(!alive_0)
                    {

#line 2071
                        alive_0 = false;


                        break;
                    }

#line 2074
                    thr_1 = thr_1 * p_20;

#line 2021
                }

#line 2021
                org_5 = hit_1 + dir_7 * float3(9.9999997473787516e-05f) ;

#line 2021
                alive_0 = true;

#line 2079
                break;
            }

#line 2014
        }

#line 2082
        float3 _S486 = offsetRayT_0(hit_1, envCol_0, _S465);
        bool _S487 = depth_4 == 1U;

#line 2083
        if(_S487)
        {

#line 2083
            _S472 = st_2->gi_0;

#line 2083
        }
        else
        {

#line 2083
            _S472 = false;

#line 2083
        }

#line 2083
        if(_S472)
        {

            uint _S488 = restirBase_0(pixel_10, kernelContext_53->params_0[int(6)] & 1U);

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
                *(kernelContext_53->restir_0+(_S488 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_53->restir_0+(_S488 + 19U + k_7)) = envCol_0[k_7];

#line 2087
                k_7 = k_7 + 1U;

#line 2087
            }

#line 2092
            *(kernelContext_53->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2083
        }

#line 2083
        float3 _S489 = vertexNormal_0(i0_2, kernelContext_53);

#line 2083
        float3 _S490 = vertexNormal_0(i1_1, kernelContext_53);

#line 2083
        float3 _S491 = vertexNormal_0(i2_1, kernelContext_53);

#line 2083
        float3 _S492 = float3(b0_1) ;

#line 2100
        float3 nsObj_1 = _S492 * _S489 + float3(b1_2)  * _S490 + float3(b2_2)  * _S491;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2102
            thread InstXform_0 _S493 = _S453;

#line 2102
            NormalXform_0 _S494 = makeNormalXform_0(&_S493);

#line 2102
            thread NormalXform_0 _S495 = _S494;

#line 2102
            float3 _S496 = xformNormal_0(&_S495, _S489);

#line 2102
            thread NormalXform_0 _S497 = _S494;

#line 2102
            float3 _S498 = xformNormal_0(&_S497, _S490);

#line 2102
            thread NormalXform_0 _S499 = _S494;

#line 2102
            float3 _S500 = xformNormal_0(&_S499, _S491);

#line 2108
            float3 ns_3 = normalize(_S492 * _S496 + float3(b1_2)  * _S498 + float3(b2_2)  * _S500);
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
            p_20 = offsetRayT_0(shadingPointOffset_0(hit_1, _S456, _S459, _S462, _S496, _S498, _S500, b1_2, b2_2, envCol_0), envCol_0, _S465);

#line 2102
        }
        else
        {

#line 2102
            ns_2 = nOut_0;

#line 2102
            p_20 = _S486;

#line 2102
        }

#line 2114
        if(outside_1)
        {

#line 2114
            n_18 = ns_2;

#line 2114
        }
        else
        {

#line 2114
            n_18 = - ns_2;

#line 2114
        }


        uint _S501 = inst_5 + 2U;

#line 2117
        uint mi_2 = kernelContext_53->instances_0[_S501] * 48U;
        uint matFlags_0 = (as_type<uint>((kernelContext_53->materials_0[mi_2 + 35U])));
        float3 albedo_4 = float3(kernelContext_53->materials_0[mi_2], kernelContext_53->materials_0[mi_2 + 1U], kernelContext_53->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S502 = 8U * i0_2;
            uint _S503 = 8U * i1_1;
            uint _S504 = 8U * i2_1;

#line 2124
            albedo_3 = albedo_4 * (_S492 * float3(kernelContext_53->uvs_0[_S502 + 4U], kernelContext_53->uvs_0[_S502 + 5U], kernelContext_53->uvs_0[_S502 + 6U]) + float3(b1_2)  * float3(kernelContext_53->uvs_0[_S503 + 4U], kernelContext_53->uvs_0[_S503 + 5U], kernelContext_53->uvs_0[_S503 + 6U]) + float3(b2_2)  * float3(kernelContext_53->uvs_0[_S504 + 4U], kernelContext_53->uvs_0[_S504 + 5U], kernelContext_53->uvs_0[_S504 + 6U]));

#line 2120
        }
        else
        {

#line 2120
            albedo_3 = albedo_4;

#line 2120
        }

#line 2128
        uint texBase_0 = uint(kernelContext_53->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_53->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_53->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_53->materials_0[mi_2 + 13U]);

#line 2131
        float aniso_0;
        if(layeredBsdfCompiled_0)
        {

#line 2132
            aniso_0 = clamp(kernelContext_53->materials_0[mi_2 + 32U], 0.0f, 1.0f);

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
            anisoRot_0 = kernelContext_53->materials_0[mi_2 + 33U];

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
            k_7 = uint(kernelContext_53->materials_0[mi_2 + 34U]);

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
            texCoat_0 = uint(kernelContext_53->materials_0[mi_2 + 36U]);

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
            texCoatRough_0 = uint(kernelContext_53->materials_0[mi_2 + 37U]);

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
            texSheenCol_0 = uint(kernelContext_53->materials_0[mi_2 + 38U]);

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
            texSheenRough_0 = uint(kernelContext_53->materials_0[mi_2 + 39U]);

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
            texTrans_0 = uint(kernelContext_53->materials_0[mi_2 + 40U]);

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
            texSss_0 = uint(kernelContext_53->materials_0[mi_2 + 41U]);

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
            texIrid_0 = uint(kernelContext_53->materials_0[mi_2 + 46U]);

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
            texIridThick_0 = uint(kernelContext_53->materials_0[mi_2 + 47U]);

#line 2142
        }
        else
        {

#line 2142
            texIridThick_0 = 0U;

#line 2142
        }
        float2 _S505 = float2(1.0f) ;
        float3 _S506 = float3(1.0f) ;
        float3 _S507 = float3(1.0f, 0.5f, 1.0f);

#line 2145
        bool _S508;

#line 2156
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0) > 0U)
        {

#line 2156
            _S508 = true;

#line 2156
        }
        else
        {

#line 2156
            _S508 = aniso_0 > 9.9999997473787516e-05f;

#line 2156
        }

#line 2156
        bool _S509;

#line 2156
        bool _S510;

#line 2156
        bool _S511;

#line 2156
        bool _S512;

#line 2156
        bool _S513;

#line 2156
        bool _S514;

#line 2156
        bool _S515;

#line 2156
        bool _S516;

#line 2156
        bool _S517;

#line 2156
        bool useRwSss_0;

#line 2156
        bool _S518;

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
        float3 n_19;

#line 2156
        float3 uvTg_0;

#line 2156
        float2 texRM_0;

#line 2156
        if(_S508)
        {
            uint _S519 = 8U * i0_2;

#line 2158
            float2 uv0_2 = float2(kernelContext_53->uvs_0[_S519], kernelContext_53->uvs_0[_S519 + 1U]);
            uint _S520 = 8U * i1_1;
            uint _S521 = 8U * i2_1;
            float2 _S522 = float2(kernelContext_53->uvs_0[_S520], kernelContext_53->uvs_0[_S520 + 1U]) - uv0_2;

#line 2161
            float2 _S523 = float2(kernelContext_53->uvs_0[_S521], kernelContext_53->uvs_0[_S521 + 1U]) - uv0_2;

#line 2161
            float2 uv_5 = uv0_2 + float2(b1_2)  * _S522 + float2(b2_2)  * _S523;


            float _S524 = _S522.x;

#line 2164
            float _S525 = _S523.y;

#line 2164
            float _S526 = _S524 * _S525;

#line 2164
            float _S527 = _S522.y;

#line 2164
            float _S528 = _S523.x;

#line 2164
            float uvPerWorld_0 = sqrt(abs(_S526 - _S527 * _S528) / max(length(_S463), 9.99999968265522539e-21f));
            float _S529 = st_2->pathLen_0;

#line 2165
            float _S530 = pf_0(27U, kernelContext_53);

#line 2165
            float footprint_1 = _S529 * _S530 / max(abs(dot(nOut_0, dir_7)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_53->uvs_0[_S519 + 2U], kernelContext_53->uvs_0[_S519 + 3U]);

#line 2171
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_53->uvs_0[_S520 + 2U], kernelContext_53->uvs_0[_S520 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_53->uvs_0[_S521 + 2U], kernelContext_53->uvs_0[_S521 + 3U]) - u10_0);

#line 2169
                }
                else
                {

#line 2169
                    texRM_0 = uv_5;

#line 2169
                }

#line 2169
                float3 _S531 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_53);

#line 2169
                albedo_5 = albedo_3 * _S531;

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
                float3 _S532 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2178
                texRM_0 = _S532.yz;

#line 2178
            }
            else
            {

#line 2178
                texRM_0 = _S505;

#line 2178
            }

            if(texEm_0 > 0U)
            {

#line 2180
                float3 _S533 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2180
                texEmission_0 = _S533;

#line 2180
            }
            else
            {

#line 2180
                texEmission_0 = _S506;

#line 2180
            }

            if(layeredBsdfCompiled_0)
            {

#line 2182
                _S509 = k_7 > 0U;

#line 2182
            }
            else
            {

#line 2182
                _S509 = false;

#line 2182
            }

#line 2182
            if(_S509)
            {

#line 2182
                float3 _S534 = sampleTexture_0(k_7 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2182
                anisoTexVal_0 = _S534;

#line 2182
            }
            else
            {

#line 2182
                anisoTexVal_0 = _S507;

#line 2182
            }

            if(layeredBsdfCompiled_0)
            {

#line 2184
                _S510 = texCoat_0 > 0U;

#line 2184
            }
            else
            {

#line 2184
                _S510 = false;

#line 2184
            }

#line 2184
            if(_S510)
            {

#line 2184
                float3 _S535 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2184
                texCoatMul_0 = _S535.x;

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
                _S511 = texCoatRough_0 > 0U;

#line 2186
            }
            else
            {

#line 2186
                _S511 = false;

#line 2186
            }

#line 2186
            if(_S511)
            {

#line 2186
                float3 _S536 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2186
                texCoatRoughMul_0 = _S536.y;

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
                _S512 = texSheenCol_0 > 0U;

#line 2188
            }
            else
            {

#line 2188
                _S512 = false;

#line 2188
            }

#line 2188
            if(_S512)
            {

#line 2188
                float3 _S537 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2188
                texSheenColMul_0 = _S537;

#line 2188
            }
            else
            {

#line 2188
                texSheenColMul_0 = _S506;

#line 2188
            }

            if(layeredBsdfCompiled_0)
            {

#line 2190
                _S513 = texSheenRough_0 > 0U;

#line 2190
            }
            else
            {

#line 2190
                _S513 = false;

#line 2190
            }

#line 2190
            if(_S513)
            {

#line 2190
                float3 _S538 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2190
                texSheenRoughMul_0 = _S538.x;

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
                _S514 = texTrans_0 > 0U;

#line 2192
            }
            else
            {

#line 2192
                _S514 = false;

#line 2192
            }

#line 2192
            if(_S514)
            {

#line 2192
                float3 _S539 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2192
                texTransMul_0 = _S539.x;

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
                _S515 = texSss_0 > 0U;

#line 2194
            }
            else
            {

#line 2194
                _S515 = false;

#line 2194
            }

#line 2194
            if(_S515)
            {

#line 2194
                float3 _S540 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2194
                texSssMul_0 = _S540.x;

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
                _S516 = texIrid_0 > 0U;

#line 2196
            }
            else
            {

#line 2196
                _S516 = false;

#line 2196
            }

#line 2196
            if(_S516)
            {

#line 2196
                float3 _S541 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2196
                texIridMul_0 = _S541.x;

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
                _S517 = texIridThick_0 > 0U;

#line 2198
            }
            else
            {

#line 2198
                _S517 = false;

#line 2198
            }

#line 2198
            if(_S517)
            {

#line 2198
                float3 _S542 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_53);

#line 2198
                texIridThickVal_0 = _S542.y;

#line 2198
            }
            else
            {

#line 2198
                texIridThickVal_0 = 1.0f;

#line 2198
            }

            bool _S543 = texNm_1 > 0U;

#line 2200
            if(_S543)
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

                float det_1 = _S526 - _S528 * _S527;

#line 2203
                float3 _S544 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S525)  - e2_1 * float3(_S527) ) / _S544;
                float3 dPdv_1 = (e2_1 * float3(_S524)  - e1_1 * float3(_S528) ) / _S544;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2207
                    _S518 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2207
                }
                else
                {

#line 2207
                    _S518 = false;

#line 2207
                }

#line 2207
                if(_S518)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S543)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2215
                            n_19 = - bt_2;

#line 2215
                        }
                        else
                        {

#line 2215
                            n_19 = bt_2;

#line 2215
                        }

#line 2215
                        float3 _S545 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_53);

                        float3 nt_1 = _S545 * float3(2.0f)  - float3(1.0f) ;
                        uint _S546 = mi_2 + 14U;

#line 2218
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_53->materials_0[_S546]))  * tg_3 + float3((nt_1.y * kernelContext_53->materials_0[_S546]))  * n_19 + float3(nt_1.z)  * ns_2);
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
                        n_19 = uvTg_0;

#line 2212
                    }
                    else
                    {

#line 2212
                        n_19 = n_18;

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
                    n_19 = n_18;

#line 2207
                    hasUvTg_0 = false;

#line 2207
                    uvTg_0 = _S436;

#line 2207
                }

#line 2200
            }
            else
            {

#line 2200
                n_19 = n_18;

#line 2200
                hasUvTg_0 = false;

#line 2200
                uvTg_0 = _S436;

#line 2200
            }

#line 2156
        }
        else
        {

#line 2156
            n_19 = n_18;

#line 2156
            texEmission_0 = _S506;

#line 2156
            texRM_0 = _S505;

#line 2156
            texTransMul_0 = 1.0f;

#line 2156
            texSssMul_0 = 1.0f;

#line 2156
            hasUvTg_0 = false;

#line 2156
            uvTg_0 = _S436;

#line 2156
            anisoTexVal_0 = _S507;

#line 2156
            texCoatMul_0 = 1.0f;

#line 2156
            texCoatRoughMul_0 = 1.0f;

#line 2156
            texSheenColMul_0 = _S506;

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
        float woN_0 = dot(n_19, wo_2);

#line 2226
        float3 n_20;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2227
            n_20 = normalize(n_19 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2227
        }
        else
        {

#line 2227
            n_20 = n_19;

#line 2227
        }


        float3 _S547 = float3(kernelContext_53->materials_0[mi_2 + 3U], kernelContext_53->materials_0[mi_2 + 4U], kernelContext_53->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2232
            uint _S548 = emitMask_0(_S449, kernelContext_53);

#line 2232
            uint _S549 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_53);

#line 2232
            _S509 = (_S548 & _S549) == 0U;

#line 2232
        }
        else
        {

#line 2232
            _S509 = false;

#line 2232
        }

#line 2232
        float3 le_1;

#line 2232
        if(_S509)
        {

#line 2232
            le_1 = _S436;

#line 2232
        }
        else
        {

#line 2232
            le_1 = _S547;

#line 2232
        }

#line 2232
        float3 _S550 = float3(0.0f) ;

#line 2232
        float dispersion_1;

#line 2232
        uint objMat_4;

        if(any(le_1 > _S550))
        {

            uint eb_0 = kernelContext_53->instances_0[_S450] & 16777215U;

            bool _S551 = eb_0 != 0U;

#line 2239
            if(_S551)
            {
                uint triIdx_1 = eb_0 - 1U + _S452;
                uint e_2 = triIdx_1 * 16U;

                float _S552 = max(abs(_S464), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S552, kernelContext_53->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2248
                        if(st_2->restir_1)
                        {

#line 2248
                            _S510 = _S487;

#line 2248
                        }
                        else
                        {

#line 2248
                            _S510 = false;

#line 2248
                        }

#line 2248
                        _S510 = !_S510;

#line 2248
                    }
                    else
                    {

#line 2248
                        _S510 = false;

#line 2248
                    }

#line 2248
                    if(_S510)
                    {

#line 2248
                        _S511 = kernelContext_53->params_0[int(111)] > 0U;

#line 2248
                    }
                    else
                    {

#line 2248
                        _S511 = false;

#line 2248
                    }

#line 2248
                    if(_S511)
                    {
                        if(_S552 > 9.9999997473787516e-06f)
                        {

#line 2250
                            _S512 = spHit_0 > 0.0f;

#line 2250
                        }
                        else
                        {

#line 2250
                            _S512 = false;

#line 2250
                        }

#line 2250
                        if(_S512)
                        {

#line 2250
                            float _S553 = lightTreePdf_0(triIdx_1, org_5, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_53);


                            float pl_2 = st_2->prevPTree_0 * _S553 * _S465 * _S465 / (max(kernelContext_53->emitters_0[e_2 + 12U], 1.00000000317107685e-30f) * _S552);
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
                            _S512 = _S487;

#line 2260
                        }
                        else
                        {

#line 2260
                            _S512 = false;

#line 2260
                        }

#line 2260
                        if(_S512)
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
                        float pl_3 = wB_0 * kernelContext_53->emitters_0[e_2 + 13U] * _S465 * _S465 / (kernelContext_53->emitters_0[e_2 + 12U] * _S552);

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
                float _S554 = wB_0;

#line 2236
                wB_0 = spHit_0;

#line 2236
                dispersion_1 = _S554;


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

            if(depth_4 >= 1U)
            {

#line 2267
                _S510 = (kernelContext_53->params_0[int(114)] & 4U) != 0U;

#line 2267
            }
            else
            {

#line 2267
                _S510 = false;

#line 2267
            }

#line 2267
            if(_S510)
            {

#line 2267
                _S511 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2267
            }
            else
            {

#line 2267
                _S511 = false;

#line 2267
            }

#line 2267
            if(_S511)
            {
                uint writeHalf_2 = ((kernelContext_53->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2269
                float _S555 = pf_0(115U, kernelContext_53);
                guideRecord_0(guideGrid_1, writeHalf_2, org_5, dir_7, _S555, lum_0(le_2));

#line 2267
            }

#line 2273
            float3 emitContrib_0 = thr_1 * le_2 * float3(dispersion_1) ;

#line 2273
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, emitContrib_0, kernelContext_53);

            if(alive_0)
            {
                if(_S551)
                {

#line 2277
                    objMat_4 = emitterLightGroup_0(kernelContext_53->emitters_0[(eb_0 - 1U + _S452) * 16U + 15U]);

#line 2277
                }
                else
                {

#line 2277
                    objMat_4 = 0U;

#line 2277
                }

#line 2277
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_53);

#line 2275
            }

#line 2280
            if(_S487)
            {

#line 2280
                _S512 = st_2->gi_0;

#line 2280
            }
            else
            {

#line 2280
                _S512 = false;

#line 2280
            }

#line 2280
            if(_S512)
            {


                uint _S556 = restirScratch_0(pixel_10) + 18U;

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
                    float device* _S557 = kernelContext_53->restir_0+(_S556 + objMat_4);

#line 2286
                    *_S557 = *_S557 + emitContrib_0[objMat_4];

#line 2285
                    objMat_4 = objMat_4 + 1U;

#line 2285
                }

#line 2280
            }

#line 2234
        }

#line 2289
        float metallic_3 = kernelContext_53->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_53->materials_0[mi_2 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2291
            wB_0 = clamp(kernelContext_53->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2291
        }
        else
        {

#line 2291
            wB_0 = 0.0f;

#line 2291
        }
        float ior_3 = kernelContext_53->materials_0[mi_2 + 9U];
        if(transmissionCompiled_0)
        {

#line 2293
            dispersion_1 = kernelContext_53->materials_0[mi_2 + 21U];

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
            _S510 = dispersion_1 > 0.0f;

#line 2294
        }
        else
        {

#line 2294
            _S510 = false;

#line 2294
        }

#line 2294
        if(_S510)
        {

#line 2294
            _S511 = wB_0 > 0.0f;

#line 2294
        }
        else
        {

#line 2294
            _S511 = false;

#line 2294
        }

#line 2294
        float ior_4;

#line 2294
        float lambda_2;

#line 2294
        float3 thr_2;

#line 2294
        if(_S511)
        {

#line 2300
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_53->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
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
            float _S558 = ior_4;

#line 1918
            ior_4 = dispersiveIor_0(ior_3, dispersion_1, ior_4);

#line 1918
            lambda_2 = _S558;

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
        if(_S487)
        {

#line 2311
            _S512 = st_2->gi_0;

#line 2311
        }
        else
        {

#line 2311
            _S512 = false;

#line 2311
        }

#line 2311
        if(_S512)
        {

#line 2311
            _S513 = wB_0 > 0.0f;

#line 2311
        }
        else
        {

#line 2311
            _S513 = false;

#line 2311
        }

#line 2311
        if(_S513)
        {

#line 2312
            *(kernelContext_53->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2311
        }

        float _S559 = max(rough_1 * rough_1, 0.0010000000474974513f);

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
            sss_0 = clamp(kernelContext_53->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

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
            sssRad_1 = float3(kernelContext_53->materials_0[mi_2 + 25U], kernelContext_53->materials_0[mi_2 + 26U], kernelContext_53->materials_0[mi_2 + 27U]);

#line 2317
        }
        else
        {

#line 2317
            sssRad_1 = _S436;

#line 2317
        }
        float _S560 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));
        if(sssCompiled_0)
        {

#line 2319
            _S514 = outside_1;

#line 2319
        }
        else
        {

#line 2319
            _S514 = false;

#line 2319
        }

#line 2319
        if(_S514)
        {

#line 2319
            _S515 = sss_0 > 0.0010000000474974513f;

#line 2319
        }
        else
        {

#line 2319
            _S515 = false;

#line 2319
        }

#line 2319
        if(_S515)
        {

#line 2319
            _S516 = _S560 > 9.9999997473787516e-06f;

#line 2319
        }
        else
        {

#line 2319
            _S516 = false;

#line 2319
        }

#line 2319
        if(_S516)
        {

#line 2319
            _S517 = metallic_3 < 0.99900001287460327f;

#line 2319
        }
        else
        {

#line 2319
            _S517 = false;

#line 2319
        }

#line 2319
        if(_S517)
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
            _S518 = aniso_0 > 9.9999997473787516e-05f;

#line 2325
        }
        else
        {

#line 2325
            _S518 = false;

#line 2325
        }

#line 2325
        float alphaX_1;

#line 2325
        float2 qLobe_0;

#line 2325
        if(_S518)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_20 * float3(dot(n_20, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S561 = normalize(tg_4);

#line 2332
                    T_2 = _S561;
                    B_2 = cross(n_20, _S561);

#line 2330
                }
                else
                {

#line 2337
                    basis_0(n_20, &T_2, &B_2);

#line 2330
                }

#line 2327
            }
            else
            {

#line 2342
                basis_0(n_20, &T_2, &B_2);

#line 2327
            }

#line 2344
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S562 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S563 = mapDir_1.x;

#line 2354
                    float _S564 = mapDir_1.y;

#line 2354
                    qLobe_0 = float2(cs_1 * _S563 - sn_0 * _S564, sn_0 * _S563 + cs_1 * _S564);

#line 2351
                }
                else
                {

#line 2351
                    qLobe_0 = _S562;

#line 2351
                }

#line 2351
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2347
            }
            else
            {

#line 2347
                qLobe_0 = _S562;

#line 2347
                alphaX_1 = aniso_0;

#line 2347
            }

#line 2358
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_20, tRot_0);

#line 2360
            alphaX_1 = max(mix(_S559, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2325
        }
        else
        {

#line 2366
            basis_0(n_20, &T_2, &B_2);

#line 2366
            alphaX_1 = _S559;

#line 2325
        }

#line 2368
        float _S565 = max(dot(wo_2, n_20), 9.9999997473787516e-05f);

#line 2368
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S565);
        float fSel_1 = fresnelDielectric_0(_S565, ior_4);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_3;
        (&surf_3)->alpha_5 = _S559;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S559;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_2 = ior_4;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S559 * _S559));

#line 2380
        bool _S566;
        if(kernelContext_53->params_0[int(29)] != 0U)
        {

#line 2381
            _S566 = wB_0 < 1.0f;

#line 2381
        }
        else
        {

#line 2381
            _S566 = false;

#line 2381
        }

#line 2381
        float _S567;
        if(_S566)
        {

#line 2382
            float _S568 = ggxAlbedo_0(_S565, alphaEff_0, kernelContext_53);

#line 2382
            _S567 = fSel_1 * _S568;

#line 2382
        }
        else
        {

#line 2382
            _S567 = fSel_1;

#line 2382
        }

#line 2381
        (&surf_3)->fSelEval_0 = _S567;

#line 2386
        (&surf_3)->tComp_0 = 1.0f;

#line 2386
        bool _S569;
        if(transmissionCompiled_0)
        {

#line 2387
            _S569 = kernelContext_53->params_0[int(29)] != 0U;

#line 2387
        }
        else
        {

#line 2387
            _S569 = false;

#line 2387
        }

#line 2387
        bool _S570;

#line 2387
        if(_S569)
        {

#line 2387
            _S570 = wB_0 > 0.0f;

#line 2387
        }
        else
        {

#line 2387
            _S570 = false;

#line 2387
        }

#line 2387
        bool _S571;

#line 2387
        if(_S570)
        {

#line 2387
            _S571 = rough_1 > 0.0f;

#line 2387
        }
        else
        {

#line 2387
            _S571 = false;

#line 2387
        }

#line 2387
        if(_S571)
        {

#line 2387
            float _S572 = dielectricAlbedo_0(_S565, rough_1, ior_4, outside_1, kernelContext_53);
            (&surf_3)->tComp_0 = 1.0f / max(_S572, 0.10000000149011612f);

#line 2387
        }

#line 2387
        bool _S573;

#line 2387
        bool _S574;

#line 2387
        bool _S575;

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
        float3 p_21;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2393
                coatF_0 = clamp(kernelContext_53->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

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
            float coatR_0 = clamp(kernelContext_53->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S565, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_53->params_0[int(29)] != 0U)
            {

#line 2398
                _S573 = ((&surf_3)->coat_0) > 0.0f;

#line 2398
            }
            else
            {

#line 2398
                _S573 = false;

#line 2398
            }
            if(_S573)
            {

#line 2399
                float _S576 = ggxAlbedo_0(_S565, (&surf_3)->coatAlpha_0, kernelContext_53);

#line 2399
                metallic_4 = (&surf_3)->coatP_0 * _S576;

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
                p_21 = float3(kernelContext_53->materials_0[mi_2 + 18U], kernelContext_53->materials_0[mi_2 + 19U], kernelContext_53->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2401
            }
            else
            {

#line 2401
                p_21 = _S436;

#line 2401
            }

#line 2401
            (&surf_3)->sheenColor_0 = p_21;
            float _S577 = max(p_21.x, max(p_21.y, p_21.z));
            float _S578 = max(kernelContext_53->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S578 * _S578;
            if(_S577 > 0.0f)
            {

#line 2405
                float _S579 = sheenAlbedo_0(_S565, _S578, kernelContext_53);

#line 2405
                transmission_2 = _S577 * _S579;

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
                pSssBranch_0 = clamp(kernelContext_53->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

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
            (&surf_3)->iridescenceIor_0 = max(kernelContext_53->materials_0[mi_2 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_53->materials_0[mi_2 + 44U], kernelContext_53->materials_0[mi_2 + 45U], texIridThickVal_0);
            if(pSssBranch_0 > 0.0f)
            {

#line 2409
                _S574 = metallic_3 < 1.0f;

#line 2409
            }
            else
            {

#line 2409
                _S574 = false;

#line 2409
            }

#line 2409
            if(_S574)
            {

#line 2409
                _S575 = wB_0 < 1.0f;

#line 2409
            }
            else
            {

#line 2409
                _S575 = false;

#line 2409
            }

#line 2409
            if(_S575)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S565, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_5);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_53->params_0[int(29)] != 0U)
                {

#line 2415
                    float _S580 = ggxAlbedo_0(_S565, alphaEff_0, kernelContext_53);

#line 2415
                    fSel_2 = fSel_3 * _S580;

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
            (&surf_3)->sheenColor_0 = _S436;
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
            _S573 = sssEff_0 > 0.0f;

#line 2437
        }
        else
        {

#line 2437
            _S573 = false;

#line 2437
        }

#line 2437
        float diffSurfaceShare_0;

#line 2437
        float neeSurfaceScale_0;

#line 2437
        float fSel_4;

#line 2437
        float3 n_21;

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
        if(_S573)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_3) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S581 = Rng_next_0(&rng_6);

#line 2441
            if(_S581 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2443
                thread float3 ngExit_1;

#line 2443
                thread float3 nExit_1;

#line 2443
                thread float3 rwThr_1;

#line 2443
                bool _S582 = randomWalkSss_0(_S449, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_53);
                if(!_S582)
                {

#line 2444
                    lambda_1 = lambda_2;

#line 2444
                    alive_0 = false;

#line 2444
                    thr_1 = thr_2;
                    break;
                }


                float3 _S583 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S584 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2457
                (&surf_3)->albedo_2 = _S506;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S436;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2467
                metallic_4 = 0.0f;

#line 2467
                transmission_2 = 0.0f;

#line 2467
                p_21 = _S583;

#line 2467
                n_21 = nExit_1;

#line 2467
                woL_8 = _S584;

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
                albedo_6 = _S506;

#line 2441
            }
            else
            {

#line 2472
                float _S585 = 1.0f - sssEff_0;
                float _S586 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2473
                metallic_4 = metallic_3;

#line 2473
                transmission_2 = wB_0;

#line 2473
                p_21 = p_20;

#line 2473
                n_21 = n_20;

#line 2473
                woL_8 = woL_7;

#line 2473
                pSssBranch_0 = pSssBranch_1;

#line 2473
                diffSurfaceShare_0 = _S585;

#line 2473
                neeSurfaceScale_0 = _S586;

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
            p_21 = p_20;

#line 2437
            n_21 = n_20;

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
            _S574 = kernelContext_53->params_0[int(44)] != 0U;

#line 2479
        }
        else
        {

#line 2479
            _S574 = false;

#line 2479
        }

#line 2479
        if(_S574)
        {

#line 2479
            _S575 = _S487;

#line 2479
        }
        else
        {

#line 2479
            _S575 = false;

#line 2479
        }

#line 2479
        bool _S587;

#line 2479
        if(_S575)
        {

#line 2479
            _S587 = cls_5 == 0U;

#line 2479
        }
        else
        {

#line 2479
            _S587 = false;

#line 2479
        }

#line 2479
        bool _S588;

#line 2479
        if(_S587)
        {

#line 2479
            _S588 = !st_2->gi_0;

#line 2479
        }
        else
        {

#line 2479
            _S588 = false;

#line 2479
        }

#line 2479
        bool _S589;

#line 2479
        if(_S588)
        {

#line 2479
            bool _S590 = nrcFallback_0(pixel_10, kernelContext_53);

#line 2479
            _S589 = !_S590;

#line 2479
        }
        else
        {

#line 2479
            _S589 = false;

#line 2479
        }

#line 2479
        bool _S591;
        if(_S589)
        {

#line 2480
            _S591 = metallic_4 == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S591 = false;

#line 2480
        }

#line 2480
        bool _S592;

#line 2480
        if(_S591)
        {

#line 2480
            _S592 = transmission_2 == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S592 = false;

#line 2480
        }

#line 2480
        bool _S593;

#line 2480
        if(_S592)
        {

#line 2480
            _S593 = ((&surf_3)->coat_0) == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S593 = false;

#line 2480
        }

#line 2480
        bool _S594;

#line 2480
        if(_S593)
        {

#line 2480
            _S594 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S594 = false;

#line 2480
        }

#line 2480
        bool nrcCut_0;

#line 2480
        if(_S594)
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
        bool _S595;

#line 2486
        if(restirCompiled_0)
        {

#line 2486
            _S595 = _S451;

#line 2486
        }
        else
        {

#line 2486
            _S595 = false;

#line 2486
        }

#line 2486
        bool _S596;

#line 2486
        if(_S595)
        {

#line 2486
            _S596 = kernelContext_53->params_0[int(36)] != 0U;

#line 2486
        }
        else
        {

#line 2486
            _S596 = false;

#line 2486
        }

#line 2486
        bool _S597;

#line 2486
        bool _S598;

#line 2486
        bool _S599;

#line 2486
        bool suits_0;

#line 2486
        bool _S600;

#line 2486
        bool reDI_0;

#line 2486
        bool _S601;

#line 2486
        bool hasGuideCell_0;

#line 2486
        float camDepth_0;

#line 2486
        if(_S596)
        {
            uint objMat_5 = packObjMat_0(_S449 + 1U, kernelContext_53->instances_0[_S501] + 1U);

#line 2488
            float _S602 = pf_0(11U, kernelContext_53);

#line 2488
            float _S603 = pf_0(15U, kernelContext_53);

#line 2488
            float _S604 = pf_0(19U, kernelContext_53);
            float3 camOrg_0 = float3(_S602, _S603, _S604);

#line 2489
            float _S605 = pf_0(10U, kernelContext_53);

#line 2489
            float _S606 = pf_0(14U, kernelContext_53);

#line 2489
            float _S607 = pf_0(18U, kernelContext_53);

            float _S608 = max(dot(p_21 - camOrg_0, - float3(_S605, _S606, _S607)), 0.0f);

#line 2491
            float _S609 = pf_0(3U, kernelContext_53);
            if(_S609 == 0.0f)
            {

#line 2492
                _S597 = transmission_2 == 0.0f;

#line 2492
            }
            else
            {

#line 2492
                _S597 = false;

#line 2492
            }

#line 2492
            if(_S597)
            {

#line 2492
                _S598 = sssEff_0 <= 0.0099999997764825821f;

#line 2492
            }
            else
            {

#line 2492
                _S598 = false;

#line 2492
            }

#line 2492
            if(_S598)
            {

#line 2492
                _S599 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 2492
            }
            else
            {

#line 2492
                _S599 = false;

#line 2492
            }
            if(_S599)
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
                _S600 = (kernelContext_53->params_0[int(36)] & 1U) != 0U;

#line 2494
            }
            else
            {

#line 2494
                _S600 = false;

#line 2494
            }

#line 2494
            if(_S600)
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
                _S601 = (kernelContext_53->params_0[int(36)] & 2U) != 0U;

#line 2496
            }
            else
            {

#line 2496
                _S601 = false;

#line 2496
            }

#line 2496
            if(_S601)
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
                restirGbuffer_0(pixel_10, p_21, n_21, _S608, (&surf_3)->alpha_5, objMat_5, kernelContext_53);


                if(hasGuideCell_0)
                {

#line 2502
                    thread Surface_0 _S610 = surf_3;

#line 2502
                    restirGIPrepare_0(pixel_10, objMat_5, p_21, n_21, _S608, &_S610, T_2, B_2, woL_8, &rng_6, kernelContext_53);

#line 2502
                }

#line 2499
            }
            else
            {

#line 2499
                restirClear_0(pixel_10, kernelContext_53);

#line 2499
            }

#line 2499
            objMat_4 = objMat_5;

#line 2499
            camDepth_0 = _S608;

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
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_53->params_0[int(43)] * 1759714724U);

#line 2509
        uint _S611 = recvMask_0(_S449, kernelContext_53);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_53->params_0[int(114)] & 1U) != 0U)
        {

#line 2516
            if(sssCompiled_0)
            {

#line 2516
                _S597 = pSssBranch_0 > 0.0f;

#line 2516
            }
            else
            {

#line 2516
                _S597 = false;

#line 2516
            }

#line 2516
            _S597 = !_S597;

#line 2516
        }
        else
        {

#line 2516
            _S597 = false;

#line 2516
        }
        if(_S597)
        {

#line 2517
            _S598 = metallic_4 < 0.80000001192092896f;

#line 2517
        }
        else
        {

#line 2517
            _S598 = false;

#line 2517
        }
        if(_S598)
        {

#line 2518
            _S599 = transmission_2 < 0.5f;

#line 2518
        }
        else
        {

#line 2518
            _S599 = false;

#line 2518
        }
        if(_S599)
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
            _S600 = ((&surf_3)->coat_0) == 0.0f;

#line 2520
        }
        else
        {

#line 2520
            _S600 = false;

#line 2520
        }
        if(_S600)
        {

#line 2521
            _S601 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2521
        }
        else
        {

#line 2521
            _S601 = false;

#line 2521
        }

#line 2515
        if(_S601)
        {

#line 2523
            uint readHalf_1 = (kernelContext_53->params_0[int(114)] >> 1U) & 1U;

#line 2523
            float _S612 = pf_0(115U, kernelContext_53);
            bool _S613 = guideLookup_0(guideGrid_1, readHalf_1, p_21, _S612, &gCellBase_0, &gTotalW_0);

#line 2524
            hasGuideCell_0 = _S613;

#line 2515
        }
        else
        {

#line 2515
            hasGuideCell_0 = false;

#line 2515
        }

#line 2515
        bool _S614;

#line 2527
        if(!alive_0)
        {

#line 2527
            _S614 = !reDI_0;

#line 2527
        }
        else
        {

#line 2527
            _S614 = false;

#line 2527
        }

#line 2527
        bool _S615;

#line 2527
        bool guidedUsed_0;

#line 2527
        bool refracted_0;

#line 2527
        bool _S616;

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
        uint cls_6;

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
        if(_S614)
        {


            uint treeNodes_1 = kernelContext_53->params_0[int(111)];
            uint distantCount_0 = kernelContext_53->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_21);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 2535
                _S615 = transmission_2 > 0.0f;

#line 2535
            }
            else
            {

#line 2535
                _S615 = false;

#line 2535
            }

#line 2535
            if(_S615)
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
                refracted_0 = _S559 >= 0.0020000000949949026f;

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
                float _S617 = lightTreeImportance_0(treeBase_3, 0U, p_21, nTree_0, refracted_0, kernelContext_53);

#line 2538
                qFinal_0 = _S617;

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
                    if(lobeCls_0 < _S441)
                    {
                    }
                    else
                    {

#line 2542
                        break;
                    }
                    uint o_10 = lobeCls_0 * 20U;
                    if(kernelContext_53->lights_0[o_10] != 1U)
                    {

#line 2545
                        _S616 = true;

#line 2545
                    }
                    else
                    {

#line 2545
                        _S616 = (kernelContext_53->lights_0[o_10 + 14U] & _S611) == 0U;

#line 2545
                    }

#line 2545
                    if(_S616)
                    {

#line 2546
                        lobeCls_0 = lobeCls_0 + 1U;

#line 2542
                        continue;
                    }



                    float3 col_0 = float3((as_type<float>((kernelContext_53->lights_0[o_10 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_10 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[o_10 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 7U])))));
                    if(refracted_0)
                    {

#line 2549
                        g1_0 = max(abs(dot(n_21, dWi_0)), 0.10000000149011612f);

#line 2549
                    }
                    else
                    {

#line 2549
                        g1_0 = max(dot(n_21, dWi_0), 0.0f);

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
                float _S618 = pf_0(112U, kernelContext_53);

#line 2553
                g1_0 = max(_S618, 9.9999997473787516e-05f);

#line 2553
            }
            else
            {

#line 2553
                g1_0 = 0.0f;

#line 2553
            }

            float wSum_0 = qFinal_0 + us_0 + g1_0;



            bool _S619 = wSum_0 > 0.0f;

#line 2559
            float pDistant_0;

#line 2559
            if(_S619)
            {
                float pTree_1 = qFinal_0 / wSum_0;
                float pDistant_1 = us_0 / wSum_0;
                float pEnvCat_1 = g1_0 / wSum_0;

                bool _S620 = qFinal_0 > 0.0f;

#line 2565
                if(_S620)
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
                bool _S621 = us_0 > 0.0f;

#line 2565
                if(_S621)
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
                uint _S622 = lobeCls_0 + lobeCls_1;

#line 2565
                bool _S623 = g1_0 > 0.0f;

#line 2565
                if(_S623)
                {

#line 2565
                    cls_6 = 1U;

#line 2565
                }
                else
                {

#line 2565
                    cls_6 = 0U;

#line 2565
                }

#line 2565
                uint nActive_0 = _S622 + cls_6;
                if(nActive_0 > 1U)
                {

                    float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                    if(_S620)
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
                    if(_S621)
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
                    if(_S623)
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
                    float _S624 = pEnvCat_0;

#line 2571
                    pEnvCat_0 = pDistant_0;

#line 2571
                    pDistant_0 = _S624;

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

            if(_S619)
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
                    bool _S625 = lightTreeSample_0(treeBase_3, p_21, nTree_0, refracted_0, ue_1, &taggedId_1, &leafPdf_0, kernelContext_53);
                    if(_S625)
                    {

#line 2595
                        _S616 = leafPdf_0 > 0.0f;

#line 2595
                    }
                    else
                    {

#line 2595
                        _S616 = false;

#line 2595
                    }

#line 2595
                    if(_S616)
                    {
                        float selPdf_0 = pTree_0 * leafPdf_0;
                        if((taggedId_1 & 2147483648U) != 0U)
                        {


                            uint o_11 = (taggedId_1 & 2147483647U) * 20U;
                            if((kernelContext_53->lights_0[o_11 + 14U] & _S611) != 0U)
                            {
                                float3 col_1 = float3((as_type<float>((kernelContext_53->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_11 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_53->lights_0[o_11 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 7U]))));
                                float lRadius_0 = (as_type<float>((kernelContext_53->lights_0[o_11 + 16U])));
                                float3 toL_1 = vec_0 - p_21;
                                float _S626 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_6 = sqrt(_S626);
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
                                    float _S627 = Rng_next_0(&rng_6);

#line 2614
                                    float r_11 = lRadius_0 * sqrt(_S627);
                                    float _S628 = Rng_next_0(&rng_6);

#line 2615
                                    float phi_7 = 6.2831854820251465f * _S628;
                                    thread float3 lt_0;

#line 2616
                                    thread float3 lb_0;
                                    basis_0(wi_7, &lt_0, &lb_0);

                                    float3 toS_0 = vec_0 + (lt_0 * float3(cos(phi_7))  + lb_0 * float3(sin(phi_7)) ) * float3(r_11)  - p_21;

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
                                float3 li_0 = col_1 / float3((_S626 * selPdf_0)) ;
                                uint _S629 = o_11 + 15U;

#line 2625
                                if(kernelContext_53->lights_0[_S629] != 0U)
                                {

#line 2625
                                    float _S630 = iesFactor_0(kernelContext_53->lights_0[_S629] - 1U, - wiL_7, kernelContext_53);

#line 2625
                                    w_11 = li_0 * float3(_S630) ;

#line 2625
                                }
                                else
                                {

#line 2625
                                    w_11 = li_0;

#line 2625
                                }

                                if(kernelContext_53->lights_0[o_11] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_53->lights_0[o_11 + 8U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 9U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_53->lights_0[o_11 + 11U]))) + (as_type<float>((kernelContext_53->lights_0[o_11 + 12U]))));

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
                                float c_13 = dot(n_21, wiL_7);

#line 2633
                                float3 sContrib_0;
                                if(c_13 > 0.0f)
                                {
                                    float3 _S631 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2636
                                    thread Surface_0 _S632 = surf_3;

#line 2636
                                    Lobes_0 _S633 = evalLobes_0(&_S632, woL_8, _S631, kernelContext_53);

#line 2636
                                    thread Lobes_0 l_4 = _S633;
                                    float3 _S634 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2637
                                    (&l_4)->diffuse_0 = _S634;
                                    float3 contrib_1 = thr_4 * (_S634 + (&l_4)->specular_1) * wiL_8 * float3(neeSurfaceScale_0) ;
                                    bool _S635 = any(contrib_1 > _S550);

#line 2639
                                    if(_S635)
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
                                        sDir_0 = _S436;

#line 2639
                                        w_12 = _S436;

#line 2639
                                    }

#line 2587
                                    float3 _S636 = w_12;

#line 2587
                                    ok_1 = _S635;

#line 2587
                                    w_12 = p_21;

#line 2587
                                    sContrib_0 = _S636;

#line 2587
                                    sCls_0 = cls_5;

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
                                        float3 _S637 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2650
                                        thread Surface_0 _S638 = surf_3;

#line 2650
                                        float3 _S639 = evalTransmissive_0(&_S638, woL_8, _S637);
                                        float3 ct_0 = thr_4 * _S639 * wiL_8 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S550))
                                        {

                                            float3 _S640 = offsetRayT_0(hit_2, - ng_2, _S465);

                                            float _S641 = dist_5 - 0.0010000000474974513f;

                                            if(_S451)
                                            {

#line 2659
                                                lobeCls_0 = 2U;

#line 2659
                                            }
                                            else
                                            {

#line 2659
                                                lobeCls_0 = cls_5;

#line 2659
                                            }

#line 2659
                                            haveShadow_0 = true;

#line 2659
                                            w_12 = _S640;

#line 2659
                                            sTMax_0 = _S641;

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
                                            w_12 = p_21;

#line 2652
                                            sTMax_0 = 0.0f;

#line 2652
                                            sDir_0 = _S436;

#line 2652
                                            sContrib_0 = _S436;

#line 2652
                                            sCls_0 = cls_5;

#line 2652
                                        }

#line 2648
                                    }
                                    else
                                    {

#line 2648
                                        haveShadow_0 = false;

#line 2648
                                        w_12 = p_21;

#line 2648
                                        sTMax_0 = 0.0f;

#line 2648
                                        sDir_0 = _S436;

#line 2648
                                        sContrib_0 = _S436;

#line 2648
                                        sCls_0 = cls_5;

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
                                w_11 = p_21;

#line 2603
                                sTMax_0 = 0.0f;

#line 2603
                                wiL_8 = _S436;

#line 2603
                                w_12 = _S436;

#line 2603
                                sCls_0 = cls_5;

#line 2603
                            }

#line 2598
                        }
                        else
                        {

#line 2667
                            uint e_3 = taggedId_1 * 16U;

                            if(depth_4 < 2U)
                            {

#line 2669
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2669
                            }
                            else
                            {

#line 2670
                                float _S642 = Rng_next_0(&rng_6);

#line 2670
                                float _S643 = Rng_next_0(&rng_6);

#line 2670
                                qLobe_0 = float2(_S642, _S643);

#line 2669
                            }

                            float su_1 = sqrt(qLobe_0.x);
                            float3 a_9 = float3(kernelContext_53->emitters_0[e_3], kernelContext_53->emitters_0[e_3 + 1U], kernelContext_53->emitters_0[e_3 + 2U]);
                            float3 b_4 = float3(kernelContext_53->emitters_0[e_3 + 3U], kernelContext_53->emitters_0[e_3 + 4U], kernelContext_53->emitters_0[e_3 + 5U]);
                            float3 cVert_0 = float3(kernelContext_53->emitters_0[e_3 + 6U], kernelContext_53->emitters_0[e_3 + 7U], kernelContext_53->emitters_0[e_3 + 8U]);
                            float _S644 = qLobe_0.y;

                            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_4 * float3((su_1 * (1.0f - _S644)))  + cVert_0 * float3((su_1 * _S644))  - p_21;
                            float d2_1 = dot(toL_2, toL_2);
                            float dist_8 = sqrt(max(d2_1, 9.999999960041972e-13f));
                            float3 wi_8 = toL_2 / float3(dist_8) ;
                            float cosi_5 = dot(n_21, wi_8);
                            float cosl_1 = abs(dot(normalize(cross(b_4 - a_9, cVert_0 - a_9)), - wi_8));
                            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_53->emitters_0[e_3 + 15U]);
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
                                refracted_1 = ((as_type<uint>((kernelContext_53->emitters_0[e_3 + 14U]))) & _S611) != 0U;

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
                                float pl_4 = selPdf_0 * d2_1 / (max(kernelContext_53->emitters_0[e_3 + 12U], 1.00000000317107685e-30f) * cosl_1);
                                float3 wiL_9 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2687
                                thread Surface_0 _S645 = surf_3;

#line 2687
                                float _S646 = reflectivePdf_0(&_S645, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 2691
                                    float _S647 = 0.5f * _S646;

#line 2691
                                    float _S648 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_8);

#line 2691
                                    dist_5 = _S647 + 0.5f * _S648;

#line 2690
                                }
                                else
                                {

#line 2690
                                    dist_5 = _S646;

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
                                    float _S649 = pl_4 * pl_4;

#line 2693
                                    wl_0 = _S649 / max(_S649 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2693
                                }
                                float3 leE_0 = float3(kernelContext_53->emitters_0[e_3 + 9U], kernelContext_53->emitters_0[e_3 + 10U], kernelContext_53->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2694
                                thread Surface_0 _S650 = surf_3;

#line 2694
                                Lobes_0 _S651 = evalLobes_0(&_S650, woL_8, wiL_9, kernelContext_53);
                                thread Lobes_0 l_5 = _S651;
                                float3 _S652 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2696
                                (&l_5)->diffuse_0 = _S652;
                                float3 contrib_2 = thr_4 * (_S652 + (&l_5)->specular_1) * leE_0 * float3((wl_0 * neeSurfaceScale_0 / max(pl_4, 1.00000000317107685e-30f))) ;
                                bool _S653 = any(contrib_2 > _S550);

#line 2698
                                if(_S653)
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
                                    wiL_8 = _S436;

#line 2698
                                    w_12 = _S436;

#line 2698
                                }

#line 2698
                                haveShadow_0 = _S653;

#line 2684
                            }
                            else
                            {

#line 2684
                                haveShadow_0 = false;

#line 2684
                                sTMax_0 = 0.0f;

#line 2684
                                wiL_8 = _S436;

#line 2684
                                w_12 = _S436;

#line 2684
                            }

#line 2684
                            ok_1 = haveShadow_0;

#line 2684
                            w_11 = p_21;

#line 2684
                            sCls_0 = cls_5;

#line 2598
                        }

#line 2595
                    }
                    else
                    {

#line 2595
                        ok_1 = false;

#line 2595
                        w_11 = p_21;

#line 2595
                        sTMax_0 = 0.0f;

#line 2595
                        wiL_8 = _S436;

#line 2595
                        w_12 = _S436;

#line 2595
                        sCls_0 = cls_5;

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

                        float _S654 = Rng_next_0(&rng_6);

#line 2713
                        float _S655 = _S654 * us_0;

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
                            if(lobeCls_1 < _S441)
                            {
                            }
                            else
                            {

#line 2717
                                chosenW_0 = dist_5;

#line 2717
                                cls_6 = lobeCls_0;

#line 2717
                                break;
                            }
                            uint o_12 = lobeCls_1 * 20U;
                            if(kernelContext_53->lights_0[o_12] != 1U)
                            {

#line 2720
                                _S616 = true;

#line 2720
                            }
                            else
                            {

#line 2720
                                _S616 = (kernelContext_53->lights_0[o_12 + 14U] & _S611) == 0U;

#line 2720
                            }

#line 2720
                            if(_S616)
                            {

#line 2721
                                lobeCls_1 = lobeCls_1 + 1U;

#line 2717
                                continue;
                            }



                            float3 col_2 = float3((as_type<float>((kernelContext_53->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_12 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 7U])))));
                            if(refracted_0)
                            {

#line 2724
                                chosenW_0 = max(abs(dot(n_21, dWi_1)), 0.10000000149011612f);

#line 2724
                            }
                            else
                            {

#line 2724
                                chosenW_0 = max(dot(n_21, dWi_1), 0.0f);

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


                            if(_S655 <= accW_0)
                            {

#line 2731
                                chosenW_0 = w_13;

#line 2731
                                cls_6 = lobeCls_1;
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
                            uint o_13 = cls_6 * 20U;
                            float selPdf_1 = pDistant_0 * (chosenW_0 / us_0);
                            float3 col_3 = float3((as_type<float>((kernelContext_53->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_13 + 4U])))) ;
                            float3 wi_9 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 7U])))));
                            float lRadius_1 = (as_type<float>((kernelContext_53->lights_0[o_13 + 16U])));
                            if(lRadius_1 > 9.9999997473787516e-06f)
                            {
                                float cosMax_0 = cos(min(lRadius_1, 1.5697963237762451f));
                                float _S656 = Rng_next_0(&rng_6);

#line 2744
                                float cosT_3 = mix(cosMax_0, 1.0f, _S656);
                                float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                                float _S657 = Rng_next_0(&rng_6);

#line 2746
                                float phi_8 = 6.2831854820251465f * _S657;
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
                            float c_14 = dot(n_21, wiL_7);
                            if(c_14 > 0.0f)
                            {
                                float3 _S658 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2755
                                thread Surface_0 _S659 = surf_3;

#line 2755
                                Lobes_0 _S660 = evalLobes_0(&_S659, woL_8, _S658, kernelContext_53);

#line 2755
                                thread Lobes_0 l_6 = _S660;
                                float3 _S661 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2756
                                (&l_6)->diffuse_0 = _S661;
                                float3 contrib_3 = thr_4 * (_S661 + (&l_6)->specular_1) * li_1 * float3(neeSurfaceScale_0) ;
                                bool _S662 = any(contrib_3 > _S550);

#line 2758
                                if(_S662)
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
                                    wiL_8 = _S436;

#line 2758
                                    w_11 = _S436;

#line 2758
                                }

#line 2587
                                float3 _S663 = w_11;

#line 2587
                                ok_1 = _S662;

#line 2587
                                w_11 = p_21;

#line 2587
                                w_12 = _S663;

#line 2587
                                sCls_0 = cls_5;

#line 2753
                            }
                            else
                            {

#line 2767
                                if(refracted_0)
                                {

#line 2767
                                    _S616 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2767
                                }
                                else
                                {

#line 2767
                                    _S616 = false;

#line 2767
                                }

#line 2767
                                if(_S616)
                                {
                                    float3 _S664 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2769
                                    thread Surface_0 _S665 = surf_3;

#line 2769
                                    float3 _S666 = evalTransmissive_0(&_S665, woL_8, _S664);
                                    float3 ct_1 = thr_4 * _S666 * li_1 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S550))
                                    {

                                        float3 _S667 = offsetRayT_0(hit_2, - ng_2, _S465);



                                        if(_S451)
                                        {

#line 2778
                                            sCls_0 = 2U;

#line 2778
                                        }
                                        else
                                        {

#line 2778
                                            sCls_0 = cls_5;

#line 2778
                                        }

#line 2778
                                        ok_1 = true;

#line 2778
                                        w_11 = _S667;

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
                                        w_11 = p_21;

#line 2771
                                        sTMax_0 = 0.0f;

#line 2771
                                        wiL_8 = _S436;

#line 2771
                                        w_12 = _S436;

#line 2771
                                        sCls_0 = cls_5;

#line 2771
                                    }

#line 2767
                                }
                                else
                                {

#line 2767
                                    ok_1 = false;

#line 2767
                                    w_11 = p_21;

#line 2767
                                    sTMax_0 = 0.0f;

#line 2767
                                    wiL_8 = _S436;

#line 2767
                                    w_12 = _S436;

#line 2767
                                    sCls_0 = cls_5;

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
                            w_11 = p_21;

#line 2734
                            sTMax_0 = 0.0f;

#line 2734
                            wiL_8 = _S436;

#line 2734
                            w_12 = _S436;

#line 2734
                            sCls_0 = cls_5;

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
                            _S616 = pEnvCat_0 > 0.0f;

#line 2783
                        }
                        else
                        {

#line 2783
                            _S616 = false;

#line 2783
                        }

#line 2783
                        if(_S616)
                        {

                            if(depth_4 < 2U)
                            {

#line 2786
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2786
                            }
                            else
                            {

#line 2787
                                float _S668 = Rng_next_0(&rng_6);

#line 2787
                                float _S669 = Rng_next_0(&rng_6);

#line 2787
                                qLobe_0 = float2(_S668, _S669);

#line 2786
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_0;
                            thread float3 leE_1;

#line 2791
                            float3 _S670 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_0, &leE_1, kernelContext_53);

                            float cosi_6 = dot(n_21, _S670);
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
                                float3 wiL_10 = float3(dot(_S670, T_2), dot(_S670, B_2), cosi_6);

#line 2797
                                thread Surface_0 _S671 = surf_3;

#line 2797
                                float _S672 = reflectivePdf_0(&_S671, woL_8, wiL_10);


                                if(hasGuideCell_0)
                                {

#line 2801
                                    float _S673 = 0.5f * _S672;

#line 2801
                                    float _S674 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S670);

#line 2801
                                    dist_5 = _S673 + 0.5f * _S674;

#line 2800
                                }
                                else
                                {

#line 2800
                                    dist_5 = _S672;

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
                                    float _S675 = pl_5 * pl_5;

#line 2803
                                    wl_0 = _S675 / max(_S675 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2803
                                }

#line 2803
                                thread Surface_0 _S676 = surf_3;

#line 2803
                                Lobes_0 _S677 = evalLobes_0(&_S676, woL_8, wiL_10, kernelContext_53);
                                thread Lobes_0 l_7 = _S677;
                                float3 _S678 = (&l_7)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2805
                                (&l_7)->diffuse_0 = _S678;
                                float3 contrib_4 = thr_4 * (_S678 + (&l_7)->specular_1) * leE_1 * float3((wl_0 * neeSurfaceScale_0 / max(pl_5, 1.00000000317107685e-30f))) ;
                                bool _S679 = any(contrib_4 > _S550);

#line 2807
                                if(_S679)
                                {

#line 2807
                                    chosenW_0 = 1.00000001504746622e+30f;

#line 2807
                                    wiL_7 = _S670;

#line 2807
                                    w_11 = contrib_4;

#line 2807
                                }
                                else
                                {

#line 2807
                                    chosenW_0 = 0.0f;

#line 2807
                                    wiL_7 = _S436;

#line 2807
                                    w_11 = _S436;

#line 2807
                                }

#line 2807
                                ok_1 = _S679;

#line 2794
                            }
                            else
                            {

#line 2794
                                ok_1 = false;

#line 2794
                                chosenW_0 = 0.0f;

#line 2794
                                wiL_7 = _S436;

#line 2794
                                w_11 = _S436;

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
                            wiL_7 = _S436;

#line 2783
                            w_11 = _S436;

#line 2783
                        }

#line 2587
                        float3 _S680 = w_11;

#line 2587
                        w_11 = p_21;

#line 2587
                        sTMax_0 = chosenW_0;

#line 2587
                        wiL_8 = wiL_7;

#line 2587
                        w_12 = _S680;

#line 2587
                        sCls_0 = cls_5;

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
                        shadowOut_0->org_4 = w_11;
                        shadowOut_0->tmax_1 = sTMax_0;
                        shadowOut_0->dir_6 = wiL_8;

#line 2825
                        float3 _S681 = clampIndirect_0(depth_4, w_12, kernelContext_53);
                        shadowOut_0->contrib_0 = _S681;

#line 2820
                    }
                    else
                    {

#line 2820
                        bool _S682 = occluded_0(w_11, wiL_8, sTMax_0, kernelContext_53);

#line 2830
                        if(!_S682)
                        {

#line 2830
                            Parts_add_0(&st_2->parts_0, depth_4, sCls_0, w_12, kernelContext_53);



                            if(depth_4 >= 1U)
                            {

#line 2834
                                _S616 = (kernelContext_53->params_0[int(114)] & 4U) != 0U;

#line 2834
                            }
                            else
                            {

#line 2834
                                _S616 = false;

#line 2834
                            }

#line 2834
                            if(_S616)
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
                                uint writeHalf_3 = ((kernelContext_53->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S683 = max(lum_0(thr_4), 9.9999997473787516e-05f);

#line 2837
                                float _S684 = pf_0(115U, kernelContext_53);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_5, dir_7, _S684, lum_0(w_12) / _S683);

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
                if(lobeCls_0 < _S441)
                {
                }
                else
                {

#line 2849
                    break;
                }
                uint o_14 = lobeCls_0 * 20U;
                float3 col_4 = float3((as_type<float>((kernelContext_53->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_14 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_53->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 7U]))));
                bool virt_0 = kernelContext_53->lights_0[o_14] == 3U;
                if(virt_0)
                {

#line 2855
                    if(alive_0)
                    {

#line 2855
                        _S615 = _S451;

#line 2855
                    }
                    else
                    {

#line 2855
                        _S615 = false;

#line 2855
                    }

#line 2855
                    _S615 = !_S615;

#line 2855
                }
                else
                {

#line 2855
                    _S615 = false;

#line 2855
                }

#line 2855
                if(_S615)
                {

#line 2856
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2849
                    continue;
                }

#line 2857
                if((kernelContext_53->lights_0[o_14 + 14U] & _S611) == 0U)
                {

#line 2858
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2849
                    continue;
                }

#line 2859
                float lRadius_2 = (as_type<float>((kernelContext_53->lights_0[o_14 + 16U])));



                if(kernelContext_53->lights_0[o_14] == 1U)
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
                    if(kernelContext_53->lights_0[o_14] == 1U)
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
                    float3 toL_3 = vec_1 - p_21;
                    float _S685 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_9 = sqrt(_S685);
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
                        float _S686 = Rng_next_0(&rng_6);

#line 2889
                        float r_12 = lRadius_2 * sqrt(_S686);
                        float _S687 = Rng_next_0(&rng_6);

#line 2890
                        float phi_10 = 6.2831854820251465f * _S687;
                        thread float3 lt_3;

#line 2891
                        thread float3 lb_3;
                        basis_0(wi_11, &lt_3, &lb_3);

                        float3 toS_1 = vec_1 + (lt_3 * float3(cos(phi_10))  + lb_3 * float3(sin(phi_10)) ) * float3(r_12)  - p_21;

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
                    float3 li_2 = col_4 / float3(_S685) ;
                    uint _S688 = o_14 + 15U;

#line 2900
                    if(kernelContext_53->lights_0[_S688] != 0U)
                    {

#line 2900
                        float _S689 = iesFactor_0(kernelContext_53->lights_0[_S688] - 1U, - wiL_7, kernelContext_53);

#line 2900
                        w_11 = li_2 * float3(_S689) ;

#line 2900
                    }
                    else
                    {

#line 2900
                        w_11 = li_2;

#line 2900
                    }

                    if(kernelContext_53->lights_0[o_14] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_53->lights_0[o_14 + 8U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 9U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_53->lights_0[o_14 + 11U]))) + (as_type<float>((kernelContext_53->lights_0[o_14 + 12U]))));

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
                float c_15 = dot(n_21, wiL_7);
                if(c_15 > 0.0f)
                {

#line 2910
                    bool _S690 = occluded_0(p_21, wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_53);


                    if(alive_0)
                    {

#line 2913
                        haveShadow_0 = _S451;

#line 2913
                    }
                    else
                    {

#line 2913
                        haveShadow_0 = false;

#line 2913
                    }
                    bool _S691 = !_S690;

#line 2914
                    if(_S691)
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
                        float3 _S692 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 2916
                        thread Surface_0 _S693 = surf_3;

#line 2916
                        Lobes_0 _S694 = evalLobes_0(&_S693, woL_8, _S692, kernelContext_53);

#line 2916
                        thread Lobes_0 l_8 = _S694;
                        float3 _S695 = (&l_8)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2917
                        (&l_8)->diffuse_0 = _S695;
                        float3 cd_1 = thr_4 * _S695 * w_11 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_4 * (&l_8)->specular_1 * w_11 * float3(neeSurfaceScale_0) ;
                        if(_S691)
                        {

#line 2920
                            _S616 = !virt_0;

#line 2920
                        }
                        else
                        {

#line 2920
                            _S616 = false;

#line 2920
                        }

#line 2920
                        if(_S616)
                        {

#line 2920
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_53);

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
                            if(_S690)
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
                            uint _S696 = kernelContext_53->lights_0[o_14 + 13U];

#line 2927
                            float3 _S697 = float3(c_15) ;

#line 2927
                            float3 _S698 = cd_1 / _S697;

#line 2927
                            float3 _S699 = cs_2 / _S697;

#line 2927
                            if(_S690)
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
                            if(_S690)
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
                            addSlot_0(pixel_10, _S696, _S698, _S699, wiL_7, pTree_0, pEnvCat_0, kernelContext_53);
                            if(_S691)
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
                                addLightGroup_0(pixel_10, kernelContext_53->lights_0[o_14 + 17U], cd_1 + cs_2, kernelContext_53);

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
                        _S616 = transmission_2 > 0.0f;

#line 2933
                    }
                    else
                    {

#line 2933
                        _S616 = false;

#line 2933
                    }

#line 2933
                    if(_S616)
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
                        ok_1 = _S559 >= 0.0020000000949949026f;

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
                        bool _S700 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S465), wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_53);


                        if(!_S700)
                        {
                            float3 _S701 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 2938
                            thread Surface_0 _S702 = surf_3;

#line 2938
                            float3 _S703 = evalTransmissive_0(&_S702, woL_8, _S701);
                            float3 ct_2 = thr_4 * _S703 * w_11 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S550))
                            {

#line 2941
                                if(_S451)
                                {

#line 2941
                                    lobeCls_1 = 2U;

#line 2941
                                }
                                else
                                {

#line 2941
                                    lobeCls_1 = cls_5;

#line 2941
                                }

#line 2941
                                Parts_add_0(&st_2->parts_0, depth_4, lobeCls_1, ct_2, kernelContext_53);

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
                _S615 = reDI_0;

#line 2946
            }
            else
            {

#line 2946
                _S615 = false;

#line 2946
            }

#line 2946
            if(_S615)
            {

#line 2946
                thread Surface_0 _S704 = surf_3;

#line 2946
                RestirPick_0 _S705 = restirDI_0(pixel_10, _S611, objMat_4, p_21, n_21, camDepth_0, &_S704, T_2, B_2, woL_8, &rng_6, kernelContext_53);


                if(_S705.valid_0)
                {


                    uint _S706 = _S705.e_1 - 1U;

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
                    bool _S707 = restirLight_0(_S706, _S611, _S705.x_9, p_21, n_21, &wi_12, &dist_11, &cosi_7, &g_4, &plsa_5, kernelContext_53);


                    bool _S708 = !_S705.occ_0;

#line 2955
                    if(_S708)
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
                        thread Surface_0 _S709 = surf_3;

#line 2957
                        float _S710 = restirMis_0(&_S709, woL_8, wiL_11, plsa_5);

#line 2957
                        thread Surface_0 _S711 = surf_3;

#line 2957
                        Lobes_0 _S712 = evalLobes_0(&_S711, woL_8, wiL_11, kernelContext_53);

#line 2957
                        float3 _S713 = float3((_S710 * _S705.W_0)) ;


                        float3 cd_2 = thr_4 * _S712.diffuse_0 * g_4 * _S713;
                        float3 cs_3 = thr_4 * _S712.specular_1 * g_4 * _S713;
                        if(_S708)
                        {
                            float3 _S714 = cd_2 + cs_3;

#line 2964
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, _S714, cd_2, cs_3, kernelContext_53);
                            if(alive_0)
                            {

#line 2965
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_53->emitters_0[_S706 * 16U + 15U]), _S714, kernelContext_53);

#line 2965
                            }

#line 2962
                        }

#line 2968
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S705.occ_0)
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
                            float3 _S715 = cd_2 / float3(cosi_7) ;

#line 2973
                            float3 _S716 = cs_3 / float3(cosi_7) ;

#line 2973
                            float3 _S717 = wi_12;

#line 2973
                            if(_S705.occ_0)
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
                            if(_S705.occ_0)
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
                            addSlot_0(pixel_10, 3U, _S715, _S716, _S717, us_0, g1_0, kernelContext_53);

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
                _S616 = !reDI_0;

#line 2982
            }
            else
            {

#line 2982
                _S616 = false;

#line 2982
            }

#line 2982
            if(_S616)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_4 < 2U)
                {

#line 2986
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2986
                }
                else
                {

#line 2987
                    float _S718 = Rng_next_0(&rng_6);

#line 2987
                    float _S719 = Rng_next_0(&rng_6);

#line 2987
                    qLobe_0 = float2(_S718, _S719);

#line 2986
                }


                float ub_1 = qLobe_0.y;

                uint e_4 = sampleAlias_0(kernelContext_53->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_10 = float3(kernelContext_53->emitters_0[e_4], kernelContext_53->emitters_0[e_4 + 1U], kernelContext_53->emitters_0[e_4 + 2U]);
                float3 b_5 = float3(kernelContext_53->emitters_0[e_4 + 3U], kernelContext_53->emitters_0[e_4 + 4U], kernelContext_53->emitters_0[e_4 + 5U]);
                float3 cVert_1 = float3(kernelContext_53->emitters_0[e_4 + 6U], kernelContext_53->emitters_0[e_4 + 7U], kernelContext_53->emitters_0[e_4 + 8U]);
                float su_2 = sqrt(qLobe_0.x);


                float3 toL_4 = a_10 * float3((1.0f - su_2))  + b_5 * float3((su_2 * (1.0f - ub_1)))  + cVert_1 * float3((su_2 * ub_1))  - p_21;
                float d2_2 = dot(toL_4, toL_4);
                float dist_12 = sqrt(d2_2);
                float3 wi_13 = toL_4 / float3(dist_12) ;
                float cosi_8 = dot(n_21, wi_13);
                float cosl_2 = dot(normalize(cross(b_5 - a_10, cVert_1 - a_10)), - wi_13);
                uint _S720 = e_4 + 15U;

#line 3004
                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_53->emitters_0[_S720]);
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
                    refracted_1 = ((as_type<uint>((kernelContext_53->emitters_0[e_4 + 14U]))) & _S611) != 0U;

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
                    bool _S721 = occluded_0(p_21, wi_13, dist_12 * 0.99900001287460327f, kernelContext_53);


                    if(alive_0)
                    {

#line 3008
                        haveShadow_0 = _S451;

#line 3008
                    }
                    else
                    {

#line 3008
                        haveShadow_0 = false;

#line 3008
                    }
                    bool _S722 = !_S721;

#line 3009
                    bool _S723;

#line 3009
                    if(_S722)
                    {

#line 3009
                        _S723 = true;

#line 3009
                    }
                    else
                    {

#line 3009
                        _S723 = haveShadow_0;

#line 3009
                    }

#line 3009
                    if(_S723)
                    {
                        float pl_6 = (1.0f - envPickP_0) * kernelContext_53->emitters_0[e_4 + 13U] * d2_2 / (kernelContext_53->emitters_0[e_4 + 12U] * cosl_2);
                        float3 wiL_12 = float3(dot(wi_13, T_2), dot(wi_13, B_2), cosi_8);

#line 3012
                        thread Surface_0 _S724 = surf_3;

#line 3012
                        float _S725 = reflectivePdf_0(&_S724, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3014
                            us_0 = 1.0f;

#line 3014
                        }
                        else
                        {

#line 3014
                            float _S726 = pl_6 * pl_6;

#line 3014
                            us_0 = _S726 / (_S726 + _S725 * _S725);

#line 3014
                        }
                        float3 leE_2 = float3(kernelContext_53->emitters_0[e_4 + 9U], kernelContext_53->emitters_0[e_4 + 10U], kernelContext_53->emitters_0[e_4 + 11U]) * float3(sp_2) ;

#line 3015
                        thread Surface_0 _S727 = surf_3;

#line 3015
                        Lobes_0 _S728 = evalLobes_0(&_S727, woL_8, wiL_12, kernelContext_53);
                        thread Lobes_0 l_9 = _S728;
                        float3 _S729 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3017
                        (&l_9)->diffuse_0 = _S729;

#line 3017
                        float3 _S730 = float3(pl_6) ;
                        float3 cd_3 = thr_4 * _S729 * leE_2 / _S730 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_4 * (&l_9)->specular_1 * leE_2 / _S730 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S722)
                        {

#line 3020
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_53);

#line 3020
                        }

                        if(haveShadow_0)
                        {
                            float3 _S731 = cd_3 + cs_4;

#line 3024
                            float vv_1 = lum_0(_S731);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S721)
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
                            float3 _S732 = float3(cosi_8) ;
                            float3 _S733 = cd_3 / _S732;

#line 3027
                            float3 _S734 = cs_4 / _S732;

#line 3027
                            if(_S721)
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
                            if(_S721)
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
                            addSlot_0(pixel_10, 3U, _S733, _S734, wi_13, pTree_0, pEnvCat_0, kernelContext_53);
                            if(_S722)
                            {

#line 3028
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_53->emitters_0[_S720]), _S731, kernelContext_53);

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

                if(depth_4 < 2U)
                {

#line 3038
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 3038
                }
                else
                {

#line 3039
                    float _S735 = Rng_next_0(&rng_6);

#line 3039
                    float _S736 = Rng_next_0(&rng_6);

#line 3039
                    qLobe_0 = float2(_S735, _S736);

#line 3038
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_1;
                thread float3 leE_3;

#line 3043
                float3 _S737 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_1, &leE_3, kernelContext_53);

                float cosi_9 = dot(n_21, _S737);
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
                    bool _S738 = occluded_0(p_21, _S737, 1.00000001504746622e+30f, kernelContext_53);


                    if(alive_0)
                    {

#line 3049
                        haveShadow_0 = _S451;

#line 3049
                    }
                    else
                    {

#line 3049
                        haveShadow_0 = false;

#line 3049
                    }
                    bool _S739 = !_S738;

#line 3050
                    if(_S739)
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
                        float3 wiL_13 = float3(dot(_S737, T_2), dot(_S737, B_2), cosi_9);

#line 3053
                        thread Surface_0 _S740 = surf_3;

#line 3053
                        float _S741 = reflectivePdf_0(&_S740, woL_8, wiL_13);

                        if(nrcCut_0)
                        {

#line 3055
                            us_0 = 1.0f;

#line 3055
                        }
                        else
                        {

#line 3055
                            float _S742 = pl_7 * pl_7;

#line 3055
                            us_0 = _S742 / (_S742 + _S741 * _S741);

#line 3055
                        }

#line 3055
                        thread Surface_0 _S743 = surf_3;

#line 3055
                        Lobes_0 _S744 = evalLobes_0(&_S743, woL_8, wiL_13, kernelContext_53);
                        thread Lobes_0 l_10 = _S744;
                        float3 _S745 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3057
                        (&l_10)->diffuse_0 = _S745;

#line 3057
                        float3 _S746 = float3(pl_7) ;
                        float3 cd_4 = thr_4 * _S745 * leE_3 / _S746 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_4 * (&l_10)->specular_1 * leE_3 / _S746 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S739)
                        {

#line 3060
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_53);

#line 3060
                        }

                        if(haveShadow_0)
                        {
                            float3 _S747 = cd_4 + cs_5;

#line 3064
                            float vv_2 = lum_0(_S747);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S738)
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
                            if(kernelContext_53->params_0[int(41)] == 0U)
                            {

#line 3067
                                float3 _S748 = float3(cosi_9) ;
                                float3 _S749 = cd_4 / _S748;

#line 3068
                                float3 _S750 = cs_5 / _S748;

#line 3068
                                if(_S738)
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
                                if(_S738)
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
                                addSlot_0(pixel_10, 3U, _S749, _S750, _S737, pTree_0, pEnvCat_0, kernelContext_53);

#line 3067
                            }

                            if(_S739)
                            {

#line 3069
                                addLightGroup_0(pixel_10, kernelContext_53->params_0[int(110)] & 7U, _S747, kernelContext_53);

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

            float3 _S751 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3080
            float3 _S752 = nrcQuery_0(p_21, n_21, kernelContext_53);

#line 3080
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S751 * _S752, kernelContext_53);

#line 3080
            lambda_1 = lambda_2;

#line 3080
            alive_0 = false;

#line 3080
            thr_1 = thr_4;

            break;
        }



        bool _S753 = depth_4 < 2U;
        if(_S753)
        {

#line 3088
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 3088
        }
        else
        {

#line 3089
            float _S754 = Rng_next_0(&rng_6);

#line 3089
            float _S755 = Rng_next_0(&rng_6);

#line 3089
            qLobe_0 = float2(_S754, _S755);

#line 3088
        }

        float lobe_0 = qLobe_0.x;

#line 3090
        float2 qBsdf_0;

        if(_S753)
        {

#line 3092
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 3092
        }
        else
        {

#line 3093
            float _S756 = Rng_next_0(&rng_6);

#line 3093
            float _S757 = Rng_next_0(&rng_6);

#line 3093
            qBsdf_0 = float2(_S756, _S757);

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
            _S615 = pSssBranch_0 > 0.0f;

#line 3104
        }
        else
        {

#line 3104
            _S615 = false;

#line 3104
        }

#line 3104
        if(_S615)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_4;
            float _S758 = pBase_0 * (1.0f - metallic_4);

#line 3112
            float pTrans_0 = _S758 * transmission_2;
            float pSpec_0 = _S758 * (1.0f - transmission_2) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_0 = dot(woL_8, h_13);
                float3 wiL_14 = float3((2.0f * woh_0))  * h_13 - woL_8;
                float _S759 = wiL_14.z;
                float3 _S760 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S759, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3121
                ok_0 = _S759 > 0.0f;

#line 3121
                refracted_1 = false;

#line 3121
                wiL_7 = wiL_14;

#line 3121
                lobeCls_0 = 1U;

#line 3121
                w_11 = _S760;

#line 3115
            }
            else
            {

#line 3123
                float _S761 = pCoat_0 + pSheen_0;

#line 3123
                if(uLobe_0 < _S761)
                {
                    float3 wiL_15 = cosineLocal_0(u1_7, u2_7);

                    float _S762 = wiL_15.z;

#line 3127
                    float3 _S763 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S762, normalize(woL_8 + wiL_15).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S762 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3127
                    ok_0 = true;

#line 3127
                    refracted_1 = false;

#line 3127
                    wiL_7 = wiL_15;

#line 3127
                    lobeCls_0 = 1U;

#line 3127
                    w_11 = _S763;

#line 3123
                }
                else
                {



                    float _S764 = _S761 + pMetal_0;

#line 3129
                    if(uLobe_0 < _S764)
                    {
                        float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S559, u1_7, u2_7);
                        float woh_1 = dot(woL_8, h_14);
                        float3 wiL_16 = float3((2.0f * woh_1))  * h_14 - woL_8;
                        bool _S765 = (wiL_16.z) > 0.0f;
                        float3 _S766 = schlick_0(albedo_6, woh_1);

#line 3135
                        float _S767 = woL_8.z;

#line 3135
                        thread Surface_0 _S768 = surf_3;

#line 3135
                        float3 _S769 = multiscatterFactor_0(&_S768, _S767, kernelContext_53);

#line 3135
                        float3 _S770 = _S766 * _S769 * float3(G1Aniso_0(wiL_16, alphaX_1, _S559))  * float3(coatBaseScale_0) ;

#line 3135
                        ok_0 = _S765;

#line 3135
                        refracted_1 = false;

#line 3135
                        wiL_7 = wiL_16;

#line 3135
                        lobeCls_0 = 1U;

#line 3135
                        w_11 = _S770;

#line 3129
                    }
                    else
                    {

#line 3137
                        float _S771 = _S764 + pTrans_0;

#line 3137
                        if(uLobe_0 < _S771)
                        {
                            float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S559, u1_7, u2_7);
                            float woh_2 = dot(woL_8, h_15);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_17 = float3((2.0f * woh_2))  * h_15 - woL_8;

                                float3 _S772 = float3((G1Aniso_0(wiL_17, alphaX_1, _S559) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3145
                                ok_0 = (wiL_17.z) > 0.0f;

#line 3145
                                refracted_1 = false;

#line 3145
                                wiL_7 = wiL_17;

#line 3145
                                lobeCls_0 = 1U;

#line 3145
                                w_11 = _S772;

#line 3141
                            }
                            else
                            {

#line 3149
                                float r_13 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_13 * r_13 * (1.0f - woh_2 * woh_2);

#line 3150
                                float3 _S773 = float3(r_13) ;
                                float3 wiL_18 = - woL_8 * _S773 + float3((r_13 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_15;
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


                                float3 _S774 = albedo_6 * float3(G1Aniso_0(wiL_18, alphaX_1, _S559))  * _S773 * _S773 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3155
                                ok_0 = guidedUsed_0;

#line 3155
                                refracted_1 = true;

#line 3155
                                wiL_7 = wiL_18;

#line 3155
                                lobeCls_0 = 2U;

#line 3155
                                w_11 = _S774;

#line 3141
                            }

#line 3137
                        }
                        else
                        {

#line 3158
                            if(uLobe_0 < (_S771 + pSpec_0))
                            {
                                float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S559, u1_7, u2_7);
                                float woh_3 = dot(woL_8, h_16);
                                float3 wiL_19 = float3((2.0f * woh_3))  * h_16 - woL_8;

                                float3 _S775 = float3((fresnelDielectric_0(woh_3, ior_4) / fSel_4 * G1Aniso_0(wiL_19, alphaX_1, _S559) * coatBaseScale_0)) ;

#line 3164
                                ok_0 = (wiL_19.z) > 0.0f;

#line 3164
                                wiL_7 = wiL_19;

#line 3164
                                lobeCls_0 = 1U;

#line 3164
                                w_11 = _S775;

#line 3158
                            }
                            else
                            {

#line 3168
                                float3 _S776 = cosineLocal_0(u1_7, u2_7);
                                float3 _S777 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3169
                                ok_0 = true;

#line 3169
                                wiL_7 = _S776;

#line 3169
                                lobeCls_0 = 0U;

#line 3169
                                w_11 = _S777;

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
                if(_S753)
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
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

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
                    if(_S753)
                    {

#line 3182
                        qFinal_0 = qLayer_0.x;

#line 3182
                    }
                    else
                    {

#line 3182
                        float _S778 = Rng_next_0(&rng_6);

#line 3182
                        qFinal_0 = _S778;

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
                    if(_S753)
                    {

#line 3183
                        us_0 = qLayer_0.y;

#line 3183
                    }
                    else
                    {

#line 3183
                        float _S779 = Rng_next_0(&rng_6);

#line 3183
                        us_0 = _S779;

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
                float3 h_17 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_4 = dot(woL_8, h_17);
                float3 wiL_20 = float3((2.0f * woh_4))  * h_17 - woL_8;
                float _S780 = wiL_20.z;
                float3 _S781 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S780, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3191
                ok_0 = _S780 > 0.0f;

#line 3191
                refracted_1 = false;

#line 3191
                wiL_7 = wiL_20;

#line 3191
                lobeCls_0 = 1U;

#line 3191
                w_11 = _S781;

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

                    float _S782 = wiL_21.z;

#line 3198
                    float3 _S783 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S782, normalize(woL_8 + wiL_21).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S782 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3198
                    ok_0 = true;

#line 3198
                    refracted_1 = false;

#line 3198
                    wiL_7 = wiL_21;

#line 3198
                    lobeCls_0 = 1U;

#line 3198
                    w_11 = _S783;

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
                            wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S559, u1_7, u2_7);

#line 3202
                        }
                        else
                        {

#line 3202
                            wiL_7 = sampleVndf_0(woL_8, _S559, u1_7, u2_7);

#line 3202
                        }
                        float woh_5 = dot(woL_8, wiL_7);
                        float3 wiL_22 = float3((2.0f * woh_5))  * wiL_7 - woL_8;
                        float _S784 = wiL_22.z;

#line 3205
                        bool _S785 = _S784 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3207
                            _S616 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3207
                        }
                        else
                        {

#line 3207
                            _S616 = false;

#line 3207
                        }

#line 3207
                        if(_S616)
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
                            g1_0 = G1Aniso_0(wiL_22, alphaX_1, _S559);

#line 3209
                        }
                        else
                        {

#line 3209
                            g1_0 = G1_0(max(_S784, 0.0f), _S559);

#line 3209
                        }
                        float _S786 = woL_8.z;

#line 3210
                        thread Surface_0 _S787 = surf_3;

#line 3210
                        float3 _S788 = multiscatterFactor_0(&_S787, _S786, kernelContext_53);

#line 3210
                        float3 _S789 = w_11 * _S788 * float3(g1_0)  * float3(coatBaseScale_0) ;

#line 3210
                        ok_0 = _S785;

#line 3210
                        refracted_1 = false;

#line 3210
                        wiL_7 = wiL_22;

#line 3210
                        lobeCls_0 = 1U;

#line 3210
                        w_11 = _S789;

#line 3200
                    }
                    else
                    {

#line 3212
                        if(transmissionCompiled_0)
                        {

#line 3212
                            _S616 = lobe_0 < (metallic_4 + (1.0f - metallic_4) * transmission_2);

#line 3212
                        }
                        else
                        {

#line 3212
                            _S616 = false;

#line 3212
                        }

#line 3212
                        if(_S616)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3214
                                wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S559, u1_7, u2_7);

#line 3214
                            }
                            else
                            {

#line 3214
                                wiL_7 = sampleVndf_0(woL_8, _S559, u1_7, u2_7);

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
                                float _S790 = wiL_23.z;

#line 3223
                                bool _S791 = _S790 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3224
                                    g1_0 = G1Aniso_0(wiL_23, alphaX_1, _S559);

#line 3224
                                }
                                else
                                {

#line 3224
                                    g1_0 = G1_0(max(_S790, 0.0f), _S559);

#line 3224
                                }
                                float3 _S792 = w_11 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((g1_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3225
                                ok_1 = _S791;

#line 3225
                                refracted_1 = false;

#line 3225
                                wiL_8 = wiL_23;

#line 3225
                                lobeCls_0 = 1U;

#line 3225
                                w_12 = _S792;

#line 3220
                            }
                            else
                            {

#line 3229
                                float r_14 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_14 * r_14 * (1.0f - woh_6 * woh_6);
                                float3 wiL_24 = - woL_8 * float3(r_14)  + float3((r_14 * woh_6 - sqrt(max(k_9, 0.0f))))  * wiL_7;
                                float _S793 = wiL_24.z;

#line 3232
                                if(_S793 < 0.0f)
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
                                    g1_0 = G1Aniso_0(wiL_24, alphaX_1, _S559);

#line 3236
                                }
                                else
                                {

#line 3236
                                    g1_0 = G1_0(max(abs(_S793), 0.0f), _S559);

#line 3236
                                }
                                float3 _S794 = albedo_6 * ((float3(1.0f)  - w_11) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((g1_0 * r_14 * r_14 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3237
                                refracted_1 = true;

#line 3237
                                wiL_8 = wiL_24;

#line 3237
                                lobeCls_0 = 2U;

#line 3237
                                w_12 = _S794;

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
                                    wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S559, u1_7, u2_7);

#line 3242
                                }
                                else
                                {

#line 3242
                                    wiL_7 = sampleVndf_0(woL_8, _S559, u1_7, u2_7);

#line 3242
                                }
                                float woh_7 = dot(woL_8, wiL_7);
                                float3 wiL_25 = float3((2.0f * woh_7))  * wiL_7 - woL_8;
                                float _S795 = wiL_25.z;

#line 3245
                                bool _S796 = _S795 > 0.0f;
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
                                    g1_0 = G1Aniso_0(wiL_25, alphaX_1, _S559);

#line 3249
                                }
                                else
                                {

#line 3249
                                    g1_0 = G1_0(max(_S795, 0.0f), _S559);

#line 3249
                                }
                                float3 _S797 = w_11 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((g1_0 * coatBaseScale_0)) ;

#line 3250
                                ok_0 = _S796;

#line 3250
                                wiL_7 = wiL_25;

#line 3250
                                lobeCls_0 = 1U;

#line 3250
                                w_11 = _S797;

#line 3240
                            }
                            else
                            {

#line 3254
                                float3 _S798 = cosineLocal_0(u1_7, u2_7);
                                float3 _S799 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3255
                                ok_0 = true;

#line 3255
                                wiL_7 = _S798;

#line 3255
                                lobeCls_0 = 0U;

#line 3255
                                w_11 = _S799;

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


            float _S800 = Rng_next_0(&rng_6);

#line 3266
            if(_S800 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_0 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_7, u2_7, &gPdf_0);
                float _S801 = dot(wiW_0, n_21);

#line 3271
                float3 gWiL_0 = float3(dot(wiW_0, T_2), dot(wiW_0, B_2), _S801);
                if(_S801 <= 9.9999997473787516e-05f)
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
                    thread Surface_0 _S802 = surf_3;

#line 3272
                    float _S803 = reflectivePdf_0(&_S802, woL_8, gWiL_0);

#line 3282
                    float qFinal_1 = 0.5f * _S803 + 0.5f * gPdf_0;

#line 3282
                    thread Surface_0 _S804 = surf_3;

#line 3282
                    Lobes_0 _S805 = evalLobes_0(&_S804, woL_8, gWiL_0, kernelContext_53);

                    float3 _S806 = (_S805.diffuse_0 + _S805.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3284
                    lobeCls_1 = 0U;

#line 3284
                    refracted_0 = false;

#line 3284
                    qFinal_0 = qFinal_1;

#line 3284
                    wiL_8 = gWiL_0;

#line 3284
                    w_12 = _S806;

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

                    float3 wiW_1 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_21);

#line 3291
                    thread Surface_0 _S807 = surf_3;

#line 3291
                    float _S808 = reflectivePdf_0(&_S807, woL_8, wiL_7);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_1);
                    float qFinal_2 = 0.5f * _S808 + 0.5f * gPdf_1;

#line 3294
                    thread Surface_0 _S809 = surf_3;

#line 3294
                    Lobes_0 _S810 = evalLobes_0(&_S809, woL_8, wiL_7, kernelContext_53);

                    float3 _S811 = (_S810.diffuse_0 + _S810.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3296
                    qFinal_0 = qFinal_2;

#line 3296
                    w_12 = _S811;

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
        if(_S451)
        {

#line 3303
            cls_6 = lobeCls_1;

#line 3303
        }
        else
        {

#line 3303
            cls_6 = cls_5;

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
                thread Surface_0 _S812 = surf_3;

#line 3306
                float _S813 = reflectivePdf_0(&_S812, woL_8, wiL_8);

#line 3306
                us_0 = _S813;

#line 3306
            }

#line 3306
        }

#line 3306
        st_2->qPrev_0 = us_0;
        st_2->prevInst_0 = _S449 + 1U;

        float3 dir_8 = normalize(float3(wiL_8.x)  * T_2 + float3(wiL_8.y)  * B_2 + float3(wiL_8.z)  * n_21);

        float side_0 = dot(dir_8, ng_2);
        if(refracted_0)
        {

#line 3312
            _S616 = side_0 >= 0.0f;

#line 3312
        }
        else
        {

#line 3312
            _S616 = side_0 <= 0.0f;

#line 3312
        }

#line 3312
        if(_S616)
        {

#line 3312
            dir_7 = dir_8;

#line 3312
            cls_5 = cls_6;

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
            sDir_0 = p_21;

#line 3314
        }
        else
        {

#line 3314
            sDir_0 = offsetRayT_0(hit_2, - ng_2, _S465);

#line 3314
        }
        float3 thr_6 = thr_4 * w_12;

        if(depth_4 >= (kernelContext_53->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S814 = Rng_next_0(&rng_6);

#line 3320
            if(_S814 > pr_1)
            {

#line 3320
                org_5 = sDir_0;

#line 3320
                dir_7 = dir_8;

#line 3320
                cls_5 = cls_6;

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
        uint _S815 = once_0 + 1U;

#line 1920
        cls_5 = cls_6;

#line 1920
        dir_7 = dir_8;

#line 1920
        org_5 = sDir_0;

#line 1920
        lambda_1 = lambda_2;

#line 1920
        once_0 = _S815;

#line 1920
    }

#line 3325
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_5;
    st_2->dir_0 = dir_7;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->lambda_0 = lambda_1;
    if(depth_4 == 0U)
    {

#line 3331
        _S435 = st_2->gi_0;

#line 3331
    }
    else
    {

#line 3331
        _S435 = false;

#line 3331
    }

#line 3331
    if(_S435)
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
            *(kernelContext_53->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_53->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3335
            k_7 = k_7 + 1U;

#line 3335
        }

#line 3340
        *(kernelContext_53->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3331
    }

#line 3342
    return alive_0;
}


bool shadePathGuided_0(PathState_0 thread* st_3, const Hit_0 thread* hq_1, uint depth_5, uint pixel_11, uint sampleIdx_2, uint device* guideGrid_2, KernelContext_0 thread* kernelContext_54)
{
    thread ShadowRay_0 unusedShadow_0;

#line 3348
    bool _S816 = shadePathCoreGuided_0(st_3, hq_1, depth_5, pixel_11, sampleIdx_2, &unusedShadow_0, guideGrid_2, kernelContext_54);
    return _S816;
}


#line 3382
float3 giFinish_0(float3 pathTotal_0, uint pixel_12, KernelContext_0 thread* kernelContext_55)
{
    uint co_3 = restirBase_0(pixel_12, kernelContext_55->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_12);
    float wsum_5 = *(kernelContext_55->restir_0+so_3);
    float m_1 = *(kernelContext_55->restir_0+(so_3 + 1U)) + 1.0f;
    float _S817 = *(kernelContext_55->restir_0+(so_3 + 2U));
    float3 _S818 = float3(*(kernelContext_55->restir_0+(so_3 + 3U)), *(kernelContext_55->restir_0+(so_3 + 4U)), *(kernelContext_55->restir_0+(so_3 + 5U)));
    float3 _S819 = float3(*(kernelContext_55->restir_0+(so_3 + 6U)), *(kernelContext_55->restir_0+(so_3 + 7U)), *(kernelContext_55->restir_0+(so_3 + 8U)));
    float3 _S820 = float3(*(kernelContext_55->restir_0+(so_3 + 9U)), *(kernelContext_55->restir_0+(so_3 + 10U)), *(kernelContext_55->restir_0+(so_3 + 11U)));
    float3 _S821 = float3(*(kernelContext_55->restir_0+(so_3 + 12U)), *(kernelContext_55->restir_0+(so_3 + 13U)), *(kernelContext_55->restir_0+(so_3 + 14U)));
    float _S822 = *(kernelContext_55->restir_0+(so_3 + 15U));

#line 3393
    float _S823 = *(kernelContext_55->restir_0+(so_3 + 16U));

#line 3393
    float _S824 = *(kernelContext_55->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_55->restir_0+(so_3 + 18U)), *(kernelContext_55->restir_0+(so_3 + 19U)), *(kernelContext_55->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_55->restir_0+(so_3 + 21U));

#line 3395
    bool own_0;
    if((as_type<uint>((*(kernelContext_55->restir_0+(so_3 + 22U))))) != 0U)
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
            (&r_15)->state_0 = pcg_0(pixel_12 ^ (pcg_0(kernelContext_55->params_0[int(6)] * 2246822507U + 4660U + kernelContext_55->params_0[int(43)] * 1759714724U)));
            float _S825 = Rng_next_0(&r_15);

#line 3409
            if((_S825 * wsum_7) < wOwn_0)
            {


                float3 _S826 = float3(*(kernelContext_55->restir_0+(co_3 + 16U)), *(kernelContext_55->restir_0+(co_3 + 17U)), *(kernelContext_55->restir_0+(co_3 + 18U)));
                float3 _S827 = float3(*(kernelContext_55->restir_0+(co_3 + 19U)), *(kernelContext_55->restir_0+(co_3 + 20U)), *(kernelContext_55->restir_0+(co_3 + 21U)));
                if(_S822 > 9.9999997473787516e-05f)
                {

#line 3415
                    pSel_2 = giTotal_0.x / _S822;

#line 3415
                }
                else
                {

#line 3415
                    pSel_2 = 0.0f;

#line 3415
                }

#line 3415
                if(_S823 > 9.9999997473787516e-05f)
                {

#line 3415
                    wsum_6 = giTotal_0.y / _S823;

#line 3415
                }
                else
                {

#line 3415
                    wsum_6 = 0.0f;

#line 3415
                }

#line 3415
                if(_S824 > 9.9999997473787516e-05f)
                {

#line 3415
                    W_1 = giTotal_0.z / _S824;

#line 3415
                }
                else
                {

#line 3415
                    W_1 = 0.0f;

#line 3415
                }

#line 3415
                float3 _S828 = float3(pSel_2, wsum_6, W_1);

#line 3415
                pSel_2 = pOwn_0;

#line 3415
                lSel_2 = _S828;

#line 3415
                cSel_2 = cOwn_0;

#line 3415
                xSel_2 = _S826;

#line 3415
                nSel_2 = _S827;

#line 3409
            }
            else
            {

#line 3409
                pSel_2 = _S817;

#line 3409
                lSel_2 = _S821;

#line 3409
                cSel_2 = _S818;

#line 3409
                xSel_2 = _S819;

#line 3409
                nSel_2 = _S820;

#line 3409
            }

#line 3409
            wsum_6 = wsum_7;

#line 3403
        }
        else
        {

#line 3403
            pSel_2 = _S817;

#line 3403
            lSel_2 = _S821;

#line 3403
            cSel_2 = _S818;

#line 3403
            xSel_2 = _S819;

#line 3403
            nSel_2 = _S820;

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
        pSel_2 = _S817;

#line 3420
        lSel_2 = _S821;

#line 3420
        cSel_2 = _S818;

#line 3420
        xSel_2 = _S819;

#line 3420
        nSel_2 = _S820;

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


        float3 _S829 = float3(0.0f) ;

#line 3430
        W_1 = 0.0f;

#line 3430
        lSel_2 = _S829;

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
        *(kernelContext_55->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_55->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_55->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 3433
        k_10 = k_10 + 1U;

#line 3433
    }

#line 3439
    *(kernelContext_55->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_55->restir_0+(co_3 + 26U)) = m_1;
    float device* _S830 = kernelContext_55->restir_0+(co_3 + 27U);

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
    *_S830 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_4, uint pixel_13, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_56)
{

#line 3447
    Parts_0 _S831 = st_4->parts_0;

#line 3447
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 3450
        visLit_1 = st_4->visLit_0;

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
        visTotal_1 = st_4->visTotal_0;

#line 3451
    }
    else
    {

#line 3451
        visTotal_1 = 0.0f;

#line 3451
    }

#line 3451
    float3 _S832 = (&st_4->parts_0)->total_0;

#line 3451
    bool _S833;

    if(restirCompiled_0)
    {

#line 3453
        _S833 = st_4->gi_0;

#line 3453
    }
    else
    {

#line 3453
        _S833 = false;

#line 3453
    }

#line 3453
    float3 radiance_0;

#line 3453
    if(_S833)
    {


        if((st_4->lambda_0) >= 0.0f)
        {

#line 3458
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_13) + 22U)) = (as_type<float>((0U)));

#line 3457
        }

#line 3457
        float3 _S834 = giFinish_0(_S832, pixel_13, kernelContext_56);

#line 3457
        radiance_0 = _S834;

#line 3453
    }
    else
    {

#line 3453
        radiance_0 = _S832;

#line 3453
    }

#line 3461
    if(any(isnan(radiance_0)))
    {

#line 3461
        _S833 = true;

#line 3461
    }
    else
    {

#line 3461
        _S833 = any(isinf(radiance_0));

#line 3461
    }

#line 3461
    Parts_0 parts_1;

#line 3461
    if(_S833)
    {
        float3 _S835 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 3464
            (&parts_1)->total_0 = _S835;

#line 3464
            (&parts_1)->directDiffuse_0 = _S835;

#line 3464
            (&parts_1)->indirectDiffuse_0 = _S835;

#line 3464
            (&parts_1)->specular_0 = _S835;

#line 3464
            (&parts_1)->transmission_0 = _S835;

#line 3464
            (&parts_1)->emission_0 = _S835;

#line 3464
            visLit_1 = 0.0f;

#line 3464
            visTotal_1 = 0.0f;

#line 3464
        }
        else
        {

#line 3464
            parts_1 = _S831;

#line 3464
        }

#line 3464
        radiance_0 = _S835;

#line 3461
    }
    else
    {

#line 3461
        parts_1 = _S831;

#line 3461
    }

#line 3472
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_56->params_0[int(32)] != 0U)
    {
        float l_11 = lum_0(radiance_0);
        uint _S836 = 3U * pixel_13;

#line 3476
        float device* _S837 = kernelContext_56->pixelStats_0+_S836;

#line 3476
        *_S837 = *_S837 + 1.0f;
        float device* _S838 = kernelContext_56->pixelStats_0+(_S836 + 1U);

#line 3477
        *_S838 = *_S838 + l_11;
        float device* _S839 = kernelContext_56->pixelStats_0+(_S836 + 2U);

#line 3478
        *_S839 = *_S839 + l_11 * l_11;

#line 3473
    }

#line 3481
    if(lightingCompiled_0)
    {

#line 3481
        _S833 = kernelContext_56->params_0[int(28)] != 0U;

#line 3481
    }
    else
    {

#line 3481
        _S833 = false;

#line 3481
    }

#line 3481
    if(_S833)
    {
        uint lo_1 = 89U * pixel_13;

#line 3449
        Parts_0 _S840 = parts_1;

#line 3484
        float3 _S841 = float3(0.0f) ;

#line 3484
        if(any((parts_1.directDiffuse_0) != _S841))
        {
            float device* _S842 = kernelContext_56->lighting_0+lo_1;

#line 3486
            *_S842 = *_S842 + _S840.directDiffuse_0.x;
            float device* _S843 = kernelContext_56->lighting_0+(lo_1 + 1U);

#line 3487
            *_S843 = *_S843 + _S840.directDiffuse_0.y;
            float device* _S844 = kernelContext_56->lighting_0+(lo_1 + 2U);

#line 3488
            *_S844 = *_S844 + _S840.directDiffuse_0.z;

#line 3484
        }

#line 3449
        Parts_0 _S845 = parts_1;

#line 3490
        if(any((parts_1.indirectDiffuse_0) != _S841))
        {
            float device* _S846 = kernelContext_56->lighting_0+(lo_1 + 3U);

#line 3492
            *_S846 = *_S846 + _S845.indirectDiffuse_0.x;
            float device* _S847 = kernelContext_56->lighting_0+(lo_1 + 4U);

#line 3493
            *_S847 = *_S847 + _S845.indirectDiffuse_0.y;
            float device* _S848 = kernelContext_56->lighting_0+(lo_1 + 5U);

#line 3494
            *_S848 = *_S848 + _S845.indirectDiffuse_0.z;

#line 3490
        }

#line 3449
        Parts_0 _S849 = parts_1;

#line 3496
        if(any((parts_1.specular_0) != _S841))
        {
            float device* _S850 = kernelContext_56->lighting_0+(lo_1 + 6U);

#line 3498
            *_S850 = *_S850 + _S849.specular_0.x;
            float device* _S851 = kernelContext_56->lighting_0+(lo_1 + 7U);

#line 3499
            *_S851 = *_S851 + _S849.specular_0.y;
            float device* _S852 = kernelContext_56->lighting_0+(lo_1 + 8U);

#line 3500
            *_S852 = *_S852 + _S849.specular_0.z;

#line 3496
        }

#line 3449
        Parts_0 _S853 = parts_1;

#line 3502
        if(any((parts_1.transmission_0) != _S841))
        {
            float device* _S854 = kernelContext_56->lighting_0+(lo_1 + 9U);

#line 3504
            *_S854 = *_S854 + _S853.transmission_0.x;
            float device* _S855 = kernelContext_56->lighting_0+(lo_1 + 10U);

#line 3505
            *_S855 = *_S855 + _S853.transmission_0.y;
            float device* _S856 = kernelContext_56->lighting_0+(lo_1 + 11U);

#line 3506
            *_S856 = *_S856 + _S853.transmission_0.z;

#line 3502
        }

#line 3449
        Parts_0 _S857 = parts_1;

#line 3508
        if(any((parts_1.emission_0) != _S841))
        {
            float device* _S858 = kernelContext_56->lighting_0+(lo_1 + 12U);

#line 3510
            *_S858 = *_S858 + _S857.emission_0.x;
            float device* _S859 = kernelContext_56->lighting_0+(lo_1 + 13U);

#line 3511
            *_S859 = *_S859 + _S857.emission_0.y;
            float device* _S860 = kernelContext_56->lighting_0+(lo_1 + 14U);

#line 3512
            *_S860 = *_S860 + _S857.emission_0.z;

#line 3508
        }

#line 3514
        if(visLit_1 != 0.0f)
        {

#line 3515
            float device* _S861 = kernelContext_56->lighting_0+(lo_1 + 15U);

#line 3515
            *_S861 = *_S861 + visLit_1;

#line 3514
        }

        if(visTotal_1 != 0.0f)
        {

#line 3517
            float device* _S862 = kernelContext_56->lighting_0+(lo_1 + 16U);

#line 3517
            *_S862 = *_S862 + visTotal_1;

#line 3516
        }

#line 3481
    }

#line 3519
    return;
}


#line 12 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* guideGrid_3 [[buffer(20)]])
{

#line 12
    thread KernelContext_0 kernelContext_57;

#line 12
    (&kernelContext_57)->params_0 = params_1;

#line 12
    (&kernelContext_57)->accum_0 = accum_1;

#line 12
    (&kernelContext_57)->pixelStats_0 = pixelStats_1;

#line 12
    (&kernelContext_57)->scene_0 = scene_1;

#line 12
    (&kernelContext_57)->restir_0 = restir_2;

#line 12
    (&kernelContext_57)->lighting_0 = lighting_1;

#line 12
    (&kernelContext_57)->envPixels_0 = envPixels_1;

#line 12
    (&kernelContext_57)->instances_0 = instances_1;

#line 12
    (&kernelContext_57)->indices_0 = indices_1;

#line 12
    (&kernelContext_57)->positions_0 = positions_1;

#line 12
    (&kernelContext_57)->materials_0 = materials_1;

#line 12
    (&kernelContext_57)->uvs_0 = uvs_1;

#line 12
    (&kernelContext_57)->texInfo_0 = texInfo_1;

#line 12
    (&kernelContext_57)->texHeap_0 = texHeap_1;

#line 12
    (&kernelContext_57)->lights_0 = lights_1;

#line 12
    (&kernelContext_57)->vnormals_0 = vnormals_1;

#line 12
    (&kernelContext_57)->emitters_0 = emitters_1;

#line 12
    (&kernelContext_57)->emitCdf_0 = emitCdf_1;

#line 12
    (&kernelContext_57)->envMarginal_0 = envMarginal_1;

#line 12
    (&kernelContext_57)->envCond_0 = envCond_1;

#line 12
    (&kernelContext_57)->guideGrid_0 = guideGrid_3;

    uint _S863 = tid_0.x;

#line 14
    bool ran_0;

#line 14
    if(_S863 >= params_1[int(0)])
    {

#line 14
        ran_0 = true;

#line 14
    }
    else
    {

#line 14
        ran_0 = (tid_0.y) >= ((&kernelContext_57)->params_0)[int(1)];

#line 14
    }

#line 14
    if(ran_0)
    {

#line 15
        return;
    }

#line 16
    uint _S864 = tid_0.y;

#line 16
    uint pixel_14 = _S864 * (&kernelContext_57)->params_0[int(0)] + _S863;
    uint o_15 = 3U * pixel_14;
    uint _S865 = o_15 + 1U;

#line 18
    uint _S866 = o_15 + 2U;

#line 18
    thread float3 accRad_1 = float3(*((&kernelContext_57)->accum_0+o_15), *((&kernelContext_57)->accum_0+_S865), *((&kernelContext_57)->accum_0+_S866));

#line 18
    ran_0 = false;

#line 18
    uint k_11 = 0U;

    for(;;)
    {

#line 20
        if(k_11 < ((&kernelContext_57)->params_0)[int(35)])
        {
        }
        else
        {

#line 20
            break;
        }

#line 20
        bool _S867;

        if((&kernelContext_57)->params_0[int(32)] != 0U)
        {

#line 22
            bool _S868 = pixelActive_0(pixel_14, &kernelContext_57);

#line 22
            _S867 = !_S868;

#line 22
        }
        else
        {

#line 22
            _S867 = false;

#line 22
        }

#line 22
        if(_S867)
        {

#line 23
            break;
        }

#line 24
        uint sampleIdx_3 = (&kernelContext_57)->params_0[int(6)] + k_11;

#line 24
        PathState_0 _S869 = generatePathFor_0(_S863, _S864, sampleIdx_3, &kernelContext_57);
        thread PathState_0 st_5 = _S869;

#line 25
        uint depth_6 = 0U;
        for(;;)
        {

#line 26
            if(depth_6 < ((&kernelContext_57)->params_0)[int(7)])
            {
            }
            else
            {

#line 26
                break;
            }

#line 26
            Hit_0 h_18;

            if(depth_6 == 0U)
            {

#line 28
                Hit_0 _S870 = tracePrimary_0((&st_5)->org_0, (&st_5)->dir_0, &kernelContext_57);

#line 28
                h_18 = _S870;

#line 28
            }
            else
            {

#line 28
                Hit_0 _S871 = traceBounce_0((&st_5)->org_0, (&st_5)->dir_0, (&st_5)->cls_0, &kernelContext_57);

#line 28
                h_18 = _S871;

#line 28
            }

#line 28
            thread Hit_0 _S872 = h_18;

#line 28
            bool _S873 = shadePathGuided_0(&st_5, &_S872, depth_6, pixel_14, sampleIdx_3, (&kernelContext_57)->guideGrid_0, &kernelContext_57);
            if(!_S873)
            {

#line 30
                break;
            }

#line 26
            depth_6 = depth_6 + 1U;

#line 26
        }

#line 26
        thread PathState_0 _S874 = st_5;

#line 26
        finishPathInto_0(&_S874, pixel_14, &accRad_1, &kernelContext_57);

#line 20
        uint _S875 = k_11 + 1U;

#line 20
        ran_0 = true;

#line 20
        k_11 = _S875;

#line 20
    }

#line 35
    if(ran_0)
    {
        *((&kernelContext_57)->accum_0+o_15) = accRad_1.x;
        *((&kernelContext_57)->accum_0+_S865) = accRad_1.y;
        *((&kernelContext_57)->accum_0+_S866) = accRad_1.z;

#line 35
    }

#line 41
    return;
}

