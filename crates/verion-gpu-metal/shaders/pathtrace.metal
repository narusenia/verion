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
            

#line 80 "shaders/include/pt_core.slang"
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

#line 77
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


#line 122 "shaders/include/pt_core.slang"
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


#line 10 "shaders/pathtrace.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* accum_0;
    float device* pixelStats_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* lighting_0;
    float device* emitCdf_0;
    uint device* lights_0;
    float device* emitters_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* envPixels_0;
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
};


#line 140 "shaders/include/pt_core.slang"
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 140
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 3718
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 3718
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 3721
        return true;
    }

#line 3722
    uint _S2 = 3U * p_0;

#line 3722
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 3722
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 3724
        return true;
    }

#line 3725
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 3727
    float _S5 = pf_0(33U, kernelContext_1);

#line 3727
    return _S4 > (_S5 * max(mean_0, 0.05000000074505806f));
}


#line 99
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 120
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 132
    uint _S6 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S6].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S6].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}


#line 1173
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

#line 1182
    float _S8 = min(floor(_S7), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S8 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S7 - _S8)) );
}


#line 106
struct Rng_0
{
    uint state_0;
};


#line 109
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S9 = pcg_0(this_0->state_0);

#line 111
    this_0->state_0 = _S9;
    return float(_S9 >> 8U) * 5.9604644775390625e-08f;
}


#line 686
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 1138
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


#line 1193
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1197
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 1198
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 1198
    }
    else
    {

#line 1198
        fullW_0 = w_1;

#line 1198
    }

#line 1198
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 1199
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 1199
    }
    else
    {

#line 1199
        fullH_0 = h_0;

#line 1199
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1205
    float _S10 = pf_0(2U, kernelContext_2);

#line 1205
    float _S11 = pf_0(105U, kernelContext_2);

#line 1205
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 1207
        float _S12 = pf_0(105U, kernelContext_2);

#line 1207
        pixelAspect_0 = _S12;

#line 1207
    }
    else
    {

#line 1207
        pixelAspect_0 = 1.0f;

#line 1207
    }
    float _S13 = float(fullW_0);

#line 1208
    float _S14 = float(fullH_0);

#line 1208
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 1209
    float _S16 = pf_0(39U, kernelContext_2);

#line 1209
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 1210
    float _S18 = pf_0(40U, kernelContext_2);

#line 1210
    float v_1 = (_S17 + _S18) * _S10;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 1211
    float3 lens_0;
    if(isOrtho_0)
    {

#line 1212
        lens_0 = float3(u_0, v_1, 0.0f);

#line 1212
    }
    else
    {

#line 1212
        lens_0 = float3(0.0f) ;

#line 1212
    }

#line 1212
    float _S19 = pf_0(3U, kernelContext_2);

#line 1212
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 1218
        float _S21 = pf_0(104U, kernelContext_2);

#line 1218
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 1219
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 1223
            lens_0 = lens_1;

#line 1223
            dc_0 = _S23;

#line 1219
        }
        else
        {

#line 1227
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 1227
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 1229
            lens_0 = lens_2;

#line 1229
            dc_0 = _S26;

#line 1219
        }

#line 1215
    }
    else
    {

#line 1234
        if(isOrtho_0)
        {

#line 1234
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 1234
        }
        else
        {

#line 1234
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 1234
        }

#line 1215
    }

#line 1236
    thread PathState_0 s_1;

#line 1236
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 1240
        float st_0 = _S28 * _S27;

#line 1240
        float _S29 = pf_0(9U, kernelContext_2);

#line 1240
        float _S30 = pf_0(13U, kernelContext_2);

#line 1240
        float _S31 = pf_0(17U, kernelContext_2);

#line 1247
        float3 _S32 = float3(_S29, _S30, _S31);

#line 1247
        float _S33 = pf_0(87U, kernelContext_2);

#line 1247
        float _S34 = pf_0(91U, kernelContext_2);

#line 1247
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 1246
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 1246
        float _S37 = pf_0(10U, kernelContext_2);

#line 1246
        float _S38 = pf_0(14U, kernelContext_2);

#line 1246
        float _S39 = pf_0(18U, kernelContext_2);

#line 1252
        float3 _S40 = float3(_S37, _S38, _S39);

#line 1252
        float _S41 = pf_0(88U, kernelContext_2);

#line 1252
        float _S42 = pf_0(92U, kernelContext_2);

#line 1252
        float _S43 = pf_0(96U, kernelContext_2);

#line 1251
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 1251
        float _S44 = pf_0(11U, kernelContext_2);

#line 1251
        float _S45 = pf_0(15U, kernelContext_2);

#line 1251
        float _S46 = pf_0(19U, kernelContext_2);

#line 1257
        float3 _S47 = float3(_S44, _S45, _S46);

#line 1257
        float _S48 = pf_0(89U, kernelContext_2);

#line 1257
        float _S49 = pf_0(93U, kernelContext_2);

#line 1257
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 1238
    }
    else
    {

#line 1238
        uint r_1 = 0U;

#line 1269
        for(;;)
        {

#line 1269
            if(r_1 < 3U)
            {
            }
            else
            {

#line 1269
                break;
            }
            uint _S51 = 4U * r_1;

#line 1271
            uint _S52 = 8U + _S51;

#line 1271
            uint _S53 = 9U + _S51;

#line 1271
            uint _S54 = 10U + _S51;

#line 1271
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

#line 1269
            r_1 = r_1 + 1U;

#line 1269
        }

#line 1274
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 1238
    }

#line 1276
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

#line 1292
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 1292
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 1292
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 1292
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 1292
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 1292
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 1162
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


#line 1296 "shaders/include/pt_core.slang"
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

#line 1305
        bool _S56 = ((&q_1)->next());

#line 1305
        if(_S56)
        {
        }
        else
        {

#line 1305
            break;
        }

#line 1305
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1307
    bool _S58 = _S57 == 1U;

#line 1307
    (&h_1)->hit_0 = _S58;

#line 1307
    uint _S59;
    if(_S58)
    {

#line 1308
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 1308
        _S59 = _S60;

#line 1308
    }
    else
    {

#line 1308
        _S59 = 0U;

#line 1308
    }

#line 1308
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 1309
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 1309
        _S59 = _S61;

#line 1309
    }
    else
    {

#line 1309
        _S59 = 0U;

#line 1309
    }

#line 1309
    (&h_1)->prim_0 = _S59;

#line 1309
    float _S62;
    if((&h_1)->hit_0)
    {

#line 1310
        float _S63 = ((&q_1)->get_committed_distance());

#line 1310
        _S62 = _S63;

#line 1310
    }
    else
    {

#line 1310
        _S62 = 0.0f;

#line 1310
    }

#line 1310
    (&h_1)->t_0 = _S62;

#line 1310
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 1311
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1311
        _S64 = _S65;

#line 1311
    }
    else
    {

#line 1311
        _S64 = float2(0.0f) ;

#line 1311
    }

#line 1311
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1332
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 1332
    float _S66 = pf_0(101U, kernelContext_4);

#line 1332
    float _S67 = pf_0(102U, kernelContext_4);

#line 1332
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1336
        _S68 = _S67 <= 0.0f;

#line 1336
    }
    else
    {

#line 1336
        _S68 = false;

#line 1336
    }

#line 1336
    if(_S68)
    {

#line 1336
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 1337
    float _S70 = pf_0(10U, kernelContext_4);

#line 1337
    float _S71 = pf_0(14U, kernelContext_4);

#line 1337
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1339
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1340
        tMin_1 = _S66 / _S73;

#line 1340
    }
    else
    {

#line 1340
        tMin_1 = 0.0f;

#line 1340
    }

#line 1340
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1341
        tMax_1 = _S67 / _S73;

#line 1341
    }
    else
    {

#line 1341
        tMax_1 = 1.00000001504746622e+30f;

#line 1341
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1345
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 1326
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 1326
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 1328
        rayMask_1 = 2U;

#line 1328
    }
    else
    {

#line 1328
        if(cls_1 == 1U)
        {

#line 1328
            rayMask_1 = 4U;

#line 1328
        }
        else
        {

#line 1328
            rayMask_1 = 8U;

#line 1328
        }

#line 1328
    }

#line 1328
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 75
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 81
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
    uint flags_0;
    float majGlobal_0;
    uint3 mdim_0;
    uint macroOff_0;
    uint densOff_0;
    uint emOff_0;
};

VolumeHeader_0 loadVolumeHeader_0(uint device* sceneExt_1, uint volBase_0, uint vi_0)
{
    uint h_2 = volBase_0 + vi_0 * 24U;
    thread VolumeHeader_0 v_2;
    (&v_2)->bmin_0 = float3((as_type<float>((sceneExt_1[h_2]))), (as_type<float>((sceneExt_1[h_2 + 1U]))), (as_type<float>((sceneExt_1[h_2 + 2U]))));
    (&v_2)->densityScale_0 = (as_type<float>((sceneExt_1[h_2 + 3U])));
    (&v_2)->bmax_0 = float3((as_type<float>((sceneExt_1[h_2 + 4U]))), (as_type<float>((sceneExt_1[h_2 + 5U]))), (as_type<float>((sceneExt_1[h_2 + 6U]))));
    (&v_2)->emissionScale_0 = (as_type<float>((sceneExt_1[h_2 + 7U])));
    (&v_2)->albedo_0 = float3((as_type<float>((sceneExt_1[h_2 + 8U]))), (as_type<float>((sceneExt_1[h_2 + 9U]))), (as_type<float>((sceneExt_1[h_2 + 10U]))));
    (&v_2)->anisotropy_0 = (as_type<float>((sceneExt_1[h_2 + 11U])));
    (&v_2)->dim_0 = uint3(sceneExt_1[h_2 + 12U], sceneExt_1[h_2 + 13U], sceneExt_1[h_2 + 14U]);
    (&v_2)->flags_0 = sceneExt_1[h_2 + 15U];
    (&v_2)->majGlobal_0 = (as_type<float>((sceneExt_1[h_2 + 16U])));
    (&v_2)->mdim_0 = uint3(sceneExt_1[h_2 + 17U], sceneExt_1[h_2 + 18U], sceneExt_1[h_2 + 19U]);
    (&v_2)->macroOff_0 = sceneExt_1[h_2 + 20U];
    (&v_2)->densOff_0 = sceneExt_1[h_2 + 21U];
    (&v_2)->emOff_0 = sceneExt_1[h_2 + 22U];
    return v_2;
}

bool volumeIntersectAABB_0(float3 org_4, float3 dir_4, float3 bmin_1, float3 bmax_1, float tMax_2, float thread* t0_0, float thread* t1_0)
{

    float _S76 = dir_4.x;

#line 53
    float _S77;

#line 53
    if((abs(_S76)) > 9.99999993922529029e-09f)
    {

#line 53
        _S77 = 1.0f / _S76;

#line 53
    }
    else
    {

#line 53
        _S77 = 1.00000001504746622e+30f;

#line 53
    }
    float _S78 = dir_4.y;

#line 54
    float _S79;

#line 54
    if((abs(_S78)) > 9.99999993922529029e-09f)
    {

#line 54
        _S79 = 1.0f / _S78;

#line 54
    }
    else
    {

#line 54
        _S79 = 1.00000001504746622e+30f;

#line 54
    }
    float _S80 = dir_4.z;

#line 55
    float _S81;

#line 55
    if((abs(_S80)) > 9.99999993922529029e-09f)
    {

#line 55
        _S81 = 1.0f / _S80;

#line 55
    }
    else
    {

#line 55
        _S81 = 1.00000001504746622e+30f;

#line 55
    }

#line 52
    float3 invD_0 = float3(_S77, _S79, _S81);

#line 57
    float3 ta_0 = (bmin_1 - org_4) * invD_0;
    float3 tb_0 = (bmax_1 - org_4) * invD_0;
    float3 _S82 = min(ta_0, tb_0);
    float3 _S83 = max(ta_0, tb_0);
    *t0_0 = max(9.9999997473787516e-06f, max(_S82.x, max(_S82.y, _S82.z)));
    float _S84 = min(tMax_2, min(_S83.x, min(_S83.y, _S83.z)));

#line 62
    *t1_0 = _S84;
    return _S84 > (*t0_0 + 9.99999997475242708e-07f);
}


#line 105
float3 volumeSampleEmission_0(uint device* sceneExt_2, const VolumeHeader_0 thread* v_3, float3 p_1)
{

#line 105
    bool _S85;

    if(((v_3->flags_0) & 1U) == 0U)
    {

#line 107
        _S85 = true;

#line 107
    }
    else
    {

#line 107
        _S85 = (v_3->emissionScale_0) <= 0.0f;

#line 107
    }

#line 107
    if(_S85)
    {

#line 108
        return float3(0.0f) ;
    }
    float3 f_0 = saturate((p_1 - v_3->bmin_0) / (v_3->bmax_0 - v_3->bmin_0)) * float3(v_3->dim_0) - float3(0.5f) ;

#line 110
    int3 _S86 = int3(int(1)) ;
    int3 _S87 = int3(v_3->dim_0) - _S86;

#line 111
    int3 i0_0 = clamp(int3(floor(f_0)), int3(int(0), int(0), int(0)), _S87);
    int3 _S88 = min(i0_0 + _S86, _S87);
    float3 w_2 = saturate(f_0 - float3(i0_0));

    uint nx_0 = v_3->dim_0.x;
    uint ny_0 = v_3->dim_0.y;
    uint z0_0 = uint(i0_0.z) * ny_0;
    uint z1_0 = uint(_S88.z) * ny_0;
    uint _S89 = uint(i0_0.y);

#line 119
    uint y00_0 = (_S89 + z0_0) * nx_0;
    uint _S90 = uint(_S88.y);

#line 120
    uint y10_0 = (_S90 + z0_0) * nx_0;
    uint y01_0 = (_S89 + z1_0) * nx_0;
    uint y11_0 = (_S90 + z1_0) * nx_0;
    uint x0_0 = uint(i0_0.x);
    uint x1_0 = uint(_S88.x);

    uint o000_0 = v_3->emOff_0 + 3U * (y00_0 + x0_0);
    uint o100_0 = v_3->emOff_0 + 3U * (y00_0 + x1_0);
    uint o010_0 = v_3->emOff_0 + 3U * (y10_0 + x0_0);
    uint o110_0 = v_3->emOff_0 + 3U * (y10_0 + x1_0);
    uint o001_0 = v_3->emOff_0 + 3U * (y01_0 + x0_0);
    uint o101_0 = v_3->emOff_0 + 3U * (y01_0 + x1_0);
    uint o011_0 = v_3->emOff_0 + 3U * (y11_0 + x0_0);
    uint o111_0 = v_3->emOff_0 + 3U * (y11_0 + x1_0);

#line 144
    float3 _S91 = float3(w_2.x) ;



    float3 _S92 = float3(w_2.y) ;

    return max(float3(0.0f) , mix(mix(mix(float3((as_type<float>((sceneExt_2[o000_0]))), (as_type<float>((sceneExt_2[o000_0 + 1U]))), (as_type<float>((sceneExt_2[o000_0 + 2U])))), float3((as_type<float>((sceneExt_2[o100_0]))), (as_type<float>((sceneExt_2[o100_0 + 1U]))), (as_type<float>((sceneExt_2[o100_0 + 2U])))), _S91), mix(float3((as_type<float>((sceneExt_2[o010_0]))), (as_type<float>((sceneExt_2[o010_0 + 1U]))), (as_type<float>((sceneExt_2[o010_0 + 2U])))), float3((as_type<float>((sceneExt_2[o110_0]))), (as_type<float>((sceneExt_2[o110_0 + 1U]))), (as_type<float>((sceneExt_2[o110_0 + 2U])))), _S91), _S92), mix(mix(float3((as_type<float>((sceneExt_2[o001_0]))), (as_type<float>((sceneExt_2[o001_0 + 1U]))), (as_type<float>((sceneExt_2[o001_0 + 2U])))), float3((as_type<float>((sceneExt_2[o101_0]))), (as_type<float>((sceneExt_2[o101_0 + 1U]))), (as_type<float>((sceneExt_2[o101_0 + 2U])))), _S91), mix(float3((as_type<float>((sceneExt_2[o011_0]))), (as_type<float>((sceneExt_2[o011_0 + 1U]))), (as_type<float>((sceneExt_2[o011_0 + 2U])))), float3((as_type<float>((sceneExt_2[o111_0]))), (as_type<float>((sceneExt_2[o111_0 + 1U]))), (as_type<float>((sceneExt_2[o111_0 + 2U])))), _S91), _S92), float3(w_2.z) ) * float3(v_3->emissionScale_0) );
}


#line 66
float volumeSampleSigmaT_0(uint device* sceneExt_3, const VolumeHeader_0 thread* v_4, float3 p_2)
{

#line 66
    float _S93 = v_4->densityScale_0;

    if((v_4->densityScale_0) <= 0.0f)
    {

#line 69
        return 0.0f;
    }
    float3 f_1 = saturate((p_2 - v_4->bmin_0) / (v_4->bmax_0 - v_4->bmin_0)) * float3(v_4->dim_0) - float3(0.5f) ;

#line 71
    int3 _S94 = int3(int(1)) ;
    int3 _S95 = int3(v_4->dim_0) - _S94;

#line 72
    int3 i0_1 = clamp(int3(floor(f_1)), int3(int(0), int(0), int(0)), _S95);
    int3 _S96 = min(i0_1 + _S94, _S95);
    float3 w_3 = saturate(f_1 - float3(i0_1));

    uint nx_1 = v_4->dim_0.x;
    uint ny_1 = v_4->dim_0.y;
    uint z0_1 = uint(i0_1.z) * ny_1;
    uint z1_1 = uint(_S96.z) * ny_1;
    uint _S97 = uint(i0_1.y);
    uint _S98 = uint(_S96.y);


    uint x0_1 = uint(i0_1.x);
    uint x1_1 = uint(_S96.x);

    uint _S99 = v_4->densOff_0 + (_S97 + z0_1) * nx_1;

    uint _S100 = v_4->densOff_0 + (_S98 + z0_1) * nx_1;

    uint _S101 = v_4->densOff_0 + (_S97 + z1_1) * nx_1;

    uint _S102 = v_4->densOff_0 + (_S98 + z1_1) * nx_1;


    float _S103 = w_3.x;



    float _S104 = w_3.y;

    return max(0.0f, mix(mix(mix((as_type<float>((sceneExt_3[_S99 + x0_1]))), (as_type<float>((sceneExt_3[_S99 + x1_1]))), _S103), mix((as_type<float>((sceneExt_3[_S100 + x0_1]))), (as_type<float>((sceneExt_3[_S100 + x1_1]))), _S103), _S104), mix(mix((as_type<float>((sceneExt_3[_S101 + x0_1]))), (as_type<float>((sceneExt_3[_S101 + x1_1]))), _S103), mix((as_type<float>((sceneExt_3[_S102 + x0_1]))), (as_type<float>((sceneExt_3[_S102 + x1_1]))), _S103), _S104), w_3.z) * _S93);
}


#line 304
bool volumeDeltaTrackOne_0(uint device* sceneExt_4, const VolumeHeader_0 thread* v_5, float3 org_5, float3 dir_5, float tMax_3, uint thread* rngState_0, float thread* tScatter_0, float3 thread* emitted_0)
{

#line 315
    *tScatter_0 = tMax_3;

#line 315
    float3 _S105 = v_5->bmin_0;

#line 315
    float3 _S106 = v_5->bmax_0;
    thread float tEnter_0;

#line 316
    thread float tExit_0;
    bool _S107 = volumeIntersectAABB_0(org_5, dir_5, v_5->bmin_0, v_5->bmax_0, tMax_3, &tEnter_0, &tExit_0);

#line 317
    if(!_S107)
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
    bool _S108;

    if(((v_5->flags_0) & 1U) != 0U)
    {

#line 322
        _S108 = (v_5->emissionScale_0) > 0.0f;

#line 322
    }
    else
    {

#line 322
        _S108 = false;

#line 322
    }
    float3 extent_0 = _S106 - _S105;

#line 323
    uint3 _S109 = v_5->mdim_0;
    float3 _S110 = float3(v_5->mdim_0);

#line 324
    float3 cellSize_0 = extent_0 / _S110;

    thread int3 c_0 = clamp(int3(floor(saturate((org_5 + dir_5 * float3(tEnter_0)  - _S105) / extent_0) * _S110)), int3(int(0), int(0), int(0)), int3(v_5->mdim_0) - int3(int(1)) );
    float _S111 = dir_5.x;

#line 327
    int _S112;

#line 327
    if(_S111 >= 0.0f)
    {

#line 327
        _S112 = int(1);

#line 327
    }
    else
    {

#line 327
        _S112 = int(-1);

#line 327
    }

#line 327
    float _S113 = dir_5.y;

#line 327
    int _S114;

#line 327
    if(_S113 >= 0.0f)
    {

#line 327
        _S114 = int(1);

#line 327
    }
    else
    {

#line 327
        _S114 = int(-1);

#line 327
    }

#line 327
    float _S115 = dir_5.z;

#line 327
    int _S116;

#line 327
    if(_S115 >= 0.0f)
    {

#line 327
        _S116 = int(1);

#line 327
    }
    else
    {

#line 327
        _S116 = int(-1);

#line 327
    }

    bool _S117 = (abs(_S111)) > 9.99999993922529029e-09f;

#line 329
    float _S118;

#line 329
    if(_S117)
    {

#line 329
        _S118 = abs(cellSize_0.x / _S111);

#line 329
    }
    else
    {

#line 329
        _S118 = 1.00000001504746622e+30f;

#line 329
    }
    bool _S119 = (abs(_S113)) > 9.99999993922529029e-09f;

#line 330
    float _S120;

#line 330
    if(_S119)
    {

#line 330
        _S120 = abs(cellSize_0.y / _S113);

#line 330
    }
    else
    {

#line 330
        _S120 = 1.00000001504746622e+30f;

#line 330
    }
    bool _S121 = (abs(_S115)) > 9.99999993922529029e-09f;

#line 331
    float _S122;

#line 331
    if(_S121)
    {

#line 331
        _S122 = abs(cellSize_0.z / _S115);

#line 331
    }
    else
    {

#line 331
        _S122 = 1.00000001504746622e+30f;

#line 331
    }


    int _S123 = c_0.x;

#line 334
    int _S124;

#line 334
    if(_S112 > int(0))
    {

#line 334
        _S124 = int(1);

#line 334
    }
    else
    {

#line 334
        _S124 = int(0);

#line 334
    }

#line 334
    float _S125 = float(_S123 + _S124);
    int _S126 = c_0.y;

#line 335
    if(_S114 > int(0))
    {

#line 335
        _S124 = int(1);

#line 335
    }
    else
    {

#line 335
        _S124 = int(0);

#line 335
    }

#line 335
    float _S127 = float(_S126 + _S124);
    int _S128 = c_0.z;

#line 336
    if(_S116 > int(0))
    {

#line 336
        _S124 = int(1);

#line 336
    }
    else
    {

#line 336
        _S124 = int(0);

#line 336
    }

#line 333
    float3 nextPlane_0 = _S105 + float3(_S125, _S127, float(_S128 + _S124)) * cellSize_0;

#line 338
    thread float3 tNext_0;

#line 338
    float t_1;
    if(_S117)
    {

#line 339
        t_1 = (nextPlane_0.x - org_5.x) / _S111;

#line 339
    }
    else
    {

#line 339
        t_1 = 1.00000001504746622e+30f;

#line 339
    }

#line 339
    float ts_0;
    if(_S119)
    {

#line 340
        ts_0 = (nextPlane_0.y - org_5.y) / _S113;

#line 340
    }
    else
    {

#line 340
        ts_0 = 1.00000001504746622e+30f;

#line 340
    }

#line 340
    float _S129;
    if(_S121)
    {

#line 341
        _S129 = (nextPlane_0.z - org_5.z) / _S115;

#line 341
    }
    else
    {

#line 341
        _S129 = 1.00000001504746622e+30f;

#line 341
    }

#line 338
    tNext_0 = float3(t_1, ts_0, _S129);

#line 338
    t_1 = tEnter_0;

#line 338
    uint s_2 = 0U;

#line 345
    for(;;)
    {

#line 345
        if(s_2 < 96U)
        {
        }
        else
        {

#line 345
            break;
        }
        float _S130 = min(tExit_0, min(tNext_0.x, min(tNext_0.y, tNext_0.z)));
        if(_S130 > t_1)
        {

            float maj_0 = (as_type<float>((sceneExt_4[v_5->macroOff_0 + (uint(c_0.x) + _S109.x * (uint(c_0.y) + _S109.y * uint(c_0.z)))])));
            if(maj_0 > 0.0f)
            {

#line 352
                uint n_1 = 0U;

#line 352
                ts_0 = t_1;


                for(;;)
                {

#line 355
                    if(n_1 < 256U)
                    {
                    }
                    else
                    {

#line 355
                        break;
                    }
                    uint _S131 = *rngState_0 * 747796405U + 2891336453U;

#line 357
                    *rngState_0 = _S131;
                    uint w_4 = ((_S131 >> ((_S131 >> 28U) + 4U)) ^ _S131) * 277803737U;

                    float ts_1 = ts_0 - log(max(1.0f - float(((w_4 >> 22U) ^ w_4) >> 8U) * 5.9604644775390625e-08f, 1.00000001168609742e-07f)) / maj_0;
                    if(ts_1 >= _S130)
                    {

#line 362
                        break;
                    }

#line 363
                    float3 p_3 = org_5 + dir_5 * float3(ts_1) ;
                    if(_S108)
                    {

#line 364
                        float3 _S132 = volumeSampleEmission_0(sceneExt_4, v_5, p_3);
                        *emitted_0 = *emitted_0 + _S132 / float3(maj_0) ;

#line 364
                    }

#line 364
                    float _S133 = volumeSampleSigmaT_0(sceneExt_4, v_5, p_3);


                    if(_S133 > 0.0f)
                    {
                        uint _S134 = *rngState_0 * 747796405U + 2891336453U;

#line 369
                        *rngState_0 = _S134;
                        uint w2_0 = ((_S134 >> ((_S134 >> 28U) + 4U)) ^ _S134) * 277803737U;

                        if((float(((w2_0 >> 22U) ^ w2_0) >> 8U) * 5.9604644775390625e-08f * maj_0) < _S133)
                        {
                            *tScatter_0 = ts_1;
                            return true;
                        }

#line 367
                    }

#line 355
                    n_1 = n_1 + 1U;

#line 355
                    ts_0 = ts_1;

#line 355
                }

#line 352
            }

#line 348
        }

#line 382
        if(_S130 >= (tExit_0 - 9.99999997475242708e-07f))
        {

#line 383
            break;
        }

#line 384
        float eps_0 = _S130 + 9.99999997475242708e-07f;
        if((tNext_0.x) <= eps_0)
        {

#line 385
            c_0.x = c_0.x + _S112;

#line 385
            tNext_0.x = tNext_0.x + _S118;

#line 385
        }
        if((tNext_0.y) <= eps_0)
        {

#line 386
            c_0.y = c_0.y + _S114;

#line 386
            tNext_0.y = tNext_0.y + _S120;

#line 386
        }
        if((tNext_0.z) <= eps_0)
        {

#line 387
            c_0.z = c_0.z + _S116;

#line 387
            tNext_0.z = tNext_0.z + _S122;

#line 387
        }

#line 387
        bool _S135;
        if((c_0.x) < int(0))
        {

#line 388
            _S135 = true;

#line 388
        }
        else
        {

#line 388
            _S135 = (c_0.y) < int(0);

#line 388
        }

#line 388
        bool _S136;

#line 388
        if(_S135)
        {

#line 388
            _S136 = true;

#line 388
        }
        else
        {

#line 388
            _S136 = (c_0.z) < int(0);

#line 388
        }

#line 388
        bool _S137;

#line 388
        if(_S136)
        {

#line 388
            _S137 = true;

#line 388
        }
        else
        {

#line 388
            _S137 = (c_0.x) >= int(_S109.x);

#line 388
        }

#line 388
        bool _S138;

#line 388
        if(_S137)
        {

#line 388
            _S138 = true;

#line 388
        }
        else
        {

#line 388
            _S138 = (c_0.y) >= int(_S109.y);

#line 388
        }

#line 388
        bool _S139;

#line 388
        if(_S138)
        {

#line 388
            _S139 = true;

#line 388
        }
        else
        {

#line 388
            _S139 = (c_0.z) >= int(_S109.z);

#line 388
        }

#line 388
        if(_S139)
        {

#line 389
            break;
        }

#line 345
        uint _S140 = s_2 + 1U;

#line 345
        t_1 = _S130;

#line 345
        s_2 = _S140;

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
VolumeScatter_0 volumeSampleAll_0(uint device* sceneExt_5, uint volCount_0, uint volBase_1, float3 org_6, float3 dir_6, float tMax_4, uint thread* rngState_1)
{

#line 401
    uint pos_0;


    thread VolumeScatter_0 res_0;
    (&res_0)->scattered_0 = false;
    (&res_0)->tScatter_1 = tMax_4;
    float3 _S141 = float3(0.0f) ;

#line 407
    (&res_0)->albedo_1 = _S141;
    (&res_0)->anisotropy_1 = 0.0f;
    (&res_0)->emitted_1 = _S141;

    uint _S142 = min(volCount_0, 16U);
    if(_S142 == 1U)
    {
        VolumeHeader_0 v_6 = loadVolumeHeader_0(sceneExt_5, volBase_1, 0U);

#line 414
        thread VolumeHeader_0 _S143 = v_6;
        thread float ts_2;

#line 415
        bool _S144 = volumeDeltaTrackOne_0(sceneExt_5, &_S143, org_6, dir_6, tMax_4, rngState_1, &ts_2, &(&res_0)->emitted_1);
        if(_S144)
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
        if(vi_1 < _S142)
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
        bool _S145 = volumeIntersectAABB_0(org_6, dir_6, v_7.bmin_0, v_7.bmax_0, tMax_4, &t0_1, &t1_1);

#line 440
        if(_S145)
        {

#line 440
            pos_0 = nHit_0;


            for(;;)
            {

#line 443
                bool _S146;

#line 443
                if(pos_0 > 0U)
                {

#line 443
                    _S146 = (enters_0[pos_0 - 1U]) > t0_1;

#line 443
                }
                else
                {

#line 443
                    _S146 = false;

#line 443
                }

#line 443
                if(_S146)
                {
                }
                else
                {

#line 443
                    break;
                }
                uint _S147 = pos_0 - 1U;

#line 445
                enters_0[pos_0] = enters_0[_S147];
                order_0[pos_0] = order_0[_S147];

#line 446
                pos_0 = _S147;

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
    float bestT_0 = tMax_4;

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
        thread VolumeHeader_0 _S148 = v_8;
        thread float ts_3;

#line 461
        bool _S149 = volumeDeltaTrackOne_0(sceneExt_5, &_S148, org_6, dir_6, bestT_0, rngState_1, &ts_3, &(&res_0)->emitted_1);
        if(_S149)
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


#line 142 "shaders/include/pt_core.slang"
float3 clampIndirect_0(uint depth_0, float3 c_1, KernelContext_0 thread* kernelContext_6)
{
    float limit_0 = (as_type<float>((kernelContext_6->params_0[int(83)])));

#line 144
    bool _S150;
    if(depth_0 > 0U)
    {

#line 145
        _S150 = limit_0 > 0.0f;

#line 145
    }
    else
    {

#line 145
        _S150 = false;

#line 145
    }

#line 145
    float3 _S151;

#line 145
    if(_S150)
    {
        float _S152 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S152 > limit_0)
        {

#line 148
            _S151 = c_1 * float3((limit_0 / _S152)) ;

#line 148
        }
        else
        {

#line 148
            _S151 = c_1;

#line 148
        }

#line 145
    }
    else
    {

#line 145
        _S151 = c_1;

#line 145
    }

#line 151
    return _S151;
}


#line 725
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_2)
{
    if(depth_1 == 0U)
    {

#line 728
        this_1->emission_0 = this_1->emission_0 + c_2;

#line 727
    }
    else
    {

#line 729
        if(cls_2 == 0U)
        {

#line 730
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_2;

#line 729
        }
        else
        {

#line 731
            if(cls_2 == 1U)
            {

#line 732
                this_1->specular_0 = this_1->specular_0 + c_2;

#line 731
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_2;

#line 731
            }

#line 729
        }

#line 727
    }

#line 735
    return;
}


#line 696
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_3, KernelContext_0 thread* kernelContext_7)
{

#line 696
    float3 _S153 = clampIndirect_0(depth_2, c_3, kernelContext_7);


    this_2->total_0 = this_2->total_0 + _S153;
    if(lightingCompiled_0)
    {

#line 701
        Parts_file_0(this_2, depth_2, cls_3, _S153);

#line 700
    }

    return;
}


#line 351
void addLightGroup_0(uint pixel_1, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_8)
{

#line 351
    bool _S154;

    if(any(isnan(rad_0)))
    {

#line 353
        _S154 = true;

#line 353
    }
    else
    {

#line 353
        _S154 = any(isinf(rad_0));

#line 353
    }

#line 353
    if(_S154)
    {

#line 354
        return;
    }

#line 355
    uint o_0 = 89U * pixel_1 + 65U + (group_0 & 7U) * 3U;
    float device* _S155 = kernelContext_8->lighting_0+o_0;

#line 356
    *_S155 = *_S155 + rad_0.x;
    float device* _S156 = kernelContext_8->lighting_0+(o_0 + 1U);

#line 357
    *_S156 = *_S156 + rad_0.y;
    float device* _S157 = kernelContext_8->lighting_0+(o_0 + 2U);

#line 358
    *_S157 = *_S157 + rad_0.z;
    return;
}


#line 950
float lightTreeImportance_0(uint treeBase_0, uint nodeIdx_0, float3 p_4, float3 n_2, bool isTransmissive_0, KernelContext_0 thread* kernelContext_9)
{
    uint o_1 = treeBase_0 + nodeIdx_0 * 16U;
    float3 bmin_2 = float3(kernelContext_9->emitCdf_0[o_1], kernelContext_9->emitCdf_0[o_1 + 1U], kernelContext_9->emitCdf_0[o_1 + 2U]);
    float energy_0 = kernelContext_9->emitCdf_0[o_1 + 3U];
    float3 bmax_2 = float3(kernelContext_9->emitCdf_0[o_1 + 4U], kernelContext_9->emitCdf_0[o_1 + 5U], kernelContext_9->emitCdf_0[o_1 + 6U]);
    float cosThetaO_0 = kernelContext_9->emitCdf_0[o_1 + 7U];
    float3 axis_0 = float3(kernelContext_9->emitCdf_0[o_1 + 8U], kernelContext_9->emitCdf_0[o_1 + 9U], kernelContext_9->emitCdf_0[o_1 + 10U]);
    float cosThetaE_0 = kernelContext_9->emitCdf_0[o_1 + 11U];
    uint flags_1 = (as_type<uint>((kernelContext_9->emitCdf_0[o_1 + 14U])));
    float sinThetaO_0 = kernelContext_9->emitCdf_0[o_1 + 15U];

    if(energy_0 <= 0.0f)
    {

#line 963
        return 0.0f;
    }

#line 963
    float3 _S158 = float3(0.5f) ;


    float r_2 = length(_S158 * (bmax_2 - bmin_2)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S158 * (bmin_2 + bmax_2) - p_4;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S159 = max(dist2_0, r_2 * r_2);



    bool _S160 = dist_0 > r_2;

#line 976
    float cosU_0;

#line 976
    float sinU_0;

#line 976
    if(_S160)
    {
        float _S161 = min(r_2 * invDist_0, 1.0f);

#line 978
        cosU_0 = sqrt(max(0.0f, 1.0f - _S161 * _S161));

#line 978
        sinU_0 = _S161;

#line 976
    }
    else
    {

#line 976
        cosU_0 = 0.0f;

#line 976
        sinU_0 = 1.0f;

#line 976
    }

#line 976
    bool _S162;

#line 983
    if(!isTransmissive_0)
    {

#line 983
        _S162 = _S160;

#line 983
    }
    else
    {

#line 983
        _S162 = false;

#line 983
    }

#line 983
    float cosIPrime_0;

#line 983
    if(_S162)
    {
        float cosI_0 = clamp(dot(n_2, ddir_0), -1.0f, 1.0f);
        if(cosI_0 < cosU_0)
        {

#line 986
            cosIPrime_0 = max(cosI_0 * cosU_0 + sqrt(max(0.0f, 1.0f - cosI_0 * cosI_0)) * sinU_0, 0.0f);

#line 986
        }
        else
        {

#line 986
            cosIPrime_0 = 1.0f;

#line 986
        }

#line 983
    }
    else
    {

#line 983
        cosIPrime_0 = 1.0f;

#line 983
    }

#line 992
    if(cosIPrime_0 <= 0.0f)
    {

#line 993
        return 0.0f;
    }

    if((flags_1 & 1U) == 0U)
    {

#line 996
        _S162 = _S160;

#line 996
    }
    else
    {

#line 996
        _S162 = false;

#line 996
    }

#line 996
    float emitFactor_0;

#line 996
    if(_S162)
    {

        if((flags_1 & 2U) != 0U)
        {

#line 999
            emitFactor_0 = clamp(abs(dot(axis_0, ddir_0)), 0.0f, 1.0f);

#line 999
        }
        else
        {

#line 999
            emitFactor_0 = clamp(- dot(axis_0, ddir_0), -1.0f, 1.0f);

#line 999
        }

#line 999
        float cosT1_0;

#line 999
        float sinT1_0;



        if(emitFactor_0 < cosU_0)
        {

            float cosT1_1 = clamp(emitFactor_0 * cosU_0 + sqrt(max(0.0f, 1.0f - emitFactor_0 * emitFactor_0)) * sinU_0, -1.0f, 1.0f);
            float _S163 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 1007
            cosT1_0 = cosT1_1;

#line 1007
            sinT1_0 = _S163;

#line 1003
        }
        else
        {

#line 1003
            cosT1_0 = 1.0f;

#line 1003
            sinT1_0 = 0.0f;

#line 1003
        }

#line 1003
        float cosTPrime_0;

#line 1010
        if(cosT1_0 < cosThetaO_0)
        {

#line 1010
            cosTPrime_0 = clamp(cosT1_0 * cosThetaO_0 + sinT1_0 * sinThetaO_0, -1.0f, 1.0f);

#line 1010
        }
        else
        {

#line 1010
            cosTPrime_0 = 1.0f;

#line 1010
        }

        if(cosTPrime_0 <= cosThetaE_0)
        {

#line 1013
            return 0.0f;
        }

#line 1013
        emitFactor_0 = max(cosTPrime_0, 9.9999997473787516e-05f);

#line 996
    }
    else
    {

#line 996
        emitFactor_0 = 1.0f;

#line 996
    }

#line 1016
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S159;
}


#line 318
float lum_0(float3 c_4)
{

#line 318
    return dot(c_4, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 903
uint packOct16_0(float3 n_3)
{
    float _S164 = n_3.z;
    float2 p_5 = n_3.xy * float2((1.0f / max(abs(n_3.x) + abs(n_3.y) + abs(_S164), 9.99999993922529029e-09f))) ;

#line 906
    float2 p_6;
    if(_S164 < 0.0f)
    {

#line 907
        float _S165;

        if((p_5.x) >= 0.0f)
        {

#line 909
            _S165 = 1.0f;

#line 909
        }
        else
        {

#line 909
            _S165 = -1.0f;

#line 909
        }

#line 909
        float _S166;

#line 909
        if((p_5.y) >= 0.0f)
        {

#line 909
            _S166 = 1.0f;

#line 909
        }
        else
        {

#line 909
            _S166 = -1.0f;

#line 909
        }

#line 909
        p_6 = (float2(1.0f)  - abs(p_5.yx)) * float2(_S165, _S166);

#line 907
    }
    else
    {

#line 907
        p_6 = p_5;

#line 907
    }

#line 914
    return (uint(int(round(clamp(p_6.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_6.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 1019
bool lightTreeSample_0(uint treeBase_1, float3 p_7, float3 n_4, bool isTransmissive_1, float u_1, uint thread* taggedId_0, float thread* pdf_0, KernelContext_0 thread* kernelContext_10)
{

    *pdf_0 = 1.0f;
    *taggedId_0 = 0U;

#line 1023
    uint node_0 = 0U;

#line 1023
    float _S167 = u_1;

#line 1023
    uint step_0 = 0U;
    for(;;)
    {

#line 1024
        if(step_0 < 34U)
        {
        }
        else
        {

#line 1024
            break;
        }
        uint o_2 = treeBase_1 + node_0 * 16U;
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_10->emitCdf_0[o_2 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 1028
            float _S168 = lightTreeImportance_0(treeBase_1, node_0, p_7, n_4, isTransmissive_1, kernelContext_10);


            if(_S168 <= 0.0f)
            {

#line 1032
                return false;
            }

#line 1033
            *taggedId_0 = (as_type<uint>((kernelContext_10->emitCdf_0[o_2 + 12U])));
            return true;
        }
        uint left_0 = (as_type<uint>((kernelContext_10->emitCdf_0[o_2 + 12U])));

#line 1036
        float _S169 = lightTreeImportance_0(treeBase_1, left_0, p_7, n_4, isTransmissive_1, kernelContext_10);

#line 1036
        float _S170 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_7, n_4, isTransmissive_1, kernelContext_10);



        float sum_0 = _S169 + _S170;
        if(sum_0 <= 0.0f)
        {

#line 1042
            return false;
        }

#line 1043
        float pl_0 = _S169 / sum_0;
        if(_S167 < pl_0)
        {
            float _S171 = min(_S167 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * pl_0;

#line 1047
            node_0 = left_0;

#line 1047
            _S167 = _S171;

#line 1044
        }
        else
        {

#line 1052
            float _S172 = 1.0f - pl_0;

#line 1052
            float _S173 = min((_S167 - pl_0) / max(_S172, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * _S172;

#line 1053
            node_0 = rightOrLeaf_0;

#line 1053
            _S167 = _S173;

#line 1044
        }

#line 1024
        step_0 = step_0 + 1U;

#line 1024
    }

#line 1057
    return false;
}


#line 363
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_11)
{
    float _S174 = dot(d_0, float3((as_type<float>((kernelContext_11->lights_0[po_0]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 2U])))));
    float _S175 = dot(d_0, float3((as_type<float>((kernelContext_11->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_11->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 368
    float ph_0;
    if((abs(_S174) + abs(_S175)) > 1.00000001168609742e-07f)
    {

#line 369
        ph_0 = degrees_0(atan2(_S175, _S174));

#line 369
    }
    else
    {

#line 369
        ph_0 = 0.0f;

#line 369
    }
    if(ph_0 < 0.0f)
    {

#line 370
        ph_0 = ph_0 + 360.0f;

#line 370
    }

    uint _S176 = min(uint(th_0), 179U);
    uint _S177 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S176);

    uint t_2 = po_0 + 9U;
    uint _S178 = t_2 + _S177 * 181U + _S176;
    uint _S179 = t_2 + (_S177 + 1U) * 181U + _S176;
    return mix(mix((as_type<float>((kernelContext_11->lights_0[_S178]))), (as_type<float>((kernelContext_11->lights_0[_S178 + 1U]))), ft_0), mix((as_type<float>((kernelContext_11->lights_0[_S179]))), (as_type<float>((kernelContext_11->lights_0[_S179 + 1U]))), ft_0), ph_0 - float(_S177));
}


#line 155 "shaders/include/volume.slang"
float evalHG_0(float cosTheta_0, float g_0)
{
    float g2_0 = g_0 * g_0;
    float _S180 = max(1.0f + g2_0 - 2.0f * g_0 * cosTheta_0, 9.9999997473787516e-06f);
    return (1.0f - g2_0) / (12.566370964050293f * _S180 * sqrt(_S180));
}


#line 335 "shaders/include/pt_core.slang"
uint emitterLightGroup_0(float packed_0)
{

#line 335
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 336
float emitterSpreadCos_0(float packed_1)
{

#line 336
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 343
        return 1.0f;
    }

#line 344
    if(cosOut_0 <= cosHalf_0)
    {

#line 345
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 287
void basis_0(float3 n_5, float3 thread* t_3, float3 thread* b_0)
{

#line 287
    float3 a_1;

    if((abs(n_5.x)) > 0.89999997615814209f)
    {

#line 289
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 289
    }
    else
    {

#line 289
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 289
    }
    float3 _S181 = normalize(cross(n_5, a_1));

#line 290
    *b_0 = _S181;
    *t_3 = cross(_S181, n_5);
    return;
}


#line 463
uint sampleAlias_0(float device* table_0, uint base_0, uint n_6, float u_2)
{
    float x_1 = u_2 * float(n_6);
    uint _S182 = min(uint(x_1), n_6 - 1U);

    uint _S183 = base_0 + 2U * _S182;

#line 468
    uint _S184;

#line 468
    if((x_1 - float(_S182)) < table_0[_S183])
    {

#line 468
        _S184 = _S182;

#line 468
    }
    else
    {

#line 468
        _S184 = (as_type<uint>((table_0[_S183 + 1U])));

#line 468
    }

#line 468
    return _S184;
}


#line 405
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_12)
{
    uint o_3 = 3U * (j_0 * kernelContext_12->params_0[int(24)] + i_1);
    return float3(kernelContext_12->envPixels_0[o_3], kernelContext_12->envPixels_0[o_3 + 1U], kernelContext_12->envPixels_0[o_3 + 2U]);
}


#line 471
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_1, float3 thread* le_0, KernelContext_0 thread* kernelContext_13)
{
    uint w_5 = kernelContext_13->params_0[int(24)];
    uint h_3 = kernelContext_13->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_13->envMarginal_0, 0U, h_3, u1_0);
    uint i_2 = sampleAlias_0(kernelContext_13->envCond_0, j_1 * w_5 * 2U, w_5, u2_0);
    float phi_0 = ((float(i_2) + u3_0) / float(w_5) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_3) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 479
    float3 _S185 = envTexel_0(i_2, j_1, kernelContext_13);
    *le_0 = _S185;
    float _S186 = lum_0(_S185);

#line 481
    float _S187 = pf_0(26U, kernelContext_13);

#line 481
    *pdf_1 = _S186 * _S187;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 168
float3 vertexPos_0(uint v_9, KernelContext_0 thread* kernelContext_14)
{

#line 168
    uint _S188 = 3U * v_9;

#line 168
    return float3(kernelContext_14->positions_0[_S188], kernelContext_14->positions_0[_S188 + 1U], kernelContext_14->positions_0[_S188 + 2U]);
}


#line 170
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 184
InstXform_0 loadInstXform_0(uint base_1, KernelContext_0 thread* kernelContext_15)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_15->instances_0[base_1]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 2U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_15->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 6U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_15->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 10U]))), (as_type<float>((kernelContext_15->instances_0[base_1 + 11U]))));
    return xf_0;
}

float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_8)
{
    return float3(dot(xf_1->r0_0.xyz, p_8) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_8) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_8) + xf_1->r2_0.w);
}


#line 217
float3 transformPoint_0(uint base_2, float3 p_9, KernelContext_0 thread* kernelContext_16)
{

#line 217
    InstXform_0 _S189 = loadInstXform_0(base_2, kernelContext_16);

#line 217
    thread InstXform_0 _S190 = _S189;

#line 217
    float3 _S191 = xformPoint_0(&_S190, p_9);

    return _S191;
}


#line 1350
float3 triOutwardNormal_0(uint instIdx_0, uint primIdx_0, KernelContext_0 thread* kernelContext_17)
{
    uint inst_1 = instIdx_0 * 16U;
    uint tri_0 = kernelContext_17->instances_0[inst_1 + 1U] + 3U * primIdx_0;
    uint vo_0 = kernelContext_17->instances_0[inst_1];
    uint _S192 = inst_1 + 4U;

#line 1355
    float3 _S193 = vertexPos_0(kernelContext_17->indices_0[tri_0] + vo_0, kernelContext_17);

#line 1355
    float3 _S194 = transformPoint_0(_S192, _S193, kernelContext_17);

#line 1355
    float3 _S195 = vertexPos_0(kernelContext_17->indices_0[tri_0 + 1U] + vo_0, kernelContext_17);

#line 1355
    float3 _S196 = transformPoint_0(_S192, _S195, kernelContext_17);

#line 1355
    float3 _S197 = vertexPos_0(kernelContext_17->indices_0[tri_0 + 2U] + vo_0, kernelContext_17);

#line 1355
    float3 _S198 = transformPoint_0(_S192, _S197, kernelContext_17);


    float3 c_5 = cross(_S196 - _S194, _S198 - _S194);
    float l2_0 = dot(c_5, c_5);

#line 1359
    float3 _S199;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1360
        _S199 = c_5 * float3(rsqrt(l2_0)) ;

#line 1360
    }
    else
    {

#line 1360
        _S199 = float3(0.0f, 1.0f, 0.0f);

#line 1360
    }

#line 1360
    return _S199;
}


#line 274
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 278
        return 1.0f;
    }

#line 279
    float cost_0 = sqrt(1.0f - s2_0);
    float _S200 = eta_0 * cost_0;

#line 280
    float rs_0 = (cosi_0 - _S200) / (cosi_0 + _S200);
    float _S201 = eta_0 * cosi_0;

#line 281
    float rp_0 = (_S201 - cost_0) / (_S201 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 487
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_18)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_18->texInfo_0[ti_0 + 1U], kernelContext_18->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_18->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_18->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 763
float opacityAt_0(uint instIdx_1, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_19)
{
    uint _S202 = instIdx_1 * 16U;

#line 765
    uint mi_0 = kernelContext_19->instances_0[_S202 + 2U] * 56U;
    float op_0 = kernelContext_19->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_19->materials_0[mi_0 + 23U]);

#line 767
    bool _S203;
    if(tex_1 > 0U)
    {

#line 768
        _S203 = op_0 > 0.0f;

#line 768
    }
    else
    {

#line 768
        _S203 = false;

#line 768
    }

#line 768
    float op_1;

#line 768
    if(_S203)
    {
        uint tri_1 = kernelContext_19->instances_0[_S202 + 1U] + 3U * prim_1;
        uint vo_1 = kernelContext_19->instances_0[_S202];
        float2 uv0_0 = float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_1] + vo_1)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_1] + vo_1) + 1U]);
        uint _S204 = tri_1 + 1U;
        uint _S205 = tri_1 + 2U;

#line 774
        float3 _S206 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S204] + vo_1)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S204] + vo_1) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S205] + vo_1)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S205] + vo_1) + 1U]) - uv0_0), 0.0f, kernelContext_19);

#line 774
        op_1 = op_0 * _S206.x;

#line 768
    }
    else
    {

#line 768
        op_1 = op_0;

#line 768
    }

#line 777
    return op_1;
}


#line 831
float3 shadowTransmittance_0(float3 o_4, float3 d_1, float tmax_0, KernelContext_0 thread* kernelContext_20)
{

#line 831
    bool _S207;

    if(!alphaCompiled_0)
    {

#line 833
        _S207 = true;

#line 833
    }
    else
    {

#line 833
        _S207 = kernelContext_20->params_0[int(81)] == 0U;

#line 833
    }

#line 833
    float3 _S208;

#line 833
    if(_S207)
    {
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = o_4;
        (&ray_1)->Direction_0 = d_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_20->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 842
            bool _S209 = ((&q_2)->next());

#line 842
            if(_S209)
            {
            }
            else
            {

#line 842
                break;
            }

#line 842
        }
        uint _S210 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 843
        if(_S210 == 1U)
        {

#line 843
            _S208 = float3(0.0f) ;

#line 843
        }
        else
        {

#line 843
            _S208 = float3(1.0f) ;

#line 843
        }

#line 843
        return _S208;
    }
    float3 _S211 = float3(1.0f) ;

#line 845
    uint layer_0 = 0U;

#line 845
    _S208 = o_4;

#line 845
    float _S212 = tmax_0;

#line 845
    float3 tr_0 = _S211;
    for(;;)
    {

#line 846
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 846
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S208;
        (&ray_2)->Direction_0 = d_1;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S212;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_20->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 855
            bool _S213 = ((&q_3)->next());

#line 855
            if(_S213)
            {
            }
            else
            {

#line 855
                break;
            }

#line 855
        }
        uint _S214 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 856
        if(_S214 != 1U)
        {

#line 857
            return tr_0;
        }

#line 858
        uint hitInst_0 = ((&q_3)->get_committed_instance_id());
        uint hitPrim_0 = ((&q_3)->get_committed_primitive_id());
        float2 bary_2 = ((&q_3)->get_committed_triangle_barycentric_coord());
        uint mi_1 = kernelContext_20->instances_0[hitInst_0 * 16U + 2U] * 56U;
        uint matFlags_0 = (as_type<uint>((kernelContext_20->materials_0[mi_1 + 35U])));

#line 862
        float trans_0;
        if(transmissionCompiled_0)
        {

#line 863
            trans_0 = kernelContext_20->materials_0[mi_1 + 8U];

#line 863
        }
        else
        {

#line 863
            trans_0 = 0.0f;

#line 863
        }
        float metallic_0 = kernelContext_20->materials_0[mi_1 + 6U];
        if(transmissionCompiled_0)
        {

#line 865
            _S207 = (matFlags_0 & 4U) != 0U;

#line 865
        }
        else
        {

#line 865
            _S207 = false;

#line 865
        }

#line 865
        bool _S215;

#line 865
        if(_S207)
        {

#line 865
            _S215 = trans_0 > 0.0f;

#line 865
        }
        else
        {

#line 865
            _S215 = false;

#line 865
        }

#line 865
        bool _S216;

#line 865
        if(_S215)
        {

#line 865
            _S216 = metallic_0 < 1.0f;

#line 865
        }
        else
        {

#line 865
            _S216 = false;

#line 865
        }

#line 865
        if(_S216)
        {

            float3 glassTint_0 = float3(kernelContext_20->materials_0[mi_1], kernelContext_20->materials_0[mi_1 + 1U], kernelContext_20->materials_0[mi_1 + 2U]);
            float _S217 = max(kernelContext_20->materials_0[mi_1 + 9U], 1.0f);

#line 869
            float3 _S218 = triOutwardNormal_0(hitInst_0, hitPrim_0, kernelContext_20);



            float3 tr_1 = tr_0 * (glassTint_0 * float3((trans_0 * (1.0f - metallic_0) * (1.0f - fresnelDielectric_0(max(abs(dot(_S218, d_1)), 0.05000000074505806f), _S217)))) );
            if((max(tr_1.x, max(tr_1.y, tr_1.z))) <= 0.0010000000474974513f)
            {

#line 875
                return float3(0.0f) ;
            }

#line 875
            tr_0 = tr_1;

#line 865
        }
        else
        {

#line 865
            float _S219 = opacityAt_0(hitInst_0, hitPrim_0, bary_2, kernelContext_20);

#line 880
            if(_S219 >= 1.0f)
            {

#line 881
                return float3(0.0f) ;
            }
            uint h_4 = (((((((as_type<uint>((_S208.x))) * 73856093U) ^ ((as_type<uint>((_S208.y))) * 19349663U)) ^ ((as_type<uint>((_S208.z))) * 83492791U)) ^ ((as_type<uint>((d_1.x))) * 2654435761U)) ^ ((as_type<uint>((d_1.y))) * 40503U)) ^ ((as_type<uint>((d_1.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

            uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

            uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

            if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S219)
            {

#line 890
                return float3(0.0f) ;
            }

#line 865
        }

#line 892
        float _S220 = ((&q_3)->get_committed_distance());

#line 892
        float adv_0 = _S220 + 9.9999997473787516e-05f;
        float3 _S221 = _S208 + d_1 * float3(adv_0) ;
        float _S222 = _S212 - adv_0;
        if(_S222 <= 0.0f)
        {

#line 896
            return tr_0;
        }

#line 846
        layer_0 = layer_0 + 1U;

#line 846
        _S208 = _S221;

#line 846
        _S212 = _S222;

#line 846
    }

#line 898
    return float3(0.0f) ;
}


#line 187 "shaders/include/volume.slang"
float volumeRatioTransmittanceOne_0(uint device* sceneExt_6, const VolumeHeader_0 thread* v_10, float3 org_7, float3 dir_7, float tMax_5, uint thread* rngState_2)
{

#line 193
    float tr_2;

#line 193
    float3 _S223 = v_10->bmin_0;

#line 193
    float3 _S224 = v_10->bmax_0;


    thread float tEnter_1;

#line 196
    thread float tExit_1;
    bool _S225 = volumeIntersectAABB_0(org_7, dir_7, v_10->bmin_0, v_10->bmax_0, tMax_5, &tEnter_1, &tExit_1);

#line 197
    if(!_S225)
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
    float3 extent_1 = _S224 - _S223;

#line 202
    uint3 _S226 = v_10->mdim_0;
    float3 _S227 = float3(v_10->mdim_0);

#line 203
    float3 cellSize_1 = extent_1 / _S227;

    thread int3 c_6 = clamp(int3(floor(saturate((org_7 + dir_7 * float3(tEnter_1)  - _S223) / extent_1) * _S227)), int3(int(0), int(0), int(0)), int3(v_10->mdim_0) - int3(int(1)) );
    float _S228 = dir_7.x;

#line 206
    int _S229;

#line 206
    if(_S228 >= 0.0f)
    {

#line 206
        _S229 = int(1);

#line 206
    }
    else
    {

#line 206
        _S229 = int(-1);

#line 206
    }

#line 206
    float _S230 = dir_7.y;

#line 206
    int _S231;

#line 206
    if(_S230 >= 0.0f)
    {

#line 206
        _S231 = int(1);

#line 206
    }
    else
    {

#line 206
        _S231 = int(-1);

#line 206
    }

#line 206
    float _S232 = dir_7.z;

#line 206
    int _S233;

#line 206
    if(_S232 >= 0.0f)
    {

#line 206
        _S233 = int(1);

#line 206
    }
    else
    {

#line 206
        _S233 = int(-1);

#line 206
    }

    bool _S234 = (abs(_S228)) > 9.99999993922529029e-09f;

#line 208
    float _S235;

#line 208
    if(_S234)
    {

#line 208
        _S235 = abs(cellSize_1.x / _S228);

#line 208
    }
    else
    {

#line 208
        _S235 = 1.00000001504746622e+30f;

#line 208
    }
    bool _S236 = (abs(_S230)) > 9.99999993922529029e-09f;

#line 209
    float _S237;

#line 209
    if(_S236)
    {

#line 209
        _S237 = abs(cellSize_1.y / _S230);

#line 209
    }
    else
    {

#line 209
        _S237 = 1.00000001504746622e+30f;

#line 209
    }
    bool _S238 = (abs(_S232)) > 9.99999993922529029e-09f;

#line 210
    float _S239;

#line 210
    if(_S238)
    {

#line 210
        _S239 = abs(cellSize_1.z / _S232);

#line 210
    }
    else
    {

#line 210
        _S239 = 1.00000001504746622e+30f;

#line 210
    }


    int _S240 = c_6.x;

#line 213
    int _S241;

#line 213
    if(_S229 > int(0))
    {

#line 213
        _S241 = int(1);

#line 213
    }
    else
    {

#line 213
        _S241 = int(0);

#line 213
    }

#line 213
    float _S242 = float(_S240 + _S241);
    int _S243 = c_6.y;

#line 214
    if(_S231 > int(0))
    {

#line 214
        _S241 = int(1);

#line 214
    }
    else
    {

#line 214
        _S241 = int(0);

#line 214
    }

#line 214
    float _S244 = float(_S243 + _S241);
    int _S245 = c_6.z;

#line 215
    if(_S233 > int(0))
    {

#line 215
        _S241 = int(1);

#line 215
    }
    else
    {

#line 215
        _S241 = int(0);

#line 215
    }

#line 212
    float3 nextPlane_1 = _S223 + float3(_S242, _S244, float(_S245 + _S241)) * cellSize_1;

#line 217
    thread float3 tNext_1;

#line 217
    float t_4;
    if(_S234)
    {

#line 218
        t_4 = (nextPlane_1.x - org_7.x) / _S228;

#line 218
    }
    else
    {

#line 218
        t_4 = 1.00000001504746622e+30f;

#line 218
    }

#line 218
    float tr_3;
    if(_S236)
    {

#line 219
        tr_3 = (nextPlane_1.y - org_7.y) / _S230;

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
    if(_S238)
    {

#line 220
        ts_4 = (nextPlane_1.z - org_7.z) / _S232;

#line 220
    }
    else
    {

#line 220
        ts_4 = 1.00000001504746622e+30f;

#line 220
    }

#line 217
    tNext_1 = float3(t_4, tr_3, ts_4);

#line 217
    t_4 = tEnter_1;

#line 217
    uint s_3 = 0U;

#line 217
    tr_3 = 1.0f;

#line 225
    for(;;)
    {

#line 225
        if(s_3 < 96U)
        {
        }
        else
        {

#line 225
            tr_2 = tr_3;

#line 225
            break;
        }
        float _S246 = min(tExit_1, min(tNext_1.x, min(tNext_1.y, tNext_1.z)));
        if(_S246 > t_4)
        {

            float maj_1 = (as_type<float>((sceneExt_6[v_10->macroOff_0 + (uint(c_6.x) + _S226.x * (uint(c_6.y) + _S226.y * uint(c_6.z)))])));
            if(maj_1 > 0.0f)
            {

#line 232
                uint n_7 = 0U;

#line 232
                ts_4 = t_4;

#line 232
                tr_2 = tr_3;


                for(;;)
                {

#line 235
                    if(n_7 < 256U)
                    {
                    }
                    else
                    {

#line 235
                        break;
                    }
                    uint _S247 = *rngState_2 * 747796405U + 2891336453U;

#line 237
                    *rngState_2 = _S247;
                    uint w_6 = ((_S247 >> ((_S247 >> 28U) + 4U)) ^ _S247) * 277803737U;

                    float ts_5 = ts_4 - log(max(1.0f - float(((w_6 >> 22U) ^ w_6) >> 8U) * 5.9604644775390625e-08f, 1.00000001168609742e-07f)) / maj_1;
                    if(ts_5 >= _S246)
                    {

#line 242
                        break;
                    }

#line 242
                    float _S248 = volumeSampleSigmaT_0(sceneExt_6, v_10, org_7 + dir_7 * float3(ts_5) );

                    float tr_4 = tr_2 * saturate(1.0f - _S248 / maj_1);
                    if(tr_4 < 0.0010000000474974513f)
                    {

                        uint _S249 = *rngState_2 * 747796405U + 2891336453U;

#line 248
                        *rngState_2 = _S249;
                        uint w2_1 = ((_S249 >> ((_S249 >> 28U) + 4U)) ^ _S249) * 277803737U;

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
                    n_7 = n_7 + 1U;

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
        if(_S246 >= (tExit_1 - 9.99999997475242708e-07f))
        {

#line 260
            break;
        }

#line 261
        float eps_1 = _S246 + 9.99999997475242708e-07f;
        if((tNext_1.x) <= eps_1)
        {

#line 262
            c_6.x = c_6.x + _S229;

#line 262
            tNext_1.x = tNext_1.x + _S235;

#line 262
        }
        if((tNext_1.y) <= eps_1)
        {

#line 263
            c_6.y = c_6.y + _S231;

#line 263
            tNext_1.y = tNext_1.y + _S237;

#line 263
        }
        if((tNext_1.z) <= eps_1)
        {

#line 264
            c_6.z = c_6.z + _S233;

#line 264
            tNext_1.z = tNext_1.z + _S239;

#line 264
        }

#line 264
        bool _S250;
        if((c_6.x) < int(0))
        {

#line 265
            _S250 = true;

#line 265
        }
        else
        {

#line 265
            _S250 = (c_6.y) < int(0);

#line 265
        }

#line 265
        bool _S251;

#line 265
        if(_S250)
        {

#line 265
            _S251 = true;

#line 265
        }
        else
        {

#line 265
            _S251 = (c_6.z) < int(0);

#line 265
        }

#line 265
        bool _S252;

#line 265
        if(_S251)
        {

#line 265
            _S252 = true;

#line 265
        }
        else
        {

#line 265
            _S252 = (c_6.x) >= int(_S226.x);

#line 265
        }

#line 265
        bool _S253;

#line 265
        if(_S252)
        {

#line 265
            _S253 = true;

#line 265
        }
        else
        {

#line 265
            _S253 = (c_6.y) >= int(_S226.y);

#line 265
        }

#line 265
        bool _S254;

#line 265
        if(_S253)
        {

#line 265
            _S254 = true;

#line 265
        }
        else
        {

#line 265
            _S254 = (c_6.z) >= int(_S226.z);

#line 265
        }

#line 265
        if(_S254)
        {

#line 266
            break;
        }

#line 225
        uint _S255 = s_3 + 1U;

#line 225
        t_4 = _S246;

#line 225
        s_3 = _S255;

#line 225
        tr_3 = tr_2;

#line 225
    }

#line 268
    return tr_2;
}

float volumeRatioTransmittanceAll_0(uint device* sceneExt_7, uint volCount_1, uint volBase_2, float3 org_8, float3 dir_8, float tMax_6, uint thread* rngState_3)
{

#line 282
    uint _S256 = min(volCount_1, 16U);

#line 282
    uint vi_2 = 0U;

#line 282
    float tr_5 = 1.0f;
    for(;;)
    {

#line 283
        if(vi_2 < _S256)
        {
        }
        else
        {

#line 283
            break;
        }

#line 283
        thread VolumeHeader_0 _S257 = loadVolumeHeader_0(sceneExt_7, volBase_2, vi_2);

#line 283
        float _S258 = volumeRatioTransmittanceOne_0(sceneExt_7, &_S257, org_8, dir_8, tMax_6, rngState_3);


        float tr_6 = tr_5 * _S258;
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



        float _S259 = g_1 * g_1;

#line 172
        float _S260 = 2.0f * g_1;

#line 172
        float sqrTerm_0 = (1.0f - _S259) / max(1.0f + g_1 - _S260 * u1_1, 9.99999997475242708e-07f);

#line 172
        cosTheta_1 = clamp((1.0f + _S259 - sqrTerm_0 * sqrTerm_0) / _S260, -1.0f, 1.0f);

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


#line 67 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1573
uint restirBase_0(uint pixel_2, uint which_0)
{

#line 1573
    return pixel_2 * 80U + which_0 * 28U;
}


#line 1961
void restirClear_0(uint pixel_3, KernelContext_0 thread* kernelContext_21)
{
    uint co_0 = restirBase_0(pixel_3, kernelContext_21->params_0[int(6)] & 1U);
    float _S261 = (as_type<float>((0U)));

#line 1964
    *(kernelContext_21->restir_0+(co_0 + 14U)) = _S261;
    *(kernelContext_21->restir_0+(co_0 + 27U)) = _S261;
    return;
}


#line 412
void envCoords_0(float3 d_2, uint thread* i_3, uint thread* j_2, KernelContext_0 thread* kernelContext_22)
{
    uint w_7 = kernelContext_22->params_0[int(24)];
    uint h_7 = kernelContext_22->params_0[int(25)];

    float v_11 = acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_3 = min(uint((atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_7)), w_7 - 1U);
    *j_2 = min(uint(v_11 * float(h_7)), h_7 - 1U);
    return;
}


#line 456
float envPdf_0(float3 d_3, KernelContext_0 thread* kernelContext_23)
{
    thread uint i_4;

#line 458
    thread uint j_3;

#line 458
    envCoords_0(d_3, &i_4, &j_3, kernelContext_23);

#line 458
    float3 _S262 = envTexel_0(i_4, j_3, kernelContext_23);

    float _S263 = lum_0(_S262);

#line 460
    float _S264 = pf_0(26U, kernelContext_23);

#line 460
    return _S263 * _S264;
}


#line 431
float3 envRadianceBilinear_0(float3 d_4, KernelContext_0 thread* kernelContext_24)
{
    uint w_8 = kernelContext_24->params_0[int(24)];
    uint h_8 = kernelContext_24->params_0[int(25)];


    float fx_0 = (atan2(d_4.x, - d_4.z) * 0.15915493667125702f + 0.5f) * float(w_8) - 0.5f;
    uint _S265 = h_8 - 1U;

#line 438
    float fy_0 = clamp(acos(clamp(d_4.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_8) - 0.5f, 0.0f, float(_S265));
    int i0_2 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_1 = fx_0 - float(i0_2);
    float ty_0 = fy_0 - float(j0_0);
    int _S266 = int(w_8);

#line 443
    int _S267 = i0_2 % _S266;

#line 443
    int _S268 = (_S267 + _S266) % _S266;

#line 443
    uint x0_2 = uint(_S268);
    uint x1_2 = (x0_2 + 1U) % w_8;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S265)));
    uint _S269 = min(y0_0 + 1U, _S265);

#line 446
    float3 _S270 = envTexel_0(x0_2, y0_0, kernelContext_24);

#line 446
    float3 _S271 = envTexel_0(x1_2, y0_0, kernelContext_24);

#line 446
    float3 _S272 = envTexel_0(x0_2, _S269, kernelContext_24);

#line 446
    float3 _S273 = envTexel_0(x1_2, _S269, kernelContext_24);

#line 451
    float3 _S274 = float3(tx_1) ;

#line 451
    return mix(mix(_S270, _S271, _S274), mix(_S272, _S273, _S274), float3(ty_0) );
}


#line 422
float3 envRadiance_0(float3 d_5, KernelContext_0 thread* kernelContext_25)
{
    thread uint i_5;

#line 424
    thread uint j_4;

#line 424
    envCoords_0(d_5, &i_5, &j_4, kernelContext_25);

#line 424
    float3 _S275 = envTexel_0(i_5, j_4, kernelContext_25);

    return _S275;
}


#line 53 "shaders/include/guiding.slang"
uint guideCellHash_0(int3 c_7, uint thread* tag_0)
{
    uint ux_0 = (as_type<uint>((c_7.x)));
    uint uy_0 = (as_type<uint>((c_7.y)));
    uint uz_0 = (as_type<uint>((c_7.z)));
    uint h_9 = ((ux_0 * 73856093U) ^ (uy_0 * 19349663U)) ^ (uz_0 * 83492791U);

    uint h_10 = (h_9 ^ (h_9 >> 16U)) * 2146121005U;

    uint h_11 = (h_10 ^ (h_10 >> 15U)) * 2221713035U;
    uint h_12 = h_11 ^ (h_11 >> 16U);
    uint t_5 = ((ux_0 * 2654435761U) ^ (uy_0 * 2246822519U)) ^ (uz_0 * 3266489917U);
    uint t_6 = t_5 ^ (t_5 >> 16U);

#line 65
    uint _S276;
    if(t_6 == 0U)
    {

#line 66
        _S276 = 1U;

#line 66
    }
    else
    {

#line 66
        _S276 = t_6;

#line 66
    }

#line 66
    *tag_0 = _S276;
    return h_12 & 16383U;
}


#line 29
float2 guideEqualAreaSphereToSquare_0(float3 d_6)
{
    float _S277 = d_6.x;

#line 31
    float x_2 = abs(_S277);
    float _S278 = d_6.y;

#line 32
    float y_0 = abs(_S278);
    float _S279 = d_6.z;
    float r_3 = sqrt(max(1.0f - min(abs(_S279), 1.0f), 0.0f));
    float _S280 = max(x_2, y_0);

#line 35
    float b_1;
    if(_S280 == 0.0f)
    {

#line 36
        b_1 = 0.0f;

#line 36
    }
    else
    {

#line 36
        b_1 = min(x_2, y_0) / _S280;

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
    if(_S279 < 0.0f)
    {


        float _S281 = 1.0f - u_3;

#line 46
        u_4 = 1.0f - v_12;

#line 46
        v_13 = _S281;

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
    if(_S277 < 0.0f)
    {

#line 48
        u_4 = - u_4;

#line 48
    }
    if(_S278 < 0.0f)
    {

#line 49
        v_13 = - v_13;

#line 49
    }
    return float2(saturate(0.5f * (u_4 + 1.0f)), saturate(0.5f * (v_13 + 1.0f)));
}


#line 70
uint guideDirBin_0(float3 dir_9)
{
    float2 uv_1 = guideEqualAreaSphereToSquare_0(dir_9);


    return min(uint(uv_1.y * 8.0f), 7U) * 8U + min(uint(uv_1.x * 8.0f), 7U);
}



void guideRecord_0(uint device* grid_0, uint writeHalf_0, float3 p_10, float3 dir_10, float invCellSize_0, float radLum_0)
{

#line 80
    bool _S282;

    if(!(radLum_0 > 9.9999997473787516e-06f))
    {

#line 82
        _S282 = true;

#line 82
    }
    else
    {

#line 82
        _S282 = isinf(radLum_0);

#line 82
    }

#line 82
    if(_S282)
    {

#line 82
        _S282 = true;

#line 82
    }
    else
    {

#line 82
        _S282 = isnan(radLum_0);

#line 82
    }

#line 82
    if(_S282)
    {

#line 83
        return;
    }
    thread uint tag_1;
    uint cell_0 = guideCellHash_0(int3(floor(p_10 * float3(invCellSize_0) )), &tag_1);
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
        _S282 = prevTag_0 != tag_1;

#line 90
    }
    else
    {

#line 90
        _S282 = false;

#line 90
    }

#line 90
    if(_S282)
    {

#line 91
        return;
    }

    uint _S283 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + guideDirBin_0(dir_10)))), clamp(uint(radLum_0 * 128.0f) + 1U, 1U, 32768U), memory_order_relaxed);
    uint _S284 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + 72U))), 1U, memory_order_relaxed);
    return;
}


#line 72 "shaders/include/pt_core.slang"
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 782
bool occluded_0(float3 o_5, float3 d_7, float tmax_1, KernelContext_0 thread* kernelContext_26)
{

#line 782
    bool _S285;

    if(!alphaCompiled_0)
    {

#line 784
        _S285 = true;

#line 784
    }
    else
    {

#line 784
        _S285 = kernelContext_26->params_0[int(81)] == 0U;

#line 784
    }

#line 784
    if(_S285)
    {
        thread RayDesc_0 ray_3;
        (&ray_3)->Origin_0 = o_5;
        (&ray_3)->Direction_0 = d_7;
        (&ray_3)->TMin_0 = 0.0f;
        (&ray_3)->TMax_0 = tmax_1;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_4;
        (&q_4)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_26->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 793
            bool _S286 = ((&q_4)->next());

#line 793
            if(_S286)
            {
            }
            else
            {

#line 793
                break;
            }

#line 793
        }
        uint _S287 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 794
        return _S287 == 1U;
    }

#line 794
    uint layer_1 = 0U;

#line 794
    float3 _S288 = o_5;

#line 794
    float _S289 = tmax_1;

    for(;;)
    {

#line 796
        if(layer_1 < 8U)
        {
        }
        else
        {

#line 796
            break;
        }
        thread RayDesc_0 ray_4;
        (&ray_4)->Origin_0 = _S288;
        (&ray_4)->Direction_0 = d_7;
        (&ray_4)->TMin_0 = 0.0f;
        (&ray_4)->TMax_0 = _S289;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_5;
        (&q_5)->reset({ (ray_4.Origin_0), (ray_4.Direction_0), (ray_4.TMin_0), (ray_4.TMax_0) }, (kernelContext_26->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 805
            bool _S290 = ((&q_5)->next());

#line 805
            if(_S290)
            {
            }
            else
            {

#line 805
                break;
            }

#line 805
        }
        uint _S291 = (_slang_committed_intersection_type_to_uint((&q_5)->get_committed_intersection_type()));

#line 806
        if(_S291 != 1U)
        {

#line 807
            return false;
        }

#line 808
        uint _S292 = ((&q_5)->get_committed_instance_id());

#line 808
        uint _S293 = ((&q_5)->get_committed_primitive_id());

#line 808
        float2 _S294 = ((&q_5)->get_committed_triangle_barycentric_coord());

#line 808
        float _S295 = opacityAt_0(_S292, _S293, _S294, kernelContext_26);
        if(_S295 >= 1.0f)
        {

#line 810
            return true;
        }
        uint h_13 = (((((((as_type<uint>((_S288.x))) * 73856093U) ^ ((as_type<uint>((_S288.y))) * 19349663U)) ^ ((as_type<uint>((_S288.z))) * 83492791U)) ^ ((as_type<uint>((d_7.x))) * 2654435761U)) ^ ((as_type<uint>((d_7.y))) * 40503U)) ^ ((as_type<uint>((d_7.z))) * 2246822519U)) ^ (layer_1 * 3266489917U);

        uint h_14 = (h_13 ^ (h_13 >> 16U)) * 2146121005U;

        uint h_15 = (h_14 ^ (h_14 >> 15U)) * 2221713035U;

        if((float((h_15 ^ (h_15 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S295)
        {

#line 819
            return true;
        }

#line 820
        float _S296 = ((&q_5)->get_committed_distance());

#line 820
        float adv_1 = _S296 + 9.9999997473787516e-05f;
        float3 _S297 = _S288 + d_7 * float3(adv_1) ;
        float _S298 = _S289 - adv_1;
        if(_S298 <= 0.0f)
        {

#line 824
            return false;
        }

#line 796
        layer_1 = layer_1 + 1U;

#line 796
        _S288 = _S297;

#line 796
        _S289 = _S298;

#line 796
    }

#line 826
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_11, float3 ng_0, float rayT_0)
{

    return p_11 + ng_0 * float3(max(max(max(abs(p_11.x), abs(p_11.y)), max(abs(p_11.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1574 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1574
    return pixel_4 * 80U + 56U;
}


#line 229
float3 vertexNormal_0(uint v_14, KernelContext_0 thread* kernelContext_27)
{

#line 229
    uint _S299 = 3U * v_14;

#line 229
    return float3(kernelContext_27->vnormals_0[_S299], kernelContext_27->vnormals_0[_S299 + 1U], kernelContext_27->vnormals_0[_S299 + 2U]);
}


#line 177
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 201
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S300 = xf_2->r1_0.xyz;

#line 203
    float3 _S301 = xf_2->r2_0.xyz;

#line 203
    float3 c0_1 = cross(_S300, _S301);
    float3 _S302 = xf_2->r0_0.xyz;

#line 204
    float s_4;

#line 204
    if((dot(_S302, c0_1)) < 0.0f)
    {

#line 204
        s_4 = -1.0f;

#line 204
    }
    else
    {

#line 204
        s_4 = 1.0f;

#line 204
    }
    thread NormalXform_0 nx_2;
    (&nx_2)->c0_0 = float3(s_4)  * c0_1;
    (&nx_2)->c1_0 = float3(s_4)  * cross(_S301, _S302);
    (&nx_2)->c2_0 = float3(s_4)  * cross(_S302, _S300);
    return nx_2;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_3, float3 n_8)
{
    return float3(dot(nx_3->c0_0, n_8), dot(nx_3->c1_0, n_8), dot(nx_3->c2_0, n_8));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_8, float3 n_9)
{
    float l_0 = dot(n_9, n_9);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S303 = n_9 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_8, _S303), 0.0f))  * _S303;
}

float3 shadingPointOffset_0(float3 p_12, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S304 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S305 = float3(b1_0) ;

#line 20
    float3 _S306 = float3(b2_0) ;

#line 20
    float s_5;



    if((dot(_S304 * n0_0 + _S305 * n1_0 + _S306 * n2_0, ng_1)) < 0.0f)
    {

#line 24
        s_5 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_5 = 1.0f;

#line 24
    }
    return p_12 + _S304 * terminatorLift_0(p_12 - p0_0, float3(s_5)  * n0_0) + _S305 * terminatorLift_0(p_12 - p1_0, float3(s_5)  * n1_0) + _S306 * terminatorLift_0(p_12 - p2_0, float3(s_5)  * n2_0);
}


#line 78 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 332
uint emitMask_0(uint inst_2, KernelContext_0 thread* kernelContext_28)
{

#line 332
    return kernelContext_28->lights_0[kernelContext_28->params_0[int(5)] * 20U + 5888U + 2U * inst_2 + 1U];
}


#line 331
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_29)
{

#line 331
    return kernelContext_29->lights_0[kernelContext_29->params_0[int(5)] * 20U + 5888U + 2U * inst_3];
}


#line 917
float3 unpackOct16_0(uint packed_3)
{
    float x_3 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_1 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S307 = 1.0f - abs(x_3) - abs(y_1);

#line 921
    thread float3 n_10 = float3(x_3, y_1, _S307);
    if(_S307 < 0.0f)
    {

#line 922
        float _S308;

        if((n_10.x) >= 0.0f)
        {

#line 924
            _S308 = 1.0f;

#line 924
        }
        else
        {

#line 924
            _S308 = -1.0f;

#line 924
        }

#line 924
        float _S309;

#line 924
        if((n_10.y) >= 0.0f)
        {

#line 924
            _S309 = 1.0f;

#line 924
        }
        else
        {

#line 924
            _S309 = -1.0f;

#line 924
        }
        n_10.xy = (float2(1.0f)  - abs(n_10.yx)) * float2(_S308, _S309);

#line 922
    }

#line 927
    return normalize(n_10);
}


#line 1060
float lightTreePdf_0(uint triIdx_0, float3 p_13, float3 n_11, bool isTransmissive_2, KernelContext_0 thread* kernelContext_30)
{
    uint emitterCount_0 = kernelContext_30->params_0[int(23)];
    uint treeNodes_0 = kernelContext_30->params_0[int(111)];

#line 1063
    bool _S310;
    if(treeNodes_0 == 0U)
    {

#line 1064
        _S310 = true;

#line 1064
    }
    else
    {

#line 1064
        _S310 = triIdx_0 >= emitterCount_0;

#line 1064
    }

#line 1064
    if(_S310)
    {

#line 1065
        return 0.0f;
    }

#line 1066
    uint treeBase_2 = 2U * emitterCount_0;

    uint _S311 = (as_type<uint>((kernelContext_30->emitCdf_0[treeBase_2 + treeNodes_0 * 16U + triIdx_0])));

#line 1068
    uint node_1 = 0U;

#line 1068
    uint step_1 = 0U;

#line 1068
    float pdf_3 = 1.0f;

#line 1068
    uint trail_0 = _S311;


    for(;;)
    {

#line 1071
        if(step_1 < 34U)
        {
        }
        else
        {

#line 1071
            break;
        }
        uint o_6 = treeBase_2 + node_1 * 16U;
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_30->emitCdf_0[o_6 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 1076
            return pdf_3;
        }

#line 1077
        uint left_1 = (as_type<uint>((kernelContext_30->emitCdf_0[o_6 + 12U])));

#line 1077
        float _S312 = lightTreeImportance_0(treeBase_2, left_1, p_13, n_11, isTransmissive_2, kernelContext_30);

#line 1077
        float _S313 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_13, n_11, isTransmissive_2, kernelContext_30);



        float sum_1 = _S312 + _S313;
        if(sum_1 <= 0.0f)
        {

#line 1083
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_4 = pdf_3 * (_S313 / sum_1);

#line 1088
            node_1 = rightOrLeaf_1;

#line 1088
            pdf_3 = pdf_4;

#line 1086
        }
        else
        {

#line 1093
            float pdf_5 = pdf_3 * (_S312 / sum_1);

#line 1093
            node_1 = left_1;

#line 1093
            pdf_3 = pdf_5;

#line 1086
        }

#line 1071
        step_1 = step_1 + 1U;

#line 1071
        trail_0 = trail_1;

#line 1071
    }

#line 1097
    return 0.0f;
}


#line 1115
float3 spectralWeight_0(float u_5)
{
    float lam_0 = 660.0f - 220.0f * u_5;
    float dr_0 = (lam_0 - 615.0f) / 42.0f;
    float dv_0 = (lam_0 - 445.0f) / 16.0f;
    float dg_0 = (lam_0 - 540.0f) / 42.0f;
    float db_0 = (lam_0 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}



float dispersiveIor_0(float ior_0, float dispersion_0, float u_6)
{
    float lam_1 = 660.0f - 220.0f * u_6;


    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 329
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_31)
{

#line 329
    return (as_type<float>((kernelContext_31->lights_0[kernelContext_31->params_0[int(5)] * 20U + i_6])));
}


#line 530
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_32)
{
    float x_4 = saturate(cosO_0) * 31.0f;
    float y_2 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S314 = min(uint(x_4), 30U);
    uint _S315 = min(uint(y_2), 30U);
    float fx_1 = x_4 - float(_S314);
    float fy_1 = y_2 - float(_S315);
    uint _S316 = _S315 * 32U + _S314;

#line 538
    float _S317 = albedoAt_0(_S316, kernelContext_32);

#line 538
    float _S318 = albedoAt_0(_S316 + 1U, kernelContext_32);

#line 538
    float a_2 = mix(_S317, _S318, fx_1);
    uint _S319 = (_S315 + 1U) * 32U + _S314;

#line 539
    float _S320 = albedoAt_0(_S319, kernelContext_32);

#line 539
    float _S321 = albedoAt_0(_S319 + 1U, kernelContext_32);
    return mix(a_2, mix(_S320, _S321, fx_1), fy_1);
}


#line 557
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_1, bool outside_0, KernelContext_0 thread* kernelContext_33)
{
    float x_5 = saturate(cosO_1) * 15.0f;
    float y_3 = saturate(rough_0) * 15.0f;
    float z_1 = clamp((ior_1 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S322 = min(uint(x_5), 14U);
    uint _S323 = min(uint(y_3), 14U);
    uint z0_2 = uint(z_1);
    float _S324 = x_5 - float(_S322);
    float _S325 = y_3 - float(_S323);
    float fz_0 = z_1 - float(z0_2);

#line 567
    uint k_0;
    if(outside_0)
    {

#line 568
        k_0 = 0U;

#line 568
    }
    else
    {

#line 568
        k_0 = 9U;

#line 568
    }

#line 568
    uint _S326 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_8;

#line 569
    k_0 = 0U;
    for(;;)
    {

#line 570
        if(k_0 < 2U)
        {
        }
        else
        {

#line 570
            break;
        }

        uint _S327 = 1280U + (_S326 + ((z0_2 + k_0) * 16U + _S323) * 16U + _S322);

#line 573
        float _S328 = albedoAt_0(_S327, kernelContext_33);

#line 573
        float _S329 = albedoAt_0(_S327 + 1U, kernelContext_33);

#line 573
        float a_3 = mix(_S328, _S329, _S324);
        uint _S330 = _S327 + 16U;

#line 574
        float _S331 = albedoAt_0(_S330, kernelContext_33);

#line 574
        float _S332 = albedoAt_0(_S330 + 1U, kernelContext_33);
        c_8[k_0] = mix(a_3, mix(_S331, _S332, _S324), _S325);

#line 570
        k_0 = k_0 + 1U;

#line 570
    }

#line 577
    return mix(c_8[int(0)], c_8[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_4, KernelContext_0 thread* kernelContext_34)
{
    float x_6 = saturate(cosO_2) * 15.0f;
    float y_4 = saturate(r_4) * 15.0f;
    uint _S333 = min(uint(x_6), 14U);
    uint _S334 = min(uint(y_4), 14U);
    float fx_2 = x_6 - float(_S333);
    float fy_2 = y_4 - float(_S334);
    uint _S335 = 1024U + _S334 * 16U + _S333;

#line 589
    float _S336 = albedoAt_0(_S335, kernelContext_34);

#line 589
    float _S337 = albedoAt_0(_S335 + 1U, kernelContext_34);

#line 589
    float a_4 = mix(_S336, _S337, fx_2);
    uint _S338 = 1024U + (_S334 + 1U) * 16U + _S333;

#line 590
    float _S339 = albedoAt_0(_S338, kernelContext_34);

#line 590
    float _S340 = albedoAt_0(_S338 + 1U, kernelContext_34);
    return mix(a_4, mix(_S339, _S340, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S341 = rgb_0.x;

#line 58
    float _S342 = rgb_0.y;

#line 58
    float _S343 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S341 - 0.014611000195145607f * _S342 + 0.039239998906850815f * _S343, -0.17695799469947815f * _S341 + 1.2392250299453735f * _S342 - 0.0622670017182827f * _S343, 0.048197001218795776f * _S341 - 0.034299999475479126f * _S342 + 0.98610299825668335f * _S343), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S344 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S344;
    float _S345 = n1_1 * cos1_0;

#line 110
    float _S346 = n2_1 * _S344;

#line 110
    *rs_1 = (_S345 - _S346) / max(_S345 + _S346, 9.99999997475242708e-07f);
    float _S347 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S347 - n1_1 * *cos2_0) / max(_S347 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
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
    float _S348 = lam_3 - 442.0f;

#line 22
    float _S349;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S349 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S349 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_2 = _S348 * _S349;
    float _S350 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S349 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S349 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S350 * _S349;
    float _S351 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S349 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S349 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S351 * _S349;
    float x_7 = 0.3619999885559082f * exp(-0.5f * t1_2 * t1_2) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S352 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S349 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S349 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_2 = _S352 * _S349;
    float _S353 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S349 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S349 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_2 = _S353 * _S349;
    float y_5 = 0.82099997997283936f * exp(-0.5f * u1_2 * u1_2) + 0.28600001335144043f * exp(-0.5f * u2_2 * u2_2);

    float _S354 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S349 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S349 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S354 * _S349;
    float _S355 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S349 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S349 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S355 * _S349;

    return float3(x_7, y_5, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S356 = xyz_0.x;

#line 43
    float _S357 = xyz_0.y;

#line 43
    float _S358 = xyz_0.z;



    return float3(3.2404541969299316f * _S356 - 1.5371384620666504f * _S357 - 0.49853140115737915f * _S358, -0.96926599740982056f * _S356 + 1.8760107755661011f * _S357 + 0.041556000709533691f * _S358, 0.055643398314714432f * _S356 - 0.20402589440345764f * _S357 + 1.057225227355957f * _S358) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_2, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_2, float3 albedo_2)
{

#line 177
    float3 _S359 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S359;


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

        float3 acc_1 = acc_0 + float3(evalThinFilmAirySingle_0(cosI_2, iorFilm_1, thicknessNm_1, iorBase_1, metallic_2, baseF0_0, lam_5))  * spectralCmfRgb_0(lam_5);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_0 = acc_1;

#line 180
    }

#line 187
    return saturate(acc_0 * float3(0.125f) );
}


#line 231 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_3, float u2_3)
{
    float r_5 = sqrt(u1_3);
    float phi_4 = 6.2831854820251465f * u2_3;
    return float3(r_5 * cos(phi_4), r_5 * sin(phi_4), sqrt(max(0.0f, 1.0f - u1_3)));
}


#line 1366
bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_7, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_35)
{

#line 1378
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1381
    uint hop_0 = 0U;

#line 1381
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1382
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1382
            break;
        }
        float rem_0 = tMax_7 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1386
            return false;
        }

#line 1387
        thread RayDesc_0 r_6;
        (&r_6)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_6)->Direction_0 = rd_0;
        (&r_6)->TMin_0 = 0.0f;
        (&r_6)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_6;
        (&q_6)->reset({ (r_6.Origin_0), (r_6.Direction_0), (r_6.TMin_0), (r_6.TMax_0) }, (kernelContext_35->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1394
            bool _S360 = ((&q_6)->next());

#line 1394
            if(_S360)
            {
            }
            else
            {

#line 1394
                break;
            }

#line 1394
        }
        uint _S361 = (_slang_committed_intersection_type_to_uint((&q_6)->get_committed_intersection_type()));

#line 1395
        if(_S361 != 1U)
        {

#line 1396
            return false;
        }

#line 1397
        float dt_0 = ((&q_6)->get_committed_distance());
        uint _S362 = ((&q_6)->get_committed_instance_id());

#line 1398
        if(_S362 == targetInst_0)
        {
            uint prim_2 = ((&q_6)->get_committed_primitive_id());

#line 1400
            float3 _S363 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_35);

            if((dot(rd_0, _S363)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S363;
                *exitPrim_0 = prim_2;
                float2 _S364 = ((&q_6)->get_committed_triangle_barycentric_coord());

#line 1407
                *exitBary_0 = _S364;
                return true;
            }

#line 1398
        }

#line 1411
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1382
        hop_0 = hop_0 + 1U;

#line 1382
        walked_0 = walked_1;

#line 1382
    }

#line 1413
    return false;
}


#line 224
float3 transformNormal_0(uint base_3, float3 n_12, KernelContext_0 thread* kernelContext_36)
{

#line 224
    InstXform_0 _S365 = loadInstXform_0(base_3, kernelContext_36);

#line 224
    thread InstXform_0 _S366 = _S365;

#line 224
    NormalXform_0 _S367 = makeNormalXform_0(&_S366);

#line 224
    thread NormalXform_0 _S368 = _S367;

#line 224
    float3 _S369 = xformNormal_0(&_S368, n_12);

    return _S369;
}


#line 1418
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_3, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_37)
{
    uint inst_4 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_37->instances_0[inst_4 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_37->instances_0[inst_4];
    uint i0_3 = kernelContext_37->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_37->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_37->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_3.x;
    float b2_1 = bary_3.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1428
    float3 _S370 = vertexNormal_0(i0_3, kernelContext_37);
    float3 _S371 = float3(b0_0)  * _S370;

#line 1429
    float3 _S372 = vertexNormal_0(i1_0, kernelContext_37);

#line 1429
    float3 _S373 = _S371 + float3(b1_1)  * _S372;

#line 1429
    float3 _S374 = vertexNormal_0(i2_0, kernelContext_37);

#line 1429
    float3 nsObj_0 = _S373 + float3(b2_1)  * _S374;

#line 1429
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1431
        float3 _S375 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_37);

        float3 ns_1 = normalize(_S375);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1434
            ns_0 = - ns_1;

#line 1434
        }
        else
        {

#line 1434
            ns_0 = ns_1;

#line 1434
        }

#line 1431
    }
    else
    {

#line 1431
        ns_0 = ngOut_0;

#line 1431
    }

#line 1437
    uint mi_2 = kernelContext_37->instances_0[inst_4 + 2U] * 56U;
    uint texNm_0 = uint(kernelContext_37->materials_0[mi_2 + 13U]);

#line 1438
    bool _S376;
    if(texNm_0 > 0U)
    {

#line 1439
        _S376 = bumpWeight_0 > 0.0099999997764825821f;

#line 1439
    }
    else
    {

#line 1439
        _S376 = false;

#line 1439
    }

#line 1439
    if(_S376)
    {
        uint _S377 = inst_4 + 4U;

#line 1441
        float3 _S378 = vertexPos_0(i0_3, kernelContext_37);

#line 1441
        float3 _S379 = transformPoint_0(_S377, _S378, kernelContext_37);

#line 1441
        float3 _S380 = vertexPos_0(i1_0, kernelContext_37);

#line 1441
        float3 _S381 = transformPoint_0(_S377, _S380, kernelContext_37);

#line 1441
        float3 _S382 = vertexPos_0(i2_0, kernelContext_37);

#line 1441
        float3 _S383 = transformPoint_0(_S377, _S382, kernelContext_37);


        float3 e1_0 = _S381 - _S379;
        float3 e2_0 = _S383 - _S379;
        uint _S384 = 8U * i0_3;

#line 1446
        float2 uv0_1 = float2(kernelContext_37->uvs_0[_S384], kernelContext_37->uvs_0[_S384 + 1U]);
        uint _S385 = 8U * i1_0;
        uint _S386 = 8U * i2_0;
        float2 _S387 = float2(kernelContext_37->uvs_0[_S385], kernelContext_37->uvs_0[_S385 + 1U]) - uv0_1;

#line 1449
        float2 _S388 = float2(kernelContext_37->uvs_0[_S386], kernelContext_37->uvs_0[_S386 + 1U]) - uv0_1;

#line 1449
        float2 uv_2 = uv0_1 + float2(b1_1)  * _S387 + float2(b2_1)  * _S388;


        float _S389 = _S387.x;

#line 1452
        float _S390 = _S388.y;

#line 1452
        float _S391 = _S388.x;

#line 1452
        float _S392 = _S387.y;

#line 1452
        float det_0 = _S389 * _S390 - _S391 * _S392;

#line 1452
        float3 _S393 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S390)  - e2_0 * float3(_S392) ) / _S393;
        float3 dPdv_0 = (e2_0 * float3(_S389)  - e1_0 * float3(_S391) ) / _S393;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1456
            _S376 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1456
        }
        else
        {

#line 1456
            _S376 = false;

#line 1456
        }

#line 1456
        if(_S376)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1459
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1460
                bt_1 = - bt_0;

#line 1460
            }
            else
            {

#line 1460
                bt_1 = bt_0;

#line 1460
            }

#line 1460
            float3 _S394 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_37);

            float3 nt_0 = _S394 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_37->materials_0[mi_2 + 14U] * bumpWeight_0;

#line 1463
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1456
        }

#line 1439
    }

#line 1467
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1467
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1467
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_3, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_38)
{

#line 1487
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S395 = float3(1.0f) ;

#line 1490
    *rwThr_0 = _S395;
    float3 a_5 = clamp(albedo_3, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1491
    float3 _S396 = float3(1.0f) ;

    float3 sssAlpha_0 = _S396 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S397 = float3(9.9999997473787516e-05f) ;
    float3 _S398 = _S396 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S395 - sssAlpha_0), _S397)), float3(0.18000000715255737f) , _S395), _S397);


    float _S399 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S400 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S401 = - ngIn_0;

#line 1504
    thread float3 tIn_0;

#line 1504
    thread float3 bIn_0;
    basis_0(_S401, &tIn_0, &bIn_0);
    float _S402 = Rng_next_0(rng_2);

#line 1506
    float _S403 = Rng_next_0(rng_2);

#line 1506
    float3 dLoc_0 = cosineLocal_0(_S402, _S403);

#line 1506
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S401);

#line 1506
    uint step_2 = 0U;

#line 1506
    float3 pos_1 = _S400;


    for(;;)
    {

#line 1509
        if(step_2 < 48U)
        {
        }
        else
        {

#line 1509
            break;
        }
        float3 _S404 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S404.x + _S404.y + _S404.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1514
            return false;
        }

#line 1515
        float3 cpdf_0 = _S404 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S405 = cpdf_0.x;

#line 1517
        uint ch_0;

#line 1517
        if(uc_0 < _S405)
        {

#line 1517
            ch_0 = 0U;

#line 1517
        }
        else
        {

#line 1517
            if(uc_0 < (_S405 + cpdf_0.y))
            {

#line 1517
                ch_0 = 1U;

#line 1517
            }
            else
            {

#line 1517
                ch_0 = 2U;

#line 1517
            }

#line 1517
        }

        float _S406 = Rng_next_0(rng_2);

#line 1519
        float tStep_0 = - log(max(1.0f - _S406, 9.99999997475242708e-07f)) / _S398[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1524
        bool _S407 = traceSameInstanceExit_0(targetInst_1, pos_1, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_38);
        if(_S407)
        {
            float3 tr_7 = exp(- _S398 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_7);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1530
                return false;
            }

#line 1531
            *rwThr_0 = *rwThr_0 * (tr_7 / float3(pdfExit_0) );
            *pExit_0 = pos_1 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1533
            float3 _S408 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S399, kernelContext_38);
            *nExitShade_0 = _S408;
            return true;
        }

#line 1535
        float3 _S409 = float3(tStep_0) ;


        float3 pos_2 = pos_1 + rd_1 * _S409;
        float3 tr_8 = exp(- _S398 * _S409);
        float pdfScat_0 = dot(cpdf_0, _S398 * tr_8);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1542
            return false;
        }

#line 1543
        *rwThr_0 = *rwThr_0 * (_S398 * sssAlpha_0 * tr_8 / float3(pdfScat_0) );


        float _S410 = Rng_next_0(rng_2);

#line 1546
        float cosT_0 = 1.0f - 2.0f * _S410;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S411 = Rng_next_0(rng_2);

#line 1548
        float phi_5 = 6.2831854820251465f * _S411;
        float3 _S412 = float3(sinT_0 * cos(phi_5), sinT_0 * sin(phi_5), cosT_0);


        if(step_2 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S413 = Rng_next_0(rng_2);

#line 1555
            if(_S413 > pr_0)
            {

#line 1556
                return false;
            }

#line 1557
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1552
        }

#line 1509
        uint _S414 = step_2 + 1U;

#line 1509
        rd_1 = _S412;

#line 1509
        step_2 = _S414;

#line 1509
        pos_1 = pos_2;

#line 1509
    }

#line 1560
    return false;
}


#line 69
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 160
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_39)
{
    uint w_9 = kernelContext_39->params_0[int(0)];
    uint _S415 = pixel_5 / w_9;

#line 163
    uint _S416 = _S415 * 32U / kernelContext_39->params_0[int(1)];

#line 163
    uint _S417 = _S416 * 32U;

#line 163
    uint _S418 = pixel_5 % w_9;

#line 163
    uint _S419 = _S418 * 32U / w_9;

#line 163
    uint tile_0 = _S417 + _S419;
    return ((kernelContext_39->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1576
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1576
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1846
void restirGbuffer_0(uint pixel_6, float3 p_14, float3 n_13, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_40)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_40->params_0[int(6)] & 1U);
    *(kernelContext_40->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_40->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_40->restir_0+(co_1 + 8U)) = p_14.x;
    *(kernelContext_40->restir_0+(co_1 + 9U)) = p_14.y;
    *(kernelContext_40->restir_0+(co_1 + 10U)) = p_14.z;
    *(kernelContext_40->restir_0+(co_1 + 11U)) = n_13.x;
    *(kernelContext_40->restir_0+(co_1 + 12U)) = n_13.y;
    *(kernelContext_40->restir_0+(co_1 + 13U)) = n_13.z;
    *(kernelContext_40->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_40->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1599
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S420 = Rng_next_0(rng_3);

#line 1607
    float angle_0 = _S420 * 6.2831854820251465f;
    float _S421 = Rng_next_0(rng_3);

#line 1608
    float rad_1 = sqrt(_S421) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1610
    bool _S422;
    if((*dx_0) != int(0))
    {

#line 1611
        _S422 = true;

#line 1611
    }
    else
    {

#line 1611
        _S422 = (*dy_0) != int(0);

#line 1611
    }

#line 1611
    return _S422;
}


#line 1579
bool restirCompatible_0(uint ro_1, float3 p_15, float3 n_14, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_41)
{
    if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1582
        return false;
    }
    if((dot(float3(*(kernelContext_41->restir_0+(ro_1 + 11U)), *(kernelContext_41->restir_0+(ro_1 + 12U)), *(kernelContext_41->restir_0+(ro_1 + 13U))), n_14)) < 0.89999997615814209f)
    {

#line 1585
        return false;
    }

#line 1586
    if((abs(*(kernelContext_41->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1587
        return false;
    }

#line 1588
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_41->restir_0+(ro_1 + 15U));

#line 1590
        bool _S423;

        if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1592
            _S423 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1592
        }
        else
        {

#line 1592
            _S423 = false;

#line 1592
        }

#line 1591
        return _S423;
    }


    return (length(float3(*(kernelContext_41->restir_0+(ro_1 + 8U)), *(kernelContext_41->restir_0+(ro_1 + 9U)), *(kernelContext_41->restir_0+(ro_1 + 10U))) - p_15)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 258
float DAniso_0(float3 h_16, float ax_0, float ay_0)
{
    float hx_0 = h_16.x / ax_0;
    float hy_0 = h_16.y / ay_0;
    float _S424 = h_16.z;

#line 262
    float d_9 = hx_0 * hx_0 + hy_0 * hy_0 + _S424 * _S424;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_9 * d_9);
}


#line 245
float G1Aniso_0(float3 v_15, float ax_1, float ay_1)
{
    float _S425 = max(abs(v_15.z), 9.9999997473787516e-06f);
    float _S426 = v_15.x;

#line 248
    float _S427 = v_15.y;

#line 248
    return 2.0f * _S425 / (_S425 + sqrt(ax_1 * ax_1 * _S426 * _S426 + ay_1 * ay_1 * _S427 * _S427 + _S425 * _S425));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_10 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_10 * d_10);
}


#line 238
float G1_0(float cosT_1, float alpha_4)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 266
float3 schlick_0(float3 f0_0, float c_9)
{
    float m_0 = 1.0f - saturate(c_9);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 497
struct Surface_0
{
    float3 albedo_4;
    float metallic_3;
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


#line 547
float3 multiscatterFactor_0(const Surface_0 thread* s_6, float cosO_3, KernelContext_0 thread* kernelContext_42)
{
    if(kernelContext_42->params_0[int(29)] == 0U)
    {

#line 550
        return float3(1.0f) ;
    }

#line 550
    float3 _S428 = s_6->albedo_4;

#line 550
    float _S429 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_6->alphaX_0 * s_6->alphaX_0 + s_6->alphaY_0 * s_6->alphaY_0)), kernelContext_42);

    return float3(1.0f)  + _S428 * float3((1.0f / max(_S429, 0.05000000074505806f) - 1.0f)) ;
}


#line 596
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_6)
{



    return (2.0f + 1.0f / alpha_6) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_6) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 522
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 606
Lobes_0 evalLobes_0(const Surface_0 thread* s_7, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_43)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S430 = max(dot(woL_0, hh_0), 0.0f);

#line 609
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 612
        core_0 = DAniso_0(hh_0, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_0, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_0, s_7->alphaX_0, s_7->alphaY_0) / (4.0f * woL_0.z);

#line 612
    }
    else
    {

#line 613
        float _S431 = woL_0.z;

#line 613
        core_0 = D_0(hh_0.z, s_7->alpha_5) * G1_0(_S431, s_7->alpha_5) * G1_0(wiL_0.z, s_7->alpha_5) / (4.0f * _S431);

#line 612
    }

#line 612
    float t_7;

    if(transmissionCompiled_0)
    {

#line 614
        t_7 = s_7->transmission_1;

#line 614
    }
    else
    {

#line 614
        t_7 = 0.0f;

#line 614
    }

#line 614
    float3 _S432 = s_7->albedo_4;
    float3 fMetal_0 = schlick_0(s_7->albedo_4, _S430);

#line 615
    float _S433 = s_7->ior_2;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S430, s_7->ior_2)) ;

#line 616
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 617
        fDielTrans_0 = float3(fresnelDielectric_0(_S430, s_7->eta_2)) ;

#line 617
    }
    else
    {

#line 617
        fDielTrans_0 = fDielOpaque_0;

#line 617
    }

#line 617
    bool _S434;
    if(layeredBsdfCompiled_0)
    {

#line 618
        _S434 = (s_7->iridescence_0) > 0.0f;

#line 618
    }
    else
    {

#line 618
        _S434 = false;

#line 618
    }

#line 618
    float3 fMetal_1;

#line 618
    float3 fDielOpaque_1;

#line 618
    if(_S434)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S430, s_7->iridescenceIor_0, s_7->iridescenceThickness_0, _S433, s_7->metallic_3, _S432);
        float3 _S435 = float3(s_7->iridescence_0) ;
        float3 _S436 = mix(fDielOpaque_0, fIrid_0, _S435);
        float3 _S437 = mix(fDielTrans_0, fIrid_0, _S435);

#line 623
        fMetal_1 = mix(fMetal_0, fIrid_0, _S435);

#line 623
        fDielTrans_0 = _S437;

#line 623
        fDielOpaque_1 = _S436;

#line 618
    }
    else
    {

#line 618
        fMetal_1 = fMetal_0;

#line 618
        fDielOpaque_1 = fDielOpaque_0;

#line 618
    }

#line 625
    thread Lobes_0 l_1;

#line 625
    float _S438 = s_7->metallic_3;
    float3 _S439 = float3(s_7->metallic_3)  * fMetal_1;

#line 626
    float _S440 = woL_0.z;

#line 626
    float3 _S441 = multiscatterFactor_0(s_7, _S440, kernelContext_43);
    float _S442 = 1.0f - _S438;

#line 627
    float _S443 = 1.0f - t_7;

#line 626
    (&l_1)->specular_1 = _S439 * _S441 * float3(core_0)  + float3(_S442)  * (float3(t_7)  * fDielTrans_0 * float3(s_7->tComp_0)  + float3(_S443)  * fDielOpaque_1) * float3(core_0) ;

    float _S444 = wiL_0.z;

#line 628
    (&l_1)->diffuse_0 = float3((_S442 * _S443 * (1.0f - s_7->fSelEval_0)))  * _S432 * float3((_S444 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 630
        _S434 = (s_7->sheenP_0) > 0.0f;

#line 630
    }
    else
    {

#line 630
        _S434 = false;

#line 630
    }

#line 630
    if(_S434)
    {

#line 630
        float3 _S445 = float3((1.0f - s_7->sheenP_0)) ;

        (&l_1)->specular_1 = _S445 * (&l_1)->specular_1 + s_7->sheenColor_0 * float3(sheenCore_0(_S440, _S444, hh_0.z, s_7->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S445;

#line 630
    }

#line 635
    if(layeredBsdfCompiled_0)
    {

#line 635
        _S434 = (s_7->coat_0) > 0.0f;

#line 635
    }
    else
    {

#line 635
        _S434 = false;

#line 635
    }

#line 635
    if(_S434)
    {

#line 635
        float3 _S446 = float3((1.0f - s_7->coatAtten_0)) ;



        (&l_1)->specular_1 = _S446 * (&l_1)->specular_1 + float3((s_7->coat_0 * fresnelDielectric_0(_S430, 1.5f) * (D_0(hh_0.z, s_7->coatAlpha_0) * G1_0(_S440, s_7->coatAlpha_0) * G1_0(_S444, s_7->coatAlpha_0) / (4.0f * _S440)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S446;

#line 635
    }

#line 642
    return l_1;
}


#line 678
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_44)
{

#line 678
    Lobes_0 _S447 = evalLobes_0(s_8, woL_1, wiL_1, kernelContext_44);


    return _S447.specular_1 + _S447.diffuse_0;
}


#line 1865
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_16, float3 n_15, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_45)
{
    uint w_10 = kernelContext_45->params_0[int(0)];
    uint _S448 = kernelContext_45->params_0[int(6)] & 1U;
    float _S449 = float(max(kernelContext_45->params_0[int(38)], 1U));



    float3 _S450 = float3(0.0f) ;

#line 1873
    bool hasHistory_0;



    if(kernelContext_45->params_0[int(6)] > 0U)
    {

#line 1877
        hasHistory_0 = true;

#line 1877
    }
    else
    {

#line 1877
        hasHistory_0 = kernelContext_45->params_0[int(99)] != 0U;

#line 1877
    }

#line 1877
    uint k_2;

#line 1877
    float pSel_0;

#line 1877
    float mTotal_0;

#line 1877
    float wsum_0;

#line 1877
    float3 cSel_0;

#line 1877
    float3 xSel_0;

#line 1877
    float3 nSel_0;

#line 1877
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1878
        bool crossFrame_0;

        if(kernelContext_45->params_0[int(6)] == 0U)
        {

#line 1880
            crossFrame_0 = kernelContext_45->params_0[int(99)] != 0U;

#line 1880
        }
        else
        {

#line 1880
            crossFrame_0 = false;

#line 1880
        }
        uint _S451 = pixel_7 % w_10;

#line 1881
        int nx_4 = int(_S451);
        uint _S452 = pixel_7 / w_10;

#line 1882
        int ny_2 = int(_S452);

#line 1882
        uint _S453;

        if(crossFrame_0)
        {

#line 1884
            _S453 = 0U;

#line 1884
        }
        else
        {

#line 1884
            _S453 = kernelContext_45->params_0[int(85)];

#line 1884
        }
        int _S454 = int(kernelContext_45->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1888
        pSel_0 = 0.0f;

#line 1888
        cSel_0 = _S450;

#line 1888
        xSel_0 = _S450;

#line 1888
        nSel_0 = _S450;

#line 1888
        lSel_0 = _S450;

#line 1888
        k_2 = 0U;

#line 1888
        mTotal_0 = 0.0f;

#line 1888
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1889
            if(k_2 < (1U + _S453))
            {
            }
            else
            {

#line 1889
                break;
            }

#line 1889
            bool _S455;

#line 1889
            bool _S456;

#line 1889
            int ny_3;

#line 1889
            int nx_5;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1895
                thread int dy_1;
                bool _S457 = sampleDiskOffset_0(_S454, &nrng_0, &dx_1, &dy_1);

#line 1896
                if(!_S457)
                {

#line 1897
                    k_2 = k_2 + 1U;

#line 1889
                    continue;
                }

#line 1898
                int nx_6 = nx_4 + dx_1;
                int ny_4 = ny_2 + dy_1;
                if(nx_6 < int(0))
                {

#line 1900
                    hasHistory_0 = true;

#line 1900
                }
                else
                {

#line 1900
                    hasHistory_0 = ny_4 < int(0);

#line 1900
                }

#line 1900
                if(hasHistory_0)
                {

#line 1900
                    _S455 = true;

#line 1900
                }
                else
                {

#line 1900
                    _S455 = nx_6 >= int(w_10);

#line 1900
                }

#line 1900
                if(_S455)
                {

#line 1900
                    _S456 = true;

#line 1900
                }
                else
                {

#line 1900
                    _S456 = ny_4 >= int(kernelContext_45->params_0[int(1)]);

#line 1900
                }

#line 1900
                if(_S456)
                {

#line 1901
                    k_2 = k_2 + 1U;

#line 1889
                    continue;
                }

#line 1889
                ny_3 = ny_4;

#line 1889
                nx_5 = nx_6;



            }
            else
            {

#line 1893
                ny_3 = ny_2;

#line 1893
                nx_5 = nx_4;

#line 1893
            }

#line 1903
            uint ro_2 = restirBase_0(uint(ny_3) * w_10 + uint(nx_5), _S448 ^ 1U);

#line 1903
            float _S458 = surf_0->alpha_5;
            if(crossFrame_0)
            {

#line 1904
                hasHistory_0 = k_2 == 0U;

#line 1904
            }
            else
            {

#line 1904
                hasHistory_0 = false;

#line 1904
            }

#line 1904
            bool _S459 = restirCompatible_0(ro_2, p_16, n_15, pHitT_2, _S458, objMat_2, hasHistory_0, kernelContext_45);

#line 1904
            if(!_S459)
            {

#line 1905
                k_2 = k_2 + 1U;

#line 1889
                continue;
            }

#line 1906
            float _S460 = min(*(kernelContext_45->restir_0+(ro_2 + 26U)), _S449);
            if(_S460 <= 0.0f)
            {

#line 1908
                k_2 = k_2 + 1U;

#line 1889
                continue;
            }

#line 1909
            float mTotal_1 = mTotal_0 + _S460;
            if((as_type<uint>((*(kernelContext_45->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1910
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1889
                continue;
            }

#line 1912
            float3 pq_0 = float3(*(kernelContext_45->restir_0+(ro_2 + 8U)), *(kernelContext_45->restir_0+(ro_2 + 9U)), *(kernelContext_45->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_45->restir_0+(ro_2 + 16U)), *(kernelContext_45->restir_0+(ro_2 + 17U)), *(kernelContext_45->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_45->restir_0+(ro_2 + 19U)), *(kernelContext_45->restir_0+(ro_2 + 20U)), *(kernelContext_45->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_45->restir_0+(ro_2 + 22U)), *(kernelContext_45->restir_0+(ro_2 + 23U)), *(kernelContext_45->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_16;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_15, wi_1);
            float cosR_0 = abs(dot(n2_2, wi_1));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1923
                _S455 = true;

#line 1923
            }
            else
            {

#line 1923
                _S455 = dR_0 < 0.0010000000474974513f;

#line 1923
            }

#line 1923
            if(_S455)
            {

#line 1923
                _S456 = true;

#line 1923
            }
            else
            {

#line 1923
                _S456 = dQ_0 < 0.0010000000474974513f;

#line 1923
            }

#line 1923
            bool _S461;

#line 1923
            if(_S456)
            {

#line 1923
                _S461 = true;

#line 1923
            }
            else
            {

#line 1923
                _S461 = cosR_0 < 0.05000000074505806f;

#line 1923
            }

#line 1923
            bool _S462;

#line 1923
            if(_S461)
            {

#line 1923
                _S462 = true;

#line 1923
            }
            else
            {

#line 1923
                _S462 = cosQ_0 < 0.05000000074505806f;

#line 1923
            }

#line 1923
            if(_S462)
            {

#line 1923
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1889
                continue;
            }

#line 1925
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1925
            bool _S463;
            if(jac_0 > 5.0f)
            {

#line 1926
                _S463 = true;

#line 1926
            }
            else
            {

#line 1926
                _S463 = jac_0 < 0.20000000298023224f;

#line 1926
            }

#line 1926
            if(_S463)
            {

#line 1926
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1889
                continue;
            }

#line 1889
            float3 _S464 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_45);

#line 1928
            float3 c_10 = _S464 * l2_1;
            float phat_0 = lum_0(c_10);

#line 1929
            bool _S465;
            if(phat_0 <= 0.0f)
            {

#line 1930
                _S465 = true;

#line 1930
            }
            else
            {

#line 1930
                _S465 = !isfinite(phat_0);

#line 1930
            }

#line 1930
            bool _S466;

#line 1930
            if(_S465)
            {

#line 1930
                _S466 = true;

#line 1930
            }
            else
            {

#line 1930
                bool _S467 = occluded_0(p_16, wi_1, dR_0 * 0.99900001287460327f, kernelContext_45);

#line 1930
                _S466 = _S467;

#line 1930
            }

#line 1930
            if(_S466)
            {

#line 1930
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1889
                continue;
            }

#line 1932
            float wgt_0 = phat_0 * *(kernelContext_45->restir_0+(ro_2 + 25U)) * _S460 * jac_0;

#line 1932
            bool _S468;
            if(!isfinite(wgt_0))
            {

#line 1933
                _S468 = true;

#line 1933
            }
            else
            {

#line 1933
                _S468 = wgt_0 <= 0.0f;

#line 1933
            }

#line 1933
            if(_S468)
            {

#line 1933
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1889
                continue;
            }

#line 1935
            float wsum_1 = wsum_0 + wgt_0;
            float _S469 = Rng_next_0(rng_4);

#line 1936
            float pSel_1;

#line 1936
            float3 cSel_1;

#line 1936
            float3 xSel_1;

#line 1936
            float3 nSel_1;

#line 1936
            float3 lSel_1;

#line 1936
            if((_S469 * wsum_1) < wgt_0)
            {

#line 1936
                pSel_1 = phat_0;

#line 1936
                cSel_1 = c_10;

#line 1936
                xSel_1 = x2_0;

#line 1936
                nSel_1 = n2_2;

#line 1936
                lSel_1 = l2_1;

#line 1936
            }
            else
            {

#line 1936
                pSel_1 = pSel_0;

#line 1936
                cSel_1 = cSel_0;

#line 1936
                xSel_1 = xSel_0;

#line 1936
                nSel_1 = nSel_0;

#line 1936
                lSel_1 = lSel_0;

#line 1936
            }

#line 1936
            pSel_0 = pSel_1;

#line 1936
            cSel_0 = cSel_1;

#line 1936
            xSel_0 = xSel_1;

#line 1936
            nSel_0 = nSel_1;

#line 1936
            lSel_0 = lSel_1;

#line 1936
            mTotal_0 = mTotal_1;

#line 1936
            wsum_0 = wsum_1;

#line 1889
            k_2 = k_2 + 1U;

#line 1889
        }

#line 1878
    }
    else
    {

#line 1878
        pSel_0 = 0.0f;

#line 1878
        cSel_0 = _S450;

#line 1878
        xSel_0 = _S450;

#line 1878
        nSel_0 = _S450;

#line 1878
        lSel_0 = _S450;

#line 1878
        wsum_0 = 0.0f;

#line 1878
        mTotal_0 = 0.0f;

#line 1878
    }

#line 1946
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_45->restir_0+so_0) = wsum_0;
    *(kernelContext_45->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_45->restir_0+(so_0 + 2U)) = pSel_0;

#line 1949
    k_2 = 0U;
    for(;;)
    {

#line 1950
        if(k_2 < 3U)
        {
        }
        else
        {

#line 1950
            break;
        }
        *(kernelContext_45->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_45->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_45->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_45->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1950
        k_2 = k_2 + 1U;

#line 1950
    }

#line 1957
    *(kernelContext_45->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 99 "shaders/include/guiding.slang"
bool guideLookup_0(uint device* grid_1, uint readHalf_0, float3 p_17, float invCellSize_1, uint thread* cellBase_1, float thread* totalW_0)
{

    thread uint tag_2;
    uint cell_1 = guideCellHash_0(int3(floor(p_17 * float3(invCellSize_1) )), &tag_2);
    *cellBase_1 = readHalf_0 * 1245184U + cell_1 * 76U;
    *totalW_0 = 0.0f;
    if((*(grid_1+(*cellBase_1 + 73U))) != tag_2)
    {

#line 107
        return false;
    }

#line 108
    float _S470 = (as_type<float>((*(grid_1+(*cellBase_1 + 72U)))));

#line 108
    *totalW_0 = _S470;
    return _S470 > 0.0f;
}


#line 647 "shaders/include/pt_core.slang"
float3 evalTransmissive_0(const Surface_0 thread* s_9, float3 woL_3, float3 wiL_2)
{

#line 647
    bool _S471;

    if(!transmissionCompiled_0)
    {

#line 649
        _S471 = true;

#line 649
    }
    else
    {

#line 649
        _S471 = (s_9->transmission_1) <= 0.0f;

#line 649
    }

#line 649
    if(_S471)
    {

#line 649
        _S471 = true;

#line 649
    }
    else
    {

#line 649
        _S471 = (s_9->metallic_3) >= 1.0f;

#line 649
    }

#line 649
    if(_S471)
    {

#line 649
        _S471 = true;

#line 649
    }
    else
    {

#line 649
        _S471 = (s_9->alpha_5) < 0.0020000000949949026f;

#line 649
    }

#line 649
    if(_S471)
    {

#line 649
        _S471 = true;

#line 649
    }
    else
    {

#line 649
        _S471 = (wiL_2.z) >= 0.0f;

#line 649
    }

#line 649
    if(_S471)
    {

#line 650
        return float3(0.0f) ;
    }

#line 650
    float _S472 = s_9->eta_2;
    if((abs(s_9->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 652
        return float3(0.0f) ;
    }

#line 653
    float3 ht_0 = - (woL_3 + float3(_S472)  * wiL_2);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 656
        return float3(0.0f) ;
    }

#line 657
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 657
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 658
        ht_2 = - ht_1;

#line 658
    }
    else
    {

#line 658
        ht_2 = ht_1;

#line 658
    }

    float vh_0 = dot(woL_3, ht_2);
    float lh_0 = dot(wiL_2, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 662
        _S471 = true;

#line 662
    }
    else
    {

#line 662
        _S471 = lh_0 >= 0.0f;

#line 662
    }

#line 662
    if(_S471)
    {

#line 663
        return float3(0.0f) ;
    }

#line 664
    float denom_0 = vh_0 + _S472 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 667
        return float3(0.0f) ;
    }

#line 668
    float F_0 = fresnelDielectric_0(vh_0, _S472);

#line 668
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 670
        dg_1 = DAniso_0(ht_2, s_9->alphaX_0, s_9->alphaY_0) * G1Aniso_0(woL_3, s_9->alphaX_0, s_9->alphaY_0) * G1Aniso_0(wiL_2, s_9->alphaX_0, s_9->alphaY_0);

#line 670
    }
    else
    {

#line 670
        dg_1 = D_0(ht_2.z, s_9->alpha_5) * G1_0(woL_3.z, s_9->alpha_5) * G1_0(abs(wiL_2.z), s_9->alpha_5);

#line 670
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S473 = (1.0f - s_9->metallic_3) * s_9->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 674
        dg_1 = (1.0f - s_9->sheenP_0) * (1.0f - s_9->coatAtten_0);

#line 674
    }
    else
    {

#line 674
        dg_1 = 1.0f;

#line 674
    }
    return s_9->albedo_4 * float3((_S473 * dg_1 * s_9->tComp_0 * btdfCos_0)) ;
}


#line 740
float reflectivePdf_0(const Surface_0 thread* s_10, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S474 = max(dot(woL_4, hh_1), 0.0f);

#line 743
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 745
        spec_0 = G1Aniso_0(woL_4, s_10->alphaX_0, s_10->alphaY_0) * DAniso_0(hh_1, s_10->alphaX_0, s_10->alphaY_0) / (4.0f * woL_4.z);

#line 745
    }
    else
    {

#line 746
        float _S475 = woL_4.z;

#line 746
        spec_0 = G1_0(_S475, s_10->alpha_5) * D_0(hh_1.z, s_10->alpha_5) / (4.0f * _S475);

#line 745
    }

#line 745
    float t_8;

    if(transmissionCompiled_0)
    {

#line 747
        t_8 = s_10->transmission_1;

#line 747
    }
    else
    {

#line 747
        t_8 = 0.0f;

#line 747
    }

#line 747
    float _S476 = s_10->metallic_3;
    float _S477 = 1.0f - s_10->metallic_3;

#line 748
    float q_7;

#line 748
    if(transmissionCompiled_0)
    {

#line 748
        q_7 = fresnelDielectric_0(_S474, s_10->eta_2);

#line 748
    }
    else
    {

#line 748
        q_7 = 0.0f;

#line 748
    }

#line 748
    float _S478 = 1.0f - t_8;
    float _S479 = wiL_3.z;
    float q_8 = (_S476 + _S477 * (t_8 * q_7 + _S478 * s_10->fSel_0)) * spec_0 + _S477 * _S478 * (1.0f - s_10->fSel_0) * _S479 / 3.1415927410125732f;

#line 750
    bool _S480;
    if(layeredBsdfCompiled_0)
    {

#line 751
        _S480 = (s_10->sheenP_0) > 0.0f;

#line 751
    }
    else
    {

#line 751
        _S480 = false;

#line 751
    }

#line 751
    if(_S480)
    {

#line 751
        q_7 = (1.0f - s_10->sheenP_0) * q_8 + s_10->sheenP_0 * _S479 / 3.1415927410125732f;

#line 751
    }
    else
    {

#line 751
        q_7 = q_8;

#line 751
    }

    if(layeredBsdfCompiled_0)
    {

#line 753
        _S480 = (s_10->coat_0) > 0.0f;

#line 753
    }
    else
    {

#line 753
        _S480 = false;

#line 753
    }

#line 753
    if(_S480)
    {
        float _S481 = woL_4.z;

#line 755
        q_7 = (1.0f - s_10->coatP_0) * q_7 + s_10->coatP_0 * (G1_0(_S481, s_10->coatAlpha_0) * D_0(hh_1.z, s_10->coatAlpha_0) / (4.0f * _S481));

#line 753
    }

#line 758
    return q_7;
}


#line 113 "shaders/include/guiding.slang"
float guidePdf_0(uint device* grid_2, uint cellBase_2, float totalW_1, float3 wi_2)
{


    return (as_type<float>((*(grid_2+(cellBase_2 + guideDirBin_0(wi_2)))))) / max(totalW_1, 9.999999960041972e-13f) * 5.0929579734802246f;
}


#line 705 "shaders/include/pt_core.slang"
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_11, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_46)
{
    if(depth_3 > 0U)
    {

#line 707
        float3 _S482 = clampIndirect_0(depth_3, c_11, kernelContext_46);


        this_3->total_0 = this_3->total_0 + _S482;
        if(lightingCompiled_0)
        {

#line 712
            Parts_file_0(this_3, depth_3, cls_4, _S482);

#line 711
        }

#line 707
    }
    else
    {

#line 716
        this_3->total_0 = this_3->total_0 + c_11;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 717
        }

#line 707
    }

#line 723
    return;
}


#line 384
void addSlot_0(uint pixel_8, uint slot_0, float3 u_7, float3 s_11, float3 wi_3, float lit_0, float r_7, KernelContext_0 thread* kernelContext_47)
{

#line 384
    bool _S483;

    if(any(isnan(u_7)))
    {

#line 386
        _S483 = true;

#line 386
    }
    else
    {

#line 386
        _S483 = any(isinf(u_7));

#line 386
    }

#line 386
    if(_S483)
    {

#line 386
        _S483 = true;

#line 386
    }
    else
    {

#line 386
        _S483 = any(isnan(s_11));

#line 386
    }

#line 386
    if(_S483)
    {

#line 386
        _S483 = true;

#line 386
    }
    else
    {

#line 386
        _S483 = any(isinf(s_11));

#line 386
    }

#line 386
    if(_S483)
    {

#line 387
        return;
    }

#line 388
    uint o_7 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_11 = lum_0(u_7);
    float wd_0 = w_11 + lum_0(s_11);
    float device* _S484 = kernelContext_47->lighting_0+o_7;

#line 391
    *_S484 = *_S484 + u_7.x;
    float device* _S485 = kernelContext_47->lighting_0+(o_7 + 1U);

#line 392
    *_S485 = *_S485 + u_7.y;
    float device* _S486 = kernelContext_47->lighting_0+(o_7 + 2U);

#line 393
    *_S486 = *_S486 + u_7.z;
    float device* _S487 = kernelContext_47->lighting_0+(o_7 + 3U);

#line 394
    *_S487 = *_S487 + w_11;
    float device* _S488 = kernelContext_47->lighting_0+(o_7 + 4U);

#line 395
    *_S488 = *_S488 + w_11 * r_7;
    float device* _S489 = kernelContext_47->lighting_0+(o_7 + 5U);

#line 396
    *_S489 = *_S489 + s_11.x;
    float device* _S490 = kernelContext_47->lighting_0+(o_7 + 6U);

#line 397
    *_S490 = *_S490 + s_11.y;
    float device* _S491 = kernelContext_47->lighting_0+(o_7 + 7U);

#line 398
    *_S491 = *_S491 + s_11.z;
    float device* _S492 = kernelContext_47->lighting_0+(o_7 + 8U);

#line 399
    *_S492 = *_S492 + wd_0 * wi_3.x;
    float device* _S493 = kernelContext_47->lighting_0+(o_7 + 9U);

#line 400
    *_S493 = *_S493 + wd_0 * wi_3.y;
    float device* _S494 = kernelContext_47->lighting_0+(o_7 + 10U);

#line 401
    *_S494 = *_S494 + wd_0 * wi_3.z;
    float device* _S495 = kernelContext_47->lighting_0+(o_7 + 11U);

#line 402
    *_S495 = *_S495 + wd_0 * lit_0;
    return;
}


#line 1617
bool restirLight_0(uint e_0, uint recv_0, float3 x_8, float3 p_18, float3 n_16, float3 thread* wi_4, float thread* dist_1, float thread* cosi_1, float3 thread* g_2, float thread* plsa_0, KernelContext_0 thread* kernelContext_48)
{
    uint o_8 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_48->emitters_0[o_8], kernelContext_48->emitters_0[o_8 + 1U], kernelContext_48->emitters_0[o_8 + 2U]);
    float3 b_2 = float3(kernelContext_48->emitters_0[o_8 + 3U], kernelContext_48->emitters_0[o_8 + 4U], kernelContext_48->emitters_0[o_8 + 5U]);
    float3 c_12 = float3(kernelContext_48->emitters_0[o_8 + 6U], kernelContext_48->emitters_0[o_8 + 7U], kernelContext_48->emitters_0[o_8 + 8U]);
    float3 toL_0 = x_8 - p_18;
    float d2_0 = dot(toL_0, toL_0);
    float _S496 = sqrt(d2_0);

#line 1625
    *dist_1 = _S496;
    float3 _S497 = toL_0 / float3(max(_S496, 9.99999997475242708e-07f)) ;

#line 1626
    *wi_4 = _S497;
    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_12 - a_6)), _S497));
    *cosi_1 = dot(n_16, _S497);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_48->emitters_0[o_8 + 15U]);
    *g_2 = float3(kernelContext_48->emitters_0[o_8 + 9U], kernelContext_48->emitters_0[o_8 + 10U], kernelContext_48->emitters_0[o_8 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_48->emitters_0[o_8 + 13U] * d2_0 / (max(kernelContext_48->emitters_0[o_8 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1633
    bool _S498;

    if((*cosi_1) > 0.0f)
    {

#line 1635
        _S498 = cosl_0 > 9.9999997473787516e-06f;

#line 1635
    }
    else
    {

#line 1635
        _S498 = false;

#line 1635
    }

#line 1635
    if(_S498)
    {

#line 1635
        _S498 = sp_0 > 0.0f;

#line 1635
    }
    else
    {

#line 1635
        _S498 = false;

#line 1635
    }

#line 1635
    if(_S498)
    {

#line 1635
        _S498 = d2_0 > 9.999999960041972e-13f;

#line 1635
    }
    else
    {

#line 1635
        _S498 = false;

#line 1635
    }

#line 1635
    if(_S498)
    {

#line 1635
        _S498 = ((as_type<uint>((kernelContext_48->emitters_0[o_8 + 14U]))) & recv_0) != 0U;

#line 1635
    }
    else
    {

#line 1635
        _S498 = false;

#line 1635
    }

#line 1635
    return _S498;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1639
    float _S499 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S500 = plsa_1 * plsa_1;

#line 1642
    return _S500 / max(_S500 + _S499 * _S499, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_9;
    float W_0;
    bool occ_0;
};


#line 1659
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_19, float3 n_17, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_49)
{

#line 1659
    uint selE_0;

#line 1659
    float q_9;

#line 1659
    float phat_1;

#line 1659
    float selPhat_0;

#line 1659
    float3 selX_0;

#line 1659
    bool hasHistory_1;

    uint w_12 = kernelContext_49->params_0[int(0)];
    uint cur_0 = kernelContext_49->params_0[int(6)] & 1U;
    uint _S501 = kernelContext_49->params_0[int(23)];
    float _S502 = float(max(kernelContext_49->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_49->params_0[int(37)], 1U));



    float3 _S503 = float3(0.0f) ;

#line 1669
    uint selE_1 = 0U;

#line 1669
    float selPhat_1 = 0.0f;

#line 1669
    float3 selX_1 = _S503;

#line 1669
    uint k_3 = 0U;

#line 1669
    float mTotal_2 = 0.0f;

#line 1669
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1671
        if(k_3 < (max(kernelContext_49->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1671
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_49->emitCdf_0, 0U, _S501, ue_0);
        uint o_9 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_10 = float3(kernelContext_49->emitters_0[o_9], kernelContext_49->emitters_0[o_9 + 1U], kernelContext_49->emitters_0[o_9 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_49->emitters_0[o_9 + 3U], kernelContext_49->emitters_0[o_9 + 4U], kernelContext_49->emitters_0[o_9 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_49->emitters_0[o_9 + 6U], kernelContext_49->emitters_0[o_9 + 7U], kernelContext_49->emitters_0[o_9 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_49->emitters_0[o_9 + 12U];
        if(area_0 > 0.0f)
        {

#line 1684
            q_9 = kernelContext_49->emitters_0[o_9 + 13U] / area_0;

#line 1684
        }
        else
        {

#line 1684
            q_9 = 0.0f;

#line 1684
        }
        thread float3 wi_5;

#line 1685
        thread float3 g_3;
        thread float dist_2;

#line 1686
        thread float cosi_2;

#line 1686
        thread float plsa_2;

        if(q_9 > 0.0f)
        {

#line 1688
            bool _S504 = restirLight_0(lo_0, recv_1, x_10, p_19, n_17, &wi_5, &dist_2, &cosi_2, &g_3, &plsa_2, kernelContext_49);

#line 1688
            hasHistory_1 = _S504;

#line 1688
        }
        else
        {

#line 1688
            hasHistory_1 = false;

#line 1688
        }

#line 1688
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_5, T_1), dot(wi_5, B_1), cosi_2);

#line 1690
            float3 _S505 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_49);
            float _S506 = lum_0(_S505 * g_3);

#line 1691
            float _S507 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1691
            phat_1 = _S506 * _S507;

#line 1688
        }
        else
        {

#line 1688
            phat_1 = 0.0f;

#line 1688
        }

#line 1693
        float wgt_1 = phat_1 / max(q_9, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S508 = Rng_next_0(rng_5);

#line 1698
            if((_S508 * wsum_3) < wgt_1)
            {

#line 1698
                selE_0 = lo_0 + 1U;

#line 1698
                selPhat_0 = phat_1;

#line 1698
                selX_0 = x_10;

#line 1698
            }
            else
            {

#line 1698
                selE_0 = selE_1;

#line 1698
                selPhat_0 = selPhat_1;

#line 1698
                selX_0 = selX_1;

#line 1698
            }

#line 1698
            selE_1 = selE_0;

#line 1698
            selPhat_1 = selPhat_0;

#line 1698
            selX_1 = selX_0;

#line 1698
            wsum_2 = wsum_3;

#line 1695
        }

#line 1671
        k_3 = k_3 + 1U;

#line 1671
        mTotal_2 = mTotal_3;

#line 1671
    }

#line 1707
    if(kernelContext_49->params_0[int(6)] > 0U)
    {

#line 1707
        hasHistory_1 = true;

#line 1707
    }
    else
    {

#line 1707
        hasHistory_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1707
    }

#line 1707
    uint k_4;

#line 1707
    bool crossFrame_1;

#line 1707
    bool _S509;

#line 1707
    bool _S510;

#line 1707
    bool _S511;

#line 1707
    int ny_5;

#line 1707
    int nx_7;
    if(hasHistory_1)
    {
        if(kernelContext_49->params_0[int(6)] == 0U)
        {

#line 1710
            crossFrame_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1710
        }
        else
        {

#line 1710
            crossFrame_1 = false;

#line 1710
        }
        uint _S512 = pixel_9 % w_12;

#line 1711
        int nx_8 = int(_S512);
        uint _S513 = pixel_9 / w_12;

#line 1712
        int ny_6 = int(_S513);



        if(crossFrame_1)
        {

#line 1716
            k_3 = 0U;

#line 1716
        }
        else
        {

#line 1716
            k_3 = kernelContext_49->params_0[int(85)];

#line 1716
        }
        int _S514 = int(kernelContext_49->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_49->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_49->params_0[int(43)] * 1759714724U)));

#line 1721
        k_4 = 0U;
        for(;;)
        {

#line 1722
            if(k_4 < (1U + k_3))
            {
            }
            else
            {

#line 1722
                break;
            }


            if(k_4 > 0U)
            {
                thread int dx_2;

#line 1728
                thread int dy_2;
                bool _S515 = sampleDiskOffset_0(_S514, &nrng_1, &dx_2, &dy_2);

#line 1729
                if(!_S515)
                {

#line 1730
                    k_4 = k_4 + 1U;

#line 1722
                    continue;
                }

#line 1731
                int nx_9 = nx_8 + dx_2;
                int ny_7 = ny_6 + dy_2;
                if(nx_9 < int(0))
                {

#line 1733
                    _S509 = true;

#line 1733
                }
                else
                {

#line 1733
                    _S509 = ny_7 < int(0);

#line 1733
                }

#line 1733
                if(_S509)
                {

#line 1733
                    _S510 = true;

#line 1733
                }
                else
                {

#line 1733
                    _S510 = nx_9 >= int(w_12);

#line 1733
                }

#line 1733
                if(_S510)
                {

#line 1733
                    _S511 = true;

#line 1733
                }
                else
                {

#line 1733
                    _S511 = ny_7 >= int(kernelContext_49->params_0[int(1)]);

#line 1733
                }

#line 1733
                if(_S511)
                {

#line 1734
                    k_4 = k_4 + 1U;

#line 1722
                    continue;
                }

#line 1722
                ny_5 = ny_7;

#line 1722
                nx_7 = nx_9;



            }
            else
            {

#line 1726
                ny_5 = ny_6;

#line 1726
                nx_7 = nx_8;

#line 1726
            }

#line 1736
            uint ro_3 = restirBase_0(uint(ny_5) * w_12 + uint(nx_7), cur_0 ^ 1U);

#line 1736
            float _S516 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1737
                _S509 = k_4 == 0U;

#line 1737
            }
            else
            {

#line 1737
                _S509 = false;

#line 1737
            }

#line 1737
            bool _S517 = restirCompatible_0(ro_3, p_19, n_17, pHitT_3, _S516, objMat_3, _S509, kernelContext_49);

#line 1737
            if(!_S517)
            {

#line 1738
                k_4 = k_4 + 1U;

#line 1722
                continue;
            }

#line 1739
            float _S518 = min(*(kernelContext_49->restir_0+(ro_3 + 5U)), _S502);
            if(_S518 <= 0.0f)
            {

#line 1741
                k_4 = k_4 + 1U;

#line 1722
                continue;
            }

#line 1742
            uint ei_0 = (as_type<uint>((*(kernelContext_49->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S518;
            if(ei_0 == 0U)
            {

#line 1744
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1722
                continue;
            }

#line 1746
            float3 xc_0 = float3(*(kernelContext_49->restir_0+(ro_3 + 1U)), *(kernelContext_49->restir_0+(ro_3 + 2U)), *(kernelContext_49->restir_0+(ro_3 + 3U)));
            thread float3 wi_6;

#line 1747
            thread float3 g_4;
            thread float dist_3;

#line 1748
            thread float cosi_3;

#line 1748
            thread float plsa_3;

#line 1748
            bool _S519 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_19, n_17, &wi_6, &dist_3, &cosi_3, &g_4, &plsa_3, kernelContext_49);

            if(_S519)
            {
                float3 wiL_6 = float3(dot(wi_6, T_1), dot(wi_6, B_1), cosi_3);

#line 1752
                float3 _S520 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_49);
                float _S521 = lum_0(_S520 * g_4);

#line 1753
                float _S522 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1753
                q_9 = _S521 * _S522;

#line 1750
            }
            else
            {

#line 1750
                q_9 = 0.0f;

#line 1750
            }

#line 1755
            float wgt_2 = q_9 * *(kernelContext_49->restir_0+(ro_3 + 4U)) * _S518;
            if(wgt_2 > 0.0f)
            {

#line 1756
                _S510 = isfinite(wgt_2);

#line 1756
            }
            else
            {

#line 1756
                _S510 = false;

#line 1756
            }

#line 1756
            if(_S510)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S523 = Rng_next_0(rng_5);

#line 1759
                if((_S523 * wsum_4) < wgt_2)
                {

#line 1759
                    selE_0 = ei_0;

#line 1759
                    phat_1 = q_9;

#line 1759
                    selX_0 = xc_0;

#line 1759
                }
                else
                {

#line 1759
                    selE_0 = selE_1;

#line 1759
                    phat_1 = selPhat_1;

#line 1759
                    selX_0 = selX_1;

#line 1759
                }

#line 1759
                selPhat_0 = wsum_4;

#line 1756
            }
            else
            {

#line 1756
                selE_0 = selE_1;

#line 1756
                phat_1 = selPhat_1;

#line 1756
                selX_0 = selX_1;

#line 1756
                selPhat_0 = wsum_2;

#line 1756
            }

#line 1756
            selE_1 = selE_0;

#line 1756
            selPhat_1 = phat_1;

#line 1756
            selX_1 = selX_0;

#line 1756
            mTotal_2 = mTotal_4;

#line 1756
            wsum_2 = selPhat_0;

#line 1722
            k_4 = k_4 + 1U;

#line 1722
        }

#line 1708
    }

#line 1768
    thread RestirPick_0 r_8;
    if(selE_1 != 0U)
    {

#line 1769
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1769
    }
    else
    {

#line 1769
        crossFrame_1 = false;

#line 1769
    }

#line 1769
    (&r_8)->valid_0 = crossFrame_1;
    (&r_8)->e_1 = selE_1;
    (&r_8)->x_9 = selX_1;
    (&r_8)->W_0 = 0.0f;
    (&r_8)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S524 = selE_1 - 1U;

#line 1776
        thread float3 wi_7;

#line 1776
        thread float3 g_5;
        thread float dist_4;

#line 1777
        thread float cosi_4;

#line 1777
        thread float plsa_4;

#line 1777
        bool _S525 = restirLight_0(_S524, recv_1, selX_1, p_19, n_17, &wi_7, &dist_4, &cosi_4, &g_5, &plsa_4, kernelContext_49);

#line 1777
        bool _S526 = occluded_0(p_19, wi_7, dist_4 * 0.99900001287460327f, kernelContext_49);

        (&r_8)->occ_0 = _S526;
        if(!_S526)
        {

#line 1786
            if(hasHistory_1)
            {
                if(kernelContext_49->params_0[int(6)] == 0U)
                {

#line 1788
                    crossFrame_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1788
                }
                else
                {

#line 1788
                    crossFrame_1 = false;

#line 1788
                }
                uint _S527 = pixel_9 % w_12;

#line 1789
                int nx_10 = int(_S527);
                uint _S528 = pixel_9 / w_12;

#line 1790
                int ny_8 = int(_S528);
                if(crossFrame_1)
                {

#line 1791
                    k_3 = 0U;

#line 1791
                }
                else
                {

#line 1791
                    k_3 = kernelContext_49->params_0[int(85)];

#line 1791
                }
                int _S529 = int(kernelContext_49->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_49->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_49->params_0[int(43)] * 1759714724U)));

#line 1794
                k_4 = 0U;

#line 1794
                q_9 = mInit_0;
                for(;;)
                {

#line 1795
                    if(k_4 < (1U + k_3))
                    {
                    }
                    else
                    {

#line 1795
                        break;
                    }


                    if(k_4 > 0U)
                    {
                        thread int dx_3;

#line 1801
                        thread int dy_3;
                        bool _S530 = sampleDiskOffset_0(_S529, &nrng_2, &dx_3, &dy_3);

#line 1802
                        if(!_S530)
                        {

#line 1803
                            k_4 = k_4 + 1U;

#line 1795
                            continue;
                        }

#line 1804
                        int nx_11 = nx_10 + dx_3;
                        int ny_9 = ny_8 + dy_3;
                        if(nx_11 < int(0))
                        {

#line 1806
                            hasHistory_1 = true;

#line 1806
                        }
                        else
                        {

#line 1806
                            hasHistory_1 = ny_9 < int(0);

#line 1806
                        }

#line 1806
                        if(hasHistory_1)
                        {

#line 1806
                            _S509 = true;

#line 1806
                        }
                        else
                        {

#line 1806
                            _S509 = nx_11 >= int(w_12);

#line 1806
                        }

#line 1806
                        if(_S509)
                        {

#line 1806
                            _S510 = true;

#line 1806
                        }
                        else
                        {

#line 1806
                            _S510 = ny_9 >= int(kernelContext_49->params_0[int(1)]);

#line 1806
                        }

#line 1806
                        if(_S510)
                        {

#line 1807
                            k_4 = k_4 + 1U;

#line 1795
                            continue;
                        }

#line 1795
                        ny_5 = ny_9;

#line 1795
                        nx_7 = nx_11;



                    }
                    else
                    {

#line 1799
                        ny_5 = ny_8;

#line 1799
                        nx_7 = nx_10;

#line 1799
                    }

#line 1809
                    uint ro_4 = restirBase_0(uint(ny_5) * w_12 + uint(nx_7), cur_0 ^ 1U);

#line 1809
                    float _S531 = surf_2->alpha_5;
                    if(crossFrame_1)
                    {

#line 1810
                        hasHistory_1 = k_4 == 0U;

#line 1810
                    }
                    else
                    {

#line 1810
                        hasHistory_1 = false;

#line 1810
                    }

#line 1810
                    bool _S532 = restirCompatible_0(ro_4, p_19, n_17, pHitT_3, _S531, objMat_3, hasHistory_1, kernelContext_49);

#line 1810
                    if(!_S532)
                    {

#line 1811
                        k_4 = k_4 + 1U;

#line 1795
                        continue;
                    }

#line 1812
                    float _S533 = min(*(kernelContext_49->restir_0+(ro_4 + 5U)), _S502);
                    if(_S533 <= 0.0f)
                    {

#line 1814
                        k_4 = k_4 + 1U;

#line 1795
                        continue;
                    }

#line 1815
                    if(crossFrame_1)
                    {

#line 1815
                        _S509 = k_4 == 0U;

#line 1815
                    }
                    else
                    {

#line 1815
                        _S509 = false;

#line 1815
                    }

#line 1815
                    if(_S509)
                    {

#line 1815
                        selX_0 = p_19;

#line 1815
                    }
                    else
                    {

#line 1815
                        selX_0 = float3(*(kernelContext_49->restir_0+(ro_4 + 8U)), *(kernelContext_49->restir_0+(ro_4 + 9U)), *(kernelContext_49->restir_0+(ro_4 + 10U)));

#line 1815
                    }
                    if(crossFrame_1)
                    {

#line 1816
                        _S510 = k_4 == 0U;

#line 1816
                    }
                    else
                    {

#line 1816
                        _S510 = false;

#line 1816
                    }

#line 1816
                    float3 qn_0;

#line 1816
                    if(_S510)
                    {

#line 1816
                        qn_0 = n_17;

#line 1816
                    }
                    else
                    {

#line 1816
                        qn_0 = float3(*(kernelContext_49->restir_0+(ro_4 + 11U)), *(kernelContext_49->restir_0+(ro_4 + 12U)), *(kernelContext_49->restir_0+(ro_4 + 13U)));

#line 1816
                    }
                    if((length(selX_0 - p_19)) < 9.9999997473787516e-05f)
                    {

#line 1817
                        q_9 = q_9 + _S533;


                        k_4 = k_4 + 1U;

#line 1795
                        continue;
                    }

#line 1822
                    thread float3 qwi_0;

#line 1822
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1823
                    thread float qcosi_0;

#line 1823
                    thread float qplsa_0;

#line 1823
                    bool _S534 = restirLight_0(_S524, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_49);

                    if(_S534)
                    {

#line 1825
                        bool _S535 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_49);

#line 1825
                        _S511 = !_S535;

#line 1825
                    }
                    else
                    {

#line 1825
                        _S511 = false;

#line 1825
                    }

#line 1824
                    if(_S511)
                    {

#line 1824
                        phat_1 = q_9 + _S533;

#line 1824
                    }
                    else
                    {

#line 1824
                        phat_1 = q_9;

#line 1824
                    }

#line 1824
                    q_9 = phat_1;

#line 1795
                    k_4 = k_4 + 1U;

#line 1795
                }

#line 1786
            }
            else
            {

#line 1786
                q_9 = mInit_0;

#line 1786
            }

#line 1831
            float wOut_0 = wsum_2 / max(q_9 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1832
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1832
            }
            else
            {

#line 1832
                hasHistory_1 = false;

#line 1832
            }

#line 1832
            if(hasHistory_1)
            {

#line 1832
                selPhat_1 = wOut_0;

#line 1832
            }
            else
            {

#line 1832
                selPhat_1 = 0.0f;

#line 1832
            }

#line 1832
            (&r_8)->W_0 = selPhat_1;

#line 1780
        }

#line 1774
    }

#line 1835
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_49->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_49->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_49->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_49->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S536 = kernelContext_49->restir_0+(co_2 + 4U);

#line 1840
    if((&r_8)->occ_0)
    {

#line 1840
        selPhat_1 = 0.0f;

#line 1840
    }
    else
    {

#line 1840
        selPhat_1 = (&r_8)->W_0;

#line 1840
    }

#line 1840
    *_S536 = selPhat_1;
    *(kernelContext_49->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_8;
}


#line 157
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_50)
{

#line 157
    float _S537 = pf_0(45U, kernelContext_50);

#line 157
    float _S538 = pf_0(46U, kernelContext_50);

#line 157
    float _S539 = pf_0(47U, kernelContext_50);

#line 157
    float _S540 = pf_0(48U, kernelContext_50);

#line 157
    return float4(_S537, _S538, _S539, _S540);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_20, KernelContext_0 thread* kernelContext_51)
{

#line 53
    float4 _S541 = nrcBounds_0(kernelContext_51);

#line 53
    return saturate((p_20 - _S541.xyz) * float3(_S541.w) );
}


#line 29
float nrcLevelRes_0(uint l_2)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_2)));
}


#line 24
uint nrcHash_0(uint3 c_13, uint level_0)
{
    return ((((c_13.x) ^ (c_13.y * 2654435761U)) ^ (c_13.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_8, uint level_1, uint k_5, uint thread* slot_1, float thread* w_13)
{

    float3 s_12 = u_8 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_12);
    float3 t_9 = s_12 - f_2;
    uint _S542 = k_5 & 1U;

#line 47
    uint _S543 = (k_5 >> 1U) & 1U;

#line 47
    uint _S544 = (k_5 >> 2U) & 1U;
    uint3 c_14 = uint3(f_2) + uint3(_S542, _S543, _S544);

#line 48
    float _S545;
    if(_S542 != 0U)
    {

#line 49
        _S545 = t_9.x;

#line 49
    }
    else
    {

#line 49
        _S545 = 1.0f - t_9.x;

#line 49
    }

#line 49
    float _S546;

#line 49
    if(_S543 != 0U)
    {

#line 49
        _S546 = t_9.y;

#line 49
    }
    else
    {

#line 49
        _S546 = 1.0f - t_9.y;

#line 49
    }

#line 49
    float _S547 = _S545 * _S546;

#line 49
    if(_S544 != 0U)
    {

#line 49
        _S545 = t_9.z;

#line 49
    }
    else
    {

#line 49
        _S545 = 1.0f - t_9.z;

#line 49
    }

#line 49
    *w_13 = _S547 * _S545;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_14, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_11)
{

#line 55
    float _S548;

#line 55
    if(x_11 > 20.0f)
    {

#line 55
        _S548 = x_11;

#line 55
    }
    else
    {

#line 55
        _S548 = log(1.0f + exp(x_11));

#line 55
    }

#line 55
    return _S548;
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
NrcAct_0 nrcForward_0(float3 p_21, float3 n_18, KernelContext_0 thread* kernelContext_52)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S549 = nrcUnit_0(p_21, kernelContext_52);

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
            thread float w_14;
            nrcCorner_0(_S549, l_3, k_6, &slot_2, &w_14);
            float f0_2 = f0_1 + w_14 * *(kernelContext_52->restir_0+slot_2);
            float f1_1 = f1_0 + w_14 * *(kernelContext_52->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S550 = 2U * l_3;

#line 72
        (&a_7)->x_12[_S550] = f0_1;
        (&a_7)->x_12[_S550 + 1U] = f1_0;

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
        (&a_7)->x_12[16U + k_6] = n_18[k_6];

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
        float device* _S551 = kernelContext_52->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S551;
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
            float s_13 = f0_1 + *(kernelContext_52->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_12[k_6];

#line 80
            k_6 = k_6 + 1U;

#line 80
            f0_1 = s_13;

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
        float device* _S552 = kernelContext_52->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S552;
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
            float s_14 = f0_1 + *(kernelContext_52->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_7)->a1_1[k_6];

#line 87
            k_6 = k_6 + 1U;

#line 87
            f0_1 = s_14;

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
        float device* _S553 = kernelContext_52->restir_0+(526080U + o_10);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S553;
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
            float s_15 = f0_1 + *(kernelContext_52->restir_0+(525984U + o_10 * 32U + k_6)) * (&a_7)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_15;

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

float3 nrcQuery_0(float3 p_22, float3 n_19, KernelContext_0 thread* kernelContext_53)
{

#line 102
    NrcAct_0 _S554 = nrcForward_0(p_22, n_19, kernelContext_53);

#line 102
    return _S554.y_6;
}


#line 295 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_4, float u2_4)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S555 = vh_1.x;

#line 298
    float _S556 = vh_1.y;

#line 298
    float lensq_0 = _S555 * _S555 + _S556 * _S556;

#line 298
    float3 t1_3;
    if(lensq_0 > 0.0f)
    {

#line 299
        t1_3 = float3(- _S556, _S555, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 299
    }
    else
    {

#line 299
        t1_3 = float3(1.0f, 0.0f, 0.0f);

#line 299
    }

    float r_9 = sqrt(u1_4);
    float phi_6 = 6.2831854820251465f * u2_4;
    float a_8 = r_9 * cos(phi_6);

    float s_16 = 0.5f * (1.0f + vh_1.z);
    float _S557 = 1.0f - a_8 * a_8;

#line 306
    float b_3 = (1.0f - s_16) * sqrt(_S557) + s_16 * (r_9 * sin(phi_6));
    float3 nh_0 = float3(a_8)  * t1_3 + float3(b_3)  * cross(vh_1, t1_3) + float3(sqrt(max(0.0f, _S557 - b_3 * b_3)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_5, float u2_5)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_5, u2_5);
}


#line 12 "shaders/include/guiding.slang"
float3 guideEqualAreaSquareToSphere_0(float2 uv_3)
{
    float u_9 = 2.0f * uv_3.x - 1.0f;
    float v_16 = 2.0f * uv_3.y - 1.0f;
    float up_1 = abs(u_9);
    float vp_0 = abs(v_16);
    float signedDist_0 = 1.0f - (up_1 + vp_0);

    float r_10 = 1.0f - abs(signedDist_0);

#line 20
    float phi_7;
    if(r_10 == 0.0f)
    {

#line 21
        phi_7 = 1.0f;

#line 21
    }
    else
    {

#line 21
        phi_7 = ((vp_0 - up_1) / r_10 + 1.0f) * 0.78539818525314331f;

#line 21
    }

#line 21
    float _S558;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S558 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S558 = 1.0f;

#line 22
    }

#line 22
    float _S559 = r_10 * r_10;

#line 22
    float z_2 = _S558 * (1.0f - _S559);
    float rad_2 = r_10 * sqrt(max(2.0f - _S559, 0.0f));
    if(u_9 < 0.0f)
    {

#line 24
        _S558 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S558 = 1.0f;

#line 24
    }

#line 24
    float x_13 = _S558 * abs(cos(phi_7)) * rad_2;
    if(v_16 < 0.0f)
    {

#line 25
        _S558 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S558 = 1.0f;

#line 25
    }
    return normalize(float3(x_13, _S558 * abs(sin(phi_7)) * rad_2, z_2));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_6, float u2_6, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S560;

#line 122
    uint rx_0;

#line 122
    float binW_0;

    float targetY_0 = u1_6 * totalW_2;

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
        float _S561 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S561)
        {

#line 131
            _S560 = true;

#line 131
        }
        else
        {

#line 131
            _S560 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S560)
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
        accY_0 = _S561;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_6 * rowW_0;



    uint _S562 = cellBase_3 + ry_0 * 8U;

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
        float bw_0 = (as_type<float>((*(grid_3+(_S562 + x_14)))));
        float _S563 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S563)
        {

#line 149
            _S560 = true;

#line 149
        }
        else
        {

#line 149
            _S560 = x_14 == 7U;

#line 149
        }

#line 149
        if(_S560)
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
        accX_0 = _S563;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1100 "shaders/include/pt_core.slang"
struct ShadowRay_0
{
    bool valid_1;
    float3 org_9;
    float tmax_2;
    float3 dir_11;
    float3 contrib_0;
};


#line 1973
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, uint device* sceneExt_8, KernelContext_0 thread* kernelContext_54)
{

#line 1973
    bool _S564;

#line 1973
    uint k_7;

#line 1981
    shadowOut_0->valid_1 = false;
    float3 _S565 = float3(0.0f) ;

#line 1982
    shadowOut_0->org_9 = _S565;
    shadowOut_0->tmax_2 = 0.0f;
    shadowOut_0->dir_11 = _S565;
    shadowOut_0->contrib_0 = _S565;

#line 1985
    float _S566 = pf_0(20U, kernelContext_54);

#line 1985
    float _S567 = pf_0(21U, kernelContext_54);

#line 1985
    float _S568 = pf_0(22U, kernelContext_54);
    float3 _S569 = float3(_S566, _S567, _S568);

#line 1986
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1987
        alive_0 = kernelContext_54->params_0[int(28)] != 0U;

#line 1987
    }
    else
    {

#line 1987
        alive_0 = false;

#line 1987
    }
    uint _S570 = kernelContext_54->params_0[int(5)];
    uint emitterCount_1 = kernelContext_54->params_0[int(23)];
    bool hasEnv_0 = kernelContext_54->params_0[int(24)] > 0U;

#line 1990
    float envPickP_0;

    if(hasEnv_0)
    {

#line 1992
        if(emitterCount_1 > 0U)
        {

#line 1992
            envPickP_0 = 0.5f;

#line 1992
        }
        else
        {

#line 1992
            envPickP_0 = 1.0f;

#line 1992
        }

#line 1992
    }
    else
    {

#line 1992
        envPickP_0 = 0.0f;

#line 1992
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = st_2->rng_0;

#line 1994
    float3 org_10 = st_2->org_0;

#line 1994
    float3 dir_12 = st_2->dir_0;

#line 1994
    uint cls_5 = st_2->cls_0;

#line 1994
    float lambda_1 = st_2->lambda_0;

#line 1994
    uint once_0 = 0U;

#line 1994
    float3 thr_1 = st_2->thr_0;

#line 2001
    for(;;)
    {

#line 2001
        if(once_0 < 1U)
        {
        }
        else
        {

#line 2001
            alive_0 = true;

#line 2001
            break;
        }

        if(volumesCompiled_0)
        {

#line 2004
            _S564 = kernelContext_54->params_0[int(116)] > 0U;

#line 2004
        }
        else
        {

#line 2004
            _S564 = false;

#line 2004
        }

#line 2004
        float b1_2;

#line 2004
        float b2_2;

#line 2004
        float aniso_0;

#line 2004
        float anisoRot_0;

#line 2004
        float texCoatMul_0;

#line 2004
        float texCoatRoughMul_0;

#line 2004
        float texSheenRoughMul_0;

#line 2004
        float texTransMul_0;

#line 2004
        float3 envCol_0;

#line 2004
        float3 ns_2;

#line 2004
        if(_S564)
        {
            uint volCount_2 = kernelContext_54->params_0[int(116)];
            uint volBase_3 = kernelContext_54->params_0[int(117)];
            if(hq_0->hit_0)
            {

#line 2008
                b1_2 = hq_0->t_0;

#line 2008
            }
            else
            {

#line 2008
                b1_2 = 1.00000001504746622e+30f;

#line 2008
            }
            VolumeScatter_0 vol_0 = volumeSampleAll_0(sceneExt_8, volCount_2, volBase_3, org_10, dir_12, b1_2, &(&rng_6)->state_0);

#line 2009
            float3 _S571 = float3(0.0f) ;
            if(any((vol_0.emitted_1) > _S571))
            {

#line 2010
                float3 _S572 = clampIndirect_0(depth_4, thr_1 * vol_0.emitted_1, kernelContext_54);

#line 2010
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S572, kernelContext_54);



                if(alive_0)
                {

#line 2014
                    addLightGroup_0(pixel_10, 0U, _S572, kernelContext_54);

#line 2014
                }

#line 2010
            }

#line 2017
            if(vol_0.scattered_0)
            {
                float3 pVol_0 = org_10 + dir_12 * float3(vol_0.tScatter_1) ;
                st_2->pathLen_0 = st_2->pathLen_0 + vol_0.tScatter_1;
                float3 thr_2 = thr_1 * vol_0.albedo_1;



                uint distantCount_0 = kernelContext_54->params_0[int(113)];
                uint treeBase_3 = 2U * emitterCount_1;
                float3 nDummy_0 = float3(0.0f, 1.0f, 0.0f);
                if(kernelContext_54->params_0[int(111)] > 0U)
                {

#line 2028
                    float _S573 = lightTreeImportance_0(treeBase_3, 0U, pVol_0, nDummy_0, true, kernelContext_54);

#line 2028
                    envPickP_0 = _S573;

#line 2028
                }
                else
                {

#line 2028
                    envPickP_0 = 0.0f;

#line 2028
                }

                if(distantCount_0 > 0U)
                {

#line 2030
                    k_7 = 0U;

#line 2030
                    b2_2 = 0.0f;

                    for(;;)
                    {

#line 2032
                        if(k_7 < _S570)
                        {
                        }
                        else
                        {

#line 2032
                            break;
                        }
                        uint o_11 = k_7 * 20U;
                        if(kernelContext_54->lights_0[o_11] != 1U)
                        {

#line 2036
                            k_7 = k_7 + 1U;

#line 2032
                            continue;
                        }

#line 2032
                        b2_2 = b2_2 + lum_0(float3((as_type<float>((kernelContext_54->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_11 + 4U])))) );

#line 2032
                        k_7 = k_7 + 1U;

#line 2032
                    }

#line 2030
                }
                else
                {

#line 2030
                    b2_2 = 0.0f;

#line 2030
                }

#line 2041
                if(hasEnv_0)
                {

#line 2041
                    float _S574 = pf_0(112U, kernelContext_54);

#line 2041
                    aniso_0 = max(_S574, 9.9999997473787516e-05f);

#line 2041
                }
                else
                {

#line 2041
                    aniso_0 = 0.0f;

#line 2041
                }
                float wSum_0 = envPickP_0 + b2_2 + aniso_0;



                bool _S575 = wSum_0 > 0.0f;

#line 2046
                if(_S575)
                {
                    float pTree_0 = envPickP_0 / wSum_0;
                    float pDistant_0 = b2_2 / wSum_0;
                    float pEnvCat_0 = aniso_0 / wSum_0;
                    bool _S576 = envPickP_0 > 0.0f;

#line 2051
                    if(_S576)
                    {

#line 2051
                        once_0 = 1U;

#line 2051
                    }
                    else
                    {

#line 2051
                        once_0 = 0U;

#line 2051
                    }

#line 2051
                    bool _S577 = b2_2 > 0.0f;

#line 2051
                    if(_S577)
                    {

#line 2051
                        k_7 = 1U;

#line 2051
                    }
                    else
                    {

#line 2051
                        k_7 = 0U;

#line 2051
                    }

#line 2051
                    uint _S578 = once_0 + k_7;

#line 2051
                    bool _S579 = aniso_0 > 0.0f;

#line 2051
                    if(_S579)
                    {

#line 2051
                        once_0 = 1U;

#line 2051
                    }
                    else
                    {

#line 2051
                        once_0 = 0U;

#line 2051
                    }

#line 2051
                    uint nActive_0 = _S578 + once_0;
                    if(nActive_0 > 1U)
                    {

                        float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                        if(_S576)
                        {

#line 2056
                            envPickP_0 = 0.15000000596046448f + freeMass_0 * pTree_0;

#line 2056
                        }
                        else
                        {

#line 2056
                            envPickP_0 = 0.0f;

#line 2056
                        }
                        if(_S577)
                        {

#line 2057
                            b1_2 = 0.15000000596046448f + freeMass_0 * pDistant_0;

#line 2057
                        }
                        else
                        {

#line 2057
                            b1_2 = 0.0f;

#line 2057
                        }
                        if(_S579)
                        {

#line 2058
                            aniso_0 = 0.15000000596046448f + freeMass_0 * pEnvCat_0;

#line 2058
                        }
                        else
                        {

#line 2058
                            aniso_0 = 0.0f;

#line 2058
                        }

#line 2058
                        anisoRot_0 = envPickP_0;

#line 2058
                        texCoatMul_0 = aniso_0;

#line 2058
                        texCoatRoughMul_0 = b1_2;

#line 2052
                    }
                    else
                    {

#line 2052
                        anisoRot_0 = pTree_0;

#line 2052
                        texCoatMul_0 = pEnvCat_0;

#line 2052
                        texCoatRoughMul_0 = pDistant_0;

#line 2052
                    }

#line 2046
                }
                else
                {

#line 2046
                    anisoRot_0 = 0.0f;

#line 2046
                    texCoatMul_0 = 0.0f;

#line 2046
                    texCoatRoughMul_0 = 0.0f;

#line 2046
                }

#line 2061
                st_2->prevN_0 = packOct16_0(nDummy_0);
                st_2->prevPTree_0 = anisoRot_0;
                st_2->prevPEnv_0 = texCoatMul_0;
                st_2->prevTransmissive_0 = true;

                if(_S575)
                {
                    float chooseCat_0 = Rng_next_0(&rng_6);

#line 2074
                    if(chooseCat_0 < anisoRot_0)
                    {
                        thread uint taggedId_1 = 0U;
                        thread float leafPdf_0 = 0.0f;
                        float _S580 = Rng_next_0(&rng_6);

#line 2078
                        bool _S581 = lightTreeSample_0(treeBase_3, pVol_0, nDummy_0, true, _S580, &taggedId_1, &leafPdf_0, kernelContext_54);

#line 2078
                        if(_S581)
                        {

#line 2078
                            alive_0 = leafPdf_0 > 0.0f;

#line 2078
                        }
                        else
                        {

#line 2078
                            alive_0 = false;

#line 2078
                        }

#line 2078
                        if(alive_0)
                        {
                            float selPdf_0 = anisoRot_0 * leafPdf_0;
                            if((taggedId_1 & 2147483648U) != 0U)
                            {

                                uint o_12 = (taggedId_1 & 2147483647U) * 20U;
                                float3 col_0 = float3((as_type<float>((kernelContext_54->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_12 + 4U])))) ;

                                float3 toL_1 = float3((as_type<float>((kernelContext_54->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 7U])))) - pVol_0;
                                float _S582 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_5 = sqrt(_S582);
                                float3 wi_8 = toL_1 / float3(dist_5) ;

                                if(kernelContext_54->lights_0[o_12] == 2U)
                                {

                                    float ang_0 = saturate(dot(- wi_8, float3((as_type<float>((kernelContext_54->lights_0[o_12 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 10U]))))) * (as_type<float>((kernelContext_54->lights_0[o_12 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_12 + 12U]))));

#line 2095
                                    texSheenRoughMul_0 = ang_0 * ang_0;

#line 2092
                                }
                                else
                                {

#line 2092
                                    texSheenRoughMul_0 = 1.0f;

#line 2092
                                }

#line 2092
                                float _S583 = iesFactor_0(kernelContext_54->lights_0[o_12 + 15U], - wi_8, kernelContext_54);

#line 2098
                                float atten_0 = texSheenRoughMul_0 * _S583;
                                bool _S584 = atten_0 > 0.0f;

#line 2099
                                if(_S584)
                                {


                                    float _S585 = dist_5 * 0.99900001287460327f;

#line 2103
                                    envCol_0 = thr_2 * col_0 * float3((atten_0 * evalHG_0(dot(dir_12, wi_8), vol_0.anisotropy_1) / (_S582 * selPdf_0))) ;

#line 2103
                                    ns_2 = wi_8;

#line 2103
                                    texTransMul_0 = _S585;

#line 2099
                                }
                                else
                                {

#line 2099
                                    envCol_0 = _S565;

#line 2099
                                    ns_2 = _S565;

#line 2099
                                    texTransMul_0 = 0.0f;

#line 2099
                                }

#line 2099
                                alive_0 = _S584;

#line 2099
                                texSheenRoughMul_0 = texTransMul_0;

#line 2081
                            }
                            else
                            {

#line 2110
                                uint e_2 = taggedId_1 * 16U;
                                float3 a_9 = float3(kernelContext_54->emitters_0[e_2], kernelContext_54->emitters_0[e_2 + 1U], kernelContext_54->emitters_0[e_2 + 2U]);
                                float3 b_4 = float3(kernelContext_54->emitters_0[e_2 + 3U], kernelContext_54->emitters_0[e_2 + 4U], kernelContext_54->emitters_0[e_2 + 5U]);
                                float3 c_15 = float3(kernelContext_54->emitters_0[e_2 + 6U], kernelContext_54->emitters_0[e_2 + 7U], kernelContext_54->emitters_0[e_2 + 8U]);
                                float _S586 = Rng_next_0(&rng_6);

#line 2114
                                float su_1 = sqrt(_S586);
                                float sv_0 = Rng_next_0(&rng_6);


                                float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_4 * float3((su_1 * (1.0f - sv_0)))  + c_15 * float3((su_1 * sv_0))  - pVol_0;
                                float d2_1 = dot(toL_2, toL_2);
                                float dist_6 = sqrt(max(d2_1, 9.999999960041972e-13f));
                                float3 wi_9 = toL_2 / float3(dist_6) ;
                                float cosl_1 = abs(dot(normalize(cross(b_4 - a_9, c_15 - a_9)), - wi_9));
                                float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_54->emitters_0[e_2 + 15U]);
                                if(cosl_1 > 9.9999997473787516e-05f)
                                {

#line 2124
                                    alive_0 = sp_1 > 0.0f;

#line 2124
                                }
                                else
                                {

#line 2124
                                    alive_0 = false;

#line 2124
                                }

#line 2124
                                if(alive_0)
                                {

                                    float pl_1 = selPdf_0 * d2_1 / (max(kernelContext_54->emitters_0[e_2 + 12U], 9.999999960041972e-13f) * cosl_1);
                                    float phase_0 = evalHG_0(dot(dir_12, wi_9), vol_0.anisotropy_1);
                                    float _S587 = pl_1 * pl_1;


                                    float _S588 = dist_6 * 0.99900001287460327f;

#line 2132
                                    envCol_0 = thr_2 * (float3(kernelContext_54->emitters_0[e_2 + 9U], kernelContext_54->emitters_0[e_2 + 10U], kernelContext_54->emitters_0[e_2 + 11U]) * float3(sp_1) ) * float3((phase_0 * (_S587 / max(_S587 + phase_0 * phase_0, 1.00000000317107685e-30f)) / max(pl_1, 1.00000000317107685e-30f))) ;

#line 2132
                                    ns_2 = wi_9;

#line 2132
                                    texSheenRoughMul_0 = _S588;

#line 2124
                                }
                                else
                                {

#line 2124
                                    envCol_0 = _S565;

#line 2124
                                    ns_2 = _S565;

#line 2124
                                    texSheenRoughMul_0 = 0.0f;

#line 2124
                                }

#line 2081
                            }

#line 2078
                        }
                        else
                        {

#line 2078
                            alive_0 = false;

#line 2078
                            envCol_0 = _S565;

#line 2078
                            ns_2 = _S565;

#line 2078
                            texSheenRoughMul_0 = 0.0f;

#line 2078
                        }

#line 2074
                    }
                    else
                    {

#line 2139
                        if(chooseCat_0 < (anisoRot_0 + texCoatRoughMul_0))
                        {

#line 2139
                            alive_0 = b2_2 > 0.0f;

#line 2139
                        }
                        else
                        {

#line 2139
                            alive_0 = false;

#line 2139
                        }

#line 2139
                        if(alive_0)
                        {
                            float _S589 = Rng_next_0(&rng_6);

#line 2141
                            float _S590 = _S589 * b2_2;

#line 2141
                            k_7 = 0U;

#line 2141
                            texSheenRoughMul_0 = 0.0f;

                            for(;;)
                            {

#line 2143
                                if(k_7 < _S570)
                                {
                                }
                                else
                                {

#line 2143
                                    alive_0 = false;

#line 2143
                                    envCol_0 = _S565;

#line 2143
                                    ns_2 = _S565;

#line 2143
                                    texTransMul_0 = 0.0f;

#line 2143
                                    break;
                                }
                                uint o_13 = k_7 * 20U;
                                if(kernelContext_54->lights_0[o_13] != 1U)
                                {

#line 2147
                                    k_7 = k_7 + 1U;

#line 2143
                                    continue;
                                }



                                float3 col_1 = float3((as_type<float>((kernelContext_54->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_13 + 4U])))) ;
                                float wl_0 = lum_0(col_1);
                                float accW_0 = texSheenRoughMul_0 + wl_0;
                                if(_S590 <= accW_0)
                                {

#line 2151
                                    alive_0 = true;

#line 2151
                                }
                                else
                                {

#line 2151
                                    alive_0 = (k_7 + 1U) == _S570;

#line 2151
                                }

#line 2151
                                if(alive_0)
                                {
                                    float3 wi_10 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 7U])))));
                                    float lRadius_0 = (as_type<float>((kernelContext_54->lights_0[o_13 + 16U])));
                                    if(lRadius_0 > 9.9999997473787516e-06f)
                                    {
                                        float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                                        float _S591 = Rng_next_0(&rng_6);

#line 2158
                                        float cosT_3 = mix(1.0f, cosMax_0, _S591);
                                        float sinT_1 = sqrt(max(0.0f, 1.0f - cosT_3 * cosT_3));
                                        float _S592 = Rng_next_0(&rng_6);

#line 2160
                                        float phi_8 = 6.2831854820251465f * _S592;
                                        thread float3 lt_0;

#line 2161
                                        thread float3 lb_0;
                                        basis_0(wi_10, &lt_0, &lb_0);

#line 2162
                                        envCol_0 = normalize((lt_0 * float3(cos(phi_8))  + lb_0 * float3(sin(phi_8)) ) * float3(sinT_1)  + wi_10 * float3(cosT_3) );

#line 2155
                                    }
                                    else
                                    {

#line 2155
                                        envCol_0 = wi_10;

#line 2155
                                    }

#line 2169
                                    float3 _S593 = thr_2 * col_1 * float3((evalHG_0(dot(dir_12, envCol_0), vol_0.anisotropy_1) / max(texCoatRoughMul_0 * (wl_0 / max(b2_2, 1.00000000317107685e-30f)), 1.00000000317107685e-30f))) ;

#line 2153
                                    float3 _S594 = envCol_0;

#line 2153
                                    alive_0 = true;

#line 2153
                                    envCol_0 = _S593;

#line 2153
                                    ns_2 = _S594;

#line 2153
                                    texTransMul_0 = 1.00000001504746622e+30f;

#line 2171
                                    break;
                                }

#line 2171
                                texSheenRoughMul_0 = accW_0;

#line 2143
                                k_7 = k_7 + 1U;

#line 2143
                            }

#line 2143
                            texSheenRoughMul_0 = texTransMul_0;

#line 2139
                        }
                        else
                        {

#line 2175
                            if(hasEnv_0)
                            {

#line 2175
                                alive_0 = texCoatMul_0 > 0.0f;

#line 2175
                            }
                            else
                            {

#line 2175
                                alive_0 = false;

#line 2175
                            }

#line 2175
                            if(alive_0)
                            {


                                float _S595 = Rng_next_0(&rng_6);

#line 2179
                                float _S596 = Rng_next_0(&rng_6);

#line 2179
                                float _S597 = Rng_next_0(&rng_6);

#line 2179
                                float _S598 = Rng_next_0(&rng_6);

#line 2177
                                thread float pdfE_0;
                                thread float3 leE_0;

#line 2178
                                float3 _S599 = envSample_0(_S595, _S596, _S597, _S598, &pdfE_0, &leE_0, kernelContext_54);

                                float pl_2 = texCoatMul_0 * pdfE_0;
                                bool _S600 = pl_2 > 9.999999960041972e-13f;

#line 2181
                                if(_S600)
                                {
                                    float phase_1 = evalHG_0(dot(dir_12, _S599), vol_0.anisotropy_1);
                                    float _S601 = pl_2 * pl_2;

#line 2184
                                    envCol_0 = thr_2 * leE_0 * float3((phase_1 * (_S601 / max(_S601 + phase_1 * phase_1, 1.00000000317107685e-30f)) / pl_2)) ;

#line 2184
                                    ns_2 = _S599;

#line 2184
                                    texSheenRoughMul_0 = 1.00000001504746622e+30f;

#line 2181
                                }
                                else
                                {

#line 2181
                                    envCol_0 = _S565;

#line 2181
                                    ns_2 = _S565;

#line 2181
                                    texSheenRoughMul_0 = 0.0f;

#line 2181
                                }

#line 2181
                                alive_0 = _S600;

#line 2175
                            }
                            else
                            {

#line 2175
                                alive_0 = false;

#line 2175
                                envCol_0 = _S565;

#line 2175
                                ns_2 = _S565;

#line 2175
                                texSheenRoughMul_0 = 0.0f;

#line 2175
                            }

#line 2139
                        }

#line 2074
                    }

#line 2192
                    if(alive_0)
                    {

#line 2192
                        alive_0 = any(envCol_0 > _S571);

#line 2192
                    }
                    else
                    {

#line 2192
                        alive_0 = false;

#line 2192
                    }

#line 2192
                    if(alive_0)
                    {

#line 2192
                        float3 _S602 = shadowTransmittance_0(pVol_0, ns_2, texSheenRoughMul_0, kernelContext_54);


                        float _S603 = volumeRatioTransmittanceAll_0(sceneExt_8, volCount_2, volBase_3, pVol_0, ns_2, texSheenRoughMul_0, &(&rng_6)->state_0);

#line 2195
                        float3 sTr_0 = _S602 * float3(_S603) ;
                        if(any(sTr_0 > _S571))
                        {

#line 2196
                            float3 _S604 = clampIndirect_0(depth_4, envCol_0 * sTr_0, kernelContext_54);

#line 2196
                            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S604, kernelContext_54);

#line 2196
                        }

#line 2192
                    }

#line 2066
                }

#line 2204
                if(depth_4 >= (kernelContext_54->params_0)[int(82)])
                {
                    float pr_1 = clamp(max(thr_2.x, max(thr_2.y, thr_2.z)), 0.05000000074505806f, 0.94999998807907104f);
                    float _S605 = Rng_next_0(&rng_6);

#line 2207
                    if(_S605 >= pr_1)
                    {

#line 2207
                        alive_0 = false;

#line 2207
                        thr_1 = thr_2;


                        break;
                    }

#line 2210
                    thr_1 = thr_2 / float3(pr_1) ;

#line 2204
                }
                else
                {

#line 2204
                    thr_1 = thr_2;

#line 2204
                }

#line 2216
                float _S606 = Rng_next_0(&rng_6);

#line 2216
                float _S607 = Rng_next_0(&rng_6);

#line 2215
                thread float phasePdf_0;
                float3 nextDir_0 = sampleHG_0(dir_12, vol_0.anisotropy_1, _S606, _S607, &phasePdf_0);
                st_2->org_0 = pVol_0;
                st_2->dir_0 = nextDir_0;
                st_2->thr_0 = thr_1;
                st_2->rng_0 = (&rng_6)->state_0;
                st_2->qPrev_0 = phasePdf_0;
                st_2->misPrev_0 = true;
                st_2->cls_0 = 0U;
                return true;
            }

#line 2004
        }

#line 2004
        float wB_0;

#line 2228
        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 2230
                _S564 = depth_4 == 0U;

#line 2230
            }
            else
            {

#line 2230
                _S564 = false;

#line 2230
            }

#line 2230
            if(_S564)
            {

#line 2230
                _S564 = kernelContext_54->params_0[int(36)] != 0U;

#line 2230
            }
            else
            {

#line 2230
                _S564 = false;

#line 2230
            }

#line 2230
            if(_S564)
            {

#line 2230
                restirClear_0(pixel_10, kernelContext_54);

#line 2230
            }


            bool _S608 = depth_4 == 0U;

#line 2233
            if(_S608)
            {

#line 2233
                _S564 = kernelContext_54->params_0[int(42)] != 0U;

#line 2233
            }
            else
            {

#line 2233
                _S564 = false;

#line 2233
            }

#line 2233
            if(_S564)
            {

#line 2233
                alive_0 = false;


                break;
            }

            float3 _S609 = thr_1 * _S569;

#line 2239
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S609, kernelContext_54);
            if(alive_0)
            {

#line 2240
                addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, _S609, kernelContext_54);

#line 2240
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 2247
                        _S564 = depth_4 == 1U;

#line 2247
                    }
                    else
                    {

#line 2247
                        _S564 = false;

#line 2247
                    }
                    if(_S564)
                    {

#line 2248
                        envPickP_0 = 1.0f;

#line 2248
                    }
                    else
                    {

#line 2249
                        if(alive_0)
                        {
                        }
                        else
                        {

#line 2249
                            envPickP_0 = st_2->prevPEnv_0;

#line 2249
                        }

#line 2248
                    }

#line 2248
                    float _S610 = envPdf_0(dir_12, kernelContext_54);

                    float pl_3 = envPickP_0 * _S610;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3;
                    if(den_0 > 0.0f)
                    {

#line 2252
                        envPickP_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 2252
                    }
                    else
                    {

#line 2252
                        envPickP_0 = 1.0f;

#line 2252
                    }

#line 2252
                    wB_0 = envPickP_0;

#line 2245
                }
                else
                {

#line 2245
                    wB_0 = 1.0f;

#line 2245
                }

#line 2254
                if(_S608)
                {

#line 2254
                    float3 _S611 = envRadianceBilinear_0(dir_12, kernelContext_54);

#line 2254
                    envCol_0 = _S611;

#line 2254
                }
                else
                {

#line 2254
                    float3 _S612 = envRadiance_0(dir_12, kernelContext_54);

#line 2254
                    envCol_0 = _S612;

#line 2254
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 2255
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, envContrib_0, kernelContext_54);

                if(alive_0)
                {

#line 2257
                    addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, envContrib_0, kernelContext_54);

#line 2257
                }

#line 2242
            }

#line 2261
            if(depth_4 >= 1U)
            {

#line 2261
                alive_0 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

#line 2261
            }
            else
            {

#line 2261
                alive_0 = false;

#line 2261
            }

#line 2261
            if(alive_0)
            {

#line 2261
                alive_0 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2261
            }
            else
            {

#line 2261
                alive_0 = false;

#line 2261
            }

#line 2261
            if(alive_0)
            {
                if(hasEnv_0)
                {

#line 2263
                    float3 _S613 = envRadiance_0(dir_12, kernelContext_54);

#line 2263
                    envCol_0 = _S613;

#line 2263
                }
                else
                {

#line 2263
                    envCol_0 = _S565;

#line 2263
                }

#line 2263
                float3 incBg_0 = _S569 + envCol_0;
                uint writeHalf_1 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2264
                float _S614 = pf_0(115U, kernelContext_54);
                guideRecord_0(guideGrid_1, writeHalf_1, org_10, dir_12, _S614, lum_0(incBg_0));

#line 2261
            }

#line 2261
            alive_0 = false;

#line 2268
            break;
        }

#line 2268
        uint _S615 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S616 = inst_5 + 3U;

#line 2272
        uint instFlags_0 = kernelContext_54->instances_0[_S616] >> 24U;
        bool _S617 = depth_4 == 0U;

#line 2273
        bool _S618;

#line 2273
        if(_S617)
        {

#line 2273
            _S618 = (instFlags_0 & 32U) != 0U;

#line 2273
        }
        else
        {

#line 2273
            _S618 = false;

#line 2273
        }

#line 2273
        if(_S618)
        {

#line 2273
            alive_0 = false;



            break;
        }

#line 2277
        uint _S619 = hq_0->prim_0;

        uint tri_3 = kernelContext_54->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_54->instances_0[inst_5];
        uint i0_4 = kernelContext_54->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_54->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_54->indices_0[tri_3 + 2U] + vo_3;

#line 2283
        InstXform_0 _S620 = loadInstXform_0(inst_5 + 4U, kernelContext_54);

#line 2283
        float3 _S621 = vertexPos_0(i0_4, kernelContext_54);

#line 2283
        thread InstXform_0 _S622 = _S620;

#line 2283
        float3 _S623 = xformPoint_0(&_S622, _S621);

#line 2283
        float3 _S624 = vertexPos_0(i1_1, kernelContext_54);

#line 2283
        thread InstXform_0 _S625 = _S620;

#line 2283
        float3 _S626 = xformPoint_0(&_S625, _S624);

#line 2283
        float3 _S627 = vertexPos_0(i2_1, kernelContext_54);

#line 2283
        thread InstXform_0 _S628 = _S620;

#line 2283
        float3 _S629 = xformPoint_0(&_S628, _S627);

#line 2289
        float3 e1_1 = _S626 - _S623;
        float3 e2_1 = _S629 - _S623;
        float3 _S630 = cross(e1_1, e2_1);

#line 2291
        float3 nOut_0 = normalize(_S630);
        float3 wo_2 = - dir_12;
        float _S631 = dot(nOut_0, wo_2);

#line 2293
        bool outside_1 = _S631 > 0.0f;
        if(outside_1)
        {

#line 2294
            envCol_0 = nOut_0;

#line 2294
        }
        else
        {

#line 2294
            envCol_0 = - nOut_0;

#line 2294
        }

#line 2294
        float _S632 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_10 + dir_12 * float3(_S632) ;

#line 2303
        if(hq_0->hasBary_0)
        {

            float _S633 = hq_0->bary_0.y;

#line 2306
            b1_2 = hq_0->bary_0.x;

#line 2306
            b2_2 = _S633;

#line 2303
        }
        else
        {

#line 2310
            float3 e3_0 = hit_1 - _S623;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S634 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S635 = dot(e3_0, e1_1);

#line 2315
            float _S636 = dot(e3_0, e2_1);
            float _S637 = (d11_0 * _S636 - d12_0 * _S635) / _S634;

#line 2316
            b1_2 = (d22_0 * _S635 - d12_0 * _S636) / _S634;

#line 2316
            b2_2 = _S637;

#line 2303
        }

#line 2318
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2318
        bool _S638;

        if(alphaCompiled_0)
        {

#line 2320
            _S638 = kernelContext_54->params_0[int(81)] != 0U;

#line 2320
        }
        else
        {

#line 2320
            _S638 = false;

#line 2320
        }

#line 2320
        bool _S639;

#line 2320
        float3 p_23;

#line 2320
        float3 n_20;

#line 2320
        float3 albedo_5;

#line 2320
        uint texCoat_0;

#line 2320
        if(_S638)
        {

#line 2320
            float _S640 = opacityAt_0(_S615, _S619, float2(b1_2, b2_2), kernelContext_54);


            if(_S640 < 1.0f)
            {

#line 2323
                float _S641 = Rng_next_0(&rng_6);

#line 2323
                _S639 = _S641 >= _S640;

#line 2323
            }
            else
            {

#line 2323
                _S639 = false;

#line 2323
            }

#line 2323
            if(_S639)
            {
                uint miPass_0 = kernelContext_54->instances_0[inst_5 + 2U] * 56U;
                float volDens_0 = kernelContext_54->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 2327
                    alive_0 = volDens_0 > 0.0f;

#line 2327
                }
                else
                {

#line 2327
                    alive_0 = false;

#line 2327
                }

#line 2327
                if(alive_0)
                {

#line 2327
                    alive_0 = outside_1;

#line 2327
                }
                else
                {

#line 2327
                    alive_0 = false;

#line 2327
                }

#line 2327
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_54->materials_0[miPass_0 + 28U], kernelContext_54->materials_0[miPass_0 + 29U], kernelContext_54->materials_0[miPass_0 + 30U]);
                    float3 _S642 = float3(1.0f) ;

#line 2330
                    float3 sigmaA_0 = ((_S642 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S643 = hit_1 + dir_12 * float3(9.9999997473787516e-05f) ;

#line 2331
                    k_7 = 0U;

#line 2331
                    ns_2 = _S643;

#line 2331
                    envPickP_0 = 0.0f;


                    for(;;)
                    {

#line 2334
                        if(k_7 < 6U)
                        {
                        }
                        else
                        {

#line 2334
                            alive_0 = false;

#line 2334
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_12;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_54->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2343
                            bool _S644 = ((&wq_0)->next());

#line 2343
                            if(_S644)
                            {
                            }
                            else
                            {

#line 2343
                                break;
                            }

#line 2343
                        }
                        uint _S645 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2344
                        if(_S645 != 1U)
                        {

#line 2344
                            alive_0 = false;
                            break;
                        }

#line 2346
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S646 = ((&wq_0)->get_committed_instance_id());

#line 2348
                        uint _S647 = ((&wq_0)->get_committed_primitive_id());

#line 2348
                        float2 _S648 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2348
                        float _S649 = opacityAt_0(_S646, _S647, _S648, kernelContext_54);
                        if(_S649 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_12 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_7 = k_7 + 1U;

#line 2352
                            ns_2 = wOrg_0;

#line 2352
                            envPickP_0 = wDist_0;

#line 2334
                            continue;
                        }

#line 2334
                        alive_0 = true;

#line 2334
                        envPickP_0 = wDist_0;

#line 2355
                        break;
                    }
                    if(alive_0)
                    {

#line 2357
                        p_23 = exp(- sigmaA_0 * float3(envPickP_0) );

#line 2357
                    }
                    else
                    {

#line 2357
                        p_23 = _S565;

#line 2357
                    }
                    if(hasEnv_0)
                    {

#line 2358
                        float3 _S650 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_54);

#line 2358
                        n_20 = _S650;

#line 2358
                    }
                    else
                    {

#line 2358
                        n_20 = _S569;

#line 2358
                    }

#line 2358
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2361
                        if(texCoat_0 < _S570)
                        {
                        }
                        else
                        {

#line 2361
                            albedo_5 = _S565;

#line 2361
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_54->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 7U])))));
                            float _S651 = sWi_0.y;

#line 2367
                            if(_S651 > 0.0f)
                            {

#line 2367
                                bool _S652 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_54);

#line 2367
                                _S564 = !_S652;

#line 2367
                            }
                            else
                            {

#line 2367
                                _S564 = false;

#line 2367
                            }

#line 2367
                            if(_S564)
                            {

#line 2367
                                albedo_5 = clamp(float3((as_type<float>((kernelContext_54->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S651)) , _S565, float3(0.2800000011920929f) );

#line 2367
                            }
                            else
                            {

#line 2367
                                albedo_5 = _S565;

#line 2367
                            }

#line 2372
                            break;
                        }

#line 2361
                        texCoat_0 = texCoat_0 + 1U;

#line 2361
                    }

#line 2361
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S642 - p_23) * (volAbs_0 * (float3(0.045000001788139343f)  * n_20 + albedo_5)), kernelContext_54);

#line 2377
                    if(!alive_0)
                    {

#line 2377
                        alive_0 = false;


                        break;
                    }

#line 2380
                    thr_1 = thr_1 * p_23;

#line 2327
                }

#line 2327
                org_10 = hit_1 + dir_12 * float3(9.9999997473787516e-05f) ;

#line 2327
                alive_0 = true;

#line 2385
                break;
            }

#line 2320
        }

#line 2388
        float3 _S653 = offsetRayT_0(hit_1, envCol_0, _S632);
        bool _S654 = depth_4 == 1U;

#line 2389
        if(_S654)
        {

#line 2389
            _S639 = st_2->gi_0;

#line 2389
        }
        else
        {

#line 2389
            _S639 = false;

#line 2389
        }

#line 2389
        if(_S639)
        {

            uint _S655 = restirBase_0(pixel_10, kernelContext_54->params_0[int(6)] & 1U);

#line 2392
            k_7 = 0U;
            for(;;)
            {

#line 2393
                if(k_7 < 3U)
                {
                }
                else
                {

#line 2393
                    break;
                }
                *(kernelContext_54->restir_0+(_S655 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_54->restir_0+(_S655 + 19U + k_7)) = envCol_0[k_7];

#line 2393
                k_7 = k_7 + 1U;

#line 2393
            }

#line 2398
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2389
        }

#line 2389
        float3 _S656 = vertexNormal_0(i0_4, kernelContext_54);

#line 2389
        float3 _S657 = vertexNormal_0(i1_1, kernelContext_54);

#line 2389
        float3 _S658 = vertexNormal_0(i2_1, kernelContext_54);

#line 2389
        float3 _S659 = float3(b0_1) ;

#line 2406
        float3 nsObj_1 = _S659 * _S656 + float3(b1_2)  * _S657 + float3(b2_2)  * _S658;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2408
            thread InstXform_0 _S660 = _S620;

#line 2408
            NormalXform_0 _S661 = makeNormalXform_0(&_S660);

#line 2408
            thread NormalXform_0 _S662 = _S661;

#line 2408
            float3 _S663 = xformNormal_0(&_S662, _S656);

#line 2408
            thread NormalXform_0 _S664 = _S661;

#line 2408
            float3 _S665 = xformNormal_0(&_S664, _S657);

#line 2408
            thread NormalXform_0 _S666 = _S661;

#line 2408
            float3 _S667 = xformNormal_0(&_S666, _S658);

#line 2414
            float3 ns_3 = normalize(_S659 * _S663 + float3(b1_2)  * _S665 + float3(b2_2)  * _S667);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 2415
                ns_2 = - ns_3;

#line 2415
            }
            else
            {

#line 2415
                ns_2 = ns_3;

#line 2415
            }

#line 2415
            p_23 = offsetRayT_0(shadingPointOffset_0(hit_1, _S623, _S626, _S629, _S663, _S665, _S667, b1_2, b2_2, envCol_0), envCol_0, _S632);

#line 2408
        }
        else
        {

#line 2408
            ns_2 = nOut_0;

#line 2408
            p_23 = _S653;

#line 2408
        }

#line 2420
        if(outside_1)
        {

#line 2420
            n_20 = ns_2;

#line 2420
        }
        else
        {

#line 2420
            n_20 = - ns_2;

#line 2420
        }


        uint _S668 = inst_5 + 2U;

#line 2423
        uint mi_3 = kernelContext_54->instances_0[_S668] * 56U;
        uint matFlags_1 = (as_type<uint>((kernelContext_54->materials_0[mi_3 + 35U])));
        float3 albedo_6 = float3(kernelContext_54->materials_0[mi_3], kernelContext_54->materials_0[mi_3 + 1U], kernelContext_54->materials_0[mi_3 + 2U]);
        if((matFlags_1 & 1U) != 0U)
        {
            uint _S669 = 8U * i0_4;
            uint _S670 = 8U * i1_1;
            uint _S671 = 8U * i2_1;

#line 2430
            albedo_5 = albedo_6 * (_S659 * float3(kernelContext_54->uvs_0[_S669 + 4U], kernelContext_54->uvs_0[_S669 + 5U], kernelContext_54->uvs_0[_S669 + 6U]) + float3(b1_2)  * float3(kernelContext_54->uvs_0[_S670 + 4U], kernelContext_54->uvs_0[_S670 + 5U], kernelContext_54->uvs_0[_S670 + 6U]) + float3(b2_2)  * float3(kernelContext_54->uvs_0[_S671 + 4U], kernelContext_54->uvs_0[_S671 + 5U], kernelContext_54->uvs_0[_S671 + 6U]));

#line 2426
        }
        else
        {

#line 2426
            albedo_5 = albedo_6;

#line 2426
        }

#line 2434
        uint texBase_0 = uint(kernelContext_54->materials_0[mi_3 + 10U]);
        uint texMR_0 = uint(kernelContext_54->materials_0[mi_3 + 11U]);
        uint texEm_0 = uint(kernelContext_54->materials_0[mi_3 + 12U]);
        uint texNm_1 = uint(kernelContext_54->materials_0[mi_3 + 13U]);
        if(layeredBsdfCompiled_0)
        {

#line 2438
            aniso_0 = clamp(kernelContext_54->materials_0[mi_3 + 32U], 0.0f, 1.0f);

#line 2438
        }
        else
        {

#line 2438
            aniso_0 = 0.0f;

#line 2438
        }
        if(layeredBsdfCompiled_0)
        {

#line 2439
            anisoRot_0 = kernelContext_54->materials_0[mi_3 + 33U];

#line 2439
        }
        else
        {

#line 2439
            anisoRot_0 = 0.0f;

#line 2439
        }
        if(layeredBsdfCompiled_0)
        {

#line 2440
            k_7 = uint(kernelContext_54->materials_0[mi_3 + 34U]);

#line 2440
        }
        else
        {

#line 2440
            k_7 = 0U;

#line 2440
        }
        if(layeredBsdfCompiled_0)
        {

#line 2441
            texCoat_0 = uint(kernelContext_54->materials_0[mi_3 + 36U]);

#line 2441
        }
        else
        {

#line 2441
            texCoat_0 = 0U;

#line 2441
        }

#line 2441
        uint texCoatRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2442
            texCoatRough_0 = uint(kernelContext_54->materials_0[mi_3 + 37U]);

#line 2442
        }
        else
        {

#line 2442
            texCoatRough_0 = 0U;

#line 2442
        }

#line 2442
        uint texSheenCol_0;
        if(layeredBsdfCompiled_0)
        {

#line 2443
            texSheenCol_0 = uint(kernelContext_54->materials_0[mi_3 + 38U]);

#line 2443
        }
        else
        {

#line 2443
            texSheenCol_0 = 0U;

#line 2443
        }

#line 2443
        uint texSheenRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2444
            texSheenRough_0 = uint(kernelContext_54->materials_0[mi_3 + 39U]);

#line 2444
        }
        else
        {

#line 2444
            texSheenRough_0 = 0U;

#line 2444
        }

#line 2444
        uint texTrans_0;
        if(transmissionCompiled_0)
        {

#line 2445
            texTrans_0 = uint(kernelContext_54->materials_0[mi_3 + 40U]);

#line 2445
        }
        else
        {

#line 2445
            texTrans_0 = 0U;

#line 2445
        }

#line 2445
        uint texSss_0;
        if(sssCompiled_0)
        {

#line 2446
            texSss_0 = uint(kernelContext_54->materials_0[mi_3 + 41U]);

#line 2446
        }
        else
        {

#line 2446
            texSss_0 = 0U;

#line 2446
        }

#line 2446
        uint texIrid_0;
        if(layeredBsdfCompiled_0)
        {

#line 2447
            texIrid_0 = uint(kernelContext_54->materials_0[mi_3 + 46U]);

#line 2447
        }
        else
        {

#line 2447
            texIrid_0 = 0U;

#line 2447
        }

#line 2447
        uint texIridThick_0;
        if(layeredBsdfCompiled_0)
        {

#line 2448
            texIridThick_0 = uint(kernelContext_54->materials_0[mi_3 + 47U]);

#line 2448
        }
        else
        {

#line 2448
            texIridThick_0 = 0U;

#line 2448
        }
        uint texOccl_0 = uint(kernelContext_54->materials_0[mi_3 + 48U]);
        float occlStrength_0 = kernelContext_54->materials_0[mi_3 + 49U];

        float2 _S672 = float2(1.0f) ;
        float3 _S673 = float3(1.0f) ;
        float3 _S674 = float3(1.0f, 0.5f, 1.0f);

#line 2454
        bool _S675;

#line 2465
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0 + texOccl_0) > 0U)
        {

#line 2465
            _S675 = true;

#line 2465
        }
        else
        {

#line 2465
            _S675 = aniso_0 > 9.9999997473787516e-05f;

#line 2465
        }

#line 2465
        bool _S676;

#line 2465
        bool _S677;

#line 2465
        bool _S678;

#line 2465
        bool _S679;

#line 2465
        bool _S680;

#line 2465
        bool _S681;

#line 2465
        bool _S682;

#line 2465
        bool _S683;

#line 2465
        bool _S684;

#line 2465
        bool useRwSss_0;

#line 2465
        bool _S685;

#line 2465
        bool hasUvTg_0;

#line 2465
        float texSssMul_0;

#line 2465
        float texIridMul_0;

#line 2465
        float texIridThickVal_0;

#line 2465
        float occlFactor_0;

#line 2465
        float3 albedo_7;

#line 2465
        float3 texEmission_0;

#line 2465
        float3 anisoTexVal_0;

#line 2465
        float3 texSheenColMul_0;

#line 2465
        float3 n_21;

#line 2465
        float3 uvTg_0;

#line 2465
        float2 texRM_0;

#line 2465
        if(_S675)
        {
            uint _S686 = 8U * i0_4;

#line 2467
            float2 uv0_2 = float2(kernelContext_54->uvs_0[_S686], kernelContext_54->uvs_0[_S686 + 1U]);
            uint _S687 = 8U * i1_1;
            uint _S688 = 8U * i2_1;
            float2 _S689 = float2(kernelContext_54->uvs_0[_S687], kernelContext_54->uvs_0[_S687 + 1U]) - uv0_2;

#line 2470
            float2 _S690 = float2(kernelContext_54->uvs_0[_S688], kernelContext_54->uvs_0[_S688 + 1U]) - uv0_2;

#line 2470
            float2 uv_5 = uv0_2 + float2(b1_2)  * _S689 + float2(b2_2)  * _S690;


            float _S691 = _S689.x;

#line 2473
            float _S692 = _S690.y;

#line 2473
            float _S693 = _S691 * _S692;

#line 2473
            float _S694 = _S689.y;

#line 2473
            float _S695 = _S690.x;

#line 2473
            float uvPerWorld_0 = sqrt(abs(_S693 - _S694 * _S695) / max(length(_S630), 9.99999968265522539e-21f));
            float _S696 = st_2->pathLen_0;

#line 2474
            float _S697 = pf_0(27U, kernelContext_54);

#line 2474
            float footprint_1 = _S696 * _S697 / max(abs(dot(nOut_0, dir_12)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_1 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_54->uvs_0[_S686 + 2U], kernelContext_54->uvs_0[_S686 + 3U]);

#line 2480
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_54->uvs_0[_S687 + 2U], kernelContext_54->uvs_0[_S687 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_54->uvs_0[_S688 + 2U], kernelContext_54->uvs_0[_S688 + 3U]) - u10_0);

#line 2478
                }
                else
                {

#line 2478
                    texRM_0 = uv_5;

#line 2478
                }

#line 2478
                float3 _S698 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_54);

#line 2478
                albedo_7 = albedo_5 * _S698;

#line 2475
            }
            else
            {

#line 2475
                albedo_7 = albedo_5;

#line 2475
            }

#line 2487
            if(texMR_0 > 0U)
            {

#line 2487
                float3 _S699 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2487
                texRM_0 = _S699.yz;

#line 2487
            }
            else
            {

#line 2487
                texRM_0 = _S672;

#line 2487
            }

            if(texEm_0 > 0U)
            {

#line 2489
                float3 _S700 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2489
                texEmission_0 = _S700;

#line 2489
            }
            else
            {

#line 2489
                texEmission_0 = _S673;

#line 2489
            }

            if(layeredBsdfCompiled_0)
            {

#line 2491
                _S676 = k_7 > 0U;

#line 2491
            }
            else
            {

#line 2491
                _S676 = false;

#line 2491
            }

#line 2491
            if(_S676)
            {

#line 2491
                float3 _S701 = sampleTexture_0(k_7 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2491
                anisoTexVal_0 = _S701;

#line 2491
            }
            else
            {

#line 2491
                anisoTexVal_0 = _S674;

#line 2491
            }

            if(layeredBsdfCompiled_0)
            {

#line 2493
                _S677 = texCoat_0 > 0U;

#line 2493
            }
            else
            {

#line 2493
                _S677 = false;

#line 2493
            }

#line 2493
            if(_S677)
            {

#line 2493
                float3 _S702 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2493
                texCoatMul_0 = _S702.x;

#line 2493
            }
            else
            {

#line 2493
                texCoatMul_0 = 1.0f;

#line 2493
            }

            if(layeredBsdfCompiled_0)
            {

#line 2495
                _S678 = texCoatRough_0 > 0U;

#line 2495
            }
            else
            {

#line 2495
                _S678 = false;

#line 2495
            }

#line 2495
            if(_S678)
            {

#line 2495
                float3 _S703 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2495
                texCoatRoughMul_0 = _S703.y;

#line 2495
            }
            else
            {

#line 2495
                texCoatRoughMul_0 = 1.0f;

#line 2495
            }

            if(layeredBsdfCompiled_0)
            {

#line 2497
                _S679 = texSheenCol_0 > 0U;

#line 2497
            }
            else
            {

#line 2497
                _S679 = false;

#line 2497
            }

#line 2497
            if(_S679)
            {

#line 2497
                float3 _S704 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2497
                texSheenColMul_0 = _S704;

#line 2497
            }
            else
            {

#line 2497
                texSheenColMul_0 = _S673;

#line 2497
            }

            if(layeredBsdfCompiled_0)
            {

#line 2499
                _S680 = texSheenRough_0 > 0U;

#line 2499
            }
            else
            {

#line 2499
                _S680 = false;

#line 2499
            }

#line 2499
            if(_S680)
            {

#line 2499
                float3 _S705 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2499
                texSheenRoughMul_0 = _S705.x;

#line 2499
            }
            else
            {

#line 2499
                texSheenRoughMul_0 = 1.0f;

#line 2499
            }

            if(transmissionCompiled_0)
            {

#line 2501
                _S681 = texTrans_0 > 0U;

#line 2501
            }
            else
            {

#line 2501
                _S681 = false;

#line 2501
            }

#line 2501
            if(_S681)
            {

#line 2501
                float3 _S706 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2501
                texTransMul_0 = _S706.x;

#line 2501
            }
            else
            {

#line 2501
                texTransMul_0 = 1.0f;

#line 2501
            }

            if(sssCompiled_0)
            {

#line 2503
                _S682 = texSss_0 > 0U;

#line 2503
            }
            else
            {

#line 2503
                _S682 = false;

#line 2503
            }

#line 2503
            if(_S682)
            {

#line 2503
                float3 _S707 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2503
                texSssMul_0 = _S707.x;

#line 2503
            }
            else
            {

#line 2503
                texSssMul_0 = 1.0f;

#line 2503
            }

            if(layeredBsdfCompiled_0)
            {

#line 2505
                _S683 = texIrid_0 > 0U;

#line 2505
            }
            else
            {

#line 2505
                _S683 = false;

#line 2505
            }

#line 2505
            if(_S683)
            {

#line 2505
                float3 _S708 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2505
                texIridMul_0 = _S708.x;

#line 2505
            }
            else
            {

#line 2505
                texIridMul_0 = 1.0f;

#line 2505
            }

            if(layeredBsdfCompiled_0)
            {

#line 2507
                _S684 = texIridThick_0 > 0U;

#line 2507
            }
            else
            {

#line 2507
                _S684 = false;

#line 2507
            }

#line 2507
            if(_S684)
            {

#line 2507
                float3 _S709 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2507
                texIridThickVal_0 = _S709.y;

#line 2507
            }
            else
            {

#line 2507
                texIridThickVal_0 = 1.0f;

#line 2507
            }

            if(texOccl_0 > 0U)
            {

#line 2509
                float3 _S710 = sampleTexture_0(texOccl_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2509
                occlFactor_0 = mix(1.0f, _S710.x, occlStrength_0);

#line 2509
            }
            else
            {

#line 2509
                occlFactor_0 = 1.0f;

#line 2509
            }

            bool _S711 = texNm_1 > 0U;

#line 2511
            if(_S711)
            {

#line 2511
                useRwSss_0 = true;

#line 2511
            }
            else
            {

#line 2511
                if(layeredBsdfCompiled_0)
                {

#line 2511
                    useRwSss_0 = aniso_0 > 9.9999997473787516e-05f;

#line 2511
                }
                else
                {

#line 2511
                    useRwSss_0 = false;

#line 2511
                }

#line 2511
            }

#line 2511
            if(useRwSss_0)
            {

                float det_1 = _S693 - _S695 * _S694;

#line 2514
                float3 _S712 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S692)  - e2_1 * float3(_S694) ) / _S712;
                float3 dPdv_1 = (e2_1 * float3(_S691)  - e1_1 * float3(_S695) ) / _S712;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2518
                    _S685 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2518
                }
                else
                {

#line 2518
                    _S685 = false;

#line 2518
                }

#line 2518
                if(_S685)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S711)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2526
                            n_21 = - bt_2;

#line 2526
                        }
                        else
                        {

#line 2526
                            n_21 = bt_2;

#line 2526
                        }

#line 2526
                        float3 _S713 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_54);

                        float3 nt_1 = _S713 * float3(2.0f)  - float3(1.0f) ;
                        uint _S714 = mi_3 + 14U;

#line 2529
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_54->materials_0[_S714]))  * tg_3 + float3((nt_1.y * kernelContext_54->materials_0[_S714]))  * n_21 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 2530
                            uvTg_0 = ns_4;

#line 2530
                        }
                        else
                        {

#line 2530
                            uvTg_0 = - ns_4;

#line 2530
                        }

#line 2530
                        n_21 = uvTg_0;

#line 2523
                    }
                    else
                    {

#line 2523
                        n_21 = n_20;

#line 2523
                    }

#line 2523
                    hasUvTg_0 = true;

#line 2523
                    uvTg_0 = tg_3;

#line 2518
                }
                else
                {

#line 2518
                    n_21 = n_20;

#line 2518
                    hasUvTg_0 = false;

#line 2518
                    uvTg_0 = _S565;

#line 2518
                }

#line 2511
            }
            else
            {

#line 2511
                n_21 = n_20;

#line 2511
                hasUvTg_0 = false;

#line 2511
                uvTg_0 = _S565;

#line 2511
            }

#line 2465
        }
        else
        {

#line 2465
            n_21 = n_20;

#line 2465
            texEmission_0 = _S673;

#line 2465
            texRM_0 = _S672;

#line 2465
            texTransMul_0 = 1.0f;

#line 2465
            texSssMul_0 = 1.0f;

#line 2465
            hasUvTg_0 = false;

#line 2465
            uvTg_0 = _S565;

#line 2465
            anisoTexVal_0 = _S674;

#line 2465
            texCoatMul_0 = 1.0f;

#line 2465
            texCoatRoughMul_0 = 1.0f;

#line 2465
            texSheenColMul_0 = _S673;

#line 2465
            texSheenRoughMul_0 = 1.0f;

#line 2465
            texIridMul_0 = 1.0f;

#line 2465
            texIridThickVal_0 = 1.0f;

#line 2465
            occlFactor_0 = 1.0f;

#line 2465
            albedo_7 = albedo_5;

#line 2465
        }

#line 2537
        float woN_0 = dot(n_21, wo_2);

#line 2537
        float3 n_22;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2538
            n_22 = normalize(n_21 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2538
        }
        else
        {

#line 2538
            n_22 = n_21;

#line 2538
        }


        float3 _S715 = float3(kernelContext_54->materials_0[mi_3 + 3U], kernelContext_54->materials_0[mi_3 + 4U], kernelContext_54->materials_0[mi_3 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2543
            uint _S716 = emitMask_0(_S615, kernelContext_54);

#line 2543
            uint _S717 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_54);

#line 2543
            _S676 = (_S716 & _S717) == 0U;

#line 2543
        }
        else
        {

#line 2543
            _S676 = false;

#line 2543
        }

#line 2543
        float3 le_1;

#line 2543
        if(_S676)
        {

#line 2543
            le_1 = _S565;

#line 2543
        }
        else
        {

#line 2543
            le_1 = _S715;

#line 2543
        }

#line 2543
        float3 _S718 = float3(0.0f) ;

#line 2543
        float dispersion_1;

#line 2543
        uint objMat_4;

        if(any(le_1 > _S718))
        {

            uint eb_0 = kernelContext_54->instances_0[_S616] & 16777215U;

            bool _S719 = eb_0 != 0U;

#line 2550
            if(_S719)
            {
                uint triIdx_1 = eb_0 - 1U + _S619;
                uint e_3 = triIdx_1 * 16U;

                float _S720 = max(abs(_S631), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S720, kernelContext_54->emitters_0[e_3 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2559
                        if(st_2->restir_1)
                        {

#line 2559
                            _S677 = _S654;

#line 2559
                        }
                        else
                        {

#line 2559
                            _S677 = false;

#line 2559
                        }

#line 2559
                        _S677 = !_S677;

#line 2559
                    }
                    else
                    {

#line 2559
                        _S677 = false;

#line 2559
                    }

#line 2559
                    if(_S677)
                    {

#line 2559
                        _S678 = kernelContext_54->params_0[int(111)] > 0U;

#line 2559
                    }
                    else
                    {

#line 2559
                        _S678 = false;

#line 2559
                    }

#line 2559
                    if(_S678)
                    {
                        if(_S720 > 9.9999997473787516e-06f)
                        {

#line 2561
                            _S679 = spHit_0 > 0.0f;

#line 2561
                        }
                        else
                        {

#line 2561
                            _S679 = false;

#line 2561
                        }

#line 2561
                        if(_S679)
                        {

#line 2561
                            float _S721 = lightTreePdf_0(triIdx_1, org_10, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_54);


                            float pl_4 = st_2->prevPTree_0 * _S721 * _S632 * _S632 / (max(kernelContext_54->emitters_0[e_3 + 12U], 1.00000000317107685e-30f) * _S720);
                            float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_4 * pl_4;
                            if(den_1 > 0.0f)
                            {

#line 2566
                                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 2566
                            }
                            else
                            {

#line 2566
                                wB_0 = 1.0f;

#line 2566
                            }

#line 2561
                        }
                        else
                        {

#line 2561
                            wB_0 = 1.0f;

#line 2561
                        }

#line 2559
                    }
                    else
                    {

#line 2571
                        if(st_2->restir_1)
                        {

#line 2571
                            _S679 = _S654;

#line 2571
                        }
                        else
                        {

#line 2571
                            _S679 = false;

#line 2571
                        }

#line 2571
                        if(_S679)
                        {

#line 2571
                            wB_0 = 1.0f;

#line 2571
                        }
                        else
                        {

#line 2571
                            wB_0 = 1.0f - envPickP_0;

#line 2571
                        }

#line 2571
                        float pl_5 = wB_0 * kernelContext_54->emitters_0[e_3 + 13U] * _S632 * _S632 / (kernelContext_54->emitters_0[e_3 + 12U] * _S720);

#line 2571
                        wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_5 * pl_5);

#line 2559
                    }

#line 2557
                }
                else
                {

#line 2557
                    wB_0 = 1.0f;

#line 2557
                }

#line 2547
                float _S722 = wB_0;

#line 2547
                wB_0 = spHit_0;

#line 2547
                dispersion_1 = _S722;


            }
            else
            {

#line 2550
                wB_0 = 1.0f;

#line 2550
                dispersion_1 = 1.0f;

#line 2550
            }

#line 2576
            float3 le_2 = le_1 * float3(wB_0) ;

            if(depth_4 >= 1U)
            {

#line 2578
                _S677 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

#line 2578
            }
            else
            {

#line 2578
                _S677 = false;

#line 2578
            }

#line 2578
            if(_S677)
            {

#line 2578
                _S678 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2578
            }
            else
            {

#line 2578
                _S678 = false;

#line 2578
            }

#line 2578
            if(_S678)
            {
                uint writeHalf_2 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2580
                float _S723 = pf_0(115U, kernelContext_54);
                guideRecord_0(guideGrid_1, writeHalf_2, org_10, dir_12, _S723, lum_0(le_2));

#line 2578
            }

#line 2584
            float3 emitContrib_0 = thr_1 * le_2 * float3(dispersion_1) ;

#line 2584
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, emitContrib_0, kernelContext_54);

            if(alive_0)
            {
                if(_S719)
                {

#line 2588
                    objMat_4 = emitterLightGroup_0(kernelContext_54->emitters_0[(eb_0 - 1U + _S619) * 16U + 15U]);

#line 2588
                }
                else
                {

#line 2588
                    objMat_4 = 0U;

#line 2588
                }

#line 2588
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_54);

#line 2586
            }

#line 2591
            if(_S654)
            {

#line 2591
                _S679 = st_2->gi_0;

#line 2591
            }
            else
            {

#line 2591
                _S679 = false;

#line 2591
            }

#line 2591
            if(_S679)
            {


                uint _S724 = restirScratch_0(pixel_10) + 18U;

#line 2595
                objMat_4 = 0U;
                for(;;)
                {

#line 2596
                    if(objMat_4 < 3U)
                    {
                    }
                    else
                    {

#line 2596
                        break;
                    }

#line 2597
                    float device* _S725 = kernelContext_54->restir_0+(_S724 + objMat_4);

#line 2597
                    *_S725 = *_S725 + emitContrib_0[objMat_4];

#line 2596
                    objMat_4 = objMat_4 + 1U;

#line 2596
                }

#line 2591
            }

#line 2545
        }

#line 2600
        float metallic_4 = kernelContext_54->materials_0[mi_3 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_54->materials_0[mi_3 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2602
            wB_0 = clamp(kernelContext_54->materials_0[mi_3 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2602
        }
        else
        {

#line 2602
            wB_0 = 0.0f;

#line 2602
        }
        float ior_3 = kernelContext_54->materials_0[mi_3 + 9U];
        if(transmissionCompiled_0)
        {

#line 2604
            dispersion_1 = kernelContext_54->materials_0[mi_3 + 21U];

#line 2604
        }
        else
        {

#line 2604
            dispersion_1 = 0.0f;

#line 2604
        }
        if(transmissionCompiled_0)
        {

#line 2605
            _S677 = dispersion_1 > 0.0f;

#line 2605
        }
        else
        {

#line 2605
            _S677 = false;

#line 2605
        }

#line 2605
        if(_S677)
        {

#line 2605
            _S678 = wB_0 > 0.0f;

#line 2605
        }
        else
        {

#line 2605
            _S678 = false;

#line 2605
        }

#line 2605
        float ior_4;

#line 2605
        float lambda_2;

#line 2605
        float3 thr_3;

#line 2605
        if(_S678)
        {

#line 2611
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_54->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_4 = thr_1 * spectralWeight_0(lambda_3);

#line 2616
                ior_4 = lambda_3;

#line 2616
                thr_3 = thr_4;

#line 2611
            }
            else
            {

#line 2611
                ior_4 = lambda_1;

#line 2611
                thr_3 = thr_1;

#line 2611
            }

#line 1999
            float _S726 = ior_4;

#line 1999
            ior_4 = dispersiveIor_0(ior_3, dispersion_1, ior_4);

#line 1999
            lambda_2 = _S726;

#line 2605
        }
        else
        {

#line 2605
            ior_4 = ior_3;

#line 2605
            lambda_2 = lambda_1;

#line 2605
            thr_3 = thr_1;

#line 2605
        }

#line 2622
        if(_S654)
        {

#line 2622
            _S679 = st_2->gi_0;

#line 2622
        }
        else
        {

#line 2622
            _S679 = false;

#line 2622
        }

#line 2622
        if(_S679)
        {

#line 2622
            _S680 = wB_0 > 0.0f;

#line 2622
        }
        else
        {

#line 2622
            _S680 = false;

#line 2622
        }

#line 2622
        if(_S680)
        {

#line 2623
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2622
        }

        float _S727 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2624
        float eta_3;
        if(outside_1)
        {

#line 2625
            eta_3 = ior_4;

#line 2625
        }
        else
        {

#line 2625
            eta_3 = 1.0f / ior_4;

#line 2625
        }

#line 2625
        float sss_0;

        if(sssCompiled_0)
        {

#line 2627
            sss_0 = clamp(kernelContext_54->materials_0[mi_3 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2627
        }
        else
        {

#line 2627
            sss_0 = 0.0f;

#line 2627
        }

#line 2627
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 2628
            sssRad_1 = float3(kernelContext_54->materials_0[mi_3 + 25U], kernelContext_54->materials_0[mi_3 + 26U], kernelContext_54->materials_0[mi_3 + 27U]);

#line 2628
        }
        else
        {

#line 2628
            sssRad_1 = _S565;

#line 2628
        }
        float _S728 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));
        if(sssCompiled_0)
        {

#line 2630
            _S681 = outside_1;

#line 2630
        }
        else
        {

#line 2630
            _S681 = false;

#line 2630
        }

#line 2630
        if(_S681)
        {

#line 2630
            _S682 = sss_0 > 0.0010000000474974513f;

#line 2630
        }
        else
        {

#line 2630
            _S682 = false;

#line 2630
        }

#line 2630
        if(_S682)
        {

#line 2630
            _S683 = _S728 > 9.9999997473787516e-06f;

#line 2630
        }
        else
        {

#line 2630
            _S683 = false;

#line 2630
        }

#line 2630
        if(_S683)
        {

#line 2630
            _S684 = metallic_4 < 0.99900001287460327f;

#line 2630
        }
        else
        {

#line 2630
            _S684 = false;

#line 2630
        }

#line 2630
        if(_S684)
        {

#line 2630
            useRwSss_0 = wB_0 < 0.99900001287460327f;

#line 2630
        }
        else
        {

#line 2630
            useRwSss_0 = false;

#line 2630
        }

#line 2630
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2631
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2631
        }
        else
        {

#line 2631
            sssEff_0 = 0.0f;

#line 2631
        }

        thread float3 T_2;

#line 2633
        thread float3 B_2;


        if(layeredBsdfCompiled_0)
        {

#line 2636
            _S685 = aniso_0 > 9.9999997473787516e-05f;

#line 2636
        }
        else
        {

#line 2636
            _S685 = false;

#line 2636
        }

#line 2636
        float alphaX_1;

#line 2636
        float2 qLobe_0;

#line 2636
        if(_S685)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_22 * float3(dot(n_22, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S729 = normalize(tg_4);

#line 2643
                    T_2 = _S729;
                    B_2 = cross(n_22, _S729);

#line 2641
                }
                else
                {

#line 2648
                    basis_0(n_22, &T_2, &B_2);

#line 2641
                }

#line 2638
            }
            else
            {

#line 2653
                basis_0(n_22, &T_2, &B_2);

#line 2638
            }

#line 2655
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S730 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S731 = mapDir_1.x;

#line 2665
                    float _S732 = mapDir_1.y;

#line 2665
                    qLobe_0 = float2(cs_1 * _S731 - sn_0 * _S732, sn_0 * _S731 + cs_1 * _S732);

#line 2662
                }
                else
                {

#line 2662
                    qLobe_0 = _S730;

#line 2662
                }

#line 2662
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2658
            }
            else
            {

#line 2658
                qLobe_0 = _S730;

#line 2658
                alphaX_1 = aniso_0;

#line 2658
            }

#line 2669
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_22, tRot_0);

#line 2671
            alphaX_1 = max(mix(_S727, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2636
        }
        else
        {

#line 2677
            basis_0(n_22, &T_2, &B_2);

#line 2677
            alphaX_1 = _S727;

#line 2636
        }

#line 2679
        float _S733 = max(dot(wo_2, n_22), 9.9999997473787516e-05f);

#line 2679
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S733);
        float fSel_1 = fresnelDielectric_0(_S733, ior_4);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_4 = albedo_7;
        (&surf_3)->metallic_3 = metallic_4;
        (&surf_3)->alpha_5 = _S727;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S727;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_2 = ior_4;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S727 * _S727));

#line 2691
        bool _S734;
        if(kernelContext_54->params_0[int(29)] != 0U)
        {

#line 2692
            _S734 = wB_0 < 1.0f;

#line 2692
        }
        else
        {

#line 2692
            _S734 = false;

#line 2692
        }

#line 2692
        float _S735;
        if(_S734)
        {

#line 2693
            float _S736 = ggxAlbedo_0(_S733, alphaEff_0, kernelContext_54);

#line 2693
            _S735 = fSel_1 * _S736;

#line 2693
        }
        else
        {

#line 2693
            _S735 = fSel_1;

#line 2693
        }

#line 2692
        (&surf_3)->fSelEval_0 = _S735;

#line 2697
        (&surf_3)->tComp_0 = 1.0f;

#line 2697
        bool _S737;
        if(transmissionCompiled_0)
        {

#line 2698
            _S737 = kernelContext_54->params_0[int(29)] != 0U;

#line 2698
        }
        else
        {

#line 2698
            _S737 = false;

#line 2698
        }

#line 2698
        bool _S738;

#line 2698
        if(_S737)
        {

#line 2698
            _S738 = wB_0 > 0.0f;

#line 2698
        }
        else
        {

#line 2698
            _S738 = false;

#line 2698
        }

#line 2698
        bool _S739;

#line 2698
        if(_S738)
        {

#line 2698
            _S739 = rough_1 > 0.0f;

#line 2698
        }
        else
        {

#line 2698
            _S739 = false;

#line 2698
        }

#line 2698
        if(_S739)
        {

#line 2698
            float _S740 = dielectricAlbedo_0(_S733, rough_1, ior_4, outside_1, kernelContext_54);
            (&surf_3)->tComp_0 = 1.0f / max(_S740, 0.10000000149011612f);

#line 2698
        }

#line 2698
        bool _S741;

#line 2698
        bool _S742;

#line 2698
        bool _S743;

#line 2698
        float coatF_0;

#line 2698
        float aoIndirect_0;

#line 2698
        float metallic_5;

#line 2698
        float transmission_2;

#line 2698
        float fSel_2;

#line 2698
        float3 p_24;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2704
                coatF_0 = clamp(kernelContext_54->materials_0[mi_3 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2704
            }
            else
            {

#line 2704
                coatF_0 = 0.0f;

#line 2704
            }

#line 2704
            (&surf_3)->coat_0 = coatF_0;
            float coatR_0 = clamp(kernelContext_54->materials_0[mi_3 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S733, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_54->params_0[int(29)] != 0U)
            {

#line 2709
                _S741 = ((&surf_3)->coat_0) > 0.0f;

#line 2709
            }
            else
            {

#line 2709
                _S741 = false;

#line 2709
            }
            if(_S741)
            {

#line 2710
                float _S744 = ggxAlbedo_0(_S733, (&surf_3)->coatAlpha_0, kernelContext_54);

#line 2710
                aoIndirect_0 = (&surf_3)->coatP_0 * _S744;

#line 2710
            }
            else
            {

#line 2710
                aoIndirect_0 = (&surf_3)->coatP_0;

#line 2710
            }

#line 2709
            (&surf_3)->coatAtten_0 = aoIndirect_0;


            if(outside_1)
            {

#line 2712
                p_24 = float3(kernelContext_54->materials_0[mi_3 + 18U], kernelContext_54->materials_0[mi_3 + 19U], kernelContext_54->materials_0[mi_3 + 20U]) * texSheenColMul_0;

#line 2712
            }
            else
            {

#line 2712
                p_24 = _S565;

#line 2712
            }

#line 2712
            (&surf_3)->sheenColor_0 = p_24;
            float _S745 = max(p_24.x, max(p_24.y, p_24.z));
            float _S746 = max(kernelContext_54->materials_0[mi_3 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S746 * _S746;
            if(_S745 > 0.0f)
            {

#line 2716
                float _S747 = sheenAlbedo_0(_S733, _S746, kernelContext_54);

#line 2716
                metallic_5 = _S745 * _S747;

#line 2716
            }
            else
            {

#line 2716
                metallic_5 = 0.0f;

#line 2716
            }

#line 2716
            (&surf_3)->sheenP_0 = metallic_5;
            if(outside_1)
            {

#line 2717
                transmission_2 = clamp(kernelContext_54->materials_0[mi_3 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 2717
            }
            else
            {

#line 2717
                transmission_2 = 0.0f;

#line 2717
            }

#line 2717
            (&surf_3)->iridescence_0 = transmission_2;
            (&surf_3)->iridescenceIor_0 = max(kernelContext_54->materials_0[mi_3 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_54->materials_0[mi_3 + 44U], kernelContext_54->materials_0[mi_3 + 45U], texIridThickVal_0);
            if(transmission_2 > 0.0f)
            {

#line 2720
                _S742 = metallic_4 < 1.0f;

#line 2720
            }
            else
            {

#line 2720
                _S742 = false;

#line 2720
            }

#line 2720
            if(_S742)
            {

#line 2720
                _S743 = wB_0 < 1.0f;

#line 2720
            }
            else
            {

#line 2720
                _S743 = false;

#line 2720
            }

#line 2720
            if(_S743)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S733, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_7);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_54->params_0[int(29)] != 0U)
                {

#line 2726
                    float _S748 = ggxAlbedo_0(_S733, alphaEff_0, kernelContext_54);

#line 2726
                    fSel_2 = fSel_3 * _S748;

#line 2726
                }
                else
                {

#line 2726
                    fSel_2 = fSel_3;

#line 2726
                }

#line 2726
                (&surf_3)->fSelEval_0 = fSel_2;

#line 2726
                fSel_2 = fSel_3;

#line 2720
            }
            else
            {

#line 2720
                fSel_2 = fSel_1;

#line 2720
            }

#line 2720
            coatF_0 = coatF_1;

#line 2701
        }
        else
        {

#line 2731
            (&surf_3)->coat_0 = 0.0f;
            (&surf_3)->coatAlpha_0 = 1.0f;
            (&surf_3)->coatP_0 = 0.0f;
            (&surf_3)->coatAtten_0 = 0.0f;
            (&surf_3)->sheenColor_0 = _S565;
            (&surf_3)->sheenAlpha_0 = 1.0f;
            (&surf_3)->sheenP_0 = 0.0f;
            (&surf_3)->iridescence_0 = 0.0f;
            (&surf_3)->iridescenceIor_0 = 1.2999999523162842f;
            (&surf_3)->iridescenceThickness_0 = 0.0f;

#line 2740
            fSel_2 = fSel_1;

#line 2740
            coatF_0 = 0.039999999105930328f;

#line 2701
        }

#line 2745
        bool _S749 = depth_4 >= 1U;

#line 2745
        if(_S749)
        {

#line 2745
            aoIndirect_0 = occlFactor_0;

#line 2745
        }
        else
        {

#line 2745
            aoIndirect_0 = 1.0f;

#line 2745
        }

#line 2752
        if(sssCompiled_0)
        {

#line 2752
            _S741 = sssEff_0 > 0.0f;

#line 2752
        }
        else
        {

#line 2752
            _S741 = false;

#line 2752
        }

#line 2752
        float pSssBranch_0;

#line 2752
        float diffSurfaceShare_0;

#line 2752
        float neeSurfaceScale_0;

#line 2752
        float fSel_4;

#line 2752
        float3 n_23;

#line 2752
        float3 woL_8;

#line 2752
        float3 ng_2;

#line 2752
        float3 hit_2;

#line 2752
        float3 thr_5;

#line 2752
        float3 albedo_8;

#line 2752
        if(_S741)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_4) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S750 = Rng_next_0(&rng_6);

#line 2756
            if(_S750 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2758
                thread float3 ngExit_1;

#line 2758
                thread float3 nExit_1;

#line 2758
                thread float3 rwThr_1;

#line 2758
                bool _S751 = randomWalkSss_0(_S615, hit_1, envCol_0, albedo_7, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_54);
                if(!_S751)
                {

#line 2759
                    lambda_1 = lambda_2;

#line 2759
                    alive_0 = false;

#line 2759
                    thr_1 = thr_3;
                    break;
                }


                float3 _S752 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S753 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_6 = thr_3 * rwThr_1;

#line 2772
                (&surf_3)->albedo_4 = _S673;
                (&surf_3)->metallic_3 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S565;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2782
                metallic_5 = 0.0f;

#line 2782
                transmission_2 = 0.0f;

#line 2782
                p_24 = _S752;

#line 2782
                n_23 = nExit_1;

#line 2782
                woL_8 = _S753;

#line 2782
                pSssBranch_0 = 0.0f;

#line 2782
                diffSurfaceShare_0 = aoIndirect_0;

#line 2782
                neeSurfaceScale_0 = 1.0f;

#line 2782
                ng_2 = ngExit_1;

#line 2782
                hit_2 = pExit_1;

#line 2782
                fSel_4 = 0.0f;

#line 2782
                thr_5 = thr_6;

#line 2782
                albedo_8 = _S673;

#line 2756
            }
            else
            {

#line 2787
                float _S754 = 1.0f - sssEff_0;
                float _S755 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2788
                metallic_5 = metallic_4;

#line 2788
                transmission_2 = wB_0;

#line 2788
                p_24 = p_23;

#line 2788
                n_23 = n_22;

#line 2788
                woL_8 = woL_7;

#line 2788
                pSssBranch_0 = pSssBranch_1;

#line 2788
                diffSurfaceShare_0 = _S754;

#line 2788
                neeSurfaceScale_0 = _S755;

#line 2788
                ng_2 = envCol_0;

#line 2788
                hit_2 = hit_1;

#line 2788
                fSel_4 = fSel_2;

#line 2788
                thr_5 = thr_3;

#line 2788
                albedo_8 = albedo_7;

#line 2756
            }

#line 2752
        }
        else
        {

#line 2752
            metallic_5 = metallic_4;

#line 2752
            transmission_2 = wB_0;

#line 2752
            p_24 = p_23;

#line 2752
            n_23 = n_22;

#line 2752
            woL_8 = woL_7;

#line 2752
            pSssBranch_0 = 0.0f;

#line 2752
            diffSurfaceShare_0 = aoIndirect_0;

#line 2752
            neeSurfaceScale_0 = 1.0f;

#line 2752
            ng_2 = envCol_0;

#line 2752
            hit_2 = hit_1;

#line 2752
            fSel_4 = fSel_2;

#line 2752
            thr_5 = thr_3;

#line 2752
            albedo_8 = albedo_7;

#line 2752
        }

#line 2794
        if(nrcCompiled_0)
        {

#line 2794
            _S742 = kernelContext_54->params_0[int(44)] != 0U;

#line 2794
        }
        else
        {

#line 2794
            _S742 = false;

#line 2794
        }

#line 2794
        if(_S742)
        {

#line 2794
            _S743 = _S654;

#line 2794
        }
        else
        {

#line 2794
            _S743 = false;

#line 2794
        }

#line 2794
        bool _S756;

#line 2794
        if(_S743)
        {

#line 2794
            _S756 = cls_5 == 0U;

#line 2794
        }
        else
        {

#line 2794
            _S756 = false;

#line 2794
        }

#line 2794
        bool _S757;

#line 2794
        if(_S756)
        {

#line 2794
            _S757 = !st_2->gi_0;

#line 2794
        }
        else
        {

#line 2794
            _S757 = false;

#line 2794
        }

#line 2794
        bool _S758;

#line 2794
        if(_S757)
        {

#line 2794
            bool _S759 = nrcFallback_0(pixel_10, kernelContext_54);

#line 2794
            _S758 = !_S759;

#line 2794
        }
        else
        {

#line 2794
            _S758 = false;

#line 2794
        }

#line 2794
        bool _S760;
        if(_S758)
        {

#line 2795
            _S760 = metallic_5 == 0.0f;

#line 2795
        }
        else
        {

#line 2795
            _S760 = false;

#line 2795
        }

#line 2795
        bool _S761;

#line 2795
        if(_S760)
        {

#line 2795
            _S761 = transmission_2 == 0.0f;

#line 2795
        }
        else
        {

#line 2795
            _S761 = false;

#line 2795
        }

#line 2795
        bool _S762;

#line 2795
        if(_S761)
        {

#line 2795
            _S762 = ((&surf_3)->coat_0) == 0.0f;

#line 2795
        }
        else
        {

#line 2795
            _S762 = false;

#line 2795
        }

#line 2795
        bool _S763;

#line 2795
        if(_S762)
        {

#line 2795
            _S763 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2795
        }
        else
        {

#line 2795
            _S763 = false;

#line 2795
        }

#line 2795
        bool nrcCut_0;

#line 2795
        if(_S763)
        {

#line 2795
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2795
        }
        else
        {

#line 2795
            nrcCut_0 = false;

#line 2795
        }

#line 2795
        bool _S764;

#line 2801
        if(restirCompiled_0)
        {

#line 2801
            _S764 = _S617;

#line 2801
        }
        else
        {

#line 2801
            _S764 = false;

#line 2801
        }

#line 2801
        bool _S765;

#line 2801
        if(_S764)
        {

#line 2801
            _S765 = kernelContext_54->params_0[int(36)] != 0U;

#line 2801
        }
        else
        {

#line 2801
            _S765 = false;

#line 2801
        }

#line 2801
        bool _S766;

#line 2801
        bool _S767;

#line 2801
        bool _S768;

#line 2801
        bool suits_0;

#line 2801
        bool _S769;

#line 2801
        bool reDI_0;

#line 2801
        bool _S770;

#line 2801
        bool hasGuideCell_0;

#line 2801
        float camDepth_0;

#line 2801
        if(_S765)
        {
            uint objMat_5 = packObjMat_0(_S615 + 1U, kernelContext_54->instances_0[_S668] + 1U);

#line 2803
            float _S771 = pf_0(11U, kernelContext_54);

#line 2803
            float _S772 = pf_0(15U, kernelContext_54);

#line 2803
            float _S773 = pf_0(19U, kernelContext_54);
            float3 camOrg_0 = float3(_S771, _S772, _S773);

#line 2804
            float _S774 = pf_0(10U, kernelContext_54);

#line 2804
            float _S775 = pf_0(14U, kernelContext_54);

#line 2804
            float _S776 = pf_0(18U, kernelContext_54);

            float _S777 = max(dot(p_24 - camOrg_0, - float3(_S774, _S775, _S776)), 0.0f);

#line 2806
            float _S778 = pf_0(3U, kernelContext_54);
            if(_S778 == 0.0f)
            {

#line 2807
                _S766 = transmission_2 == 0.0f;

#line 2807
            }
            else
            {

#line 2807
                _S766 = false;

#line 2807
            }

#line 2807
            if(_S766)
            {

#line 2807
                _S767 = sssEff_0 <= 0.0099999997764825821f;

#line 2807
            }
            else
            {

#line 2807
                _S767 = false;

#line 2807
            }

#line 2807
            if(_S767)
            {

#line 2807
                _S768 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 2807
            }
            else
            {

#line 2807
                _S768 = false;

#line 2807
            }
            if(_S768)
            {

#line 2808
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2808
                    suits_0 = true;

#line 2808
                }
                else
                {

#line 2808
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2808
                }

#line 2808
            }
            else
            {

#line 2808
                suits_0 = false;

#line 2808
            }
            if(suits_0)
            {

#line 2809
                _S769 = (kernelContext_54->params_0[int(36)] & 1U) != 0U;

#line 2809
            }
            else
            {

#line 2809
                _S769 = false;

#line 2809
            }

#line 2809
            if(_S769)
            {

#line 2809
                reDI_0 = emitterCount_1 > 0U;

#line 2809
            }
            else
            {

#line 2809
                reDI_0 = false;

#line 2809
            }

            if(suits_0)
            {

#line 2811
                _S770 = (kernelContext_54->params_0[int(36)] & 2U) != 0U;

#line 2811
            }
            else
            {

#line 2811
                _S770 = false;

#line 2811
            }

#line 2811
            if(_S770)
            {

#line 2811
                hasGuideCell_0 = !alive_0;

#line 2811
            }
            else
            {

#line 2811
                hasGuideCell_0 = false;

#line 2811
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = hasGuideCell_0;
            if(suits_0)
            {

#line 2814
                restirGbuffer_0(pixel_10, p_24, n_23, _S777, (&surf_3)->alpha_5, objMat_5, kernelContext_54);


                if(hasGuideCell_0)
                {

#line 2817
                    thread Surface_0 _S779 = surf_3;

#line 2817
                    restirGIPrepare_0(pixel_10, objMat_5, p_24, n_23, _S777, &_S779, T_2, B_2, woL_8, &rng_6, kernelContext_54);

#line 2817
                }

#line 2814
            }
            else
            {

#line 2814
                restirClear_0(pixel_10, kernelContext_54);

#line 2814
            }

#line 2814
            objMat_4 = objMat_5;

#line 2814
            camDepth_0 = _S777;

#line 2801
        }
        else
        {

#line 2801
            reDI_0 = false;

#line 2801
            objMat_4 = 0U;

#line 2801
            camDepth_0 = 0.0f;

#line 2801
        }

#line 2824
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_54->params_0[int(43)] * 1759714724U);

#line 2824
        uint _S780 = recvMask_0(_S615, kernelContext_54);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_54->params_0[int(114)] & 1U) != 0U)
        {

#line 2831
            if(sssCompiled_0)
            {

#line 2831
                _S766 = pSssBranch_0 > 0.0f;

#line 2831
            }
            else
            {

#line 2831
                _S766 = false;

#line 2831
            }

#line 2831
            _S766 = !_S766;

#line 2831
        }
        else
        {

#line 2831
            _S766 = false;

#line 2831
        }
        if(_S766)
        {

#line 2832
            _S767 = metallic_5 < 0.80000001192092896f;

#line 2832
        }
        else
        {

#line 2832
            _S767 = false;

#line 2832
        }
        if(_S767)
        {

#line 2833
            _S768 = transmission_2 < 0.5f;

#line 2833
        }
        else
        {

#line 2833
            _S768 = false;

#line 2833
        }
        if(_S768)
        {

#line 2834
            suits_0 = rough_1 > 0.25f;

#line 2834
        }
        else
        {

#line 2834
            suits_0 = false;

#line 2834
        }
        if(suits_0)
        {

#line 2835
            _S769 = ((&surf_3)->coat_0) == 0.0f;

#line 2835
        }
        else
        {

#line 2835
            _S769 = false;

#line 2835
        }
        if(_S769)
        {

#line 2836
            _S770 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2836
        }
        else
        {

#line 2836
            _S770 = false;

#line 2836
        }

#line 2830
        if(_S770)
        {

#line 2838
            uint readHalf_1 = (kernelContext_54->params_0[int(114)] >> 1U) & 1U;

#line 2838
            float _S781 = pf_0(115U, kernelContext_54);
            bool _S782 = guideLookup_0(guideGrid_1, readHalf_1, p_24, _S781, &gCellBase_0, &gTotalW_0);

#line 2839
            hasGuideCell_0 = _S782;

#line 2830
        }
        else
        {

#line 2830
            hasGuideCell_0 = false;

#line 2830
        }

#line 2830
        bool _S783;

#line 2842
        if(!alive_0)
        {

#line 2842
            _S783 = !reDI_0;

#line 2842
        }
        else
        {

#line 2842
            _S783 = false;

#line 2842
        }

#line 2842
        bool _S784;

#line 2842
        bool guidedUsed_0;

#line 2842
        bool refracted_0;

#line 2842
        bool _S785;

#line 2842
        bool ok_0;

#line 2842
        bool ok_1;

#line 2842
        bool refracted_1;

#line 2842
        bool haveShadow_0;

#line 2842
        bool _S786;

#line 2842
        float qFinal_0;

#line 2842
        float us_0;

#line 2842
        float g1_0;

#line 2842
        float pTree_1;

#line 2842
        float pEnvCat_1;

#line 2842
        float3 wiL_7;

#line 2842
        float3 w_15;

#line 2842
        float3 wiL_8;

#line 2842
        float3 w_16;

#line 2842
        float3 sTr_1;

#line 2842
        uint lobeCls_0;

#line 2842
        uint lobeCls_1;

#line 2842
        uint cls_6;

#line 2842
        if(_S783)
        {


            uint treeNodes_1 = kernelContext_54->params_0[int(111)];
            uint distantCount_1 = kernelContext_54->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_23);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 2850
                _S784 = transmission_2 > 0.0f;

#line 2850
            }
            else
            {

#line 2850
                _S784 = false;

#line 2850
            }

#line 2850
            if(_S784)
            {

#line 2850
                guidedUsed_0 = metallic_5 < 1.0f;

#line 2850
            }
            else
            {

#line 2850
                guidedUsed_0 = false;

#line 2850
            }

#line 2850
            if(guidedUsed_0)
            {

#line 2850
                refracted_0 = _S727 >= 0.0020000000949949026f;

#line 2850
            }
            else
            {

#line 2850
                refracted_0 = false;

#line 2850
            }
            uint treeBase_4 = 2U * emitterCount_1;

            if(treeNodes_1 > 0U)
            {

#line 2853
                float _S787 = lightTreeImportance_0(treeBase_4, 0U, p_24, nTree_0, refracted_0, kernelContext_54);

#line 2853
                qFinal_0 = _S787;

#line 2853
            }
            else
            {

#line 2853
                qFinal_0 = 0.0f;

#line 2853
            }

            if(distantCount_1 > 0U)
            {

#line 2855
                lobeCls_0 = 0U;

#line 2855
                us_0 = 0.0f;

                for(;;)
                {

#line 2857
                    if(lobeCls_0 < _S570)
                    {
                    }
                    else
                    {

#line 2857
                        break;
                    }
                    uint o_14 = lobeCls_0 * 20U;
                    if(kernelContext_54->lights_0[o_14] != 1U)
                    {

#line 2860
                        _S785 = true;

#line 2860
                    }
                    else
                    {

#line 2860
                        _S785 = (kernelContext_54->lights_0[o_14 + 14U] & _S780) == 0U;

#line 2860
                    }

#line 2860
                    if(_S785)
                    {

#line 2861
                        lobeCls_0 = lobeCls_0 + 1U;

#line 2857
                        continue;
                    }



                    float3 col_2 = float3((as_type<float>((kernelContext_54->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_14 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 7U])))));
                    if(refracted_0)
                    {

#line 2864
                        g1_0 = max(abs(dot(n_23, dWi_0)), 0.10000000149011612f);

#line 2864
                    }
                    else
                    {

#line 2864
                        g1_0 = max(dot(n_23, dWi_0), 0.0f);

#line 2864
                    }

#line 2864
                    us_0 = us_0 + lum_0(col_2) * g1_0;

#line 2857
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2857
                }

#line 2855
            }
            else
            {

#line 2855
                us_0 = 0.0f;

#line 2855
            }

#line 2868
            if(hasEnv_0)
            {

#line 2868
                float _S788 = pf_0(112U, kernelContext_54);

#line 2868
                g1_0 = max(_S788, 9.9999997473787516e-05f);

#line 2868
            }
            else
            {

#line 2868
                g1_0 = 0.0f;

#line 2868
            }

            float wSum_1 = qFinal_0 + us_0 + g1_0;



            bool _S789 = wSum_1 > 0.0f;

#line 2874
            float pDistant_1;

#line 2874
            if(_S789)
            {
                float pTree_2 = qFinal_0 / wSum_1;
                float pDistant_2 = us_0 / wSum_1;
                float pEnvCat_2 = g1_0 / wSum_1;

                bool _S790 = qFinal_0 > 0.0f;

#line 2880
                if(_S790)
                {

#line 2880
                    lobeCls_0 = 1U;

#line 2880
                }
                else
                {

#line 2880
                    lobeCls_0 = 0U;

#line 2880
                }

#line 2880
                bool _S791 = us_0 > 0.0f;

#line 2880
                if(_S791)
                {

#line 2880
                    lobeCls_1 = 1U;

#line 2880
                }
                else
                {

#line 2880
                    lobeCls_1 = 0U;

#line 2880
                }

#line 2880
                uint _S792 = lobeCls_0 + lobeCls_1;

#line 2880
                bool _S793 = g1_0 > 0.0f;

#line 2880
                if(_S793)
                {

#line 2880
                    cls_6 = 1U;

#line 2880
                }
                else
                {

#line 2880
                    cls_6 = 0U;

#line 2880
                }

#line 2880
                uint nActive_1 = _S792 + cls_6;
                if(nActive_1 > 1U)
                {

                    float freeMass_1 = 1.0f - 0.15000000596046448f * float(nActive_1);
                    if(_S790)
                    {

#line 2885
                        pTree_1 = 0.15000000596046448f + freeMass_1 * pTree_2;

#line 2885
                    }
                    else
                    {

#line 2885
                        pTree_1 = 0.0f;

#line 2885
                    }
                    if(_S791)
                    {

#line 2886
                        pEnvCat_1 = 0.15000000596046448f + freeMass_1 * pDistant_2;

#line 2886
                    }
                    else
                    {

#line 2886
                        pEnvCat_1 = 0.0f;

#line 2886
                    }
                    if(_S793)
                    {

#line 2887
                        pDistant_1 = 0.15000000596046448f + freeMass_1 * pEnvCat_2;

#line 2887
                    }
                    else
                    {

#line 2887
                        pDistant_1 = 0.0f;

#line 2887
                    }

#line 2886
                    float _S794 = pEnvCat_1;

#line 2886
                    pEnvCat_1 = pDistant_1;

#line 2886
                    pDistant_1 = _S794;

#line 2881
                }
                else
                {

#line 2881
                    pTree_1 = pTree_2;

#line 2881
                    pEnvCat_1 = pEnvCat_2;

#line 2881
                    pDistant_1 = pDistant_2;

#line 2881
                }

#line 2874
            }
            else
            {

#line 2874
                pTree_1 = 0.0f;

#line 2874
                pEnvCat_1 = 0.0f;

#line 2874
                pDistant_1 = 0.0f;

#line 2874
            }

#line 2890
            st_2->prevN_0 = packedN_0;
            st_2->prevPTree_0 = pTree_1;
            st_2->prevPEnv_0 = pEnvCat_1;
            st_2->prevTransmissive_0 = refracted_0;

            if(_S789)
            {
                float chooseCat_1 = Rng_next_0(&rng_6);

#line 2897
                float dist_7;

#line 2897
                float wl_1;

#line 2897
                float sTMax_0;

#line 2897
                uint sCls_0;

#line 2905
                if(chooseCat_1 < pTree_1)
                {
                    float ue_1 = Rng_next_0(&rng_6);
                    thread uint taggedId_2 = 0U;
                    thread float leafPdf_1 = 0.0f;

#line 2909
                    bool _S795 = lightTreeSample_0(treeBase_4, p_24, nTree_0, refracted_0, ue_1, &taggedId_2, &leafPdf_1, kernelContext_54);
                    if(_S795)
                    {

#line 2910
                        _S785 = leafPdf_1 > 0.0f;

#line 2910
                    }
                    else
                    {

#line 2910
                        _S785 = false;

#line 2910
                    }

#line 2910
                    if(_S785)
                    {
                        float selPdf_1 = pTree_1 * leafPdf_1;
                        if((taggedId_2 & 2147483648U) != 0U)
                        {


                            uint o_15 = (taggedId_2 & 2147483647U) * 20U;
                            if((kernelContext_54->lights_0[o_15 + 14U] & _S780) != 0U)
                            {
                                float3 col_3 = float3((as_type<float>((kernelContext_54->lights_0[o_15 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_15 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_54->lights_0[o_15 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 7U]))));
                                float lRadius_1 = (as_type<float>((kernelContext_54->lights_0[o_15 + 16U])));
                                float3 toL_3 = vec_0 - p_24;
                                float _S796 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                                float dist_8 = sqrt(_S796);
                                float3 wi_11 = toL_3 / float3(dist_8) ;
                                if(lRadius_1 > 9.9999997473787516e-06f)
                                {

#line 2927
                                    ok_0 = dist_8 > lRadius_1;

#line 2927
                                }
                                else
                                {

#line 2927
                                    ok_0 = false;

#line 2927
                                }

#line 2927
                                if(ok_0)
                                {
                                    float _S797 = Rng_next_0(&rng_6);

#line 2929
                                    float r_11 = lRadius_1 * sqrt(_S797);
                                    float _S798 = Rng_next_0(&rng_6);

#line 2930
                                    float phi_9 = 6.2831854820251465f * _S798;
                                    thread float3 lt_1;

#line 2931
                                    thread float3 lb_1;
                                    basis_0(wi_11, &lt_1, &lb_1);

                                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_9))  + lb_1 * float3(sin(phi_9)) ) * float3(r_11)  - p_24;

                                    float dist_9 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2936
                                    wiL_7 = toS_0 / float3(dist_9) ;

#line 2936
                                    dist_7 = dist_9;

#line 2927
                                }
                                else
                                {

#line 2927
                                    wiL_7 = wi_11;

#line 2927
                                    dist_7 = dist_8;

#line 2927
                                }

#line 2939
                                float3 li_0 = col_3 / float3((_S796 * selPdf_1)) ;
                                uint _S799 = o_15 + 15U;

#line 2940
                                if(kernelContext_54->lights_0[_S799] != 0U)
                                {

#line 2940
                                    float _S800 = iesFactor_0(kernelContext_54->lights_0[_S799] - 1U, - wiL_7, kernelContext_54);

#line 2940
                                    w_15 = li_0 * float3(_S800) ;

#line 2940
                                }
                                else
                                {

#line 2940
                                    w_15 = li_0;

#line 2940
                                }

                                if(kernelContext_54->lights_0[o_15] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_54->lights_0[o_15 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_54->lights_0[o_15 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_15 + 12U]))));

#line 2945
                                    wiL_8 = w_15 * float3((att_0 * att_0)) ;

#line 2942
                                }
                                else
                                {

#line 2942
                                    wiL_8 = w_15;

#line 2942
                                }

#line 2948
                                float c_16 = dot(n_23, wiL_7);

#line 2948
                                float3 sContrib_0;
                                if(c_16 > 0.0f)
                                {
                                    float3 _S801 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_16);

#line 2951
                                    thread Surface_0 _S802 = surf_3;

#line 2951
                                    Lobes_0 _S803 = evalLobes_0(&_S802, woL_8, _S801, kernelContext_54);

#line 2951
                                    thread Lobes_0 l_4 = _S803;
                                    float3 _S804 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2952
                                    (&l_4)->diffuse_0 = _S804;
                                    float3 contrib_1 = thr_5 * (_S804 + (&l_4)->specular_1) * wiL_8 * float3(neeSurfaceScale_0) ;
                                    bool _S805 = any(contrib_1 > _S718);

#line 2954
                                    if(_S805)
                                    {



                                        float _S806 = dist_7 - 0.0010000000474974513f;

#line 2959
                                        sTr_1 = wiL_7;

#line 2959
                                        sTMax_0 = _S806;

#line 2959
                                        w_16 = contrib_1;

#line 2954
                                    }
                                    else
                                    {

#line 2954
                                        sTr_1 = _S565;

#line 2954
                                        sTMax_0 = 0.0f;

#line 2954
                                        w_16 = _S565;

#line 2954
                                    }

#line 2902
                                    float3 _S807 = w_16;

#line 2902
                                    ok_1 = _S805;

#line 2902
                                    w_16 = p_24;

#line 2902
                                    sContrib_0 = _S807;

#line 2902
                                    sCls_0 = cls_5;

#line 2949
                                }
                                else
                                {

#line 2963
                                    if(refracted_0)
                                    {

#line 2963
                                        ok_1 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2963
                                    }
                                    else
                                    {

#line 2963
                                        ok_1 = false;

#line 2963
                                    }

#line 2963
                                    if(ok_1)
                                    {
                                        float3 _S808 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_16);

#line 2965
                                        thread Surface_0 _S809 = surf_3;

#line 2965
                                        float3 _S810 = evalTransmissive_0(&_S809, woL_8, _S808);
                                        float3 ct_0 = thr_5 * _S810 * wiL_8 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S718))
                                        {

                                            float3 _S811 = offsetRayT_0(hit_2, - ng_2, _S632);

                                            float _S812 = dist_7 - 0.0010000000474974513f;

                                            if(_S617)
                                            {

#line 2974
                                                lobeCls_0 = 2U;

#line 2974
                                            }
                                            else
                                            {

#line 2974
                                                lobeCls_0 = cls_5;

#line 2974
                                            }

#line 2974
                                            haveShadow_0 = true;

#line 2974
                                            w_16 = _S811;

#line 2974
                                            sTr_1 = wiL_7;

#line 2974
                                            sTMax_0 = _S812;

#line 2974
                                            sContrib_0 = ct_0;

#line 2974
                                            sCls_0 = lobeCls_0;

#line 2967
                                        }
                                        else
                                        {

#line 2967
                                            haveShadow_0 = false;

#line 2967
                                            w_16 = p_24;

#line 2967
                                            sTr_1 = _S565;

#line 2967
                                            sTMax_0 = 0.0f;

#line 2967
                                            sContrib_0 = _S565;

#line 2967
                                            sCls_0 = cls_5;

#line 2967
                                        }

#line 2963
                                    }
                                    else
                                    {

#line 2963
                                        haveShadow_0 = false;

#line 2963
                                        w_16 = p_24;

#line 2963
                                        sTr_1 = _S565;

#line 2963
                                        sTMax_0 = 0.0f;

#line 2963
                                        sContrib_0 = _S565;

#line 2963
                                        sCls_0 = cls_5;

#line 2963
                                    }

#line 2963
                                    ok_1 = haveShadow_0;

#line 2949
                                }

#line 2949
                                w_15 = w_16;

#line 2949
                                wiL_8 = sTr_1;

#line 2949
                                w_16 = sContrib_0;

#line 2918
                            }
                            else
                            {

#line 2918
                                ok_1 = false;

#line 2918
                                w_15 = p_24;

#line 2918
                                wiL_8 = _S565;

#line 2918
                                sTMax_0 = 0.0f;

#line 2918
                                w_16 = _S565;

#line 2918
                                sCls_0 = cls_5;

#line 2918
                            }

#line 2913
                        }
                        else
                        {

#line 2982
                            uint e_4 = taggedId_2 * 16U;

                            if(depth_4 < 2U)
                            {

#line 2984
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2984
                            }
                            else
                            {

#line 2985
                                float _S813 = Rng_next_0(&rng_6);

#line 2985
                                float _S814 = Rng_next_0(&rng_6);

#line 2985
                                qLobe_0 = float2(_S813, _S814);

#line 2984
                            }

                            float su_2 = sqrt(qLobe_0.x);
                            float3 a_10 = float3(kernelContext_54->emitters_0[e_4], kernelContext_54->emitters_0[e_4 + 1U], kernelContext_54->emitters_0[e_4 + 2U]);
                            float3 b_5 = float3(kernelContext_54->emitters_0[e_4 + 3U], kernelContext_54->emitters_0[e_4 + 4U], kernelContext_54->emitters_0[e_4 + 5U]);
                            float3 cVert_0 = float3(kernelContext_54->emitters_0[e_4 + 6U], kernelContext_54->emitters_0[e_4 + 7U], kernelContext_54->emitters_0[e_4 + 8U]);
                            float _S815 = qLobe_0.y;

                            float3 toL_4 = a_10 * float3((1.0f - su_2))  + b_5 * float3((su_2 * (1.0f - _S815)))  + cVert_0 * float3((su_2 * _S815))  - p_24;
                            float d2_2 = dot(toL_4, toL_4);
                            float dist_10 = sqrt(max(d2_2, 9.999999960041972e-13f));
                            float3 wi_12 = toL_4 / float3(dist_10) ;
                            float cosi_5 = dot(n_23, wi_12);
                            float cosl_2 = abs(dot(normalize(cross(b_5 - a_10, cVert_0 - a_10)), - wi_12));
                            float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_54->emitters_0[e_4 + 15U]);
                            if(cosi_5 > 0.0f)
                            {

#line 2999
                                ok_0 = cosl_2 > 9.9999997473787516e-06f;

#line 2999
                            }
                            else
                            {

#line 2999
                                ok_0 = false;

#line 2999
                            }

#line 2999
                            if(ok_0)
                            {

#line 2999
                                ok_1 = sp_2 > 0.0f;

#line 2999
                            }
                            else
                            {

#line 2999
                                ok_1 = false;

#line 2999
                            }

#line 2999
                            if(ok_1)
                            {

#line 2999
                                refracted_1 = ((as_type<uint>((kernelContext_54->emitters_0[e_4 + 14U]))) & _S780) != 0U;

#line 2999
                            }
                            else
                            {

#line 2999
                                refracted_1 = false;

#line 2999
                            }

#line 2999
                            if(refracted_1)
                            {
                                float pl_6 = selPdf_1 * d2_2 / (max(kernelContext_54->emitters_0[e_4 + 12U], 1.00000000317107685e-30f) * cosl_2);
                                float3 wiL_9 = float3(dot(wi_12, T_2), dot(wi_12, B_2), cosi_5);

#line 3002
                                thread Surface_0 _S816 = surf_3;

#line 3002
                                float _S817 = reflectivePdf_0(&_S816, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 3006
                                    float _S818 = 0.5f * _S817;

#line 3006
                                    float _S819 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_12);

#line 3006
                                    dist_7 = _S818 + 0.5f * _S819;

#line 3005
                                }
                                else
                                {

#line 3005
                                    dist_7 = _S817;

#line 3005
                                }


                                if(nrcCut_0)
                                {

#line 3008
                                    wl_1 = 1.0f;

#line 3008
                                }
                                else
                                {

#line 3008
                                    float _S820 = pl_6 * pl_6;

#line 3008
                                    wl_1 = _S820 / max(_S820 + dist_7 * dist_7, 1.00000000317107685e-30f);

#line 3008
                                }
                                float3 leE_1 = float3(kernelContext_54->emitters_0[e_4 + 9U], kernelContext_54->emitters_0[e_4 + 10U], kernelContext_54->emitters_0[e_4 + 11U]) * float3(sp_2) ;

#line 3009
                                thread Surface_0 _S821 = surf_3;

#line 3009
                                Lobes_0 _S822 = evalLobes_0(&_S821, woL_8, wiL_9, kernelContext_54);
                                thread Lobes_0 l_5 = _S822;
                                float3 _S823 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3011
                                (&l_5)->diffuse_0 = _S823;
                                float3 contrib_2 = thr_5 * (_S823 + (&l_5)->specular_1) * leE_1 * float3((wl_1 * neeSurfaceScale_0 / max(pl_6, 1.00000000317107685e-30f))) ;
                                bool _S824 = any(contrib_2 > _S718);

#line 3013
                                if(_S824)
                                {



                                    float _S825 = dist_10 * 0.99900001287460327f;

#line 3018
                                    wiL_8 = wi_12;

#line 3018
                                    sTMax_0 = _S825;

#line 3018
                                    w_16 = contrib_2;

#line 3013
                                }
                                else
                                {

#line 3013
                                    wiL_8 = _S565;

#line 3013
                                    sTMax_0 = 0.0f;

#line 3013
                                    w_16 = _S565;

#line 3013
                                }

#line 3013
                                haveShadow_0 = _S824;

#line 2999
                            }
                            else
                            {

#line 2999
                                haveShadow_0 = false;

#line 2999
                                wiL_8 = _S565;

#line 2999
                                sTMax_0 = 0.0f;

#line 2999
                                w_16 = _S565;

#line 2999
                            }

#line 2999
                            ok_1 = haveShadow_0;

#line 2999
                            w_15 = p_24;

#line 2999
                            sCls_0 = cls_5;

#line 2913
                        }

#line 2910
                    }
                    else
                    {

#line 2910
                        ok_1 = false;

#line 2910
                        w_15 = p_24;

#line 2910
                        wiL_8 = _S565;

#line 2910
                        sTMax_0 = 0.0f;

#line 2910
                        w_16 = _S565;

#line 2910
                        sCls_0 = cls_5;

#line 2910
                    }

#line 2905
                }
                else
                {

#line 2905
                    float chosenW_0;

#line 3025
                    if(chooseCat_1 < (pTree_1 + pDistant_1))
                    {

                        float _S826 = Rng_next_0(&rng_6);

#line 3028
                        float _S827 = _S826 * us_0;

#line 3028
                        dist_7 = 0.0f;

#line 3028
                        lobeCls_0 = 0U;

#line 3028
                        lobeCls_1 = 0U;

#line 3028
                        wl_1 = 0.0f;



                        for(;;)
                        {

#line 3032
                            if(lobeCls_1 < _S570)
                            {
                            }
                            else
                            {

#line 3032
                                chosenW_0 = dist_7;

#line 3032
                                cls_6 = lobeCls_0;

#line 3032
                                break;
                            }
                            uint o_16 = lobeCls_1 * 20U;
                            if(kernelContext_54->lights_0[o_16] != 1U)
                            {

#line 3035
                                _S785 = true;

#line 3035
                            }
                            else
                            {

#line 3035
                                _S785 = (kernelContext_54->lights_0[o_16 + 14U] & _S780) == 0U;

#line 3035
                            }

#line 3035
                            if(_S785)
                            {

#line 3036
                                lobeCls_1 = lobeCls_1 + 1U;

#line 3032
                                continue;
                            }



                            float3 col_4 = float3((as_type<float>((kernelContext_54->lights_0[o_16 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_16 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_16 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 7U])))));
                            if(refracted_0)
                            {

#line 3039
                                chosenW_0 = max(abs(dot(n_23, dWi_1)), 0.10000000149011612f);

#line 3039
                            }
                            else
                            {

#line 3039
                                chosenW_0 = max(dot(n_23, dWi_1), 0.0f);

#line 3039
                            }
                            float w_17 = lum_0(col_4) * chosenW_0;
                            if(w_17 <= 0.0f)
                            {

#line 3042
                                lobeCls_1 = lobeCls_1 + 1U;

#line 3032
                                continue;
                            }

#line 3043
                            float accW_1 = wl_1 + w_17;


                            if(_S827 <= accW_1)
                            {

#line 3046
                                chosenW_0 = w_17;

#line 3046
                                cls_6 = lobeCls_1;
                                break;
                            }

#line 3047
                            dist_7 = w_17;

#line 3047
                            lobeCls_0 = lobeCls_1;

#line 3047
                            wl_1 = accW_1;

#line 3032
                            lobeCls_1 = lobeCls_1 + 1U;

#line 3032
                        }

#line 3049
                        if(chosenW_0 > 0.0f)
                        {
                            uint o_17 = cls_6 * 20U;
                            float selPdf_2 = pDistant_1 * (chosenW_0 / us_0);
                            float3 col_5 = float3((as_type<float>((kernelContext_54->lights_0[o_17 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_17 + 4U])))) ;
                            float3 wi_13 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_17 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 7U])))));
                            float lRadius_2 = (as_type<float>((kernelContext_54->lights_0[o_17 + 16U])));
                            if(lRadius_2 > 9.9999997473787516e-06f)
                            {
                                float cosMax_1 = cos(min(lRadius_2, 1.5697963237762451f));
                                float _S828 = Rng_next_0(&rng_6);

#line 3059
                                float cosT_4 = mix(cosMax_1, 1.0f, _S828);
                                float sinT_2 = sqrt(max(1.0f - cosT_4 * cosT_4, 0.0f));
                                float _S829 = Rng_next_0(&rng_6);

#line 3061
                                float phi_10 = 6.2831854820251465f * _S829;
                                thread float3 lt_2;

#line 3062
                                thread float3 lb_2;
                                basis_0(wi_13, &lt_2, &lb_2);

#line 3063
                                wiL_7 = normalize(lt_2 * float3((cos(phi_10) * sinT_2))  + lb_2 * float3((sin(phi_10) * sinT_2))  + wi_13 * float3(cosT_4) );

#line 3056
                            }
                            else
                            {

#line 3056
                                wiL_7 = wi_13;

#line 3056
                            }

#line 3066
                            float3 li_1 = col_5 / float3(selPdf_2) ;
                            float c_17 = dot(n_23, wiL_7);
                            if(c_17 > 0.0f)
                            {
                                float3 _S830 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_17);

#line 3070
                                thread Surface_0 _S831 = surf_3;

#line 3070
                                Lobes_0 _S832 = evalLobes_0(&_S831, woL_8, _S830, kernelContext_54);

#line 3070
                                thread Lobes_0 l_6 = _S832;
                                float3 _S833 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3071
                                (&l_6)->diffuse_0 = _S833;
                                float3 contrib_3 = thr_5 * (_S833 + (&l_6)->specular_1) * li_1 * float3(neeSurfaceScale_0) ;
                                bool _S834 = any(contrib_3 > _S718);

#line 3073
                                if(_S834)
                                {

#line 3073
                                    wiL_8 = wiL_7;

#line 3073
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 3073
                                    w_15 = contrib_3;

#line 3073
                                }
                                else
                                {

#line 3073
                                    wiL_8 = _S565;

#line 3073
                                    sTMax_0 = 0.0f;

#line 3073
                                    w_15 = _S565;

#line 3073
                                }

#line 2902
                                float3 _S835 = w_15;

#line 2902
                                ok_1 = _S834;

#line 2902
                                w_15 = p_24;

#line 2902
                                w_16 = _S835;

#line 2902
                                sCls_0 = cls_5;

#line 3068
                            }
                            else
                            {

#line 3082
                                if(refracted_0)
                                {

#line 3082
                                    _S785 = (dot(ng_2, wiL_7)) < 0.0f;

#line 3082
                                }
                                else
                                {

#line 3082
                                    _S785 = false;

#line 3082
                                }

#line 3082
                                if(_S785)
                                {
                                    float3 _S836 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_17);

#line 3084
                                    thread Surface_0 _S837 = surf_3;

#line 3084
                                    float3 _S838 = evalTransmissive_0(&_S837, woL_8, _S836);
                                    float3 ct_1 = thr_5 * _S838 * li_1 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S718))
                                    {

                                        float3 _S839 = offsetRayT_0(hit_2, - ng_2, _S632);



                                        if(_S617)
                                        {

#line 3093
                                            sCls_0 = 2U;

#line 3093
                                        }
                                        else
                                        {

#line 3093
                                            sCls_0 = cls_5;

#line 3093
                                        }

#line 3093
                                        ok_1 = true;

#line 3093
                                        w_15 = _S839;

#line 3093
                                        wiL_8 = wiL_7;

#line 3093
                                        sTMax_0 = 1.00000001504746622e+30f;

#line 3093
                                        w_16 = ct_1;

#line 3086
                                    }
                                    else
                                    {

#line 3086
                                        ok_1 = false;

#line 3086
                                        w_15 = p_24;

#line 3086
                                        wiL_8 = _S565;

#line 3086
                                        sTMax_0 = 0.0f;

#line 3086
                                        w_16 = _S565;

#line 3086
                                        sCls_0 = cls_5;

#line 3086
                                    }

#line 3082
                                }
                                else
                                {

#line 3082
                                    ok_1 = false;

#line 3082
                                    w_15 = p_24;

#line 3082
                                    wiL_8 = _S565;

#line 3082
                                    sTMax_0 = 0.0f;

#line 3082
                                    w_16 = _S565;

#line 3082
                                    sCls_0 = cls_5;

#line 3082
                                }

#line 3068
                            }

#line 3049
                        }
                        else
                        {

#line 3049
                            ok_1 = false;

#line 3049
                            w_15 = p_24;

#line 3049
                            wiL_8 = _S565;

#line 3049
                            sTMax_0 = 0.0f;

#line 3049
                            w_16 = _S565;

#line 3049
                            sCls_0 = cls_5;

#line 3049
                        }

#line 3025
                    }
                    else
                    {

#line 3098
                        if(hasEnv_0)
                        {

#line 3098
                            _S785 = pEnvCat_1 > 0.0f;

#line 3098
                        }
                        else
                        {

#line 3098
                            _S785 = false;

#line 3098
                        }

#line 3098
                        if(_S785)
                        {

                            if(depth_4 < 2U)
                            {

#line 3101
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 3101
                            }
                            else
                            {

#line 3102
                                float _S840 = Rng_next_0(&rng_6);

#line 3102
                                float _S841 = Rng_next_0(&rng_6);

#line 3102
                                qLobe_0 = float2(_S840, _S841);

#line 3101
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_1;
                            thread float3 leE_2;

#line 3106
                            float3 _S842 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_1, &leE_2, kernelContext_54);

                            float cosi_6 = dot(n_23, _S842);
                            if(pdfE_1 > 0.0f)
                            {

#line 3109
                                ok_0 = cosi_6 > 0.0f;

#line 3109
                            }
                            else
                            {

#line 3109
                                ok_0 = false;

#line 3109
                            }

#line 3109
                            if(ok_0)
                            {
                                float pl_7 = pEnvCat_1 * pdfE_1;
                                float3 wiL_10 = float3(dot(_S842, T_2), dot(_S842, B_2), cosi_6);

#line 3112
                                thread Surface_0 _S843 = surf_3;

#line 3112
                                float _S844 = reflectivePdf_0(&_S843, woL_8, wiL_10);


                                if(hasGuideCell_0)
                                {

#line 3116
                                    float _S845 = 0.5f * _S844;

#line 3116
                                    float _S846 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S842);

#line 3116
                                    dist_7 = _S845 + 0.5f * _S846;

#line 3115
                                }
                                else
                                {

#line 3115
                                    dist_7 = _S844;

#line 3115
                                }


                                if(nrcCut_0)
                                {

#line 3118
                                    wl_1 = 1.0f;

#line 3118
                                }
                                else
                                {

#line 3118
                                    float _S847 = pl_7 * pl_7;

#line 3118
                                    wl_1 = _S847 / max(_S847 + dist_7 * dist_7, 1.00000000317107685e-30f);

#line 3118
                                }

#line 3118
                                thread Surface_0 _S848 = surf_3;

#line 3118
                                Lobes_0 _S849 = evalLobes_0(&_S848, woL_8, wiL_10, kernelContext_54);
                                thread Lobes_0 l_7 = _S849;
                                if(_S617)
                                {

#line 3120
                                    chosenW_0 = occlFactor_0;

#line 3120
                                }
                                else
                                {

#line 3120
                                    chosenW_0 = 1.0f;

#line 3120
                                }

#line 3120
                                float3 _S850 = (&l_7)->diffuse_0 * float3((diffSurfaceShare_0 * chosenW_0)) ;

#line 3120
                                (&l_7)->diffuse_0 = _S850;
                                float3 contrib_4 = thr_5 * (_S850 + (&l_7)->specular_1) * leE_2 * float3((wl_1 * neeSurfaceScale_0 / max(pl_7, 1.00000000317107685e-30f))) ;
                                bool _S851 = any(contrib_4 > _S718);

#line 3122
                                if(_S851)
                                {

#line 3122
                                    wiL_7 = _S842;

#line 3122
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 3122
                                    w_15 = contrib_4;

#line 3122
                                }
                                else
                                {

#line 3122
                                    wiL_7 = _S565;

#line 3122
                                    sTMax_0 = 0.0f;

#line 3122
                                    w_15 = _S565;

#line 3122
                                }

#line 3122
                                ok_1 = _S851;

#line 3109
                            }
                            else
                            {

#line 3109
                                ok_1 = false;

#line 3109
                                wiL_7 = _S565;

#line 3109
                                sTMax_0 = 0.0f;

#line 3109
                                w_15 = _S565;

#line 3109
                            }

#line 3098
                        }
                        else
                        {

#line 3098
                            ok_1 = false;

#line 3098
                            wiL_7 = _S565;

#line 3098
                            sTMax_0 = 0.0f;

#line 3098
                            w_15 = _S565;

#line 3098
                        }

#line 2902
                        float3 _S852 = w_15;

#line 2902
                        w_15 = p_24;

#line 2902
                        wiL_8 = wiL_7;

#line 2902
                        w_16 = _S852;

#line 2902
                        sCls_0 = cls_5;

#line 3025
                    }

#line 2905
                }

#line 3133
                if(!deferredShadowCompiled_0)
                {

#line 3133
                    _S785 = _S617;

#line 3133
                }
                else
                {

#line 3133
                    _S785 = false;

#line 3133
                }

#line 3133
                if(_S785)
                {

#line 3133
                    ok_0 = (instFlags_0 & 64U) != 0U;

#line 3133
                }
                else
                {

#line 3133
                    ok_0 = false;

#line 3133
                }

#line 3133
                if(ok_0)
                {

#line 3139
                    if(kernelContext_54->params_0[int(42)] != 0U)
                    {

#line 3139
                        wiL_7 = _S565;

#line 3139
                    }
                    else
                    {

#line 3140
                        if(hasEnv_0)
                        {

#line 3140
                            float3 _S853 = envRadianceBilinear_0(dir_12, kernelContext_54);

#line 3140
                            thr_1 = _S853;

#line 3140
                        }
                        else
                        {

#line 3140
                            thr_1 = _S565;

#line 3140
                        }

#line 3140
                        wiL_7 = _S569 + thr_1;

#line 3139
                    }


                    if(ok_1)
                    {

#line 3142
                        float3 _S854 = shadowTransmittance_0(w_15, wiL_8, sTMax_0, kernelContext_54);



                        if(volumesCompiled_0)
                        {

#line 3146
                            alive_0 = kernelContext_54->params_0[int(116)] > 0U;

#line 3146
                        }
                        else
                        {

#line 3146
                            alive_0 = false;

#line 3146
                        }

#line 3146
                        if(alive_0)
                        {

#line 3146
                            alive_0 = any(_S854 > _S718);

#line 3146
                        }
                        else
                        {

#line 3146
                            alive_0 = false;

#line 3146
                        }

#line 3146
                        if(alive_0)
                        {

#line 3147
                            float _S855 = volumeRatioTransmittanceAll_0(sceneExt_8, kernelContext_54->params_0[int(116)], kernelContext_54->params_0[int(117)], w_15, wiL_8, sTMax_0, &(&rng_6)->state_0);

#line 3147
                            sTr_1 = _S854 * float3(_S855) ;

#line 3146
                        }
                        else
                        {

#line 3146
                            sTr_1 = _S854;

#line 3146
                        }


                        float unlitL_0 = lum_0(w_16);
                        if(unlitL_0 > 9.99999997475242708e-07f)
                        {

#line 3150
                            envPickP_0 = saturate(lum_0(w_16 * sTr_1) / unlitL_0);

#line 3150
                        }
                        else
                        {

#line 3150
                            envPickP_0 = 1.0f;

#line 3150
                        }

#line 3142
                    }
                    else
                    {

#line 3142
                        envPickP_0 = 1.0f;

#line 3142
                    }

#line 3142
                    Parts_add_0(&st_2->parts_0, 0U, 0U, wiL_7 * float3(envPickP_0) , kernelContext_54);

#line 3142
                    lambda_1 = lambda_2;

#line 3142
                    alive_0 = false;

#line 3142
                    thr_1 = thr_5;

#line 3155
                    break;
                }
                if(ok_1)
                {
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_9 = w_15;
                        shadowOut_0->tmax_2 = sTMax_0;
                        shadowOut_0->dir_11 = wiL_8;

#line 3164
                        float3 _S856 = clampIndirect_0(depth_4, w_16, kernelContext_54);
                        shadowOut_0->contrib_0 = _S856;

#line 3159
                    }
                    else
                    {

#line 3159
                        float3 _S857 = shadowTransmittance_0(w_15, wiL_8, sTMax_0, kernelContext_54);

#line 3171
                        if(volumesCompiled_0)
                        {

#line 3171
                            refracted_1 = kernelContext_54->params_0[int(116)] > 0U;

#line 3171
                        }
                        else
                        {

#line 3171
                            refracted_1 = false;

#line 3171
                        }

#line 3171
                        if(refracted_1)
                        {

#line 3171
                            haveShadow_0 = any(_S857 > _S718);

#line 3171
                        }
                        else
                        {

#line 3171
                            haveShadow_0 = false;

#line 3171
                        }

#line 3171
                        if(haveShadow_0)
                        {

#line 3172
                            float _S858 = volumeRatioTransmittanceAll_0(sceneExt_8, kernelContext_54->params_0[int(116)], kernelContext_54->params_0[int(117)], w_15, wiL_8, sTMax_0, &(&rng_6)->state_0);

#line 3172
                            wiL_7 = _S857 * float3(_S858) ;

#line 3171
                        }
                        else
                        {

#line 3171
                            wiL_7 = _S857;

#line 3171
                        }


                        if(any(wiL_7 > _S718))
                        {
                            float3 litContrib_0 = w_16 * wiL_7;

#line 3176
                            Parts_add_0(&st_2->parts_0, depth_4, sCls_0, litContrib_0, kernelContext_54);


                            if(_S749)
                            {

#line 3179
                                _S786 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

#line 3179
                            }
                            else
                            {

#line 3179
                                _S786 = false;

#line 3179
                            }

#line 3179
                            bool _S859;

#line 3179
                            if(_S786)
                            {

#line 3179
                                _S859 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 3179
                            }
                            else
                            {

#line 3179
                                _S859 = false;

#line 3179
                            }

#line 3179
                            if(_S859)
                            {
                                uint writeHalf_3 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S860 = max(lum_0(thr_5), 9.9999997473787516e-05f);

#line 3182
                                float _S861 = pf_0(115U, kernelContext_54);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_10, dir_12, _S861, lum_0(litContrib_0) / _S860);

#line 3179
                            }

#line 3174
                        }

#line 3159
                    }

#line 3157
                }

#line 2895
            }

#line 2842
        }
        else
        {

#line 2842
            lobeCls_0 = 0U;

#line 3194
            for(;;)
            {

#line 3194
                if(lobeCls_0 < _S570)
                {
                }
                else
                {

#line 3194
                    break;
                }
                uint o_18 = lobeCls_0 * 20U;
                float3 col_6 = float3((as_type<float>((kernelContext_54->lights_0[o_18 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_18 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_54->lights_0[o_18 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 7U]))));
                bool virt_0 = kernelContext_54->lights_0[o_18] == 3U;
                if(virt_0)
                {

#line 3200
                    if(alive_0)
                    {

#line 3200
                        _S784 = _S617;

#line 3200
                    }
                    else
                    {

#line 3200
                        _S784 = false;

#line 3200
                    }

#line 3200
                    _S784 = !_S784;

#line 3200
                }
                else
                {

#line 3200
                    _S784 = false;

#line 3200
                }

#line 3200
                if(_S784)
                {

#line 3201
                    lobeCls_0 = lobeCls_0 + 1U;

#line 3194
                    continue;
                }

#line 3202
                if((kernelContext_54->lights_0[o_18 + 14U] & _S780) == 0U)
                {

#line 3203
                    lobeCls_0 = lobeCls_0 + 1U;

#line 3194
                    continue;
                }

#line 3204
                float lRadius_3 = (as_type<float>((kernelContext_54->lights_0[o_18 + 16U])));



                if(kernelContext_54->lights_0[o_18] == 1U)
                {

#line 3208
                    guidedUsed_0 = true;

#line 3208
                }
                else
                {

#line 3208
                    guidedUsed_0 = virt_0;

#line 3208
                }

#line 3208
                if(guidedUsed_0)
                {
                    float3 wi_14 = - normalize(vec_1);
                    if(kernelContext_54->lights_0[o_18] == 1U)
                    {

#line 3211
                        refracted_0 = lRadius_3 > 9.9999997473787516e-06f;

#line 3211
                    }
                    else
                    {

#line 3211
                        refracted_0 = false;

#line 3211
                    }

#line 3211
                    if(refracted_0)
                    {
                        float cosMax_2 = cos(min(lRadius_3, 1.5697963237762451f));
                        float u1_7 = Rng_next_0(&rng_6);
                        float u2_7 = Rng_next_0(&rng_6);
                        float cosT_5 = mix(cosMax_2, 1.0f, u1_7);
                        float sinT_3 = sqrt(max(1.0f - cosT_5 * cosT_5, 0.0f));
                        float phi_11 = 6.2831854820251465f * u2_7;
                        thread float3 lt_3;

#line 3219
                        thread float3 lb_3;
                        basis_0(wi_14, &lt_3, &lb_3);

#line 3220
                        wiL_7 = normalize(lt_3 * float3((cos(phi_11) * sinT_3))  + lb_3 * float3((sin(phi_11) * sinT_3))  + wi_14 * float3(cosT_5) );

#line 3211
                    }
                    else
                    {

#line 3211
                        wiL_7 = wi_14;

#line 3211
                    }

#line 3211
                    qFinal_0 = 1.00000001504746622e+30f;

#line 3211
                    w_15 = col_6;

#line 3208
                }
                else
                {

#line 3228
                    float3 toL_5 = vec_1 - p_24;
                    float _S862 = max(dot(toL_5, toL_5), 9.99999993922529029e-09f);
                    float dist_11 = sqrt(_S862);
                    float3 wi_15 = toL_5 / float3(dist_11) ;
                    if(lRadius_3 > 9.9999997473787516e-06f)
                    {

#line 3232
                        refracted_0 = dist_11 > lRadius_3;

#line 3232
                    }
                    else
                    {

#line 3232
                        refracted_0 = false;

#line 3232
                    }

#line 3232
                    if(refracted_0)
                    {
                        float _S863 = Rng_next_0(&rng_6);

#line 3234
                        float r_12 = lRadius_3 * sqrt(_S863);
                        float _S864 = Rng_next_0(&rng_6);

#line 3235
                        float phi_12 = 6.2831854820251465f * _S864;
                        thread float3 lt_4;

#line 3236
                        thread float3 lb_4;
                        basis_0(wi_15, &lt_4, &lb_4);

                        float3 toS_1 = vec_1 + (lt_4 * float3(cos(phi_12))  + lb_4 * float3(sin(phi_12)) ) * float3(r_12)  - p_24;

                        float dist_12 = sqrt(max(dot(toS_1, toS_1), 9.99999993922529029e-09f));

#line 3241
                        wiL_7 = toS_1 / float3(dist_12) ;

#line 3241
                        qFinal_0 = dist_12;

#line 3232
                    }
                    else
                    {

#line 3232
                        wiL_7 = wi_15;

#line 3232
                        qFinal_0 = dist_11;

#line 3232
                    }

#line 3244
                    float3 li_2 = col_6 / float3(_S862) ;
                    uint _S865 = o_18 + 15U;

#line 3245
                    if(kernelContext_54->lights_0[_S865] != 0U)
                    {

#line 3245
                        float _S866 = iesFactor_0(kernelContext_54->lights_0[_S865] - 1U, - wiL_7, kernelContext_54);

#line 3245
                        w_15 = li_2 * float3(_S866) ;

#line 3245
                    }
                    else
                    {

#line 3245
                        w_15 = li_2;

#line 3245
                    }

                    if(kernelContext_54->lights_0[o_18] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_54->lights_0[o_18 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_54->lights_0[o_18 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_18 + 12U]))));

#line 3250
                        wiL_8 = w_15 * float3((att_1 * att_1)) ;

#line 3247
                    }
                    else
                    {

#line 3247
                        wiL_8 = w_15;

#line 3247
                    }

#line 3247
                    w_15 = wiL_8;

#line 3208
                }

#line 3254
                float c_18 = dot(n_23, wiL_7);
                if(c_18 > 0.0f)
                {

#line 3255
                    bool _S867 = occluded_0(p_24, wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_54);


                    if(alive_0)
                    {

#line 3258
                        haveShadow_0 = _S617;

#line 3258
                    }
                    else
                    {

#line 3258
                        haveShadow_0 = false;

#line 3258
                    }
                    bool _S868 = !_S867;

#line 3259
                    if(_S868)
                    {

#line 3259
                        refracted_0 = true;

#line 3259
                    }
                    else
                    {

#line 3259
                        refracted_0 = haveShadow_0;

#line 3259
                    }

#line 3259
                    if(refracted_0)
                    {
                        float3 _S869 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_18);

#line 3261
                        thread Surface_0 _S870 = surf_3;

#line 3261
                        Lobes_0 _S871 = evalLobes_0(&_S870, woL_8, _S869, kernelContext_54);

#line 3261
                        thread Lobes_0 l_8 = _S871;
                        float3 _S872 = (&l_8)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3262
                        (&l_8)->diffuse_0 = _S872;
                        float3 cd_1 = thr_5 * _S872 * w_15 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_5 * (&l_8)->specular_1 * w_15 * float3(neeSurfaceScale_0) ;
                        if(_S868)
                        {

#line 3265
                            _S785 = !virt_0;

#line 3265
                        }
                        else
                        {

#line 3265
                            _S785 = false;

#line 3265
                        }

#line 3265
                        if(_S785)
                        {

#line 3265
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_54);

#line 3265
                        }

                        if(haveShadow_0)
                        {
                            if(virt_0)
                            {

#line 3269
                                us_0 = 0.0f;

#line 3269
                            }
                            else
                            {

#line 3269
                                us_0 = lum_0(cd_1 + cs_2);

#line 3269
                            }
                            st_2->visTotal_0 = st_2->visTotal_0 + us_0;
                            if(_S867)
                            {

#line 3271
                                g1_0 = 0.0f;

#line 3271
                            }
                            else
                            {

#line 3271
                                g1_0 = us_0;

#line 3271
                            }

#line 3271
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            uint _S873 = kernelContext_54->lights_0[o_18 + 13U];

#line 3272
                            float3 _S874 = float3(c_18) ;

#line 3272
                            float3 _S875 = cd_1 / _S874;

#line 3272
                            float3 _S876 = cs_2 / _S874;

#line 3272
                            if(_S867)
                            {

#line 3272
                                pTree_1 = 0.0f;

#line 3272
                            }
                            else
                            {

#line 3272
                                pTree_1 = 1.0f;

#line 3272
                            }

#line 3272
                            if(_S867)
                            {

#line 3272
                                pEnvCat_1 = 0.0f;

#line 3272
                            }
                            else
                            {

#line 3272
                                pEnvCat_1 = c_18;

#line 3272
                            }

#line 3272
                            addSlot_0(pixel_10, _S873, _S875, _S876, wiL_7, pTree_1, pEnvCat_1, kernelContext_54);
                            if(_S868)
                            {

#line 3273
                                ok_0 = !virt_0;

#line 3273
                            }
                            else
                            {

#line 3273
                                ok_0 = false;

#line 3273
                            }

#line 3273
                            if(ok_0)
                            {

#line 3273
                                addLightGroup_0(pixel_10, kernelContext_54->lights_0[o_18 + 17U], cd_1 + cs_2, kernelContext_54);

#line 3273
                            }

#line 3267
                        }

#line 3259
                    }

#line 3255
                }
                else
                {

#line 3278
                    if(transmissionCompiled_0)
                    {

#line 3278
                        refracted_0 = !virt_0;

#line 3278
                    }
                    else
                    {

#line 3278
                        refracted_0 = false;

#line 3278
                    }

#line 3278
                    if(refracted_0)
                    {

#line 3278
                        _S785 = transmission_2 > 0.0f;

#line 3278
                    }
                    else
                    {

#line 3278
                        _S785 = false;

#line 3278
                    }

#line 3278
                    if(_S785)
                    {

#line 3278
                        ok_0 = metallic_5 < 1.0f;

#line 3278
                    }
                    else
                    {

#line 3278
                        ok_0 = false;

#line 3278
                    }

#line 3278
                    if(ok_0)
                    {

#line 3278
                        ok_1 = _S727 >= 0.0020000000949949026f;

#line 3278
                    }
                    else
                    {

#line 3278
                        ok_1 = false;

#line 3278
                    }

#line 3278
                    if(ok_1)
                    {

#line 3278
                        refracted_1 = (dot(ng_2, wiL_7)) < 0.0f;

#line 3278
                    }
                    else
                    {

#line 3278
                        refracted_1 = false;

#line 3278
                    }

#line 3278
                    if(refracted_1)
                    {

#line 3278
                        bool _S877 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S632), wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_54);


                        if(!_S877)
                        {
                            float3 _S878 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_18);

#line 3283
                            thread Surface_0 _S879 = surf_3;

#line 3283
                            float3 _S880 = evalTransmissive_0(&_S879, woL_8, _S878);
                            float3 ct_2 = thr_5 * _S880 * w_15 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S718))
                            {

#line 3286
                                if(_S617)
                                {

#line 3286
                                    lobeCls_1 = 2U;

#line 3286
                                }
                                else
                                {

#line 3286
                                    lobeCls_1 = cls_5;

#line 3286
                                }

#line 3286
                                Parts_add_0(&st_2->parts_0, depth_4, lobeCls_1, ct_2, kernelContext_54);

#line 3285
                            }

#line 3281
                        }

#line 3278
                    }

#line 3255
                }

#line 3194
                lobeCls_0 = lobeCls_0 + 1U;

#line 3194
            }

#line 3291
            if(restirCompiled_0)
            {

#line 3291
                _S784 = reDI_0;

#line 3291
            }
            else
            {

#line 3291
                _S784 = false;

#line 3291
            }

#line 3291
            if(_S784)
            {

#line 3291
                thread Surface_0 _S881 = surf_3;

#line 3291
                RestirPick_0 _S882 = restirDI_0(pixel_10, _S780, objMat_4, p_24, n_23, camDepth_0, &_S881, T_2, B_2, woL_8, &rng_6, kernelContext_54);


                if(_S882.valid_0)
                {


                    uint _S883 = _S882.e_1 - 1U;

#line 3296
                    thread float3 wi_16;

#line 3296
                    thread float3 g_6;
                    thread float dist_13;

#line 3297
                    thread float cosi_7;

#line 3297
                    thread float plsa_5;

#line 3297
                    bool _S884 = restirLight_0(_S883, _S780, _S882.x_9, p_24, n_23, &wi_16, &dist_13, &cosi_7, &g_6, &plsa_5, kernelContext_54);


                    bool _S885 = !_S882.occ_0;

#line 3300
                    if(_S885)
                    {

#line 3300
                        guidedUsed_0 = true;

#line 3300
                    }
                    else
                    {

#line 3300
                        guidedUsed_0 = alive_0;

#line 3300
                    }

#line 3300
                    if(guidedUsed_0)
                    {
                        float3 wiL_11 = float3(dot(wi_16, T_2), dot(wi_16, B_2), cosi_7);

#line 3302
                        thread Surface_0 _S886 = surf_3;

#line 3302
                        float _S887 = restirMis_0(&_S886, woL_8, wiL_11, plsa_5);

#line 3302
                        thread Surface_0 _S888 = surf_3;

#line 3302
                        Lobes_0 _S889 = evalLobes_0(&_S888, woL_8, wiL_11, kernelContext_54);

#line 3302
                        float3 _S890 = float3((_S887 * _S882.W_0)) ;


                        float3 cd_2 = thr_5 * _S889.diffuse_0 * g_6 * _S890;
                        float3 cs_3 = thr_5 * _S889.specular_1 * g_6 * _S890;
                        if(_S885)
                        {
                            float3 _S891 = cd_2 + cs_3;

#line 3309
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, _S891, cd_2, cs_3, kernelContext_54);
                            if(alive_0)
                            {

#line 3310
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_54->emitters_0[_S883 * 16U + 15U]), _S891, kernelContext_54);

#line 3310
                            }

#line 3307
                        }

#line 3313
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S882.occ_0)
                            {

#line 3317
                                qFinal_0 = 0.0f;

#line 3317
                            }
                            else
                            {

#line 3317
                                qFinal_0 = vv_0;

#line 3317
                            }

#line 3317
                            st_2->visLit_0 = st_2->visLit_0 + qFinal_0;
                            float3 _S892 = cd_2 / float3(cosi_7) ;

#line 3318
                            float3 _S893 = cs_3 / float3(cosi_7) ;

#line 3318
                            float3 _S894 = wi_16;

#line 3318
                            if(_S882.occ_0)
                            {

#line 3318
                                us_0 = 0.0f;

#line 3318
                            }
                            else
                            {

#line 3318
                                us_0 = 1.0f;

#line 3318
                            }

#line 3318
                            if(_S882.occ_0)
                            {

#line 3318
                                g1_0 = 0.0f;

#line 3318
                            }
                            else
                            {

#line 3318
                                g1_0 = cosi_7;

#line 3318
                            }

#line 3318
                            addSlot_0(pixel_10, 3U, _S892, _S893, _S894, us_0, g1_0, kernelContext_54);

#line 3313
                        }

#line 3300
                    }

#line 3294
                }

#line 3291
            }

#line 3324
            float chooseLight_0 = Rng_next_0(&rng_6);
            if(reDI_0)
            {

#line 3325
                if(hasEnv_0)
                {

#line 3325
                    qFinal_0 = 1.0f;

#line 3325
                }
                else
                {

#line 3325
                    qFinal_0 = 0.0f;

#line 3325
                }

#line 3325
            }
            else
            {

#line 3325
                qFinal_0 = envPickP_0;

#line 3325
            }
            if(hasEnv_0)
            {

#line 3326
                guidedUsed_0 = chooseLight_0 < qFinal_0;

#line 3326
            }
            else
            {

#line 3326
                guidedUsed_0 = false;

#line 3326
            }
            if(emitterCount_1 > 0U)
            {

#line 3327
                refracted_0 = !guidedUsed_0;

#line 3327
            }
            else
            {

#line 3327
                refracted_0 = false;

#line 3327
            }

#line 3327
            if(refracted_0)
            {

#line 3327
                _S785 = !reDI_0;

#line 3327
            }
            else
            {

#line 3327
                _S785 = false;

#line 3327
            }

#line 3327
            if(_S785)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_4 < 2U)
                {

#line 3331
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 3331
                }
                else
                {

#line 3332
                    float _S895 = Rng_next_0(&rng_6);

#line 3332
                    float _S896 = Rng_next_0(&rng_6);

#line 3332
                    qLobe_0 = float2(_S895, _S896);

#line 3331
                }


                float ub_1 = qLobe_0.y;

                uint e_5 = sampleAlias_0(kernelContext_54->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_11 = float3(kernelContext_54->emitters_0[e_5], kernelContext_54->emitters_0[e_5 + 1U], kernelContext_54->emitters_0[e_5 + 2U]);
                float3 b_6 = float3(kernelContext_54->emitters_0[e_5 + 3U], kernelContext_54->emitters_0[e_5 + 4U], kernelContext_54->emitters_0[e_5 + 5U]);
                float3 cVert_1 = float3(kernelContext_54->emitters_0[e_5 + 6U], kernelContext_54->emitters_0[e_5 + 7U], kernelContext_54->emitters_0[e_5 + 8U]);
                float su_3 = sqrt(qLobe_0.x);


                float3 toL_6 = a_11 * float3((1.0f - su_3))  + b_6 * float3((su_3 * (1.0f - ub_1)))  + cVert_1 * float3((su_3 * ub_1))  - p_24;
                float d2_3 = dot(toL_6, toL_6);
                float dist_14 = sqrt(d2_3);
                float3 wi_17 = toL_6 / float3(dist_14) ;
                float cosi_8 = dot(n_23, wi_17);
                float cosl_3 = dot(normalize(cross(b_6 - a_11, cVert_1 - a_11)), - wi_17);
                uint _S897 = e_5 + 15U;

#line 3349
                float sp_3 = areaSpreadFactor_0(cosl_3, kernelContext_54->emitters_0[_S897]);
                if(cosi_8 > 0.0f)
                {

#line 3350
                    ok_0 = cosl_3 > 9.9999997473787516e-06f;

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
                    ok_1 = sp_3 > 0.0f;

#line 3350
                }
                else
                {

#line 3350
                    ok_1 = false;

#line 3350
                }

#line 3350
                if(ok_1)
                {

#line 3350
                    refracted_1 = ((as_type<uint>((kernelContext_54->emitters_0[e_5 + 14U]))) & _S780) != 0U;

#line 3350
                }
                else
                {

#line 3350
                    refracted_1 = false;

#line 3350
                }

#line 3350
                if(refracted_1)
                {

#line 3350
                    bool _S898 = occluded_0(p_24, wi_17, dist_14 * 0.99900001287460327f, kernelContext_54);


                    if(alive_0)
                    {

#line 3353
                        haveShadow_0 = _S617;

#line 3353
                    }
                    else
                    {

#line 3353
                        haveShadow_0 = false;

#line 3353
                    }
                    bool _S899 = !_S898;

#line 3354
                    if(_S899)
                    {

#line 3354
                        _S786 = true;

#line 3354
                    }
                    else
                    {

#line 3354
                        _S786 = haveShadow_0;

#line 3354
                    }

#line 3354
                    if(_S786)
                    {
                        float pl_8 = (1.0f - envPickP_0) * kernelContext_54->emitters_0[e_5 + 13U] * d2_3 / (kernelContext_54->emitters_0[e_5 + 12U] * cosl_3);
                        float3 wiL_12 = float3(dot(wi_17, T_2), dot(wi_17, B_2), cosi_8);

#line 3357
                        thread Surface_0 _S900 = surf_3;

#line 3357
                        float _S901 = reflectivePdf_0(&_S900, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3359
                            us_0 = 1.0f;

#line 3359
                        }
                        else
                        {

#line 3359
                            float _S902 = pl_8 * pl_8;

#line 3359
                            us_0 = _S902 / (_S902 + _S901 * _S901);

#line 3359
                        }
                        float3 leE_3 = float3(kernelContext_54->emitters_0[e_5 + 9U], kernelContext_54->emitters_0[e_5 + 10U], kernelContext_54->emitters_0[e_5 + 11U]) * float3(sp_3) ;

#line 3360
                        thread Surface_0 _S903 = surf_3;

#line 3360
                        Lobes_0 _S904 = evalLobes_0(&_S903, woL_8, wiL_12, kernelContext_54);
                        thread Lobes_0 l_9 = _S904;
                        float3 _S905 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3362
                        (&l_9)->diffuse_0 = _S905;

#line 3362
                        float3 _S906 = float3(pl_8) ;
                        float3 cd_3 = thr_5 * _S905 * leE_3 / _S906 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_5 * (&l_9)->specular_1 * leE_3 / _S906 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S899)
                        {

#line 3365
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_54);

#line 3365
                        }

                        if(haveShadow_0)
                        {
                            float3 _S907 = cd_3 + cs_4;

#line 3369
                            float vv_1 = lum_0(_S907);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S898)
                            {

#line 3371
                                g1_0 = 0.0f;

#line 3371
                            }
                            else
                            {

#line 3371
                                g1_0 = vv_1;

#line 3371
                            }

#line 3371
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;

#line 3371
                            float3 _S908 = float3(cosi_8) ;
                            float3 _S909 = cd_3 / _S908;

#line 3372
                            float3 _S910 = cs_4 / _S908;

#line 3372
                            if(_S898)
                            {

#line 3372
                                pTree_1 = 0.0f;

#line 3372
                            }
                            else
                            {

#line 3372
                                pTree_1 = 1.0f;

#line 3372
                            }

#line 3372
                            if(_S898)
                            {

#line 3372
                                pEnvCat_1 = 0.0f;

#line 3372
                            }
                            else
                            {

#line 3372
                                pEnvCat_1 = cosi_8;

#line 3372
                            }

#line 3372
                            addSlot_0(pixel_10, 3U, _S909, _S910, wi_17, pTree_1, pEnvCat_1, kernelContext_54);
                            if(_S899)
                            {

#line 3373
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_54->emitters_0[_S897]), _S907, kernelContext_54);

#line 3373
                            }

#line 3367
                        }

#line 3354
                    }

#line 3350
                }

#line 3327
            }

#line 3380
            if(guidedUsed_0)
            {

                if(depth_4 < 2U)
                {

#line 3383
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 3383
                }
                else
                {

#line 3384
                    float _S911 = Rng_next_0(&rng_6);

#line 3384
                    float _S912 = Rng_next_0(&rng_6);

#line 3384
                    qLobe_0 = float2(_S911, _S912);

#line 3383
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_2;
                thread float3 leE_4;

#line 3388
                float3 _S913 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_2, &leE_4, kernelContext_54);

                float cosi_9 = dot(n_23, _S913);
                if(pdfE_2 > 0.0f)
                {

#line 3391
                    ok_0 = cosi_9 > 0.0f;

#line 3391
                }
                else
                {

#line 3391
                    ok_0 = false;

#line 3391
                }

#line 3391
                if(ok_0)
                {

#line 3391
                    bool _S914 = occluded_0(p_24, _S913, 1.00000001504746622e+30f, kernelContext_54);


                    if(alive_0)
                    {

#line 3394
                        haveShadow_0 = _S617;

#line 3394
                    }
                    else
                    {

#line 3394
                        haveShadow_0 = false;

#line 3394
                    }
                    bool _S915 = !_S914;

#line 3395
                    if(_S915)
                    {

#line 3395
                        ok_1 = true;

#line 3395
                    }
                    else
                    {

#line 3395
                        ok_1 = haveShadow_0;

#line 3395
                    }

#line 3395
                    if(ok_1)
                    {
                        float pl_9 = qFinal_0 * pdfE_2;
                        float3 wiL_13 = float3(dot(_S913, T_2), dot(_S913, B_2), cosi_9);

#line 3398
                        thread Surface_0 _S916 = surf_3;

#line 3398
                        float _S917 = reflectivePdf_0(&_S916, woL_8, wiL_13);

                        if(nrcCut_0)
                        {

#line 3400
                            us_0 = 1.0f;

#line 3400
                        }
                        else
                        {

#line 3400
                            float _S918 = pl_9 * pl_9;

#line 3400
                            us_0 = _S918 / (_S918 + _S917 * _S917);

#line 3400
                        }

#line 3400
                        thread Surface_0 _S919 = surf_3;

#line 3400
                        Lobes_0 _S920 = evalLobes_0(&_S919, woL_8, wiL_13, kernelContext_54);
                        thread Lobes_0 l_10 = _S920;
                        float3 _S921 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3402
                        (&l_10)->diffuse_0 = _S921;

#line 3402
                        float3 _S922 = float3(pl_9) ;
                        float3 cd_4 = thr_5 * _S921 * leE_4 / _S922 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_5 * (&l_10)->specular_1 * leE_4 / _S922 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S915)
                        {

#line 3405
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_54);

#line 3405
                        }

                        if(haveShadow_0)
                        {
                            float3 _S923 = cd_4 + cs_5;

#line 3409
                            float vv_2 = lum_0(_S923);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S914)
                            {

#line 3411
                                g1_0 = 0.0f;

#line 3411
                            }
                            else
                            {

#line 3411
                                g1_0 = vv_2;

#line 3411
                            }

#line 3411
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            if(kernelContext_54->params_0[int(41)] == 0U)
                            {

#line 3412
                                float3 _S924 = float3(cosi_9) ;
                                float3 _S925 = cd_4 / _S924;

#line 3413
                                float3 _S926 = cs_5 / _S924;

#line 3413
                                if(_S914)
                                {

#line 3413
                                    pTree_1 = 0.0f;

#line 3413
                                }
                                else
                                {

#line 3413
                                    pTree_1 = 1.0f;

#line 3413
                                }

#line 3413
                                if(_S914)
                                {

#line 3413
                                    pEnvCat_1 = 0.0f;

#line 3413
                                }
                                else
                                {

#line 3413
                                    pEnvCat_1 = cosi_9;

#line 3413
                                }

#line 3413
                                addSlot_0(pixel_10, 3U, _S925, _S926, _S913, pTree_1, pEnvCat_1, kernelContext_54);

#line 3412
                            }

                            if(_S915)
                            {

#line 3414
                                addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, _S923, kernelContext_54);

#line 3414
                            }

#line 3407
                        }

#line 3395
                    }

#line 3391
                }

#line 3380
            }

#line 2842
        }

#line 3422
        if(nrcCut_0)
        {

            float3 _S927 = thr_5 * albedo_8 * float3((1.0f - fSel_4)) ;

#line 3425
            float3 _S928 = nrcQuery_0(p_24, n_23, kernelContext_54);

#line 3425
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S927 * _S928, kernelContext_54);

#line 3425
            lambda_1 = lambda_2;

#line 3425
            alive_0 = false;

#line 3425
            thr_1 = thr_5;

            break;
        }



        bool _S929 = depth_4 < 2U;
        if(_S929)
        {

#line 3433
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 3433
        }
        else
        {

#line 3434
            float _S930 = Rng_next_0(&rng_6);

#line 3434
            float _S931 = Rng_next_0(&rng_6);

#line 3434
            qLobe_0 = float2(_S930, _S931);

#line 3433
        }

        float lobe_0 = qLobe_0.x;

#line 3435
        float2 qBsdf_0;

        if(_S929)
        {

#line 3437
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 3437
        }
        else
        {

#line 3438
            float _S932 = Rng_next_0(&rng_6);

#line 3438
            float _S933 = Rng_next_0(&rng_6);

#line 3438
            qBsdf_0 = float2(_S932, _S933);

#line 3437
        }

        float u1_8 = qBsdf_0.x;
        float u2_8 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 3449
        if(sssCompiled_0)
        {

#line 3449
            _S784 = pSssBranch_0 > 0.0f;

#line 3449
        }
        else
        {

#line 3449
            _S784 = false;

#line 3449
        }

#line 3449
        if(_S784)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_5;
            float _S934 = pBase_0 * (1.0f - metallic_5);

#line 3457
            float pTrans_0 = _S934 * transmission_2;
            float pSpec_0 = _S934 * (1.0f - transmission_2) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_17 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_8, u2_8);
                float woh_0 = dot(woL_8, h_17);
                float3 wiL_14 = float3((2.0f * woh_0))  * h_17 - woL_8;
                float _S935 = wiL_14.z;
                float3 _S936 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S935, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3466
                ok_0 = _S935 > 0.0f;

#line 3466
                refracted_1 = false;

#line 3466
                wiL_7 = wiL_14;

#line 3466
                lobeCls_0 = 1U;

#line 3466
                w_15 = _S936;

#line 3460
            }
            else
            {

#line 3468
                float _S937 = pCoat_0 + pSheen_0;

#line 3468
                if(uLobe_0 < _S937)
                {
                    float3 wiL_15 = cosineLocal_0(u1_8, u2_8);

                    float _S938 = wiL_15.z;

#line 3472
                    float3 _S939 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S938, normalize(woL_8 + wiL_15).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S938 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3472
                    ok_0 = true;

#line 3472
                    refracted_1 = false;

#line 3472
                    wiL_7 = wiL_15;

#line 3472
                    lobeCls_0 = 1U;

#line 3472
                    w_15 = _S939;

#line 3468
                }
                else
                {



                    float _S940 = _S937 + pMetal_0;

#line 3474
                    if(uLobe_0 < _S940)
                    {
                        float3 h_18 = sampleVndfAniso_0(woL_8, alphaX_1, _S727, u1_8, u2_8);
                        float woh_1 = dot(woL_8, h_18);
                        float3 wiL_16 = float3((2.0f * woh_1))  * h_18 - woL_8;
                        bool _S941 = (wiL_16.z) > 0.0f;
                        float3 _S942 = schlick_0(albedo_8, woh_1);

#line 3480
                        float _S943 = woL_8.z;

#line 3480
                        thread Surface_0 _S944 = surf_3;

#line 3480
                        float3 _S945 = multiscatterFactor_0(&_S944, _S943, kernelContext_54);

#line 3480
                        float3 _S946 = _S942 * _S945 * float3(G1Aniso_0(wiL_16, alphaX_1, _S727))  * float3(coatBaseScale_0) ;

#line 3480
                        ok_0 = _S941;

#line 3480
                        refracted_1 = false;

#line 3480
                        wiL_7 = wiL_16;

#line 3480
                        lobeCls_0 = 1U;

#line 3480
                        w_15 = _S946;

#line 3474
                    }
                    else
                    {

#line 3482
                        float _S947 = _S940 + pTrans_0;

#line 3482
                        if(uLobe_0 < _S947)
                        {
                            float3 h_19 = sampleVndfAniso_0(woL_8, alphaX_1, _S727, u1_8, u2_8);
                            float woh_2 = dot(woL_8, h_19);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_17 = float3((2.0f * woh_2))  * h_19 - woL_8;

                                float3 _S948 = float3((G1Aniso_0(wiL_17, alphaX_1, _S727) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3490
                                ok_0 = (wiL_17.z) > 0.0f;

#line 3490
                                refracted_1 = false;

#line 3490
                                wiL_7 = wiL_17;

#line 3490
                                lobeCls_0 = 1U;

#line 3490
                                w_15 = _S948;

#line 3486
                            }
                            else
                            {

#line 3494
                                float r_13 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_13 * r_13 * (1.0f - woh_2 * woh_2);

#line 3495
                                float3 _S949 = float3(r_13) ;
                                float3 wiL_18 = - woL_8 * _S949 + float3((r_13 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_19;
                                if((wiL_18.z) < 0.0f)
                                {

#line 3497
                                    guidedUsed_0 = k_8 > 0.0f;

#line 3497
                                }
                                else
                                {

#line 3497
                                    guidedUsed_0 = false;

#line 3497
                                }


                                float3 _S950 = albedo_8 * float3(G1Aniso_0(wiL_18, alphaX_1, _S727))  * _S949 * _S949 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3500
                                ok_0 = guidedUsed_0;

#line 3500
                                refracted_1 = true;

#line 3500
                                wiL_7 = wiL_18;

#line 3500
                                lobeCls_0 = 2U;

#line 3500
                                w_15 = _S950;

#line 3486
                            }

#line 3482
                        }
                        else
                        {

#line 3503
                            if(uLobe_0 < (_S947 + pSpec_0))
                            {
                                float3 h_20 = sampleVndfAniso_0(woL_8, alphaX_1, _S727, u1_8, u2_8);
                                float woh_3 = dot(woL_8, h_20);
                                float3 wiL_19 = float3((2.0f * woh_3))  * h_20 - woL_8;

                                float3 _S951 = float3((fresnelDielectric_0(woh_3, ior_4) / fSel_4 * G1Aniso_0(wiL_19, alphaX_1, _S727) * coatBaseScale_0)) ;

#line 3509
                                ok_0 = (wiL_19.z) > 0.0f;

#line 3509
                                wiL_7 = wiL_19;

#line 3509
                                lobeCls_0 = 1U;

#line 3509
                                w_15 = _S951;

#line 3503
                            }
                            else
                            {

#line 3513
                                float3 _S952 = cosineLocal_0(u1_8, u2_8);
                                float3 _S953 = albedo_8 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3514
                                ok_0 = true;

#line 3514
                                wiL_7 = _S952;

#line 3514
                                lobeCls_0 = 0U;

#line 3514
                                w_15 = _S953;

#line 3503
                            }

#line 3503
                            refracted_1 = false;

#line 3482
                        }

#line 3474
                    }

#line 3468
                }

#line 3460
            }

#line 3449
        }
        else
        {

#line 3522
            if(layeredBsdfCompiled_0)
            {
                if(_S929)
                {

#line 3524
                    if(((&surf_3)->coat_0) > 0.0f)
                    {

#line 3524
                        guidedUsed_0 = true;

#line 3524
                    }
                    else
                    {

#line 3524
                        guidedUsed_0 = ((&surf_3)->sheenP_0) > 0.0f;

#line 3524
                    }

#line 3524
                }
                else
                {

#line 3524
                    guidedUsed_0 = false;

#line 3524
                }

#line 3524
                float2 qLayer_0;
                if(guidedUsed_0)
                {

#line 3525
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

#line 3525
                }
                else
                {

#line 3525
                    qLayer_0 = float2(1.0f, 1.0f);

#line 3525
                }

                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 3527
                    if(_S929)
                    {

#line 3527
                        qFinal_0 = qLayer_0.x;

#line 3527
                    }
                    else
                    {

#line 3527
                        float _S954 = Rng_next_0(&rng_6);

#line 3527
                        qFinal_0 = _S954;

#line 3527
                    }

#line 3527
                }
                else
                {

#line 3527
                    qFinal_0 = 1.0f;

#line 3527
                }
                if(((&surf_3)->sheenP_0) > 0.0f)
                {

#line 3528
                    if(_S929)
                    {

#line 3528
                        us_0 = qLayer_0.y;

#line 3528
                    }
                    else
                    {

#line 3528
                        float _S955 = Rng_next_0(&rng_6);

#line 3528
                        us_0 = _S955;

#line 3528
                    }

#line 3528
                }
                else
                {

#line 3528
                    us_0 = 1.0f;

#line 3528
                }

#line 3522
            }
            else
            {

#line 3522
                qFinal_0 = 1.0f;

#line 3522
                us_0 = 1.0f;

#line 3522
            }

#line 3530
            if(layeredBsdfCompiled_0)
            {

#line 3530
                guidedUsed_0 = qFinal_0 < ((&surf_3)->coatP_0);

#line 3530
            }
            else
            {

#line 3530
                guidedUsed_0 = false;

#line 3530
            }

#line 3530
            if(guidedUsed_0)
            {
                float3 h_21 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_8, u2_8);
                float woh_4 = dot(woL_8, h_21);
                float3 wiL_20 = float3((2.0f * woh_4))  * h_21 - woL_8;
                float _S956 = wiL_20.z;
                float3 _S957 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S956, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3536
                ok_0 = _S956 > 0.0f;

#line 3536
                refracted_1 = false;

#line 3536
                wiL_7 = wiL_20;

#line 3536
                lobeCls_0 = 1U;

#line 3536
                w_15 = _S957;

#line 3530
            }
            else
            {

#line 3538
                if(layeredBsdfCompiled_0)
                {

#line 3538
                    refracted_0 = us_0 < ((&surf_3)->sheenP_0);

#line 3538
                }
                else
                {

#line 3538
                    refracted_0 = false;

#line 3538
                }

#line 3538
                if(refracted_0)
                {

                    float3 wiL_21 = cosineLocal_0(u1_8, u2_8);

                    float _S958 = wiL_21.z;

#line 3543
                    float3 _S959 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S958, normalize(woL_8 + wiL_21).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S958 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3543
                    ok_0 = true;

#line 3543
                    refracted_1 = false;

#line 3543
                    wiL_7 = wiL_21;

#line 3543
                    lobeCls_0 = 1U;

#line 3543
                    w_15 = _S959;

#line 3538
                }
                else
                {

#line 3545
                    if(lobe_0 < metallic_5)
                    {
                        if(layeredBsdfCompiled_0)
                        {

#line 3547
                            wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S727, u1_8, u2_8);

#line 3547
                        }
                        else
                        {

#line 3547
                            wiL_7 = sampleVndf_0(woL_8, _S727, u1_8, u2_8);

#line 3547
                        }
                        float woh_5 = dot(woL_8, wiL_7);
                        float3 wiL_22 = float3((2.0f * woh_5))  * wiL_7 - woL_8;
                        float _S960 = wiL_22.z;

#line 3550
                        bool _S961 = _S960 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_8, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3552
                            _S785 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3552
                        }
                        else
                        {

#line 3552
                            _S785 = false;

#line 3552
                        }

#line 3552
                        if(_S785)
                        {

#line 3552
                            w_15 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 1.0f, albedo_8), float3((&surf_3)->iridescence_0) );

#line 3552
                        }
                        else
                        {

#line 3552
                            w_15 = fM_0;

#line 3552
                        }

                        if(layeredBsdfCompiled_0)
                        {

#line 3554
                            g1_0 = G1Aniso_0(wiL_22, alphaX_1, _S727);

#line 3554
                        }
                        else
                        {

#line 3554
                            g1_0 = G1_0(max(_S960, 0.0f), _S727);

#line 3554
                        }
                        float _S962 = woL_8.z;

#line 3555
                        thread Surface_0 _S963 = surf_3;

#line 3555
                        float3 _S964 = multiscatterFactor_0(&_S963, _S962, kernelContext_54);

#line 3555
                        float3 _S965 = w_15 * _S964 * float3(g1_0)  * float3(coatBaseScale_0) ;

#line 3555
                        ok_0 = _S961;

#line 3555
                        refracted_1 = false;

#line 3555
                        wiL_7 = wiL_22;

#line 3555
                        lobeCls_0 = 1U;

#line 3555
                        w_15 = _S965;

#line 3545
                    }
                    else
                    {

#line 3557
                        if(transmissionCompiled_0)
                        {

#line 3557
                            _S785 = lobe_0 < (metallic_5 + (1.0f - metallic_5) * transmission_2);

#line 3557
                        }
                        else
                        {

#line 3557
                            _S785 = false;

#line 3557
                        }

#line 3557
                        if(_S785)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3559
                                wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S727, u1_8, u2_8);

#line 3559
                            }
                            else
                            {

#line 3559
                                wiL_7 = sampleVndf_0(woL_8, _S727, u1_8, u2_8);

#line 3559
                            }
                            float woh_6 = dot(woL_8, wiL_7);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_3);
                            if(layeredBsdfCompiled_0)
                            {

#line 3562
                                ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3562
                            }
                            else
                            {

#line 3562
                                ok_0 = false;

#line 3562
                            }
                            if(ok_0)
                            {

#line 3563
                                w_15 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_8), float3((&surf_3)->iridescence_0) );

#line 3563
                            }
                            else
                            {

#line 3563
                                w_15 = float3(fDie_0) ;

#line 3563
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_23 = float3((2.0f * woh_6))  * wiL_7 - woL_8;
                                float _S966 = wiL_23.z;

#line 3568
                                bool _S967 = _S966 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3569
                                    g1_0 = G1Aniso_0(wiL_23, alphaX_1, _S727);

#line 3569
                                }
                                else
                                {

#line 3569
                                    g1_0 = G1_0(max(_S966, 0.0f), _S727);

#line 3569
                                }
                                float3 _S968 = w_15 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((g1_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3570
                                ok_1 = _S967;

#line 3570
                                refracted_1 = false;

#line 3570
                                wiL_8 = wiL_23;

#line 3570
                                lobeCls_0 = 1U;

#line 3570
                                w_16 = _S968;

#line 3565
                            }
                            else
                            {

#line 3574
                                float r_14 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_14 * r_14 * (1.0f - woh_6 * woh_6);
                                float3 wiL_24 = - woL_8 * float3(r_14)  + float3((r_14 * woh_6 - sqrt(max(k_9, 0.0f))))  * wiL_7;
                                float _S969 = wiL_24.z;

#line 3577
                                if(_S969 < 0.0f)
                                {

#line 3577
                                    ok_1 = k_9 > 0.0f;

#line 3577
                                }
                                else
                                {

#line 3577
                                    ok_1 = false;

#line 3577
                                }



                                if(layeredBsdfCompiled_0)
                                {

#line 3581
                                    g1_0 = G1Aniso_0(wiL_24, alphaX_1, _S727);

#line 3581
                                }
                                else
                                {

#line 3581
                                    g1_0 = G1_0(max(abs(_S969), 0.0f), _S727);

#line 3581
                                }
                                float3 _S970 = albedo_8 * ((float3(1.0f)  - w_15) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((g1_0 * r_14 * r_14 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3582
                                refracted_1 = true;

#line 3582
                                wiL_8 = wiL_24;

#line 3582
                                lobeCls_0 = 2U;

#line 3582
                                w_16 = _S970;

#line 3565
                            }

#line 3565
                            ok_0 = ok_1;

#line 3565
                            wiL_7 = wiL_8;

#line 3565
                            w_15 = w_16;

#line 3557
                        }
                        else
                        {

#line 3585
                            if(u3_1 < fSel_4)
                            {
                                if(layeredBsdfCompiled_0)
                                {

#line 3587
                                    wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S727, u1_8, u2_8);

#line 3587
                                }
                                else
                                {

#line 3587
                                    wiL_7 = sampleVndf_0(woL_8, _S727, u1_8, u2_8);

#line 3587
                                }
                                float woh_7 = dot(woL_8, wiL_7);
                                float3 wiL_25 = float3((2.0f * woh_7))  * wiL_7 - woL_8;
                                float _S971 = wiL_25.z;

#line 3590
                                bool _S972 = _S971 > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, ior_4)) ;
                                if(layeredBsdfCompiled_0)
                                {

#line 3592
                                    ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3592
                                }
                                else
                                {

#line 3592
                                    ok_0 = false;

#line 3592
                                }

#line 3592
                                if(ok_0)
                                {

#line 3592
                                    w_15 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_8), float3((&surf_3)->iridescence_0) );

#line 3592
                                }
                                else
                                {

#line 3592
                                    w_15 = fD_0;

#line 3592
                                }

                                if(layeredBsdfCompiled_0)
                                {

#line 3594
                                    g1_0 = G1Aniso_0(wiL_25, alphaX_1, _S727);

#line 3594
                                }
                                else
                                {

#line 3594
                                    g1_0 = G1_0(max(_S971, 0.0f), _S727);

#line 3594
                                }
                                float3 _S973 = w_15 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((g1_0 * coatBaseScale_0)) ;

#line 3595
                                ok_0 = _S972;

#line 3595
                                wiL_7 = wiL_25;

#line 3595
                                lobeCls_0 = 1U;

#line 3595
                                w_15 = _S973;

#line 3585
                            }
                            else
                            {

#line 3599
                                float3 _S974 = cosineLocal_0(u1_8, u2_8);
                                float3 _S975 = albedo_8 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3600
                                ok_0 = true;

#line 3600
                                wiL_7 = _S974;

#line 3600
                                lobeCls_0 = 0U;

#line 3600
                                w_15 = _S975;

#line 3585
                            }

#line 3585
                            refracted_1 = false;

#line 3557
                        }

#line 3545
                    }

#line 3538
                }

#line 3530
            }

#line 3449
        }

#line 3607
        if(hasGuideCell_0)
        {


            float _S976 = Rng_next_0(&rng_6);

#line 3611
            if(_S976 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_0 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_8, u2_8, &gPdf_0);
                float _S977 = dot(wiW_0, n_23);

#line 3616
                float3 gWiL_0 = float3(dot(wiW_0, T_2), dot(wiW_0, B_2), _S977);
                if(_S977 <= 9.9999997473787516e-05f)
                {

#line 3617
                    guidedUsed_0 = true;

#line 3617
                }
                else
                {

#line 3617
                    guidedUsed_0 = (dot(wiW_0, ng_2)) <= 0.0f;

#line 3617
                }

#line 3617
                if(guidedUsed_0)
                {

#line 3617
                    lobeCls_1 = lobeCls_0;

#line 3617
                    refracted_0 = refracted_1;

#line 3617
                    qFinal_0 = 0.0f;

#line 3617
                    wiL_8 = wiL_7;

#line 3617
                    w_16 = w_15;

#line 3617
                }
                else
                {

#line 3617
                    thread Surface_0 _S978 = surf_3;

#line 3617
                    float _S979 = reflectivePdf_0(&_S978, woL_8, gWiL_0);

#line 3627
                    float qFinal_1 = 0.5f * _S979 + 0.5f * gPdf_0;

#line 3627
                    thread Surface_0 _S980 = surf_3;

#line 3627
                    Lobes_0 _S981 = evalLobes_0(&_S980, woL_8, gWiL_0, kernelContext_54);

                    float3 _S982 = (_S981.diffuse_0 + _S981.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3629
                    lobeCls_1 = 0U;

#line 3629
                    refracted_0 = false;

#line 3629
                    qFinal_0 = qFinal_1;

#line 3629
                    wiL_8 = gWiL_0;

#line 3629
                    w_16 = _S982;

#line 3617
                }

#line 3617
                ok_1 = !guidedUsed_0;

#line 3611
            }
            else
            {

#line 3633
                if(ok_0)
                {

#line 3633
                    guidedUsed_0 = !refracted_1;

#line 3633
                }
                else
                {

#line 3633
                    guidedUsed_0 = false;

#line 3633
                }

#line 3633
                if(guidedUsed_0)
                {

                    float3 wiW_1 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_23);

#line 3636
                    thread Surface_0 _S983 = surf_3;

#line 3636
                    float _S984 = reflectivePdf_0(&_S983, woL_8, wiL_7);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_1);
                    float qFinal_2 = 0.5f * _S984 + 0.5f * gPdf_1;

#line 3639
                    thread Surface_0 _S985 = surf_3;

#line 3639
                    Lobes_0 _S986 = evalLobes_0(&_S985, woL_8, wiL_7, kernelContext_54);

                    float3 _S987 = (_S986.diffuse_0 + _S986.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3641
                    qFinal_0 = qFinal_2;

#line 3641
                    w_16 = _S987;

#line 3633
                }
                else
                {

#line 3633
                    qFinal_0 = 0.0f;

#line 3633
                    w_16 = w_15;

#line 3633
                }

#line 3633
                ok_1 = ok_0;

#line 3633
                lobeCls_1 = lobeCls_0;

#line 3633
                refracted_0 = refracted_1;

#line 3633
                wiL_8 = wiL_7;

#line 3611
            }

#line 3611
            guidedUsed_0 = true;

#line 3607
        }
        else
        {

#line 3607
            ok_1 = ok_0;

#line 3607
            lobeCls_1 = lobeCls_0;

#line 3607
            refracted_0 = refracted_1;

#line 3607
            guidedUsed_0 = false;

#line 3607
            qFinal_0 = 0.0f;

#line 3607
            wiL_8 = wiL_7;

#line 3607
            w_16 = w_15;

#line 3607
        }

#line 3646
        if(!ok_1)
        {

#line 3646
            lambda_1 = lambda_2;

#line 3646
            alive_0 = false;

#line 3646
            thr_1 = thr_5;
            break;
        }

#line 3648
        if(_S617)
        {

#line 3648
            cls_6 = lobeCls_1;

#line 3648
        }
        else
        {

#line 3648
            cls_6 = cls_5;

#line 3648
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 3651
            us_0 = 0.0f;

#line 3651
        }
        else
        {

#line 3651
            if(guidedUsed_0)
            {

#line 3651
                us_0 = qFinal_0;

#line 3651
            }
            else
            {

#line 3651
                thread Surface_0 _S988 = surf_3;

#line 3651
                float _S989 = reflectivePdf_0(&_S988, woL_8, wiL_8);

#line 3651
                us_0 = _S989;

#line 3651
            }

#line 3651
        }

#line 3651
        st_2->qPrev_0 = us_0;
        st_2->prevInst_0 = _S615 + 1U;

        float3 dir_13 = normalize(float3(wiL_8.x)  * T_2 + float3(wiL_8.y)  * B_2 + float3(wiL_8.z)  * n_23);

        float side_0 = dot(dir_13, ng_2);
        if(refracted_0)
        {

#line 3657
            _S785 = side_0 >= 0.0f;

#line 3657
        }
        else
        {

#line 3657
            _S785 = side_0 <= 0.0f;

#line 3657
        }

#line 3657
        if(_S785)
        {

#line 3657
            dir_12 = dir_13;

#line 3657
            cls_5 = cls_6;

#line 3657
            lambda_1 = lambda_2;

#line 3657
            alive_0 = false;

#line 3657
            thr_1 = thr_5;
            break;
        }

#line 3659
        if(side_0 > 0.0f)
        {

#line 3659
            sTr_1 = p_24;

#line 3659
        }
        else
        {

#line 3659
            sTr_1 = offsetRayT_0(hit_2, - ng_2, _S632);

#line 3659
        }
        float3 thr_7 = thr_5 * w_16;

        if(depth_4 >= (kernelContext_54->params_0)[int(82)])
        {
            float pr_2 = clamp(max(thr_7.x, max(thr_7.y, thr_7.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S990 = Rng_next_0(&rng_6);

#line 3665
            if(_S990 > pr_2)
            {

#line 3665
                org_10 = sTr_1;

#line 3665
                dir_12 = dir_13;

#line 3665
                cls_5 = cls_6;

#line 3665
                lambda_1 = lambda_2;

#line 3665
                alive_0 = false;

#line 3665
                thr_1 = thr_7;
                break;
            }

#line 3666
            thr_1 = thr_7 / float3(pr_2) ;

#line 3662
        }
        else
        {

#line 3662
            thr_1 = thr_7;

#line 3662
        }

#line 2001
        uint _S991 = once_0 + 1U;

#line 2001
        org_10 = sTr_1;

#line 2001
        dir_12 = dir_13;

#line 2001
        cls_5 = cls_6;

#line 2001
        lambda_1 = lambda_2;

#line 2001
        once_0 = _S991;

#line 2001
    }

#line 3670
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_10;
    st_2->dir_0 = dir_12;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->lambda_0 = lambda_1;
    if(depth_4 == 0U)
    {

#line 3676
        _S564 = st_2->gi_0;

#line 3676
    }
    else
    {

#line 3676
        _S564 = false;

#line 3676
    }

#line 3676
    if(_S564)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 3679
        k_7 = 0U;
        for(;;)
        {

#line 3680
            if(k_7 < 3U)
            {
            }
            else
            {

#line 3680
                break;
            }
            *(kernelContext_54->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_54->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3680
            k_7 = k_7 + 1U;

#line 3680
        }

#line 3685
        *(kernelContext_54->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3676
    }

#line 3687
    return alive_0;
}



bool shadePathGuided_0(PathState_0 thread* st_3, const Hit_0 thread* hq_1, uint depth_5, uint pixel_11, uint sampleIdx_2, uint device* guideGrid_2, uint device* sceneExt_9, KernelContext_0 thread* kernelContext_55)
{
    thread ShadowRay_0 unusedShadow_0;

#line 3694
    bool _S992 = shadePathCoreGuided_0(st_3, hq_1, depth_5, pixel_11, sampleIdx_2, &unusedShadow_0, guideGrid_2, sceneExt_9, kernelContext_55);
    return _S992;
}


#line 3735
float3 giFinish_0(float3 pathTotal_0, uint pixel_12, KernelContext_0 thread* kernelContext_56)
{
    uint co_3 = restirBase_0(pixel_12, kernelContext_56->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_12);
    float wsum_5 = *(kernelContext_56->restir_0+so_3);
    float m_1 = *(kernelContext_56->restir_0+(so_3 + 1U)) + 1.0f;
    float _S993 = *(kernelContext_56->restir_0+(so_3 + 2U));
    float3 _S994 = float3(*(kernelContext_56->restir_0+(so_3 + 3U)), *(kernelContext_56->restir_0+(so_3 + 4U)), *(kernelContext_56->restir_0+(so_3 + 5U)));
    float3 _S995 = float3(*(kernelContext_56->restir_0+(so_3 + 6U)), *(kernelContext_56->restir_0+(so_3 + 7U)), *(kernelContext_56->restir_0+(so_3 + 8U)));
    float3 _S996 = float3(*(kernelContext_56->restir_0+(so_3 + 9U)), *(kernelContext_56->restir_0+(so_3 + 10U)), *(kernelContext_56->restir_0+(so_3 + 11U)));
    float3 _S997 = float3(*(kernelContext_56->restir_0+(so_3 + 12U)), *(kernelContext_56->restir_0+(so_3 + 13U)), *(kernelContext_56->restir_0+(so_3 + 14U)));
    float _S998 = *(kernelContext_56->restir_0+(so_3 + 15U));

#line 3746
    float _S999 = *(kernelContext_56->restir_0+(so_3 + 16U));

#line 3746
    float _S1000 = *(kernelContext_56->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_56->restir_0+(so_3 + 18U)), *(kernelContext_56->restir_0+(so_3 + 19U)), *(kernelContext_56->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_56->restir_0+(so_3 + 21U));

#line 3748
    bool own_0;
    if((as_type<uint>((*(kernelContext_56->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 3749
        own_0 = qPrev_1 > 0.0f;

#line 3749
    }
    else
    {

#line 3749
        own_0 = false;

#line 3749
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 3750
    float pSel_2;

#line 3750
    float wsum_6;

#line 3750
    float W_1;

#line 3750
    float3 lSel_2;

#line 3750
    float3 cSel_2;

#line 3750
    float3 xSel_2;

#line 3750
    float3 nSel_2;

#line 3750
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
            (&r_15)->state_0 = pcg_0(pixel_12 ^ (pcg_0(kernelContext_56->params_0[int(6)] * 2246822507U + 4660U + kernelContext_56->params_0[int(43)] * 1759714724U)));
            float _S1001 = Rng_next_0(&r_15);

#line 3762
            if((_S1001 * wsum_7) < wOwn_0)
            {


                float3 _S1002 = float3(*(kernelContext_56->restir_0+(co_3 + 16U)), *(kernelContext_56->restir_0+(co_3 + 17U)), *(kernelContext_56->restir_0+(co_3 + 18U)));
                float3 _S1003 = float3(*(kernelContext_56->restir_0+(co_3 + 19U)), *(kernelContext_56->restir_0+(co_3 + 20U)), *(kernelContext_56->restir_0+(co_3 + 21U)));
                if(_S998 > 9.9999997473787516e-05f)
                {

#line 3768
                    pSel_2 = giTotal_0.x / _S998;

#line 3768
                }
                else
                {

#line 3768
                    pSel_2 = 0.0f;

#line 3768
                }

#line 3768
                if(_S999 > 9.9999997473787516e-05f)
                {

#line 3768
                    wsum_6 = giTotal_0.y / _S999;

#line 3768
                }
                else
                {

#line 3768
                    wsum_6 = 0.0f;

#line 3768
                }

#line 3768
                if(_S1000 > 9.9999997473787516e-05f)
                {

#line 3768
                    W_1 = giTotal_0.z / _S1000;

#line 3768
                }
                else
                {

#line 3768
                    W_1 = 0.0f;

#line 3768
                }

#line 3768
                float3 _S1004 = float3(pSel_2, wsum_6, W_1);

#line 3768
                pSel_2 = pOwn_0;

#line 3768
                lSel_2 = _S1004;

#line 3768
                cSel_2 = cOwn_0;

#line 3768
                xSel_2 = _S1002;

#line 3768
                nSel_2 = _S1003;

#line 3762
            }
            else
            {

#line 3762
                pSel_2 = _S993;

#line 3762
                lSel_2 = _S997;

#line 3762
                cSel_2 = _S994;

#line 3762
                xSel_2 = _S995;

#line 3762
                nSel_2 = _S996;

#line 3762
            }

#line 3762
            wsum_6 = wsum_7;

#line 3756
        }
        else
        {

#line 3756
            pSel_2 = _S993;

#line 3756
            lSel_2 = _S997;

#line 3756
            cSel_2 = _S994;

#line 3756
            xSel_2 = _S995;

#line 3756
            nSel_2 = _S996;

#line 3756
            wsum_6 = wsum_5;

#line 3756
        }

#line 3756
        result_0 = d0_0;

#line 3752
    }
    else
    {

#line 3773
        float3 result_1 = d0_0 + giTotal_0;

#line 3773
        pSel_2 = _S993;

#line 3773
        lSel_2 = _S997;

#line 3773
        cSel_2 = _S994;

#line 3773
        xSel_2 = _S995;

#line 3773
        nSel_2 = _S996;

#line 3773
        wsum_6 = wsum_5;

#line 3773
        result_0 = result_1;

#line 3752
    }

#line 3778
    if(pSel_2 > 0.0f)
    {

#line 3778
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 3778
    }
    else
    {

#line 3778
        W_1 = 0.0f;

#line 3778
    }
    if(!isfinite(W_1))
    {

#line 3779
        own_0 = true;

#line 3779
    }
    else
    {

#line 3779
        own_0 = W_1 < 0.0f;

#line 3779
    }

#line 3779
    if(own_0)
    {

#line 3779
        own_0 = true;

#line 3779
    }
    else
    {

#line 3779
        own_0 = any(isnan(lSel_2));

#line 3779
    }

#line 3779
    if(own_0)
    {

#line 3779
        own_0 = true;

#line 3779
    }
    else
    {

#line 3779
        own_0 = any(isinf(lSel_2));

#line 3779
    }

#line 3779
    if(own_0)
    {


        float3 _S1005 = float3(0.0f) ;

#line 3783
        W_1 = 0.0f;

#line 3783
        lSel_2 = _S1005;

#line 3783
        pSel_2 = 0.0f;

#line 3779
    }

#line 3785
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 3785
    uint k_10 = 0U;
    for(;;)
    {

#line 3786
        if(k_10 < 3U)
        {
        }
        else
        {

#line 3786
            break;
        }
        *(kernelContext_56->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_56->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_56->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 3786
        k_10 = k_10 + 1U;

#line 3786
    }

#line 3792
    *(kernelContext_56->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_56->restir_0+(co_3 + 26U)) = m_1;
    float device* _S1006 = kernelContext_56->restir_0+(co_3 + 27U);

#line 3794
    if(pSel_2 > 0.0f)
    {

#line 3794
        k_10 = 1U;

#line 3794
    }
    else
    {

#line 3794
        k_10 = 0U;

#line 3794
    }

#line 3794
    *_S1006 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_4, uint pixel_13, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_57)
{

#line 3800
    Parts_0 _S1007 = st_4->parts_0;

#line 3800
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 3803
        visLit_1 = st_4->visLit_0;

#line 3803
    }
    else
    {

#line 3803
        visLit_1 = 0.0f;

#line 3803
    }

#line 3803
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 3804
        visTotal_1 = st_4->visTotal_0;

#line 3804
    }
    else
    {

#line 3804
        visTotal_1 = 0.0f;

#line 3804
    }

#line 3804
    float3 _S1008 = (&st_4->parts_0)->total_0;

#line 3804
    bool _S1009;

    if(restirCompiled_0)
    {

#line 3806
        _S1009 = st_4->gi_0;

#line 3806
    }
    else
    {

#line 3806
        _S1009 = false;

#line 3806
    }

#line 3806
    float3 radiance_0;

#line 3806
    if(_S1009)
    {


        if((st_4->lambda_0) >= 0.0f)
        {

#line 3811
            *(kernelContext_57->restir_0+(restirScratch_0(pixel_13) + 22U)) = (as_type<float>((0U)));

#line 3810
        }

#line 3810
        float3 _S1010 = giFinish_0(_S1008, pixel_13, kernelContext_57);

#line 3810
        radiance_0 = _S1010;

#line 3806
    }
    else
    {

#line 3806
        radiance_0 = _S1008;

#line 3806
    }

#line 3814
    if(any(isnan(radiance_0)))
    {

#line 3814
        _S1009 = true;

#line 3814
    }
    else
    {

#line 3814
        _S1009 = any(isinf(radiance_0));

#line 3814
    }

#line 3814
    Parts_0 parts_1;

#line 3814
    if(_S1009)
    {
        float3 _S1011 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 3817
            (&parts_1)->total_0 = _S1011;

#line 3817
            (&parts_1)->directDiffuse_0 = _S1011;

#line 3817
            (&parts_1)->indirectDiffuse_0 = _S1011;

#line 3817
            (&parts_1)->specular_0 = _S1011;

#line 3817
            (&parts_1)->transmission_0 = _S1011;

#line 3817
            (&parts_1)->emission_0 = _S1011;

#line 3817
            visLit_1 = 0.0f;

#line 3817
            visTotal_1 = 0.0f;

#line 3817
        }
        else
        {

#line 3817
            parts_1 = _S1007;

#line 3817
        }

#line 3817
        radiance_0 = _S1011;

#line 3814
    }
    else
    {

#line 3814
        parts_1 = _S1007;

#line 3814
    }

#line 3825
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_57->params_0[int(32)] != 0U)
    {
        float l_11 = lum_0(radiance_0);
        uint _S1012 = 3U * pixel_13;

#line 3829
        float device* _S1013 = kernelContext_57->pixelStats_0+_S1012;

#line 3829
        *_S1013 = *_S1013 + 1.0f;
        float device* _S1014 = kernelContext_57->pixelStats_0+(_S1012 + 1U);

#line 3830
        *_S1014 = *_S1014 + l_11;
        float device* _S1015 = kernelContext_57->pixelStats_0+(_S1012 + 2U);

#line 3831
        *_S1015 = *_S1015 + l_11 * l_11;

#line 3826
    }

#line 3834
    if(lightingCompiled_0)
    {

#line 3834
        _S1009 = kernelContext_57->params_0[int(28)] != 0U;

#line 3834
    }
    else
    {

#line 3834
        _S1009 = false;

#line 3834
    }

#line 3834
    if(_S1009)
    {
        uint lo_1 = 89U * pixel_13;

#line 3802
        Parts_0 _S1016 = parts_1;

#line 3837
        float3 _S1017 = float3(0.0f) ;

#line 3837
        if(any((parts_1.directDiffuse_0) != _S1017))
        {
            float device* _S1018 = kernelContext_57->lighting_0+lo_1;

#line 3839
            *_S1018 = *_S1018 + _S1016.directDiffuse_0.x;
            float device* _S1019 = kernelContext_57->lighting_0+(lo_1 + 1U);

#line 3840
            *_S1019 = *_S1019 + _S1016.directDiffuse_0.y;
            float device* _S1020 = kernelContext_57->lighting_0+(lo_1 + 2U);

#line 3841
            *_S1020 = *_S1020 + _S1016.directDiffuse_0.z;

#line 3837
        }

#line 3802
        Parts_0 _S1021 = parts_1;

#line 3843
        if(any((parts_1.indirectDiffuse_0) != _S1017))
        {
            float device* _S1022 = kernelContext_57->lighting_0+(lo_1 + 3U);

#line 3845
            *_S1022 = *_S1022 + _S1021.indirectDiffuse_0.x;
            float device* _S1023 = kernelContext_57->lighting_0+(lo_1 + 4U);

#line 3846
            *_S1023 = *_S1023 + _S1021.indirectDiffuse_0.y;
            float device* _S1024 = kernelContext_57->lighting_0+(lo_1 + 5U);

#line 3847
            *_S1024 = *_S1024 + _S1021.indirectDiffuse_0.z;

#line 3843
        }

#line 3802
        Parts_0 _S1025 = parts_1;

#line 3849
        if(any((parts_1.specular_0) != _S1017))
        {
            float device* _S1026 = kernelContext_57->lighting_0+(lo_1 + 6U);

#line 3851
            *_S1026 = *_S1026 + _S1025.specular_0.x;
            float device* _S1027 = kernelContext_57->lighting_0+(lo_1 + 7U);

#line 3852
            *_S1027 = *_S1027 + _S1025.specular_0.y;
            float device* _S1028 = kernelContext_57->lighting_0+(lo_1 + 8U);

#line 3853
            *_S1028 = *_S1028 + _S1025.specular_0.z;

#line 3849
        }

#line 3802
        Parts_0 _S1029 = parts_1;

#line 3855
        if(any((parts_1.transmission_0) != _S1017))
        {
            float device* _S1030 = kernelContext_57->lighting_0+(lo_1 + 9U);

#line 3857
            *_S1030 = *_S1030 + _S1029.transmission_0.x;
            float device* _S1031 = kernelContext_57->lighting_0+(lo_1 + 10U);

#line 3858
            *_S1031 = *_S1031 + _S1029.transmission_0.y;
            float device* _S1032 = kernelContext_57->lighting_0+(lo_1 + 11U);

#line 3859
            *_S1032 = *_S1032 + _S1029.transmission_0.z;

#line 3855
        }

#line 3802
        Parts_0 _S1033 = parts_1;

#line 3861
        if(any((parts_1.emission_0) != _S1017))
        {
            float device* _S1034 = kernelContext_57->lighting_0+(lo_1 + 12U);

#line 3863
            *_S1034 = *_S1034 + _S1033.emission_0.x;
            float device* _S1035 = kernelContext_57->lighting_0+(lo_1 + 13U);

#line 3864
            *_S1035 = *_S1035 + _S1033.emission_0.y;
            float device* _S1036 = kernelContext_57->lighting_0+(lo_1 + 14U);

#line 3865
            *_S1036 = *_S1036 + _S1033.emission_0.z;

#line 3861
        }

#line 3867
        if(visLit_1 != 0.0f)
        {

#line 3868
            float device* _S1037 = kernelContext_57->lighting_0+(lo_1 + 15U);

#line 3868
            *_S1037 = *_S1037 + visLit_1;

#line 3867
        }

        if(visTotal_1 != 0.0f)
        {

#line 3870
            float device* _S1038 = kernelContext_57->lighting_0+(lo_1 + 16U);

#line 3870
            *_S1038 = *_S1038 + visTotal_1;

#line 3869
        }

#line 3834
    }

#line 3872
    return;
}


#line 14 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* restir_2 [[buffer(19)]], float device* vnormals_1 [[buffer(16)]], uint device* guideGrid_3 [[buffer(20)]], uint device* sceneExt_10 [[buffer(21)]])
{

#line 14
    thread KernelContext_0 kernelContext_58;

#line 14
    (&kernelContext_58)->params_0 = params_1;

#line 14
    (&kernelContext_58)->accum_0 = accum_1;

#line 14
    (&kernelContext_58)->pixelStats_0 = pixelStats_1;

#line 14
    (&kernelContext_58)->scene_0 = scene_1;

#line 14
    (&kernelContext_58)->lighting_0 = lighting_1;

#line 14
    (&kernelContext_58)->emitCdf_0 = emitCdf_1;

#line 14
    (&kernelContext_58)->lights_0 = lights_1;

#line 14
    (&kernelContext_58)->emitters_0 = emitters_1;

#line 14
    (&kernelContext_58)->envMarginal_0 = envMarginal_1;

#line 14
    (&kernelContext_58)->envCond_0 = envCond_1;

#line 14
    (&kernelContext_58)->envPixels_0 = envPixels_1;

#line 14
    (&kernelContext_58)->instances_0 = instances_1;

#line 14
    (&kernelContext_58)->materials_0 = materials_1;

#line 14
    (&kernelContext_58)->indices_0 = indices_1;

#line 14
    (&kernelContext_58)->positions_0 = positions_1;

#line 14
    (&kernelContext_58)->uvs_0 = uvs_1;

#line 14
    (&kernelContext_58)->texInfo_0 = texInfo_1;

#line 14
    (&kernelContext_58)->texHeap_0 = texHeap_1;

#line 14
    (&kernelContext_58)->restir_0 = restir_2;

#line 14
    (&kernelContext_58)->vnormals_0 = vnormals_1;

#line 14
    (&kernelContext_58)->guideGrid_0 = guideGrid_3;

#line 14
    (&kernelContext_58)->sceneExt_0 = sceneExt_10;

    uint _S1039 = tid_0.x;

#line 16
    bool ran_0;

#line 16
    if(_S1039 >= params_1[int(0)])
    {

#line 16
        ran_0 = true;

#line 16
    }
    else
    {

#line 16
        ran_0 = (tid_0.y) >= ((&kernelContext_58)->params_0)[int(1)];

#line 16
    }

#line 16
    if(ran_0)
    {

#line 17
        return;
    }

#line 18
    uint _S1040 = tid_0.y;

#line 18
    uint pixel_14 = _S1040 * (&kernelContext_58)->params_0[int(0)] + _S1039;
    uint o_19 = 3U * pixel_14;
    uint _S1041 = o_19 + 1U;

#line 20
    uint _S1042 = o_19 + 2U;

#line 20
    thread float3 accRad_1 = float3(*((&kernelContext_58)->accum_0+o_19), *((&kernelContext_58)->accum_0+_S1041), *((&kernelContext_58)->accum_0+_S1042));

#line 20
    ran_0 = false;

#line 20
    uint k_11 = 0U;

    for(;;)
    {

#line 22
        if(k_11 < ((&kernelContext_58)->params_0)[int(35)])
        {
        }
        else
        {

#line 22
            break;
        }

#line 22
        bool _S1043;

        if((&kernelContext_58)->params_0[int(32)] != 0U)
        {

#line 24
            bool _S1044 = pixelActive_0(pixel_14, &kernelContext_58);

#line 24
            _S1043 = !_S1044;

#line 24
        }
        else
        {

#line 24
            _S1043 = false;

#line 24
        }

#line 24
        if(_S1043)
        {

#line 25
            break;
        }

#line 26
        uint sampleIdx_3 = (&kernelContext_58)->params_0[int(6)] + k_11;

#line 26
        PathState_0 _S1045 = generatePathFor_0(_S1039, _S1040, sampleIdx_3, &kernelContext_58);
        thread PathState_0 st_5 = _S1045;

#line 27
        uint depth_6 = 0U;
        for(;;)
        {

#line 28
            if(depth_6 < ((&kernelContext_58)->params_0)[int(7)])
            {
            }
            else
            {

#line 28
                break;
            }

#line 28
            Hit_0 h_22;

            if(depth_6 == 0U)
            {

#line 30
                Hit_0 _S1046 = tracePrimary_0((&st_5)->org_0, (&st_5)->dir_0, &kernelContext_58);

#line 30
                h_22 = _S1046;

#line 30
            }
            else
            {

#line 30
                Hit_0 _S1047 = traceBounce_0((&st_5)->org_0, (&st_5)->dir_0, (&st_5)->cls_0, &kernelContext_58);

#line 30
                h_22 = _S1047;

#line 30
            }

#line 30
            thread Hit_0 _S1048 = h_22;

#line 30
            bool _S1049 = shadePathGuided_0(&st_5, &_S1048, depth_6, pixel_14, sampleIdx_3, (&kernelContext_58)->guideGrid_0, (&kernelContext_58)->sceneExt_0, &kernelContext_58);
            if(!_S1049)
            {

#line 32
                break;
            }

#line 28
            depth_6 = depth_6 + 1U;

#line 28
        }

#line 28
        thread PathState_0 _S1050 = st_5;

#line 28
        finishPathInto_0(&_S1050, pixel_14, &accRad_1, &kernelContext_58);

#line 22
        uint _S1051 = k_11 + 1U;

#line 22
        ran_0 = true;

#line 22
        k_11 = _S1051;

#line 22
    }

#line 37
    if(ran_0)
    {
        *((&kernelContext_58)->accum_0+o_19) = accRad_1.x;
        *((&kernelContext_58)->accum_0+_S1041) = accRad_1.y;
        *((&kernelContext_58)->accum_0+_S1042) = accRad_1.z;

#line 37
    }

#line 43
    return;
}

