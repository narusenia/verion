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


#line 3468
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 3468
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 3471
        return true;
    }

#line 3472
    uint _S2 = 3U * p_0;

#line 3472
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 3472
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 3474
        return true;
    }

#line 3475
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 3477
    float _S5 = pf_0(33U, kernelContext_1);

#line 3477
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
    float _S7 = q_0.y * fn_0;

#line 1177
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
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1200
    float _S10 = pf_0(2U, kernelContext_2);

#line 1200
    float _S11 = pf_0(105U, kernelContext_2);

#line 1200
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 1202
        float _S12 = pf_0(105U, kernelContext_2);

#line 1202
        pixelAspect_0 = _S12;

#line 1202
    }
    else
    {

#line 1202
        pixelAspect_0 = 1.0f;

#line 1202
    }
    float _S13 = float(fullW_0);

#line 1203
    float _S14 = float(fullH_0);

#line 1203
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 1204
    float _S16 = pf_0(39U, kernelContext_2);

#line 1204
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 1205
    float _S18 = pf_0(40U, kernelContext_2);

#line 1205
    float v_1 = (_S17 + _S18) * _S10;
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
    float _S19 = pf_0(3U, kernelContext_2);

#line 1207
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 1213
        float _S21 = pf_0(104U, kernelContext_2);

#line 1213
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 1214
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 1218
            lens_0 = lens_1;

#line 1218
            dc_0 = _S23;

#line 1214
        }
        else
        {

#line 1222
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 1222
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 1224
            lens_0 = lens_2;

#line 1224
            dc_0 = _S26;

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
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 1235
        float st_0 = _S28 * _S27;

#line 1235
        float _S29 = pf_0(9U, kernelContext_2);

#line 1235
        float _S30 = pf_0(13U, kernelContext_2);

#line 1235
        float _S31 = pf_0(17U, kernelContext_2);

#line 1242
        float3 _S32 = float3(_S29, _S30, _S31);

#line 1242
        float _S33 = pf_0(87U, kernelContext_2);

#line 1242
        float _S34 = pf_0(91U, kernelContext_2);

#line 1242
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 1241
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 1241
        float _S37 = pf_0(10U, kernelContext_2);

#line 1241
        float _S38 = pf_0(14U, kernelContext_2);

#line 1241
        float _S39 = pf_0(18U, kernelContext_2);

#line 1247
        float3 _S40 = float3(_S37, _S38, _S39);

#line 1247
        float _S41 = pf_0(88U, kernelContext_2);

#line 1247
        float _S42 = pf_0(92U, kernelContext_2);

#line 1247
        float _S43 = pf_0(96U, kernelContext_2);

#line 1246
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 1246
        float _S44 = pf_0(11U, kernelContext_2);

#line 1246
        float _S45 = pf_0(15U, kernelContext_2);

#line 1246
        float _S46 = pf_0(19U, kernelContext_2);

#line 1252
        float3 _S47 = float3(_S44, _S45, _S46);

#line 1252
        float _S48 = pf_0(89U, kernelContext_2);

#line 1252
        float _S49 = pf_0(93U, kernelContext_2);

#line 1252
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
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
            uint _S51 = 4U * r_1;

#line 1266
            uint _S52 = 8U + _S51;

#line 1266
            uint _S53 = 9U + _S51;

#line 1266
            uint _S54 = 10U + _S51;

#line 1266
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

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

#line 1287
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 1287
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 1287
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 1287
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 1287
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 1287
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 1157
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


#line 1291 "shaders/include/pt_core.slang"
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

#line 1300
        bool _S56 = ((&q_1)->next());

#line 1300
        if(_S56)
        {
        }
        else
        {

#line 1300
            break;
        }

#line 1300
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1302
    bool _S58 = _S57 == 1U;

#line 1302
    (&h_1)->hit_0 = _S58;

#line 1302
    uint _S59;
    if(_S58)
    {

#line 1303
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 1303
        _S59 = _S60;

#line 1303
    }
    else
    {

#line 1303
        _S59 = 0U;

#line 1303
    }

#line 1303
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 1304
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 1304
        _S59 = _S61;

#line 1304
    }
    else
    {

#line 1304
        _S59 = 0U;

#line 1304
    }

#line 1304
    (&h_1)->prim_0 = _S59;

#line 1304
    float _S62;
    if((&h_1)->hit_0)
    {

#line 1305
        float _S63 = ((&q_1)->get_committed_distance());

#line 1305
        _S62 = _S63;

#line 1305
    }
    else
    {

#line 1305
        _S62 = 0.0f;

#line 1305
    }

#line 1305
    (&h_1)->t_0 = _S62;

#line 1305
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 1306
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1306
        _S64 = _S65;

#line 1306
    }
    else
    {

#line 1306
        _S64 = float2(0.0f) ;

#line 1306
    }

#line 1306
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1327
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 1327
    float _S66 = pf_0(101U, kernelContext_4);

#line 1327
    float _S67 = pf_0(102U, kernelContext_4);

#line 1327
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1331
        _S68 = _S67 <= 0.0f;

#line 1331
    }
    else
    {

#line 1331
        _S68 = false;

#line 1331
    }

#line 1331
    if(_S68)
    {

#line 1331
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 1332
    float _S70 = pf_0(10U, kernelContext_4);

#line 1332
    float _S71 = pf_0(14U, kernelContext_4);

#line 1332
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1334
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1335
        tMin_1 = _S66 / _S73;

#line 1335
    }
    else
    {

#line 1335
        tMin_1 = 0.0f;

#line 1335
    }

#line 1335
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1336
        tMax_1 = _S67 / _S73;

#line 1336
    }
    else
    {

#line 1336
        tMax_1 = 1.00000001504746622e+30f;

#line 1336
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1340
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 1321
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 1321
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 1323
        rayMask_1 = 2U;

#line 1323
    }
    else
    {

#line 1323
        if(cls_1 == 1U)
        {

#line 1323
            rayMask_1 = 4U;

#line 1323
        }
        else
        {

#line 1323
            rayMask_1 = 8U;

#line 1323
        }

#line 1323
    }

#line 1323
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 72
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 64
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1568
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1568
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1956
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1959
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
    uint mi_0 = kernelContext_18->instances_0[_S109 + 2U] * 56U;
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


#line 1569 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1569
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


#line 912
float3 unpackOct16_0(uint packed_3)
{
    float x_2 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_1 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S136 = 1.0f - abs(x_2) - abs(y_1);

#line 916
    thread float3 n_3 = float3(x_2, y_1, _S136);
    if(_S136 < 0.0f)
    {

#line 917
        float _S137;

        if((n_3.x) >= 0.0f)
        {

#line 919
            _S137 = 1.0f;

#line 919
        }
        else
        {

#line 919
            _S137 = -1.0f;

#line 919
        }

#line 919
        float _S138;

#line 919
        if((n_3.y) >= 0.0f)
        {

#line 919
            _S138 = 1.0f;

#line 919
        }
        else
        {

#line 919
            _S138 = -1.0f;

#line 919
        }
        n_3.xy = (float2(1.0f)  - abs(n_3.yx)) * float2(_S137, _S138);

#line 917
    }

#line 922
    return normalize(n_3);
}


#line 945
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

#line 958
        return 0.0f;
    }

#line 958
    float3 _S139 = float3(0.5f) ;


    float r_3 = length(_S139 * (bmax_0 - bmin_0)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S139 * (bmin_0 + bmax_0) - p_5;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S140 = max(dist2_0, r_3 * r_3);



    bool _S141 = dist_0 > r_3;

#line 971
    float cosU_0;

#line 971
    float sinU_0;

#line 971
    if(_S141)
    {
        float _S142 = min(r_3 * invDist_0, 1.0f);

#line 973
        cosU_0 = sqrt(max(0.0f, 1.0f - _S142 * _S142));

#line 973
        sinU_0 = _S142;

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
    bool _S143;

#line 978
    if(!isTransmissive_0)
    {

#line 978
        _S143 = _S141;

#line 978
    }
    else
    {

#line 978
        _S143 = false;

#line 978
    }

#line 978
    float cosIPrime_0;

#line 978
    if(_S143)
    {
        float cosI_0 = clamp(dot(n_4, ddir_0), -1.0f, 1.0f);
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

    if((flags_0 & 1U) == 0U)
    {

#line 991
        _S143 = _S141;

#line 991
    }
    else
    {

#line 991
        _S143 = false;

#line 991
    }

#line 991
    float emitFactor_0;

#line 991
    if(_S143)
    {

        if((flags_0 & 2U) != 0U)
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
            float _S144 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 1002
            cosT1_0 = cosT1_1;

#line 1002
            sinT1_0 = _S144;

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
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S140;
}


#line 1055
float lightTreePdf_0(uint triIdx_0, float3 p_6, float3 n_5, bool isTransmissive_1, KernelContext_0 thread* kernelContext_24)
{
    uint emitterCount_0 = kernelContext_24->params_0[int(23)];
    uint treeNodes_0 = kernelContext_24->params_0[int(111)];

#line 1058
    bool _S145;
    if(treeNodes_0 == 0U)
    {

#line 1059
        _S145 = true;

#line 1059
    }
    else
    {

#line 1059
        _S145 = triIdx_0 >= emitterCount_0;

#line 1059
    }

#line 1059
    if(_S145)
    {

#line 1060
        return 0.0f;
    }

#line 1061
    uint treeBase_1 = 2U * emitterCount_0;

    uint _S146 = (as_type<uint>((kernelContext_24->emitCdf_0[treeBase_1 + treeNodes_0 * 16U + triIdx_0])));

#line 1063
    uint node_0 = 0U;

#line 1063
    uint step_0 = 0U;

#line 1063
    float pdf_0 = 1.0f;

#line 1063
    uint trail_0 = _S146;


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
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_24->emitCdf_0[o_4 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 1071
            return pdf_0;
        }

#line 1072
        uint left_0 = (as_type<uint>((kernelContext_24->emitCdf_0[o_4 + 12U])));

#line 1072
        float _S147 = lightTreeImportance_0(treeBase_1, left_0, p_6, n_5, isTransmissive_1, kernelContext_24);

#line 1072
        float _S148 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_6, n_5, isTransmissive_1, kernelContext_24);



        float sum_0 = _S147 + _S148;
        if(sum_0 <= 0.0f)
        {

#line 1078
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_1 = pdf_0 * (_S148 / sum_0);

#line 1083
            node_0 = rightOrLeaf_0;

#line 1083
            pdf_0 = pdf_1;

#line 1081
        }
        else
        {

#line 1088
            float pdf_2 = pdf_0 * (_S147 / sum_0);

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


#line 1345
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_30)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_30->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_30->instances_0[inst_3];
    uint _S201 = inst_3 + 4U;

#line 1350
    float3 _S202 = vertexPos_0(kernelContext_30->indices_0[tri_1] + vo_1, kernelContext_30);

#line 1350
    float3 _S203 = transformPoint_0(_S201, _S202, kernelContext_30);

#line 1350
    float3 _S204 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 1U] + vo_1, kernelContext_30);

#line 1350
    float3 _S205 = transformPoint_0(_S201, _S204, kernelContext_30);

#line 1350
    float3 _S206 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 2U] + vo_1, kernelContext_30);

#line 1350
    float3 _S207 = transformPoint_0(_S201, _S206, kernelContext_30);


    float3 c_6 = cross(_S205 - _S203, _S207 - _S203);
    float l2_0 = dot(c_6, c_6);

#line 1354
    float3 _S208;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1355
        _S208 = c_6 * float3(rsqrt(l2_0)) ;

#line 1355
    }
    else
    {

#line 1355
        _S208 = float3(0.0f, 1.0f, 0.0f);

#line 1355
    }

#line 1355
    return _S208;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_31)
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
        float rem_0 = tMax_2 - walked_0;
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
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_4;
        (&q_4)->reset({ (r_6.Origin_0), (r_6.Direction_0), (r_6.TMin_0), (r_6.TMax_0) }, (kernelContext_31->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1389
            bool _S209 = ((&q_4)->next());

#line 1389
            if(_S209)
            {
            }
            else
            {

#line 1389
                break;
            }

#line 1389
        }
        uint _S210 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 1390
        if(_S210 != 1U)
        {

#line 1391
            return false;
        }

#line 1392
        float dt_0 = ((&q_4)->get_committed_distance());
        uint _S211 = ((&q_4)->get_committed_instance_id());

#line 1393
        if(_S211 == targetInst_0)
        {
            uint prim_2 = ((&q_4)->get_committed_primitive_id());

#line 1395
            float3 _S212 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_31);

            if((dot(rd_0, _S212)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S212;
                *exitPrim_0 = prim_2;
                float2 _S213 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 1402
                *exitBary_0 = _S213;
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


#line 1413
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

#line 1423
    float3 _S219 = vertexNormal_0(i0_1, kernelContext_33);
    float3 _S220 = float3(b0_0)  * _S219;

#line 1424
    float3 _S221 = vertexNormal_0(i1_0, kernelContext_33);

#line 1424
    float3 _S222 = _S220 + float3(b1_1)  * _S221;

#line 1424
    float3 _S223 = vertexNormal_0(i2_0, kernelContext_33);

#line 1424
    float3 nsObj_0 = _S222 + float3(b2_1)  * _S223;

#line 1424
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1426
        float3 _S224 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_33);

        float3 ns_1 = normalize(_S224);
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
    uint mi_1 = kernelContext_33->instances_0[inst_4 + 2U] * 56U;
    uint texNm_0 = uint(kernelContext_33->materials_0[mi_1 + 13U]);

#line 1433
    bool _S225;
    if(texNm_0 > 0U)
    {

#line 1434
        _S225 = bumpWeight_0 > 0.0099999997764825821f;

#line 1434
    }
    else
    {

#line 1434
        _S225 = false;

#line 1434
    }

#line 1434
    if(_S225)
    {
        uint _S226 = inst_4 + 4U;

#line 1436
        float3 _S227 = vertexPos_0(i0_1, kernelContext_33);

#line 1436
        float3 _S228 = transformPoint_0(_S226, _S227, kernelContext_33);

#line 1436
        float3 _S229 = vertexPos_0(i1_0, kernelContext_33);

#line 1436
        float3 _S230 = transformPoint_0(_S226, _S229, kernelContext_33);

#line 1436
        float3 _S231 = vertexPos_0(i2_0, kernelContext_33);

#line 1436
        float3 _S232 = transformPoint_0(_S226, _S231, kernelContext_33);


        float3 e1_0 = _S230 - _S228;
        float3 e2_0 = _S232 - _S228;
        uint _S233 = 8U * i0_1;

#line 1441
        float2 uv0_1 = float2(kernelContext_33->uvs_0[_S233], kernelContext_33->uvs_0[_S233 + 1U]);
        uint _S234 = 8U * i1_0;
        uint _S235 = 8U * i2_0;
        float2 _S236 = float2(kernelContext_33->uvs_0[_S234], kernelContext_33->uvs_0[_S234 + 1U]) - uv0_1;

#line 1444
        float2 _S237 = float2(kernelContext_33->uvs_0[_S235], kernelContext_33->uvs_0[_S235 + 1U]) - uv0_1;

#line 1444
        float2 uv_2 = uv0_1 + float2(b1_1)  * _S236 + float2(b2_1)  * _S237;


        float _S238 = _S236.x;

#line 1447
        float _S239 = _S237.y;

#line 1447
        float _S240 = _S237.x;

#line 1447
        float _S241 = _S236.y;

#line 1447
        float det_0 = _S238 * _S239 - _S240 * _S241;

#line 1447
        float3 _S242 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S239)  - e2_0 * float3(_S241) ) / _S242;
        float3 dPdv_0 = (e2_0 * float3(_S238)  - e1_0 * float3(_S240) ) / _S242;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1451
            _S225 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1451
        }
        else
        {

#line 1451
            _S225 = false;

#line 1451
        }

#line 1451
        if(_S225)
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
            float3 _S243 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_33);

            float3 nt_0 = _S243 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_33->materials_0[mi_1 + 14U] * bumpWeight_0;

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



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_34)
{

#line 1482
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S244 = float3(1.0f) ;

#line 1485
    *rwThr_0 = _S244;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1486
    float3 _S245 = float3(1.0f) ;

    float3 sssAlpha_0 = _S245 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S246 = float3(9.9999997473787516e-05f) ;
    float3 _S247 = _S245 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S244 - sssAlpha_0), _S246)), float3(0.18000000715255737f) , _S244), _S246);


    float _S248 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S249 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S250 = - ngIn_0;

#line 1499
    thread float3 tIn_0;

#line 1499
    thread float3 bIn_0;
    basis_0(_S250, &tIn_0, &bIn_0);
    float _S251 = Rng_next_0(rng_2);

#line 1501
    float _S252 = Rng_next_0(rng_2);

#line 1501
    float3 dLoc_0 = cosineLocal_0(_S251, _S252);

#line 1501
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S250);

#line 1501
    uint step_1 = 0U;

#line 1501
    float3 pos_0 = _S249;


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
        float3 _S253 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S253.x + _S253.y + _S253.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1509
            return false;
        }

#line 1510
        float3 cpdf_0 = _S253 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S254 = cpdf_0.x;

#line 1512
        uint ch_0;

#line 1512
        if(uc_0 < _S254)
        {

#line 1512
            ch_0 = 0U;

#line 1512
        }
        else
        {

#line 1512
            if(uc_0 < (_S254 + cpdf_0.y))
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

        float _S255 = Rng_next_0(rng_2);

#line 1514
        float tStep_0 = - log(max(1.0f - _S255, 9.99999997475242708e-07f)) / _S247[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1519
        bool _S256 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_34);
        if(_S256)
        {
            float3 tr_0 = exp(- _S247 * float3(tHit_1) );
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
            float3 _S257 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S248, kernelContext_34);
            *nExitShade_0 = _S257;
            return true;
        }

#line 1530
        float3 _S258 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S258;
        float3 tr_1 = exp(- _S247 * _S258);
        float pdfScat_0 = dot(cpdf_0, _S247 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1537
            return false;
        }

#line 1538
        *rwThr_0 = *rwThr_0 * (_S247 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S259 = Rng_next_0(rng_2);

#line 1541
        float cosT_0 = 1.0f - 2.0f * _S259;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S260 = Rng_next_0(rng_2);

#line 1543
        float phi_3 = 6.2831854820251465f * _S260;
        float3 _S261 = float3(sinT_0 * cos(phi_3), sinT_0 * sin(phi_3), cosT_0);


        if(step_1 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S262 = Rng_next_0(rng_2);

#line 1550
            if(_S262 > pr_0)
            {

#line 1551
                return false;
            }

#line 1552
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1547
        }

#line 1504
        uint _S263 = step_1 + 1U;

#line 1504
        rd_1 = _S261;

#line 1504
        step_1 = _S263;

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


#line 1571
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1571
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1841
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


#line 1594
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S269 = Rng_next_0(rng_3);

#line 1602
    float angle_0 = _S269 * 6.2831854820251465f;
    float _S270 = Rng_next_0(rng_3);

#line 1603
    float rad_1 = sqrt(_S270) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1605
    bool _S271;
    if((*dx_0) != int(0))
    {

#line 1606
        _S271 = true;

#line 1606
    }
    else
    {

#line 1606
        _S271 = (*dy_0) != int(0);

#line 1606
    }

#line 1606
    return _S271;
}


#line 1574
bool restirCompatible_0(uint ro_1, float3 p_9, float3 n_9, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_37)
{
    if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1577
        return false;
    }
    if((dot(float3(*(kernelContext_37->restir_0+(ro_1 + 11U)), *(kernelContext_37->restir_0+(ro_1 + 12U)), *(kernelContext_37->restir_0+(ro_1 + 13U))), n_9)) < 0.89999997615814209f)
    {

#line 1580
        return false;
    }

#line 1581
    if((abs(*(kernelContext_37->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1582
        return false;
    }

#line 1583
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_37->restir_0+(ro_1 + 15U));

#line 1585
        bool _S272;

        if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1587
            _S272 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1587
        }
        else
        {

#line 1587
            _S272 = false;

#line 1587
        }

#line 1586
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


#line 1860
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_10, float3 n_10, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_41)
{
    uint w_5 = kernelContext_41->params_0[int(0)];
    uint _S297 = kernelContext_41->params_0[int(6)] & 1U;
    float _S298 = float(max(kernelContext_41->params_0[int(38)], 1U));



    float3 _S299 = float3(0.0f) ;

#line 1868
    bool hasHistory_0;



    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1872
        hasHistory_0 = true;

#line 1872
    }
    else
    {

#line 1872
        hasHistory_0 = kernelContext_41->params_0[int(99)] != 0U;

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

        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1875
            crossFrame_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1875
        }
        else
        {

#line 1875
            crossFrame_0 = false;

#line 1875
        }
        uint _S300 = pixel_7 % w_5;

#line 1876
        int nx_2 = int(_S300);
        uint _S301 = pixel_7 / w_5;

#line 1877
        int ny_0 = int(_S301);

#line 1877
        uint _S302;

        if(crossFrame_0)
        {

#line 1879
            _S302 = 0U;

#line 1879
        }
        else
        {

#line 1879
            _S302 = kernelContext_41->params_0[int(85)];

#line 1879
        }
        int _S303 = int(kernelContext_41->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1883
        pSel_0 = 0.0f;

#line 1883
        cSel_0 = _S299;

#line 1883
        xSel_0 = _S299;

#line 1883
        nSel_0 = _S299;

#line 1883
        lSel_0 = _S299;

#line 1883
        k_2 = 0U;

#line 1883
        mTotal_0 = 0.0f;

#line 1883
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1884
            if(k_2 < (1U + _S302))
            {
            }
            else
            {

#line 1884
                break;
            }

#line 1884
            bool _S304;

#line 1884
            bool _S305;

#line 1884
            int ny_1;

#line 1884
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1890
                thread int dy_1;
                bool _S306 = sampleDiskOffset_0(_S303, &nrng_0, &dx_1, &dy_1);

#line 1891
                if(!_S306)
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
                    _S304 = true;

#line 1895
                }
                else
                {

#line 1895
                    _S304 = nx_4 >= int(w_5);

#line 1895
                }

#line 1895
                if(_S304)
                {

#line 1895
                    _S305 = true;

#line 1895
                }
                else
                {

#line 1895
                    _S305 = ny_2 >= int(kernelContext_41->params_0[int(1)]);

#line 1895
                }

#line 1895
                if(_S305)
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
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_3), _S297 ^ 1U);

#line 1898
            float _S307 = surf_0->alpha_5;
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
            bool _S308 = restirCompatible_0(ro_2, p_10, n_10, pHitT_2, _S307, objMat_2, hasHistory_0, kernelContext_41);

#line 1899
            if(!_S308)
            {

#line 1900
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1901
            float _S309 = min(*(kernelContext_41->restir_0+(ro_2 + 26U)), _S298);
            if(_S309 <= 0.0f)
            {

#line 1903
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1904
            float mTotal_1 = mTotal_0 + _S309;
            if((as_type<uint>((*(kernelContext_41->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1905
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1907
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

#line 1918
                _S304 = true;

#line 1918
            }
            else
            {

#line 1918
                _S304 = dR_0 < 0.0010000000474974513f;

#line 1918
            }

#line 1918
            if(_S304)
            {

#line 1918
                _S305 = true;

#line 1918
            }
            else
            {

#line 1918
                _S305 = dQ_0 < 0.0010000000474974513f;

#line 1918
            }

#line 1918
            bool _S310;

#line 1918
            if(_S305)
            {

#line 1918
                _S310 = true;

#line 1918
            }
            else
            {

#line 1918
                _S310 = cosR_0 < 0.05000000074505806f;

#line 1918
            }

#line 1918
            bool _S311;

#line 1918
            if(_S310)
            {

#line 1918
                _S311 = true;

#line 1918
            }
            else
            {

#line 1918
                _S311 = cosQ_0 < 0.05000000074505806f;

#line 1918
            }

#line 1918
            if(_S311)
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
            bool _S312;
            if(jac_0 > 5.0f)
            {

#line 1921
                _S312 = true;

#line 1921
            }
            else
            {

#line 1921
                _S312 = jac_0 < 0.20000000298023224f;

#line 1921
            }

#line 1921
            if(_S312)
            {

#line 1921
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1884
            float3 _S313 = evalReflective_0(surf_0, woL_2, float3(dot(wi_0, T_0), dot(wi_0, B_0), cosT_2), kernelContext_41);

#line 1923
            float3 c_8 = _S313 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1924
            bool _S314;
            if(phat_0 <= 0.0f)
            {

#line 1925
                _S314 = true;

#line 1925
            }
            else
            {

#line 1925
                _S314 = !isfinite(phat_0);

#line 1925
            }

#line 1925
            bool _S315;

#line 1925
            if(_S314)
            {

#line 1925
                _S315 = true;

#line 1925
            }
            else
            {

#line 1925
                bool _S316 = occluded_0(p_10, wi_0, dR_0 * 0.99900001287460327f, kernelContext_41);

#line 1925
                _S315 = _S316;

#line 1925
            }

#line 1925
            if(_S315)
            {

#line 1925
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1927
            float wgt_0 = phat_0 * *(kernelContext_41->restir_0+(ro_2 + 25U)) * _S309 * jac_0;

#line 1927
            bool _S317;
            if(!isfinite(wgt_0))
            {

#line 1928
                _S317 = true;

#line 1928
            }
            else
            {

#line 1928
                _S317 = wgt_0 <= 0.0f;

#line 1928
            }

#line 1928
            if(_S317)
            {

#line 1928
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1930
            float wsum_1 = wsum_0 + wgt_0;
            float _S318 = Rng_next_0(rng_4);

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
            if((_S318 * wsum_1) < wgt_0)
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
        cSel_0 = _S299;

#line 1873
        xSel_0 = _S299;

#line 1873
        nSel_0 = _S299;

#line 1873
        lSel_0 = _S299;

#line 1873
        wsum_0 = 0.0f;

#line 1873
        mTotal_0 = 0.0f;

#line 1873
    }

#line 1941
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_41->restir_0+so_0) = wsum_0;
    *(kernelContext_41->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_41->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_41->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1945
        k_2 = k_2 + 1U;

#line 1945
    }

#line 1952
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


#line 898 "shaders/include/pt_core.slang"
uint packOct16_0(float3 n_11)
{
    float _S320 = n_11.z;
    float2 p_12 = n_11.xy * float2((1.0f / max(abs(n_11.x) + abs(n_11.y) + abs(_S320), 9.99999993922529029e-09f))) ;

#line 901
    float2 p_13;
    if(_S320 < 0.0f)
    {

#line 902
        float _S321;

        if((p_12.x) >= 0.0f)
        {

#line 904
            _S321 = 1.0f;

#line 904
        }
        else
        {

#line 904
            _S321 = -1.0f;

#line 904
        }

#line 904
        float _S322;

#line 904
        if((p_12.y) >= 0.0f)
        {

#line 904
            _S322 = 1.0f;

#line 904
        }
        else
        {

#line 904
            _S322 = -1.0f;

#line 904
        }

#line 904
        p_13 = (float2(1.0f)  - abs(p_12.yx)) * float2(_S321, _S322);

#line 902
    }
    else
    {

#line 902
        p_13 = p_12;

#line 902
    }

#line 909
    return (uint(int(round(clamp(p_13.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_13.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 1014
bool lightTreeSample_0(uint treeBase_2, float3 p_14, float3 n_12, bool isTransmissive_2, float u_5, uint thread* taggedId_0, float thread* pdf_3, KernelContext_0 thread* kernelContext_42)
{

    *pdf_3 = 1.0f;
    *taggedId_0 = 0U;

#line 1018
    uint node_1 = 0U;

#line 1018
    float _S323 = u_5;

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
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 1023
            float _S324 = lightTreeImportance_0(treeBase_2, node_1, p_14, n_12, isTransmissive_2, kernelContext_42);


            if(_S324 <= 0.0f)
            {

#line 1027
                return false;
            }

#line 1028
            *taggedId_0 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 12U])));
            return true;
        }
        uint left_1 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 12U])));

#line 1031
        float _S325 = lightTreeImportance_0(treeBase_2, left_1, p_14, n_12, isTransmissive_2, kernelContext_42);

#line 1031
        float _S326 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_14, n_12, isTransmissive_2, kernelContext_42);



        float sum_1 = _S325 + _S326;
        if(sum_1 <= 0.0f)
        {

#line 1037
            return false;
        }

#line 1038
        float pl_0 = _S325 / sum_1;
        if(_S323 < pl_0)
        {
            float _S327 = min(_S323 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * pl_0;

#line 1042
            node_1 = left_1;

#line 1042
            _S323 = _S327;

#line 1039
        }
        else
        {

#line 1047
            float _S328 = 1.0f - pl_0;

#line 1047
            float _S329 = min((_S323 - pl_0) / max(_S328, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * _S328;

#line 1048
            node_1 = rightOrLeaf_1;

#line 1048
            _S323 = _S329;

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


#line 826
float3 shadowTransmittance_0(float3 o_6, float3 d_10, float tmax_1, KernelContext_0 thread* kernelContext_45)
{

#line 826
    bool _S353;

    if(!alphaCompiled_0)
    {

#line 828
        _S353 = true;

#line 828
    }
    else
    {

#line 828
        _S353 = kernelContext_45->params_0[int(81)] == 0U;

#line 828
    }

#line 828
    float3 _S354;

#line 828
    if(_S353)
    {
        thread RayDesc_0 ray_3;
        (&ray_3)->Origin_0 = o_6;
        (&ray_3)->Direction_0 = d_10;
        (&ray_3)->TMin_0 = 0.0f;
        (&ray_3)->TMax_0 = tmax_1;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_7;
        (&q_7)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_45->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 837
            bool _S355 = ((&q_7)->next());

#line 837
            if(_S355)
            {
            }
            else
            {

#line 837
                break;
            }

#line 837
        }
        uint _S356 = (_slang_committed_intersection_type_to_uint((&q_7)->get_committed_intersection_type()));

#line 838
        if(_S356 == 1U)
        {

#line 838
            _S354 = float3(0.0f) ;

#line 838
        }
        else
        {

#line 838
            _S354 = float3(1.0f) ;

#line 838
        }

#line 838
        return _S354;
    }
    float3 _S357 = float3(1.0f) ;

#line 840
    uint layer_1 = 0U;

#line 840
    _S354 = o_6;

#line 840
    float _S358 = tmax_1;

#line 840
    float3 tr_2 = _S357;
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
        thread RayDesc_0 ray_4;
        (&ray_4)->Origin_0 = _S354;
        (&ray_4)->Direction_0 = d_10;
        (&ray_4)->TMin_0 = 0.0f;
        (&ray_4)->TMax_0 = _S358;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_8;
        (&q_8)->reset({ (ray_4.Origin_0), (ray_4.Direction_0), (ray_4.TMin_0), (ray_4.TMax_0) }, (kernelContext_45->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 850
            bool _S359 = ((&q_8)->next());

#line 850
            if(_S359)
            {
            }
            else
            {

#line 850
                break;
            }

#line 850
        }
        uint _S360 = (_slang_committed_intersection_type_to_uint((&q_8)->get_committed_intersection_type()));

#line 851
        if(_S360 != 1U)
        {

#line 852
            return tr_2;
        }

#line 853
        uint hitInst_0 = ((&q_8)->get_committed_instance_id());
        uint hitPrim_0 = ((&q_8)->get_committed_primitive_id());
        float2 bary_3 = ((&q_8)->get_committed_triangle_barycentric_coord());
        uint mi_2 = kernelContext_45->instances_0[hitInst_0 * 16U + 2U] * 56U;
        uint matFlags_0 = (as_type<uint>((kernelContext_45->materials_0[mi_2 + 35U])));

#line 857
        float trans_0;
        if(transmissionCompiled_0)
        {

#line 858
            trans_0 = kernelContext_45->materials_0[mi_2 + 8U];

#line 858
        }
        else
        {

#line 858
            trans_0 = 0.0f;

#line 858
        }
        float metallic_3 = kernelContext_45->materials_0[mi_2 + 6U];
        if(transmissionCompiled_0)
        {

#line 860
            _S353 = (matFlags_0 & 4U) != 0U;

#line 860
        }
        else
        {

#line 860
            _S353 = false;

#line 860
        }

#line 860
        bool _S361;

#line 860
        if(_S353)
        {

#line 860
            _S361 = trans_0 > 0.0f;

#line 860
        }
        else
        {

#line 860
            _S361 = false;

#line 860
        }

#line 860
        bool _S362;

#line 860
        if(_S361)
        {

#line 860
            _S362 = metallic_3 < 1.0f;

#line 860
        }
        else
        {

#line 860
            _S362 = false;

#line 860
        }

#line 860
        if(_S362)
        {

            float3 glassTint_0 = float3(kernelContext_45->materials_0[mi_2], kernelContext_45->materials_0[mi_2 + 1U], kernelContext_45->materials_0[mi_2 + 2U]);
            float _S363 = max(kernelContext_45->materials_0[mi_2 + 9U], 1.0f);

#line 864
            float3 _S364 = triOutwardNormal_0(hitInst_0, hitPrim_0, kernelContext_45);



            float3 tr_3 = tr_2 * (glassTint_0 * float3((trans_0 * (1.0f - metallic_3) * (1.0f - fresnelDielectric_0(max(abs(dot(_S364, d_10)), 0.05000000074505806f), _S363)))) );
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
            float _S365 = opacityAt_0(hitInst_0, hitPrim_0, bary_3, kernelContext_45);

#line 875
            if(_S365 >= 1.0f)
            {

#line 876
                return float3(0.0f) ;
            }
            uint h_13 = (((((((as_type<uint>((_S354.x))) * 73856093U) ^ ((as_type<uint>((_S354.y))) * 19349663U)) ^ ((as_type<uint>((_S354.z))) * 83492791U)) ^ ((as_type<uint>((d_10.x))) * 2654435761U)) ^ ((as_type<uint>((d_10.y))) * 40503U)) ^ ((as_type<uint>((d_10.z))) * 2246822519U)) ^ (layer_1 * 3266489917U);

            uint h_14 = (h_13 ^ (h_13 >> 16U)) * 2146121005U;

            uint h_15 = (h_14 ^ (h_14 >> 15U)) * 2221713035U;

            if((float((h_15 ^ (h_15 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S365)
            {

#line 885
                return float3(0.0f) ;
            }

#line 860
        }

#line 887
        float _S366 = ((&q_8)->get_committed_distance());

#line 887
        float adv_1 = _S366 + 9.9999997473787516e-05f;
        float3 _S367 = _S354 + d_10 * float3(adv_1) ;
        float _S368 = _S358 - adv_1;
        if(_S368 <= 0.0f)
        {

#line 891
            return tr_2;
        }

#line 841
        layer_1 = layer_1 + 1U;

#line 841
        _S354 = _S367;

#line 841
        _S358 = _S368;

#line 841
    }

#line 893
    return float3(0.0f) ;
}


#line 700
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_9, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_46)
{
    if(depth_3 > 0U)
    {

#line 702
        float3 _S369 = clampIndirect_0(depth_3, c_9, kernelContext_46);


        this_3->total_0 = this_3->total_0 + _S369;
        if(lightingCompiled_0)
        {

#line 707
            Parts_file_0(this_3, depth_3, cls_4, _S369);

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
void addSlot_0(uint pixel_8, uint slot_0, float3 u_7, float3 s_9, float3 wi_2, float lit_0, float r_7, KernelContext_0 thread* kernelContext_47)
{

#line 379
    bool _S370;

    if(any(isnan(u_7)))
    {

#line 381
        _S370 = true;

#line 381
    }
    else
    {

#line 381
        _S370 = any(isinf(u_7));

#line 381
    }

#line 381
    if(_S370)
    {

#line 381
        _S370 = true;

#line 381
    }
    else
    {

#line 381
        _S370 = any(isnan(s_9));

#line 381
    }

#line 381
    if(_S370)
    {

#line 381
        _S370 = true;

#line 381
    }
    else
    {

#line 381
        _S370 = any(isinf(s_9));

#line 381
    }

#line 381
    if(_S370)
    {

#line 382
        return;
    }

#line 383
    uint o_7 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_7 = lum_0(u_7);
    float wd_0 = w_7 + lum_0(s_9);
    float device* _S371 = kernelContext_47->lighting_0+o_7;

#line 386
    *_S371 = *_S371 + u_7.x;
    float device* _S372 = kernelContext_47->lighting_0+(o_7 + 1U);

#line 387
    *_S372 = *_S372 + u_7.y;
    float device* _S373 = kernelContext_47->lighting_0+(o_7 + 2U);

#line 388
    *_S373 = *_S373 + u_7.z;
    float device* _S374 = kernelContext_47->lighting_0+(o_7 + 3U);

#line 389
    *_S374 = *_S374 + w_7;
    float device* _S375 = kernelContext_47->lighting_0+(o_7 + 4U);

#line 390
    *_S375 = *_S375 + w_7 * r_7;
    float device* _S376 = kernelContext_47->lighting_0+(o_7 + 5U);

#line 391
    *_S376 = *_S376 + s_9.x;
    float device* _S377 = kernelContext_47->lighting_0+(o_7 + 6U);

#line 392
    *_S377 = *_S377 + s_9.y;
    float device* _S378 = kernelContext_47->lighting_0+(o_7 + 7U);

#line 393
    *_S378 = *_S378 + s_9.z;
    float device* _S379 = kernelContext_47->lighting_0+(o_7 + 8U);

#line 394
    *_S379 = *_S379 + wd_0 * wi_2.x;
    float device* _S380 = kernelContext_47->lighting_0+(o_7 + 9U);

#line 395
    *_S380 = *_S380 + wd_0 * wi_2.y;
    float device* _S381 = kernelContext_47->lighting_0+(o_7 + 10U);

#line 396
    *_S381 = *_S381 + wd_0 * wi_2.z;
    float device* _S382 = kernelContext_47->lighting_0+(o_7 + 11U);

#line 397
    *_S382 = *_S382 + wd_0 * lit_0;
    return;
}


#line 1612
bool restirLight_0(uint e_0, uint recv_0, float3 x_8, float3 p_15, float3 n_14, float3 thread* wi_3, float thread* dist_1, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_48)
{
    uint o_8 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_48->emitters_0[o_8], kernelContext_48->emitters_0[o_8 + 1U], kernelContext_48->emitters_0[o_8 + 2U]);
    float3 b_2 = float3(kernelContext_48->emitters_0[o_8 + 3U], kernelContext_48->emitters_0[o_8 + 4U], kernelContext_48->emitters_0[o_8 + 5U]);
    float3 c_10 = float3(kernelContext_48->emitters_0[o_8 + 6U], kernelContext_48->emitters_0[o_8 + 7U], kernelContext_48->emitters_0[o_8 + 8U]);
    float3 toL_0 = x_8 - p_15;
    float d2_0 = dot(toL_0, toL_0);
    float _S383 = sqrt(d2_0);

#line 1620
    *dist_1 = _S383;
    float3 _S384 = toL_0 / float3(max(_S383, 9.99999997475242708e-07f)) ;

#line 1621
    *wi_3 = _S384;
    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_10 - a_6)), _S384));
    *cosi_1 = dot(n_14, _S384);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_48->emitters_0[o_8 + 15U]);
    *g_0 = float3(kernelContext_48->emitters_0[o_8 + 9U], kernelContext_48->emitters_0[o_8 + 10U], kernelContext_48->emitters_0[o_8 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_48->emitters_0[o_8 + 13U] * d2_0 / (max(kernelContext_48->emitters_0[o_8 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1628
    bool _S385;

    if((*cosi_1) > 0.0f)
    {

#line 1630
        _S385 = cosl_0 > 9.9999997473787516e-06f;

#line 1630
    }
    else
    {

#line 1630
        _S385 = false;

#line 1630
    }

#line 1630
    if(_S385)
    {

#line 1630
        _S385 = sp_0 > 0.0f;

#line 1630
    }
    else
    {

#line 1630
        _S385 = false;

#line 1630
    }

#line 1630
    if(_S385)
    {

#line 1630
        _S385 = d2_0 > 9.999999960041972e-13f;

#line 1630
    }
    else
    {

#line 1630
        _S385 = false;

#line 1630
    }

#line 1630
    if(_S385)
    {

#line 1630
        _S385 = ((as_type<uint>((kernelContext_48->emitters_0[o_8 + 14U]))) & recv_0) != 0U;

#line 1630
    }
    else
    {

#line 1630
        _S385 = false;

#line 1630
    }

#line 1630
    return _S385;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1634
    float _S386 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S387 = plsa_1 * plsa_1;

#line 1637
    return _S387 / max(_S387 + _S386 * _S386, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_16, float3 n_15, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_49)
{

#line 1654
    uint selE_0;

#line 1654
    float q_9;

#line 1654
    float phat_1;

#line 1654
    float selPhat_0;

#line 1654
    float3 selX_0;

#line 1654
    bool hasHistory_1;

    uint w_8 = kernelContext_49->params_0[int(0)];
    uint cur_0 = kernelContext_49->params_0[int(6)] & 1U;
    uint _S388 = kernelContext_49->params_0[int(23)];
    float _S389 = float(max(kernelContext_49->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_49->params_0[int(37)], 1U));



    float3 _S390 = float3(0.0f) ;

#line 1664
    uint selE_1 = 0U;

#line 1664
    float selPhat_1 = 0.0f;

#line 1664
    float3 selX_1 = _S390;

#line 1664
    uint k_3 = 0U;

#line 1664
    float mTotal_2 = 0.0f;

#line 1664
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1666
        if(k_3 < (max(kernelContext_49->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_49->emitCdf_0, 0U, _S388, ue_0);
        uint o_9 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_10 = float3(kernelContext_49->emitters_0[o_9], kernelContext_49->emitters_0[o_9 + 1U], kernelContext_49->emitters_0[o_9 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_49->emitters_0[o_9 + 3U], kernelContext_49->emitters_0[o_9 + 4U], kernelContext_49->emitters_0[o_9 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_49->emitters_0[o_9 + 6U], kernelContext_49->emitters_0[o_9 + 7U], kernelContext_49->emitters_0[o_9 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_49->emitters_0[o_9 + 12U];
        if(area_0 > 0.0f)
        {

#line 1679
            q_9 = kernelContext_49->emitters_0[o_9 + 13U] / area_0;

#line 1679
        }
        else
        {

#line 1679
            q_9 = 0.0f;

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

        if(q_9 > 0.0f)
        {

#line 1683
            bool _S391 = restirLight_0(lo_0, recv_1, x_10, p_16, n_15, &wi_4, &dist_2, &cosi_2, &g_1, &plsa_2, kernelContext_49);

#line 1683
            hasHistory_1 = _S391;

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
            float3 _S392 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_49);
            float _S393 = lum_0(_S392 * g_1);

#line 1686
            float _S394 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1686
            phat_1 = _S393 * _S394;

#line 1683
        }
        else
        {

#line 1683
            phat_1 = 0.0f;

#line 1683
        }

#line 1688
        float wgt_1 = phat_1 / max(q_9, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S395 = Rng_next_0(rng_5);

#line 1693
            if((_S395 * wsum_3) < wgt_1)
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
    if(kernelContext_49->params_0[int(6)] > 0U)
    {

#line 1702
        hasHistory_1 = true;

#line 1702
    }
    else
    {

#line 1702
        hasHistory_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1702
    }

#line 1702
    uint k_4;

#line 1702
    bool crossFrame_1;

#line 1702
    bool _S396;

#line 1702
    bool _S397;

#line 1702
    bool _S398;

#line 1702
    int ny_3;

#line 1702
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_49->params_0[int(6)] == 0U)
        {

#line 1705
            crossFrame_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1705
        }
        else
        {

#line 1705
            crossFrame_1 = false;

#line 1705
        }
        uint _S399 = pixel_9 % w_8;

#line 1706
        int nx_6 = int(_S399);
        uint _S400 = pixel_9 / w_8;

#line 1707
        int ny_4 = int(_S400);



        if(crossFrame_1)
        {

#line 1711
            k_3 = 0U;

#line 1711
        }
        else
        {

#line 1711
            k_3 = kernelContext_49->params_0[int(85)];

#line 1711
        }
        int _S401 = int(kernelContext_49->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_49->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_49->params_0[int(43)] * 1759714724U)));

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
                bool _S402 = sampleDiskOffset_0(_S401, &nrng_1, &dx_2, &dy_2);

#line 1724
                if(!_S402)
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
                    _S396 = true;

#line 1728
                }
                else
                {

#line 1728
                    _S396 = ny_5 < int(0);

#line 1728
                }

#line 1728
                if(_S396)
                {

#line 1728
                    _S397 = true;

#line 1728
                }
                else
                {

#line 1728
                    _S397 = nx_7 >= int(w_8);

#line 1728
                }

#line 1728
                if(_S397)
                {

#line 1728
                    _S398 = true;

#line 1728
                }
                else
                {

#line 1728
                    _S398 = ny_5 >= int(kernelContext_49->params_0[int(1)]);

#line 1728
                }

#line 1728
                if(_S398)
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
            float _S403 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1732
                _S396 = k_4 == 0U;

#line 1732
            }
            else
            {

#line 1732
                _S396 = false;

#line 1732
            }

#line 1732
            bool _S404 = restirCompatible_0(ro_3, p_16, n_15, pHitT_3, _S403, objMat_3, _S396, kernelContext_49);

#line 1732
            if(!_S404)
            {

#line 1733
                k_4 = k_4 + 1U;

#line 1717
                continue;
            }

#line 1734
            float _S405 = min(*(kernelContext_49->restir_0+(ro_3 + 5U)), _S389);
            if(_S405 <= 0.0f)
            {

#line 1736
                k_4 = k_4 + 1U;

#line 1717
                continue;
            }

#line 1737
            uint ei_0 = (as_type<uint>((*(kernelContext_49->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S405;
            if(ei_0 == 0U)
            {

#line 1739
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1717
                continue;
            }

#line 1741
            float3 xc_0 = float3(*(kernelContext_49->restir_0+(ro_3 + 1U)), *(kernelContext_49->restir_0+(ro_3 + 2U)), *(kernelContext_49->restir_0+(ro_3 + 3U)));
            thread float3 wi_5;

#line 1742
            thread float3 g_2;
            thread float dist_3;

#line 1743
            thread float cosi_3;

#line 1743
            thread float plsa_3;

#line 1743
            bool _S406 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_16, n_15, &wi_5, &dist_3, &cosi_3, &g_2, &plsa_3, kernelContext_49);

            if(_S406)
            {
                float3 wiL_6 = float3(dot(wi_5, T_1), dot(wi_5, B_1), cosi_3);

#line 1747
                float3 _S407 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_49);
                float _S408 = lum_0(_S407 * g_2);

#line 1748
                float _S409 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1748
                q_9 = _S408 * _S409;

#line 1745
            }
            else
            {

#line 1745
                q_9 = 0.0f;

#line 1745
            }

#line 1750
            float wgt_2 = q_9 * *(kernelContext_49->restir_0+(ro_3 + 4U)) * _S405;
            if(wgt_2 > 0.0f)
            {

#line 1751
                _S397 = isfinite(wgt_2);

#line 1751
            }
            else
            {

#line 1751
                _S397 = false;

#line 1751
            }

#line 1751
            if(_S397)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S410 = Rng_next_0(rng_5);

#line 1754
                if((_S410 * wsum_4) < wgt_2)
                {

#line 1754
                    selE_0 = ei_0;

#line 1754
                    phat_1 = q_9;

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


        uint _S411 = selE_1 - 1U;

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
        bool _S412 = restirLight_0(_S411, recv_1, selX_1, p_16, n_15, &wi_6, &dist_4, &cosi_4, &g_3, &plsa_4, kernelContext_49);

#line 1772
        bool _S413 = occluded_0(p_16, wi_6, dist_4 * 0.99900001287460327f, kernelContext_49);

        (&r_8)->occ_0 = _S413;
        if(!_S413)
        {

#line 1781
            if(hasHistory_1)
            {
                if(kernelContext_49->params_0[int(6)] == 0U)
                {

#line 1783
                    crossFrame_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1783
                }
                else
                {

#line 1783
                    crossFrame_1 = false;

#line 1783
                }
                uint _S414 = pixel_9 % w_8;

#line 1784
                int nx_8 = int(_S414);
                uint _S415 = pixel_9 / w_8;

#line 1785
                int ny_6 = int(_S415);
                if(crossFrame_1)
                {

#line 1786
                    k_3 = 0U;

#line 1786
                }
                else
                {

#line 1786
                    k_3 = kernelContext_49->params_0[int(85)];

#line 1786
                }
                int _S416 = int(kernelContext_49->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_49->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_49->params_0[int(43)] * 1759714724U)));

#line 1789
                k_4 = 0U;

#line 1789
                q_9 = mInit_0;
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
                        bool _S417 = sampleDiskOffset_0(_S416, &nrng_2, &dx_3, &dy_3);

#line 1797
                        if(!_S417)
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
                            _S396 = true;

#line 1801
                        }
                        else
                        {

#line 1801
                            _S396 = nx_9 >= int(w_8);

#line 1801
                        }

#line 1801
                        if(_S396)
                        {

#line 1801
                            _S397 = true;

#line 1801
                        }
                        else
                        {

#line 1801
                            _S397 = ny_7 >= int(kernelContext_49->params_0[int(1)]);

#line 1801
                        }

#line 1801
                        if(_S397)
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
                    float _S418 = surf_2->alpha_5;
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
                    bool _S419 = restirCompatible_0(ro_4, p_16, n_15, pHitT_3, _S418, objMat_3, hasHistory_1, kernelContext_49);

#line 1805
                    if(!_S419)
                    {

#line 1806
                        k_4 = k_4 + 1U;

#line 1790
                        continue;
                    }

#line 1807
                    float _S420 = min(*(kernelContext_49->restir_0+(ro_4 + 5U)), _S389);
                    if(_S420 <= 0.0f)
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
                        _S396 = k_4 == 0U;

#line 1810
                    }
                    else
                    {

#line 1810
                        _S396 = false;

#line 1810
                    }

#line 1810
                    if(_S396)
                    {

#line 1810
                        selX_0 = p_16;

#line 1810
                    }
                    else
                    {

#line 1810
                        selX_0 = float3(*(kernelContext_49->restir_0+(ro_4 + 8U)), *(kernelContext_49->restir_0+(ro_4 + 9U)), *(kernelContext_49->restir_0+(ro_4 + 10U)));

#line 1810
                    }
                    if(crossFrame_1)
                    {

#line 1811
                        _S397 = k_4 == 0U;

#line 1811
                    }
                    else
                    {

#line 1811
                        _S397 = false;

#line 1811
                    }

#line 1811
                    float3 qn_0;

#line 1811
                    if(_S397)
                    {

#line 1811
                        qn_0 = n_15;

#line 1811
                    }
                    else
                    {

#line 1811
                        qn_0 = float3(*(kernelContext_49->restir_0+(ro_4 + 11U)), *(kernelContext_49->restir_0+(ro_4 + 12U)), *(kernelContext_49->restir_0+(ro_4 + 13U)));

#line 1811
                    }
                    if((length(selX_0 - p_16)) < 9.9999997473787516e-05f)
                    {

#line 1812
                        q_9 = q_9 + _S420;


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
                    bool _S421 = restirLight_0(_S411, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_49);

                    if(_S421)
                    {

#line 1820
                        bool _S422 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_49);

#line 1820
                        _S398 = !_S422;

#line 1820
                    }
                    else
                    {

#line 1820
                        _S398 = false;

#line 1820
                    }

#line 1819
                    if(_S398)
                    {

#line 1819
                        phat_1 = q_9 + _S420;

#line 1819
                    }
                    else
                    {

#line 1819
                        phat_1 = q_9;

#line 1819
                    }

#line 1819
                    q_9 = phat_1;

#line 1790
                    k_4 = k_4 + 1U;

#line 1790
                }

#line 1781
            }
            else
            {

#line 1781
                q_9 = mInit_0;

#line 1781
            }

#line 1826
            float wOut_0 = wsum_2 / max(q_9 * selPhat_1, 1.00000000317107685e-30f);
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
    *(kernelContext_49->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_49->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_49->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_49->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S423 = kernelContext_49->restir_0+(co_2 + 4U);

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
    *_S423 = selPhat_1;
    *(kernelContext_49->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_8;
}


#line 152
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_50)
{

#line 152
    float _S424 = pf_0(45U, kernelContext_50);

#line 152
    float _S425 = pf_0(46U, kernelContext_50);

#line 152
    float _S426 = pf_0(47U, kernelContext_50);

#line 152
    float _S427 = pf_0(48U, kernelContext_50);

#line 152
    return float4(_S424, _S425, _S426, _S427);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_17, KernelContext_0 thread* kernelContext_51)
{

#line 53
    float4 _S428 = nrcBounds_0(kernelContext_51);

#line 53
    return saturate((p_17 - _S428.xyz) * float3(_S428.w) );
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
    uint _S429 = k_5 & 1U;

#line 47
    uint _S430 = (k_5 >> 1U) & 1U;

#line 47
    uint _S431 = (k_5 >> 2U) & 1U;
    uint3 c_12 = uint3(f_0) + uint3(_S429, _S430, _S431);

#line 48
    float _S432;
    if(_S429 != 0U)
    {

#line 49
        _S432 = t_7.x;

#line 49
    }
    else
    {

#line 49
        _S432 = 1.0f - t_7.x;

#line 49
    }

#line 49
    float _S433;

#line 49
    if(_S430 != 0U)
    {

#line 49
        _S433 = t_7.y;

#line 49
    }
    else
    {

#line 49
        _S433 = 1.0f - t_7.y;

#line 49
    }

#line 49
    float _S434 = _S432 * _S433;

#line 49
    if(_S431 != 0U)
    {

#line 49
        _S432 = t_7.z;

#line 49
    }
    else
    {

#line 49
        _S432 = 1.0f - t_7.z;

#line 49
    }

#line 49
    *w_9 = _S434 * _S432;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_12, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_11)
{

#line 55
    float _S435;

#line 55
    if(x_11 > 20.0f)
    {

#line 55
        _S435 = x_11;

#line 55
    }
    else
    {

#line 55
        _S435 = log(1.0f + exp(x_11));

#line 55
    }

#line 55
    return _S435;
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
NrcAct_0 nrcForward_0(float3 p_18, float3 n_16, KernelContext_0 thread* kernelContext_52)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S436 = nrcUnit_0(p_18, kernelContext_52);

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
            nrcCorner_0(_S436, l_3, k_6, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_52->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_52->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S437 = 2U * l_3;

#line 72
        (&a_7)->x_12[_S437] = f0_1;
        (&a_7)->x_12[_S437 + 1U] = f1_0;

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
        float device* _S438 = kernelContext_52->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S438;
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
            float s_11 = f0_1 + *(kernelContext_52->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_12[k_6];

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
        float device* _S439 = kernelContext_52->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S439;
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
            float s_12 = f0_1 + *(kernelContext_52->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_7)->a1_1[k_6];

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
        float device* _S440 = kernelContext_52->restir_0+(526080U + o_10);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S440;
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
            float s_13 = f0_1 + *(kernelContext_52->restir_0+(525984U + o_10 * 32U + k_6)) * (&a_7)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_13;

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

float3 nrcQuery_0(float3 p_19, float3 n_17, KernelContext_0 thread* kernelContext_53)
{

#line 102
    NrcAct_0 _S441 = nrcForward_0(p_19, n_17, kernelContext_53);

#line 102
    return _S441.y_6;
}


#line 290 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S442 = vh_1.x;

#line 293
    float _S443 = vh_1.y;

#line 293
    float lensq_0 = _S442 * _S442 + _S443 * _S443;

#line 293
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 294
        t1_1 = float3(- _S443, _S442, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S444 = 1.0f - a_8 * a_8;

#line 301
    float b_3 = (1.0f - s_14) * sqrt(_S444) + s_14 * (r_9 * sin(phi_5));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_3)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S444 - b_3 * b_3)))  * vh_1;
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
    float _S445;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S445 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S445 = 1.0f;

#line 22
    }

#line 22
    float _S446 = r_10 * r_10;

#line 22
    float z_1 = _S445 * (1.0f - _S446);
    float rad_2 = r_10 * sqrt(max(2.0f - _S446, 0.0f));
    if(u_9 < 0.0f)
    {

#line 24
        _S445 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S445 = 1.0f;

#line 24
    }

#line 24
    float x_13 = _S445 * abs(cos(phi_6)) * rad_2;
    if(v_8 < 0.0f)
    {

#line 25
        _S445 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S445 = 1.0f;

#line 25
    }
    return normalize(float3(x_13, _S445 * abs(sin(phi_6)) * rad_2, z_1));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_5, float u2_5, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S447;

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
        float _S448 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S448)
        {

#line 131
            _S447 = true;

#line 131
        }
        else
        {

#line 131
            _S447 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S447)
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
        accY_0 = _S448;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_5 * rowW_0;



    uint _S449 = cellBase_3 + ry_0 * 8U;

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
        float bw_0 = (as_type<float>((*(grid_3+(_S449 + x_14)))));
        float _S450 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S450)
        {

#line 149
            _S447 = true;

#line 149
        }
        else
        {

#line 149
            _S447 = x_14 == 7U;

#line 149
        }

#line 149
        if(_S447)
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
        accX_0 = _S450;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1095 "shaders/include/pt_core.slang"
struct ShadowRay_0
{
    bool valid_1;
    float3 org_4;
    float tmax_2;
    float3 dir_6;
    float3 contrib_0;
};


#line 1967
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, KernelContext_0 thread* kernelContext_54)
{

#line 1967
    bool _S451;

#line 1967
    uint k_7;

#line 1972
    shadowOut_0->valid_1 = false;
    float3 _S452 = float3(0.0f) ;

#line 1973
    shadowOut_0->org_4 = _S452;
    shadowOut_0->tmax_2 = 0.0f;
    shadowOut_0->dir_6 = _S452;
    shadowOut_0->contrib_0 = _S452;

#line 1976
    float _S453 = pf_0(20U, kernelContext_54);

#line 1976
    float _S454 = pf_0(21U, kernelContext_54);

#line 1976
    float _S455 = pf_0(22U, kernelContext_54);
    float3 _S456 = float3(_S453, _S454, _S455);

#line 1977
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1978
        alive_0 = kernelContext_54->params_0[int(28)] != 0U;

#line 1978
    }
    else
    {

#line 1978
        alive_0 = false;

#line 1978
    }
    uint _S457 = kernelContext_54->params_0[int(5)];
    uint emitterCount_1 = kernelContext_54->params_0[int(23)];
    bool hasEnv_0 = kernelContext_54->params_0[int(24)] > 0U;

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
    (&rng_6)->state_0 = st_2->rng_0;

#line 1985
    uint cls_5 = st_2->cls_0;

#line 1985
    float3 dir_7 = st_2->dir_0;

#line 1985
    float3 org_5 = st_2->org_0;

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
                _S451 = depth_4 == 0U;

#line 1996
            }
            else
            {

#line 1996
                _S451 = false;

#line 1996
            }

#line 1996
            if(_S451)
            {

#line 1996
                _S451 = kernelContext_54->params_0[int(36)] != 0U;

#line 1996
            }
            else
            {

#line 1996
                _S451 = false;

#line 1996
            }

#line 1996
            if(_S451)
            {

#line 1996
                restirClear_0(pixel_10, kernelContext_54);

#line 1996
            }


            bool _S458 = depth_4 == 0U;

#line 1999
            if(_S458)
            {

#line 1999
                _S451 = kernelContext_54->params_0[int(42)] != 0U;

#line 1999
            }
            else
            {

#line 1999
                _S451 = false;

#line 1999
            }

#line 1999
            if(_S451)
            {

#line 1999
                alive_0 = false;


                break;
            }

            float3 _S459 = thr_1 * _S456;

#line 2005
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S459, kernelContext_54);
            if(alive_0)
            {

#line 2006
                addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, _S459, kernelContext_54);

#line 2006
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 2013
                        _S451 = depth_4 == 1U;

#line 2013
                    }
                    else
                    {

#line 2013
                        _S451 = false;

#line 2013
                    }
                    if(_S451)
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
                    float _S460 = envPdf_0(dir_7, kernelContext_54);

                    float pl_1 = envPickP_0 * _S460;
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
                if(_S458)
                {

#line 2020
                    float3 _S461 = envRadianceBilinear_0(dir_7, kernelContext_54);

#line 2020
                    envCol_0 = _S461;

#line 2020
                }
                else
                {

#line 2020
                    float3 _S462 = envRadiance_0(dir_7, kernelContext_54);

#line 2020
                    envCol_0 = _S462;

#line 2020
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 2021
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, envContrib_0, kernelContext_54);

                if(alive_0)
                {

#line 2023
                    addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, envContrib_0, kernelContext_54);

#line 2023
                }

#line 2008
            }

#line 2027
            if(depth_4 >= 1U)
            {

#line 2027
                alive_0 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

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
                    float3 _S463 = envRadiance_0(dir_7, kernelContext_54);

#line 2029
                    envCol_0 = _S463;

#line 2029
                }
                else
                {

#line 2029
                    envCol_0 = _S452;

#line 2029
                }

#line 2029
                float3 incBg_0 = _S456 + envCol_0;
                uint writeHalf_1 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2030
                float _S464 = pf_0(115U, kernelContext_54);
                guideRecord_0(guideGrid_1, writeHalf_1, org_5, dir_7, _S464, lum_0(incBg_0));

#line 2027
            }

#line 2027
            alive_0 = false;

#line 2034
            break;
        }

#line 2034
        uint _S465 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S466 = inst_5 + 3U;

#line 2038
        uint instFlags_0 = kernelContext_54->instances_0[_S466] >> 24U;
        bool _S467 = depth_4 == 0U;

#line 2039
        if(_S467)
        {

#line 2039
            _S451 = (instFlags_0 & 32U) != 0U;

#line 2039
        }
        else
        {

#line 2039
            _S451 = false;

#line 2039
        }

#line 2039
        if(_S451)
        {

#line 2039
            alive_0 = false;



            break;
        }

#line 2043
        uint _S468 = hq_0->prim_0;

        uint tri_3 = kernelContext_54->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_54->instances_0[inst_5];
        uint i0_2 = kernelContext_54->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_54->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_54->indices_0[tri_3 + 2U] + vo_3;

#line 2049
        InstXform_0 _S469 = loadInstXform_0(inst_5 + 4U, kernelContext_54);

#line 2049
        float3 _S470 = vertexPos_0(i0_2, kernelContext_54);

#line 2049
        thread InstXform_0 _S471 = _S469;

#line 2049
        float3 _S472 = xformPoint_0(&_S471, _S470);

#line 2049
        float3 _S473 = vertexPos_0(i1_1, kernelContext_54);

#line 2049
        thread InstXform_0 _S474 = _S469;

#line 2049
        float3 _S475 = xformPoint_0(&_S474, _S473);

#line 2049
        float3 _S476 = vertexPos_0(i2_1, kernelContext_54);

#line 2049
        thread InstXform_0 _S477 = _S469;

#line 2049
        float3 _S478 = xformPoint_0(&_S477, _S476);

#line 2055
        float3 e1_1 = _S475 - _S472;
        float3 e2_1 = _S478 - _S472;
        float3 _S479 = cross(e1_1, e2_1);

#line 2057
        float3 nOut_0 = normalize(_S479);
        float3 wo_2 = - dir_7;
        float _S480 = dot(nOut_0, wo_2);

#line 2059
        bool outside_1 = _S480 > 0.0f;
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
        float _S481 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_5 + dir_7 * float3(_S481) ;

#line 2063
        float b1_2;

#line 2063
        float b2_2;

#line 2069
        if(hq_0->hasBary_0)
        {

            float _S482 = hq_0->bary_0.y;

#line 2072
            b1_2 = hq_0->bary_0.x;

#line 2072
            b2_2 = _S482;

#line 2069
        }
        else
        {

#line 2076
            float3 e3_0 = hit_1 - _S472;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S483 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S484 = dot(e3_0, e1_1);

#line 2081
            float _S485 = dot(e3_0, e2_1);
            float _S486 = (d11_0 * _S485 - d12_0 * _S484) / _S483;

#line 2082
            b1_2 = (d22_0 * _S484 - d12_0 * _S485) / _S483;

#line 2082
            b2_2 = _S486;

#line 2069
        }

#line 2084
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2084
        bool _S487;

        if(alphaCompiled_0)
        {

#line 2086
            _S487 = kernelContext_54->params_0[int(81)] != 0U;

#line 2086
        }
        else
        {

#line 2086
            _S487 = false;

#line 2086
        }

#line 2086
        bool _S488;

#line 2086
        uint texCoat_0;

#line 2086
        float3 ns_2;

#line 2086
        float3 p_20;

#line 2086
        float3 n_18;

#line 2086
        float3 albedo_3;

#line 2086
        if(_S487)
        {

#line 2086
            float _S489 = opacityAt_0(_S465, _S468, float2(b1_2, b2_2), kernelContext_54);


            if(_S489 < 1.0f)
            {

#line 2089
                float _S490 = Rng_next_0(&rng_6);

#line 2089
                _S488 = _S490 >= _S489;

#line 2089
            }
            else
            {

#line 2089
                _S488 = false;

#line 2089
            }

#line 2089
            if(_S488)
            {
                uint miPass_0 = kernelContext_54->instances_0[inst_5 + 2U] * 56U;
                float volDens_0 = kernelContext_54->materials_0[miPass_0 + 31U];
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
                    float3 volAbs_0 = float3(kernelContext_54->materials_0[miPass_0 + 28U], kernelContext_54->materials_0[miPass_0 + 29U], kernelContext_54->materials_0[miPass_0 + 30U]);
                    float3 _S491 = float3(1.0f) ;

#line 2096
                    float3 sigmaA_0 = ((_S491 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S492 = hit_1 + dir_7 * float3(9.9999997473787516e-05f) ;

#line 2097
                    k_7 = 0U;

#line 2097
                    ns_2 = _S492;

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
                        (&wRay_0)->Direction_0 = dir_7;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_54->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2109
                            bool _S493 = ((&wq_0)->next());

#line 2109
                            if(_S493)
                            {
                            }
                            else
                            {

#line 2109
                                break;
                            }

#line 2109
                        }
                        uint _S494 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2110
                        if(_S494 != 1U)
                        {

#line 2110
                            alive_0 = false;
                            break;
                        }

#line 2112
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S495 = ((&wq_0)->get_committed_instance_id());

#line 2114
                        uint _S496 = ((&wq_0)->get_committed_primitive_id());

#line 2114
                        float2 _S497 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2114
                        float _S498 = opacityAt_0(_S495, _S496, _S497, kernelContext_54);
                        if(_S498 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_7 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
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
                        p_20 = exp(- sigmaA_0 * float3(envPickP_0) );

#line 2123
                    }
                    else
                    {

#line 2123
                        p_20 = _S452;

#line 2123
                    }
                    if(hasEnv_0)
                    {

#line 2124
                        float3 _S499 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_54);

#line 2124
                        n_18 = _S499;

#line 2124
                    }
                    else
                    {

#line 2124
                        n_18 = _S456;

#line 2124
                    }

#line 2124
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2127
                        if(texCoat_0 < _S457)
                        {
                        }
                        else
                        {

#line 2127
                            albedo_3 = _S452;

#line 2127
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_54->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 7U])))));
                            float _S500 = sWi_0.y;

#line 2133
                            if(_S500 > 0.0f)
                            {

#line 2133
                                bool _S501 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_54);

#line 2133
                                _S451 = !_S501;

#line 2133
                            }
                            else
                            {

#line 2133
                                _S451 = false;

#line 2133
                            }

#line 2133
                            if(_S451)
                            {

#line 2133
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_54->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S500)) , _S452, float3(0.2800000011920929f) );

#line 2133
                            }
                            else
                            {

#line 2133
                                albedo_3 = _S452;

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
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S491 - p_20) * (volAbs_0 * (float3(0.045000001788139343f)  * n_18 + albedo_3)), kernelContext_54);

#line 2143
                    if(!alive_0)
                    {

#line 2143
                        alive_0 = false;


                        break;
                    }

#line 2146
                    thr_1 = thr_1 * p_20;

#line 2093
                }

#line 2093
                org_5 = hit_1 + dir_7 * float3(9.9999997473787516e-05f) ;

#line 2093
                alive_0 = true;

#line 2151
                break;
            }

#line 2086
        }

#line 2154
        float3 _S502 = offsetRayT_0(hit_1, envCol_0, _S481);
        bool _S503 = depth_4 == 1U;

#line 2155
        if(_S503)
        {

#line 2155
            _S488 = st_2->gi_0;

#line 2155
        }
        else
        {

#line 2155
            _S488 = false;

#line 2155
        }

#line 2155
        if(_S488)
        {

            uint _S504 = restirBase_0(pixel_10, kernelContext_54->params_0[int(6)] & 1U);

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
                *(kernelContext_54->restir_0+(_S504 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_54->restir_0+(_S504 + 19U + k_7)) = envCol_0[k_7];

#line 2159
                k_7 = k_7 + 1U;

#line 2159
            }

#line 2164
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2155
        }

#line 2155
        float3 _S505 = vertexNormal_0(i0_2, kernelContext_54);

#line 2155
        float3 _S506 = vertexNormal_0(i1_1, kernelContext_54);

#line 2155
        float3 _S507 = vertexNormal_0(i2_1, kernelContext_54);

#line 2155
        float3 _S508 = float3(b0_1) ;

#line 2172
        float3 nsObj_1 = _S508 * _S505 + float3(b1_2)  * _S506 + float3(b2_2)  * _S507;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2174
            thread InstXform_0 _S509 = _S469;

#line 2174
            NormalXform_0 _S510 = makeNormalXform_0(&_S509);

#line 2174
            thread NormalXform_0 _S511 = _S510;

#line 2174
            float3 _S512 = xformNormal_0(&_S511, _S505);

#line 2174
            thread NormalXform_0 _S513 = _S510;

#line 2174
            float3 _S514 = xformNormal_0(&_S513, _S506);

#line 2174
            thread NormalXform_0 _S515 = _S510;

#line 2174
            float3 _S516 = xformNormal_0(&_S515, _S507);

#line 2180
            float3 ns_3 = normalize(_S508 * _S512 + float3(b1_2)  * _S514 + float3(b2_2)  * _S516);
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
            p_20 = offsetRayT_0(shadingPointOffset_0(hit_1, _S472, _S475, _S478, _S512, _S514, _S516, b1_2, b2_2, envCol_0), envCol_0, _S481);

#line 2174
        }
        else
        {

#line 2174
            ns_2 = nOut_0;

#line 2174
            p_20 = _S502;

#line 2174
        }

#line 2186
        if(outside_1)
        {

#line 2186
            n_18 = ns_2;

#line 2186
        }
        else
        {

#line 2186
            n_18 = - ns_2;

#line 2186
        }


        uint _S517 = inst_5 + 2U;

#line 2189
        uint mi_3 = kernelContext_54->instances_0[_S517] * 56U;
        uint matFlags_1 = (as_type<uint>((kernelContext_54->materials_0[mi_3 + 35U])));
        float3 albedo_4 = float3(kernelContext_54->materials_0[mi_3], kernelContext_54->materials_0[mi_3 + 1U], kernelContext_54->materials_0[mi_3 + 2U]);
        if((matFlags_1 & 1U) != 0U)
        {
            uint _S518 = 8U * i0_2;
            uint _S519 = 8U * i1_1;
            uint _S520 = 8U * i2_1;

#line 2196
            albedo_3 = albedo_4 * (_S508 * float3(kernelContext_54->uvs_0[_S518 + 4U], kernelContext_54->uvs_0[_S518 + 5U], kernelContext_54->uvs_0[_S518 + 6U]) + float3(b1_2)  * float3(kernelContext_54->uvs_0[_S519 + 4U], kernelContext_54->uvs_0[_S519 + 5U], kernelContext_54->uvs_0[_S519 + 6U]) + float3(b2_2)  * float3(kernelContext_54->uvs_0[_S520 + 4U], kernelContext_54->uvs_0[_S520 + 5U], kernelContext_54->uvs_0[_S520 + 6U]));

#line 2192
        }
        else
        {

#line 2192
            albedo_3 = albedo_4;

#line 2192
        }

#line 2200
        uint texBase_0 = uint(kernelContext_54->materials_0[mi_3 + 10U]);
        uint texMR_0 = uint(kernelContext_54->materials_0[mi_3 + 11U]);
        uint texEm_0 = uint(kernelContext_54->materials_0[mi_3 + 12U]);
        uint texNm_1 = uint(kernelContext_54->materials_0[mi_3 + 13U]);

#line 2203
        float aniso_0;
        if(layeredBsdfCompiled_0)
        {

#line 2204
            aniso_0 = clamp(kernelContext_54->materials_0[mi_3 + 32U], 0.0f, 1.0f);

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
            anisoRot_0 = kernelContext_54->materials_0[mi_3 + 33U];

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
            k_7 = uint(kernelContext_54->materials_0[mi_3 + 34U]);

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
            texCoat_0 = uint(kernelContext_54->materials_0[mi_3 + 36U]);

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
            texCoatRough_0 = uint(kernelContext_54->materials_0[mi_3 + 37U]);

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
            texSheenCol_0 = uint(kernelContext_54->materials_0[mi_3 + 38U]);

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
            texSheenRough_0 = uint(kernelContext_54->materials_0[mi_3 + 39U]);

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
            texTrans_0 = uint(kernelContext_54->materials_0[mi_3 + 40U]);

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
            texSss_0 = uint(kernelContext_54->materials_0[mi_3 + 41U]);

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
            texIrid_0 = uint(kernelContext_54->materials_0[mi_3 + 46U]);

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
            texIridThick_0 = uint(kernelContext_54->materials_0[mi_3 + 47U]);

#line 2214
        }
        else
        {

#line 2214
            texIridThick_0 = 0U;

#line 2214
        }
        uint texOccl_0 = uint(kernelContext_54->materials_0[mi_3 + 48U]);
        float occlStrength_0 = kernelContext_54->materials_0[mi_3 + 49U];

        float2 _S521 = float2(1.0f) ;
        float3 _S522 = float3(1.0f) ;
        float3 _S523 = float3(1.0f, 0.5f, 1.0f);

#line 2220
        bool _S524;

#line 2231
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0 + texOccl_0) > 0U)
        {

#line 2231
            _S524 = true;

#line 2231
        }
        else
        {

#line 2231
            _S524 = aniso_0 > 9.9999997473787516e-05f;

#line 2231
        }

#line 2231
        bool _S525;

#line 2231
        bool _S526;

#line 2231
        bool _S527;

#line 2231
        bool _S528;

#line 2231
        bool _S529;

#line 2231
        bool _S530;

#line 2231
        bool _S531;

#line 2231
        bool _S532;

#line 2231
        bool _S533;

#line 2231
        bool useRwSss_0;

#line 2231
        bool _S534;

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
        float3 n_19;

#line 2231
        float3 uvTg_0;

#line 2231
        float2 texRM_0;

#line 2231
        if(_S524)
        {
            uint _S535 = 8U * i0_2;

#line 2233
            float2 uv0_2 = float2(kernelContext_54->uvs_0[_S535], kernelContext_54->uvs_0[_S535 + 1U]);
            uint _S536 = 8U * i1_1;
            uint _S537 = 8U * i2_1;
            float2 _S538 = float2(kernelContext_54->uvs_0[_S536], kernelContext_54->uvs_0[_S536 + 1U]) - uv0_2;

#line 2236
            float2 _S539 = float2(kernelContext_54->uvs_0[_S537], kernelContext_54->uvs_0[_S537 + 1U]) - uv0_2;

#line 2236
            float2 uv_5 = uv0_2 + float2(b1_2)  * _S538 + float2(b2_2)  * _S539;


            float _S540 = _S538.x;

#line 2239
            float _S541 = _S539.y;

#line 2239
            float _S542 = _S540 * _S541;

#line 2239
            float _S543 = _S538.y;

#line 2239
            float _S544 = _S539.x;

#line 2239
            float uvPerWorld_0 = sqrt(abs(_S542 - _S543 * _S544) / max(length(_S479), 9.99999968265522539e-21f));
            float _S545 = st_2->pathLen_0;

#line 2240
            float _S546 = pf_0(27U, kernelContext_54);

#line 2240
            float footprint_1 = _S545 * _S546 / max(abs(dot(nOut_0, dir_7)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_1 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_54->uvs_0[_S535 + 2U], kernelContext_54->uvs_0[_S535 + 3U]);

#line 2246
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_54->uvs_0[_S536 + 2U], kernelContext_54->uvs_0[_S536 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_54->uvs_0[_S537 + 2U], kernelContext_54->uvs_0[_S537 + 3U]) - u10_0);

#line 2244
                }
                else
                {

#line 2244
                    texRM_0 = uv_5;

#line 2244
                }

#line 2244
                float3 _S547 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_54);

#line 2244
                albedo_5 = albedo_3 * _S547;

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
                float3 _S548 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2253
                texRM_0 = _S548.yz;

#line 2253
            }
            else
            {

#line 2253
                texRM_0 = _S521;

#line 2253
            }

            if(texEm_0 > 0U)
            {

#line 2255
                float3 _S549 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2255
                texEmission_0 = _S549;

#line 2255
            }
            else
            {

#line 2255
                texEmission_0 = _S522;

#line 2255
            }

            if(layeredBsdfCompiled_0)
            {

#line 2257
                _S525 = k_7 > 0U;

#line 2257
            }
            else
            {

#line 2257
                _S525 = false;

#line 2257
            }

#line 2257
            if(_S525)
            {

#line 2257
                float3 _S550 = sampleTexture_0(k_7 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2257
                anisoTexVal_0 = _S550;

#line 2257
            }
            else
            {

#line 2257
                anisoTexVal_0 = _S523;

#line 2257
            }

            if(layeredBsdfCompiled_0)
            {

#line 2259
                _S526 = texCoat_0 > 0U;

#line 2259
            }
            else
            {

#line 2259
                _S526 = false;

#line 2259
            }

#line 2259
            if(_S526)
            {

#line 2259
                float3 _S551 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2259
                texCoatMul_0 = _S551.x;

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
                _S527 = texCoatRough_0 > 0U;

#line 2261
            }
            else
            {

#line 2261
                _S527 = false;

#line 2261
            }

#line 2261
            if(_S527)
            {

#line 2261
                float3 _S552 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2261
                texCoatRoughMul_0 = _S552.y;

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
                _S528 = texSheenCol_0 > 0U;

#line 2263
            }
            else
            {

#line 2263
                _S528 = false;

#line 2263
            }

#line 2263
            if(_S528)
            {

#line 2263
                float3 _S553 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2263
                texSheenColMul_0 = _S553;

#line 2263
            }
            else
            {

#line 2263
                texSheenColMul_0 = _S522;

#line 2263
            }

            if(layeredBsdfCompiled_0)
            {

#line 2265
                _S529 = texSheenRough_0 > 0U;

#line 2265
            }
            else
            {

#line 2265
                _S529 = false;

#line 2265
            }

#line 2265
            if(_S529)
            {

#line 2265
                float3 _S554 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2265
                texSheenRoughMul_0 = _S554.x;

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
                _S530 = texTrans_0 > 0U;

#line 2267
            }
            else
            {

#line 2267
                _S530 = false;

#line 2267
            }

#line 2267
            if(_S530)
            {

#line 2267
                float3 _S555 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2267
                texTransMul_0 = _S555.x;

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
                _S531 = texSss_0 > 0U;

#line 2269
            }
            else
            {

#line 2269
                _S531 = false;

#line 2269
            }

#line 2269
            if(_S531)
            {

#line 2269
                float3 _S556 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2269
                texSssMul_0 = _S556.x;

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
                _S532 = texIrid_0 > 0U;

#line 2271
            }
            else
            {

#line 2271
                _S532 = false;

#line 2271
            }

#line 2271
            if(_S532)
            {

#line 2271
                float3 _S557 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2271
                texIridMul_0 = _S557.x;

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
                _S533 = texIridThick_0 > 0U;

#line 2273
            }
            else
            {

#line 2273
                _S533 = false;

#line 2273
            }

#line 2273
            if(_S533)
            {

#line 2273
                float3 _S558 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2273
                texIridThickVal_0 = _S558.y;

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
                float3 _S559 = sampleTexture_0(texOccl_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2275
                occlFactor_0 = mix(1.0f, _S559.x, occlStrength_0);

#line 2275
            }
            else
            {

#line 2275
                occlFactor_0 = 1.0f;

#line 2275
            }

            bool _S560 = texNm_1 > 0U;

#line 2277
            if(_S560)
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

                float det_1 = _S542 - _S544 * _S543;

#line 2280
                float3 _S561 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S541)  - e2_1 * float3(_S543) ) / _S561;
                float3 dPdv_1 = (e2_1 * float3(_S540)  - e1_1 * float3(_S544) ) / _S561;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2284
                    _S534 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2284
                }
                else
                {

#line 2284
                    _S534 = false;

#line 2284
                }

#line 2284
                if(_S534)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S560)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2292
                            n_19 = - bt_2;

#line 2292
                        }
                        else
                        {

#line 2292
                            n_19 = bt_2;

#line 2292
                        }

#line 2292
                        float3 _S562 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_54);

                        float3 nt_1 = _S562 * float3(2.0f)  - float3(1.0f) ;
                        uint _S563 = mi_3 + 14U;

#line 2295
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_54->materials_0[_S563]))  * tg_3 + float3((nt_1.y * kernelContext_54->materials_0[_S563]))  * n_19 + float3(nt_1.z)  * ns_2);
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
                        n_19 = uvTg_0;

#line 2289
                    }
                    else
                    {

#line 2289
                        n_19 = n_18;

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
                    n_19 = n_18;

#line 2284
                    hasUvTg_0 = false;

#line 2284
                    uvTg_0 = _S452;

#line 2284
                }

#line 2277
            }
            else
            {

#line 2277
                n_19 = n_18;

#line 2277
                hasUvTg_0 = false;

#line 2277
                uvTg_0 = _S452;

#line 2277
            }

#line 2231
        }
        else
        {

#line 2231
            n_19 = n_18;

#line 2231
            texEmission_0 = _S522;

#line 2231
            texRM_0 = _S521;

#line 2231
            texTransMul_0 = 1.0f;

#line 2231
            texSssMul_0 = 1.0f;

#line 2231
            hasUvTg_0 = false;

#line 2231
            uvTg_0 = _S452;

#line 2231
            anisoTexVal_0 = _S523;

#line 2231
            texCoatMul_0 = 1.0f;

#line 2231
            texCoatRoughMul_0 = 1.0f;

#line 2231
            texSheenColMul_0 = _S522;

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
        float woN_0 = dot(n_19, wo_2);

#line 2303
        float3 n_20;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2304
            n_20 = normalize(n_19 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2304
        }
        else
        {

#line 2304
            n_20 = n_19;

#line 2304
        }


        float3 _S564 = float3(kernelContext_54->materials_0[mi_3 + 3U], kernelContext_54->materials_0[mi_3 + 4U], kernelContext_54->materials_0[mi_3 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2309
            uint _S565 = emitMask_0(_S465, kernelContext_54);

#line 2309
            uint _S566 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_54);

#line 2309
            _S525 = (_S565 & _S566) == 0U;

#line 2309
        }
        else
        {

#line 2309
            _S525 = false;

#line 2309
        }

#line 2309
        float3 le_1;

#line 2309
        if(_S525)
        {

#line 2309
            le_1 = _S452;

#line 2309
        }
        else
        {

#line 2309
            le_1 = _S564;

#line 2309
        }

#line 2309
        float3 _S567 = float3(0.0f) ;

#line 2309
        float dispersion_1;

#line 2309
        uint objMat_4;

        if(any(le_1 > _S567))
        {

            uint eb_0 = kernelContext_54->instances_0[_S466] & 16777215U;

            bool _S568 = eb_0 != 0U;

#line 2316
            if(_S568)
            {
                uint triIdx_1 = eb_0 - 1U + _S468;
                uint e_2 = triIdx_1 * 16U;

                float _S569 = max(abs(_S480), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S569, kernelContext_54->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2325
                        if(st_2->restir_1)
                        {

#line 2325
                            _S526 = _S503;

#line 2325
                        }
                        else
                        {

#line 2325
                            _S526 = false;

#line 2325
                        }

#line 2325
                        _S526 = !_S526;

#line 2325
                    }
                    else
                    {

#line 2325
                        _S526 = false;

#line 2325
                    }

#line 2325
                    if(_S526)
                    {

#line 2325
                        _S527 = kernelContext_54->params_0[int(111)] > 0U;

#line 2325
                    }
                    else
                    {

#line 2325
                        _S527 = false;

#line 2325
                    }

#line 2325
                    if(_S527)
                    {
                        if(_S569 > 9.9999997473787516e-06f)
                        {

#line 2327
                            _S528 = spHit_0 > 0.0f;

#line 2327
                        }
                        else
                        {

#line 2327
                            _S528 = false;

#line 2327
                        }

#line 2327
                        if(_S528)
                        {

#line 2327
                            float _S570 = lightTreePdf_0(triIdx_1, org_5, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_54);


                            float pl_2 = st_2->prevPTree_0 * _S570 * _S481 * _S481 / (max(kernelContext_54->emitters_0[e_2 + 12U], 1.00000000317107685e-30f) * _S569);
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
                            _S528 = _S503;

#line 2337
                        }
                        else
                        {

#line 2337
                            _S528 = false;

#line 2337
                        }

#line 2337
                        if(_S528)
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
                        float pl_3 = wB_0 * kernelContext_54->emitters_0[e_2 + 13U] * _S481 * _S481 / (kernelContext_54->emitters_0[e_2 + 12U] * _S569);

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
                float _S571 = wB_0;

#line 2313
                wB_0 = spHit_0;

#line 2313
                dispersion_1 = _S571;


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

            if(depth_4 >= 1U)
            {

#line 2344
                _S526 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

#line 2344
            }
            else
            {

#line 2344
                _S526 = false;

#line 2344
            }

#line 2344
            if(_S526)
            {

#line 2344
                _S527 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2344
            }
            else
            {

#line 2344
                _S527 = false;

#line 2344
            }

#line 2344
            if(_S527)
            {
                uint writeHalf_2 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2346
                float _S572 = pf_0(115U, kernelContext_54);
                guideRecord_0(guideGrid_1, writeHalf_2, org_5, dir_7, _S572, lum_0(le_2));

#line 2344
            }

#line 2350
            float3 emitContrib_0 = thr_1 * le_2 * float3(dispersion_1) ;

#line 2350
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, emitContrib_0, kernelContext_54);

            if(alive_0)
            {
                if(_S568)
                {

#line 2354
                    objMat_4 = emitterLightGroup_0(kernelContext_54->emitters_0[(eb_0 - 1U + _S468) * 16U + 15U]);

#line 2354
                }
                else
                {

#line 2354
                    objMat_4 = 0U;

#line 2354
                }

#line 2354
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_54);

#line 2352
            }

#line 2357
            if(_S503)
            {

#line 2357
                _S528 = st_2->gi_0;

#line 2357
            }
            else
            {

#line 2357
                _S528 = false;

#line 2357
            }

#line 2357
            if(_S528)
            {


                uint _S573 = restirScratch_0(pixel_10) + 18U;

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
                    float device* _S574 = kernelContext_54->restir_0+(_S573 + objMat_4);

#line 2363
                    *_S574 = *_S574 + emitContrib_0[objMat_4];

#line 2362
                    objMat_4 = objMat_4 + 1U;

#line 2362
                }

#line 2357
            }

#line 2311
        }

#line 2366
        float metallic_4 = kernelContext_54->materials_0[mi_3 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_54->materials_0[mi_3 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2368
            wB_0 = clamp(kernelContext_54->materials_0[mi_3 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2368
        }
        else
        {

#line 2368
            wB_0 = 0.0f;

#line 2368
        }
        float ior_3 = kernelContext_54->materials_0[mi_3 + 9U];
        if(transmissionCompiled_0)
        {

#line 2370
            dispersion_1 = kernelContext_54->materials_0[mi_3 + 21U];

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
            _S526 = dispersion_1 > 0.0f;

#line 2371
        }
        else
        {

#line 2371
            _S526 = false;

#line 2371
        }

#line 2371
        if(_S526)
        {

#line 2371
            _S527 = wB_0 > 0.0f;

#line 2371
        }
        else
        {

#line 2371
            _S527 = false;

#line 2371
        }

#line 2371
        float ior_4;

#line 2371
        float lambda_2;

#line 2371
        float3 thr_2;

#line 2371
        if(_S527)
        {

#line 2377
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_54->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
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
            float _S575 = ior_4;

#line 1990
            ior_4 = dispersiveIor_0(ior_3, dispersion_1, ior_4);

#line 1990
            lambda_2 = _S575;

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
        if(_S503)
        {

#line 2388
            _S528 = st_2->gi_0;

#line 2388
        }
        else
        {

#line 2388
            _S528 = false;

#line 2388
        }

#line 2388
        if(_S528)
        {

#line 2388
            _S529 = wB_0 > 0.0f;

#line 2388
        }
        else
        {

#line 2388
            _S529 = false;

#line 2388
        }

#line 2388
        if(_S529)
        {

#line 2389
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2388
        }

        float _S576 = max(rough_1 * rough_1, 0.0010000000474974513f);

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
            sss_0 = clamp(kernelContext_54->materials_0[mi_3 + 24U] * texSssMul_0, 0.0f, 1.0f);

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
            sssRad_1 = float3(kernelContext_54->materials_0[mi_3 + 25U], kernelContext_54->materials_0[mi_3 + 26U], kernelContext_54->materials_0[mi_3 + 27U]);

#line 2394
        }
        else
        {

#line 2394
            sssRad_1 = _S452;

#line 2394
        }
        float _S577 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));
        if(sssCompiled_0)
        {

#line 2396
            _S530 = outside_1;

#line 2396
        }
        else
        {

#line 2396
            _S530 = false;

#line 2396
        }

#line 2396
        if(_S530)
        {

#line 2396
            _S531 = sss_0 > 0.0010000000474974513f;

#line 2396
        }
        else
        {

#line 2396
            _S531 = false;

#line 2396
        }

#line 2396
        if(_S531)
        {

#line 2396
            _S532 = _S577 > 9.9999997473787516e-06f;

#line 2396
        }
        else
        {

#line 2396
            _S532 = false;

#line 2396
        }

#line 2396
        if(_S532)
        {

#line 2396
            _S533 = metallic_4 < 0.99900001287460327f;

#line 2396
        }
        else
        {

#line 2396
            _S533 = false;

#line 2396
        }

#line 2396
        if(_S533)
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
            _S534 = aniso_0 > 9.9999997473787516e-05f;

#line 2402
        }
        else
        {

#line 2402
            _S534 = false;

#line 2402
        }

#line 2402
        float alphaX_1;

#line 2402
        float2 qLobe_0;

#line 2402
        if(_S534)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_20 * float3(dot(n_20, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S578 = normalize(tg_4);

#line 2409
                    T_2 = _S578;
                    B_2 = cross(n_20, _S578);

#line 2407
                }
                else
                {

#line 2414
                    basis_0(n_20, &T_2, &B_2);

#line 2407
                }

#line 2404
            }
            else
            {

#line 2419
                basis_0(n_20, &T_2, &B_2);

#line 2404
            }

#line 2421
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S579 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S580 = mapDir_1.x;

#line 2431
                    float _S581 = mapDir_1.y;

#line 2431
                    qLobe_0 = float2(cs_1 * _S580 - sn_0 * _S581, sn_0 * _S580 + cs_1 * _S581);

#line 2428
                }
                else
                {

#line 2428
                    qLobe_0 = _S579;

#line 2428
                }

#line 2428
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2424
            }
            else
            {

#line 2424
                qLobe_0 = _S579;

#line 2424
                alphaX_1 = aniso_0;

#line 2424
            }

#line 2435
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_20, tRot_0);

#line 2437
            alphaX_1 = max(mix(_S576, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2402
        }
        else
        {

#line 2443
            basis_0(n_20, &T_2, &B_2);

#line 2443
            alphaX_1 = _S576;

#line 2402
        }

#line 2445
        float _S582 = max(dot(wo_2, n_20), 9.9999997473787516e-05f);

#line 2445
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S582);
        float fSel_1 = fresnelDielectric_0(_S582, ior_4);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_4;
        (&surf_3)->alpha_5 = _S576;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S576;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_2 = ior_4;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S576 * _S576));

#line 2457
        bool _S583;
        if(kernelContext_54->params_0[int(29)] != 0U)
        {

#line 2458
            _S583 = wB_0 < 1.0f;

#line 2458
        }
        else
        {

#line 2458
            _S583 = false;

#line 2458
        }

#line 2458
        float _S584;
        if(_S583)
        {

#line 2459
            float _S585 = ggxAlbedo_0(_S582, alphaEff_0, kernelContext_54);

#line 2459
            _S584 = fSel_1 * _S585;

#line 2459
        }
        else
        {

#line 2459
            _S584 = fSel_1;

#line 2459
        }

#line 2458
        (&surf_3)->fSelEval_0 = _S584;

#line 2463
        (&surf_3)->tComp_0 = 1.0f;

#line 2463
        bool _S586;
        if(transmissionCompiled_0)
        {

#line 2464
            _S586 = kernelContext_54->params_0[int(29)] != 0U;

#line 2464
        }
        else
        {

#line 2464
            _S586 = false;

#line 2464
        }

#line 2464
        bool _S587;

#line 2464
        if(_S586)
        {

#line 2464
            _S587 = wB_0 > 0.0f;

#line 2464
        }
        else
        {

#line 2464
            _S587 = false;

#line 2464
        }

#line 2464
        bool _S588;

#line 2464
        if(_S587)
        {

#line 2464
            _S588 = rough_1 > 0.0f;

#line 2464
        }
        else
        {

#line 2464
            _S588 = false;

#line 2464
        }

#line 2464
        if(_S588)
        {

#line 2464
            float _S589 = dielectricAlbedo_0(_S582, rough_1, ior_4, outside_1, kernelContext_54);
            (&surf_3)->tComp_0 = 1.0f / max(_S589, 0.10000000149011612f);

#line 2464
        }

#line 2464
        bool _S590;

#line 2464
        bool _S591;

#line 2464
        bool _S592;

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
        float3 p_21;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2470
                coatF_0 = clamp(kernelContext_54->materials_0[mi_3 + 15U] * texCoatMul_0, 0.0f, 1.0f);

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
            float coatR_0 = clamp(kernelContext_54->materials_0[mi_3 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S582, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_54->params_0[int(29)] != 0U)
            {

#line 2475
                _S590 = ((&surf_3)->coat_0) > 0.0f;

#line 2475
            }
            else
            {

#line 2475
                _S590 = false;

#line 2475
            }
            if(_S590)
            {

#line 2476
                float _S593 = ggxAlbedo_0(_S582, (&surf_3)->coatAlpha_0, kernelContext_54);

#line 2476
                aoIndirect_0 = (&surf_3)->coatP_0 * _S593;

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
                p_21 = float3(kernelContext_54->materials_0[mi_3 + 18U], kernelContext_54->materials_0[mi_3 + 19U], kernelContext_54->materials_0[mi_3 + 20U]) * texSheenColMul_0;

#line 2478
            }
            else
            {

#line 2478
                p_21 = _S452;

#line 2478
            }

#line 2478
            (&surf_3)->sheenColor_0 = p_21;
            float _S594 = max(p_21.x, max(p_21.y, p_21.z));
            float _S595 = max(kernelContext_54->materials_0[mi_3 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S595 * _S595;
            if(_S594 > 0.0f)
            {

#line 2482
                float _S596 = sheenAlbedo_0(_S582, _S595, kernelContext_54);

#line 2482
                metallic_5 = _S594 * _S596;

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
                transmission_2 = clamp(kernelContext_54->materials_0[mi_3 + 42U] * texIridMul_0, 0.0f, 1.0f);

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
            (&surf_3)->iridescenceIor_0 = max(kernelContext_54->materials_0[mi_3 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_54->materials_0[mi_3 + 44U], kernelContext_54->materials_0[mi_3 + 45U], texIridThickVal_0);
            if(transmission_2 > 0.0f)
            {

#line 2486
                _S591 = metallic_4 < 1.0f;

#line 2486
            }
            else
            {

#line 2486
                _S591 = false;

#line 2486
            }

#line 2486
            if(_S591)
            {

#line 2486
                _S592 = wB_0 < 1.0f;

#line 2486
            }
            else
            {

#line 2486
                _S592 = false;

#line 2486
            }

#line 2486
            if(_S592)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S582, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_5);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_54->params_0[int(29)] != 0U)
                {

#line 2492
                    float _S597 = ggxAlbedo_0(_S582, alphaEff_0, kernelContext_54);

#line 2492
                    fSel_2 = fSel_3 * _S597;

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
            (&surf_3)->sheenColor_0 = _S452;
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
        bool _S598 = depth_4 >= 1U;

#line 2511
        if(_S598)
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
            _S590 = sssEff_0 > 0.0f;

#line 2518
        }
        else
        {

#line 2518
            _S590 = false;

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
        float3 n_21;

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
        if(_S590)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_4) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S599 = Rng_next_0(&rng_6);

#line 2522
            if(_S599 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2524
                thread float3 ngExit_1;

#line 2524
                thread float3 nExit_1;

#line 2524
                thread float3 rwThr_1;

#line 2524
                bool _S600 = randomWalkSss_0(_S465, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_54);
                if(!_S600)
                {

#line 2525
                    lambda_1 = lambda_2;

#line 2525
                    alive_0 = false;

#line 2525
                    thr_1 = thr_2;
                    break;
                }


                float3 _S601 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S602 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2538
                (&surf_3)->albedo_2 = _S522;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S452;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2548
                metallic_5 = 0.0f;

#line 2548
                transmission_2 = 0.0f;

#line 2548
                p_21 = _S601;

#line 2548
                n_21 = nExit_1;

#line 2548
                woL_8 = _S602;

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
                albedo_6 = _S522;

#line 2522
            }
            else
            {

#line 2553
                float _S603 = 1.0f - sssEff_0;
                float _S604 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2554
                metallic_5 = metallic_4;

#line 2554
                transmission_2 = wB_0;

#line 2554
                p_21 = p_20;

#line 2554
                n_21 = n_20;

#line 2554
                woL_8 = woL_7;

#line 2554
                pSssBranch_0 = pSssBranch_1;

#line 2554
                diffSurfaceShare_0 = _S603;

#line 2554
                neeSurfaceScale_0 = _S604;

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
            p_21 = p_20;

#line 2518
            n_21 = n_20;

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
            _S591 = kernelContext_54->params_0[int(44)] != 0U;

#line 2560
        }
        else
        {

#line 2560
            _S591 = false;

#line 2560
        }

#line 2560
        if(_S591)
        {

#line 2560
            _S592 = _S503;

#line 2560
        }
        else
        {

#line 2560
            _S592 = false;

#line 2560
        }

#line 2560
        bool _S605;

#line 2560
        if(_S592)
        {

#line 2560
            _S605 = cls_5 == 0U;

#line 2560
        }
        else
        {

#line 2560
            _S605 = false;

#line 2560
        }

#line 2560
        bool _S606;

#line 2560
        if(_S605)
        {

#line 2560
            _S606 = !st_2->gi_0;

#line 2560
        }
        else
        {

#line 2560
            _S606 = false;

#line 2560
        }

#line 2560
        bool _S607;

#line 2560
        if(_S606)
        {

#line 2560
            bool _S608 = nrcFallback_0(pixel_10, kernelContext_54);

#line 2560
            _S607 = !_S608;

#line 2560
        }
        else
        {

#line 2560
            _S607 = false;

#line 2560
        }

#line 2560
        bool _S609;
        if(_S607)
        {

#line 2561
            _S609 = metallic_5 == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S609 = false;

#line 2561
        }

#line 2561
        bool _S610;

#line 2561
        if(_S609)
        {

#line 2561
            _S610 = transmission_2 == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S610 = false;

#line 2561
        }

#line 2561
        bool _S611;

#line 2561
        if(_S610)
        {

#line 2561
            _S611 = ((&surf_3)->coat_0) == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S611 = false;

#line 2561
        }

#line 2561
        bool _S612;

#line 2561
        if(_S611)
        {

#line 2561
            _S612 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S612 = false;

#line 2561
        }

#line 2561
        bool nrcCut_0;

#line 2561
        if(_S612)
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
        bool _S613;

#line 2567
        if(restirCompiled_0)
        {

#line 2567
            _S613 = _S467;

#line 2567
        }
        else
        {

#line 2567
            _S613 = false;

#line 2567
        }

#line 2567
        bool _S614;

#line 2567
        if(_S613)
        {

#line 2567
            _S614 = kernelContext_54->params_0[int(36)] != 0U;

#line 2567
        }
        else
        {

#line 2567
            _S614 = false;

#line 2567
        }

#line 2567
        bool _S615;

#line 2567
        bool _S616;

#line 2567
        bool _S617;

#line 2567
        bool suits_0;

#line 2567
        bool _S618;

#line 2567
        bool reDI_0;

#line 2567
        bool _S619;

#line 2567
        bool hasGuideCell_0;

#line 2567
        float camDepth_0;

#line 2567
        if(_S614)
        {
            uint objMat_5 = packObjMat_0(_S465 + 1U, kernelContext_54->instances_0[_S517] + 1U);

#line 2569
            float _S620 = pf_0(11U, kernelContext_54);

#line 2569
            float _S621 = pf_0(15U, kernelContext_54);

#line 2569
            float _S622 = pf_0(19U, kernelContext_54);
            float3 camOrg_0 = float3(_S620, _S621, _S622);

#line 2570
            float _S623 = pf_0(10U, kernelContext_54);

#line 2570
            float _S624 = pf_0(14U, kernelContext_54);

#line 2570
            float _S625 = pf_0(18U, kernelContext_54);

            float _S626 = max(dot(p_21 - camOrg_0, - float3(_S623, _S624, _S625)), 0.0f);

#line 2572
            float _S627 = pf_0(3U, kernelContext_54);
            if(_S627 == 0.0f)
            {

#line 2573
                _S615 = transmission_2 == 0.0f;

#line 2573
            }
            else
            {

#line 2573
                _S615 = false;

#line 2573
            }

#line 2573
            if(_S615)
            {

#line 2573
                _S616 = sssEff_0 <= 0.0099999997764825821f;

#line 2573
            }
            else
            {

#line 2573
                _S616 = false;

#line 2573
            }

#line 2573
            if(_S616)
            {

#line 2573
                _S617 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 2573
            }
            else
            {

#line 2573
                _S617 = false;

#line 2573
            }
            if(_S617)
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
                _S618 = (kernelContext_54->params_0[int(36)] & 1U) != 0U;

#line 2575
            }
            else
            {

#line 2575
                _S618 = false;

#line 2575
            }

#line 2575
            if(_S618)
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
                _S619 = (kernelContext_54->params_0[int(36)] & 2U) != 0U;

#line 2577
            }
            else
            {

#line 2577
                _S619 = false;

#line 2577
            }

#line 2577
            if(_S619)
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
                restirGbuffer_0(pixel_10, p_21, n_21, _S626, (&surf_3)->alpha_5, objMat_5, kernelContext_54);


                if(hasGuideCell_0)
                {

#line 2583
                    thread Surface_0 _S628 = surf_3;

#line 2583
                    restirGIPrepare_0(pixel_10, objMat_5, p_21, n_21, _S626, &_S628, T_2, B_2, woL_8, &rng_6, kernelContext_54);

#line 2583
                }

#line 2580
            }
            else
            {

#line 2580
                restirClear_0(pixel_10, kernelContext_54);

#line 2580
            }

#line 2580
            objMat_4 = objMat_5;

#line 2580
            camDepth_0 = _S626;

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
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_54->params_0[int(43)] * 1759714724U);

#line 2590
        uint _S629 = recvMask_0(_S465, kernelContext_54);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_54->params_0[int(114)] & 1U) != 0U)
        {

#line 2597
            if(sssCompiled_0)
            {

#line 2597
                _S615 = pSssBranch_0 > 0.0f;

#line 2597
            }
            else
            {

#line 2597
                _S615 = false;

#line 2597
            }

#line 2597
            _S615 = !_S615;

#line 2597
        }
        else
        {

#line 2597
            _S615 = false;

#line 2597
        }
        if(_S615)
        {

#line 2598
            _S616 = metallic_5 < 0.80000001192092896f;

#line 2598
        }
        else
        {

#line 2598
            _S616 = false;

#line 2598
        }
        if(_S616)
        {

#line 2599
            _S617 = transmission_2 < 0.5f;

#line 2599
        }
        else
        {

#line 2599
            _S617 = false;

#line 2599
        }
        if(_S617)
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
            _S618 = ((&surf_3)->coat_0) == 0.0f;

#line 2601
        }
        else
        {

#line 2601
            _S618 = false;

#line 2601
        }
        if(_S618)
        {

#line 2602
            _S619 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2602
        }
        else
        {

#line 2602
            _S619 = false;

#line 2602
        }

#line 2596
        if(_S619)
        {

#line 2604
            uint readHalf_1 = (kernelContext_54->params_0[int(114)] >> 1U) & 1U;

#line 2604
            float _S630 = pf_0(115U, kernelContext_54);
            bool _S631 = guideLookup_0(guideGrid_1, readHalf_1, p_21, _S630, &gCellBase_0, &gTotalW_0);

#line 2605
            hasGuideCell_0 = _S631;

#line 2596
        }
        else
        {

#line 2596
            hasGuideCell_0 = false;

#line 2596
        }

#line 2596
        bool _S632;

#line 2608
        if(!alive_0)
        {

#line 2608
            _S632 = !reDI_0;

#line 2608
        }
        else
        {

#line 2608
            _S632 = false;

#line 2608
        }

#line 2608
        bool _S633;

#line 2608
        bool guidedUsed_0;

#line 2608
        bool refracted_0;

#line 2608
        bool _S634;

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
        uint cls_6;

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
        if(_S632)
        {


            uint treeNodes_1 = kernelContext_54->params_0[int(111)];
            uint distantCount_0 = kernelContext_54->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_21);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 2616
                _S633 = transmission_2 > 0.0f;

#line 2616
            }
            else
            {

#line 2616
                _S633 = false;

#line 2616
            }

#line 2616
            if(_S633)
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
                refracted_0 = _S576 >= 0.0020000000949949026f;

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
                float _S635 = lightTreeImportance_0(treeBase_3, 0U, p_21, nTree_0, refracted_0, kernelContext_54);

#line 2619
                qFinal_0 = _S635;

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
                    if(lobeCls_0 < _S457)
                    {
                    }
                    else
                    {

#line 2623
                        break;
                    }
                    uint o_11 = lobeCls_0 * 20U;
                    if(kernelContext_54->lights_0[o_11] != 1U)
                    {

#line 2626
                        _S634 = true;

#line 2626
                    }
                    else
                    {

#line 2626
                        _S634 = (kernelContext_54->lights_0[o_11 + 14U] & _S629) == 0U;

#line 2626
                    }

#line 2626
                    if(_S634)
                    {

#line 2627
                        lobeCls_0 = lobeCls_0 + 1U;

#line 2623
                        continue;
                    }



                    float3 col_0 = float3((as_type<float>((kernelContext_54->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_11 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_11 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_11 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_11 + 7U])))));
                    if(refracted_0)
                    {

#line 2630
                        g1_0 = max(abs(dot(n_21, dWi_0)), 0.10000000149011612f);

#line 2630
                    }
                    else
                    {

#line 2630
                        g1_0 = max(dot(n_21, dWi_0), 0.0f);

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
                float _S636 = pf_0(112U, kernelContext_54);

#line 2634
                g1_0 = max(_S636, 9.9999997473787516e-05f);

#line 2634
            }
            else
            {

#line 2634
                g1_0 = 0.0f;

#line 2634
            }

            float wSum_0 = qFinal_0 + us_0 + g1_0;



            bool _S637 = wSum_0 > 0.0f;

#line 2640
            float pDistant_0;

#line 2640
            if(_S637)
            {
                float pTree_1 = qFinal_0 / wSum_0;
                float pDistant_1 = us_0 / wSum_0;
                float pEnvCat_1 = g1_0 / wSum_0;

                bool _S638 = qFinal_0 > 0.0f;

#line 2646
                if(_S638)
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
                bool _S639 = us_0 > 0.0f;

#line 2646
                if(_S639)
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
                uint _S640 = lobeCls_0 + lobeCls_1;

#line 2646
                bool _S641 = g1_0 > 0.0f;

#line 2646
                if(_S641)
                {

#line 2646
                    cls_6 = 1U;

#line 2646
                }
                else
                {

#line 2646
                    cls_6 = 0U;

#line 2646
                }

#line 2646
                uint nActive_0 = _S640 + cls_6;
                if(nActive_0 > 1U)
                {

                    float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                    if(_S638)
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
                    if(_S639)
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
                    if(_S641)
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
                    float _S642 = pEnvCat_0;

#line 2652
                    pEnvCat_0 = pDistant_0;

#line 2652
                    pDistant_0 = _S642;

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

            if(_S637)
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
                    bool _S643 = lightTreeSample_0(treeBase_3, p_21, nTree_0, refracted_0, ue_1, &taggedId_1, &leafPdf_0, kernelContext_54);
                    if(_S643)
                    {

#line 2676
                        _S634 = leafPdf_0 > 0.0f;

#line 2676
                    }
                    else
                    {

#line 2676
                        _S634 = false;

#line 2676
                    }

#line 2676
                    if(_S634)
                    {
                        float selPdf_0 = pTree_0 * leafPdf_0;
                        if((taggedId_1 & 2147483648U) != 0U)
                        {


                            uint o_12 = (taggedId_1 & 2147483647U) * 20U;
                            if((kernelContext_54->lights_0[o_12 + 14U] & _S629) != 0U)
                            {
                                float3 col_1 = float3((as_type<float>((kernelContext_54->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_12 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_54->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 7U]))));
                                float lRadius_0 = (as_type<float>((kernelContext_54->lights_0[o_12 + 16U])));
                                float3 toL_1 = vec_0 - p_21;
                                float _S644 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_6 = sqrt(_S644);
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
                                    float _S645 = Rng_next_0(&rng_6);

#line 2695
                                    float r_11 = lRadius_0 * sqrt(_S645);
                                    float _S646 = Rng_next_0(&rng_6);

#line 2696
                                    float phi_7 = 6.2831854820251465f * _S646;
                                    thread float3 lt_0;

#line 2697
                                    thread float3 lb_0;
                                    basis_0(wi_7, &lt_0, &lb_0);

                                    float3 toS_0 = vec_0 + (lt_0 * float3(cos(phi_7))  + lb_0 * float3(sin(phi_7)) ) * float3(r_11)  - p_21;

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
                                float3 li_0 = col_1 / float3((_S644 * selPdf_0)) ;
                                uint _S647 = o_12 + 15U;

#line 2706
                                if(kernelContext_54->lights_0[_S647] != 0U)
                                {

#line 2706
                                    float _S648 = iesFactor_0(kernelContext_54->lights_0[_S647] - 1U, - wiL_7, kernelContext_54);

#line 2706
                                    w_11 = li_0 * float3(_S648) ;

#line 2706
                                }
                                else
                                {

#line 2706
                                    w_11 = li_0;

#line 2706
                                }

                                if(kernelContext_54->lights_0[o_12] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_54->lights_0[o_12 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_54->lights_0[o_12 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_12 + 12U]))));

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
                                float c_13 = dot(n_21, wiL_7);

#line 2714
                                float3 sContrib_0;
                                if(c_13 > 0.0f)
                                {
                                    float3 _S649 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2717
                                    thread Surface_0 _S650 = surf_3;

#line 2717
                                    Lobes_0 _S651 = evalLobes_0(&_S650, woL_8, _S649, kernelContext_54);

#line 2717
                                    thread Lobes_0 l_4 = _S651;
                                    float3 _S652 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2718
                                    (&l_4)->diffuse_0 = _S652;
                                    float3 contrib_1 = thr_4 * (_S652 + (&l_4)->specular_1) * wiL_8 * float3(neeSurfaceScale_0) ;
                                    bool _S653 = any(contrib_1 > _S567);

#line 2720
                                    if(_S653)
                                    {



                                        float _S654 = dist_5 - 0.0010000000474974513f;

#line 2725
                                        sDir_0 = wiL_7;

#line 2725
                                        sTMax_0 = _S654;

#line 2725
                                        w_12 = contrib_1;

#line 2720
                                    }
                                    else
                                    {

#line 2720
                                        sDir_0 = _S452;

#line 2720
                                        sTMax_0 = 0.0f;

#line 2720
                                        w_12 = _S452;

#line 2720
                                    }

#line 2668
                                    float3 _S655 = w_12;

#line 2668
                                    ok_1 = _S653;

#line 2668
                                    w_12 = p_21;

#line 2668
                                    sContrib_0 = _S655;

#line 2668
                                    sCls_0 = cls_5;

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
                                        float3 _S656 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2731
                                        thread Surface_0 _S657 = surf_3;

#line 2731
                                        float3 _S658 = evalTransmissive_0(&_S657, woL_8, _S656);
                                        float3 ct_0 = thr_4 * _S658 * wiL_8 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S567))
                                        {

                                            float3 _S659 = offsetRayT_0(hit_2, - ng_2, _S481);

                                            float _S660 = dist_5 - 0.0010000000474974513f;

                                            if(_S467)
                                            {

#line 2740
                                                lobeCls_0 = 2U;

#line 2740
                                            }
                                            else
                                            {

#line 2740
                                                lobeCls_0 = cls_5;

#line 2740
                                            }

#line 2740
                                            haveShadow_0 = true;

#line 2740
                                            w_12 = _S659;

#line 2740
                                            sDir_0 = wiL_7;

#line 2740
                                            sTMax_0 = _S660;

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
                                            w_12 = p_21;

#line 2733
                                            sDir_0 = _S452;

#line 2733
                                            sTMax_0 = 0.0f;

#line 2733
                                            sContrib_0 = _S452;

#line 2733
                                            sCls_0 = cls_5;

#line 2733
                                        }

#line 2729
                                    }
                                    else
                                    {

#line 2729
                                        haveShadow_0 = false;

#line 2729
                                        w_12 = p_21;

#line 2729
                                        sDir_0 = _S452;

#line 2729
                                        sTMax_0 = 0.0f;

#line 2729
                                        sContrib_0 = _S452;

#line 2729
                                        sCls_0 = cls_5;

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
                                w_11 = p_21;

#line 2684
                                wiL_8 = _S452;

#line 2684
                                sTMax_0 = 0.0f;

#line 2684
                                w_12 = _S452;

#line 2684
                                sCls_0 = cls_5;

#line 2684
                            }

#line 2679
                        }
                        else
                        {

#line 2748
                            uint e_3 = taggedId_1 * 16U;

                            if(depth_4 < 2U)
                            {

#line 2750
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2750
                            }
                            else
                            {

#line 2751
                                float _S661 = Rng_next_0(&rng_6);

#line 2751
                                float _S662 = Rng_next_0(&rng_6);

#line 2751
                                qLobe_0 = float2(_S661, _S662);

#line 2750
                            }

                            float su_1 = sqrt(qLobe_0.x);
                            float3 a_9 = float3(kernelContext_54->emitters_0[e_3], kernelContext_54->emitters_0[e_3 + 1U], kernelContext_54->emitters_0[e_3 + 2U]);
                            float3 b_4 = float3(kernelContext_54->emitters_0[e_3 + 3U], kernelContext_54->emitters_0[e_3 + 4U], kernelContext_54->emitters_0[e_3 + 5U]);
                            float3 cVert_0 = float3(kernelContext_54->emitters_0[e_3 + 6U], kernelContext_54->emitters_0[e_3 + 7U], kernelContext_54->emitters_0[e_3 + 8U]);
                            float _S663 = qLobe_0.y;

                            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_4 * float3((su_1 * (1.0f - _S663)))  + cVert_0 * float3((su_1 * _S663))  - p_21;
                            float d2_1 = dot(toL_2, toL_2);
                            float dist_8 = sqrt(max(d2_1, 9.999999960041972e-13f));
                            float3 wi_8 = toL_2 / float3(dist_8) ;
                            float cosi_5 = dot(n_21, wi_8);
                            float cosl_1 = abs(dot(normalize(cross(b_4 - a_9, cVert_0 - a_9)), - wi_8));
                            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_54->emitters_0[e_3 + 15U]);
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
                                refracted_1 = ((as_type<uint>((kernelContext_54->emitters_0[e_3 + 14U]))) & _S629) != 0U;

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
                                float pl_4 = selPdf_0 * d2_1 / (max(kernelContext_54->emitters_0[e_3 + 12U], 1.00000000317107685e-30f) * cosl_1);
                                float3 wiL_9 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2768
                                thread Surface_0 _S664 = surf_3;

#line 2768
                                float _S665 = reflectivePdf_0(&_S664, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 2772
                                    float _S666 = 0.5f * _S665;

#line 2772
                                    float _S667 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_8);

#line 2772
                                    dist_5 = _S666 + 0.5f * _S667;

#line 2771
                                }
                                else
                                {

#line 2771
                                    dist_5 = _S665;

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
                                    float _S668 = pl_4 * pl_4;

#line 2774
                                    wl_0 = _S668 / max(_S668 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2774
                                }
                                float3 leE_0 = float3(kernelContext_54->emitters_0[e_3 + 9U], kernelContext_54->emitters_0[e_3 + 10U], kernelContext_54->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2775
                                thread Surface_0 _S669 = surf_3;

#line 2775
                                Lobes_0 _S670 = evalLobes_0(&_S669, woL_8, wiL_9, kernelContext_54);
                                thread Lobes_0 l_5 = _S670;
                                float3 _S671 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2777
                                (&l_5)->diffuse_0 = _S671;
                                float3 contrib_2 = thr_4 * (_S671 + (&l_5)->specular_1) * leE_0 * float3((wl_0 * neeSurfaceScale_0 / max(pl_4, 1.00000000317107685e-30f))) ;
                                bool _S672 = any(contrib_2 > _S567);

#line 2779
                                if(_S672)
                                {



                                    float _S673 = dist_8 * 0.99900001287460327f;

#line 2784
                                    wiL_8 = wi_8;

#line 2784
                                    sTMax_0 = _S673;

#line 2784
                                    w_12 = contrib_2;

#line 2779
                                }
                                else
                                {

#line 2779
                                    wiL_8 = _S452;

#line 2779
                                    sTMax_0 = 0.0f;

#line 2779
                                    w_12 = _S452;

#line 2779
                                }

#line 2779
                                haveShadow_0 = _S672;

#line 2765
                            }
                            else
                            {

#line 2765
                                haveShadow_0 = false;

#line 2765
                                wiL_8 = _S452;

#line 2765
                                sTMax_0 = 0.0f;

#line 2765
                                w_12 = _S452;

#line 2765
                            }

#line 2765
                            ok_1 = haveShadow_0;

#line 2765
                            w_11 = p_21;

#line 2765
                            sCls_0 = cls_5;

#line 2679
                        }

#line 2676
                    }
                    else
                    {

#line 2676
                        ok_1 = false;

#line 2676
                        w_11 = p_21;

#line 2676
                        wiL_8 = _S452;

#line 2676
                        sTMax_0 = 0.0f;

#line 2676
                        w_12 = _S452;

#line 2676
                        sCls_0 = cls_5;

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

                        float _S674 = Rng_next_0(&rng_6);

#line 2794
                        float _S675 = _S674 * us_0;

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
                            if(lobeCls_1 < _S457)
                            {
                            }
                            else
                            {

#line 2798
                                chosenW_0 = dist_5;

#line 2798
                                cls_6 = lobeCls_0;

#line 2798
                                break;
                            }
                            uint o_13 = lobeCls_1 * 20U;
                            if(kernelContext_54->lights_0[o_13] != 1U)
                            {

#line 2801
                                _S634 = true;

#line 2801
                            }
                            else
                            {

#line 2801
                                _S634 = (kernelContext_54->lights_0[o_13 + 14U] & _S629) == 0U;

#line 2801
                            }

#line 2801
                            if(_S634)
                            {

#line 2802
                                lobeCls_1 = lobeCls_1 + 1U;

#line 2798
                                continue;
                            }



                            float3 col_2 = float3((as_type<float>((kernelContext_54->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_13 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 7U])))));
                            if(refracted_0)
                            {

#line 2805
                                chosenW_0 = max(abs(dot(n_21, dWi_1)), 0.10000000149011612f);

#line 2805
                            }
                            else
                            {

#line 2805
                                chosenW_0 = max(dot(n_21, dWi_1), 0.0f);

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


                            if(_S675 <= accW_0)
                            {

#line 2812
                                chosenW_0 = w_13;

#line 2812
                                cls_6 = lobeCls_1;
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
                            uint o_14 = cls_6 * 20U;
                            float selPdf_1 = pDistant_0 * (chosenW_0 / us_0);
                            float3 col_3 = float3((as_type<float>((kernelContext_54->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_14 + 4U])))) ;
                            float3 wi_9 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 7U])))));
                            float lRadius_1 = (as_type<float>((kernelContext_54->lights_0[o_14 + 16U])));
                            if(lRadius_1 > 9.9999997473787516e-06f)
                            {
                                float cosMax_0 = cos(min(lRadius_1, 1.5697963237762451f));
                                float _S676 = Rng_next_0(&rng_6);

#line 2825
                                float cosT_3 = mix(cosMax_0, 1.0f, _S676);
                                float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                                float _S677 = Rng_next_0(&rng_6);

#line 2827
                                float phi_8 = 6.2831854820251465f * _S677;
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
                            float c_14 = dot(n_21, wiL_7);
                            if(c_14 > 0.0f)
                            {
                                float3 _S678 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2836
                                thread Surface_0 _S679 = surf_3;

#line 2836
                                Lobes_0 _S680 = evalLobes_0(&_S679, woL_8, _S678, kernelContext_54);

#line 2836
                                thread Lobes_0 l_6 = _S680;
                                float3 _S681 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2837
                                (&l_6)->diffuse_0 = _S681;
                                float3 contrib_3 = thr_4 * (_S681 + (&l_6)->specular_1) * li_1 * float3(neeSurfaceScale_0) ;
                                bool _S682 = any(contrib_3 > _S567);

#line 2839
                                if(_S682)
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
                                    wiL_8 = _S452;

#line 2839
                                    sTMax_0 = 0.0f;

#line 2839
                                    w_11 = _S452;

#line 2839
                                }

#line 2668
                                float3 _S683 = w_11;

#line 2668
                                ok_1 = _S682;

#line 2668
                                w_11 = p_21;

#line 2668
                                w_12 = _S683;

#line 2668
                                sCls_0 = cls_5;

#line 2834
                            }
                            else
                            {

#line 2848
                                if(refracted_0)
                                {

#line 2848
                                    _S634 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2848
                                }
                                else
                                {

#line 2848
                                    _S634 = false;

#line 2848
                                }

#line 2848
                                if(_S634)
                                {
                                    float3 _S684 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2850
                                    thread Surface_0 _S685 = surf_3;

#line 2850
                                    float3 _S686 = evalTransmissive_0(&_S685, woL_8, _S684);
                                    float3 ct_1 = thr_4 * _S686 * li_1 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S567))
                                    {

                                        float3 _S687 = offsetRayT_0(hit_2, - ng_2, _S481);



                                        if(_S467)
                                        {

#line 2859
                                            sCls_0 = 2U;

#line 2859
                                        }
                                        else
                                        {

#line 2859
                                            sCls_0 = cls_5;

#line 2859
                                        }

#line 2859
                                        ok_1 = true;

#line 2859
                                        w_11 = _S687;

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
                                        w_11 = p_21;

#line 2852
                                        wiL_8 = _S452;

#line 2852
                                        sTMax_0 = 0.0f;

#line 2852
                                        w_12 = _S452;

#line 2852
                                        sCls_0 = cls_5;

#line 2852
                                    }

#line 2848
                                }
                                else
                                {

#line 2848
                                    ok_1 = false;

#line 2848
                                    w_11 = p_21;

#line 2848
                                    wiL_8 = _S452;

#line 2848
                                    sTMax_0 = 0.0f;

#line 2848
                                    w_12 = _S452;

#line 2848
                                    sCls_0 = cls_5;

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
                            w_11 = p_21;

#line 2815
                            wiL_8 = _S452;

#line 2815
                            sTMax_0 = 0.0f;

#line 2815
                            w_12 = _S452;

#line 2815
                            sCls_0 = cls_5;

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
                            _S634 = pEnvCat_0 > 0.0f;

#line 2864
                        }
                        else
                        {

#line 2864
                            _S634 = false;

#line 2864
                        }

#line 2864
                        if(_S634)
                        {

                            if(depth_4 < 2U)
                            {

#line 2867
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2867
                            }
                            else
                            {

#line 2868
                                float _S688 = Rng_next_0(&rng_6);

#line 2868
                                float _S689 = Rng_next_0(&rng_6);

#line 2868
                                qLobe_0 = float2(_S688, _S689);

#line 2867
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_0;
                            thread float3 leE_1;

#line 2872
                            float3 _S690 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_0, &leE_1, kernelContext_54);

                            float cosi_6 = dot(n_21, _S690);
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
                                float3 wiL_10 = float3(dot(_S690, T_2), dot(_S690, B_2), cosi_6);

#line 2878
                                thread Surface_0 _S691 = surf_3;

#line 2878
                                float _S692 = reflectivePdf_0(&_S691, woL_8, wiL_10);


                                if(hasGuideCell_0)
                                {

#line 2882
                                    float _S693 = 0.5f * _S692;

#line 2882
                                    float _S694 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S690);

#line 2882
                                    dist_5 = _S693 + 0.5f * _S694;

#line 2881
                                }
                                else
                                {

#line 2881
                                    dist_5 = _S692;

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
                                    float _S695 = pl_5 * pl_5;

#line 2884
                                    wl_0 = _S695 / max(_S695 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2884
                                }

#line 2884
                                thread Surface_0 _S696 = surf_3;

#line 2884
                                Lobes_0 _S697 = evalLobes_0(&_S696, woL_8, wiL_10, kernelContext_54);
                                thread Lobes_0 l_7 = _S697;
                                if(_S467)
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
                                float3 _S698 = (&l_7)->diffuse_0 * float3((diffSurfaceShare_0 * chosenW_0)) ;

#line 2886
                                (&l_7)->diffuse_0 = _S698;
                                float3 contrib_4 = thr_4 * (_S698 + (&l_7)->specular_1) * leE_1 * float3((wl_0 * neeSurfaceScale_0 / max(pl_5, 1.00000000317107685e-30f))) ;
                                bool _S699 = any(contrib_4 > _S567);

#line 2888
                                if(_S699)
                                {

#line 2888
                                    wiL_7 = _S690;

#line 2888
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 2888
                                    w_11 = contrib_4;

#line 2888
                                }
                                else
                                {

#line 2888
                                    wiL_7 = _S452;

#line 2888
                                    sTMax_0 = 0.0f;

#line 2888
                                    w_11 = _S452;

#line 2888
                                }

#line 2888
                                ok_1 = _S699;

#line 2875
                            }
                            else
                            {

#line 2875
                                ok_1 = false;

#line 2875
                                wiL_7 = _S452;

#line 2875
                                sTMax_0 = 0.0f;

#line 2875
                                w_11 = _S452;

#line 2875
                            }

#line 2864
                        }
                        else
                        {

#line 2864
                            ok_1 = false;

#line 2864
                            wiL_7 = _S452;

#line 2864
                            sTMax_0 = 0.0f;

#line 2864
                            w_11 = _S452;

#line 2864
                        }

#line 2668
                        float3 _S700 = w_11;

#line 2668
                        w_11 = p_21;

#line 2668
                        wiL_8 = wiL_7;

#line 2668
                        w_12 = _S700;

#line 2668
                        sCls_0 = cls_5;

#line 2791
                    }

#line 2671
                }

#line 2899
                if(!deferredShadowCompiled_0)
                {

#line 2899
                    _S634 = _S467;

#line 2899
                }
                else
                {

#line 2899
                    _S634 = false;

#line 2899
                }

#line 2899
                if(_S634)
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
                    if(kernelContext_54->params_0[int(42)] != 0U)
                    {

#line 2905
                        wiL_7 = _S452;

#line 2905
                    }
                    else
                    {

#line 2906
                        if(hasEnv_0)
                        {

#line 2906
                            float3 _S701 = envRadianceBilinear_0(dir_7, kernelContext_54);

#line 2906
                            thr_1 = _S701;

#line 2906
                        }
                        else
                        {

#line 2906
                            thr_1 = _S452;

#line 2906
                        }

#line 2906
                        wiL_7 = _S456 + thr_1;

#line 2905
                    }


                    if(ok_1)
                    {

#line 2908
                        float3 _S702 = shadowTransmittance_0(w_11, wiL_8, sTMax_0, kernelContext_54);


                        float unlitL_0 = lum_0(w_12);
                        if(unlitL_0 > 9.99999997475242708e-07f)
                        {

#line 2912
                            envPickP_0 = saturate(lum_0(w_12 * _S702) / unlitL_0);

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
                    Parts_add_0(&st_2->parts_0, 0U, 0U, wiL_7 * float3(envPickP_0) , kernelContext_54);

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
                        shadowOut_0->org_4 = w_11;
                        shadowOut_0->tmax_2 = sTMax_0;
                        shadowOut_0->dir_6 = wiL_8;

#line 2926
                        float3 _S703 = clampIndirect_0(depth_4, w_12, kernelContext_54);
                        shadowOut_0->contrib_0 = _S703;

#line 2921
                    }
                    else
                    {

#line 2921
                        float3 _S704 = shadowTransmittance_0(w_11, wiL_8, sTMax_0, kernelContext_54);

#line 2932
                        if(any(_S704 > _S567))
                        {
                            float3 litContrib_0 = w_12 * _S704;

#line 2934
                            Parts_add_0(&st_2->parts_0, depth_4, sCls_0, litContrib_0, kernelContext_54);


                            if(_S598)
                            {

#line 2937
                                refracted_1 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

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
                                uint writeHalf_3 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S705 = max(lum_0(thr_4), 9.9999997473787516e-05f);

#line 2940
                                float _S706 = pf_0(115U, kernelContext_54);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_5, dir_7, _S706, lum_0(litContrib_0) / _S705);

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
                if(lobeCls_0 < _S457)
                {
                }
                else
                {

#line 2952
                    break;
                }
                uint o_15 = lobeCls_0 * 20U;
                float3 col_4 = float3((as_type<float>((kernelContext_54->lights_0[o_15 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_15 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_54->lights_0[o_15 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 7U]))));
                bool virt_0 = kernelContext_54->lights_0[o_15] == 3U;
                if(virt_0)
                {

#line 2958
                    if(alive_0)
                    {

#line 2958
                        _S633 = _S467;

#line 2958
                    }
                    else
                    {

#line 2958
                        _S633 = false;

#line 2958
                    }

#line 2958
                    _S633 = !_S633;

#line 2958
                }
                else
                {

#line 2958
                    _S633 = false;

#line 2958
                }

#line 2958
                if(_S633)
                {

#line 2959
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2952
                    continue;
                }

#line 2960
                if((kernelContext_54->lights_0[o_15 + 14U] & _S629) == 0U)
                {

#line 2961
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2952
                    continue;
                }

#line 2962
                float lRadius_2 = (as_type<float>((kernelContext_54->lights_0[o_15 + 16U])));



                if(kernelContext_54->lights_0[o_15] == 1U)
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
                    if(kernelContext_54->lights_0[o_15] == 1U)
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
                    float3 toL_3 = vec_1 - p_21;
                    float _S707 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_9 = sqrt(_S707);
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
                        float _S708 = Rng_next_0(&rng_6);

#line 2992
                        float r_12 = lRadius_2 * sqrt(_S708);
                        float _S709 = Rng_next_0(&rng_6);

#line 2993
                        float phi_10 = 6.2831854820251465f * _S709;
                        thread float3 lt_3;

#line 2994
                        thread float3 lb_3;
                        basis_0(wi_11, &lt_3, &lb_3);

                        float3 toS_1 = vec_1 + (lt_3 * float3(cos(phi_10))  + lb_3 * float3(sin(phi_10)) ) * float3(r_12)  - p_21;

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
                    float3 li_2 = col_4 / float3(_S707) ;
                    uint _S710 = o_15 + 15U;

#line 3003
                    if(kernelContext_54->lights_0[_S710] != 0U)
                    {

#line 3003
                        float _S711 = iesFactor_0(kernelContext_54->lights_0[_S710] - 1U, - wiL_7, kernelContext_54);

#line 3003
                        w_11 = li_2 * float3(_S711) ;

#line 3003
                    }
                    else
                    {

#line 3003
                        w_11 = li_2;

#line 3003
                    }

                    if(kernelContext_54->lights_0[o_15] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_54->lights_0[o_15 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_54->lights_0[o_15 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_15 + 12U]))));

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
                float c_15 = dot(n_21, wiL_7);
                if(c_15 > 0.0f)
                {

#line 3013
                    bool _S712 = occluded_0(p_21, wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_54);


                    if(alive_0)
                    {

#line 3016
                        haveShadow_0 = _S467;

#line 3016
                    }
                    else
                    {

#line 3016
                        haveShadow_0 = false;

#line 3016
                    }
                    bool _S713 = !_S712;

#line 3017
                    if(_S713)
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
                        float3 _S714 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 3019
                        thread Surface_0 _S715 = surf_3;

#line 3019
                        Lobes_0 _S716 = evalLobes_0(&_S715, woL_8, _S714, kernelContext_54);

#line 3019
                        thread Lobes_0 l_8 = _S716;
                        float3 _S717 = (&l_8)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3020
                        (&l_8)->diffuse_0 = _S717;
                        float3 cd_1 = thr_4 * _S717 * w_11 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_4 * (&l_8)->specular_1 * w_11 * float3(neeSurfaceScale_0) ;
                        if(_S713)
                        {

#line 3023
                            _S634 = !virt_0;

#line 3023
                        }
                        else
                        {

#line 3023
                            _S634 = false;

#line 3023
                        }

#line 3023
                        if(_S634)
                        {

#line 3023
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_54);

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
                            if(_S712)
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
                            uint _S718 = kernelContext_54->lights_0[o_15 + 13U];

#line 3030
                            float3 _S719 = float3(c_15) ;

#line 3030
                            float3 _S720 = cd_1 / _S719;

#line 3030
                            float3 _S721 = cs_2 / _S719;

#line 3030
                            if(_S712)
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
                            if(_S712)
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
                            addSlot_0(pixel_10, _S718, _S720, _S721, wiL_7, pTree_0, pEnvCat_0, kernelContext_54);
                            if(_S713)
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
                                addLightGroup_0(pixel_10, kernelContext_54->lights_0[o_15 + 17U], cd_1 + cs_2, kernelContext_54);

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
                        _S634 = transmission_2 > 0.0f;

#line 3036
                    }
                    else
                    {

#line 3036
                        _S634 = false;

#line 3036
                    }

#line 3036
                    if(_S634)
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
                        ok_1 = _S576 >= 0.0020000000949949026f;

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
                        bool _S722 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S481), wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_54);


                        if(!_S722)
                        {
                            float3 _S723 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 3041
                            thread Surface_0 _S724 = surf_3;

#line 3041
                            float3 _S725 = evalTransmissive_0(&_S724, woL_8, _S723);
                            float3 ct_2 = thr_4 * _S725 * w_11 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S567))
                            {

#line 3044
                                if(_S467)
                                {

#line 3044
                                    lobeCls_1 = 2U;

#line 3044
                                }
                                else
                                {

#line 3044
                                    lobeCls_1 = cls_5;

#line 3044
                                }

#line 3044
                                Parts_add_0(&st_2->parts_0, depth_4, lobeCls_1, ct_2, kernelContext_54);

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
                _S633 = reDI_0;

#line 3049
            }
            else
            {

#line 3049
                _S633 = false;

#line 3049
            }

#line 3049
            if(_S633)
            {

#line 3049
                thread Surface_0 _S726 = surf_3;

#line 3049
                RestirPick_0 _S727 = restirDI_0(pixel_10, _S629, objMat_4, p_21, n_21, camDepth_0, &_S726, T_2, B_2, woL_8, &rng_6, kernelContext_54);


                if(_S727.valid_0)
                {


                    uint _S728 = _S727.e_1 - 1U;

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
                    bool _S729 = restirLight_0(_S728, _S629, _S727.x_9, p_21, n_21, &wi_12, &dist_11, &cosi_7, &g_4, &plsa_5, kernelContext_54);


                    bool _S730 = !_S727.occ_0;

#line 3058
                    if(_S730)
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
                        thread Surface_0 _S731 = surf_3;

#line 3060
                        float _S732 = restirMis_0(&_S731, woL_8, wiL_11, plsa_5);

#line 3060
                        thread Surface_0 _S733 = surf_3;

#line 3060
                        Lobes_0 _S734 = evalLobes_0(&_S733, woL_8, wiL_11, kernelContext_54);

#line 3060
                        float3 _S735 = float3((_S732 * _S727.W_0)) ;


                        float3 cd_2 = thr_4 * _S734.diffuse_0 * g_4 * _S735;
                        float3 cs_3 = thr_4 * _S734.specular_1 * g_4 * _S735;
                        if(_S730)
                        {
                            float3 _S736 = cd_2 + cs_3;

#line 3067
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, _S736, cd_2, cs_3, kernelContext_54);
                            if(alive_0)
                            {

#line 3068
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_54->emitters_0[_S728 * 16U + 15U]), _S736, kernelContext_54);

#line 3068
                            }

#line 3065
                        }

#line 3071
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S727.occ_0)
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
                            float3 _S737 = cd_2 / float3(cosi_7) ;

#line 3076
                            float3 _S738 = cs_3 / float3(cosi_7) ;

#line 3076
                            float3 _S739 = wi_12;

#line 3076
                            if(_S727.occ_0)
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
                            if(_S727.occ_0)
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
                            addSlot_0(pixel_10, 3U, _S737, _S738, _S739, us_0, g1_0, kernelContext_54);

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
                _S634 = !reDI_0;

#line 3085
            }
            else
            {

#line 3085
                _S634 = false;

#line 3085
            }

#line 3085
            if(_S634)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_4 < 2U)
                {

#line 3089
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 3089
                }
                else
                {

#line 3090
                    float _S740 = Rng_next_0(&rng_6);

#line 3090
                    float _S741 = Rng_next_0(&rng_6);

#line 3090
                    qLobe_0 = float2(_S740, _S741);

#line 3089
                }


                float ub_1 = qLobe_0.y;

                uint e_4 = sampleAlias_0(kernelContext_54->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_10 = float3(kernelContext_54->emitters_0[e_4], kernelContext_54->emitters_0[e_4 + 1U], kernelContext_54->emitters_0[e_4 + 2U]);
                float3 b_5 = float3(kernelContext_54->emitters_0[e_4 + 3U], kernelContext_54->emitters_0[e_4 + 4U], kernelContext_54->emitters_0[e_4 + 5U]);
                float3 cVert_1 = float3(kernelContext_54->emitters_0[e_4 + 6U], kernelContext_54->emitters_0[e_4 + 7U], kernelContext_54->emitters_0[e_4 + 8U]);
                float su_2 = sqrt(qLobe_0.x);


                float3 toL_4 = a_10 * float3((1.0f - su_2))  + b_5 * float3((su_2 * (1.0f - ub_1)))  + cVert_1 * float3((su_2 * ub_1))  - p_21;
                float d2_2 = dot(toL_4, toL_4);
                float dist_12 = sqrt(d2_2);
                float3 wi_13 = toL_4 / float3(dist_12) ;
                float cosi_8 = dot(n_21, wi_13);
                float cosl_2 = dot(normalize(cross(b_5 - a_10, cVert_1 - a_10)), - wi_13);
                uint _S742 = e_4 + 15U;

#line 3107
                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_54->emitters_0[_S742]);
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
                    refracted_1 = ((as_type<uint>((kernelContext_54->emitters_0[e_4 + 14U]))) & _S629) != 0U;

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
                    bool _S743 = occluded_0(p_21, wi_13, dist_12 * 0.99900001287460327f, kernelContext_54);


                    if(alive_0)
                    {

#line 3111
                        haveShadow_0 = _S467;

#line 3111
                    }
                    else
                    {

#line 3111
                        haveShadow_0 = false;

#line 3111
                    }
                    bool _S744 = !_S743;

#line 3112
                    bool _S745;

#line 3112
                    if(_S744)
                    {

#line 3112
                        _S745 = true;

#line 3112
                    }
                    else
                    {

#line 3112
                        _S745 = haveShadow_0;

#line 3112
                    }

#line 3112
                    if(_S745)
                    {
                        float pl_6 = (1.0f - envPickP_0) * kernelContext_54->emitters_0[e_4 + 13U] * d2_2 / (kernelContext_54->emitters_0[e_4 + 12U] * cosl_2);
                        float3 wiL_12 = float3(dot(wi_13, T_2), dot(wi_13, B_2), cosi_8);

#line 3115
                        thread Surface_0 _S746 = surf_3;

#line 3115
                        float _S747 = reflectivePdf_0(&_S746, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3117
                            us_0 = 1.0f;

#line 3117
                        }
                        else
                        {

#line 3117
                            float _S748 = pl_6 * pl_6;

#line 3117
                            us_0 = _S748 / (_S748 + _S747 * _S747);

#line 3117
                        }
                        float3 leE_2 = float3(kernelContext_54->emitters_0[e_4 + 9U], kernelContext_54->emitters_0[e_4 + 10U], kernelContext_54->emitters_0[e_4 + 11U]) * float3(sp_2) ;

#line 3118
                        thread Surface_0 _S749 = surf_3;

#line 3118
                        Lobes_0 _S750 = evalLobes_0(&_S749, woL_8, wiL_12, kernelContext_54);
                        thread Lobes_0 l_9 = _S750;
                        float3 _S751 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3120
                        (&l_9)->diffuse_0 = _S751;

#line 3120
                        float3 _S752 = float3(pl_6) ;
                        float3 cd_3 = thr_4 * _S751 * leE_2 / _S752 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_4 * (&l_9)->specular_1 * leE_2 / _S752 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S744)
                        {

#line 3123
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_54);

#line 3123
                        }

                        if(haveShadow_0)
                        {
                            float3 _S753 = cd_3 + cs_4;

#line 3127
                            float vv_1 = lum_0(_S753);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S743)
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
                            float3 _S754 = float3(cosi_8) ;
                            float3 _S755 = cd_3 / _S754;

#line 3130
                            float3 _S756 = cs_4 / _S754;

#line 3130
                            if(_S743)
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
                            if(_S743)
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
                            addSlot_0(pixel_10, 3U, _S755, _S756, wi_13, pTree_0, pEnvCat_0, kernelContext_54);
                            if(_S744)
                            {

#line 3131
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_54->emitters_0[_S742]), _S753, kernelContext_54);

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

                if(depth_4 < 2U)
                {

#line 3141
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 3141
                }
                else
                {

#line 3142
                    float _S757 = Rng_next_0(&rng_6);

#line 3142
                    float _S758 = Rng_next_0(&rng_6);

#line 3142
                    qLobe_0 = float2(_S757, _S758);

#line 3141
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_1;
                thread float3 leE_3;

#line 3146
                float3 _S759 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_1, &leE_3, kernelContext_54);

                float cosi_9 = dot(n_21, _S759);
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
                    bool _S760 = occluded_0(p_21, _S759, 1.00000001504746622e+30f, kernelContext_54);


                    if(alive_0)
                    {

#line 3152
                        haveShadow_0 = _S467;

#line 3152
                    }
                    else
                    {

#line 3152
                        haveShadow_0 = false;

#line 3152
                    }
                    bool _S761 = !_S760;

#line 3153
                    if(_S761)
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
                        float3 wiL_13 = float3(dot(_S759, T_2), dot(_S759, B_2), cosi_9);

#line 3156
                        thread Surface_0 _S762 = surf_3;

#line 3156
                        float _S763 = reflectivePdf_0(&_S762, woL_8, wiL_13);

                        if(nrcCut_0)
                        {

#line 3158
                            us_0 = 1.0f;

#line 3158
                        }
                        else
                        {

#line 3158
                            float _S764 = pl_7 * pl_7;

#line 3158
                            us_0 = _S764 / (_S764 + _S763 * _S763);

#line 3158
                        }

#line 3158
                        thread Surface_0 _S765 = surf_3;

#line 3158
                        Lobes_0 _S766 = evalLobes_0(&_S765, woL_8, wiL_13, kernelContext_54);
                        thread Lobes_0 l_10 = _S766;
                        float3 _S767 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3160
                        (&l_10)->diffuse_0 = _S767;

#line 3160
                        float3 _S768 = float3(pl_7) ;
                        float3 cd_4 = thr_4 * _S767 * leE_3 / _S768 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_4 * (&l_10)->specular_1 * leE_3 / _S768 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S761)
                        {

#line 3163
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_54);

#line 3163
                        }

                        if(haveShadow_0)
                        {
                            float3 _S769 = cd_4 + cs_5;

#line 3167
                            float vv_2 = lum_0(_S769);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S760)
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
                            if(kernelContext_54->params_0[int(41)] == 0U)
                            {

#line 3170
                                float3 _S770 = float3(cosi_9) ;
                                float3 _S771 = cd_4 / _S770;

#line 3171
                                float3 _S772 = cs_5 / _S770;

#line 3171
                                if(_S760)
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
                                if(_S760)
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
                                addSlot_0(pixel_10, 3U, _S771, _S772, _S759, pTree_0, pEnvCat_0, kernelContext_54);

#line 3170
                            }

                            if(_S761)
                            {

#line 3172
                                addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, _S769, kernelContext_54);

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

            float3 _S773 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3183
            float3 _S774 = nrcQuery_0(p_21, n_21, kernelContext_54);

#line 3183
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S773 * _S774, kernelContext_54);

#line 3183
            lambda_1 = lambda_2;

#line 3183
            alive_0 = false;

#line 3183
            thr_1 = thr_4;

            break;
        }



        bool _S775 = depth_4 < 2U;
        if(_S775)
        {

#line 3191
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 3191
        }
        else
        {

#line 3192
            float _S776 = Rng_next_0(&rng_6);

#line 3192
            float _S777 = Rng_next_0(&rng_6);

#line 3192
            qLobe_0 = float2(_S776, _S777);

#line 3191
        }

        float lobe_0 = qLobe_0.x;

#line 3193
        float2 qBsdf_0;

        if(_S775)
        {

#line 3195
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 3195
        }
        else
        {

#line 3196
            float _S778 = Rng_next_0(&rng_6);

#line 3196
            float _S779 = Rng_next_0(&rng_6);

#line 3196
            qBsdf_0 = float2(_S778, _S779);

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
            _S633 = pSssBranch_0 > 0.0f;

#line 3207
        }
        else
        {

#line 3207
            _S633 = false;

#line 3207
        }

#line 3207
        if(_S633)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_5;
            float _S780 = pBase_0 * (1.0f - metallic_5);

#line 3215
            float pTrans_0 = _S780 * transmission_2;
            float pSpec_0 = _S780 * (1.0f - transmission_2) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_16 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_0 = dot(woL_8, h_16);
                float3 wiL_14 = float3((2.0f * woh_0))  * h_16 - woL_8;
                float _S781 = wiL_14.z;
                float3 _S782 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S781, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3224
                ok_0 = _S781 > 0.0f;

#line 3224
                refracted_1 = false;

#line 3224
                wiL_7 = wiL_14;

#line 3224
                lobeCls_0 = 1U;

#line 3224
                w_11 = _S782;

#line 3218
            }
            else
            {

#line 3226
                float _S783 = pCoat_0 + pSheen_0;

#line 3226
                if(uLobe_0 < _S783)
                {
                    float3 wiL_15 = cosineLocal_0(u1_7, u2_7);

                    float _S784 = wiL_15.z;

#line 3230
                    float3 _S785 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S784, normalize(woL_8 + wiL_15).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S784 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3230
                    ok_0 = true;

#line 3230
                    refracted_1 = false;

#line 3230
                    wiL_7 = wiL_15;

#line 3230
                    lobeCls_0 = 1U;

#line 3230
                    w_11 = _S785;

#line 3226
                }
                else
                {



                    float _S786 = _S783 + pMetal_0;

#line 3232
                    if(uLobe_0 < _S786)
                    {
                        float3 h_17 = sampleVndfAniso_0(woL_8, alphaX_1, _S576, u1_7, u2_7);
                        float woh_1 = dot(woL_8, h_17);
                        float3 wiL_16 = float3((2.0f * woh_1))  * h_17 - woL_8;
                        bool _S787 = (wiL_16.z) > 0.0f;
                        float3 _S788 = schlick_0(albedo_6, woh_1);

#line 3238
                        float _S789 = woL_8.z;

#line 3238
                        thread Surface_0 _S790 = surf_3;

#line 3238
                        float3 _S791 = multiscatterFactor_0(&_S790, _S789, kernelContext_54);

#line 3238
                        float3 _S792 = _S788 * _S791 * float3(G1Aniso_0(wiL_16, alphaX_1, _S576))  * float3(coatBaseScale_0) ;

#line 3238
                        ok_0 = _S787;

#line 3238
                        refracted_1 = false;

#line 3238
                        wiL_7 = wiL_16;

#line 3238
                        lobeCls_0 = 1U;

#line 3238
                        w_11 = _S792;

#line 3232
                    }
                    else
                    {

#line 3240
                        float _S793 = _S786 + pTrans_0;

#line 3240
                        if(uLobe_0 < _S793)
                        {
                            float3 h_18 = sampleVndfAniso_0(woL_8, alphaX_1, _S576, u1_7, u2_7);
                            float woh_2 = dot(woL_8, h_18);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_17 = float3((2.0f * woh_2))  * h_18 - woL_8;

                                float3 _S794 = float3((G1Aniso_0(wiL_17, alphaX_1, _S576) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3248
                                ok_0 = (wiL_17.z) > 0.0f;

#line 3248
                                refracted_1 = false;

#line 3248
                                wiL_7 = wiL_17;

#line 3248
                                lobeCls_0 = 1U;

#line 3248
                                w_11 = _S794;

#line 3244
                            }
                            else
                            {

#line 3252
                                float r_13 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_13 * r_13 * (1.0f - woh_2 * woh_2);

#line 3253
                                float3 _S795 = float3(r_13) ;
                                float3 wiL_18 = - woL_8 * _S795 + float3((r_13 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_18;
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


                                float3 _S796 = albedo_6 * float3(G1Aniso_0(wiL_18, alphaX_1, _S576))  * _S795 * _S795 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3258
                                ok_0 = guidedUsed_0;

#line 3258
                                refracted_1 = true;

#line 3258
                                wiL_7 = wiL_18;

#line 3258
                                lobeCls_0 = 2U;

#line 3258
                                w_11 = _S796;

#line 3244
                            }

#line 3240
                        }
                        else
                        {

#line 3261
                            if(uLobe_0 < (_S793 + pSpec_0))
                            {
                                float3 h_19 = sampleVndfAniso_0(woL_8, alphaX_1, _S576, u1_7, u2_7);
                                float woh_3 = dot(woL_8, h_19);
                                float3 wiL_19 = float3((2.0f * woh_3))  * h_19 - woL_8;

                                float3 _S797 = float3((fresnelDielectric_0(woh_3, ior_4) / fSel_4 * G1Aniso_0(wiL_19, alphaX_1, _S576) * coatBaseScale_0)) ;

#line 3267
                                ok_0 = (wiL_19.z) > 0.0f;

#line 3267
                                wiL_7 = wiL_19;

#line 3267
                                lobeCls_0 = 1U;

#line 3267
                                w_11 = _S797;

#line 3261
                            }
                            else
                            {

#line 3271
                                float3 _S798 = cosineLocal_0(u1_7, u2_7);
                                float3 _S799 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3272
                                ok_0 = true;

#line 3272
                                wiL_7 = _S798;

#line 3272
                                lobeCls_0 = 0U;

#line 3272
                                w_11 = _S799;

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
                if(_S775)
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
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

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
                    if(_S775)
                    {

#line 3285
                        qFinal_0 = qLayer_0.x;

#line 3285
                    }
                    else
                    {

#line 3285
                        float _S800 = Rng_next_0(&rng_6);

#line 3285
                        qFinal_0 = _S800;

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
                    if(_S775)
                    {

#line 3286
                        us_0 = qLayer_0.y;

#line 3286
                    }
                    else
                    {

#line 3286
                        float _S801 = Rng_next_0(&rng_6);

#line 3286
                        us_0 = _S801;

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
                float3 h_20 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_4 = dot(woL_8, h_20);
                float3 wiL_20 = float3((2.0f * woh_4))  * h_20 - woL_8;
                float _S802 = wiL_20.z;
                float3 _S803 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S802, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3294
                ok_0 = _S802 > 0.0f;

#line 3294
                refracted_1 = false;

#line 3294
                wiL_7 = wiL_20;

#line 3294
                lobeCls_0 = 1U;

#line 3294
                w_11 = _S803;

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

                    float _S804 = wiL_21.z;

#line 3301
                    float3 _S805 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S804, normalize(woL_8 + wiL_21).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S804 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3301
                    ok_0 = true;

#line 3301
                    refracted_1 = false;

#line 3301
                    wiL_7 = wiL_21;

#line 3301
                    lobeCls_0 = 1U;

#line 3301
                    w_11 = _S805;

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
                            wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S576, u1_7, u2_7);

#line 3305
                        }
                        else
                        {

#line 3305
                            wiL_7 = sampleVndf_0(woL_8, _S576, u1_7, u2_7);

#line 3305
                        }
                        float woh_5 = dot(woL_8, wiL_7);
                        float3 wiL_22 = float3((2.0f * woh_5))  * wiL_7 - woL_8;
                        float _S806 = wiL_22.z;

#line 3308
                        bool _S807 = _S806 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3310
                            _S634 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3310
                        }
                        else
                        {

#line 3310
                            _S634 = false;

#line 3310
                        }

#line 3310
                        if(_S634)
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
                            g1_0 = G1Aniso_0(wiL_22, alphaX_1, _S576);

#line 3312
                        }
                        else
                        {

#line 3312
                            g1_0 = G1_0(max(_S806, 0.0f), _S576);

#line 3312
                        }
                        float _S808 = woL_8.z;

#line 3313
                        thread Surface_0 _S809 = surf_3;

#line 3313
                        float3 _S810 = multiscatterFactor_0(&_S809, _S808, kernelContext_54);

#line 3313
                        float3 _S811 = w_11 * _S810 * float3(g1_0)  * float3(coatBaseScale_0) ;

#line 3313
                        ok_0 = _S807;

#line 3313
                        refracted_1 = false;

#line 3313
                        wiL_7 = wiL_22;

#line 3313
                        lobeCls_0 = 1U;

#line 3313
                        w_11 = _S811;

#line 3303
                    }
                    else
                    {

#line 3315
                        if(transmissionCompiled_0)
                        {

#line 3315
                            _S634 = lobe_0 < (metallic_5 + (1.0f - metallic_5) * transmission_2);

#line 3315
                        }
                        else
                        {

#line 3315
                            _S634 = false;

#line 3315
                        }

#line 3315
                        if(_S634)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3317
                                wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S576, u1_7, u2_7);

#line 3317
                            }
                            else
                            {

#line 3317
                                wiL_7 = sampleVndf_0(woL_8, _S576, u1_7, u2_7);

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
                                float _S812 = wiL_23.z;

#line 3326
                                bool _S813 = _S812 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3327
                                    g1_0 = G1Aniso_0(wiL_23, alphaX_1, _S576);

#line 3327
                                }
                                else
                                {

#line 3327
                                    g1_0 = G1_0(max(_S812, 0.0f), _S576);

#line 3327
                                }
                                float3 _S814 = w_11 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((g1_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3328
                                ok_1 = _S813;

#line 3328
                                refracted_1 = false;

#line 3328
                                wiL_8 = wiL_23;

#line 3328
                                lobeCls_0 = 1U;

#line 3328
                                w_12 = _S814;

#line 3323
                            }
                            else
                            {

#line 3332
                                float r_14 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_14 * r_14 * (1.0f - woh_6 * woh_6);
                                float3 wiL_24 = - woL_8 * float3(r_14)  + float3((r_14 * woh_6 - sqrt(max(k_9, 0.0f))))  * wiL_7;
                                float _S815 = wiL_24.z;

#line 3335
                                if(_S815 < 0.0f)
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
                                    g1_0 = G1Aniso_0(wiL_24, alphaX_1, _S576);

#line 3339
                                }
                                else
                                {

#line 3339
                                    g1_0 = G1_0(max(abs(_S815), 0.0f), _S576);

#line 3339
                                }
                                float3 _S816 = albedo_6 * ((float3(1.0f)  - w_11) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((g1_0 * r_14 * r_14 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3340
                                refracted_1 = true;

#line 3340
                                wiL_8 = wiL_24;

#line 3340
                                lobeCls_0 = 2U;

#line 3340
                                w_12 = _S816;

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
                                    wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S576, u1_7, u2_7);

#line 3345
                                }
                                else
                                {

#line 3345
                                    wiL_7 = sampleVndf_0(woL_8, _S576, u1_7, u2_7);

#line 3345
                                }
                                float woh_7 = dot(woL_8, wiL_7);
                                float3 wiL_25 = float3((2.0f * woh_7))  * wiL_7 - woL_8;
                                float _S817 = wiL_25.z;

#line 3348
                                bool _S818 = _S817 > 0.0f;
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
                                    g1_0 = G1Aniso_0(wiL_25, alphaX_1, _S576);

#line 3352
                                }
                                else
                                {

#line 3352
                                    g1_0 = G1_0(max(_S817, 0.0f), _S576);

#line 3352
                                }
                                float3 _S819 = w_11 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((g1_0 * coatBaseScale_0)) ;

#line 3353
                                ok_0 = _S818;

#line 3353
                                wiL_7 = wiL_25;

#line 3353
                                lobeCls_0 = 1U;

#line 3353
                                w_11 = _S819;

#line 3343
                            }
                            else
                            {

#line 3357
                                float3 _S820 = cosineLocal_0(u1_7, u2_7);
                                float3 _S821 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3358
                                ok_0 = true;

#line 3358
                                wiL_7 = _S820;

#line 3358
                                lobeCls_0 = 0U;

#line 3358
                                w_11 = _S821;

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


            float _S822 = Rng_next_0(&rng_6);

#line 3369
            if(_S822 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_0 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_7, u2_7, &gPdf_0);
                float _S823 = dot(wiW_0, n_21);

#line 3374
                float3 gWiL_0 = float3(dot(wiW_0, T_2), dot(wiW_0, B_2), _S823);
                if(_S823 <= 9.9999997473787516e-05f)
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
                    thread Surface_0 _S824 = surf_3;

#line 3375
                    float _S825 = reflectivePdf_0(&_S824, woL_8, gWiL_0);

#line 3385
                    float qFinal_1 = 0.5f * _S825 + 0.5f * gPdf_0;

#line 3385
                    thread Surface_0 _S826 = surf_3;

#line 3385
                    Lobes_0 _S827 = evalLobes_0(&_S826, woL_8, gWiL_0, kernelContext_54);

                    float3 _S828 = (_S827.diffuse_0 + _S827.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3387
                    lobeCls_1 = 0U;

#line 3387
                    refracted_0 = false;

#line 3387
                    qFinal_0 = qFinal_1;

#line 3387
                    wiL_8 = gWiL_0;

#line 3387
                    w_12 = _S828;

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

                    float3 wiW_1 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_21);

#line 3394
                    thread Surface_0 _S829 = surf_3;

#line 3394
                    float _S830 = reflectivePdf_0(&_S829, woL_8, wiL_7);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_1);
                    float qFinal_2 = 0.5f * _S830 + 0.5f * gPdf_1;

#line 3397
                    thread Surface_0 _S831 = surf_3;

#line 3397
                    Lobes_0 _S832 = evalLobes_0(&_S831, woL_8, wiL_7, kernelContext_54);

                    float3 _S833 = (_S832.diffuse_0 + _S832.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3399
                    qFinal_0 = qFinal_2;

#line 3399
                    w_12 = _S833;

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
        if(_S467)
        {

#line 3406
            cls_6 = lobeCls_1;

#line 3406
        }
        else
        {

#line 3406
            cls_6 = cls_5;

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
                thread Surface_0 _S834 = surf_3;

#line 3409
                float _S835 = reflectivePdf_0(&_S834, woL_8, wiL_8);

#line 3409
                us_0 = _S835;

#line 3409
            }

#line 3409
        }

#line 3409
        st_2->qPrev_0 = us_0;
        st_2->prevInst_0 = _S465 + 1U;

        float3 dir_8 = normalize(float3(wiL_8.x)  * T_2 + float3(wiL_8.y)  * B_2 + float3(wiL_8.z)  * n_21);

        float side_0 = dot(dir_8, ng_2);
        if(refracted_0)
        {

#line 3415
            _S634 = side_0 >= 0.0f;

#line 3415
        }
        else
        {

#line 3415
            _S634 = side_0 <= 0.0f;

#line 3415
        }

#line 3415
        if(_S634)
        {

#line 3415
            dir_7 = dir_8;

#line 3415
            cls_5 = cls_6;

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
            sDir_0 = p_21;

#line 3417
        }
        else
        {

#line 3417
            sDir_0 = offsetRayT_0(hit_2, - ng_2, _S481);

#line 3417
        }
        float3 thr_6 = thr_4 * w_12;

        if(depth_4 >= (kernelContext_54->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S836 = Rng_next_0(&rng_6);

#line 3423
            if(_S836 > pr_1)
            {

#line 3423
                org_5 = sDir_0;

#line 3423
                dir_7 = dir_8;

#line 3423
                cls_5 = cls_6;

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
        uint _S837 = once_0 + 1U;

#line 1992
        cls_5 = cls_6;

#line 1992
        dir_7 = dir_8;

#line 1992
        org_5 = sDir_0;

#line 1992
        lambda_1 = lambda_2;

#line 1992
        once_0 = _S837;

#line 1992
    }

#line 3428
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_5;
    st_2->dir_0 = dir_7;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->lambda_0 = lambda_1;
    if(depth_4 == 0U)
    {

#line 3434
        _S451 = st_2->gi_0;

#line 3434
    }
    else
    {

#line 3434
        _S451 = false;

#line 3434
    }

#line 3434
    if(_S451)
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
            *(kernelContext_54->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_54->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3438
            k_7 = k_7 + 1U;

#line 3438
        }

#line 3443
        *(kernelContext_54->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3434
    }

#line 3445
    return alive_0;
}


bool shadePathGuided_0(PathState_0 thread* st_3, const Hit_0 thread* hq_1, uint depth_5, uint pixel_11, uint sampleIdx_2, uint device* guideGrid_2, KernelContext_0 thread* kernelContext_55)
{
    thread ShadowRay_0 unusedShadow_0;

#line 3451
    bool _S838 = shadePathCoreGuided_0(st_3, hq_1, depth_5, pixel_11, sampleIdx_2, &unusedShadow_0, guideGrid_2, kernelContext_55);
    return _S838;
}


#line 3485
float3 giFinish_0(float3 pathTotal_0, uint pixel_12, KernelContext_0 thread* kernelContext_56)
{
    uint co_3 = restirBase_0(pixel_12, kernelContext_56->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_12);
    float wsum_5 = *(kernelContext_56->restir_0+so_3);
    float m_1 = *(kernelContext_56->restir_0+(so_3 + 1U)) + 1.0f;
    float _S839 = *(kernelContext_56->restir_0+(so_3 + 2U));
    float3 _S840 = float3(*(kernelContext_56->restir_0+(so_3 + 3U)), *(kernelContext_56->restir_0+(so_3 + 4U)), *(kernelContext_56->restir_0+(so_3 + 5U)));
    float3 _S841 = float3(*(kernelContext_56->restir_0+(so_3 + 6U)), *(kernelContext_56->restir_0+(so_3 + 7U)), *(kernelContext_56->restir_0+(so_3 + 8U)));
    float3 _S842 = float3(*(kernelContext_56->restir_0+(so_3 + 9U)), *(kernelContext_56->restir_0+(so_3 + 10U)), *(kernelContext_56->restir_0+(so_3 + 11U)));
    float3 _S843 = float3(*(kernelContext_56->restir_0+(so_3 + 12U)), *(kernelContext_56->restir_0+(so_3 + 13U)), *(kernelContext_56->restir_0+(so_3 + 14U)));
    float _S844 = *(kernelContext_56->restir_0+(so_3 + 15U));

#line 3496
    float _S845 = *(kernelContext_56->restir_0+(so_3 + 16U));

#line 3496
    float _S846 = *(kernelContext_56->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_56->restir_0+(so_3 + 18U)), *(kernelContext_56->restir_0+(so_3 + 19U)), *(kernelContext_56->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_56->restir_0+(so_3 + 21U));

#line 3498
    bool own_0;
    if((as_type<uint>((*(kernelContext_56->restir_0+(so_3 + 22U))))) != 0U)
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
            (&r_15)->state_0 = pcg_0(pixel_12 ^ (pcg_0(kernelContext_56->params_0[int(6)] * 2246822507U + 4660U + kernelContext_56->params_0[int(43)] * 1759714724U)));
            float _S847 = Rng_next_0(&r_15);

#line 3512
            if((_S847 * wsum_7) < wOwn_0)
            {


                float3 _S848 = float3(*(kernelContext_56->restir_0+(co_3 + 16U)), *(kernelContext_56->restir_0+(co_3 + 17U)), *(kernelContext_56->restir_0+(co_3 + 18U)));
                float3 _S849 = float3(*(kernelContext_56->restir_0+(co_3 + 19U)), *(kernelContext_56->restir_0+(co_3 + 20U)), *(kernelContext_56->restir_0+(co_3 + 21U)));
                if(_S844 > 9.9999997473787516e-05f)
                {

#line 3518
                    pSel_2 = giTotal_0.x / _S844;

#line 3518
                }
                else
                {

#line 3518
                    pSel_2 = 0.0f;

#line 3518
                }

#line 3518
                if(_S845 > 9.9999997473787516e-05f)
                {

#line 3518
                    wsum_6 = giTotal_0.y / _S845;

#line 3518
                }
                else
                {

#line 3518
                    wsum_6 = 0.0f;

#line 3518
                }

#line 3518
                if(_S846 > 9.9999997473787516e-05f)
                {

#line 3518
                    W_1 = giTotal_0.z / _S846;

#line 3518
                }
                else
                {

#line 3518
                    W_1 = 0.0f;

#line 3518
                }

#line 3518
                float3 _S850 = float3(pSel_2, wsum_6, W_1);

#line 3518
                pSel_2 = pOwn_0;

#line 3518
                lSel_2 = _S850;

#line 3518
                cSel_2 = cOwn_0;

#line 3518
                xSel_2 = _S848;

#line 3518
                nSel_2 = _S849;

#line 3512
            }
            else
            {

#line 3512
                pSel_2 = _S839;

#line 3512
                lSel_2 = _S843;

#line 3512
                cSel_2 = _S840;

#line 3512
                xSel_2 = _S841;

#line 3512
                nSel_2 = _S842;

#line 3512
            }

#line 3512
            wsum_6 = wsum_7;

#line 3506
        }
        else
        {

#line 3506
            pSel_2 = _S839;

#line 3506
            lSel_2 = _S843;

#line 3506
            cSel_2 = _S840;

#line 3506
            xSel_2 = _S841;

#line 3506
            nSel_2 = _S842;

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
        pSel_2 = _S839;

#line 3523
        lSel_2 = _S843;

#line 3523
        cSel_2 = _S840;

#line 3523
        xSel_2 = _S841;

#line 3523
        nSel_2 = _S842;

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


        float3 _S851 = float3(0.0f) ;

#line 3533
        W_1 = 0.0f;

#line 3533
        lSel_2 = _S851;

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
        *(kernelContext_56->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_56->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_56->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 3536
        k_10 = k_10 + 1U;

#line 3536
    }

#line 3542
    *(kernelContext_56->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_56->restir_0+(co_3 + 26U)) = m_1;
    float device* _S852 = kernelContext_56->restir_0+(co_3 + 27U);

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
    *_S852 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_4, uint pixel_13, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_57)
{

#line 3550
    Parts_0 _S853 = st_4->parts_0;

#line 3550
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 3553
        visLit_1 = st_4->visLit_0;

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
        visTotal_1 = st_4->visTotal_0;

#line 3554
    }
    else
    {

#line 3554
        visTotal_1 = 0.0f;

#line 3554
    }

#line 3554
    float3 _S854 = (&st_4->parts_0)->total_0;

#line 3554
    bool _S855;

    if(restirCompiled_0)
    {

#line 3556
        _S855 = st_4->gi_0;

#line 3556
    }
    else
    {

#line 3556
        _S855 = false;

#line 3556
    }

#line 3556
    float3 radiance_0;

#line 3556
    if(_S855)
    {


        if((st_4->lambda_0) >= 0.0f)
        {

#line 3561
            *(kernelContext_57->restir_0+(restirScratch_0(pixel_13) + 22U)) = (as_type<float>((0U)));

#line 3560
        }

#line 3560
        float3 _S856 = giFinish_0(_S854, pixel_13, kernelContext_57);

#line 3560
        radiance_0 = _S856;

#line 3556
    }
    else
    {

#line 3556
        radiance_0 = _S854;

#line 3556
    }

#line 3564
    if(any(isnan(radiance_0)))
    {

#line 3564
        _S855 = true;

#line 3564
    }
    else
    {

#line 3564
        _S855 = any(isinf(radiance_0));

#line 3564
    }

#line 3564
    Parts_0 parts_1;

#line 3564
    if(_S855)
    {
        float3 _S857 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 3567
            (&parts_1)->total_0 = _S857;

#line 3567
            (&parts_1)->directDiffuse_0 = _S857;

#line 3567
            (&parts_1)->indirectDiffuse_0 = _S857;

#line 3567
            (&parts_1)->specular_0 = _S857;

#line 3567
            (&parts_1)->transmission_0 = _S857;

#line 3567
            (&parts_1)->emission_0 = _S857;

#line 3567
            visLit_1 = 0.0f;

#line 3567
            visTotal_1 = 0.0f;

#line 3567
        }
        else
        {

#line 3567
            parts_1 = _S853;

#line 3567
        }

#line 3567
        radiance_0 = _S857;

#line 3564
    }
    else
    {

#line 3564
        parts_1 = _S853;

#line 3564
    }

#line 3575
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_57->params_0[int(32)] != 0U)
    {
        float l_11 = lum_0(radiance_0);
        uint _S858 = 3U * pixel_13;

#line 3579
        float device* _S859 = kernelContext_57->pixelStats_0+_S858;

#line 3579
        *_S859 = *_S859 + 1.0f;
        float device* _S860 = kernelContext_57->pixelStats_0+(_S858 + 1U);

#line 3580
        *_S860 = *_S860 + l_11;
        float device* _S861 = kernelContext_57->pixelStats_0+(_S858 + 2U);

#line 3581
        *_S861 = *_S861 + l_11 * l_11;

#line 3576
    }

#line 3584
    if(lightingCompiled_0)
    {

#line 3584
        _S855 = kernelContext_57->params_0[int(28)] != 0U;

#line 3584
    }
    else
    {

#line 3584
        _S855 = false;

#line 3584
    }

#line 3584
    if(_S855)
    {
        uint lo_1 = 89U * pixel_13;

#line 3552
        Parts_0 _S862 = parts_1;

#line 3587
        float3 _S863 = float3(0.0f) ;

#line 3587
        if(any((parts_1.directDiffuse_0) != _S863))
        {
            float device* _S864 = kernelContext_57->lighting_0+lo_1;

#line 3589
            *_S864 = *_S864 + _S862.directDiffuse_0.x;
            float device* _S865 = kernelContext_57->lighting_0+(lo_1 + 1U);

#line 3590
            *_S865 = *_S865 + _S862.directDiffuse_0.y;
            float device* _S866 = kernelContext_57->lighting_0+(lo_1 + 2U);

#line 3591
            *_S866 = *_S866 + _S862.directDiffuse_0.z;

#line 3587
        }

#line 3552
        Parts_0 _S867 = parts_1;

#line 3593
        if(any((parts_1.indirectDiffuse_0) != _S863))
        {
            float device* _S868 = kernelContext_57->lighting_0+(lo_1 + 3U);

#line 3595
            *_S868 = *_S868 + _S867.indirectDiffuse_0.x;
            float device* _S869 = kernelContext_57->lighting_0+(lo_1 + 4U);

#line 3596
            *_S869 = *_S869 + _S867.indirectDiffuse_0.y;
            float device* _S870 = kernelContext_57->lighting_0+(lo_1 + 5U);

#line 3597
            *_S870 = *_S870 + _S867.indirectDiffuse_0.z;

#line 3593
        }

#line 3552
        Parts_0 _S871 = parts_1;

#line 3599
        if(any((parts_1.specular_0) != _S863))
        {
            float device* _S872 = kernelContext_57->lighting_0+(lo_1 + 6U);

#line 3601
            *_S872 = *_S872 + _S871.specular_0.x;
            float device* _S873 = kernelContext_57->lighting_0+(lo_1 + 7U);

#line 3602
            *_S873 = *_S873 + _S871.specular_0.y;
            float device* _S874 = kernelContext_57->lighting_0+(lo_1 + 8U);

#line 3603
            *_S874 = *_S874 + _S871.specular_0.z;

#line 3599
        }

#line 3552
        Parts_0 _S875 = parts_1;

#line 3605
        if(any((parts_1.transmission_0) != _S863))
        {
            float device* _S876 = kernelContext_57->lighting_0+(lo_1 + 9U);

#line 3607
            *_S876 = *_S876 + _S875.transmission_0.x;
            float device* _S877 = kernelContext_57->lighting_0+(lo_1 + 10U);

#line 3608
            *_S877 = *_S877 + _S875.transmission_0.y;
            float device* _S878 = kernelContext_57->lighting_0+(lo_1 + 11U);

#line 3609
            *_S878 = *_S878 + _S875.transmission_0.z;

#line 3605
        }

#line 3552
        Parts_0 _S879 = parts_1;

#line 3611
        if(any((parts_1.emission_0) != _S863))
        {
            float device* _S880 = kernelContext_57->lighting_0+(lo_1 + 12U);

#line 3613
            *_S880 = *_S880 + _S879.emission_0.x;
            float device* _S881 = kernelContext_57->lighting_0+(lo_1 + 13U);

#line 3614
            *_S881 = *_S881 + _S879.emission_0.y;
            float device* _S882 = kernelContext_57->lighting_0+(lo_1 + 14U);

#line 3615
            *_S882 = *_S882 + _S879.emission_0.z;

#line 3611
        }

#line 3617
        if(visLit_1 != 0.0f)
        {

#line 3618
            float device* _S883 = kernelContext_57->lighting_0+(lo_1 + 15U);

#line 3618
            *_S883 = *_S883 + visLit_1;

#line 3617
        }

        if(visTotal_1 != 0.0f)
        {

#line 3620
            float device* _S884 = kernelContext_57->lighting_0+(lo_1 + 16U);

#line 3620
            *_S884 = *_S884 + visTotal_1;

#line 3619
        }

#line 3584
    }

#line 3622
    return;
}


#line 12 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* guideGrid_3 [[buffer(20)]])
{

#line 12
    thread KernelContext_0 kernelContext_58;

#line 12
    (&kernelContext_58)->params_0 = params_1;

#line 12
    (&kernelContext_58)->accum_0 = accum_1;

#line 12
    (&kernelContext_58)->pixelStats_0 = pixelStats_1;

#line 12
    (&kernelContext_58)->scene_0 = scene_1;

#line 12
    (&kernelContext_58)->restir_0 = restir_2;

#line 12
    (&kernelContext_58)->lighting_0 = lighting_1;

#line 12
    (&kernelContext_58)->envPixels_0 = envPixels_1;

#line 12
    (&kernelContext_58)->instances_0 = instances_1;

#line 12
    (&kernelContext_58)->indices_0 = indices_1;

#line 12
    (&kernelContext_58)->positions_0 = positions_1;

#line 12
    (&kernelContext_58)->materials_0 = materials_1;

#line 12
    (&kernelContext_58)->uvs_0 = uvs_1;

#line 12
    (&kernelContext_58)->texInfo_0 = texInfo_1;

#line 12
    (&kernelContext_58)->texHeap_0 = texHeap_1;

#line 12
    (&kernelContext_58)->lights_0 = lights_1;

#line 12
    (&kernelContext_58)->vnormals_0 = vnormals_1;

#line 12
    (&kernelContext_58)->emitters_0 = emitters_1;

#line 12
    (&kernelContext_58)->emitCdf_0 = emitCdf_1;

#line 12
    (&kernelContext_58)->envMarginal_0 = envMarginal_1;

#line 12
    (&kernelContext_58)->envCond_0 = envCond_1;

#line 12
    (&kernelContext_58)->guideGrid_0 = guideGrid_3;

    uint _S885 = tid_0.x;

#line 14
    bool ran_0;

#line 14
    if(_S885 >= params_1[int(0)])
    {

#line 14
        ran_0 = true;

#line 14
    }
    else
    {

#line 14
        ran_0 = (tid_0.y) >= ((&kernelContext_58)->params_0)[int(1)];

#line 14
    }

#line 14
    if(ran_0)
    {

#line 15
        return;
    }

#line 16
    uint _S886 = tid_0.y;

#line 16
    uint pixel_14 = _S886 * (&kernelContext_58)->params_0[int(0)] + _S885;
    uint o_16 = 3U * pixel_14;
    uint _S887 = o_16 + 1U;

#line 18
    uint _S888 = o_16 + 2U;

#line 18
    thread float3 accRad_1 = float3(*((&kernelContext_58)->accum_0+o_16), *((&kernelContext_58)->accum_0+_S887), *((&kernelContext_58)->accum_0+_S888));

#line 18
    ran_0 = false;

#line 18
    uint k_11 = 0U;

    for(;;)
    {

#line 20
        if(k_11 < ((&kernelContext_58)->params_0)[int(35)])
        {
        }
        else
        {

#line 20
            break;
        }

#line 20
        bool _S889;

        if((&kernelContext_58)->params_0[int(32)] != 0U)
        {

#line 22
            bool _S890 = pixelActive_0(pixel_14, &kernelContext_58);

#line 22
            _S889 = !_S890;

#line 22
        }
        else
        {

#line 22
            _S889 = false;

#line 22
        }

#line 22
        if(_S889)
        {

#line 23
            break;
        }

#line 24
        uint sampleIdx_3 = (&kernelContext_58)->params_0[int(6)] + k_11;

#line 24
        PathState_0 _S891 = generatePathFor_0(_S885, _S886, sampleIdx_3, &kernelContext_58);
        thread PathState_0 st_5 = _S891;

#line 25
        uint depth_6 = 0U;
        for(;;)
        {

#line 26
            if(depth_6 < ((&kernelContext_58)->params_0)[int(7)])
            {
            }
            else
            {

#line 26
                break;
            }

#line 26
            Hit_0 h_21;

            if(depth_6 == 0U)
            {

#line 28
                Hit_0 _S892 = tracePrimary_0((&st_5)->org_0, (&st_5)->dir_0, &kernelContext_58);

#line 28
                h_21 = _S892;

#line 28
            }
            else
            {

#line 28
                Hit_0 _S893 = traceBounce_0((&st_5)->org_0, (&st_5)->dir_0, (&st_5)->cls_0, &kernelContext_58);

#line 28
                h_21 = _S893;

#line 28
            }

#line 28
            thread Hit_0 _S894 = h_21;

#line 28
            bool _S895 = shadePathGuided_0(&st_5, &_S894, depth_6, pixel_14, sampleIdx_3, (&kernelContext_58)->guideGrid_0, &kernelContext_58);
            if(!_S895)
            {

#line 30
                break;
            }

#line 26
            depth_6 = depth_6 + 1U;

#line 26
        }

#line 26
        thread PathState_0 _S896 = st_5;

#line 26
        finishPathInto_0(&_S896, pixel_14, &accRad_1, &kernelContext_58);

#line 20
        uint _S897 = k_11 + 1U;

#line 20
        ran_0 = true;

#line 20
        k_11 = _S897;

#line 20
    }

#line 35
    if(ran_0)
    {
        *((&kernelContext_58)->accum_0+o_16) = accRad_1.x;
        *((&kernelContext_58)->accum_0+_S887) = accRad_1.y;
        *((&kernelContext_58)->accum_0+_S888) = accRad_1.z;

#line 35
    }

#line 41
    return;
}

