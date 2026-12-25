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


#line 142 "shaders/include/pt_core.slang"
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 142
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 4016
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 4016
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 4019
        return true;
    }

#line 4020
    uint _S2 = 3U * p_0;

#line 4020
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 4020
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 4022
        return true;
    }

#line 4023
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 4025
    float _S5 = pf_0(33U, kernelContext_1);

#line 4025
    return _S4 > (_S5 * max(mean_0, 0.05000000074505806f));
}


#line 101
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
    uint _S6 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S6].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S6].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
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
    float _S7 = q_0.y * fn_0;

#line 1184
    float _S8 = min(floor(_S7), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S8 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S7 - _S8)) );
}


#line 108
struct Rng_0
{
    uint state_0;
};


#line 111
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S9 = pcg_0(this_0->state_0);

#line 113
    this_0->state_0 = _S9;
    return float(_S9 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1207
    float _S10 = pf_0(2U, kernelContext_2);

#line 1207
    float _S11 = pf_0(105U, kernelContext_2);

#line 1207
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 1209
        float _S12 = pf_0(105U, kernelContext_2);

#line 1209
        pixelAspect_0 = _S12;

#line 1209
    }
    else
    {

#line 1209
        pixelAspect_0 = 1.0f;

#line 1209
    }
    float _S13 = float(fullW_0);

#line 1210
    float _S14 = float(fullH_0);

#line 1210
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 1211
    float _S16 = pf_0(39U, kernelContext_2);

#line 1211
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 1212
    float _S18 = pf_0(40U, kernelContext_2);

#line 1212
    float v_1 = (_S17 + _S18) * _S10;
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
    float _S19 = pf_0(3U, kernelContext_2);

#line 1214
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 1220
        float _S21 = pf_0(104U, kernelContext_2);

#line 1220
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 1221
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 1225
            lens_0 = lens_1;

#line 1225
            dc_0 = _S23;

#line 1221
        }
        else
        {

#line 1229
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 1229
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 1231
            lens_0 = lens_2;

#line 1231
            dc_0 = _S26;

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
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 1242
        float st_0 = _S28 * _S27;

#line 1242
        float _S29 = pf_0(9U, kernelContext_2);

#line 1242
        float _S30 = pf_0(13U, kernelContext_2);

#line 1242
        float _S31 = pf_0(17U, kernelContext_2);

#line 1249
        float3 _S32 = float3(_S29, _S30, _S31);

#line 1249
        float _S33 = pf_0(87U, kernelContext_2);

#line 1249
        float _S34 = pf_0(91U, kernelContext_2);

#line 1249
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 1248
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 1248
        float _S37 = pf_0(10U, kernelContext_2);

#line 1248
        float _S38 = pf_0(14U, kernelContext_2);

#line 1248
        float _S39 = pf_0(18U, kernelContext_2);

#line 1254
        float3 _S40 = float3(_S37, _S38, _S39);

#line 1254
        float _S41 = pf_0(88U, kernelContext_2);

#line 1254
        float _S42 = pf_0(92U, kernelContext_2);

#line 1254
        float _S43 = pf_0(96U, kernelContext_2);

#line 1253
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 1253
        float _S44 = pf_0(11U, kernelContext_2);

#line 1253
        float _S45 = pf_0(15U, kernelContext_2);

#line 1253
        float _S46 = pf_0(19U, kernelContext_2);

#line 1259
        float3 _S47 = float3(_S44, _S45, _S46);

#line 1259
        float _S48 = pf_0(89U, kernelContext_2);

#line 1259
        float _S49 = pf_0(93U, kernelContext_2);

#line 1259
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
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
            uint _S51 = 4U * r_1;

#line 1273
            uint _S52 = 8U + _S51;

#line 1273
            uint _S53 = 9U + _S51;

#line 1273
            uint _S54 = 10U + _S51;

#line 1273
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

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

#line 1294
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 1294
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 1294
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 1294
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 1294
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 1294
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 1164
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


#line 1298 "shaders/include/pt_core.slang"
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

#line 1307
        bool _S56 = ((&q_1)->next());

#line 1307
        if(_S56)
        {
        }
        else
        {

#line 1307
            break;
        }

#line 1307
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1309
    bool _S58 = _S57 == 1U;

#line 1309
    (&h_1)->hit_0 = _S58;

#line 1309
    uint _S59;
    if(_S58)
    {

#line 1310
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 1310
        _S59 = _S60;

#line 1310
    }
    else
    {

#line 1310
        _S59 = 0U;

#line 1310
    }

#line 1310
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 1311
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 1311
        _S59 = _S61;

#line 1311
    }
    else
    {

#line 1311
        _S59 = 0U;

#line 1311
    }

#line 1311
    (&h_1)->prim_0 = _S59;

#line 1311
    float _S62;
    if((&h_1)->hit_0)
    {

#line 1312
        float _S63 = ((&q_1)->get_committed_distance());

#line 1312
        _S62 = _S63;

#line 1312
    }
    else
    {

#line 1312
        _S62 = 0.0f;

#line 1312
    }

#line 1312
    (&h_1)->t_0 = _S62;

#line 1312
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 1313
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1313
        _S64 = _S65;

#line 1313
    }
    else
    {

#line 1313
        _S64 = float2(0.0f) ;

#line 1313
    }

#line 1313
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1334
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 1334
    float _S66 = pf_0(101U, kernelContext_4);

#line 1334
    float _S67 = pf_0(102U, kernelContext_4);

#line 1334
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1338
        _S68 = _S67 <= 0.0f;

#line 1338
    }
    else
    {

#line 1338
        _S68 = false;

#line 1338
    }

#line 1338
    if(_S68)
    {

#line 1338
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 1339
    float _S70 = pf_0(10U, kernelContext_4);

#line 1339
    float _S71 = pf_0(14U, kernelContext_4);

#line 1339
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1341
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1342
        tMin_1 = _S66 / _S73;

#line 1342
    }
    else
    {

#line 1342
        tMin_1 = 0.0f;

#line 1342
    }

#line 1342
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1343
        tMax_1 = _S67 / _S73;

#line 1343
    }
    else
    {

#line 1343
        tMax_1 = 1.00000001504746622e+30f;

#line 1343
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1347
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 1328
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 1328
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 1330
        rayMask_1 = 2U;

#line 1330
    }
    else
    {

#line 1330
        if(cls_1 == 1U)
        {

#line 1330
            rayMask_1 = 4U;

#line 1330
        }
        else
        {

#line 1330
            rayMask_1 = 8U;

#line 1330
        }

#line 1330
    }

#line 1330
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 77
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 83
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


#line 144 "shaders/include/pt_core.slang"
float3 clampIndirect_0(uint depth_0, float3 c_1, KernelContext_0 thread* kernelContext_6)
{
    float limit_0 = (as_type<float>((kernelContext_6->params_0[int(83)])));

#line 146
    bool _S150;
    if(depth_0 > 0U)
    {

#line 147
        _S150 = limit_0 > 0.0f;

#line 147
    }
    else
    {

#line 147
        _S150 = false;

#line 147
    }

#line 147
    float3 _S151;

#line 147
    if(_S150)
    {
        float _S152 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S152 > limit_0)
        {

#line 150
            _S151 = c_1 * float3((limit_0 / _S152)) ;

#line 150
        }
        else
        {

#line 150
            _S151 = c_1;

#line 150
        }

#line 147
    }
    else
    {

#line 147
        _S151 = c_1;

#line 147
    }

#line 153
    return _S151;
}


#line 727
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_2)
{
    if(depth_1 == 0U)
    {

#line 730
        this_1->emission_0 = this_1->emission_0 + c_2;

#line 729
    }
    else
    {

#line 731
        if(cls_2 == 0U)
        {

#line 732
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_2;

#line 731
        }
        else
        {

#line 733
            if(cls_2 == 1U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_3, KernelContext_0 thread* kernelContext_7)
{

#line 698
    float3 _S153 = clampIndirect_0(depth_2, c_3, kernelContext_7);


    this_2->total_0 = this_2->total_0 + _S153;
    if(lightingCompiled_0)
    {

#line 703
        Parts_file_0(this_2, depth_2, cls_3, _S153);

#line 702
    }

    return;
}


#line 353
void addLightGroup_0(uint pixel_1, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_8)
{

#line 353
    bool _S154;

    if(any(isnan(rad_0)))
    {

#line 355
        _S154 = true;

#line 355
    }
    else
    {

#line 355
        _S154 = any(isinf(rad_0));

#line 355
    }

#line 355
    if(_S154)
    {

#line 356
        return;
    }

#line 357
    uint o_0 = 89U * pixel_1 + 65U + (group_0 & 7U) * 3U;
    float device* _S155 = kernelContext_8->lighting_0+o_0;

#line 358
    *_S155 = *_S155 + rad_0.x;
    float device* _S156 = kernelContext_8->lighting_0+(o_0 + 1U);

#line 359
    *_S156 = *_S156 + rad_0.y;
    float device* _S157 = kernelContext_8->lighting_0+(o_0 + 2U);

#line 360
    *_S157 = *_S157 + rad_0.z;
    return;
}


#line 952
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

#line 965
        return 0.0f;
    }

#line 965
    float3 _S158 = float3(0.5f) ;


    float r_2 = length(_S158 * (bmax_2 - bmin_2)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S158 * (bmin_2 + bmax_2) - p_4;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S159 = max(dist2_0, r_2 * r_2);



    bool _S160 = dist_0 > r_2;

#line 978
    float cosU_0;

#line 978
    float sinU_0;

#line 978
    if(_S160)
    {
        float _S161 = min(r_2 * invDist_0, 1.0f);

#line 980
        cosU_0 = sqrt(max(0.0f, 1.0f - _S161 * _S161));

#line 980
        sinU_0 = _S161;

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
    bool _S162;

#line 985
    if(!isTransmissive_0)
    {

#line 985
        _S162 = _S160;

#line 985
    }
    else
    {

#line 985
        _S162 = false;

#line 985
    }

#line 985
    float cosIPrime_0;

#line 985
    if(_S162)
    {
        float cosI_0 = clamp(dot(n_2, ddir_0), -1.0f, 1.0f);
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

    if((flags_1 & 1U) == 0U)
    {

#line 998
        _S162 = _S160;

#line 998
    }
    else
    {

#line 998
        _S162 = false;

#line 998
    }

#line 998
    float emitFactor_0;

#line 998
    if(_S162)
    {

        if((flags_1 & 2U) != 0U)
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
            float _S163 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 1009
            cosT1_0 = cosT1_1;

#line 1009
            sinT1_0 = _S163;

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
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S159;
}


#line 320
float lum_0(float3 c_4)
{

#line 320
    return dot(c_4, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 905
uint packOct16_0(float3 n_3)
{
    float _S164 = n_3.z;
    float2 p_5 = n_3.xy * float2((1.0f / max(abs(n_3.x) + abs(n_3.y) + abs(_S164), 9.99999993922529029e-09f))) ;

#line 908
    float2 p_6;
    if(_S164 < 0.0f)
    {

#line 909
        float _S165;

        if((p_5.x) >= 0.0f)
        {

#line 911
            _S165 = 1.0f;

#line 911
        }
        else
        {

#line 911
            _S165 = -1.0f;

#line 911
        }

#line 911
        float _S166;

#line 911
        if((p_5.y) >= 0.0f)
        {

#line 911
            _S166 = 1.0f;

#line 911
        }
        else
        {

#line 911
            _S166 = -1.0f;

#line 911
        }

#line 911
        p_6 = (float2(1.0f)  - abs(p_5.yx)) * float2(_S165, _S166);

#line 909
    }
    else
    {

#line 909
        p_6 = p_5;

#line 909
    }

#line 916
    return (uint(int(round(clamp(p_6.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_6.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 1021
bool lightTreeSample_0(uint treeBase_1, float3 p_7, float3 n_4, bool isTransmissive_1, float u_1, uint thread* taggedId_0, float thread* pdf_0, KernelContext_0 thread* kernelContext_10)
{

    *pdf_0 = 1.0f;
    *taggedId_0 = 0U;

#line 1025
    uint node_0 = 0U;

#line 1025
    float _S167 = u_1;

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
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_10->emitCdf_0[o_2 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 1030
            float _S168 = lightTreeImportance_0(treeBase_1, node_0, p_7, n_4, isTransmissive_1, kernelContext_10);


            if(_S168 <= 0.0f)
            {

#line 1034
                return false;
            }

#line 1035
            *taggedId_0 = (as_type<uint>((kernelContext_10->emitCdf_0[o_2 + 12U])));
            return true;
        }
        uint left_0 = (as_type<uint>((kernelContext_10->emitCdf_0[o_2 + 12U])));

#line 1038
        float _S169 = lightTreeImportance_0(treeBase_1, left_0, p_7, n_4, isTransmissive_1, kernelContext_10);

#line 1038
        float _S170 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_7, n_4, isTransmissive_1, kernelContext_10);



        float sum_0 = _S169 + _S170;
        if(sum_0 <= 0.0f)
        {

#line 1044
            return false;
        }

#line 1045
        float pl_0 = _S169 / sum_0;
        if(_S167 < pl_0)
        {
            float _S171 = min(_S167 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * pl_0;

#line 1049
            node_0 = left_0;

#line 1049
            _S167 = _S171;

#line 1046
        }
        else
        {

#line 1054
            float _S172 = 1.0f - pl_0;

#line 1054
            float _S173 = min((_S167 - pl_0) / max(_S172, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * _S172;

#line 1055
            node_0 = rightOrLeaf_0;

#line 1055
            _S167 = _S173;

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
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_11)
{
    float _S174 = dot(d_0, float3((as_type<float>((kernelContext_11->lights_0[po_0]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 2U])))));
    float _S175 = dot(d_0, float3((as_type<float>((kernelContext_11->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_11->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 370
    float ph_0;
    if((abs(_S174) + abs(_S175)) > 1.00000001168609742e-07f)
    {

#line 371
        ph_0 = degrees_0(atan2(_S175, _S174));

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
void basis_0(float3 n_5, float3 thread* t_3, float3 thread* b_0)
{

#line 289
    float3 a_1;

    if((abs(n_5.x)) > 0.89999997615814209f)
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
    float3 _S181 = normalize(cross(n_5, a_1));

#line 292
    *b_0 = _S181;
    *t_3 = cross(_S181, n_5);
    return;
}


#line 465
uint sampleAlias_0(float device* table_0, uint base_0, uint n_6, float u_2)
{
    float x_1 = u_2 * float(n_6);
    uint _S182 = min(uint(x_1), n_6 - 1U);

    uint _S183 = base_0 + 2U * _S182;

#line 470
    uint _S184;

#line 470
    if((x_1 - float(_S182)) < table_0[_S183])
    {

#line 470
        _S184 = _S182;

#line 470
    }
    else
    {

#line 470
        _S184 = (as_type<uint>((table_0[_S183 + 1U])));

#line 470
    }

#line 470
    return _S184;
}


#line 407
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_12)
{
    uint o_3 = 3U * (j_0 * kernelContext_12->params_0[int(24)] + i_1);
    return float3(kernelContext_12->envPixels_0[o_3], kernelContext_12->envPixels_0[o_3 + 1U], kernelContext_12->envPixels_0[o_3 + 2U]);
}


#line 473
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_1, float3 thread* le_0, KernelContext_0 thread* kernelContext_13)
{
    uint w_5 = kernelContext_13->params_0[int(24)];
    uint h_3 = kernelContext_13->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_13->envMarginal_0, 0U, h_3, u1_0);
    uint i_2 = sampleAlias_0(kernelContext_13->envCond_0, j_1 * w_5 * 2U, w_5, u2_0);
    float phi_0 = ((float(i_2) + u3_0) / float(w_5) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_3) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 481
    float3 _S185 = envTexel_0(i_2, j_1, kernelContext_13);
    *le_0 = _S185;
    float _S186 = lum_0(_S185);

#line 483
    float _S187 = pf_0(26U, kernelContext_13);

#line 483
    *pdf_1 = _S186 * _S187;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 170
float3 vertexPos_0(uint v_9, KernelContext_0 thread* kernelContext_14)
{

#line 170
    uint _S188 = 3U * v_9;

#line 170
    return float3(kernelContext_14->positions_0[_S188], kernelContext_14->positions_0[_S188 + 1U], kernelContext_14->positions_0[_S188 + 2U]);
}


#line 172
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 186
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


#line 219
float3 transformPoint_0(uint base_2, float3 p_9, KernelContext_0 thread* kernelContext_16)
{

#line 219
    InstXform_0 _S189 = loadInstXform_0(base_2, kernelContext_16);

#line 219
    thread InstXform_0 _S190 = _S189;

#line 219
    float3 _S191 = xformPoint_0(&_S190, p_9);

    return _S191;
}


#line 1352
float3 triOutwardNormal_0(uint instIdx_0, uint primIdx_0, KernelContext_0 thread* kernelContext_17)
{
    uint inst_1 = instIdx_0 * 16U;
    uint tri_0 = kernelContext_17->instances_0[inst_1 + 1U] + 3U * primIdx_0;
    uint vo_0 = kernelContext_17->instances_0[inst_1];
    uint _S192 = inst_1 + 4U;

#line 1357
    float3 _S193 = vertexPos_0(kernelContext_17->indices_0[tri_0] + vo_0, kernelContext_17);

#line 1357
    float3 _S194 = transformPoint_0(_S192, _S193, kernelContext_17);

#line 1357
    float3 _S195 = vertexPos_0(kernelContext_17->indices_0[tri_0 + 1U] + vo_0, kernelContext_17);

#line 1357
    float3 _S196 = transformPoint_0(_S192, _S195, kernelContext_17);

#line 1357
    float3 _S197 = vertexPos_0(kernelContext_17->indices_0[tri_0 + 2U] + vo_0, kernelContext_17);

#line 1357
    float3 _S198 = transformPoint_0(_S192, _S197, kernelContext_17);


    float3 c_5 = cross(_S196 - _S194, _S198 - _S194);
    float l2_0 = dot(c_5, c_5);

#line 1361
    float3 _S199;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1362
        _S199 = c_5 * float3(rsqrt(l2_0)) ;

#line 1362
    }
    else
    {

#line 1362
        _S199 = float3(0.0f, 1.0f, 0.0f);

#line 1362
    }

#line 1362
    return _S199;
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
    float _S200 = eta_0 * cost_0;

#line 282
    float rs_0 = (cosi_0 - _S200) / (cosi_0 + _S200);
    float _S201 = eta_0 * cosi_0;

#line 283
    float rp_0 = (_S201 - cost_0) / (_S201 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 489
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_18)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_18->texInfo_0[ti_0 + 1U], kernelContext_18->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_18->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_18->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 765
float opacityAt_0(uint instIdx_1, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_19)
{
    uint _S202 = instIdx_1 * 16U;

#line 767
    uint mi_0 = kernelContext_19->instances_0[_S202 + 2U] * 56U;
    float op_0 = kernelContext_19->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_19->materials_0[mi_0 + 23U]);

#line 769
    bool _S203;
    if(tex_1 > 0U)
    {

#line 770
        _S203 = op_0 > 0.0f;

#line 770
    }
    else
    {

#line 770
        _S203 = false;

#line 770
    }

#line 770
    float op_1;

#line 770
    if(_S203)
    {
        uint tri_1 = kernelContext_19->instances_0[_S202 + 1U] + 3U * prim_1;
        uint vo_1 = kernelContext_19->instances_0[_S202];
        float2 uv0_0 = float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_1] + vo_1)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_1] + vo_1) + 1U]);
        uint _S204 = tri_1 + 1U;
        uint _S205 = tri_1 + 2U;

#line 776
        float3 _S206 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S204] + vo_1)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S204] + vo_1) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S205] + vo_1)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S205] + vo_1) + 1U]) - uv0_0), 0.0f, kernelContext_19);

#line 776
        op_1 = op_0 * _S206.x;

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


#line 833
float3 shadowTransmittance_0(float3 o_4, float3 d_1, float tmax_0, KernelContext_0 thread* kernelContext_20)
{

#line 833
    bool _S207;

    if(!alphaCompiled_0)
    {

#line 835
        _S207 = true;

#line 835
    }
    else
    {

#line 835
        _S207 = kernelContext_20->params_0[int(81)] == 0U;

#line 835
    }

#line 835
    float3 _S208;

#line 835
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

#line 844
            bool _S209 = ((&q_2)->next());

#line 844
            if(_S209)
            {
            }
            else
            {

#line 844
                break;
            }

#line 844
        }
        uint _S210 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 845
        if(_S210 == 1U)
        {

#line 845
            _S208 = float3(0.0f) ;

#line 845
        }
        else
        {

#line 845
            _S208 = float3(1.0f) ;

#line 845
        }

#line 845
        return _S208;
    }
    float3 _S211 = float3(1.0f) ;

#line 847
    uint layer_0 = 0U;

#line 847
    _S208 = o_4;

#line 847
    float _S212 = tmax_0;

#line 847
    float3 tr_0 = _S211;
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
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S208;
        (&ray_2)->Direction_0 = d_1;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S212;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_20->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 857
            bool _S213 = ((&q_3)->next());

#line 857
            if(_S213)
            {
            }
            else
            {

#line 857
                break;
            }

#line 857
        }
        uint _S214 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 858
        if(_S214 != 1U)
        {

#line 859
            return tr_0;
        }

#line 860
        uint hitInst_0 = ((&q_3)->get_committed_instance_id());
        uint hitPrim_0 = ((&q_3)->get_committed_primitive_id());
        float2 bary_2 = ((&q_3)->get_committed_triangle_barycentric_coord());
        uint mi_1 = kernelContext_20->instances_0[hitInst_0 * 16U + 2U] * 56U;
        uint matFlags_0 = (as_type<uint>((kernelContext_20->materials_0[mi_1 + 35U])));

#line 864
        float trans_0;
        if(transmissionCompiled_0)
        {

#line 865
            trans_0 = kernelContext_20->materials_0[mi_1 + 8U];

#line 865
        }
        else
        {

#line 865
            trans_0 = 0.0f;

#line 865
        }
        float metallic_0 = kernelContext_20->materials_0[mi_1 + 6U];
        if(transmissionCompiled_0)
        {

#line 867
            _S207 = (matFlags_0 & 4U) != 0U;

#line 867
        }
        else
        {

#line 867
            _S207 = false;

#line 867
        }

#line 867
        bool _S215;

#line 867
        if(_S207)
        {

#line 867
            _S215 = trans_0 > 0.0f;

#line 867
        }
        else
        {

#line 867
            _S215 = false;

#line 867
        }

#line 867
        bool _S216;

#line 867
        if(_S215)
        {

#line 867
            _S216 = metallic_0 < 1.0f;

#line 867
        }
        else
        {

#line 867
            _S216 = false;

#line 867
        }

#line 867
        if(_S216)
        {

            float3 glassTint_0 = float3(kernelContext_20->materials_0[mi_1], kernelContext_20->materials_0[mi_1 + 1U], kernelContext_20->materials_0[mi_1 + 2U]);
            float _S217 = max(kernelContext_20->materials_0[mi_1 + 9U], 1.0f);

#line 871
            float3 _S218 = triOutwardNormal_0(hitInst_0, hitPrim_0, kernelContext_20);



            float3 tr_1 = tr_0 * (glassTint_0 * float3((trans_0 * (1.0f - metallic_0) * (1.0f - fresnelDielectric_0(max(abs(dot(_S218, d_1)), 0.05000000074505806f), _S217)))) );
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
            float _S219 = opacityAt_0(hitInst_0, hitPrim_0, bary_2, kernelContext_20);

#line 882
            if(_S219 >= 1.0f)
            {

#line 883
                return float3(0.0f) ;
            }
            uint h_4 = (((((((as_type<uint>((_S208.x))) * 73856093U) ^ ((as_type<uint>((_S208.y))) * 19349663U)) ^ ((as_type<uint>((_S208.z))) * 83492791U)) ^ ((as_type<uint>((d_1.x))) * 2654435761U)) ^ ((as_type<uint>((d_1.y))) * 40503U)) ^ ((as_type<uint>((d_1.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

            uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

            uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

            if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S219)
            {

#line 892
                return float3(0.0f) ;
            }

#line 867
        }

#line 894
        float _S220 = ((&q_3)->get_committed_distance());

#line 894
        float adv_0 = _S220 + 9.9999997473787516e-05f;
        float3 _S221 = _S208 + d_1 * float3(adv_0) ;
        float _S222 = _S212 - adv_0;
        if(_S222 <= 0.0f)
        {

#line 898
            return tr_0;
        }

#line 848
        layer_0 = layer_0 + 1U;

#line 848
        _S208 = _S221;

#line 848
        _S212 = _S222;

#line 848
    }

#line 900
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
void restirClear_0(uint pixel_3, KernelContext_0 thread* kernelContext_21)
{
    uint co_0 = restirBase_0(pixel_3, kernelContext_21->params_0[int(6)] & 1U);
    float _S261 = (as_type<float>((0U)));

#line 1966
    *(kernelContext_21->restir_0+(co_0 + 14U)) = _S261;
    *(kernelContext_21->restir_0+(co_0 + 27U)) = _S261;
    return;
}


#line 414
void envCoords_0(float3 d_2, uint thread* i_3, uint thread* j_2, KernelContext_0 thread* kernelContext_22)
{
    uint w_7 = kernelContext_22->params_0[int(24)];
    uint h_7 = kernelContext_22->params_0[int(25)];

    float v_11 = acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_3 = min(uint((atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_7)), w_7 - 1U);
    *j_2 = min(uint(v_11 * float(h_7)), h_7 - 1U);
    return;
}


#line 458
float envPdf_0(float3 d_3, KernelContext_0 thread* kernelContext_23)
{
    thread uint i_4;

#line 460
    thread uint j_3;

#line 460
    envCoords_0(d_3, &i_4, &j_3, kernelContext_23);

#line 460
    float3 _S262 = envTexel_0(i_4, j_3, kernelContext_23);

    float _S263 = lum_0(_S262);

#line 462
    float _S264 = pf_0(26U, kernelContext_23);

#line 462
    return _S263 * _S264;
}


#line 433
float3 envRadianceBilinear_0(float3 d_4, KernelContext_0 thread* kernelContext_24)
{
    uint w_8 = kernelContext_24->params_0[int(24)];
    uint h_8 = kernelContext_24->params_0[int(25)];


    float fx_0 = (atan2(d_4.x, - d_4.z) * 0.15915493667125702f + 0.5f) * float(w_8) - 0.5f;
    uint _S265 = h_8 - 1U;

#line 440
    float fy_0 = clamp(acos(clamp(d_4.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_8) - 0.5f, 0.0f, float(_S265));
    int i0_2 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_1 = fx_0 - float(i0_2);
    float ty_0 = fy_0 - float(j0_0);
    int _S266 = int(w_8);

#line 445
    int _S267 = i0_2 % _S266;

#line 445
    int _S268 = (_S267 + _S266) % _S266;

#line 445
    uint x0_2 = uint(_S268);
    uint x1_2 = (x0_2 + 1U) % w_8;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S265)));
    uint _S269 = min(y0_0 + 1U, _S265);

#line 448
    float3 _S270 = envTexel_0(x0_2, y0_0, kernelContext_24);

#line 448
    float3 _S271 = envTexel_0(x1_2, y0_0, kernelContext_24);

#line 448
    float3 _S272 = envTexel_0(x0_2, _S269, kernelContext_24);

#line 448
    float3 _S273 = envTexel_0(x1_2, _S269, kernelContext_24);

#line 453
    float3 _S274 = float3(tx_1) ;

#line 453
    return mix(mix(_S270, _S271, _S274), mix(_S272, _S273, _S274), float3(ty_0) );
}


#line 424
float3 envRadiance_0(float3 d_5, KernelContext_0 thread* kernelContext_25)
{
    thread uint i_5;

#line 426
    thread uint j_4;

#line 426
    envCoords_0(d_5, &i_5, &j_4, kernelContext_25);

#line 426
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


#line 74 "shaders/include/pt_core.slang"
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 784
bool occluded_0(float3 o_5, float3 d_7, float tmax_1, KernelContext_0 thread* kernelContext_26)
{

#line 784
    bool _S285;

    if(!alphaCompiled_0)
    {

#line 786
        _S285 = true;

#line 786
    }
    else
    {

#line 786
        _S285 = kernelContext_26->params_0[int(81)] == 0U;

#line 786
    }

#line 786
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

#line 795
            bool _S286 = ((&q_4)->next());

#line 795
            if(_S286)
            {
            }
            else
            {

#line 795
                break;
            }

#line 795
        }
        uint _S287 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 796
        return _S287 == 1U;
    }

#line 796
    uint layer_1 = 0U;

#line 796
    float3 _S288 = o_5;

#line 796
    float _S289 = tmax_1;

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
        thread RayDesc_0 ray_4;
        (&ray_4)->Origin_0 = _S288;
        (&ray_4)->Direction_0 = d_7;
        (&ray_4)->TMin_0 = 0.0f;
        (&ray_4)->TMax_0 = _S289;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_5;
        (&q_5)->reset({ (ray_4.Origin_0), (ray_4.Direction_0), (ray_4.TMin_0), (ray_4.TMax_0) }, (kernelContext_26->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 807
            bool _S290 = ((&q_5)->next());

#line 807
            if(_S290)
            {
            }
            else
            {

#line 807
                break;
            }

#line 807
        }
        uint _S291 = (_slang_committed_intersection_type_to_uint((&q_5)->get_committed_intersection_type()));

#line 808
        if(_S291 != 1U)
        {

#line 809
            return false;
        }

#line 810
        uint _S292 = ((&q_5)->get_committed_instance_id());

#line 810
        uint _S293 = ((&q_5)->get_committed_primitive_id());

#line 810
        float2 _S294 = ((&q_5)->get_committed_triangle_barycentric_coord());

#line 810
        float _S295 = opacityAt_0(_S292, _S293, _S294, kernelContext_26);
        if(_S295 >= 1.0f)
        {

#line 812
            return true;
        }
        uint h_13 = (((((((as_type<uint>((_S288.x))) * 73856093U) ^ ((as_type<uint>((_S288.y))) * 19349663U)) ^ ((as_type<uint>((_S288.z))) * 83492791U)) ^ ((as_type<uint>((d_7.x))) * 2654435761U)) ^ ((as_type<uint>((d_7.y))) * 40503U)) ^ ((as_type<uint>((d_7.z))) * 2246822519U)) ^ (layer_1 * 3266489917U);

        uint h_14 = (h_13 ^ (h_13 >> 16U)) * 2146121005U;

        uint h_15 = (h_14 ^ (h_14 >> 15U)) * 2221713035U;

        if((float((h_15 ^ (h_15 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S295)
        {

#line 821
            return true;
        }

#line 822
        float _S296 = ((&q_5)->get_committed_distance());

#line 822
        float adv_1 = _S296 + 9.9999997473787516e-05f;
        float3 _S297 = _S288 + d_7 * float3(adv_1) ;
        float _S298 = _S289 - adv_1;
        if(_S298 <= 0.0f)
        {

#line 826
            return false;
        }

#line 798
        layer_1 = layer_1 + 1U;

#line 798
        _S288 = _S297;

#line 798
        _S289 = _S298;

#line 798
    }

#line 828
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_11, float3 ng_0, float rayT_0)
{

    return p_11 + ng_0 * float3(max(max(max(abs(p_11.x), abs(p_11.y)), max(abs(p_11.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1576 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1576
    return pixel_4 * 80U + 56U;
}


#line 231
float3 vertexNormal_0(uint v_14, KernelContext_0 thread* kernelContext_27)
{

#line 231
    uint _S299 = 3U * v_14;

#line 231
    return float3(kernelContext_27->vnormals_0[_S299], kernelContext_27->vnormals_0[_S299 + 1U], kernelContext_27->vnormals_0[_S299 + 2U]);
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
    float3 _S300 = xf_2->r1_0.xyz;

#line 205
    float3 _S301 = xf_2->r2_0.xyz;

#line 205
    float3 c0_1 = cross(_S300, _S301);
    float3 _S302 = xf_2->r0_0.xyz;

#line 206
    float s_4;

#line 206
    if((dot(_S302, c0_1)) < 0.0f)
    {

#line 206
        s_4 = -1.0f;

#line 206
    }
    else
    {

#line 206
        s_4 = 1.0f;

#line 206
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


#line 80 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;


constant bool fc_shaderGraphCompiled_0 [[function_constant(9)]];
constant bool shaderGraphCompiled_0 = is_function_constant_defined(fc_shaderGraphCompiled_0) ? fc_shaderGraphCompiled_0 : false;

#line 40 "shaders/include/shader_graph.slang"
float sgHash31_0(int3 p_13)
{
    uint h_16 = uint(p_13.x) * 374761393U + uint(p_13.y) * 668265263U + uint(p_13.z) * 2147483647U;
    uint h_17 = (h_16 ^ (h_16 >> 13U)) * 1274126177U;

    return float((h_17 ^ (h_17 >> 16U)) & 16777215U) * 5.9604644775390625e-08f;
}

float sgValueNoise3_0(float3 p_14)
{
    int3 _S307 = int3(floor(p_14));
    float3 f_2 = p_14 - float3(_S307);
    float3 u_5 = f_2 * f_2 * (float3(3.0f)  - float3(2.0f)  * f_2);

#line 63
    float _S308 = u_5.x;



    float _S309 = u_5.y;

#line 67
    return mix(mix(mix(sgHash31_0(_S307), sgHash31_0(_S307 + int3(int(1), int(0), int(0))), _S308), mix(sgHash31_0(_S307 + int3(int(0), int(1), int(0))), sgHash31_0(_S307 + int3(int(1), int(1), int(0))), _S308), _S309), mix(mix(sgHash31_0(_S307 + int3(int(0), int(0), int(1))), sgHash31_0(_S307 + int3(int(1), int(0), int(1))), _S308), mix(sgHash31_0(_S307 + int3(int(0), int(1), int(1))), sgHash31_0(_S307 + int3(int(1), int(1), int(1))), _S308), _S309), u_5.z);
}

float sgFbm3_0(float3 p_15, float detail_0, float roughness_0)
{
    uint _S310 = clamp(uint(ceil(max(detail_0, 1.0f))), 1U, 8U);
    float _S311 = clamp(roughness_0, 0.10000000149011612f, 0.89999997615814209f);

#line 73
    float3 _S312 = p_15;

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
        if(o_6 < _S310)
        {
        }
        else
        {

#line 77
            break;
        }
        float sum_2 = sum_1 + amp_0 * sgValueNoise3_0(_S312);
        float norm_1 = norm_0 + amp_0;
        float3 _S313 = _S312 * float3(2.0299999713897705f)  + float3(17.100000381469727f, -9.6999998092651367f, 13.300000190734863f);
        float amp_1 = amp_0 * _S311;

#line 77
        uint _S314 = o_6 + 1U;

#line 77
        _S312 = _S313;

#line 77
        o_6 = _S314;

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
float3 sgHash33_0(int3 p_16)
{
    uint3 u_6 = uint3(p_16) * uint3(374761393U, 668265263U, 2147483647U);
    uint h1_1 = (((u_6.x) ^ (u_6.y)) ^ (u_6.z)) * 1274126177U;
    uint h1_2 = h1_1 ^ (h1_1 >> 16U);
    uint h2_0 = (h1_2 * 2246822519U) ^ 2654435769U;
    uint h2_1 = h2_0 ^ (h2_0 >> 15U);
    uint h3_0 = (h2_1 * 3266489917U) ^ 2246822507U;

    return float3(float(h1_2 & 16777215U), float(h2_1 & 16777215U), float((h3_0 ^ (h3_0 >> 16U)) & 16777215U)) * float3(5.9604644775390625e-08f) ;
}


#line 87
float4 sgVoronoi3_0(float3 p_17, float randomness_0, uint mode_0)
{

#line 87
    float d1_0;

#line 87
    float smoothAcc_0;

#line 87
    int dy_0;

#line 87
    int dx_0;

    int3 _S315 = int3(floor(p_17));
    float3 _S316 = p_17 - float3(_S315);
    float _S317 = clamp(randomness_0, 0.0f, 1.0f);


    float3 _S318 = float3(0.0f) ;

#line 94
    float d1_1 = 8.0f;

#line 94
    float3 bestOffset_0 = _S318;

#line 94
    float3 bestColor_0 = _S318;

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

                float3 rnd_0 = sgHash33_0(_S315 + int3(dx_0, dy_0, dz_0));
                float3 off_0 = float3(float(dx_0), float(dy_0), float(dz_0)) + rnd_0 * float3(_S317)  - _S316;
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
            int _S319 = dy_0 + int(1);

#line 100
            d1_1 = d1_0;

#line 100
            bestOffset_0 = bestOffset_1;

#line 100
            bestColor_0 = bestColor_1;

#line 100
            dy_0 = _S319;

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


                        float3 off_1 = float3(float(dx_0), float(dy_0), float(dz_0)) + sgHash33_0(_S315 + int3(dx_0, dy_0, dz_0)) * float3(_S317)  - _S316;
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
                    int _S320 = dy_0 + int(1);

#line 133
                    d1_0 = smoothAcc_0;

#line 133
                    dy_0 = _S320;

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
    uint depth_3;
    uint cls_4;
};

void evalShaderGraph_0(uint device* sceneExt_8, uint progBase_0, uint opCount_0, const ShaderGraphContext_0 thread* ctx_0, float3 thread* albedo_2, float thread* rough_0, float thread* metallic_1, float3 thread* le_1, float3 thread* n_10)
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


    uint _S321 = min(opCount_0, 64U);

#line 181
    uint pc_0 = 0U;
    for(;;)
    {

#line 182
        if(pc_0 < _S321)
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
        uint _S322 = base_3 + 7U;

#line 196
        float p5_0 = (as_type<float>((sceneExt_8[_S322])));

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
                    float3 p_18;



                    if(op_2 == 4U)
                    {
                        float3 p_19 = r_4[srcA_0].xyz * float3(p0_1) ;
                        if((abs(p3_0)) > 9.9999997473787516e-05f)
                        {

#line 218
                            p_18 = p_19 + (float3(sgValueNoise3_0(p_19 + float3(3.0999999046325684f, 7.4000000953674316f, -2.2000000476837158f)), sgValueNoise3_0(p_19 + float3(-5.6999998092651367f, 1.8999999761581421f, 6.3000001907348633f)), sgValueNoise3_0(p_19 + float3(8.1999998092651367f, -4.0999999046325684f, 2.7000000476837158f))) * float3(2.0f)  - float3(1.0f) ) * float3(p3_0) ;

#line 218
                        }
                        else
                        {

#line 218
                            p_18 = p_19;

#line 218
                        }

#line 227
                        float f_3 = sgFbm3_0(p_18, p1_1, p2_1);


                        r_4[dst_0] = float4(f_3, f_3, sgFbm3_0(p_18 + float3(11.300000190734863f, 5.6999998092651367f, -3.0999999046325684f), p1_1, p2_1), sgFbm3_0(p_18 + float3(-7.9000000953674316f, 13.100000381469727f, 4.6999998092651367f), p1_1, p2_1));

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
                                float3 p_20 = r_4[srcA_0].xyz * float3(p0_1) ;
                                if(aux_0 != 0U)
                                {

#line 240
                                    coordVal_0 = length(p_20) * 6.2831854820251465f;

#line 240
                                }
                                else
                                {

#line 240
                                    coordVal_0 = (p_20.x + p_20.y + p_20.z) * 3.1415927410125732f;

#line 240
                                }
                                if((abs(p1_1)) > 9.9999997473787516e-05f)
                                {

#line 241
                                    coordVal_1 = coordVal_0 + p1_1 * (sgFbm3_0(p_20 * float3(1.3999999761581421f) , p2_1, 0.55000001192092896f) * 2.0f - 1.0f);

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
                                    float3 p_21 = floor(r_4[srcA_0].xyz * float3(p0_1)  + float3(9.9999997473787516e-05f) );
                                    int parity_0 = (int(p_21.x) + int(p_21.y) + int(p_21.z)) & int(1);
                                    float3 cA_0 = float3(p1_1, p2_1, p3_0);

                                    float3 cB_0 = float3(float(aux_0 & 255U), float((aux_0 >> 8U) & 255U), float((aux_0 >> 16U) & 255U)) * float3(0.0039215688593685627f) ;
                                    if(parity_0 == int(0))
                                    {

#line 253
                                        p_18 = cA_0;

#line 253
                                    }
                                    else
                                    {

#line 253
                                        p_18 = cB_0;

#line 253
                                    }

#line 253
                                    r_4[dst_0] = float4(p_18, float(parity_0));

#line 246
                                }
                                else
                                {

#line 255
                                    if(op_2 == 8U)
                                    {



                                        float t_7 = saturate((r_4[srcA_0].x - p0_1) / max(p4_0 - p0_1, 9.9999997473787516e-06f));
                                        if(aux_0 != 0U)
                                        {

#line 261
                                            coordVal_0 = t_7 * t_7 * (3.0f - 2.0f * t_7);

#line 261
                                        }
                                        else
                                        {

#line 261
                                            coordVal_0 = t_7;

#line 261
                                        }

#line 266
                                        uint c1Bits_0 = sceneExt_8[_S322];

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
                                                        float4 _S323 = float4(1.0f) ;

#line 283
                                                        r_4[dst_0] = mix(a_2, _S323 - (_S323 - a_2) * (_S323 - b_2), float4(coordVal_0) );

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
                                                    float _S324 = max(p0_1, 1.0010000467300415f);
                                                    float cosI_1 = clamp(dot(*n_10, ctx_0->incoming_0), 0.0f, 1.0f);
                                                    float sin2T_0 = (1.0f - cosI_1 * cosI_1) / (_S324 * _S324);

                                                    if(sin2T_0 < 1.0f)
                                                    {
                                                        float cosT_0 = sqrt(max(0.0f, 1.0f - sin2T_0));
                                                        float _S325 = _S324 * cosI_1;

#line 314
                                                        float rParl_0 = (_S325 - cosT_0) / max(_S325 + cosT_0, 9.99999997475242708e-07f);
                                                        float _S326 = _S324 * cosT_0;

#line 315
                                                        float rPerp_0 = (cosI_1 - _S326) / max(cosI_1 + _S326, 9.99999997475242708e-07f);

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
                                                        uint _S327 = ctx_0->depth_3;


                                                        if((ctx_0->depth_3) == 0U)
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
                                                        bool _S328 = _S327 > 0U;

#line 324
                                                        bool _S329;

#line 324
                                                        if(_S328)
                                                        {

#line 324
                                                            _S329 = (ctx_0->cls_4) == 0U;

#line 324
                                                        }
                                                        else
                                                        {

#line 324
                                                            _S329 = false;

#line 324
                                                        }

#line 324
                                                        if(_S329)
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
                                                        bool _S330;
                                                        if(_S328)
                                                        {

#line 325
                                                            _S330 = (ctx_0->cls_4) == 1U;

#line 325
                                                        }
                                                        else
                                                        {

#line 325
                                                            _S330 = false;

#line 325
                                                        }

#line 325
                                                        float _S331;

#line 325
                                                        if(_S330)
                                                        {

#line 325
                                                            _S331 = 1.0f;

#line 325
                                                        }
                                                        else
                                                        {

#line 325
                                                            _S331 = 0.0f;

#line 325
                                                        }

#line 325
                                                        bool _S332;
                                                        if(_S328)
                                                        {

#line 326
                                                            _S332 = (ctx_0->cls_4) == 2U;

#line 326
                                                        }
                                                        else
                                                        {

#line 326
                                                            _S332 = false;

#line 326
                                                        }

#line 326
                                                        float _S333;

#line 326
                                                        if(_S332)
                                                        {

#line 326
                                                            _S333 = 1.0f;

#line 326
                                                        }
                                                        else
                                                        {

#line 326
                                                            _S333 = 0.0f;

#line 326
                                                        }

#line 322
                                                        r_4[dst_0] = float4(coordVal_0, coordVal_1, _S331, _S333);

#line 320
                                                    }
                                                    else
                                                    {

#line 329
                                                        if(op_2 == 13U)
                                                        {
                                                            float3 coord_0 = r_4[srcA_0].xyz * float3(p0_1) ;

                                                            float3 _S334 = float3(0.014999999664723873f, 0.0f, 0.0f);
                                                            float3 _S335 = float3(0.0f, 0.014999999664723873f, 0.0f);
                                                            float3 _S336 = float3(0.0f, 0.0f, 0.014999999664723873f);
                                                            float3 grad_0 = float3(sgFbm3_0(coord_0 + _S334, p1_1, 0.5f) - sgFbm3_0(coord_0 - _S334, p1_1, 0.5f), sgFbm3_0(coord_0 + _S335, p1_1, 0.5f) - sgFbm3_0(coord_0 - _S335, p1_1, 0.5f), sgFbm3_0(coord_0 + _S336, p1_1, 0.5f) - sgFbm3_0(coord_0 - _S336, p1_1, 0.5f)) / float3(0.029999999329447746f) ;


                                                            *n_10 = normalize(*n_10 - (grad_0 - *n_10 * float3(dot(grad_0, *n_10)) ) * float3(p2_1) );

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
uint emitMask_0(uint inst_2, KernelContext_0 thread* kernelContext_28)
{

#line 334
    return kernelContext_28->lights_0[kernelContext_28->params_0[int(5)] * 20U + 5888U + 2U * inst_2 + 1U];
}


#line 333
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_29)
{

#line 333
    return kernelContext_29->lights_0[kernelContext_29->params_0[int(5)] * 20U + 5888U + 2U * inst_3];
}


#line 919
float3 unpackOct16_0(uint packed_3)
{
    float x_3 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_1 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S337 = 1.0f - abs(x_3) - abs(y_1);

#line 923
    thread float3 n_11 = float3(x_3, y_1, _S337);
    if(_S337 < 0.0f)
    {

#line 924
        float _S338;

        if((n_11.x) >= 0.0f)
        {

#line 926
            _S338 = 1.0f;

#line 926
        }
        else
        {

#line 926
            _S338 = -1.0f;

#line 926
        }

#line 926
        float _S339;

#line 926
        if((n_11.y) >= 0.0f)
        {

#line 926
            _S339 = 1.0f;

#line 926
        }
        else
        {

#line 926
            _S339 = -1.0f;

#line 926
        }
        n_11.xy = (float2(1.0f)  - abs(n_11.yx)) * float2(_S338, _S339);

#line 924
    }

#line 929
    return normalize(n_11);
}


#line 1062
float lightTreePdf_0(uint triIdx_0, float3 p_22, float3 n_12, bool isTransmissive_2, KernelContext_0 thread* kernelContext_30)
{
    uint emitterCount_0 = kernelContext_30->params_0[int(23)];
    uint treeNodes_0 = kernelContext_30->params_0[int(111)];

#line 1065
    bool _S340;
    if(treeNodes_0 == 0U)
    {

#line 1066
        _S340 = true;

#line 1066
    }
    else
    {

#line 1066
        _S340 = triIdx_0 >= emitterCount_0;

#line 1066
    }

#line 1066
    if(_S340)
    {

#line 1067
        return 0.0f;
    }

#line 1068
    uint treeBase_2 = 2U * emitterCount_0;

    uint _S341 = (as_type<uint>((kernelContext_30->emitCdf_0[treeBase_2 + treeNodes_0 * 16U + triIdx_0])));

#line 1070
    uint node_1 = 0U;

#line 1070
    uint step_1 = 0U;

#line 1070
    float pdf_3 = 1.0f;

#line 1070
    uint trail_0 = _S341;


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
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_30->emitCdf_0[o_7 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 1078
            return pdf_3;
        }

#line 1079
        uint left_1 = (as_type<uint>((kernelContext_30->emitCdf_0[o_7 + 12U])));

#line 1079
        float _S342 = lightTreeImportance_0(treeBase_2, left_1, p_22, n_12, isTransmissive_2, kernelContext_30);

#line 1079
        float _S343 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_22, n_12, isTransmissive_2, kernelContext_30);



        float sum_3 = _S342 + _S343;
        if(sum_3 <= 0.0f)
        {

#line 1085
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_4 = pdf_3 * (_S343 / sum_3);

#line 1090
            node_1 = rightOrLeaf_1;

#line 1090
            pdf_3 = pdf_4;

#line 1088
        }
        else
        {

#line 1095
            float pdf_5 = pdf_3 * (_S342 / sum_3);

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
    float _S344 = clamp(cosThetaI_0, 0.0f, 1.0f);
    float sin2T_1 = (1.0f - _S344 * _S344) / (eta_1 * eta_1);
    if(sin2T_1 >= 1.0f)
    {

#line 118
        return 1.0f;
    }

#line 119
    float cosThetaT_0 = sqrt(max(0.0f, 1.0f - sin2T_1));
    float _S345 = eta_1 * _S344;

#line 120
    float rParl_1 = (_S345 - cosThetaT_0) / max(_S345 + cosThetaT_0, 1.00000001168609742e-07f);
    float _S346 = eta_1 * cosThetaT_0;

#line 121
    float rPerp_1 = (_S344 - _S346) / max(_S344 + _S346, 1.00000001168609742e-07f);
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
    float h_18;
    float coat_0;
};


#line 150
void hairLobeParams_0(const HairParams_0 thread* hp_0, float sinThetaO_1, float cosThetaO_1, array<float, int(4)> thread* v_16, float thread* s_6, float thread* gammaO_0, float thread* gammaT_0, array<float3, int(4)> thread* ap_0, array<float, int(4)> thread* apPdf_0)
{

#line 162
    float bm_0 = clamp(hp_0->betaM_0, 0.039999999105930328f, 1.0f);
    float bn_1 = clamp(hp_0->betaN_1, 0.039999999105930328f, 1.0f);
    float bm2_0 = bm_0 * bm_0;
    float _S347 = 0.72600001096725464f * bm_0 + 0.81199997663497925f * bm2_0 + 3.7000000476837158f * bm2_0 * bm_0;
    float _S348 = max(_S347 * _S347, 9.9999997473787516e-05f);
    (*v_16)[int(0)] = _S348;
    (*v_16)[int(1)] = 0.25f * _S348;
    float _S349 = 4.0f * _S348;

#line 169
    (*v_16)[int(2)] = _S349;
    (*v_16)[int(3)] = _S349;

    float bn2_1 = bn_1 * bn_1;
    float bn4_1 = bn2_1 * bn2_1;
    float bn8_0 = bn4_1 * bn4_1;

    *s_6 = max(0.62665706872940063f * (0.26499998569488525f * bn_1 + 1.1940000057220459f * bn2_1 + 5.3720002174377441f * (bn8_0 * bn8_0 * bn4_1 * bn2_1)), 0.0010000000474974513f);

    float _S350 = max(hp_0->ior_0, 1.0499999523162842f);
    float sinThetaT_0 = sinThetaO_1 / _S350;
    float cosThetaT_1 = sqrt(max(1.0f - sinThetaT_0 * sinThetaT_0, 9.99999997475242708e-07f));

#line 180
    float _S351 = hp_0->h_18;

    float sinGammaT_0 = clamp(hp_0->h_18 / max(sqrt(max(_S350 * _S350 - sinThetaO_1 * sinThetaO_1, 9.99999997475242708e-07f)) / max(cosThetaO_1, 9.9999997473787516e-05f), 9.9999997473787516e-05f), -0.99989998340606689f, 0.99989998340606689f);
    float cosGammaT_0 = sqrt(max(1.0f - sinGammaT_0 * sinGammaT_0, 9.99999997475242708e-07f));
    *gammaO_0 = asin(clamp(hp_0->h_18, -0.99989998340606689f, 0.99989998340606689f));
    *gammaT_0 = asin(sinGammaT_0);


    float f_4 = hairFresnel_0(cosThetaO_1 * sqrt(max(1.0f - _S351 * _S351, 9.99999997475242708e-07f)), _S350);

#line 188
    float _S352 = hp_0->coat_0;

#line 188
    float f_5;
    if((hp_0->coat_0) > 0.0f)
    {

#line 189
        f_5 = mix(f_4, min(f_4 * 1.6000000238418579f + 0.039999999105930328f, 0.94999998807907104f), _S352);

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
    float _S353 = 1.0f - f_5;

#line 194
    float3 _S354 = float3((_S353 * _S353))  * tAbs_0;

#line 194
    (*ap_0)[int(1)] = _S354;
    float3 _S355 = _S354 * tAbs_0 * float3(f_5) ;

#line 195
    (*ap_0)[int(2)] = _S355;
    (*ap_0)[int(3)] = _S355 * float3(f_5)  * tAbs_0 / max(float3(1.0f)  - float3(f_5)  * tAbs_0, float3(9.9999997473787516e-06f) );

#line 196
    int p_23 = int(0);

#line 196
    float sumL_0 = 0.0f;


    for(;;)
    {

#line 199
        if(p_23 < int(4))
        {
        }
        else
        {

#line 199
            break;
        }
        float l_1 = 0.2125999927520752f * (*ap_0)[p_23].x + 0.71520000696182251f * (*ap_0)[p_23].y + 0.072200000286102295f * (*ap_0)[p_23].z;
        (*apPdf_0)[p_23] = l_1;
        float sumL_1 = sumL_0 + l_1;

#line 199
        p_23 = p_23 + int(1);

#line 199
        sumL_0 = sumL_1;

#line 199
    }

#line 205
    bool _S356 = sumL_0 > 9.999999960041972e-13f;

#line 205
    if(_S356)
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
    p_23 = int(0);
    for(;;)
    {

#line 206
        if(p_23 < int(4))
        {
        }
        else
        {

#line 206
            break;
        }

#line 206
        int _S357 = p_23;
        if(_S356)
        {

#line 207
            sumL_0 = (*apPdf_0)[_S357] * f_5;

#line 207
        }
        else
        {

#line 207
            sumL_0 = 0.25f;

#line 207
        }

#line 207
        (*apPdf_0)[_S357] = sumL_0;

#line 206
        p_23 = p_23 + int(1);

#line 206
    }

    return;
}

void hairTiltThetaO_0(int p_24, float alphaRad_1, float sinThetaO_2, float cosThetaO_2, float thread* sinOp_0, float thread* cosOp_0)
{

#line 211
    float tilt_0;


    if(p_24 == int(0))
    {

#line 214
        tilt_0 = -2.0f * alphaRad_1;

#line 214
    }
    else
    {

#line 215
        if(p_24 == int(1))
        {

#line 215
            tilt_0 = alphaRad_1;

#line 215
        }
        else
        {

#line 216
            if(p_24 == int(2))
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


    float _S358 = clamp(sinThetaO_2 * cos(tilt_0) - cosThetaO_2 * sin(tilt_0), -0.99989998340606689f, 0.99989998340606689f);

#line 225
    *sinOp_0 = _S358;
    *cosOp_0 = sqrt(max(1.0f - _S358 * _S358, 9.99999997475242708e-07f));
    return;
}


#line 28
float hairBesselI0_0(float x_4)
{

#line 28
    int i_6 = int(0);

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
        if(i_6 < int(10))
        {
        }
        else
        {

#line 34
            break;
        }
        if(i_6 > int(1))
        {

#line 36
            ifact_0 = ifact_0 * float(i_6);

#line 36
        }

        float val_1 = val_0 + x2i_0 / (i4_0 * ifact_0 * ifact_0);
        float x2i_1 = x2i_0 * (x_4 * x_4);
        float i4_1 = i4_0 * 4.0f;

#line 34
        i_6 = i_6 + int(1);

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
float hairPhiDeflect_0(int p_25, float gammaO_1, float gammaT_1)
{
    float _S359 = float(p_25);

#line 102
    return 2.0f * _S359 * gammaT_1 - 2.0f * gammaO_1 + _S359 * 3.1415927410125732f;
}


#line 93
float hairWrapPhi_0(float phi_4)
{

#line 93
    float _S360 = phi_4;

    for(;;)
    {

#line 95
        if(_S360 > 3.1415927410125732f)
        {
        }
        else
        {

#line 95
            break;
        }

#line 95
        _S360 = _S360 - 6.2831854820251465f;

#line 95
    }
    for(;;)
    {

#line 96
        if(_S360 < -3.1415927410125732f)
        {
        }
        else
        {

#line 96
            break;
        }

#line 96
        _S360 = _S360 + 6.2831854820251465f;

#line 96
    }
    return _S360;
}


#line 68
float hairLogistic_0(float x_6, float s_7)
{

    float e_0 = exp(- abs(x_6) / s_7);
    float _S361 = 1.0f + e_0;
    return e_0 / max(s_7 * _S361 * _S361, 1.00000000317107685e-30f);
}

float hairLogisticCdf_0(float x_7, float s_8)
{
    return 1.0f / (1.0f + exp(- x_7 / s_8));
}

float hairTrimmedLogistic_0(float x_8, float s_9, float a_5, float b_5)
{
    return hairLogistic_0(x_8, s_9) / max(hairLogisticCdf_0(b_5, s_9) - hairLogisticCdf_0(a_5, s_9), 1.00000000317107685e-30f);
}


#line 105
float hairNp_0(float phi_5, int p_26, float s_10, float gammaO_2, float gammaT_2)
{
    if(p_26 >= int(3))
    {

#line 108
        return 0.15915493667125702f;
    }
    return hairTrimmedLogistic_0(hairWrapPhi_0(phi_5 - hairPhiDeflect_0(p_26, gammaO_2, gammaT_2)), s_10, -3.1415927410125732f, 3.1415927410125732f);
}


#line 231
float3 evalHairBsdf_0(const HairParams_0 thread* hp_1, float3 woF_0, float3 wiF_0, float thread* pdfOut_0)
{
    float sinThetaO_4 = clamp(woF_0.x, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaO_4 = sqrt(max(1.0f - sinThetaO_4 * sinThetaO_4, 9.99999997475242708e-07f));
    float sinThetaI_1 = clamp(wiF_0.x, -0.99989998340606689f, 0.99989998340606689f);
    float _S362 = sqrt(max(1.0f - sinThetaI_1 * sinThetaI_1, 9.99999997475242708e-07f));


    float _S363 = atan2(wiF_0.z, wiF_0.y) - atan2(woF_0.z, woF_0.y);

    thread array<float, int(4)> v_18;
    thread float s_11;

#line 242
    thread float gammaO_3;

#line 242
    thread float gammaT_3;
    thread array<float3, int(4)> ap_1;
    thread array<float, int(4)> apPdf_1;

#line 244
    hairLobeParams_0(hp_1, sinThetaO_4, cosThetaO_4, &v_18, &s_11, &gammaO_3, &gammaT_3, &ap_1, &apPdf_1);


    float3 _S364 = float3(0.0f) ;

#line 247
    int p_27 = int(0);

#line 247
    float3 fSum_0 = _S364;

#line 247
    float pSum_0 = 0.0f;

    for(;;)
    {

#line 249
        if(p_27 < int(4))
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
        hairTiltThetaO_0(p_27, hp_1->alphaRad_0, sinThetaO_4, cosThetaO_4, &sinOp_1, &cosOp_1);


        float contrib_0 = hairMp_0(_S362, cosOp_1, sinThetaI_1, sinOp_1, v_18[p_27]) * hairNp_0(_S363, p_27, s_11, gammaO_3, gammaT_3);
        float3 fSum_1 = fSum_0 + ap_1[p_27] * float3(contrib_0) ;
        float pSum_1 = pSum_0 + apPdf_1[p_27] * contrib_0;

#line 249
        p_27 = p_27 + int(1);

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
float hairSampleTrimmedLogistic_0(float u_7, float s_12, float a_6, float b_6)
{
    float _S365 = hairLogisticCdf_0(a_6, s_12);

    return clamp(- s_12 * log(max(1.0f / max(u_7 * (hairLogisticCdf_0(b_6, s_12) - _S365) + _S365, 1.00000001168609742e-07f) - 1.0f, 1.00000001168609742e-07f)), a_6, b_6);
}


#line 265
float3 sampleHairBsdf_0(const HairParams_0 thread* hp_2, float3 woF_1, float uLobe_0, float u1_2, float u2_2, float uPhi_0, float thread* pdfOut_1, float3 thread* weightOut_0, int thread* pSel_0)
{

#line 277
    float sinThetaO_5 = clamp(woF_1.x, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaO_5 = sqrt(max(1.0f - sinThetaO_5 * sinThetaO_5, 9.99999997475242708e-07f));
    float phiO_0 = atan2(woF_1.z, woF_1.y);

    thread array<float, int(4)> v_19;
    thread float s_13;

#line 282
    thread float gammaO_4;

#line 282
    thread float gammaT_4;
    thread array<float3, int(4)> ap_2;
    thread array<float, int(4)> apPdf_2;

#line 284
    hairLobeParams_0(hp_2, sinThetaO_5, cosThetaO_5, &v_19, &s_13, &gammaO_4, &gammaT_4, &ap_2, &apPdf_2);



    *pSel_0 = int(3);

#line 288
    int p_28 = int(0);

#line 288
    float acc_0 = 0.0f;

    for(;;)
    {

#line 290
        if(p_28 < int(3))
        {
        }
        else
        {

#line 290
            break;
        }
        float acc_1 = acc_0 + apPdf_2[p_28];
        if(uLobe_0 < acc_1)
        {
            *pSel_0 = p_28;
            break;
        }

#line 290
        p_28 = p_28 + int(1);

#line 290
        acc_0 = acc_1;

#line 290
    }

#line 290
    float _S366 = hp_2->alphaRad_0;

#line 301
    thread float sinOp_2;

#line 301
    thread float cosOp_2;
    hairTiltThetaO_0(*pSel_0, hp_2->alphaRad_0, sinThetaO_5, cosThetaO_5, &sinOp_2, &cosOp_2);

    float _S367 = max(u1_2, 9.9999997473787516e-06f);

    float cosTheta_2 = clamp(1.0f + v_19[*pSel_0] * log(_S367 + (1.0f - _S367) * exp(-2.0f / v_19[*pSel_0])), -1.0f, 1.0f);


    float sinThetaI_2 = clamp(- cosTheta_2 * sinOp_2 + sqrt(max(1.0f - cosTheta_2 * cosTheta_2, 0.0f)) * cos(6.2831854820251465f * u2_2) * cosOp_2, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaI_2 = sqrt(max(1.0f - sinThetaI_2 * sinThetaI_2, 9.99999997475242708e-07f));

#line 310
    float dPhi_0;



    if((*pSel_0) < int(3))
    {

#line 314
        dPhi_0 = hairPhiDeflect_0(*pSel_0, gammaO_4, gammaT_4) + hairSampleTrimmedLogistic_0(uPhi_0, s_13, -3.1415927410125732f, 3.1415927410125732f);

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


    float3 _S368 = float3(0.0f) ;

#line 322
    p_28 = int(0);

#line 322
    float3 fSum_2 = _S368;

#line 322
    float pSum_2 = 0.0f;

    for(;;)
    {

#line 324
        if(p_28 < int(4))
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
        hairTiltThetaO_0(p_28, _S366, sinThetaO_5, cosThetaO_5, &sOp_0, &cOp_0);


        float contrib_1 = hairMp_0(cosThetaI_2, cOp_0, sinThetaI_2, sOp_0, v_19[p_28]) * hairNp_0(dPhi_0, p_28, s_13, gammaO_4, gammaT_4);
        float3 fSum_3 = fSum_2 + ap_2[p_28] * float3(contrib_1) ;
        float pSum_3 = pSum_2 + apPdf_2[p_28] * contrib_1;

#line 324
        p_28 = p_28 + int(1);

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
        fSum_2 = _S368;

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
float albedoAt_0(uint i_7, KernelContext_0 thread* kernelContext_31)
{

#line 331
    return (as_type<float>((kernelContext_31->lights_0[kernelContext_31->params_0[int(5)] * 20U + i_7])));
}


#line 532
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_32)
{
    float x_9 = saturate(cosO_0) * 31.0f;
    float y_2 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S369 = min(uint(x_9), 30U);
    uint _S370 = min(uint(y_2), 30U);
    float fx_1 = x_9 - float(_S369);
    float fy_1 = y_2 - float(_S370);
    uint _S371 = _S370 * 32U + _S369;

#line 540
    float _S372 = albedoAt_0(_S371, kernelContext_32);

#line 540
    float _S373 = albedoAt_0(_S371 + 1U, kernelContext_32);

#line 540
    float a_7 = mix(_S372, _S373, fx_1);
    uint _S374 = (_S370 + 1U) * 32U + _S369;

#line 541
    float _S375 = albedoAt_0(_S374, kernelContext_32);

#line 541
    float _S376 = albedoAt_0(_S374 + 1U, kernelContext_32);
    return mix(a_7, mix(_S375, _S376, fx_1), fy_1);
}


#line 559
float dielectricAlbedo_0(float cosO_1, float rough_1, float ior_2, bool outside_0, KernelContext_0 thread* kernelContext_33)
{
    float x_10 = saturate(cosO_1) * 15.0f;
    float y_3 = saturate(rough_1) * 15.0f;
    float z_1 = clamp((ior_2 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S377 = min(uint(x_10), 14U);
    uint _S378 = min(uint(y_3), 14U);
    uint z0_2 = uint(z_1);
    float _S379 = x_10 - float(_S377);
    float _S380 = y_3 - float(_S378);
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
    uint _S381 = k_1 * 16U * 16U;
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

        uint _S382 = 1280U + (_S381 + ((z0_2 + k_1) * 16U + _S378) * 16U + _S377);

#line 575
        float _S383 = albedoAt_0(_S382, kernelContext_33);

#line 575
        float _S384 = albedoAt_0(_S382 + 1U, kernelContext_33);

#line 575
        float a_8 = mix(_S383, _S384, _S379);
        uint _S385 = _S382 + 16U;

#line 576
        float _S386 = albedoAt_0(_S385, kernelContext_33);

#line 576
        float _S387 = albedoAt_0(_S385 + 1U, kernelContext_33);
        c_8[k_1] = mix(a_8, mix(_S386, _S387, _S379), _S380);

#line 572
        k_1 = k_1 + 1U;

#line 572
    }

#line 579
    return mix(c_8[int(0)], c_8[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_6, KernelContext_0 thread* kernelContext_34)
{
    float x_11 = saturate(cosO_2) * 15.0f;
    float y_4 = saturate(r_6) * 15.0f;
    uint _S388 = min(uint(x_11), 14U);
    uint _S389 = min(uint(y_4), 14U);
    float fx_2 = x_11 - float(_S388);
    float fy_2 = y_4 - float(_S389);
    uint _S390 = 1024U + _S389 * 16U + _S388;

#line 591
    float _S391 = albedoAt_0(_S390, kernelContext_34);

#line 591
    float _S392 = albedoAt_0(_S390 + 1U, kernelContext_34);

#line 591
    float a_9 = mix(_S391, _S392, fx_2);
    uint _S393 = 1024U + (_S389 + 1U) * 16U + _S388;

#line 592
    float _S394 = albedoAt_0(_S393, kernelContext_34);

#line 592
    float _S395 = albedoAt_0(_S393 + 1U, kernelContext_34);
    return mix(a_9, mix(_S394, _S395, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S396 = rgb_0.x;

#line 58
    float _S397 = rgb_0.y;

#line 58
    float _S398 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S396 - 0.014611000195145607f * _S397 + 0.039239998906850815f * _S398, -0.17695799469947815f * _S396 + 1.2392250299453735f * _S397 - 0.0622670017182827f * _S398, 0.048197001218795776f * _S396 - 0.034299999475479126f * _S397 + 0.98610299825668335f * _S398), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S399 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S399;
    float _S400 = n1_1 * cos1_0;

#line 110
    float _S401 = n2_1 * _S399;

#line 110
    *rs_1 = (_S400 - _S401) / max(_S400 + _S401, 9.99999997475242708e-07f);
    float _S402 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S402 - n1_1 * *cos2_0) / max(_S402 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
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
    float _S403 = lam_3 - 442.0f;

#line 22
    float _S404;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S404 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S404 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_2 = _S403 * _S404;
    float _S405 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S404 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S404 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S405 * _S404;
    float _S406 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S404 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S404 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S406 * _S404;
    float x_12 = 0.3619999885559082f * exp(-0.5f * t1_2 * t1_2) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S407 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S404 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S404 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_3 = _S407 * _S404;
    float _S408 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S404 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S404 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_3 = _S408 * _S404;
    float y_5 = 0.82099997997283936f * exp(-0.5f * u1_3 * u1_3) + 0.28600001335144043f * exp(-0.5f * u2_3 * u2_3);

    float _S409 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S404 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S404 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S409 * _S404;
    float _S410 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S404 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S404 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S410 * _S404;

    return float3(x_12, y_5, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S411 = xyz_0.x;

#line 43
    float _S412 = xyz_0.y;

#line 43
    float _S413 = xyz_0.z;



    return float3(3.2404541969299316f * _S411 - 1.5371384620666504f * _S412 - 0.49853140115737915f * _S413, -0.96926599740982056f * _S411 + 1.8760107755661011f * _S412 + 0.041556000709533691f * _S413, 0.055643398314714432f * _S411 - 0.20402589440345764f * _S412 + 1.057225227355957f * _S413) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_3, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_3, float3 albedo_3)
{

#line 177
    float3 _S414 = float3(0.0f) ;

#line 177
    uint k_2 = 0U;

#line 177
    float3 acc_2 = _S414;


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
bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_7, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_35)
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
        float rem_0 = tMax_7 - walked_0;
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
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_6;
        (&q_6)->reset({ (r_8.Origin_0), (r_8.Direction_0), (r_8.TMin_0), (r_8.TMax_0) }, (kernelContext_35->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1396
            bool _S415 = ((&q_6)->next());

#line 1396
            if(_S415)
            {
            }
            else
            {

#line 1396
                break;
            }

#line 1396
        }
        uint _S416 = (_slang_committed_intersection_type_to_uint((&q_6)->get_committed_intersection_type()));

#line 1397
        if(_S416 != 1U)
        {

#line 1398
            return false;
        }

#line 1399
        float dt_0 = ((&q_6)->get_committed_distance());
        uint _S417 = ((&q_6)->get_committed_instance_id());

#line 1400
        if(_S417 == targetInst_0)
        {
            uint prim_2 = ((&q_6)->get_committed_primitive_id());

#line 1402
            float3 _S418 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_35);

            if((dot(rd_0, _S418)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S418;
                *exitPrim_0 = prim_2;
                float2 _S419 = ((&q_6)->get_committed_triangle_barycentric_coord());

#line 1409
                *exitBary_0 = _S419;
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
float3 transformNormal_0(uint base_4, float3 n_13, KernelContext_0 thread* kernelContext_36)
{

#line 226
    InstXform_0 _S420 = loadInstXform_0(base_4, kernelContext_36);

#line 226
    thread InstXform_0 _S421 = _S420;

#line 226
    NormalXform_0 _S422 = makeNormalXform_0(&_S421);

#line 226
    thread NormalXform_0 _S423 = _S422;

#line 226
    float3 _S424 = xformNormal_0(&_S423, n_13);

    return _S424;
}


#line 1420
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

#line 1430
    float3 _S425 = vertexNormal_0(i0_3, kernelContext_37);
    float3 _S426 = float3(b0_0)  * _S425;

#line 1431
    float3 _S427 = vertexNormal_0(i1_0, kernelContext_37);

#line 1431
    float3 _S428 = _S426 + float3(b1_1)  * _S427;

#line 1431
    float3 _S429 = vertexNormal_0(i2_0, kernelContext_37);

#line 1431
    float3 nsObj_0 = _S428 + float3(b2_1)  * _S429;

#line 1431
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1433
        float3 _S430 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_37);

        float3 ns_1 = normalize(_S430);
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
    uint mi_2 = kernelContext_37->instances_0[inst_4 + 2U] * 56U;
    uint texNm_0 = uint(kernelContext_37->materials_0[mi_2 + 13U]);

#line 1440
    bool _S431;
    if(texNm_0 > 0U)
    {

#line 1441
        _S431 = bumpWeight_0 > 0.0099999997764825821f;

#line 1441
    }
    else
    {

#line 1441
        _S431 = false;

#line 1441
    }

#line 1441
    if(_S431)
    {
        uint _S432 = inst_4 + 4U;

#line 1443
        float3 _S433 = vertexPos_0(i0_3, kernelContext_37);

#line 1443
        float3 _S434 = transformPoint_0(_S432, _S433, kernelContext_37);

#line 1443
        float3 _S435 = vertexPos_0(i1_0, kernelContext_37);

#line 1443
        float3 _S436 = transformPoint_0(_S432, _S435, kernelContext_37);

#line 1443
        float3 _S437 = vertexPos_0(i2_0, kernelContext_37);

#line 1443
        float3 _S438 = transformPoint_0(_S432, _S437, kernelContext_37);


        float3 e1_0 = _S436 - _S434;
        float3 e2_0 = _S438 - _S434;
        uint _S439 = 8U * i0_3;

#line 1448
        float2 uv0_2 = float2(kernelContext_37->uvs_0[_S439], kernelContext_37->uvs_0[_S439 + 1U]);
        uint _S440 = 8U * i1_0;
        uint _S441 = 8U * i2_0;
        float2 _S442 = float2(kernelContext_37->uvs_0[_S440], kernelContext_37->uvs_0[_S440 + 1U]) - uv0_2;

#line 1451
        float2 _S443 = float2(kernelContext_37->uvs_0[_S441], kernelContext_37->uvs_0[_S441 + 1U]) - uv0_2;

#line 1451
        float2 uv_2 = uv0_2 + float2(b1_1)  * _S442 + float2(b2_1)  * _S443;


        float _S444 = _S442.x;

#line 1454
        float _S445 = _S443.y;

#line 1454
        float _S446 = _S443.x;

#line 1454
        float _S447 = _S442.y;

#line 1454
        float det_0 = _S444 * _S445 - _S446 * _S447;

#line 1454
        float3 _S448 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S445)  - e2_0 * float3(_S447) ) / _S448;
        float3 dPdv_0 = (e2_0 * float3(_S444)  - e1_0 * float3(_S446) ) / _S448;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1458
            _S431 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1458
        }
        else
        {

#line 1458
            _S431 = false;

#line 1458
        }

#line 1458
        if(_S431)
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
            float3 _S449 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_37);

            float3 nt_0 = _S449 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_37->materials_0[mi_2 + 14U] * bumpWeight_0;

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



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_4, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_38)
{

#line 1489
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S450 = float3(1.0f) ;

#line 1492
    *rwThr_0 = _S450;
    float3 a_10 = clamp(albedo_4, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1493
    float3 _S451 = float3(1.0f) ;

    float3 sssAlpha_0 = _S451 - exp(a_10 * (float3(-5.094059944152832f)  + a_10 * (float3(2.6118800640106201f)  - a_10 * float3(4.3180499076843262f) )));


    float3 _S452 = float3(9.9999997473787516e-05f) ;
    float3 _S453 = _S451 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S450 - sssAlpha_0), _S452)), float3(0.18000000715255737f) , _S450), _S452);


    float _S454 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S455 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S456 = - ngIn_0;

#line 1506
    thread float3 tIn_0;

#line 1506
    thread float3 bIn_0;
    basis_0(_S456, &tIn_0, &bIn_0);
    float _S457 = Rng_next_0(rng_2);

#line 1508
    float _S458 = Rng_next_0(rng_2);

#line 1508
    float3 dLoc_0 = cosineLocal_0(_S457, _S458);

#line 1508
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S456);

#line 1508
    uint step_2 = 0U;

#line 1508
    float3 pos_1 = _S455;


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
        float3 _S459 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S459.x + _S459.y + _S459.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1516
            return false;
        }

#line 1517
        float3 cpdf_0 = _S459 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S460 = cpdf_0.x;

#line 1519
        uint ch_0;

#line 1519
        if(uc_0 < _S460)
        {

#line 1519
            ch_0 = 0U;

#line 1519
        }
        else
        {

#line 1519
            if(uc_0 < (_S460 + cpdf_0.y))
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

        float _S461 = Rng_next_0(rng_2);

#line 1521
        float tStep_0 = - log(max(1.0f - _S461, 9.99999997475242708e-07f)) / _S453[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1526
        bool _S462 = traceSameInstanceExit_0(targetInst_1, pos_1, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_38);
        if(_S462)
        {
            float3 tr_7 = exp(- _S453 * float3(tHit_1) );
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
            float3 _S463 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S454, kernelContext_38);
            *nExitShade_0 = _S463;
            return true;
        }

#line 1537
        float3 _S464 = float3(tStep_0) ;


        float3 pos_2 = pos_1 + rd_1 * _S464;
        float3 tr_8 = exp(- _S453 * _S464);
        float pdfScat_0 = dot(cpdf_0, _S453 * tr_8);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1544
            return false;
        }

#line 1545
        *rwThr_0 = *rwThr_0 * (_S453 * sssAlpha_0 * tr_8 / float3(pdfScat_0) );


        float _S465 = Rng_next_0(rng_2);

#line 1548
        float cosT_1 = 1.0f - 2.0f * _S465;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
        float _S466 = Rng_next_0(rng_2);

#line 1550
        float phi_7 = 6.2831854820251465f * _S466;
        float3 _S467 = float3(sinT_0 * cos(phi_7), sinT_0 * sin(phi_7), cosT_1);


        if(step_2 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S468 = Rng_next_0(rng_2);

#line 1557
            if(_S468 > pr_0)
            {

#line 1558
                return false;
            }

#line 1559
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1554
        }

#line 1511
        uint _S469 = step_2 + 1U;

#line 1511
        rd_1 = _S467;

#line 1511
        step_2 = _S469;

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
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_39)
{
    uint w_10 = kernelContext_39->params_0[int(0)];
    uint _S470 = pixel_5 / w_10;

#line 165
    uint _S471 = _S470 * 32U / kernelContext_39->params_0[int(1)];

#line 165
    uint _S472 = _S471 * 32U;

#line 165
    uint _S473 = pixel_5 % w_10;

#line 165
    uint _S474 = _S473 * 32U / w_10;

#line 165
    uint tile_0 = _S472 + _S474;
    return ((kernelContext_39->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1578
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1578
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1848
void restirGbuffer_0(uint pixel_6, float3 p_29, float3 n_14, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_40)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_40->params_0[int(6)] & 1U);
    *(kernelContext_40->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_40->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_40->restir_0+(co_1 + 8U)) = p_29.x;
    *(kernelContext_40->restir_0+(co_1 + 9U)) = p_29.y;
    *(kernelContext_40->restir_0+(co_1 + 10U)) = p_29.z;
    *(kernelContext_40->restir_0+(co_1 + 11U)) = n_14.x;
    *(kernelContext_40->restir_0+(co_1 + 12U)) = n_14.y;
    *(kernelContext_40->restir_0+(co_1 + 13U)) = n_14.z;
    *(kernelContext_40->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_40->restir_0+(co_1 + 15U)) = pHitT_0;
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
    float _S475 = Rng_next_0(rng_3);

#line 1609
    float angle_0 = _S475 * 6.2831854820251465f;
    float _S476 = Rng_next_0(rng_3);

#line 1610
    float rad_1 = sqrt(_S476) * float(spRadius_0);
    *dx_1 = int(round(cos(angle_0) * rad_1));
    *dy_1 = int(round(sin(angle_0) * rad_1));

#line 1612
    bool _S477;
    if((*dx_1) != int(0))
    {

#line 1613
        _S477 = true;

#line 1613
    }
    else
    {

#line 1613
        _S477 = (*dy_1) != int(0);

#line 1613
    }

#line 1613
    return _S477;
}


#line 1581
bool restirCompatible_0(uint ro_1, float3 p_30, float3 n_15, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_41)
{
    if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1584
        return false;
    }
    if((dot(float3(*(kernelContext_41->restir_0+(ro_1 + 11U)), *(kernelContext_41->restir_0+(ro_1 + 12U)), *(kernelContext_41->restir_0+(ro_1 + 13U))), n_15)) < 0.89999997615814209f)
    {

#line 1587
        return false;
    }

#line 1588
    if((abs(*(kernelContext_41->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1589
        return false;
    }

#line 1590
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_41->restir_0+(ro_1 + 15U));

#line 1592
        bool _S478;

        if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1594
            _S478 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1594
        }
        else
        {

#line 1594
            _S478 = false;

#line 1594
        }

#line 1593
        return _S478;
    }


    return (length(float3(*(kernelContext_41->restir_0+(ro_1 + 8U)), *(kernelContext_41->restir_0+(ro_1 + 9U)), *(kernelContext_41->restir_0+(ro_1 + 10U))) - p_30)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 260
float DAniso_0(float3 h_19, float ax_0, float ay_0)
{
    float hx_0 = h_19.x / ax_0;
    float hy_0 = h_19.y / ay_0;
    float _S479 = h_19.z;

#line 264
    float d_10 = hx_0 * hx_0 + hy_0 * hy_0 + _S479 * _S479;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_10 * d_10);
}


#line 247
float G1Aniso_0(float3 v_20, float ax_1, float ay_1)
{
    float _S480 = max(abs(v_20.z), 9.9999997473787516e-06f);
    float _S481 = v_20.x;

#line 250
    float _S482 = v_20.y;

#line 250
    return 2.0f * _S480 / (_S480 + sqrt(ax_1 * ax_1 * _S481 * _S481 + ay_1 * ay_1 * _S482 * _S482 + _S480 * _S480));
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
float3 multiscatterFactor_0(const Surface_0 thread* s_14, float cosO_3, KernelContext_0 thread* kernelContext_42)
{
    if(kernelContext_42->params_0[int(29)] == 0U)
    {

#line 552
        return float3(1.0f) ;
    }

#line 552
    float3 _S483 = s_14->albedo_5;

#line 552
    float _S484 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_14->alphaX_0 * s_14->alphaX_0 + s_14->alphaY_0 * s_14->alphaY_0)), kernelContext_42);

    return float3(1.0f)  + _S483 * float3((1.0f / max(_S484, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_15, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_43)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S485 = max(dot(woL_0, hh_0), 0.0f);

#line 611
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 614
        core_0 = DAniso_0(hh_0, s_15->alphaX_0, s_15->alphaY_0) * G1Aniso_0(woL_0, s_15->alphaX_0, s_15->alphaY_0) * G1Aniso_0(wiL_0, s_15->alphaX_0, s_15->alphaY_0) / (4.0f * woL_0.z);

#line 614
    }
    else
    {

#line 615
        float _S486 = woL_0.z;

#line 615
        core_0 = D_0(hh_0.z, s_15->alpha_5) * G1_0(_S486, s_15->alpha_5) * G1_0(wiL_0.z, s_15->alpha_5) / (4.0f * _S486);

#line 614
    }

#line 614
    float t_8;

    if(transmissionCompiled_0)
    {

#line 616
        t_8 = s_15->transmission_1;

#line 616
    }
    else
    {

#line 616
        t_8 = 0.0f;

#line 616
    }

#line 616
    float3 _S487 = s_15->albedo_5;
    float3 fMetal_0 = schlick_0(s_15->albedo_5, _S485);

#line 617
    float _S488 = s_15->ior_3;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S485, s_15->ior_3)) ;

#line 618
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 619
        fDielTrans_0 = float3(fresnelDielectric_0(_S485, s_15->eta_3)) ;

#line 619
    }
    else
    {

#line 619
        fDielTrans_0 = fDielOpaque_0;

#line 619
    }

#line 619
    bool _S489;
    if(layeredBsdfCompiled_0)
    {

#line 620
        _S489 = (s_15->iridescence_0) > 0.0f;

#line 620
    }
    else
    {

#line 620
        _S489 = false;

#line 620
    }

#line 620
    float3 fMetal_1;

#line 620
    float3 fDielOpaque_1;

#line 620
    if(_S489)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S485, s_15->iridescenceIor_0, s_15->iridescenceThickness_0, _S488, s_15->metallic_4, _S487);
        float3 _S490 = float3(s_15->iridescence_0) ;
        float3 _S491 = mix(fDielOpaque_0, fIrid_0, _S490);
        float3 _S492 = mix(fDielTrans_0, fIrid_0, _S490);

#line 625
        fMetal_1 = mix(fMetal_0, fIrid_0, _S490);

#line 625
        fDielTrans_0 = _S492;

#line 625
        fDielOpaque_1 = _S491;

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
    float _S493 = s_15->metallic_4;
    float3 _S494 = float3(s_15->metallic_4)  * fMetal_1;

#line 628
    float _S495 = woL_0.z;

#line 628
    float3 _S496 = multiscatterFactor_0(s_15, _S495, kernelContext_43);
    float _S497 = 1.0f - _S493;

#line 629
    float _S498 = 1.0f - t_8;

#line 628
    (&l_2)->specular_1 = _S494 * _S496 * float3(core_0)  + float3(_S497)  * (float3(t_8)  * fDielTrans_0 * float3(s_15->tComp_0)  + float3(_S498)  * fDielOpaque_1) * float3(core_0) ;

    float _S499 = wiL_0.z;

#line 630
    (&l_2)->diffuse_0 = float3((_S497 * _S498 * (1.0f - s_15->fSelEval_0)))  * _S487 * float3((_S499 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 632
        _S489 = (s_15->sheenP_0) > 0.0f;

#line 632
    }
    else
    {

#line 632
        _S489 = false;

#line 632
    }

#line 632
    if(_S489)
    {

#line 632
        float3 _S500 = float3((1.0f - s_15->sheenP_0)) ;

        (&l_2)->specular_1 = _S500 * (&l_2)->specular_1 + s_15->sheenColor_0 * float3(sheenCore_0(_S495, _S499, hh_0.z, s_15->sheenAlpha_0)) ;
        (&l_2)->diffuse_0 = (&l_2)->diffuse_0 * _S500;

#line 632
    }

#line 637
    if(layeredBsdfCompiled_0)
    {

#line 637
        _S489 = (s_15->coat_1) > 0.0f;

#line 637
    }
    else
    {

#line 637
        _S489 = false;

#line 637
    }

#line 637
    if(_S489)
    {

#line 637
        float3 _S501 = float3((1.0f - s_15->coatAtten_0)) ;



        (&l_2)->specular_1 = _S501 * (&l_2)->specular_1 + float3((s_15->coat_1 * fresnelDielectric_0(_S485, 1.5f) * (D_0(hh_0.z, s_15->coatAlpha_0) * G1_0(_S495, s_15->coatAlpha_0) * G1_0(_S499, s_15->coatAlpha_0) / (4.0f * _S495)))) ;
        (&l_2)->diffuse_0 = (&l_2)->diffuse_0 * _S501;

#line 637
    }

#line 644
    return l_2;
}


#line 680
float3 evalReflective_0(const Surface_0 thread* s_16, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_44)
{

#line 680
    Lobes_0 _S502 = evalLobes_0(s_16, woL_1, wiL_1, kernelContext_44);


    return _S502.specular_1 + _S502.diffuse_0;
}


#line 1867
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_31, float3 n_16, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_45)
{
    uint w_11 = kernelContext_45->params_0[int(0)];
    uint _S503 = kernelContext_45->params_0[int(6)] & 1U;
    float _S504 = float(max(kernelContext_45->params_0[int(38)], 1U));



    float3 _S505 = float3(0.0f) ;

#line 1875
    bool hasHistory_0;



    if(kernelContext_45->params_0[int(6)] > 0U)
    {

#line 1879
        hasHistory_0 = true;

#line 1879
    }
    else
    {

#line 1879
        hasHistory_0 = kernelContext_45->params_0[int(99)] != 0U;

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

        if(kernelContext_45->params_0[int(6)] == 0U)
        {

#line 1882
            crossFrame_0 = kernelContext_45->params_0[int(99)] != 0U;

#line 1882
        }
        else
        {

#line 1882
            crossFrame_0 = false;

#line 1882
        }
        uint _S506 = pixel_7 % w_11;

#line 1883
        int nx_4 = int(_S506);
        uint _S507 = pixel_7 / w_11;

#line 1884
        int ny_2 = int(_S507);

#line 1884
        uint _S508;

        if(crossFrame_0)
        {

#line 1886
            _S508 = 0U;

#line 1886
        }
        else
        {

#line 1886
            _S508 = kernelContext_45->params_0[int(85)];

#line 1886
        }
        int _S509 = int(kernelContext_45->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1890
        pSel_1 = 0.0f;

#line 1890
        cSel_0 = _S505;

#line 1890
        xSel_0 = _S505;

#line 1890
        nSel_0 = _S505;

#line 1890
        lSel_0 = _S505;

#line 1890
        k_3 = 0U;

#line 1890
        mTotal_0 = 0.0f;

#line 1890
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1891
            if(k_3 < (1U + _S508))
            {
            }
            else
            {

#line 1891
                break;
            }

#line 1891
            bool _S510;

#line 1891
            bool _S511;

#line 1891
            int ny_3;

#line 1891
            int nx_5;



            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1897
                thread int dy_2;
                bool _S512 = sampleDiskOffset_0(_S509, &nrng_0, &dx_2, &dy_2);

#line 1898
                if(!_S512)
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
                    _S510 = true;

#line 1902
                }
                else
                {

#line 1902
                    _S510 = nx_6 >= int(w_11);

#line 1902
                }

#line 1902
                if(_S510)
                {

#line 1902
                    _S511 = true;

#line 1902
                }
                else
                {

#line 1902
                    _S511 = ny_4 >= int(kernelContext_45->params_0[int(1)]);

#line 1902
                }

#line 1902
                if(_S511)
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
            uint ro_2 = restirBase_0(uint(ny_3) * w_11 + uint(nx_5), _S503 ^ 1U);

#line 1905
            float _S513 = surf_0->alpha_5;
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
            bool _S514 = restirCompatible_0(ro_2, p_31, n_16, pHitT_2, _S513, objMat_2, hasHistory_0, kernelContext_45);

#line 1906
            if(!_S514)
            {

#line 1907
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1908
            float _S515 = min(*(kernelContext_45->restir_0+(ro_2 + 26U)), _S504);
            if(_S515 <= 0.0f)
            {

#line 1910
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1911
            float mTotal_1 = mTotal_0 + _S515;
            if((as_type<uint>((*(kernelContext_45->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1912
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1914
            float3 pq_0 = float3(*(kernelContext_45->restir_0+(ro_2 + 8U)), *(kernelContext_45->restir_0+(ro_2 + 9U)), *(kernelContext_45->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_45->restir_0+(ro_2 + 16U)), *(kernelContext_45->restir_0+(ro_2 + 17U)), *(kernelContext_45->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_45->restir_0+(ro_2 + 19U)), *(kernelContext_45->restir_0+(ro_2 + 20U)), *(kernelContext_45->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_45->restir_0+(ro_2 + 22U)), *(kernelContext_45->restir_0+(ro_2 + 23U)), *(kernelContext_45->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_31;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_3 = dot(n_16, wi_1);
            float cosR_0 = abs(dot(n2_2, wi_1));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_3 <= 0.0f)
            {

#line 1925
                _S510 = true;

#line 1925
            }
            else
            {

#line 1925
                _S510 = dR_0 < 0.0010000000474974513f;

#line 1925
            }

#line 1925
            if(_S510)
            {

#line 1925
                _S511 = true;

#line 1925
            }
            else
            {

#line 1925
                _S511 = dQ_0 < 0.0010000000474974513f;

#line 1925
            }

#line 1925
            bool _S516;

#line 1925
            if(_S511)
            {

#line 1925
                _S516 = true;

#line 1925
            }
            else
            {

#line 1925
                _S516 = cosR_0 < 0.05000000074505806f;

#line 1925
            }

#line 1925
            bool _S517;

#line 1925
            if(_S516)
            {

#line 1925
                _S517 = true;

#line 1925
            }
            else
            {

#line 1925
                _S517 = cosQ_0 < 0.05000000074505806f;

#line 1925
            }

#line 1925
            if(_S517)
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
            bool _S518;
            if(jac_0 > 5.0f)
            {

#line 1928
                _S518 = true;

#line 1928
            }
            else
            {

#line 1928
                _S518 = jac_0 < 0.20000000298023224f;

#line 1928
            }

#line 1928
            if(_S518)
            {

#line 1928
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1891
            float3 _S519 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_3), kernelContext_45);

#line 1930
            float3 c_10 = _S519 * l2_1;
            float phat_0 = lum_0(c_10);

#line 1931
            bool _S520;
            if(phat_0 <= 0.0f)
            {

#line 1932
                _S520 = true;

#line 1932
            }
            else
            {

#line 1932
                _S520 = !isfinite(phat_0);

#line 1932
            }

#line 1932
            bool _S521;

#line 1932
            if(_S520)
            {

#line 1932
                _S521 = true;

#line 1932
            }
            else
            {

#line 1932
                bool _S522 = occluded_0(p_31, wi_1, dR_0 * 0.99900001287460327f, kernelContext_45);

#line 1932
                _S521 = _S522;

#line 1932
            }

#line 1932
            if(_S521)
            {

#line 1932
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1934
            float wgt_0 = phat_0 * *(kernelContext_45->restir_0+(ro_2 + 25U)) * _S515 * jac_0;

#line 1934
            bool _S523;
            if(!isfinite(wgt_0))
            {

#line 1935
                _S523 = true;

#line 1935
            }
            else
            {

#line 1935
                _S523 = wgt_0 <= 0.0f;

#line 1935
            }

#line 1935
            if(_S523)
            {

#line 1935
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1937
            float wsum_1 = wsum_0 + wgt_0;
            float _S524 = Rng_next_0(rng_4);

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
            if((_S524 * wsum_1) < wgt_0)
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
        cSel_0 = _S505;

#line 1880
        xSel_0 = _S505;

#line 1880
        nSel_0 = _S505;

#line 1880
        lSel_0 = _S505;

#line 1880
        wsum_0 = 0.0f;

#line 1880
        mTotal_0 = 0.0f;

#line 1880
    }

#line 1948
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_45->restir_0+so_0) = wsum_0;
    *(kernelContext_45->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_45->restir_0+(so_0 + 2U)) = pSel_1;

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
        *(kernelContext_45->restir_0+(so_0 + 3U + k_3)) = cSel_0[k_3];
        *(kernelContext_45->restir_0+(so_0 + 6U + k_3)) = xSel_0[k_3];
        *(kernelContext_45->restir_0+(so_0 + 9U + k_3)) = nSel_0[k_3];
        *(kernelContext_45->restir_0+(so_0 + 12U + k_3)) = lSel_0[k_3];

#line 1952
        k_3 = k_3 + 1U;

#line 1952
    }

#line 1959
    *(kernelContext_45->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 99 "shaders/include/guiding.slang"
bool guideLookup_0(uint device* grid_1, uint readHalf_0, float3 p_32, float invCellSize_1, uint thread* cellBase_1, float thread* totalW_0)
{

    thread uint tag_2;
    uint cell_1 = guideCellHash_0(int3(floor(p_32 * float3(invCellSize_1) )), &tag_2);
    *cellBase_1 = readHalf_0 * 1245184U + cell_1 * 76U;
    *totalW_0 = 0.0f;
    if((*(grid_1+(*cellBase_1 + 73U))) != tag_2)
    {

#line 107
        return false;
    }

#line 108
    float _S525 = (as_type<float>((*(grid_1+(*cellBase_1 + 72U)))));

#line 108
    *totalW_0 = _S525;
    return _S525 > 0.0f;
}


#line 649 "shaders/include/pt_core.slang"
float3 evalTransmissive_0(const Surface_0 thread* s_17, float3 woL_3, float3 wiL_2)
{

#line 649
    bool _S526;

    if(!transmissionCompiled_0)
    {

#line 651
        _S526 = true;

#line 651
    }
    else
    {

#line 651
        _S526 = (s_17->transmission_1) <= 0.0f;

#line 651
    }

#line 651
    if(_S526)
    {

#line 651
        _S526 = true;

#line 651
    }
    else
    {

#line 651
        _S526 = (s_17->metallic_4) >= 1.0f;

#line 651
    }

#line 651
    if(_S526)
    {

#line 651
        _S526 = true;

#line 651
    }
    else
    {

#line 651
        _S526 = (s_17->alpha_5) < 0.0020000000949949026f;

#line 651
    }

#line 651
    if(_S526)
    {

#line 651
        _S526 = true;

#line 651
    }
    else
    {

#line 651
        _S526 = (wiL_2.z) >= 0.0f;

#line 651
    }

#line 651
    if(_S526)
    {

#line 652
        return float3(0.0f) ;
    }

#line 652
    float _S527 = s_17->eta_3;
    if((abs(s_17->eta_3 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 654
        return float3(0.0f) ;
    }

#line 655
    float3 ht_0 = - (woL_3 + float3(_S527)  * wiL_2);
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
        _S526 = true;

#line 664
    }
    else
    {

#line 664
        _S526 = lh_0 >= 0.0f;

#line 664
    }

#line 664
    if(_S526)
    {

#line 665
        return float3(0.0f) ;
    }

#line 666
    float denom_0 = vh_0 + _S527 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 669
        return float3(0.0f) ;
    }

#line 670
    float F_0 = fresnelDielectric_0(vh_0, _S527);

#line 670
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 672
        dg_1 = DAniso_0(ht_2, s_17->alphaX_0, s_17->alphaY_0) * G1Aniso_0(woL_3, s_17->alphaX_0, s_17->alphaY_0) * G1Aniso_0(wiL_2, s_17->alphaX_0, s_17->alphaY_0);

#line 672
    }
    else
    {

#line 672
        dg_1 = D_0(ht_2.z, s_17->alpha_5) * G1_0(woL_3.z, s_17->alpha_5) * G1_0(abs(wiL_2.z), s_17->alpha_5);

#line 672
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S528 = (1.0f - s_17->metallic_4) * s_17->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 676
        dg_1 = (1.0f - s_17->sheenP_0) * (1.0f - s_17->coatAtten_0);

#line 676
    }
    else
    {

#line 676
        dg_1 = 1.0f;

#line 676
    }
    return s_17->albedo_5 * float3((_S528 * dg_1 * s_17->tComp_0 * btdfCos_0)) ;
}


#line 742
float reflectivePdf_0(const Surface_0 thread* s_18, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S529 = max(dot(woL_4, hh_1), 0.0f);

#line 745
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 747
        spec_0 = G1Aniso_0(woL_4, s_18->alphaX_0, s_18->alphaY_0) * DAniso_0(hh_1, s_18->alphaX_0, s_18->alphaY_0) / (4.0f * woL_4.z);

#line 747
    }
    else
    {

#line 748
        float _S530 = woL_4.z;

#line 748
        spec_0 = G1_0(_S530, s_18->alpha_5) * D_0(hh_1.z, s_18->alpha_5) / (4.0f * _S530);

#line 747
    }

#line 747
    float t_9;

    if(transmissionCompiled_0)
    {

#line 749
        t_9 = s_18->transmission_1;

#line 749
    }
    else
    {

#line 749
        t_9 = 0.0f;

#line 749
    }

#line 749
    float _S531 = s_18->metallic_4;
    float _S532 = 1.0f - s_18->metallic_4;

#line 750
    float q_7;

#line 750
    if(transmissionCompiled_0)
    {

#line 750
        q_7 = fresnelDielectric_0(_S529, s_18->eta_3);

#line 750
    }
    else
    {

#line 750
        q_7 = 0.0f;

#line 750
    }

#line 750
    float _S533 = 1.0f - t_9;
    float _S534 = wiL_3.z;
    float q_8 = (_S531 + _S532 * (t_9 * q_7 + _S533 * s_18->fSel_0)) * spec_0 + _S532 * _S533 * (1.0f - s_18->fSel_0) * _S534 / 3.1415927410125732f;

#line 752
    bool _S535;
    if(layeredBsdfCompiled_0)
    {

#line 753
        _S535 = (s_18->sheenP_0) > 0.0f;

#line 753
    }
    else
    {

#line 753
        _S535 = false;

#line 753
    }

#line 753
    if(_S535)
    {

#line 753
        q_7 = (1.0f - s_18->sheenP_0) * q_8 + s_18->sheenP_0 * _S534 / 3.1415927410125732f;

#line 753
    }
    else
    {

#line 753
        q_7 = q_8;

#line 753
    }

    if(layeredBsdfCompiled_0)
    {

#line 755
        _S535 = (s_18->coat_1) > 0.0f;

#line 755
    }
    else
    {

#line 755
        _S535 = false;

#line 755
    }

#line 755
    if(_S535)
    {
        float _S536 = woL_4.z;

#line 757
        q_7 = (1.0f - s_18->coatP_0) * q_7 + s_18->coatP_0 * (G1_0(_S536, s_18->coatAlpha_0) * D_0(hh_1.z, s_18->coatAlpha_0) / (4.0f * _S536));

#line 755
    }

#line 760
    return q_7;
}


#line 113 "shaders/include/guiding.slang"
float guidePdf_0(uint device* grid_2, uint cellBase_2, float totalW_1, float3 wi_2)
{


    return (as_type<float>((*(grid_2+(cellBase_2 + guideDirBin_0(wi_2)))))) / max(totalW_1, 9.999999960041972e-13f) * 5.0929579734802246f;
}


#line 707 "shaders/include/pt_core.slang"
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_4, uint cls_5, float3 c_11, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_46)
{
    if(depth_4 > 0U)
    {

#line 709
        float3 _S537 = clampIndirect_0(depth_4, c_11, kernelContext_46);


        this_3->total_0 = this_3->total_0 + _S537;
        if(lightingCompiled_0)
        {

#line 714
            Parts_file_0(this_3, depth_4, cls_5, _S537);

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
void addSlot_0(uint pixel_8, uint slot_0, float3 u_10, float3 s_19, float3 wi_3, float lit_0, float r_9, KernelContext_0 thread* kernelContext_47)
{

#line 386
    bool _S538;

    if(any(isnan(u_10)))
    {

#line 388
        _S538 = true;

#line 388
    }
    else
    {

#line 388
        _S538 = any(isinf(u_10));

#line 388
    }

#line 388
    if(_S538)
    {

#line 388
        _S538 = true;

#line 388
    }
    else
    {

#line 388
        _S538 = any(isnan(s_19));

#line 388
    }

#line 388
    if(_S538)
    {

#line 388
        _S538 = true;

#line 388
    }
    else
    {

#line 388
        _S538 = any(isinf(s_19));

#line 388
    }

#line 388
    if(_S538)
    {

#line 389
        return;
    }

#line 390
    uint o_8 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_12 = lum_0(u_10);
    float wd_0 = w_12 + lum_0(s_19);
    float device* _S539 = kernelContext_47->lighting_0+o_8;

#line 393
    *_S539 = *_S539 + u_10.x;
    float device* _S540 = kernelContext_47->lighting_0+(o_8 + 1U);

#line 394
    *_S540 = *_S540 + u_10.y;
    float device* _S541 = kernelContext_47->lighting_0+(o_8 + 2U);

#line 395
    *_S541 = *_S541 + u_10.z;
    float device* _S542 = kernelContext_47->lighting_0+(o_8 + 3U);

#line 396
    *_S542 = *_S542 + w_12;
    float device* _S543 = kernelContext_47->lighting_0+(o_8 + 4U);

#line 397
    *_S543 = *_S543 + w_12 * r_9;
    float device* _S544 = kernelContext_47->lighting_0+(o_8 + 5U);

#line 398
    *_S544 = *_S544 + s_19.x;
    float device* _S545 = kernelContext_47->lighting_0+(o_8 + 6U);

#line 399
    *_S545 = *_S545 + s_19.y;
    float device* _S546 = kernelContext_47->lighting_0+(o_8 + 7U);

#line 400
    *_S546 = *_S546 + s_19.z;
    float device* _S547 = kernelContext_47->lighting_0+(o_8 + 8U);

#line 401
    *_S547 = *_S547 + wd_0 * wi_3.x;
    float device* _S548 = kernelContext_47->lighting_0+(o_8 + 9U);

#line 402
    *_S548 = *_S548 + wd_0 * wi_3.y;
    float device* _S549 = kernelContext_47->lighting_0+(o_8 + 10U);

#line 403
    *_S549 = *_S549 + wd_0 * wi_3.z;
    float device* _S550 = kernelContext_47->lighting_0+(o_8 + 11U);

#line 404
    *_S550 = *_S550 + wd_0 * lit_0;
    return;
}


#line 1619
bool restirLight_0(uint e_1, uint recv_0, float3 x_13, float3 p_33, float3 n_17, float3 thread* wi_4, float thread* dist_1, float thread* cosi_1, float3 thread* g_2, float thread* plsa_0, KernelContext_0 thread* kernelContext_48)
{
    uint o_9 = e_1 * 16U;
    float3 a_11 = float3(kernelContext_48->emitters_0[o_9], kernelContext_48->emitters_0[o_9 + 1U], kernelContext_48->emitters_0[o_9 + 2U]);
    float3 b_7 = float3(kernelContext_48->emitters_0[o_9 + 3U], kernelContext_48->emitters_0[o_9 + 4U], kernelContext_48->emitters_0[o_9 + 5U]);
    float3 c_12 = float3(kernelContext_48->emitters_0[o_9 + 6U], kernelContext_48->emitters_0[o_9 + 7U], kernelContext_48->emitters_0[o_9 + 8U]);
    float3 toL_0 = x_13 - p_33;
    float d2_0 = dot(toL_0, toL_0);
    float _S551 = sqrt(d2_0);

#line 1627
    *dist_1 = _S551;
    float3 _S552 = toL_0 / float3(max(_S551, 9.99999997475242708e-07f)) ;

#line 1628
    *wi_4 = _S552;
    float cosl_0 = abs(dot(normalize(cross(b_7 - a_11, c_12 - a_11)), _S552));
    *cosi_1 = dot(n_17, _S552);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_48->emitters_0[o_9 + 15U]);
    *g_2 = float3(kernelContext_48->emitters_0[o_9 + 9U], kernelContext_48->emitters_0[o_9 + 10U], kernelContext_48->emitters_0[o_9 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_48->emitters_0[o_9 + 13U] * d2_0 / (max(kernelContext_48->emitters_0[o_9 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1635
    bool _S553;

    if((*cosi_1) > 0.0f)
    {

#line 1637
        _S553 = cosl_0 > 9.9999997473787516e-06f;

#line 1637
    }
    else
    {

#line 1637
        _S553 = false;

#line 1637
    }

#line 1637
    if(_S553)
    {

#line 1637
        _S553 = sp_0 > 0.0f;

#line 1637
    }
    else
    {

#line 1637
        _S553 = false;

#line 1637
    }

#line 1637
    if(_S553)
    {

#line 1637
        _S553 = d2_0 > 9.999999960041972e-13f;

#line 1637
    }
    else
    {

#line 1637
        _S553 = false;

#line 1637
    }

#line 1637
    if(_S553)
    {

#line 1637
        _S553 = ((as_type<uint>((kernelContext_48->emitters_0[o_9 + 14U]))) & recv_0) != 0U;

#line 1637
    }
    else
    {

#line 1637
        _S553 = false;

#line 1637
    }

#line 1637
    return _S553;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1641
    float _S554 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S555 = plsa_1 * plsa_1;

#line 1644
    return _S555 / max(_S555 + _S554 * _S554, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_34, float3 n_18, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_49)
{

#line 1661
    uint selE_0;

#line 1661
    float q_9;

#line 1661
    float phat_1;

#line 1661
    float selPhat_0;

#line 1661
    float3 selX_0;

#line 1661
    bool hasHistory_1;

    uint w_13 = kernelContext_49->params_0[int(0)];
    uint cur_0 = kernelContext_49->params_0[int(6)] & 1U;
    uint _S556 = kernelContext_49->params_0[int(23)];
    float _S557 = float(max(kernelContext_49->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_49->params_0[int(37)], 1U));



    float3 _S558 = float3(0.0f) ;

#line 1671
    uint selE_1 = 0U;

#line 1671
    float selPhat_1 = 0.0f;

#line 1671
    float3 selX_1 = _S558;

#line 1671
    uint k_4 = 0U;

#line 1671
    float mTotal_2 = 0.0f;

#line 1671
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1673
        if(k_4 < (max(kernelContext_49->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_49->emitCdf_0, 0U, _S556, ue_0);
        uint o_10 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_15 = float3(kernelContext_49->emitters_0[o_10], kernelContext_49->emitters_0[o_10 + 1U], kernelContext_49->emitters_0[o_10 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_49->emitters_0[o_10 + 3U], kernelContext_49->emitters_0[o_10 + 4U], kernelContext_49->emitters_0[o_10 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_49->emitters_0[o_10 + 6U], kernelContext_49->emitters_0[o_10 + 7U], kernelContext_49->emitters_0[o_10 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_49->emitters_0[o_10 + 12U];
        if(area_0 > 0.0f)
        {

#line 1686
            q_9 = kernelContext_49->emitters_0[o_10 + 13U] / area_0;

#line 1686
        }
        else
        {

#line 1686
            q_9 = 0.0f;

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

        if(q_9 > 0.0f)
        {

#line 1690
            bool _S559 = restirLight_0(lo_0, recv_1, x_15, p_34, n_18, &wi_5, &dist_2, &cosi_2, &g_3, &plsa_2, kernelContext_49);

#line 1690
            hasHistory_1 = _S559;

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
            float3 _S560 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_49);
            float _S561 = lum_0(_S560 * g_3);

#line 1693
            float _S562 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1693
            phat_1 = _S561 * _S562;

#line 1690
        }
        else
        {

#line 1690
            phat_1 = 0.0f;

#line 1690
        }

#line 1695
        float wgt_1 = phat_1 / max(q_9, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S563 = Rng_next_0(rng_5);

#line 1700
            if((_S563 * wsum_3) < wgt_1)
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
    if(kernelContext_49->params_0[int(6)] > 0U)
    {

#line 1709
        hasHistory_1 = true;

#line 1709
    }
    else
    {

#line 1709
        hasHistory_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1709
    }

#line 1709
    uint k_5;

#line 1709
    bool crossFrame_1;

#line 1709
    bool _S564;

#line 1709
    bool _S565;

#line 1709
    bool _S566;

#line 1709
    int ny_5;

#line 1709
    int nx_7;
    if(hasHistory_1)
    {
        if(kernelContext_49->params_0[int(6)] == 0U)
        {

#line 1712
            crossFrame_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1712
        }
        else
        {

#line 1712
            crossFrame_1 = false;

#line 1712
        }
        uint _S567 = pixel_9 % w_13;

#line 1713
        int nx_8 = int(_S567);
        uint _S568 = pixel_9 / w_13;

#line 1714
        int ny_6 = int(_S568);



        if(crossFrame_1)
        {

#line 1718
            k_4 = 0U;

#line 1718
        }
        else
        {

#line 1718
            k_4 = kernelContext_49->params_0[int(85)];

#line 1718
        }
        int _S569 = int(kernelContext_49->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_49->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_49->params_0[int(43)] * 1759714724U)));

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
                bool _S570 = sampleDiskOffset_0(_S569, &nrng_1, &dx_3, &dy_3);

#line 1731
                if(!_S570)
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
                    _S564 = true;

#line 1735
                }
                else
                {

#line 1735
                    _S564 = ny_7 < int(0);

#line 1735
                }

#line 1735
                if(_S564)
                {

#line 1735
                    _S565 = true;

#line 1735
                }
                else
                {

#line 1735
                    _S565 = nx_9 >= int(w_13);

#line 1735
                }

#line 1735
                if(_S565)
                {

#line 1735
                    _S566 = true;

#line 1735
                }
                else
                {

#line 1735
                    _S566 = ny_7 >= int(kernelContext_49->params_0[int(1)]);

#line 1735
                }

#line 1735
                if(_S566)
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
            float _S571 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1739
                _S564 = k_5 == 0U;

#line 1739
            }
            else
            {

#line 1739
                _S564 = false;

#line 1739
            }

#line 1739
            bool _S572 = restirCompatible_0(ro_3, p_34, n_18, pHitT_3, _S571, objMat_3, _S564, kernelContext_49);

#line 1739
            if(!_S572)
            {

#line 1740
                k_5 = k_5 + 1U;

#line 1724
                continue;
            }

#line 1741
            float _S573 = min(*(kernelContext_49->restir_0+(ro_3 + 5U)), _S557);
            if(_S573 <= 0.0f)
            {

#line 1743
                k_5 = k_5 + 1U;

#line 1724
                continue;
            }

#line 1744
            uint ei_0 = (as_type<uint>((*(kernelContext_49->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S573;
            if(ei_0 == 0U)
            {

#line 1746
                mTotal_2 = mTotal_4;
                k_5 = k_5 + 1U;

#line 1724
                continue;
            }

#line 1748
            float3 xc_0 = float3(*(kernelContext_49->restir_0+(ro_3 + 1U)), *(kernelContext_49->restir_0+(ro_3 + 2U)), *(kernelContext_49->restir_0+(ro_3 + 3U)));
            thread float3 wi_6;

#line 1749
            thread float3 g_4;
            thread float dist_3;

#line 1750
            thread float cosi_3;

#line 1750
            thread float plsa_3;

#line 1750
            bool _S574 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_34, n_18, &wi_6, &dist_3, &cosi_3, &g_4, &plsa_3, kernelContext_49);

            if(_S574)
            {
                float3 wiL_6 = float3(dot(wi_6, T_1), dot(wi_6, B_1), cosi_3);

#line 1754
                float3 _S575 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_49);
                float _S576 = lum_0(_S575 * g_4);

#line 1755
                float _S577 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1755
                q_9 = _S576 * _S577;

#line 1752
            }
            else
            {

#line 1752
                q_9 = 0.0f;

#line 1752
            }

#line 1757
            float wgt_2 = q_9 * *(kernelContext_49->restir_0+(ro_3 + 4U)) * _S573;
            if(wgt_2 > 0.0f)
            {

#line 1758
                _S565 = isfinite(wgt_2);

#line 1758
            }
            else
            {

#line 1758
                _S565 = false;

#line 1758
            }

#line 1758
            if(_S565)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S578 = Rng_next_0(rng_5);

#line 1761
                if((_S578 * wsum_4) < wgt_2)
                {

#line 1761
                    selE_0 = ei_0;

#line 1761
                    phat_1 = q_9;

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


        uint _S579 = selE_1 - 1U;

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
        bool _S580 = restirLight_0(_S579, recv_1, selX_1, p_34, n_18, &wi_7, &dist_4, &cosi_4, &g_5, &plsa_4, kernelContext_49);

#line 1779
        bool _S581 = occluded_0(p_34, wi_7, dist_4 * 0.99900001287460327f, kernelContext_49);

        (&r_10)->occ_0 = _S581;
        if(!_S581)
        {

#line 1788
            if(hasHistory_1)
            {
                if(kernelContext_49->params_0[int(6)] == 0U)
                {

#line 1790
                    crossFrame_1 = kernelContext_49->params_0[int(99)] != 0U;

#line 1790
                }
                else
                {

#line 1790
                    crossFrame_1 = false;

#line 1790
                }
                uint _S582 = pixel_9 % w_13;

#line 1791
                int nx_10 = int(_S582);
                uint _S583 = pixel_9 / w_13;

#line 1792
                int ny_8 = int(_S583);
                if(crossFrame_1)
                {

#line 1793
                    k_4 = 0U;

#line 1793
                }
                else
                {

#line 1793
                    k_4 = kernelContext_49->params_0[int(85)];

#line 1793
                }
                int _S584 = int(kernelContext_49->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_49->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_49->params_0[int(43)] * 1759714724U)));

#line 1796
                k_5 = 0U;

#line 1796
                q_9 = mInit_0;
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
                        bool _S585 = sampleDiskOffset_0(_S584, &nrng_2, &dx_4, &dy_4);

#line 1804
                        if(!_S585)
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
                            _S564 = true;

#line 1808
                        }
                        else
                        {

#line 1808
                            _S564 = nx_11 >= int(w_13);

#line 1808
                        }

#line 1808
                        if(_S564)
                        {

#line 1808
                            _S565 = true;

#line 1808
                        }
                        else
                        {

#line 1808
                            _S565 = ny_9 >= int(kernelContext_49->params_0[int(1)]);

#line 1808
                        }

#line 1808
                        if(_S565)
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
                    float _S586 = surf_2->alpha_5;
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
                    bool _S587 = restirCompatible_0(ro_4, p_34, n_18, pHitT_3, _S586, objMat_3, hasHistory_1, kernelContext_49);

#line 1812
                    if(!_S587)
                    {

#line 1813
                        k_5 = k_5 + 1U;

#line 1797
                        continue;
                    }

#line 1814
                    float _S588 = min(*(kernelContext_49->restir_0+(ro_4 + 5U)), _S557);
                    if(_S588 <= 0.0f)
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
                        _S564 = k_5 == 0U;

#line 1817
                    }
                    else
                    {

#line 1817
                        _S564 = false;

#line 1817
                    }

#line 1817
                    if(_S564)
                    {

#line 1817
                        selX_0 = p_34;

#line 1817
                    }
                    else
                    {

#line 1817
                        selX_0 = float3(*(kernelContext_49->restir_0+(ro_4 + 8U)), *(kernelContext_49->restir_0+(ro_4 + 9U)), *(kernelContext_49->restir_0+(ro_4 + 10U)));

#line 1817
                    }
                    if(crossFrame_1)
                    {

#line 1818
                        _S565 = k_5 == 0U;

#line 1818
                    }
                    else
                    {

#line 1818
                        _S565 = false;

#line 1818
                    }

#line 1818
                    float3 qn_0;

#line 1818
                    if(_S565)
                    {

#line 1818
                        qn_0 = n_18;

#line 1818
                    }
                    else
                    {

#line 1818
                        qn_0 = float3(*(kernelContext_49->restir_0+(ro_4 + 11U)), *(kernelContext_49->restir_0+(ro_4 + 12U)), *(kernelContext_49->restir_0+(ro_4 + 13U)));

#line 1818
                    }
                    if((length(selX_0 - p_34)) < 9.9999997473787516e-05f)
                    {

#line 1819
                        q_9 = q_9 + _S588;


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
                    bool _S589 = restirLight_0(_S579, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_49);

                    if(_S589)
                    {

#line 1827
                        bool _S590 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_49);

#line 1827
                        _S566 = !_S590;

#line 1827
                    }
                    else
                    {

#line 1827
                        _S566 = false;

#line 1827
                    }

#line 1826
                    if(_S566)
                    {

#line 1826
                        phat_1 = q_9 + _S588;

#line 1826
                    }
                    else
                    {

#line 1826
                        phat_1 = q_9;

#line 1826
                    }

#line 1826
                    q_9 = phat_1;

#line 1797
                    k_5 = k_5 + 1U;

#line 1797
                }

#line 1788
            }
            else
            {

#line 1788
                q_9 = mInit_0;

#line 1788
            }

#line 1833
            float wOut_0 = wsum_2 / max(q_9 * selPhat_1, 1.00000000317107685e-30f);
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
    *(kernelContext_49->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_49->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_49->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_49->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S591 = kernelContext_49->restir_0+(co_2 + 4U);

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
    *_S591 = selPhat_1;
    *(kernelContext_49->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_10;
}


#line 159
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_50)
{

#line 159
    float _S592 = pf_0(45U, kernelContext_50);

#line 159
    float _S593 = pf_0(46U, kernelContext_50);

#line 159
    float _S594 = pf_0(47U, kernelContext_50);

#line 159
    float _S595 = pf_0(48U, kernelContext_50);

#line 159
    return float4(_S592, _S593, _S594, _S595);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_35, KernelContext_0 thread* kernelContext_51)
{

#line 53
    float4 _S596 = nrcBounds_0(kernelContext_51);

#line 53
    return saturate((p_35 - _S596.xyz) * float3(_S596.w) );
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

    float3 s_20 = u_11 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_6 = floor(s_20);
    float3 t_10 = s_20 - f_6;
    uint _S597 = k_6 & 1U;

#line 47
    uint _S598 = (k_6 >> 1U) & 1U;

#line 47
    uint _S599 = (k_6 >> 2U) & 1U;
    uint3 c_14 = uint3(f_6) + uint3(_S597, _S598, _S599);

#line 48
    float _S600;
    if(_S597 != 0U)
    {

#line 49
        _S600 = t_10.x;

#line 49
    }
    else
    {

#line 49
        _S600 = 1.0f - t_10.x;

#line 49
    }

#line 49
    float _S601;

#line 49
    if(_S598 != 0U)
    {

#line 49
        _S601 = t_10.y;

#line 49
    }
    else
    {

#line 49
        _S601 = 1.0f - t_10.y;

#line 49
    }

#line 49
    float _S602 = _S600 * _S601;

#line 49
    if(_S599 != 0U)
    {

#line 49
        _S600 = t_10.z;

#line 49
    }
    else
    {

#line 49
        _S600 = 1.0f - t_10.z;

#line 49
    }

#line 49
    *w_14 = _S602 * _S600;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_14, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_16)
{

#line 55
    float _S603;

#line 55
    if(x_16 > 20.0f)
    {

#line 55
        _S603 = x_16;

#line 55
    }
    else
    {

#line 55
        _S603 = log(1.0f + exp(x_16));

#line 55
    }

#line 55
    return _S603;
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
NrcAct_0 nrcForward_0(float3 p_36, float3 n_19, KernelContext_0 thread* kernelContext_52)
{

#line 57
    uint k_7;

#line 57
    float f0_1;

    thread NrcAct_0 a_12;

#line 59
    float3 _S604 = nrcUnit_0(p_36, kernelContext_52);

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
            nrcCorner_0(_S604, l_4, k_7, &slot_2, &w_15);
            float f0_2 = f0_1 + w_15 * *(kernelContext_52->restir_0+slot_2);
            float f1_1 = f1_0 + w_15 * *(kernelContext_52->restir_0+(slot_2 + 1U));

#line 64
            k_7 = k_7 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S605 = 2U * l_4;

#line 72
        (&a_12)->x_17[_S605] = f0_1;
        (&a_12)->x_17[_S605 + 1U] = f1_0;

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
        (&a_12)->x_17[16U + k_7] = n_19[k_7];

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
        float device* _S606 = kernelContext_52->restir_0+(524896U + j_5);

#line 79
        k_7 = 0U;

#line 79
        f0_1 = *_S606;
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
            float s_21 = f0_1 + *(kernelContext_52->restir_0+(524288U + j_5 * 19U + k_7)) * (&a_12)->x_17[k_7];

#line 80
            k_7 = k_7 + 1U;

#line 80
            f0_1 = s_21;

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
        float device* _S607 = kernelContext_52->restir_0+(525952U + j_5);

#line 86
        k_7 = 0U;

#line 86
        f0_1 = *_S607;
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
            float s_22 = f0_1 + *(kernelContext_52->restir_0+(524928U + j_5 * 32U + k_7)) * (&a_12)->a1_1[k_7];

#line 87
            k_7 = k_7 + 1U;

#line 87
            f0_1 = s_22;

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
        float device* _S608 = kernelContext_52->restir_0+(526080U + o_11);

#line 93
        k_7 = 0U;

#line 93
        f0_1 = *_S608;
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
            float s_23 = f0_1 + *(kernelContext_52->restir_0+(525984U + o_11 * 32U + k_7)) * (&a_12)->a2_1[k_7];

#line 94
            k_7 = k_7 + 1U;

#line 94
            f0_1 = s_23;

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

float3 nrcQuery_0(float3 p_37, float3 n_20, KernelContext_0 thread* kernelContext_53)
{

#line 102
    NrcAct_0 _S609 = nrcForward_0(p_37, n_20, kernelContext_53);

#line 102
    return _S609.y_6;
}


#line 297 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_5, float u2_5)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S610 = vh_1.x;

#line 300
    float _S611 = vh_1.y;

#line 300
    float lensq_0 = _S610 * _S610 + _S611 * _S611;

#line 300
    float3 t1_3;
    if(lensq_0 > 0.0f)
    {

#line 301
        t1_3 = float3(- _S611, _S610, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_24 = 0.5f * (1.0f + vh_1.z);
    float _S612 = 1.0f - a_13 * a_13;

#line 308
    float b_8 = (1.0f - s_24) * sqrt(_S612) + s_24 * (r_11 * sin(phi_8));
    float3 nh_0 = float3(a_13)  * t1_3 + float3(b_8)  * cross(vh_1, t1_3) + float3(sqrt(max(0.0f, _S612 - b_8 * b_8)))  * vh_1;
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
    float _S613;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S613 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S613 = 1.0f;

#line 22
    }

#line 22
    float _S614 = r_12 * r_12;

#line 22
    float z_2 = _S613 * (1.0f - _S614);
    float rad_2 = r_12 * sqrt(max(2.0f - _S614, 0.0f));
    if(u_12 < 0.0f)
    {

#line 24
        _S613 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S613 = 1.0f;

#line 24
    }

#line 24
    float x_18 = _S613 * abs(cos(phi_9)) * rad_2;
    if(v_21 < 0.0f)
    {

#line 25
        _S613 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S613 = 1.0f;

#line 25
    }
    return normalize(float3(x_18, _S613 * abs(sin(phi_9)) * rad_2, z_2));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_7, float u2_7, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S615;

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
        float _S616 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S616)
        {

#line 131
            _S615 = true;

#line 131
        }
        else
        {

#line 131
            _S615 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S615)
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
        accY_0 = _S616;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_7 * rowW_0;



    uint _S617 = cellBase_3 + ry_0 * 8U;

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
        float bw_0 = (as_type<float>((*(grid_3+(_S617 + x_19)))));
        float _S618 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S618)
        {

#line 149
            _S615 = true;

#line 149
        }
        else
        {

#line 149
            _S615 = x_19 == 7U;

#line 149
        }

#line 149
        if(_S615)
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
        accX_0 = _S618;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1102 "shaders/include/pt_core.slang"
struct ShadowRay_0
{
    bool valid_1;
    float3 org_9;
    float tmax_2;
    float3 dir_11;
    float3 contrib_2;
};


#line 1975
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_5, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, uint device* sceneExt_9, KernelContext_0 thread* kernelContext_54)
{

#line 1975
    bool _S619;

#line 1975
    uint k_8;

#line 1983
    shadowOut_0->valid_1 = false;
    float3 _S620 = float3(0.0f) ;

#line 1984
    shadowOut_0->org_9 = _S620;
    shadowOut_0->tmax_2 = 0.0f;
    shadowOut_0->dir_11 = _S620;
    shadowOut_0->contrib_2 = _S620;

#line 1987
    float _S621 = pf_0(20U, kernelContext_54);

#line 1987
    float _S622 = pf_0(21U, kernelContext_54);

#line 1987
    float _S623 = pf_0(22U, kernelContext_54);
    float3 _S624 = float3(_S621, _S622, _S623);

#line 1988
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1989
        alive_0 = kernelContext_54->params_0[int(28)] != 0U;

#line 1989
    }
    else
    {

#line 1989
        alive_0 = false;

#line 1989
    }
    uint _S625 = kernelContext_54->params_0[int(5)];
    uint emitterCount_1 = kernelContext_54->params_0[int(23)];
    bool hasEnv_0 = kernelContext_54->params_0[int(24)] > 0U;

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
    (&rng_6)->state_0 = st_2->rng_0;

#line 1996
    float3 org_10 = st_2->org_0;

#line 1996
    float3 dir_12 = st_2->dir_0;

#line 1996
    uint cls_6 = st_2->cls_0;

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
            _S619 = kernelContext_54->params_0[int(116)] > 0U;

#line 2006
        }
        else
        {

#line 2006
            _S619 = false;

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
        if(_S619)
        {
            uint volCount_2 = kernelContext_54->params_0[int(116)];
            uint volBase_3 = kernelContext_54->params_0[int(117)];
            if(hq_0->hit_0)
            {

#line 2010
                b1_2 = hq_0->t_0;

#line 2010
            }
            else
            {

#line 2010
                b1_2 = 1.00000001504746622e+30f;

#line 2010
            }
            VolumeScatter_0 vol_0 = volumeSampleAll_0(sceneExt_9, volCount_2, volBase_3, org_10, dir_12, b1_2, &(&rng_6)->state_0);

#line 2011
            float3 _S626 = float3(0.0f) ;
            if(any((vol_0.emitted_1) > _S626))
            {

#line 2012
                float3 _S627 = clampIndirect_0(depth_5, thr_1 * vol_0.emitted_1, kernelContext_54);

#line 2012
                Parts_add_0(&st_2->parts_0, depth_5, cls_6, _S627, kernelContext_54);



                if(alive_0)
                {

#line 2016
                    addLightGroup_0(pixel_10, 0U, _S627, kernelContext_54);

#line 2016
                }

#line 2012
            }

#line 2019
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

#line 2030
                    float _S628 = lightTreeImportance_0(treeBase_3, 0U, pVol_0, nDummy_0, true, kernelContext_54);

#line 2030
                    envPickP_0 = _S628;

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
                        if(k_8 < _S625)
                        {
                        }
                        else
                        {

#line 2034
                            break;
                        }
                        uint o_12 = k_8 * 20U;
                        if(kernelContext_54->lights_0[o_12] != 1U)
                        {

#line 2038
                            k_8 = k_8 + 1U;

#line 2034
                            continue;
                        }

#line 2034
                        b2_2 = b2_2 + lum_0(float3((as_type<float>((kernelContext_54->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_12 + 4U])))) );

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
                    float _S629 = pf_0(112U, kernelContext_54);

#line 2043
                    aniso_0 = max(_S629, 9.9999997473787516e-05f);

#line 2043
                }
                else
                {

#line 2043
                    aniso_0 = 0.0f;

#line 2043
                }
                float wSum_0 = envPickP_0 + b2_2 + aniso_0;



                bool _S630 = wSum_0 > 0.0f;

#line 2048
                if(_S630)
                {
                    float pTree_0 = envPickP_0 / wSum_0;
                    float pDistant_0 = b2_2 / wSum_0;
                    float pEnvCat_0 = aniso_0 / wSum_0;
                    bool _S631 = envPickP_0 > 0.0f;

#line 2053
                    if(_S631)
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
                    bool _S632 = b2_2 > 0.0f;

#line 2053
                    if(_S632)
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
                    uint _S633 = once_0 + k_8;

#line 2053
                    bool _S634 = aniso_0 > 0.0f;

#line 2053
                    if(_S634)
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
                    uint nActive_0 = _S633 + once_0;
                    if(nActive_0 > 1U)
                    {

                        float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                        if(_S631)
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
                        if(_S632)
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
                        if(_S634)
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

                if(_S630)
                {
                    float chooseCat_0 = Rng_next_0(&rng_6);

#line 2076
                    if(chooseCat_0 < anisoRot_0)
                    {
                        thread uint taggedId_1 = 0U;
                        thread float leafPdf_0 = 0.0f;
                        float _S635 = Rng_next_0(&rng_6);

#line 2080
                        bool _S636 = lightTreeSample_0(treeBase_3, pVol_0, nDummy_0, true, _S635, &taggedId_1, &leafPdf_0, kernelContext_54);

#line 2080
                        if(_S636)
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
                                float3 col_0 = float3((as_type<float>((kernelContext_54->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_13 + 4U])))) ;

                                float3 toL_1 = float3((as_type<float>((kernelContext_54->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 7U])))) - pVol_0;
                                float _S637 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_5 = sqrt(_S637);
                                float3 wi_8 = toL_1 / float3(dist_5) ;

                                if(kernelContext_54->lights_0[o_13] == 2U)
                                {

                                    float ang_0 = saturate(dot(- wi_8, float3((as_type<float>((kernelContext_54->lights_0[o_13 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_13 + 10U]))))) * (as_type<float>((kernelContext_54->lights_0[o_13 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_13 + 12U]))));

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
                                float _S638 = iesFactor_0(kernelContext_54->lights_0[o_13 + 15U], - wi_8, kernelContext_54);

#line 2100
                                float atten_0 = texSheenRoughMul_0 * _S638;
                                bool _S639 = atten_0 > 0.0f;

#line 2101
                                if(_S639)
                                {


                                    float _S640 = dist_5 * 0.99900001287460327f;

#line 2105
                                    envCol_0 = thr_2 * col_0 * float3((atten_0 * evalHG_0(dot(dir_12, wi_8), vol_0.anisotropy_1) / (_S637 * selPdf_0))) ;

#line 2105
                                    ns_2 = wi_8;

#line 2105
                                    texTransMul_0 = _S640;

#line 2101
                                }
                                else
                                {

#line 2101
                                    envCol_0 = _S620;

#line 2101
                                    ns_2 = _S620;

#line 2101
                                    texTransMul_0 = 0.0f;

#line 2101
                                }

#line 2101
                                alive_0 = _S639;

#line 2101
                                texSheenRoughMul_0 = texTransMul_0;

#line 2083
                            }
                            else
                            {

#line 2112
                                uint e_3 = taggedId_1 * 16U;
                                float3 a_14 = float3(kernelContext_54->emitters_0[e_3], kernelContext_54->emitters_0[e_3 + 1U], kernelContext_54->emitters_0[e_3 + 2U]);
                                float3 b_9 = float3(kernelContext_54->emitters_0[e_3 + 3U], kernelContext_54->emitters_0[e_3 + 4U], kernelContext_54->emitters_0[e_3 + 5U]);
                                float3 c_15 = float3(kernelContext_54->emitters_0[e_3 + 6U], kernelContext_54->emitters_0[e_3 + 7U], kernelContext_54->emitters_0[e_3 + 8U]);
                                float _S641 = Rng_next_0(&rng_6);

#line 2116
                                float su_1 = sqrt(_S641);
                                float sv_0 = Rng_next_0(&rng_6);


                                float3 toL_2 = a_14 * float3((1.0f - su_1))  + b_9 * float3((su_1 * (1.0f - sv_0)))  + c_15 * float3((su_1 * sv_0))  - pVol_0;
                                float d2_1 = dot(toL_2, toL_2);
                                float dist_6 = sqrt(max(d2_1, 9.999999960041972e-13f));
                                float3 wi_9 = toL_2 / float3(dist_6) ;
                                float cosl_1 = abs(dot(normalize(cross(b_9 - a_14, c_15 - a_14)), - wi_9));
                                float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_54->emitters_0[e_3 + 15U]);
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

                                    float pl_1 = selPdf_0 * d2_1 / (max(kernelContext_54->emitters_0[e_3 + 12U], 9.999999960041972e-13f) * cosl_1);
                                    float phase_0 = evalHG_0(dot(dir_12, wi_9), vol_0.anisotropy_1);
                                    float _S642 = pl_1 * pl_1;


                                    float _S643 = dist_6 * 0.99900001287460327f;

#line 2134
                                    envCol_0 = thr_2 * (float3(kernelContext_54->emitters_0[e_3 + 9U], kernelContext_54->emitters_0[e_3 + 10U], kernelContext_54->emitters_0[e_3 + 11U]) * float3(sp_1) ) * float3((phase_0 * (_S642 / max(_S642 + phase_0 * phase_0, 1.00000000317107685e-30f)) / max(pl_1, 1.00000000317107685e-30f))) ;

#line 2134
                                    ns_2 = wi_9;

#line 2134
                                    texSheenRoughMul_0 = _S643;

#line 2126
                                }
                                else
                                {

#line 2126
                                    envCol_0 = _S620;

#line 2126
                                    ns_2 = _S620;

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
                            envCol_0 = _S620;

#line 2080
                            ns_2 = _S620;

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
                            float _S644 = Rng_next_0(&rng_6);

#line 2143
                            float _S645 = _S644 * b2_2;

#line 2143
                            k_8 = 0U;

#line 2143
                            texSheenRoughMul_0 = 0.0f;

                            for(;;)
                            {

#line 2145
                                if(k_8 < _S625)
                                {
                                }
                                else
                                {

#line 2145
                                    alive_0 = false;

#line 2145
                                    envCol_0 = _S620;

#line 2145
                                    ns_2 = _S620;

#line 2145
                                    texTransMul_0 = 0.0f;

#line 2145
                                    break;
                                }
                                uint o_14 = k_8 * 20U;
                                if(kernelContext_54->lights_0[o_14] != 1U)
                                {

#line 2149
                                    k_8 = k_8 + 1U;

#line 2145
                                    continue;
                                }



                                float3 col_1 = float3((as_type<float>((kernelContext_54->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_14 + 4U])))) ;
                                float wl_0 = lum_0(col_1);
                                float accW_0 = texSheenRoughMul_0 + wl_0;
                                if(_S645 <= accW_0)
                                {

#line 2153
                                    alive_0 = true;

#line 2153
                                }
                                else
                                {

#line 2153
                                    alive_0 = (k_8 + 1U) == _S625;

#line 2153
                                }

#line 2153
                                if(alive_0)
                                {
                                    float3 wi_10 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_14 + 7U])))));
                                    float lRadius_0 = (as_type<float>((kernelContext_54->lights_0[o_14 + 16U])));
                                    if(lRadius_0 > 9.9999997473787516e-06f)
                                    {
                                        float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                                        float _S646 = Rng_next_0(&rng_6);

#line 2160
                                        float cosT_4 = mix(1.0f, cosMax_0, _S646);
                                        float sinT_1 = sqrt(max(0.0f, 1.0f - cosT_4 * cosT_4));
                                        float _S647 = Rng_next_0(&rng_6);

#line 2162
                                        float phi_10 = 6.2831854820251465f * _S647;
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
                                    float3 _S648 = thr_2 * col_1 * float3((evalHG_0(dot(dir_12, envCol_0), vol_0.anisotropy_1) / max(texCoatRoughMul_0 * (wl_0 / max(b2_2, 1.00000000317107685e-30f)), 1.00000000317107685e-30f))) ;

#line 2155
                                    float3 _S649 = envCol_0;

#line 2155
                                    alive_0 = true;

#line 2155
                                    envCol_0 = _S648;

#line 2155
                                    ns_2 = _S649;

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


                                float _S650 = Rng_next_0(&rng_6);

#line 2181
                                float _S651 = Rng_next_0(&rng_6);

#line 2181
                                float _S652 = Rng_next_0(&rng_6);

#line 2181
                                float _S653 = Rng_next_0(&rng_6);

#line 2179
                                thread float pdfE_0;
                                thread float3 leE_0;

#line 2180
                                float3 _S654 = envSample_0(_S650, _S651, _S652, _S653, &pdfE_0, &leE_0, kernelContext_54);

                                float pl_2 = texCoatMul_0 * pdfE_0;
                                bool _S655 = pl_2 > 9.999999960041972e-13f;

#line 2183
                                if(_S655)
                                {
                                    float phase_1 = evalHG_0(dot(dir_12, _S654), vol_0.anisotropy_1);
                                    float _S656 = pl_2 * pl_2;

#line 2186
                                    envCol_0 = thr_2 * leE_0 * float3((phase_1 * (_S656 / max(_S656 + phase_1 * phase_1, 1.00000000317107685e-30f)) / pl_2)) ;

#line 2186
                                    ns_2 = _S654;

#line 2186
                                    texSheenRoughMul_0 = 1.00000001504746622e+30f;

#line 2183
                                }
                                else
                                {

#line 2183
                                    envCol_0 = _S620;

#line 2183
                                    ns_2 = _S620;

#line 2183
                                    texSheenRoughMul_0 = 0.0f;

#line 2183
                                }

#line 2183
                                alive_0 = _S655;

#line 2177
                            }
                            else
                            {

#line 2177
                                alive_0 = false;

#line 2177
                                envCol_0 = _S620;

#line 2177
                                ns_2 = _S620;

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
                        alive_0 = any(envCol_0 > _S626);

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
                        float3 _S657 = shadowTransmittance_0(pVol_0, ns_2, texSheenRoughMul_0, kernelContext_54);


                        float _S658 = volumeRatioTransmittanceAll_0(sceneExt_9, volCount_2, volBase_3, pVol_0, ns_2, texSheenRoughMul_0, &(&rng_6)->state_0);

#line 2197
                        float3 sTr_0 = _S657 * float3(_S658) ;
                        if(any(sTr_0 > _S626))
                        {

#line 2198
                            float3 _S659 = clampIndirect_0(depth_5, envCol_0 * sTr_0, kernelContext_54);

#line 2198
                            Parts_add_0(&st_2->parts_0, depth_5, cls_6, _S659, kernelContext_54);

#line 2198
                        }

#line 2194
                    }

#line 2068
                }

#line 2206
                if(depth_5 >= (kernelContext_54->params_0)[int(82)])
                {
                    float pr_1 = clamp(max(thr_2.x, max(thr_2.y, thr_2.z)), 0.05000000074505806f, 0.94999998807907104f);
                    float _S660 = Rng_next_0(&rng_6);

#line 2209
                    if(_S660 >= pr_1)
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
                float _S661 = Rng_next_0(&rng_6);

#line 2218
                float _S662 = Rng_next_0(&rng_6);

#line 2217
                thread float phasePdf_0;
                float3 nextDir_0 = sampleHG_0(dir_12, vol_0.anisotropy_1, _S661, _S662, &phasePdf_0);
                st_2->org_0 = pVol_0;
                st_2->dir_0 = nextDir_0;
                st_2->thr_0 = thr_1;
                st_2->rng_0 = (&rng_6)->state_0;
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
                _S619 = depth_5 == 0U;

#line 2232
            }
            else
            {

#line 2232
                _S619 = false;

#line 2232
            }

#line 2232
            if(_S619)
            {

#line 2232
                _S619 = kernelContext_54->params_0[int(36)] != 0U;

#line 2232
            }
            else
            {

#line 2232
                _S619 = false;

#line 2232
            }

#line 2232
            if(_S619)
            {

#line 2232
                restirClear_0(pixel_10, kernelContext_54);

#line 2232
            }


            bool _S663 = depth_5 == 0U;

#line 2235
            if(_S663)
            {

#line 2235
                _S619 = kernelContext_54->params_0[int(42)] != 0U;

#line 2235
            }
            else
            {

#line 2235
                _S619 = false;

#line 2235
            }

#line 2235
            if(_S619)
            {

#line 2235
                alive_0 = false;


                break;
            }

            float3 _S664 = thr_1 * _S624;

#line 2241
            Parts_add_0(&st_2->parts_0, depth_5, cls_6, _S664, kernelContext_54);
            if(alive_0)
            {

#line 2242
                addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, _S664, kernelContext_54);

#line 2242
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 2249
                        _S619 = depth_5 == 1U;

#line 2249
                    }
                    else
                    {

#line 2249
                        _S619 = false;

#line 2249
                    }
                    if(_S619)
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
                    float _S665 = envPdf_0(dir_12, kernelContext_54);

                    float pl_3 = envPickP_0 * _S665;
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
                if(_S663)
                {

#line 2256
                    float3 _S666 = envRadianceBilinear_0(dir_12, kernelContext_54);

#line 2256
                    envCol_0 = _S666;

#line 2256
                }
                else
                {

#line 2256
                    float3 _S667 = envRadiance_0(dir_12, kernelContext_54);

#line 2256
                    envCol_0 = _S667;

#line 2256
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 2257
                Parts_add_0(&st_2->parts_0, depth_5, cls_6, envContrib_0, kernelContext_54);

                if(alive_0)
                {

#line 2259
                    addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, envContrib_0, kernelContext_54);

#line 2259
                }

#line 2244
            }

#line 2263
            if(depth_5 >= 1U)
            {

#line 2263
                alive_0 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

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
                    float3 _S668 = envRadiance_0(dir_12, kernelContext_54);

#line 2265
                    envCol_0 = _S668;

#line 2265
                }
                else
                {

#line 2265
                    envCol_0 = _S620;

#line 2265
                }

#line 2265
                float3 incBg_0 = _S624 + envCol_0;
                uint writeHalf_1 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2266
                float _S669 = pf_0(115U, kernelContext_54);
                guideRecord_0(guideGrid_1, writeHalf_1, org_10, dir_12, _S669, lum_0(incBg_0));

#line 2263
            }

#line 2263
            alive_0 = false;

#line 2270
            break;
        }

#line 2270
        uint _S670 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S671 = inst_5 + 3U;

#line 2274
        uint instFlags_0 = kernelContext_54->instances_0[_S671] >> 24U;
        bool _S672 = depth_5 == 0U;

#line 2275
        bool _S673;

#line 2275
        if(_S672)
        {

#line 2275
            _S673 = (instFlags_0 & 32U) != 0U;

#line 2275
        }
        else
        {

#line 2275
            _S673 = false;

#line 2275
        }

#line 2275
        if(_S673)
        {

#line 2275
            alive_0 = false;



            break;
        }

#line 2279
        uint _S674 = hq_0->prim_0;

        uint tri_3 = kernelContext_54->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_54->instances_0[inst_5];
        uint i0_4 = kernelContext_54->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_54->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_54->indices_0[tri_3 + 2U] + vo_3;

#line 2285
        InstXform_0 _S675 = loadInstXform_0(inst_5 + 4U, kernelContext_54);

#line 2285
        float3 _S676 = vertexPos_0(i0_4, kernelContext_54);

#line 2285
        thread InstXform_0 _S677 = _S675;

#line 2285
        float3 _S678 = xformPoint_0(&_S677, _S676);

#line 2285
        float3 _S679 = vertexPos_0(i1_1, kernelContext_54);

#line 2285
        thread InstXform_0 _S680 = _S675;

#line 2285
        float3 _S681 = xformPoint_0(&_S680, _S679);

#line 2285
        float3 _S682 = vertexPos_0(i2_1, kernelContext_54);

#line 2285
        thread InstXform_0 _S683 = _S675;

#line 2285
        float3 _S684 = xformPoint_0(&_S683, _S682);

#line 2291
        float3 e1_1 = _S681 - _S678;
        float3 e2_1 = _S684 - _S678;
        float3 _S685 = cross(e1_1, e2_1);

#line 2293
        float3 nOut_0 = normalize(_S685);
        float3 wo_2 = - dir_12;
        float _S686 = dot(nOut_0, wo_2);

#line 2295
        bool outside_1 = _S686 > 0.0f;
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
        float _S687 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_10 + dir_12 * float3(_S687) ;

#line 2305
        if(hq_0->hasBary_0)
        {

            float _S688 = hq_0->bary_0.y;

#line 2308
            b1_2 = hq_0->bary_0.x;

#line 2308
            b2_2 = _S688;

#line 2305
        }
        else
        {

#line 2312
            float3 e3_0 = hit_1 - _S678;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S689 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S690 = dot(e3_0, e1_1);

#line 2317
            float _S691 = dot(e3_0, e2_1);
            float _S692 = (d11_0 * _S691 - d12_0 * _S690) / _S689;

#line 2318
            b1_2 = (d22_0 * _S690 - d12_0 * _S691) / _S689;

#line 2318
            b2_2 = _S692;

#line 2305
        }

#line 2320
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2320
        bool _S693;

        if(alphaCompiled_0)
        {

#line 2322
            _S693 = kernelContext_54->params_0[int(81)] != 0U;

#line 2322
        }
        else
        {

#line 2322
            _S693 = false;

#line 2322
        }

#line 2322
        bool _S694;

#line 2322
        float3 p_38;

#line 2322
        float3 vAxis_0;

#line 2322
        float3 texEmission_0;

#line 2322
        uint texCoat_0;

#line 2322
        if(_S693)
        {

#line 2322
            float _S695 = opacityAt_0(_S670, _S674, float2(b1_2, b2_2), kernelContext_54);


            if(_S695 < 1.0f)
            {

#line 2325
                float _S696 = Rng_next_0(&rng_6);

#line 2325
                _S694 = _S696 >= _S695;

#line 2325
            }
            else
            {

#line 2325
                _S694 = false;

#line 2325
            }

#line 2325
            if(_S694)
            {
                uint miPass_0 = kernelContext_54->instances_0[inst_5 + 2U] * 56U;
                float volDens_0 = kernelContext_54->materials_0[miPass_0 + 31U];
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
                    float3 volAbs_0 = float3(kernelContext_54->materials_0[miPass_0 + 28U], kernelContext_54->materials_0[miPass_0 + 29U], kernelContext_54->materials_0[miPass_0 + 30U]);
                    float3 _S697 = float3(1.0f) ;

#line 2332
                    float3 sigmaA_1 = ((_S697 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S698 = hit_1 + dir_12 * float3(9.9999997473787516e-05f) ;

#line 2333
                    k_8 = 0U;

#line 2333
                    ns_2 = _S698;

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
                        (&wRay_0)->Direction_0 = dir_12;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_54->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2345
                            bool _S699 = ((&wq_0)->next());

#line 2345
                            if(_S699)
                            {
                            }
                            else
                            {

#line 2345
                                break;
                            }

#line 2345
                        }
                        uint _S700 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2346
                        if(_S700 != 1U)
                        {

#line 2346
                            alive_0 = false;
                            break;
                        }

#line 2348
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S701 = ((&wq_0)->get_committed_instance_id());

#line 2350
                        uint _S702 = ((&wq_0)->get_committed_primitive_id());

#line 2350
                        float2 _S703 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2350
                        float _S704 = opacityAt_0(_S701, _S702, _S703, kernelContext_54);
                        if(_S704 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_12 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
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
                        p_38 = exp(- sigmaA_1 * float3(envPickP_0) );

#line 2359
                    }
                    else
                    {

#line 2359
                        p_38 = _S620;

#line 2359
                    }
                    if(hasEnv_0)
                    {

#line 2360
                        float3 _S705 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_54);

#line 2360
                        vAxis_0 = _S705;

#line 2360
                    }
                    else
                    {

#line 2360
                        vAxis_0 = _S624;

#line 2360
                    }

#line 2360
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2363
                        if(texCoat_0 < _S625)
                        {
                        }
                        else
                        {

#line 2363
                            texEmission_0 = _S620;

#line 2363
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_54->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 7U])))));
                            float _S706 = sWi_0.y;

#line 2369
                            if(_S706 > 0.0f)
                            {

#line 2369
                                bool _S707 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_54);

#line 2369
                                _S619 = !_S707;

#line 2369
                            }
                            else
                            {

#line 2369
                                _S619 = false;

#line 2369
                            }

#line 2369
                            if(_S619)
                            {

#line 2369
                                texEmission_0 = clamp(float3((as_type<float>((kernelContext_54->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_54->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S706)) , _S620, float3(0.2800000011920929f) );

#line 2369
                            }
                            else
                            {

#line 2369
                                texEmission_0 = _S620;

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
                    Parts_add_0(&st_2->parts_0, depth_5, cls_6, thr_1 * (_S697 - p_38) * (volAbs_0 * (float3(0.045000001788139343f)  * vAxis_0 + texEmission_0)), kernelContext_54);

#line 2379
                    if(!alive_0)
                    {

#line 2379
                        alive_0 = false;


                        break;
                    }

#line 2382
                    thr_1 = thr_1 * p_38;

#line 2329
                }

#line 2329
                org_10 = hit_1 + dir_12 * float3(9.9999997473787516e-05f) ;

#line 2329
                alive_0 = true;

#line 2387
                break;
            }

#line 2322
        }

#line 2390
        float3 _S708 = offsetRayT_0(hit_1, envCol_0, _S687);
        bool _S709 = depth_5 == 1U;

#line 2391
        if(_S709)
        {

#line 2391
            _S694 = st_2->gi_0;

#line 2391
        }
        else
        {

#line 2391
            _S694 = false;

#line 2391
        }

#line 2391
        if(_S694)
        {

            uint _S710 = restirBase_0(pixel_10, kernelContext_54->params_0[int(6)] & 1U);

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
                *(kernelContext_54->restir_0+(_S710 + 16U + k_8)) = hit_1[k_8];
                *(kernelContext_54->restir_0+(_S710 + 19U + k_8)) = envCol_0[k_8];

#line 2395
                k_8 = k_8 + 1U;

#line 2395
            }

#line 2400
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2391
        }

#line 2391
        float3 _S711 = vertexNormal_0(i0_4, kernelContext_54);

#line 2391
        float3 _S712 = vertexNormal_0(i1_1, kernelContext_54);

#line 2391
        float3 _S713 = vertexNormal_0(i2_1, kernelContext_54);

#line 2391
        float3 _S714 = float3(b0_1) ;

#line 2408
        float3 nsObj_1 = _S714 * _S711 + float3(b1_2)  * _S712 + float3(b2_2)  * _S713;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2410
            thread InstXform_0 _S715 = _S675;

#line 2410
            NormalXform_0 _S716 = makeNormalXform_0(&_S715);

#line 2410
            thread NormalXform_0 _S717 = _S716;

#line 2410
            float3 _S718 = xformNormal_0(&_S717, _S711);

#line 2410
            thread NormalXform_0 _S719 = _S716;

#line 2410
            float3 _S720 = xformNormal_0(&_S719, _S712);

#line 2410
            thread NormalXform_0 _S721 = _S716;

#line 2410
            float3 _S722 = xformNormal_0(&_S721, _S713);

#line 2416
            float3 ns_3 = normalize(_S714 * _S718 + float3(b1_2)  * _S720 + float3(b2_2)  * _S722);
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
            p_38 = offsetRayT_0(shadingPointOffset_0(hit_1, _S678, _S681, _S684, _S718, _S720, _S722, b1_2, b2_2, envCol_0), envCol_0, _S687);

#line 2410
        }
        else
        {

#line 2410
            ns_2 = nOut_0;

#line 2410
            p_38 = _S708;

#line 2410
        }

#line 2422
        thread float3 n_21;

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
        n_21 = vAxis_0;


        uint _S723 = inst_5 + 2U;

#line 2425
        uint mi_3 = kernelContext_54->instances_0[_S723] * 56U;
        uint matFlags_1 = (as_type<uint>((kernelContext_54->materials_0[mi_3 + 35U])));
        thread float3 albedo_6 = float3(kernelContext_54->materials_0[mi_3], kernelContext_54->materials_0[mi_3 + 1U], kernelContext_54->materials_0[mi_3 + 2U]);
        if((matFlags_1 & 1U) != 0U)
        {
            uint _S724 = 8U * i0_4;
            uint _S725 = 8U * i1_1;
            uint _S726 = 8U * i2_1;
            albedo_6 = albedo_6 * (_S714 * float3(kernelContext_54->uvs_0[_S724 + 4U], kernelContext_54->uvs_0[_S724 + 5U], kernelContext_54->uvs_0[_S724 + 6U]) + float3(b1_2)  * float3(kernelContext_54->uvs_0[_S725 + 4U], kernelContext_54->uvs_0[_S725 + 5U], kernelContext_54->uvs_0[_S725 + 6U]) + float3(b2_2)  * float3(kernelContext_54->uvs_0[_S726 + 4U], kernelContext_54->uvs_0[_S726 + 5U], kernelContext_54->uvs_0[_S726 + 6U]));

#line 2428
        }

#line 2436
        uint texBase_0 = uint(kernelContext_54->materials_0[mi_3 + 10U]);
        uint texMR_0 = uint(kernelContext_54->materials_0[mi_3 + 11U]);
        uint texEm_0 = uint(kernelContext_54->materials_0[mi_3 + 12U]);
        uint texNm_1 = uint(kernelContext_54->materials_0[mi_3 + 13U]);
        if(layeredBsdfCompiled_0)
        {

#line 2440
            aniso_0 = clamp(kernelContext_54->materials_0[mi_3 + 32U], 0.0f, 1.0f);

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
            anisoRot_0 = kernelContext_54->materials_0[mi_3 + 33U];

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
            k_8 = uint(kernelContext_54->materials_0[mi_3 + 34U]);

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
            texCoat_0 = uint(kernelContext_54->materials_0[mi_3 + 36U]);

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
            texCoatRough_0 = uint(kernelContext_54->materials_0[mi_3 + 37U]);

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
            texSheenCol_0 = uint(kernelContext_54->materials_0[mi_3 + 38U]);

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
            texSheenRough_0 = uint(kernelContext_54->materials_0[mi_3 + 39U]);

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
            texTrans_0 = uint(kernelContext_54->materials_0[mi_3 + 40U]);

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
            texSss_0 = uint(kernelContext_54->materials_0[mi_3 + 41U]);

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
            texIrid_0 = uint(kernelContext_54->materials_0[mi_3 + 46U]);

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
            texIridThick_0 = uint(kernelContext_54->materials_0[mi_3 + 47U]);

#line 2450
        }
        else
        {

#line 2450
            texIridThick_0 = 0U;

#line 2450
        }
        uint texOccl_0 = uint(kernelContext_54->materials_0[mi_3 + 48U]);
        float occlStrength_0 = kernelContext_54->materials_0[mi_3 + 49U];

        float2 _S727 = float2(1.0f) ;
        float3 _S728 = float3(1.0f) ;
        float3 _S729 = float3(1.0f, 0.5f, 1.0f);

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
        bool _S730;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_8 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0 + texOccl_0) > 0U)
        {

#line 2470
            _S730 = true;

#line 2470
        }
        else
        {

#line 2470
            _S730 = aniso_0 > 9.9999997473787516e-05f;

#line 2470
        }

#line 2470
        bool _S731;

#line 2470
        if(_S730)
        {

#line 2470
            _S731 = true;

#line 2470
        }
        else
        {

#line 2470
            _S731 = isHairMat_0;

#line 2470
        }

#line 2470
        bool _S732;

#line 2470
        bool _S733;

#line 2470
        bool _S734;

#line 2470
        bool _S735;

#line 2470
        bool _S736;

#line 2470
        bool _S737;

#line 2470
        bool _S738;

#line 2470
        bool _S739;

#line 2470
        bool _S740;

#line 2470
        bool useRwSss_0;

#line 2470
        bool _S741;

#line 2470
        bool _S742;

#line 2470
        bool hasHairT_0;

#line 2470
        bool _S743;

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
        if(_S731)
        {
            uint _S744 = 8U * i0_4;

#line 2472
            float2 uv0_3 = float2(kernelContext_54->uvs_0[_S744], kernelContext_54->uvs_0[_S744 + 1U]);
            uint _S745 = 8U * i1_1;
            uint _S746 = 8U * i2_1;
            float2 _S747 = float2(kernelContext_54->uvs_0[_S745], kernelContext_54->uvs_0[_S745 + 1U]) - uv0_3;

#line 2475
            float2 _S748 = float2(kernelContext_54->uvs_0[_S746], kernelContext_54->uvs_0[_S746 + 1U]) - uv0_3;

#line 2475
            float2 uv_5 = uv0_3 + float2(b1_2)  * _S747 + float2(b2_2)  * _S748;


            float _S749 = _S747.x;

#line 2478
            float _S750 = _S748.y;

#line 2478
            float _S751 = _S749 * _S750;

#line 2478
            float _S752 = _S747.y;

#line 2478
            float _S753 = _S748.x;

#line 2478
            float uvPerWorld_0 = sqrt(abs(_S751 - _S752 * _S753) / max(length(_S685), 9.99999968265522539e-21f));
            float _S754 = st_2->pathLen_0;

#line 2479
            float _S755 = pf_0(27U, kernelContext_54);

#line 2479
            float footprint_1 = _S754 * _S755 / max(abs(dot(nOut_0, dir_12)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_1 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_54->uvs_0[_S744 + 2U], kernelContext_54->uvs_0[_S744 + 3U]);

#line 2485
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_54->uvs_0[_S745 + 2U], kernelContext_54->uvs_0[_S745 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_54->uvs_0[_S746 + 2U], kernelContext_54->uvs_0[_S746 + 3U]) - u10_0);

#line 2483
                }
                else
                {

#line 2483
                    texRM_0 = uv_5;

#line 2483
                }

#line 2483
                float3 _S756 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_54);

#line 2490
                albedo_6 = albedo_6 * _S756;

#line 2480
            }

#line 2492
            if(texMR_0 > 0U)
            {

#line 2492
                float3 _S757 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2492
                texRM_0 = _S757.yz;

#line 2492
            }
            else
            {

#line 2492
                texRM_0 = _S727;

#line 2492
            }

            if(texEm_0 > 0U)
            {

#line 2494
                float3 _S758 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2494
                texEmission_0 = _S758;

#line 2494
            }
            else
            {

#line 2494
                texEmission_0 = _S728;

#line 2494
            }

            if(layeredBsdfCompiled_0)
            {

#line 2496
                _S732 = k_8 > 0U;

#line 2496
            }
            else
            {

#line 2496
                _S732 = false;

#line 2496
            }

#line 2496
            if(_S732)
            {

#line 2496
                float3 _S759 = sampleTexture_0(k_8 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2496
                anisoTexVal_0 = _S759;

#line 2496
            }
            else
            {

#line 2496
                anisoTexVal_0 = _S729;

#line 2496
            }

            if(layeredBsdfCompiled_0)
            {

#line 2498
                _S733 = texCoat_0 > 0U;

#line 2498
            }
            else
            {

#line 2498
                _S733 = false;

#line 2498
            }

#line 2498
            if(_S733)
            {

#line 2498
                float3 _S760 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2498
                texCoatMul_0 = _S760.x;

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
                _S734 = texCoatRough_0 > 0U;

#line 2500
            }
            else
            {

#line 2500
                _S734 = false;

#line 2500
            }

#line 2500
            if(_S734)
            {

#line 2500
                float3 _S761 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2500
                texCoatRoughMul_0 = _S761.y;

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
                _S735 = texSheenCol_0 > 0U;

#line 2502
            }
            else
            {

#line 2502
                _S735 = false;

#line 2502
            }

#line 2502
            if(_S735)
            {

#line 2502
                float3 _S762 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2502
                texSheenColMul_0 = _S762;

#line 2502
            }
            else
            {

#line 2502
                texSheenColMul_0 = _S728;

#line 2502
            }

            if(layeredBsdfCompiled_0)
            {

#line 2504
                _S736 = texSheenRough_0 > 0U;

#line 2504
            }
            else
            {

#line 2504
                _S736 = false;

#line 2504
            }

#line 2504
            if(_S736)
            {

#line 2504
                float3 _S763 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2504
                texSheenRoughMul_0 = _S763.x;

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
                _S737 = texTrans_0 > 0U;

#line 2506
            }
            else
            {

#line 2506
                _S737 = false;

#line 2506
            }

#line 2506
            if(_S737)
            {

#line 2506
                float3 _S764 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2506
                texTransMul_0 = _S764.x;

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
                _S738 = texSss_0 > 0U;

#line 2508
            }
            else
            {

#line 2508
                _S738 = false;

#line 2508
            }

#line 2508
            if(_S738)
            {

#line 2508
                float3 _S765 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2508
                texSssMul_0 = _S765.x;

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
                _S739 = texIrid_0 > 0U;

#line 2510
            }
            else
            {

#line 2510
                _S739 = false;

#line 2510
            }

#line 2510
            if(_S739)
            {

#line 2510
                float3 _S766 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2510
                texIridMul_0 = _S766.x;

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
                _S740 = texIridThick_0 > 0U;

#line 2512
            }
            else
            {

#line 2512
                _S740 = false;

#line 2512
            }

#line 2512
            if(_S740)
            {

#line 2512
                float3 _S767 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2512
                texIridThickVal_0 = _S767.y;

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
                float3 _S768 = sampleTexture_0(texOccl_0 - 1U, uv_5, footprint_1, kernelContext_54);

#line 2514
                occlFactor_0 = mix(1.0f, _S768.x, occlStrength_0);

#line 2514
            }
            else
            {

#line 2514
                occlFactor_0 = 1.0f;

#line 2514
            }

            bool _S769 = texNm_1 > 0U;

#line 2516
            if(_S769)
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
                _S741 = true;

#line 2516
            }
            else
            {

#line 2516
                _S741 = isHairMat_0;

#line 2516
            }

#line 2516
            if(_S741)
            {

                float det_1 = _S751 - _S753 * _S752;

#line 2519
                float3 _S770 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S750)  - e2_1 * float3(_S752) ) / _S770;
                float3 dPdv_1 = (e2_1 * float3(_S749)  - e1_1 * float3(_S753) ) / _S770;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if(isHairMat_0)
                {

#line 2523
                    _S742 = (abs(det_1)) > 9.99999968265522539e-21f;

#line 2523
                }
                else
                {

#line 2523
                    _S742 = false;

#line 2523
                }

#line 2523
                if(_S742)
                {
                    float3 ht_3 = dPdv_1 - ns_2 * float3(dot(ns_2, dPdv_1)) ;
                    bool _S771 = (dot(ht_3, ht_3)) > 9.99999968265522539e-21f;

#line 2526
                    if(_S771)
                    {

#line 2526
                        uvHairT_0 = normalize(ht_3);

#line 2526
                    }
                    else
                    {

#line 2526
                        uvHairT_0 = _S620;

#line 2526
                    }

#line 2526
                    hasHairT_0 = _S771;

#line 2523
                }
                else
                {

#line 2523
                    hasHairT_0 = false;

#line 2523
                    uvHairT_0 = _S620;

#line 2523
                }

#line 2532
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2532
                    _S743 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2532
                }
                else
                {

#line 2532
                    _S743 = false;

#line 2532
                }

#line 2532
                if(_S743)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S769)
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
                        float3 _S772 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_54);

                        float3 nt_1 = _S772 * float3(2.0f)  - float3(1.0f) ;
                        uint _S773 = mi_3 + 14U;

#line 2543
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_54->materials_0[_S773]))  * tg_3 + float3((nt_1.y * kernelContext_54->materials_0[_S773]))  * uvTg_0 + float3(nt_1.z)  * ns_2);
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
                        n_21 = hContrib_0;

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
                    uvTg_0 = _S620;

#line 2532
                }

#line 2516
            }
            else
            {

#line 2516
                hasHairT_0 = false;

#line 2516
                uvHairT_0 = _S620;

#line 2516
                hasUvTg_0 = false;

#line 2516
                uvTg_0 = _S620;

#line 2516
            }

#line 2470
        }
        else
        {

#line 2470
            texEmission_0 = _S728;

#line 2470
            texRM_0 = _S727;

#line 2470
            texTransMul_0 = 1.0f;

#line 2470
            hasHairT_0 = false;

#line 2470
            uvHairT_0 = _S620;

#line 2470
            texSssMul_0 = 1.0f;

#line 2470
            hasUvTg_0 = false;

#line 2470
            uvTg_0 = _S620;

#line 2470
            anisoTexVal_0 = _S729;

#line 2470
            texCoatMul_0 = 1.0f;

#line 2470
            texCoatRoughMul_0 = 1.0f;

#line 2470
            texSheenColMul_0 = _S728;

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
        float woN_0 = dot(n_21, wo_2);
        if(woN_0 < 0.05000000074505806f)
        {

#line 2553
            n_21 = normalize(n_21 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2552
        }


        thread float3 le_2 = float3(kernelContext_54->materials_0[mi_3 + 3U], kernelContext_54->materials_0[mi_3 + 4U], kernelContext_54->materials_0[mi_3 + 5U]) * texEmission_0;
        thread float metallic_5 = kernelContext_54->materials_0[mi_3 + 6U] * texRM_0.y;
        thread float rough_2 = kernelContext_54->materials_0[mi_3 + 7U] * texRM_0.x;

        if(shaderGraphCompiled_0)
        {
            uint sgCount_0 = (as_type<uint>((kernelContext_54->materials_0[mi_3 + 51U])));
            if(sgCount_0 > 0U)
            {
                uint sgProg_0 = kernelContext_54->params_0[int(118)] + (as_type<uint>((kernelContext_54->materials_0[mi_3 + 50U])));

#line 2564
                float3 _S774 = vertexPos_0(i0_4, kernelContext_54);
                float3 _S775 = _S714 * _S774;

#line 2565
                float3 _S776 = vertexPos_0(i1_1, kernelContext_54);

#line 2565
                float3 _S777 = _S775 + float3(b1_2)  * _S776;

#line 2565
                float3 _S778 = vertexPos_0(i2_1, kernelContext_54);

#line 2565
                float3 objPos_0 = _S777 + float3(b2_2)  * _S778;
                uint _S779 = 8U * i0_4;
                uint _S780 = 8U * i1_1;
                uint _S781 = 8U * i2_1;

#line 2568
                float2 uv0Hit_0 = float2(b0_1)  * float2(kernelContext_54->uvs_0[_S779], kernelContext_54->uvs_0[_S779 + 1U]) + float2(b1_2)  * float2(kernelContext_54->uvs_0[_S780], kernelContext_54->uvs_0[_S780 + 1U]) + float2(b2_2)  * float2(kernelContext_54->uvs_0[_S781], kernelContext_54->uvs_0[_S781 + 1U]);
                thread ShaderGraphContext_0 sgCtx_0;
                (&sgCtx_0)->worldPos_0 = hit_1;
                (&sgCtx_0)->objectPos_0 = objPos_0;
                (&sgCtx_0)->uv0_1 = uv0Hit_0;
                (&sgCtx_0)->normal_0 = n_21;
                (&sgCtx_0)->incoming_0 = wo_2;
                (&sgCtx_0)->depth_3 = depth_5;
                (&sgCtx_0)->cls_4 = cls_6;

#line 2576
                thread ShaderGraphContext_0 _S782 = sgCtx_0;

#line 2576
                evalShaderGraph_0(sceneExt_9, sgProg_0, sgCount_0, &_S782, &albedo_6, &rough_2, &metallic_5, &le_2, &n_21);

                float woNSg_0 = dot(n_21, wo_2);
                if(woNSg_0 < 0.05000000074505806f)
                {

#line 2580
                    n_21 = normalize(n_21 + wo_2 * float3((0.05000000074505806f - woNSg_0)) );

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
            uint _S783 = emitMask_0(_S670, kernelContext_54);

#line 2585
            uint _S784 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_54);

#line 2585
            _S732 = (_S783 & _S784) == 0U;

#line 2585
        }
        else
        {

#line 2585
            _S732 = false;

#line 2585
        }

#line 2585
        if(_S732)
        {

#line 2586
            le_2 = _S620;

#line 2585
        }

#line 2585
        float3 _S785 = float3(0.0f) ;

#line 2585
        float hTMax_0;

#line 2585
        uint objMat_4;

        if(any(le_2 > _S785))
        {

            uint eb_0 = kernelContext_54->instances_0[_S671] & 16777215U;

            bool _S786 = eb_0 != 0U;

#line 2592
            if(_S786)
            {
                uint triIdx_1 = eb_0 - 1U + _S674;
                uint e_4 = triIdx_1 * 16U;

                float _S787 = max(abs(_S686), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S787, kernelContext_54->emitters_0[e_4 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2601
                        if(st_2->restir_1)
                        {

#line 2601
                            _S733 = _S709;

#line 2601
                        }
                        else
                        {

#line 2601
                            _S733 = false;

#line 2601
                        }

#line 2601
                        _S733 = !_S733;

#line 2601
                    }
                    else
                    {

#line 2601
                        _S733 = false;

#line 2601
                    }

#line 2601
                    if(_S733)
                    {

#line 2601
                        _S734 = kernelContext_54->params_0[int(111)] > 0U;

#line 2601
                    }
                    else
                    {

#line 2601
                        _S734 = false;

#line 2601
                    }

#line 2601
                    if(_S734)
                    {
                        if(_S787 > 9.9999997473787516e-06f)
                        {

#line 2603
                            _S735 = spHit_0 > 0.0f;

#line 2603
                        }
                        else
                        {

#line 2603
                            _S735 = false;

#line 2603
                        }

#line 2603
                        if(_S735)
                        {

#line 2603
                            float _S788 = lightTreePdf_0(triIdx_1, org_10, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_54);


                            float pl_4 = st_2->prevPTree_0 * _S788 * _S687 * _S687 / (max(kernelContext_54->emitters_0[e_4 + 12U], 1.00000000317107685e-30f) * _S787);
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
                            _S735 = _S709;

#line 2613
                        }
                        else
                        {

#line 2613
                            _S735 = false;

#line 2613
                        }

#line 2613
                        if(_S735)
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
                        float pl_5 = wB_0 * kernelContext_54->emitters_0[e_4 + 13U] * _S687 * _S687 / (kernelContext_54->emitters_0[e_4 + 12U] * _S787);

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
                float _S789 = wB_0;

#line 2589
                wB_0 = spHit_0;

#line 2589
                hTMax_0 = _S789;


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

            if(depth_5 >= 1U)
            {

#line 2620
                _S733 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

#line 2620
            }
            else
            {

#line 2620
                _S733 = false;

#line 2620
            }

#line 2620
            if(_S733)
            {

#line 2620
                _S734 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2620
            }
            else
            {

#line 2620
                _S734 = false;

#line 2620
            }

#line 2620
            if(_S734)
            {
                uint writeHalf_2 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2622
                float _S790 = pf_0(115U, kernelContext_54);
                guideRecord_0(guideGrid_1, writeHalf_2, org_10, dir_12, _S790, lum_0(le_2));

#line 2620
            }

#line 2626
            float3 emitContrib_0 = thr_1 * le_2 * float3(hTMax_0) ;

#line 2626
            Parts_add_0(&st_2->parts_0, depth_5, cls_6, emitContrib_0, kernelContext_54);

            if(alive_0)
            {
                if(_S786)
                {

#line 2630
                    objMat_4 = emitterLightGroup_0(kernelContext_54->emitters_0[(eb_0 - 1U + _S674) * 16U + 15U]);

#line 2630
                }
                else
                {

#line 2630
                    objMat_4 = 0U;

#line 2630
                }

#line 2630
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_54);

#line 2628
            }

#line 2633
            if(_S709)
            {

#line 2633
                _S735 = st_2->gi_0;

#line 2633
            }
            else
            {

#line 2633
                _S735 = false;

#line 2633
            }

#line 2633
            if(_S735)
            {


                uint _S791 = restirScratch_0(pixel_10) + 18U;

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
                    float device* _S792 = kernelContext_54->restir_0+(_S791 + objMat_4);

#line 2639
                    *_S792 = *_S792 + (thr_1 * le_2 * float3(hTMax_0) )[objMat_4];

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
            wB_0 = clamp(kernelContext_54->materials_0[mi_3 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2642
        }
        else
        {

#line 2642
            wB_0 = 0.0f;

#line 2642
        }
        float ior_4 = kernelContext_54->materials_0[mi_3 + 9U];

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
                float3 _S793 = normalize(uvHairT_0);

#line 2654
                uAxis_0 = _S793;
                float3 vp_1 = n_21 - _S793 * float3(dot(n_21, _S793)) ;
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
                basis_0(n_21, &uAxis_0, &wAxis_0);

#line 2661
                vAxis_0 = n_21;

#line 2652
            }

#line 2664
            float _S794 = dot(wo_2, vAxis_0);

#line 2664
            float _S795 = dot(wo_2, wAxis_0);

#line 2664
            float3 woF_2 = float3(dot(wo_2, uAxis_0), _S794, _S795);
            float _S796 = max(length(float2(_S794, _S795)), 9.9999997473787516e-06f);
            thread HairParams_0 hp_3;
            (&hp_3)->betaM_0 = clamp(rough_2, 0.039999999105930328f, 1.0f);
            float _S797 = clamp(kernelContext_54->materials_0[mi_3 + 54U], 0.039999999105930328f, 1.0f);

#line 2668
            (&hp_3)->betaN_1 = _S797;
            (&hp_3)->ior_0 = max(ior_4, 1.0499999523162842f);
            (&hp_3)->alphaRad_0 = 0.034906584769487381f;
            (&hp_3)->h_18 = clamp(- _S795 / _S796, -0.98000001907348633f, 0.98000001907348633f);
            (&hp_3)->coat_0 = clamp(kernelContext_54->materials_0[mi_3 + 55U], 0.0f, 1.0f);
            (&hp_3)->sigmaA_0 = hairSigmaA_0(albedo_6, kernelContext_54->materials_0[mi_3 + 52U], kernelContext_54->materials_0[mi_3 + 53U], _S797);

#line 2673
            uint _S798 = recvMask_0(_S670, kernelContext_54);

#line 2678
            uint distantCount_1 = kernelContext_54->params_0[int(113)];
            uint treeBase_4 = 2U * emitterCount_1;
            uint packedNH_0 = packOct16_0(n_21);
            float3 nTreeH_0 = unpackOct16_0(packedNH_0);
            if(kernelContext_54->params_0[int(111)] > 0U)
            {

#line 2682
                float _S799 = lightTreeImportance_0(treeBase_4, 0U, hit_1, nTreeH_0, true, kernelContext_54);

#line 2682
                envPickP_0 = _S799;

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
                    if(li_0 < _S625)
                    {
                    }
                    else
                    {

#line 2686
                        break;
                    }
                    uint o_15 = li_0 * 20U;
                    if(kernelContext_54->lights_0[o_15] != 1U)
                    {

#line 2689
                        alive_0 = true;

#line 2689
                    }
                    else
                    {

#line 2689
                        alive_0 = (kernelContext_54->lights_0[o_15 + 14U] & _S798) == 0U;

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
                    wDistant_0 = wDistant_0 + lum_0(float3((as_type<float>((kernelContext_54->lights_0[o_15 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_15 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_15 + 4U])))) );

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
                float _S800 = pf_0(112U, kernelContext_54);

#line 2695
                wEnv_0 = max(_S800, 9.9999997473787516e-05f);

#line 2695
            }
            else
            {

#line 2695
                wEnv_0 = 0.0f;

#line 2695
            }
            float wSum_1 = envPickP_0 + wDistant_0 + wEnv_0;



            bool _S801 = wSum_1 > 0.0f;

#line 2700
            if(_S801)
            {
                float pTree_2 = envPickP_0 / wSum_1;
                float pDistant_2 = wDistant_0 / wSum_1;
                float pEnvCat_2 = wEnv_0 / wSum_1;
                bool _S802 = envPickP_0 > 0.0f;

#line 2705
                if(_S802)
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
                bool _S803 = wDistant_0 > 0.0f;

#line 2705
                if(_S803)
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
                uint _S804 = once_0 + k_8;

#line 2705
                bool _S805 = wEnv_0 > 0.0f;

#line 2705
                if(_S805)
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
                uint nActive_1 = _S804 + once_0;
                if(nActive_1 > 1U)
                {

                    float freeMass_1 = 1.0f - 0.15000000596046448f * float(nActive_1);
                    if(_S802)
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
                    if(_S803)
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
                    if(_S805)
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

            if(_S801)
            {
                float chooseCat_1 = Rng_next_0(&rng_6);

#line 2728
                if(chooseCat_1 < pTree_1)
                {
                    thread uint taggedId_2 = 0U;
                    thread float leafPdf_1 = 0.0f;
                    float _S806 = Rng_next_0(&rng_6);

#line 2732
                    bool _S807 = lightTreeSample_0(treeBase_4, hit_1, nTreeH_0, true, _S806, &taggedId_2, &leafPdf_1, kernelContext_54);

#line 2732
                    if(_S807)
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
                            if((kernelContext_54->lights_0[o_16 + 14U] & _S798) != 0U)
                            {
                                float3 col_2 = float3((as_type<float>((kernelContext_54->lights_0[o_16 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_16 + 4U])))) ;

                                float3 toL_3 = float3((as_type<float>((kernelContext_54->lights_0[o_16 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 7U])))) - hit_1;
                                float _S808 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                                float dist_7 = sqrt(_S808);
                                float3 wi_11 = toL_3 / float3(dist_7) ;

                                if(kernelContext_54->lights_0[o_16] == 2U)
                                {

                                    float ang_1 = saturate(dot(- wi_11, float3((as_type<float>((kernelContext_54->lights_0[o_16 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_16 + 10U]))))) * (as_type<float>((kernelContext_54->lights_0[o_16 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_16 + 12U]))));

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
                                float _S809 = iesFactor_0(kernelContext_54->lights_0[o_16 + 15U], - wi_11, kernelContext_54);

#line 2754
                                float atten_1 = hTMax_0 * _S809;
                                bool _S810 = atten_1 > 0.0f;

#line 2755
                                if(_S810)
                                {
                                    float3 wiF_2 = float3(dot(wi_11, uAxis_0), dot(wi_11, vAxis_0), dot(wi_11, wAxis_0));

#line 2757
                                    thread HairParams_0 _S811 = hp_3;
                                    thread float bPdf_0;

#line 2758
                                    float3 _S812 = evalHairBsdf_0(&_S811, woF_2, wiF_2, &bPdf_0);


                                    float _S813 = dist_7 * 0.99900001287460327f;

#line 2761
                                    hContrib_0 = thr_1 * _S812 * col_2 * float3((atten_1 / (_S808 * selPdf_1))) ;

#line 2761
                                    hDir_0 = wi_11;

#line 2761
                                    hTMax_1 = _S813;

#line 2755
                                }
                                else
                                {

#line 2755
                                    hContrib_0 = _S620;

#line 2755
                                    hDir_0 = _S620;

#line 2755
                                    hTMax_1 = 0.0f;

#line 2755
                                }

#line 2755
                                alive_0 = _S810;

#line 2755
                                hTMax_0 = hTMax_1;

#line 2739
                            }
                            else
                            {

#line 2739
                                alive_0 = false;

#line 2739
                                hContrib_0 = _S620;

#line 2739
                                hDir_0 = _S620;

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
                            if(((as_type<uint>((kernelContext_54->emitters_0[e_5 + 14U]))) & _S798) != 0U)
                            {
                                float3 a_15 = float3(kernelContext_54->emitters_0[e_5], kernelContext_54->emitters_0[e_5 + 1U], kernelContext_54->emitters_0[e_5 + 2U]);
                                float3 b_10 = float3(kernelContext_54->emitters_0[e_5 + 3U], kernelContext_54->emitters_0[e_5 + 4U], kernelContext_54->emitters_0[e_5 + 5U]);
                                float3 c_16 = float3(kernelContext_54->emitters_0[e_5 + 6U], kernelContext_54->emitters_0[e_5 + 7U], kernelContext_54->emitters_0[e_5 + 8U]);
                                float _S814 = Rng_next_0(&rng_6);

#line 2775
                                float su_2 = sqrt(_S814);
                                float sv_1 = Rng_next_0(&rng_6);


                                float3 toL_4 = a_15 * float3((1.0f - su_2))  + b_10 * float3((su_2 * (1.0f - sv_1)))  + c_16 * float3((su_2 * sv_1))  - hit_1;
                                float d2_2 = dot(toL_4, toL_4);
                                float dist_8 = sqrt(max(d2_2, 9.999999960041972e-13f));
                                float3 wi_12 = toL_4 / float3(dist_8) ;
                                float cosl_2 = abs(dot(normalize(cross(b_10 - a_15, c_16 - a_15)), - wi_12));
                                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_54->emitters_0[e_5 + 15U]);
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

                                    float pl_6 = selPdf_1 * d2_2 / (max(kernelContext_54->emitters_0[e_5 + 12U], 9.999999960041972e-13f) * cosl_2);
                                    float3 wiF_3 = float3(dot(wi_12, uAxis_0), dot(wi_12, vAxis_0), dot(wi_12, wAxis_0));

#line 2789
                                    thread HairParams_0 _S815 = hp_3;
                                    thread float bPdf_1;

#line 2790
                                    float3 _S816 = evalHairBsdf_0(&_S815, woF_2, wiF_3, &bPdf_1);

                                    float _S817 = pl_6 * pl_6;


                                    float _S818 = dist_8 * 0.99900001287460327f;

#line 2795
                                    hContrib_0 = thr_1 * _S816 * (float3(kernelContext_54->emitters_0[e_5 + 9U], kernelContext_54->emitters_0[e_5 + 10U], kernelContext_54->emitters_0[e_5 + 11U]) * float3(sp_2) ) * float3((_S817 / max(_S817 + bPdf_1 * bPdf_1, 1.00000000317107685e-30f) / max(pl_6, 1.00000000317107685e-30f))) ;

#line 2795
                                    hDir_0 = wi_12;

#line 2795
                                    hTMax_0 = _S818;

#line 2785
                                }
                                else
                                {

#line 2785
                                    hContrib_0 = _S620;

#line 2785
                                    hDir_0 = _S620;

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
                                hContrib_0 = _S620;

#line 2770
                                hDir_0 = _S620;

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
                        hContrib_0 = _S620;

#line 2732
                        hDir_0 = _S620;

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
                        float _S819 = Rng_next_0(&rng_6);

#line 2805
                        float _S820 = _S819 * wDistant_0;

#line 2805
                        li_0 = 0U;

#line 2805
                        accW_1 = 0.0f;

                        for(;;)
                        {

#line 2807
                            if(li_0 < _S625)
                            {
                            }
                            else
                            {

#line 2807
                                alive_0 = false;

#line 2807
                                hContrib_0 = _S620;

#line 2807
                                hDir_0 = _S620;

#line 2807
                                hTMax_0 = 0.0f;

#line 2807
                                break;
                            }
                            uint o_17 = li_0 * 20U;
                            if(kernelContext_54->lights_0[o_17] != 1U)
                            {

#line 2810
                                alive_0 = true;

#line 2810
                            }
                            else
                            {

#line 2810
                                alive_0 = (kernelContext_54->lights_0[o_17 + 14U] & _S798) == 0U;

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



                            float3 col_3 = float3((as_type<float>((kernelContext_54->lights_0[o_17 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_17 + 4U])))) ;
                            float wl_1 = lum_0(col_3);
                            float accW_2 = accW_1 + wl_1;
                            if(_S820 <= accW_2)
                            {

#line 2815
                                _S619 = true;

#line 2815
                            }
                            else
                            {

#line 2815
                                _S619 = (li_0 + 1U) == _S625;

#line 2815
                            }

#line 2815
                            if(_S619)
                            {
                                float3 wi_13 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_17 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_17 + 7U])))));
                                float pPick_0 = pDistant_1 * (wl_1 / max(wDistant_0, 1.00000000317107685e-30f));
                                float3 wiF_4 = float3(dot(wi_13, uAxis_0), dot(wi_13, vAxis_0), dot(wi_13, wAxis_0));

#line 2819
                                thread HairParams_0 _S821 = hp_3;
                                thread float bPdf_2;

#line 2820
                                float3 _S822 = evalHairBsdf_0(&_S821, woF_2, wiF_4, &bPdf_2);



                                float3 _S823 = thr_1 * _S822 * col_3 / float3(max(pPick_0, 1.00000000317107685e-30f)) ;

#line 2824
                                alive_0 = true;

#line 2824
                                hContrib_0 = _S823;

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


                            float _S824 = Rng_next_0(&rng_6);

#line 2834
                            float _S825 = Rng_next_0(&rng_6);

#line 2834
                            float _S826 = Rng_next_0(&rng_6);

#line 2834
                            float _S827 = Rng_next_0(&rng_6);

#line 2832
                            thread float pdfE_1;
                            thread float3 leE_1;

#line 2833
                            float3 _S828 = envSample_0(_S824, _S825, _S826, _S827, &pdfE_1, &leE_1, kernelContext_54);

                            float pl_7 = pEnvCat_1 * pdfE_1;
                            bool _S829 = pl_7 > 9.999999960041972e-13f;

#line 2836
                            if(_S829)
                            {
                                float3 wiF_5 = float3(dot(_S828, uAxis_0), dot(_S828, vAxis_0), dot(_S828, wAxis_0));

#line 2838
                                thread HairParams_0 _S830 = hp_3;
                                thread float bPdf_3;

#line 2839
                                float3 _S831 = evalHairBsdf_0(&_S830, woF_2, wiF_5, &bPdf_3);

                                float _S832 = pl_7 * pl_7;

#line 2841
                                hContrib_0 = thr_1 * _S831 * leE_1 * float3((_S832 / max(_S832 + bPdf_3 * bPdf_3, 1.00000000317107685e-30f) / pl_7)) ;

#line 2841
                                hDir_0 = _S828;

#line 2841
                                hTMax_0 = 1.00000001504746622e+30f;

#line 2836
                            }
                            else
                            {

#line 2836
                                hContrib_0 = _S620;

#line 2836
                                hDir_0 = _S620;

#line 2836
                                hTMax_0 = 0.0f;

#line 2836
                            }

#line 2836
                            alive_0 = _S829;

#line 2830
                        }
                        else
                        {

#line 2830
                            alive_0 = false;

#line 2830
                            hContrib_0 = _S620;

#line 2830
                            hDir_0 = _S620;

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
                    alive_0 = any(hContrib_0 > _S785);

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
                        shadowOut_0->org_9 = hOrg_0;
                        shadowOut_0->tmax_2 = hTMax_0;
                        shadowOut_0->dir_11 = hDir_0;

#line 2857
                        float3 _S833 = clampIndirect_0(depth_5, hContrib_0, kernelContext_54);
                        shadowOut_0->contrib_2 = _S833;

#line 2852
                    }
                    else
                    {

#line 2852
                        float3 _S834 = shadowTransmittance_0(hOrg_0, hDir_0, hTMax_0, kernelContext_54);

#line 2864
                        if(volumesCompiled_0)
                        {

#line 2864
                            alive_0 = kernelContext_54->params_0[int(116)] > 0U;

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
                            alive_0 = any(_S834 > _S785);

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
                            float _S835 = volumeRatioTransmittanceAll_0(sceneExt_9, kernelContext_54->params_0[int(116)], kernelContext_54->params_0[int(117)], hOrg_0, hDir_0, hTMax_0, &(&rng_6)->state_0);

#line 2865
                            sTr_1 = _S834 * float3(_S835) ;

#line 2864
                        }
                        else
                        {

#line 2864
                            sTr_1 = _S834;

#line 2864
                        }


                        if(any(sTr_1 > _S785))
                        {

#line 2867
                            float3 _S836 = clampIndirect_0(depth_5, hContrib_0 * sTr_1, kernelContext_54);

#line 2867
                            Parts_add_0(&st_2->parts_0, depth_5, cls_6, _S836, kernelContext_54);

#line 2867
                        }

#line 2852
                    }

#line 2849
                }

#line 2720
            }

#line 2877
            float _S837 = Rng_next_0(&rng_6);

#line 2877
            float _S838 = Rng_next_0(&rng_6);

#line 2877
            float _S839 = Rng_next_0(&rng_6);

#line 2877
            float _S840 = Rng_next_0(&rng_6);

#line 2877
            thread HairParams_0 _S841 = hp_3;

#line 2874
            thread float hairPdf_0;
            thread float3 hairW_0;
            thread int pSel_3;

#line 2876
            float3 _S842 = sampleHairBsdf_0(&_S841, woF_2, _S837, _S838, _S839, _S840, &hairPdf_0, &hairW_0, &pSel_3);

            float3 wiW_0 = normalize(float3(_S842.x)  * uAxis_0 + float3(_S842.y)  * vAxis_0 + float3(_S842.z)  * wAxis_0);
            float3 thr_3 = thr_1 * hairW_0;

            if(depth_5 >= (kernelContext_54->params_0)[int(82)])
            {
                float pr_2 = clamp(max(thr_3.x, max(thr_3.y, thr_3.z)), 0.05000000074505806f, 0.94999998807907104f);
                float _S843 = Rng_next_0(&rng_6);

#line 2884
                if(_S843 >= pr_2)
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
            st_2->rng_0 = (&rng_6)->state_0;
            st_2->qPrev_0 = hairPdf_0;
            st_2->misPrev_0 = true;
            if(pSel_3 == int(0))
            {

#line 2898
                cls_6 = 1U;

#line 2898
            }
            else
            {

#line 2898
                cls_6 = 2U;

#line 2898
            }

#line 2898
            st_2->cls_0 = cls_6;
            st_2->prevInst_0 = _S670 + 1U;
            return true;
        }
        if(transmissionCompiled_0)
        {

#line 2902
            hTMax_0 = kernelContext_54->materials_0[mi_3 + 21U];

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
            _S733 = hTMax_0 > 0.0f;

#line 2903
        }
        else
        {

#line 2903
            _S733 = false;

#line 2903
        }

#line 2903
        if(_S733)
        {

#line 2903
            _S734 = wB_0 > 0.0f;

#line 2903
        }
        else
        {

#line 2903
            _S734 = false;

#line 2903
        }

#line 2903
        float lambda_2;

#line 2903
        if(_S734)
        {

#line 2909
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_54->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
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
            float _S844 = hTMax_1;

#line 2001
            hTMax_1 = dispersiveIor_0(ior_4, hTMax_0, hTMax_1);

#line 2001
            lambda_2 = _S844;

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
        if(_S709)
        {

#line 2920
            _S735 = st_2->gi_0;

#line 2920
        }
        else
        {

#line 2920
            _S735 = false;

#line 2920
        }

#line 2920
        if(_S735)
        {

#line 2920
            _S736 = wB_0 > 0.0f;

#line 2920
        }
        else
        {

#line 2920
            _S736 = false;

#line 2920
        }

#line 2920
        if(_S736)
        {

#line 2921
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2920
        }

        float _S845 = max(rough_2 * rough_2, 0.0010000000474974513f);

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
            sss_0 = clamp(kernelContext_54->materials_0[mi_3 + 24U] * texSssMul_0, 0.0f, 1.0f);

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
            hDir_0 = float3(kernelContext_54->materials_0[mi_3 + 25U], kernelContext_54->materials_0[mi_3 + 26U], kernelContext_54->materials_0[mi_3 + 27U]);

#line 2926
        }
        else
        {

#line 2926
            hDir_0 = _S620;

#line 2926
        }
        float _S846 = max(hDir_0.x, max(hDir_0.y, hDir_0.z));
        if(sssCompiled_0)
        {

#line 2928
            _S737 = outside_1;

#line 2928
        }
        else
        {

#line 2928
            _S737 = false;

#line 2928
        }

#line 2928
        if(_S737)
        {

#line 2928
            _S738 = sss_0 > 0.0010000000474974513f;

#line 2928
        }
        else
        {

#line 2928
            _S738 = false;

#line 2928
        }

#line 2928
        if(_S738)
        {

#line 2928
            _S739 = _S846 > 9.9999997473787516e-06f;

#line 2928
        }
        else
        {

#line 2928
            _S739 = false;

#line 2928
        }

#line 2928
        if(_S739)
        {

#line 2928
            _S740 = metallic_5 < 0.99900001287460327f;

#line 2928
        }
        else
        {

#line 2928
            _S740 = false;

#line 2928
        }

#line 2928
        if(_S740)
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
            _S741 = aniso_0 > 9.9999997473787516e-05f;

#line 2934
        }
        else
        {

#line 2934
            _S741 = false;

#line 2934
        }

#line 2934
        float alphaX_1;

#line 2934
        float2 qLobe_0;

#line 2934
        if(_S741)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_21 * float3(dot(n_21, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S847 = normalize(tg_4);

#line 2941
                    T_2 = _S847;
                    B_2 = cross(n_21, _S847);

#line 2939
                }
                else
                {

#line 2946
                    basis_0(n_21, &T_2, &B_2);

#line 2939
                }

#line 2936
            }
            else
            {

#line 2951
                basis_0(n_21, &T_2, &B_2);

#line 2936
            }

#line 2953
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S848 = float2(cs_1, sn_0);
            if(k_8 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S849 = mapDir_1.x;

#line 2963
                    float _S850 = mapDir_1.y;

#line 2963
                    qLobe_0 = float2(cs_1 * _S849 - sn_0 * _S850, sn_0 * _S849 + cs_1 * _S850);

#line 2960
                }
                else
                {

#line 2960
                    qLobe_0 = _S848;

#line 2960
                }

#line 2960
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2956
            }
            else
            {

#line 2956
                qLobe_0 = _S848;

#line 2956
                alphaX_1 = aniso_0;

#line 2956
            }

#line 2967
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_21, tRot_0);

#line 2969
            alphaX_1 = max(mix(_S845, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2934
        }
        else
        {

#line 2975
            basis_0(n_21, &T_2, &B_2);

#line 2975
            alphaX_1 = _S845;

#line 2934
        }

#line 2977
        float _S851 = max(dot(wo_2, n_21), 9.9999997473787516e-05f);

#line 2977
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S851);
        float fSel_1 = fresnelDielectric_0(_S851, hTMax_1);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_5 = albedo_6;
        (&surf_3)->metallic_4 = metallic_5;
        (&surf_3)->alpha_5 = _S845;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S845;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_3 = hTMax_1;
        (&surf_3)->eta_3 = eta_4;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S845 * _S845));
        if(kernelContext_54->params_0[int(29)] != 0U)
        {

#line 2990
            _S742 = wB_0 < 1.0f;

#line 2990
        }
        else
        {

#line 2990
            _S742 = false;

#line 2990
        }

#line 2990
        float _S852;
        if(_S742)
        {

#line 2991
            float _S853 = ggxAlbedo_0(_S851, alphaEff_0, kernelContext_54);

#line 2991
            _S852 = fSel_1 * _S853;

#line 2991
        }
        else
        {

#line 2991
            _S852 = fSel_1;

#line 2991
        }

#line 2990
        (&surf_3)->fSelEval_0 = _S852;

#line 2995
        (&surf_3)->tComp_0 = 1.0f;
        if(transmissionCompiled_0)
        {

#line 2996
            _S743 = kernelContext_54->params_0[int(29)] != 0U;

#line 2996
        }
        else
        {

#line 2996
            _S743 = false;

#line 2996
        }

#line 2996
        bool _S854;

#line 2996
        if(_S743)
        {

#line 2996
            _S854 = wB_0 > 0.0f;

#line 2996
        }
        else
        {

#line 2996
            _S854 = false;

#line 2996
        }

#line 2996
        bool _S855;

#line 2996
        if(_S854)
        {

#line 2996
            _S855 = rough_2 > 0.0f;

#line 2996
        }
        else
        {

#line 2996
            _S855 = false;

#line 2996
        }

#line 2996
        if(_S855)
        {

#line 2996
            float _S856 = dielectricAlbedo_0(_S851, rough_2, hTMax_1, outside_1, kernelContext_54);
            (&surf_3)->tComp_0 = 1.0f / max(_S856, 0.10000000149011612f);

#line 2996
        }

#line 2996
        bool _S857;

#line 2996
        bool _S858;

#line 2996
        bool _S859;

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
        float3 p_39;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 3002
                coatF_0 = clamp(kernelContext_54->materials_0[mi_3 + 15U] * texCoatMul_0, 0.0f, 1.0f);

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
            float coatR_0 = clamp(kernelContext_54->materials_0[mi_3 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S851, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_54->params_0[int(29)] != 0U)
            {

#line 3007
                _S857 = ((&surf_3)->coat_1) > 0.0f;

#line 3007
            }
            else
            {

#line 3007
                _S857 = false;

#line 3007
            }
            if(_S857)
            {

#line 3008
                float _S860 = ggxAlbedo_0(_S851, (&surf_3)->coatAlpha_0, kernelContext_54);

#line 3008
                aoIndirect_0 = (&surf_3)->coatP_0 * _S860;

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
                p_39 = float3(kernelContext_54->materials_0[mi_3 + 18U], kernelContext_54->materials_0[mi_3 + 19U], kernelContext_54->materials_0[mi_3 + 20U]) * texSheenColMul_0;

#line 3010
            }
            else
            {

#line 3010
                p_39 = _S620;

#line 3010
            }

#line 3010
            (&surf_3)->sheenColor_0 = p_39;
            float _S861 = max(p_39.x, max(p_39.y, p_39.z));
            float _S862 = max(kernelContext_54->materials_0[mi_3 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S862 * _S862;
            if(_S861 > 0.0f)
            {

#line 3014
                float _S863 = sheenAlbedo_0(_S851, _S862, kernelContext_54);

#line 3014
                transmission_2 = _S861 * _S863;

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
                pSssBranch_0 = clamp(kernelContext_54->materials_0[mi_3 + 42U] * texIridMul_0, 0.0f, 1.0f);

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
            (&surf_3)->iridescenceIor_0 = max(kernelContext_54->materials_0[mi_3 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_54->materials_0[mi_3 + 44U], kernelContext_54->materials_0[mi_3 + 45U], texIridThickVal_0);
            if(pSssBranch_0 > 0.0f)
            {

#line 3018
                _S858 = metallic_5 < 1.0f;

#line 3018
            }
            else
            {

#line 3018
                _S858 = false;

#line 3018
            }

#line 3018
            if(_S858)
            {

#line 3018
                _S859 = wB_0 < 1.0f;

#line 3018
            }
            else
            {

#line 3018
                _S859 = false;

#line 3018
            }

#line 3018
            if(_S859)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S851, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 0.0f, albedo_6);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_54->params_0[int(29)] != 0U)
                {

#line 3024
                    float _S864 = ggxAlbedo_0(_S851, alphaEff_0, kernelContext_54);

#line 3024
                    fSel_2 = fSel_3 * _S864;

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
            (&surf_3)->sheenColor_0 = _S620;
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
        bool _S865 = depth_5 >= 1U;

#line 3043
        if(_S865)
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
            _S857 = sssEff_0 > 0.0f;

#line 3050
        }
        else
        {

#line 3050
            _S857 = false;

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
        if(_S857)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_5) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S866 = Rng_next_0(&rng_6);

#line 3054
            if(_S866 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 3056
                thread float3 ngExit_1;

#line 3056
                thread float3 nExit_1;

#line 3056
                thread float3 rwThr_1;

#line 3056
                bool _S867 = randomWalkSss_0(_S670, hit_1, envCol_0, albedo_6, hDir_0, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_54);
                if(!_S867)
                {

#line 3057
                    lambda_1 = lambda_2;

#line 3057
                    alive_0 = false;

#line 3057
                    thr_1 = hContrib_0;
                    break;
                }

                n_21 = nExit_1;
                float3 _S868 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S869 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_6 = hContrib_0 * rwThr_1;
                albedo_6 = _S728;
                metallic_5 = 0.0f;


                (&surf_3)->albedo_5 = _S728;
                (&surf_3)->metallic_4 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_1 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S620;
                (&surf_3)->iridescence_0 = 0.0f;

#line 3080
                transmission_2 = 0.0f;

#line 3080
                p_39 = _S868;

#line 3080
                woL_8 = _S869;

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
                float _S870 = 1.0f - sssEff_0;
                float _S871 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 3086
                transmission_2 = wB_0;

#line 3086
                p_39 = p_38;

#line 3086
                woL_8 = woL_7;

#line 3086
                pSssBranch_0 = pSssBranch_1;

#line 3086
                diffSurfaceShare_0 = _S870;

#line 3086
                neeSurfaceScale_0 = _S871;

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
            p_39 = p_38;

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
            _S858 = kernelContext_54->params_0[int(44)] != 0U;

#line 3092
        }
        else
        {

#line 3092
            _S858 = false;

#line 3092
        }

#line 3092
        if(_S858)
        {

#line 3092
            _S859 = _S709;

#line 3092
        }
        else
        {

#line 3092
            _S859 = false;

#line 3092
        }

#line 3092
        bool _S872;

#line 3092
        if(_S859)
        {

#line 3092
            _S872 = cls_6 == 0U;

#line 3092
        }
        else
        {

#line 3092
            _S872 = false;

#line 3092
        }

#line 3092
        bool _S873;

#line 3092
        if(_S872)
        {

#line 3092
            _S873 = !st_2->gi_0;

#line 3092
        }
        else
        {

#line 3092
            _S873 = false;

#line 3092
        }

#line 3092
        bool _S874;

#line 3092
        if(_S873)
        {

#line 3092
            bool _S875 = nrcFallback_0(pixel_10, kernelContext_54);

#line 3092
            _S874 = !_S875;

#line 3092
        }
        else
        {

#line 3092
            _S874 = false;

#line 3092
        }

#line 3092
        bool _S876;
        if(_S874)
        {

#line 3093
            _S876 = metallic_5 == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S876 = false;

#line 3093
        }

#line 3093
        bool _S877;

#line 3093
        if(_S876)
        {

#line 3093
            _S877 = transmission_2 == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S877 = false;

#line 3093
        }

#line 3093
        bool _S878;

#line 3093
        if(_S877)
        {

#line 3093
            _S878 = ((&surf_3)->coat_1) == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S878 = false;

#line 3093
        }

#line 3093
        bool _S879;

#line 3093
        if(_S878)
        {

#line 3093
            _S879 = ((&surf_3)->sheenP_0) == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S879 = false;

#line 3093
        }

#line 3093
        bool nrcCut_0;

#line 3093
        if(_S879)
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
        bool _S880;

#line 3099
        if(restirCompiled_0)
        {

#line 3099
            _S880 = _S672;

#line 3099
        }
        else
        {

#line 3099
            _S880 = false;

#line 3099
        }

#line 3099
        bool _S881;

#line 3099
        if(_S880)
        {

#line 3099
            _S881 = kernelContext_54->params_0[int(36)] != 0U;

#line 3099
        }
        else
        {

#line 3099
            _S881 = false;

#line 3099
        }

#line 3099
        bool _S882;

#line 3099
        bool _S883;

#line 3099
        bool _S884;

#line 3099
        bool suits_0;

#line 3099
        bool _S885;

#line 3099
        bool reDI_0;

#line 3099
        bool _S886;

#line 3099
        bool hasGuideCell_0;

#line 3099
        float camDepth_0;

#line 3099
        if(_S881)
        {
            uint objMat_5 = packObjMat_0(_S670 + 1U, kernelContext_54->instances_0[_S723] + 1U);

#line 3101
            float _S887 = pf_0(11U, kernelContext_54);

#line 3101
            float _S888 = pf_0(15U, kernelContext_54);

#line 3101
            float _S889 = pf_0(19U, kernelContext_54);
            float3 camOrg_0 = float3(_S887, _S888, _S889);

#line 3102
            float _S890 = pf_0(10U, kernelContext_54);

#line 3102
            float _S891 = pf_0(14U, kernelContext_54);

#line 3102
            float _S892 = pf_0(18U, kernelContext_54);

            float _S893 = max(dot(p_39 - camOrg_0, - float3(_S890, _S891, _S892)), 0.0f);

#line 3104
            float _S894 = pf_0(3U, kernelContext_54);
            if(_S894 == 0.0f)
            {

#line 3105
                _S882 = transmission_2 == 0.0f;

#line 3105
            }
            else
            {

#line 3105
                _S882 = false;

#line 3105
            }

#line 3105
            if(_S882)
            {

#line 3105
                _S883 = sssEff_0 <= 0.0099999997764825821f;

#line 3105
            }
            else
            {

#line 3105
                _S883 = false;

#line 3105
            }

#line 3105
            if(_S883)
            {

#line 3105
                _S884 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 3105
            }
            else
            {

#line 3105
                _S884 = false;

#line 3105
            }
            if(_S884)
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
                _S885 = (kernelContext_54->params_0[int(36)] & 1U) != 0U;

#line 3107
            }
            else
            {

#line 3107
                _S885 = false;

#line 3107
            }

#line 3107
            if(_S885)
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
                _S886 = (kernelContext_54->params_0[int(36)] & 2U) != 0U;

#line 3109
            }
            else
            {

#line 3109
                _S886 = false;

#line 3109
            }

#line 3109
            if(_S886)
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
                restirGbuffer_0(pixel_10, p_39, n_21, _S893, (&surf_3)->alpha_5, objMat_5, kernelContext_54);


                if(hasGuideCell_0)
                {

#line 3115
                    thread Surface_0 _S895 = surf_3;

#line 3115
                    restirGIPrepare_0(pixel_10, objMat_5, p_39, n_21, _S893, &_S895, T_2, B_2, woL_8, &rng_6, kernelContext_54);

#line 3115
                }

#line 3112
            }
            else
            {

#line 3112
                restirClear_0(pixel_10, kernelContext_54);

#line 3112
            }

#line 3112
            objMat_4 = objMat_5;

#line 3112
            camDepth_0 = _S893;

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
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_54->params_0[int(43)] * 1759714724U);

#line 3122
        uint _S896 = recvMask_0(_S670, kernelContext_54);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_54->params_0[int(114)] & 1U) != 0U)
        {

#line 3129
            if(sssCompiled_0)
            {

#line 3129
                _S882 = pSssBranch_0 > 0.0f;

#line 3129
            }
            else
            {

#line 3129
                _S882 = false;

#line 3129
            }

#line 3129
            _S882 = !_S882;

#line 3129
        }
        else
        {

#line 3129
            _S882 = false;

#line 3129
        }
        if(_S882)
        {

#line 3130
            _S883 = metallic_5 < 0.80000001192092896f;

#line 3130
        }
        else
        {

#line 3130
            _S883 = false;

#line 3130
        }
        if(_S883)
        {

#line 3131
            _S884 = transmission_2 < 0.5f;

#line 3131
        }
        else
        {

#line 3131
            _S884 = false;

#line 3131
        }
        if(_S884)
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
            _S885 = ((&surf_3)->coat_1) == 0.0f;

#line 3133
        }
        else
        {

#line 3133
            _S885 = false;

#line 3133
        }
        if(_S885)
        {

#line 3134
            _S886 = ((&surf_3)->sheenP_0) == 0.0f;

#line 3134
        }
        else
        {

#line 3134
            _S886 = false;

#line 3134
        }

#line 3128
        if(_S886)
        {

#line 3136
            uint readHalf_1 = (kernelContext_54->params_0[int(114)] >> 1U) & 1U;

#line 3136
            float _S897 = pf_0(115U, kernelContext_54);
            bool _S898 = guideLookup_0(guideGrid_1, readHalf_1, p_39, _S897, &gCellBase_0, &gTotalW_0);

#line 3137
            hasGuideCell_0 = _S898;

#line 3128
        }
        else
        {

#line 3128
            hasGuideCell_0 = false;

#line 3128
        }

#line 3128
        bool _S899;

#line 3140
        if(!alive_0)
        {

#line 3140
            _S899 = !reDI_0;

#line 3140
        }
        else
        {

#line 3140
            _S899 = false;

#line 3140
        }

#line 3140
        bool _S900;

#line 3140
        bool guidedUsed_0;

#line 3140
        bool refracted_0;

#line 3140
        bool _S901;

#line 3140
        bool ok_0;

#line 3140
        bool ok_1;

#line 3140
        bool refracted_1;

#line 3140
        bool haveShadow_0;

#line 3140
        bool _S902;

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
        uint cls_7;

#line 3140
        if(_S899)
        {


            uint treeNodes_1 = kernelContext_54->params_0[int(111)];
            uint distantCount_2 = kernelContext_54->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_21);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 3148
                _S900 = transmission_2 > 0.0f;

#line 3148
            }
            else
            {

#line 3148
                _S900 = false;

#line 3148
            }

#line 3148
            if(_S900)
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
                refracted_0 = _S845 >= 0.0020000000949949026f;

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
                float _S903 = lightTreeImportance_0(treeBase_5, 0U, p_39, nTree_0, refracted_0, kernelContext_54);

#line 3151
                qFinal_0 = _S903;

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
                    if(li_0 < _S625)
                    {
                    }
                    else
                    {

#line 3155
                        break;
                    }
                    uint o_18 = li_0 * 20U;
                    if(kernelContext_54->lights_0[o_18] != 1U)
                    {

#line 3158
                        _S901 = true;

#line 3158
                    }
                    else
                    {

#line 3158
                        _S901 = (kernelContext_54->lights_0[o_18 + 14U] & _S896) == 0U;

#line 3158
                    }

#line 3158
                    if(_S901)
                    {

#line 3159
                        li_0 = li_0 + 1U;

#line 3155
                        continue;
                    }



                    float3 col_4 = float3((as_type<float>((kernelContext_54->lights_0[o_18 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_18 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_18 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_18 + 7U])))));
                    if(refracted_0)
                    {

#line 3162
                        wEnv_0 = max(abs(dot(n_21, dWi_0)), 0.10000000149011612f);

#line 3162
                    }
                    else
                    {

#line 3162
                        wEnv_0 = max(dot(n_21, dWi_0), 0.0f);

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
                float _S904 = pf_0(112U, kernelContext_54);

#line 3166
                wEnv_0 = max(_S904, 9.9999997473787516e-05f);

#line 3166
            }
            else
            {

#line 3166
                wEnv_0 = 0.0f;

#line 3166
            }

            float wSum_2 = qFinal_0 + wDistant_0 + wEnv_0;



            bool _S905 = wSum_2 > 0.0f;

#line 3172
            if(_S905)
            {
                float pTree_3 = qFinal_0 / wSum_2;
                float pDistant_3 = wDistant_0 / wSum_2;
                float pEnvCat_3 = wEnv_0 / wSum_2;

                bool _S906 = qFinal_0 > 0.0f;

#line 3178
                if(_S906)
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
                bool _S907 = wDistant_0 > 0.0f;

#line 3178
                if(_S907)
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
                uint _S908 = li_0 + lobeCls_0;

#line 3178
                bool _S909 = wEnv_0 > 0.0f;

#line 3178
                if(_S909)
                {

#line 3178
                    cls_7 = 1U;

#line 3178
                }
                else
                {

#line 3178
                    cls_7 = 0U;

#line 3178
                }

#line 3178
                uint nActive_2 = _S908 + cls_7;
                if(nActive_2 > 1U)
                {

                    float freeMass_2 = 1.0f - 0.15000000596046448f * float(nActive_2);
                    if(_S906)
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
                    if(_S907)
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
                    if(_S909)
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
                    float _S910 = pEnvCat_1;

#line 3184
                    pEnvCat_1 = pDistant_1;

#line 3184
                    pDistant_1 = _S910;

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

            if(_S905)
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
                    bool _S911 = lightTreeSample_0(treeBase_5, p_39, nTree_0, refracted_0, ue_1, &taggedId_3, &leafPdf_2, kernelContext_54);
                    if(_S911)
                    {

#line 3208
                        _S901 = leafPdf_2 > 0.0f;

#line 3208
                    }
                    else
                    {

#line 3208
                        _S901 = false;

#line 3208
                    }

#line 3208
                    if(_S901)
                    {
                        float selPdf_2 = pTree_1 * leafPdf_2;
                        if((taggedId_3 & 2147483648U) != 0U)
                        {


                            uint o_19 = (taggedId_3 & 2147483647U) * 20U;
                            if((kernelContext_54->lights_0[o_19 + 14U] & _S896) != 0U)
                            {
                                float3 col_5 = float3((as_type<float>((kernelContext_54->lights_0[o_19 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_19 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_19 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_19 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_54->lights_0[o_19 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_19 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_19 + 7U]))));
                                float lRadius_1 = (as_type<float>((kernelContext_54->lights_0[o_19 + 16U])));
                                float3 toL_5 = vec_0 - p_39;
                                float _S912 = max(dot(toL_5, toL_5), 9.99999993922529029e-09f);
                                float dist_10 = sqrt(_S912);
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
                                    float _S913 = Rng_next_0(&rng_6);

#line 3227
                                    float r_13 = lRadius_1 * sqrt(_S913);
                                    float _S914 = Rng_next_0(&rng_6);

#line 3228
                                    float phi_11 = 6.2831854820251465f * _S914;
                                    thread float3 lt_1;

#line 3229
                                    thread float3 lb_1;
                                    basis_0(wi_14, &lt_1, &lb_1);

                                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_11))  + lb_1 * float3(sin(phi_11)) ) * float3(r_13)  - p_39;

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
                                float3 li_1 = col_5 / float3((_S912 * selPdf_2)) ;
                                uint _S915 = o_19 + 15U;

#line 3238
                                if(kernelContext_54->lights_0[_S915] != 0U)
                                {

#line 3238
                                    float _S916 = iesFactor_0(kernelContext_54->lights_0[_S915] - 1U, - sTr_1, kernelContext_54);

#line 3238
                                    w_16 = li_1 * float3(_S916) ;

#line 3238
                                }
                                else
                                {

#line 3238
                                    w_16 = li_1;

#line 3238
                                }

                                if(kernelContext_54->lights_0[o_19] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_54->lights_0[o_19 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_19 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_19 + 10U])))), - sTr_1) * (as_type<float>((kernelContext_54->lights_0[o_19 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_19 + 12U]))));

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
                                float c_17 = dot(n_21, sTr_1);

#line 3246
                                float3 sContrib_0;
                                if(c_17 > 0.0f)
                                {
                                    float3 _S917 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_17);

#line 3249
                                    thread Surface_0 _S918 = surf_3;

#line 3249
                                    Lobes_0 _S919 = evalLobes_0(&_S918, woL_8, _S917, kernelContext_54);

#line 3249
                                    thread Lobes_0 l_5 = _S919;
                                    float3 _S920 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3250
                                    (&l_5)->diffuse_0 = _S920;
                                    float3 contrib_3 = thr_5 * (_S920 + (&l_5)->specular_1) * wiL_7 * float3(neeSurfaceScale_0) ;
                                    bool _S921 = any(contrib_3 > _S785);

#line 3252
                                    if(_S921)
                                    {



                                        float _S922 = dist_9 - 0.0010000000474974513f;

#line 3257
                                        sDir_0 = sTr_1;

#line 3257
                                        sTMax_0 = _S922;

#line 3257
                                        w_17 = contrib_3;

#line 3252
                                    }
                                    else
                                    {

#line 3252
                                        sDir_0 = _S620;

#line 3252
                                        sTMax_0 = 0.0f;

#line 3252
                                        w_17 = _S620;

#line 3252
                                    }

#line 3200
                                    float3 _S923 = w_17;

#line 3200
                                    ok_1 = _S921;

#line 3200
                                    w_17 = p_39;

#line 3200
                                    sContrib_0 = _S923;

#line 3200
                                    sCls_0 = cls_6;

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
                                        float3 _S924 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_17);

#line 3263
                                        thread Surface_0 _S925 = surf_3;

#line 3263
                                        float3 _S926 = evalTransmissive_0(&_S925, woL_8, _S924);
                                        float3 ct_0 = thr_5 * _S926 * wiL_7 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S785))
                                        {

                                            float3 _S927 = offsetRayT_0(hit_2, - ng_2, _S687);

                                            float _S928 = dist_9 - 0.0010000000474974513f;

                                            if(_S672)
                                            {

#line 3272
                                                li_0 = 2U;

#line 3272
                                            }
                                            else
                                            {

#line 3272
                                                li_0 = cls_6;

#line 3272
                                            }

#line 3272
                                            haveShadow_0 = true;

#line 3272
                                            w_17 = _S927;

#line 3272
                                            sDir_0 = sTr_1;

#line 3272
                                            sTMax_0 = _S928;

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
                                            w_17 = p_39;

#line 3265
                                            sDir_0 = _S620;

#line 3265
                                            sTMax_0 = 0.0f;

#line 3265
                                            sContrib_0 = _S620;

#line 3265
                                            sCls_0 = cls_6;

#line 3265
                                        }

#line 3261
                                    }
                                    else
                                    {

#line 3261
                                        haveShadow_0 = false;

#line 3261
                                        w_17 = p_39;

#line 3261
                                        sDir_0 = _S620;

#line 3261
                                        sTMax_0 = 0.0f;

#line 3261
                                        sContrib_0 = _S620;

#line 3261
                                        sCls_0 = cls_6;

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
                                w_16 = p_39;

#line 3216
                                wiL_7 = _S620;

#line 3216
                                sTMax_0 = 0.0f;

#line 3216
                                w_17 = _S620;

#line 3216
                                sCls_0 = cls_6;

#line 3216
                            }

#line 3211
                        }
                        else
                        {

#line 3280
                            uint e_6 = taggedId_3 * 16U;

                            if(depth_5 < 2U)
                            {

#line 3282
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_5 * 2U);

#line 3282
                            }
                            else
                            {

#line 3283
                                float _S929 = Rng_next_0(&rng_6);

#line 3283
                                float _S930 = Rng_next_0(&rng_6);

#line 3283
                                qLobe_0 = float2(_S929, _S930);

#line 3282
                            }

                            float su_3 = sqrt(qLobe_0.x);
                            float3 a_16 = float3(kernelContext_54->emitters_0[e_6], kernelContext_54->emitters_0[e_6 + 1U], kernelContext_54->emitters_0[e_6 + 2U]);
                            float3 b_11 = float3(kernelContext_54->emitters_0[e_6 + 3U], kernelContext_54->emitters_0[e_6 + 4U], kernelContext_54->emitters_0[e_6 + 5U]);
                            float3 cVert_0 = float3(kernelContext_54->emitters_0[e_6 + 6U], kernelContext_54->emitters_0[e_6 + 7U], kernelContext_54->emitters_0[e_6 + 8U]);
                            float _S931 = qLobe_0.y;

                            float3 toL_6 = a_16 * float3((1.0f - su_3))  + b_11 * float3((su_3 * (1.0f - _S931)))  + cVert_0 * float3((su_3 * _S931))  - p_39;
                            float d2_3 = dot(toL_6, toL_6);
                            float dist_12 = sqrt(max(d2_3, 9.999999960041972e-13f));
                            float3 wi_15 = toL_6 / float3(dist_12) ;
                            float cosi_5 = dot(n_21, wi_15);
                            float cosl_3 = abs(dot(normalize(cross(b_11 - a_16, cVert_0 - a_16)), - wi_15));
                            float sp_3 = areaSpreadFactor_0(cosl_3, kernelContext_54->emitters_0[e_6 + 15U]);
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
                                refracted_1 = ((as_type<uint>((kernelContext_54->emitters_0[e_6 + 14U]))) & _S896) != 0U;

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
                                float pl_8 = selPdf_2 * d2_3 / (max(kernelContext_54->emitters_0[e_6 + 12U], 1.00000000317107685e-30f) * cosl_3);
                                float3 wiL_8 = float3(dot(wi_15, T_2), dot(wi_15, B_2), cosi_5);

#line 3300
                                thread Surface_0 _S932 = surf_3;

#line 3300
                                float _S933 = reflectivePdf_0(&_S932, woL_8, wiL_8);


                                if(hasGuideCell_0)
                                {

#line 3304
                                    float _S934 = 0.5f * _S933;

#line 3304
                                    float _S935 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_15);

#line 3304
                                    dist_9 = _S934 + 0.5f * _S935;

#line 3303
                                }
                                else
                                {

#line 3303
                                    dist_9 = _S933;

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
                                    float _S936 = pl_8 * pl_8;

#line 3306
                                    accW_1 = _S936 / max(_S936 + dist_9 * dist_9, 1.00000000317107685e-30f);

#line 3306
                                }
                                float3 leE_2 = float3(kernelContext_54->emitters_0[e_6 + 9U], kernelContext_54->emitters_0[e_6 + 10U], kernelContext_54->emitters_0[e_6 + 11U]) * float3(sp_3) ;

#line 3307
                                thread Surface_0 _S937 = surf_3;

#line 3307
                                Lobes_0 _S938 = evalLobes_0(&_S937, woL_8, wiL_8, kernelContext_54);
                                thread Lobes_0 l_6 = _S938;
                                float3 _S939 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3309
                                (&l_6)->diffuse_0 = _S939;
                                float3 contrib_4 = thr_5 * (_S939 + (&l_6)->specular_1) * leE_2 * float3((accW_1 * neeSurfaceScale_0 / max(pl_8, 1.00000000317107685e-30f))) ;
                                bool _S940 = any(contrib_4 > _S785);

#line 3311
                                if(_S940)
                                {



                                    float _S941 = dist_12 * 0.99900001287460327f;

#line 3316
                                    wiL_7 = wi_15;

#line 3316
                                    sTMax_0 = _S941;

#line 3316
                                    w_17 = contrib_4;

#line 3311
                                }
                                else
                                {

#line 3311
                                    wiL_7 = _S620;

#line 3311
                                    sTMax_0 = 0.0f;

#line 3311
                                    w_17 = _S620;

#line 3311
                                }

#line 3311
                                haveShadow_0 = _S940;

#line 3297
                            }
                            else
                            {

#line 3297
                                haveShadow_0 = false;

#line 3297
                                wiL_7 = _S620;

#line 3297
                                sTMax_0 = 0.0f;

#line 3297
                                w_17 = _S620;

#line 3297
                            }

#line 3297
                            ok_1 = haveShadow_0;

#line 3297
                            w_16 = p_39;

#line 3297
                            sCls_0 = cls_6;

#line 3211
                        }

#line 3208
                    }
                    else
                    {

#line 3208
                        ok_1 = false;

#line 3208
                        w_16 = p_39;

#line 3208
                        wiL_7 = _S620;

#line 3208
                        sTMax_0 = 0.0f;

#line 3208
                        w_17 = _S620;

#line 3208
                        sCls_0 = cls_6;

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

                        float _S942 = Rng_next_0(&rng_6);

#line 3326
                        float _S943 = _S942 * wDistant_0;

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
                            if(lobeCls_0 < _S625)
                            {
                            }
                            else
                            {

#line 3330
                                chosenW_0 = dist_9;

#line 3330
                                cls_7 = li_0;

#line 3330
                                break;
                            }
                            uint o_20 = lobeCls_0 * 20U;
                            if(kernelContext_54->lights_0[o_20] != 1U)
                            {

#line 3333
                                _S901 = true;

#line 3333
                            }
                            else
                            {

#line 3333
                                _S901 = (kernelContext_54->lights_0[o_20 + 14U] & _S896) == 0U;

#line 3333
                            }

#line 3333
                            if(_S901)
                            {

#line 3334
                                lobeCls_0 = lobeCls_0 + 1U;

#line 3330
                                continue;
                            }



                            float3 col_6 = float3((as_type<float>((kernelContext_54->lights_0[o_20 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_20 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_20 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_20 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_20 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_20 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_20 + 7U])))));
                            if(refracted_0)
                            {

#line 3337
                                chosenW_0 = max(abs(dot(n_21, dWi_1)), 0.10000000149011612f);

#line 3337
                            }
                            else
                            {

#line 3337
                                chosenW_0 = max(dot(n_21, dWi_1), 0.0f);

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


                            if(_S943 <= accW_3)
                            {

#line 3344
                                chosenW_0 = w_18;

#line 3344
                                cls_7 = lobeCls_0;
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
                            uint o_21 = cls_7 * 20U;
                            float selPdf_3 = pDistant_1 * (chosenW_0 / wDistant_0);
                            float3 col_7 = float3((as_type<float>((kernelContext_54->lights_0[o_21 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_21 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_21 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_21 + 4U])))) ;
                            float3 wi_16 = - normalize(float3((as_type<float>((kernelContext_54->lights_0[o_21 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_21 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_21 + 7U])))));
                            float lRadius_2 = (as_type<float>((kernelContext_54->lights_0[o_21 + 16U])));
                            if(lRadius_2 > 9.9999997473787516e-06f)
                            {
                                float cosMax_1 = cos(min(lRadius_2, 1.5697963237762451f));
                                float _S944 = Rng_next_0(&rng_6);

#line 3357
                                float cosT_5 = mix(cosMax_1, 1.0f, _S944);
                                float sinT_2 = sqrt(max(1.0f - cosT_5 * cosT_5, 0.0f));
                                float _S945 = Rng_next_0(&rng_6);

#line 3359
                                float phi_12 = 6.2831854820251465f * _S945;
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
                            float c_18 = dot(n_21, sTr_1);
                            if(c_18 > 0.0f)
                            {
                                float3 _S946 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_18);

#line 3368
                                thread Surface_0 _S947 = surf_3;

#line 3368
                                Lobes_0 _S948 = evalLobes_0(&_S947, woL_8, _S946, kernelContext_54);

#line 3368
                                thread Lobes_0 l_7 = _S948;
                                float3 _S949 = (&l_7)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3369
                                (&l_7)->diffuse_0 = _S949;
                                float3 contrib_5 = thr_5 * (_S949 + (&l_7)->specular_1) * li_2 * float3(neeSurfaceScale_0) ;
                                bool _S950 = any(contrib_5 > _S785);

#line 3371
                                if(_S950)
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
                                    wiL_7 = _S620;

#line 3371
                                    sTMax_0 = 0.0f;

#line 3371
                                    w_16 = _S620;

#line 3371
                                }

#line 3200
                                float3 _S951 = w_16;

#line 3200
                                ok_1 = _S950;

#line 3200
                                w_16 = p_39;

#line 3200
                                w_17 = _S951;

#line 3200
                                sCls_0 = cls_6;

#line 3366
                            }
                            else
                            {

#line 3380
                                if(refracted_0)
                                {

#line 3380
                                    _S901 = (dot(ng_2, sTr_1)) < 0.0f;

#line 3380
                                }
                                else
                                {

#line 3380
                                    _S901 = false;

#line 3380
                                }

#line 3380
                                if(_S901)
                                {
                                    float3 _S952 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_18);

#line 3382
                                    thread Surface_0 _S953 = surf_3;

#line 3382
                                    float3 _S954 = evalTransmissive_0(&_S953, woL_8, _S952);
                                    float3 ct_1 = thr_5 * _S954 * li_2 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S785))
                                    {

                                        float3 _S955 = offsetRayT_0(hit_2, - ng_2, _S687);



                                        if(_S672)
                                        {

#line 3391
                                            sCls_0 = 2U;

#line 3391
                                        }
                                        else
                                        {

#line 3391
                                            sCls_0 = cls_6;

#line 3391
                                        }

#line 3391
                                        ok_1 = true;

#line 3391
                                        w_16 = _S955;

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
                                        w_16 = p_39;

#line 3384
                                        wiL_7 = _S620;

#line 3384
                                        sTMax_0 = 0.0f;

#line 3384
                                        w_17 = _S620;

#line 3384
                                        sCls_0 = cls_6;

#line 3384
                                    }

#line 3380
                                }
                                else
                                {

#line 3380
                                    ok_1 = false;

#line 3380
                                    w_16 = p_39;

#line 3380
                                    wiL_7 = _S620;

#line 3380
                                    sTMax_0 = 0.0f;

#line 3380
                                    w_17 = _S620;

#line 3380
                                    sCls_0 = cls_6;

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
                            w_16 = p_39;

#line 3347
                            wiL_7 = _S620;

#line 3347
                            sTMax_0 = 0.0f;

#line 3347
                            w_17 = _S620;

#line 3347
                            sCls_0 = cls_6;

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
                            _S901 = pEnvCat_1 > 0.0f;

#line 3396
                        }
                        else
                        {

#line 3396
                            _S901 = false;

#line 3396
                        }

#line 3396
                        if(_S901)
                        {

                            if(depth_5 < 2U)
                            {

#line 3399
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_5 * 2U);

#line 3399
                            }
                            else
                            {

#line 3400
                                float _S956 = Rng_next_0(&rng_6);

#line 3400
                                float _S957 = Rng_next_0(&rng_6);

#line 3400
                                qLobe_0 = float2(_S956, _S957);

#line 3399
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_2;
                            thread float3 leE_3;

#line 3404
                            float3 _S958 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_2, &leE_3, kernelContext_54);

                            float cosi_6 = dot(n_21, _S958);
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
                                float3 wiL_9 = float3(dot(_S958, T_2), dot(_S958, B_2), cosi_6);

#line 3410
                                thread Surface_0 _S959 = surf_3;

#line 3410
                                float _S960 = reflectivePdf_0(&_S959, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 3414
                                    float _S961 = 0.5f * _S960;

#line 3414
                                    float _S962 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S958);

#line 3414
                                    dist_9 = _S961 + 0.5f * _S962;

#line 3413
                                }
                                else
                                {

#line 3413
                                    dist_9 = _S960;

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
                                    float _S963 = pl_9 * pl_9;

#line 3416
                                    accW_1 = _S963 / max(_S963 + dist_9 * dist_9, 1.00000000317107685e-30f);

#line 3416
                                }

#line 3416
                                thread Surface_0 _S964 = surf_3;

#line 3416
                                Lobes_0 _S965 = evalLobes_0(&_S964, woL_8, wiL_9, kernelContext_54);
                                thread Lobes_0 l_8 = _S965;
                                if(_S672)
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
                                float3 _S966 = (&l_8)->diffuse_0 * float3((diffSurfaceShare_0 * chosenW_0)) ;

#line 3418
                                (&l_8)->diffuse_0 = _S966;
                                float3 contrib_6 = thr_5 * (_S966 + (&l_8)->specular_1) * leE_3 * float3((accW_1 * neeSurfaceScale_0 / max(pl_9, 1.00000000317107685e-30f))) ;
                                bool _S967 = any(contrib_6 > _S785);

#line 3420
                                if(_S967)
                                {

#line 3420
                                    sTr_1 = _S958;

#line 3420
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 3420
                                    w_16 = contrib_6;

#line 3420
                                }
                                else
                                {

#line 3420
                                    sTr_1 = _S620;

#line 3420
                                    sTMax_0 = 0.0f;

#line 3420
                                    w_16 = _S620;

#line 3420
                                }

#line 3420
                                ok_1 = _S967;

#line 3407
                            }
                            else
                            {

#line 3407
                                ok_1 = false;

#line 3407
                                sTr_1 = _S620;

#line 3407
                                sTMax_0 = 0.0f;

#line 3407
                                w_16 = _S620;

#line 3407
                            }

#line 3396
                        }
                        else
                        {

#line 3396
                            ok_1 = false;

#line 3396
                            sTr_1 = _S620;

#line 3396
                            sTMax_0 = 0.0f;

#line 3396
                            w_16 = _S620;

#line 3396
                        }

#line 3200
                        float3 _S968 = w_16;

#line 3200
                        w_16 = p_39;

#line 3200
                        wiL_7 = sTr_1;

#line 3200
                        w_17 = _S968;

#line 3200
                        sCls_0 = cls_6;

#line 3323
                    }

#line 3203
                }

#line 3431
                if(!deferredShadowCompiled_0)
                {

#line 3431
                    _S901 = _S672;

#line 3431
                }
                else
                {

#line 3431
                    _S901 = false;

#line 3431
                }

#line 3431
                if(_S901)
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
                    if(kernelContext_54->params_0[int(42)] != 0U)
                    {

#line 3437
                        vAxis_0 = _S620;

#line 3437
                    }
                    else
                    {

#line 3438
                        if(hasEnv_0)
                        {

#line 3438
                            float3 _S969 = envRadianceBilinear_0(dir_12, kernelContext_54);

#line 3438
                            thr_1 = _S969;

#line 3438
                        }
                        else
                        {

#line 3438
                            thr_1 = _S620;

#line 3438
                        }

#line 3438
                        vAxis_0 = _S624 + thr_1;

#line 3437
                    }


                    if(ok_1)
                    {

#line 3440
                        float3 _S970 = shadowTransmittance_0(w_16, wiL_7, sTMax_0, kernelContext_54);



                        if(volumesCompiled_0)
                        {

#line 3444
                            alive_0 = kernelContext_54->params_0[int(116)] > 0U;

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
                            alive_0 = any(_S970 > _S785);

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
                            float _S971 = volumeRatioTransmittanceAll_0(sceneExt_9, kernelContext_54->params_0[int(116)], kernelContext_54->params_0[int(117)], w_16, wiL_7, sTMax_0, &(&rng_6)->state_0);

#line 3445
                            sTr_1 = _S970 * float3(_S971) ;

#line 3444
                        }
                        else
                        {

#line 3444
                            sTr_1 = _S970;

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
                    Parts_add_0(&st_2->parts_0, 0U, 0U, vAxis_0 * float3(envPickP_0) , kernelContext_54);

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
                        shadowOut_0->org_9 = w_16;
                        shadowOut_0->tmax_2 = sTMax_0;
                        shadowOut_0->dir_11 = wiL_7;

#line 3462
                        float3 _S972 = clampIndirect_0(depth_5, w_17, kernelContext_54);
                        shadowOut_0->contrib_2 = _S972;

#line 3457
                    }
                    else
                    {

#line 3457
                        float3 _S973 = shadowTransmittance_0(w_16, wiL_7, sTMax_0, kernelContext_54);

#line 3469
                        if(volumesCompiled_0)
                        {

#line 3469
                            refracted_1 = kernelContext_54->params_0[int(116)] > 0U;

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
                            haveShadow_0 = any(_S973 > _S785);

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
                            float _S974 = volumeRatioTransmittanceAll_0(sceneExt_9, kernelContext_54->params_0[int(116)], kernelContext_54->params_0[int(117)], w_16, wiL_7, sTMax_0, &(&rng_6)->state_0);

#line 3470
                            sTr_1 = _S973 * float3(_S974) ;

#line 3469
                        }
                        else
                        {

#line 3469
                            sTr_1 = _S973;

#line 3469
                        }


                        if(any(sTr_1 > _S785))
                        {
                            float3 litContrib_0 = w_17 * sTr_1;

#line 3474
                            Parts_add_0(&st_2->parts_0, depth_5, sCls_0, litContrib_0, kernelContext_54);


                            if(_S865)
                            {

#line 3477
                                _S902 = (kernelContext_54->params_0[int(114)] & 4U) != 0U;

#line 3477
                            }
                            else
                            {

#line 3477
                                _S902 = false;

#line 3477
                            }

#line 3477
                            bool _S975;

#line 3477
                            if(_S902)
                            {

#line 3477
                                _S975 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 3477
                            }
                            else
                            {

#line 3477
                                _S975 = false;

#line 3477
                            }

#line 3477
                            if(_S975)
                            {
                                uint writeHalf_3 = ((kernelContext_54->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S976 = max(lum_0(thr_5), 9.9999997473787516e-05f);

#line 3480
                                float _S977 = pf_0(115U, kernelContext_54);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_10, dir_12, _S977, lum_0(litContrib_0) / _S976);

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
                if(li_0 < _S625)
                {
                }
                else
                {

#line 3492
                    break;
                }
                uint o_22 = li_0 * 20U;
                float3 col_8 = float3((as_type<float>((kernelContext_54->lights_0[o_22 + 1U]))), (as_type<float>((kernelContext_54->lights_0[o_22 + 2U]))), (as_type<float>((kernelContext_54->lights_0[o_22 + 3U])))) * float3((as_type<float>((kernelContext_54->lights_0[o_22 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_54->lights_0[o_22 + 5U]))), (as_type<float>((kernelContext_54->lights_0[o_22 + 6U]))), (as_type<float>((kernelContext_54->lights_0[o_22 + 7U]))));
                bool virt_0 = kernelContext_54->lights_0[o_22] == 3U;
                if(virt_0)
                {

#line 3498
                    if(alive_0)
                    {

#line 3498
                        _S900 = _S672;

#line 3498
                    }
                    else
                    {

#line 3498
                        _S900 = false;

#line 3498
                    }

#line 3498
                    _S900 = !_S900;

#line 3498
                }
                else
                {

#line 3498
                    _S900 = false;

#line 3498
                }

#line 3498
                if(_S900)
                {

#line 3499
                    li_0 = li_0 + 1U;

#line 3492
                    continue;
                }

#line 3500
                if((kernelContext_54->lights_0[o_22 + 14U] & _S896) == 0U)
                {

#line 3501
                    li_0 = li_0 + 1U;

#line 3492
                    continue;
                }

#line 3502
                float lRadius_3 = (as_type<float>((kernelContext_54->lights_0[o_22 + 16U])));



                if(kernelContext_54->lights_0[o_22] == 1U)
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
                    if(kernelContext_54->lights_0[o_22] == 1U)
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
                    float3 toL_7 = vec_1 - p_39;
                    float _S978 = max(dot(toL_7, toL_7), 9.99999993922529029e-09f);
                    float dist_13 = sqrt(_S978);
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
                        float _S979 = Rng_next_0(&rng_6);

#line 3532
                        float r_14 = lRadius_3 * sqrt(_S979);
                        float _S980 = Rng_next_0(&rng_6);

#line 3533
                        float phi_14 = 6.2831854820251465f * _S980;
                        thread float3 lt_4;

#line 3534
                        thread float3 lb_4;
                        basis_0(wi_18, &lt_4, &lb_4);

                        float3 toS_1 = vec_1 + (lt_4 * float3(cos(phi_14))  + lb_4 * float3(sin(phi_14)) ) * float3(r_14)  - p_39;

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
                    float3 li_3 = col_8 / float3(_S978) ;
                    uint _S981 = o_22 + 15U;

#line 3543
                    if(kernelContext_54->lights_0[_S981] != 0U)
                    {

#line 3543
                        float _S982 = iesFactor_0(kernelContext_54->lights_0[_S981] - 1U, - sTr_1, kernelContext_54);

#line 3543
                        w_16 = li_3 * float3(_S982) ;

#line 3543
                    }
                    else
                    {

#line 3543
                        w_16 = li_3;

#line 3543
                    }

                    if(kernelContext_54->lights_0[o_22] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_54->lights_0[o_22 + 8U]))), (as_type<float>((kernelContext_54->lights_0[o_22 + 9U]))), (as_type<float>((kernelContext_54->lights_0[o_22 + 10U])))), - sTr_1) * (as_type<float>((kernelContext_54->lights_0[o_22 + 11U]))) + (as_type<float>((kernelContext_54->lights_0[o_22 + 12U]))));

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
                float c_19 = dot(n_21, sTr_1);
                if(c_19 > 0.0f)
                {

#line 3553
                    bool _S983 = occluded_0(p_39, sTr_1, qFinal_0 - 0.0010000000474974513f, kernelContext_54);


                    if(alive_0)
                    {

#line 3556
                        haveShadow_0 = _S672;

#line 3556
                    }
                    else
                    {

#line 3556
                        haveShadow_0 = false;

#line 3556
                    }
                    bool _S984 = !_S983;

#line 3557
                    if(_S984)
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
                        float3 _S985 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_19);

#line 3559
                        thread Surface_0 _S986 = surf_3;

#line 3559
                        Lobes_0 _S987 = evalLobes_0(&_S986, woL_8, _S985, kernelContext_54);

#line 3559
                        thread Lobes_0 l_9 = _S987;
                        float3 _S988 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3560
                        (&l_9)->diffuse_0 = _S988;
                        float3 cd_1 = thr_5 * _S988 * w_16 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_5 * (&l_9)->specular_1 * w_16 * float3(neeSurfaceScale_0) ;
                        if(_S984)
                        {

#line 3563
                            _S901 = !virt_0;

#line 3563
                        }
                        else
                        {

#line 3563
                            _S901 = false;

#line 3563
                        }

#line 3563
                        if(_S901)
                        {

#line 3563
                            Parts_addLight_0(&st_2->parts_0, depth_5, cls_6, cd_1 + cs_2, cd_1, cs_2, kernelContext_54);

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
                            if(_S983)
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
                            uint _S989 = kernelContext_54->lights_0[o_22 + 13U];

#line 3570
                            float3 _S990 = float3(c_19) ;

#line 3570
                            float3 _S991 = cd_1 / _S990;

#line 3570
                            float3 _S992 = cs_2 / _S990;

#line 3570
                            if(_S983)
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
                            if(_S983)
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
                            addSlot_0(pixel_10, _S989, _S991, _S992, sTr_1, pTree_1, pEnvCat_1, kernelContext_54);
                            if(_S984)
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
                                addLightGroup_0(pixel_10, kernelContext_54->lights_0[o_22 + 17U], cd_1 + cs_2, kernelContext_54);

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
                        _S901 = transmission_2 > 0.0f;

#line 3576
                    }
                    else
                    {

#line 3576
                        _S901 = false;

#line 3576
                    }

#line 3576
                    if(_S901)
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
                        ok_1 = _S845 >= 0.0020000000949949026f;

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
                        bool _S993 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S687), sTr_1, qFinal_0 - 0.0010000000474974513f, kernelContext_54);


                        if(!_S993)
                        {
                            float3 _S994 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_19);

#line 3581
                            thread Surface_0 _S995 = surf_3;

#line 3581
                            float3 _S996 = evalTransmissive_0(&_S995, woL_8, _S994);
                            float3 ct_2 = thr_5 * _S996 * w_16 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S785))
                            {

#line 3584
                                if(_S672)
                                {

#line 3584
                                    lobeCls_0 = 2U;

#line 3584
                                }
                                else
                                {

#line 3584
                                    lobeCls_0 = cls_6;

#line 3584
                                }

#line 3584
                                Parts_add_0(&st_2->parts_0, depth_5, lobeCls_0, ct_2, kernelContext_54);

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
                _S900 = reDI_0;

#line 3589
            }
            else
            {

#line 3589
                _S900 = false;

#line 3589
            }

#line 3589
            if(_S900)
            {

#line 3589
                thread Surface_0 _S997 = surf_3;

#line 3589
                RestirPick_0 _S998 = restirDI_0(pixel_10, _S896, objMat_4, p_39, n_21, camDepth_0, &_S997, T_2, B_2, woL_8, &rng_6, kernelContext_54);


                if(_S998.valid_0)
                {


                    uint _S999 = _S998.e_2 - 1U;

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
                    bool _S1000 = restirLight_0(_S999, _S896, _S998.x_14, p_39, n_21, &wi_19, &dist_15, &cosi_7, &g_6, &plsa_5, kernelContext_54);


                    bool _S1001 = !_S998.occ_0;

#line 3598
                    if(_S1001)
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
                        thread Surface_0 _S1002 = surf_3;

#line 3600
                        float _S1003 = restirMis_0(&_S1002, woL_8, wiL_10, plsa_5);

#line 3600
                        thread Surface_0 _S1004 = surf_3;

#line 3600
                        Lobes_0 _S1005 = evalLobes_0(&_S1004, woL_8, wiL_10, kernelContext_54);

#line 3600
                        float3 _S1006 = float3((_S1003 * _S998.W_0)) ;


                        float3 cd_2 = thr_5 * _S1005.diffuse_0 * g_6 * _S1006;
                        float3 cs_3 = thr_5 * _S1005.specular_1 * g_6 * _S1006;
                        if(_S1001)
                        {
                            float3 _S1007 = cd_2 + cs_3;

#line 3607
                            Parts_addLight_0(&st_2->parts_0, depth_5, cls_6, _S1007, cd_2, cs_3, kernelContext_54);
                            if(alive_0)
                            {

#line 3608
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_54->emitters_0[_S999 * 16U + 15U]), _S1007, kernelContext_54);

#line 3608
                            }

#line 3605
                        }

#line 3611
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S998.occ_0)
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
                            float3 _S1008 = cd_2 / float3(cosi_7) ;

#line 3616
                            float3 _S1009 = cs_3 / float3(cosi_7) ;

#line 3616
                            float3 _S1010 = wi_19;

#line 3616
                            if(_S998.occ_0)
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
                            if(_S998.occ_0)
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
                            addSlot_0(pixel_10, 3U, _S1008, _S1009, _S1010, wDistant_0, wEnv_0, kernelContext_54);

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
                _S901 = !reDI_0;

#line 3625
            }
            else
            {

#line 3625
                _S901 = false;

#line 3625
            }

#line 3625
            if(_S901)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_5 < 2U)
                {

#line 3629
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_5 * 2U);

#line 3629
                }
                else
                {

#line 3630
                    float _S1011 = Rng_next_0(&rng_6);

#line 3630
                    float _S1012 = Rng_next_0(&rng_6);

#line 3630
                    qLobe_0 = float2(_S1011, _S1012);

#line 3629
                }


                float ub_1 = qLobe_0.y;

                uint e_7 = sampleAlias_0(kernelContext_54->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_17 = float3(kernelContext_54->emitters_0[e_7], kernelContext_54->emitters_0[e_7 + 1U], kernelContext_54->emitters_0[e_7 + 2U]);
                float3 b_12 = float3(kernelContext_54->emitters_0[e_7 + 3U], kernelContext_54->emitters_0[e_7 + 4U], kernelContext_54->emitters_0[e_7 + 5U]);
                float3 cVert_1 = float3(kernelContext_54->emitters_0[e_7 + 6U], kernelContext_54->emitters_0[e_7 + 7U], kernelContext_54->emitters_0[e_7 + 8U]);
                float su_4 = sqrt(qLobe_0.x);


                float3 toL_8 = a_17 * float3((1.0f - su_4))  + b_12 * float3((su_4 * (1.0f - ub_1)))  + cVert_1 * float3((su_4 * ub_1))  - p_39;
                float d2_4 = dot(toL_8, toL_8);
                float dist_16 = sqrt(d2_4);
                float3 wi_20 = toL_8 / float3(dist_16) ;
                float cosi_8 = dot(n_21, wi_20);
                float cosl_4 = dot(normalize(cross(b_12 - a_17, cVert_1 - a_17)), - wi_20);
                uint _S1013 = e_7 + 15U;

#line 3647
                float sp_4 = areaSpreadFactor_0(cosl_4, kernelContext_54->emitters_0[_S1013]);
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
                    refracted_1 = ((as_type<uint>((kernelContext_54->emitters_0[e_7 + 14U]))) & _S896) != 0U;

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
                    bool _S1014 = occluded_0(p_39, wi_20, dist_16 * 0.99900001287460327f, kernelContext_54);


                    if(alive_0)
                    {

#line 3651
                        haveShadow_0 = _S672;

#line 3651
                    }
                    else
                    {

#line 3651
                        haveShadow_0 = false;

#line 3651
                    }
                    bool _S1015 = !_S1014;

#line 3652
                    if(_S1015)
                    {

#line 3652
                        _S902 = true;

#line 3652
                    }
                    else
                    {

#line 3652
                        _S902 = haveShadow_0;

#line 3652
                    }

#line 3652
                    if(_S902)
                    {
                        float pl_10 = (1.0f - envPickP_0) * kernelContext_54->emitters_0[e_7 + 13U] * d2_4 / (kernelContext_54->emitters_0[e_7 + 12U] * cosl_4);
                        float3 wiL_11 = float3(dot(wi_20, T_2), dot(wi_20, B_2), cosi_8);

#line 3655
                        thread Surface_0 _S1016 = surf_3;

#line 3655
                        float _S1017 = reflectivePdf_0(&_S1016, woL_8, wiL_11);

                        if(nrcCut_0)
                        {

#line 3657
                            wDistant_0 = 1.0f;

#line 3657
                        }
                        else
                        {

#line 3657
                            float _S1018 = pl_10 * pl_10;

#line 3657
                            wDistant_0 = _S1018 / (_S1018 + _S1017 * _S1017);

#line 3657
                        }
                        float3 leE_4 = float3(kernelContext_54->emitters_0[e_7 + 9U], kernelContext_54->emitters_0[e_7 + 10U], kernelContext_54->emitters_0[e_7 + 11U]) * float3(sp_4) ;

#line 3658
                        thread Surface_0 _S1019 = surf_3;

#line 3658
                        Lobes_0 _S1020 = evalLobes_0(&_S1019, woL_8, wiL_11, kernelContext_54);
                        thread Lobes_0 l_10 = _S1020;
                        float3 _S1021 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3660
                        (&l_10)->diffuse_0 = _S1021;

#line 3660
                        float3 _S1022 = float3(pl_10) ;
                        float3 cd_3 = thr_5 * _S1021 * leE_4 / _S1022 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_5 * (&l_10)->specular_1 * leE_4 / _S1022 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        if(_S1015)
                        {

#line 3663
                            Parts_addLight_0(&st_2->parts_0, depth_5, cls_6, cd_3 + cs_4, cd_3, cs_4, kernelContext_54);

#line 3663
                        }

                        if(haveShadow_0)
                        {
                            float3 _S1023 = cd_3 + cs_4;

#line 3667
                            float vv_1 = lum_0(_S1023);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S1014)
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
                            float3 _S1024 = float3(cosi_8) ;
                            float3 _S1025 = cd_3 / _S1024;

#line 3670
                            float3 _S1026 = cs_4 / _S1024;

#line 3670
                            if(_S1014)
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
                            if(_S1014)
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
                            addSlot_0(pixel_10, 3U, _S1025, _S1026, wi_20, pTree_1, pEnvCat_1, kernelContext_54);
                            if(_S1015)
                            {

#line 3671
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_54->emitters_0[_S1013]), _S1023, kernelContext_54);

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

                if(depth_5 < 2U)
                {

#line 3681
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_5 * 2U);

#line 3681
                }
                else
                {

#line 3682
                    float _S1027 = Rng_next_0(&rng_6);

#line 3682
                    float _S1028 = Rng_next_0(&rng_6);

#line 3682
                    qLobe_0 = float2(_S1027, _S1028);

#line 3681
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_3;
                thread float3 leE_5;

#line 3686
                float3 _S1029 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_3, &leE_5, kernelContext_54);

                float cosi_9 = dot(n_21, _S1029);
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
                    bool _S1030 = occluded_0(p_39, _S1029, 1.00000001504746622e+30f, kernelContext_54);


                    if(alive_0)
                    {

#line 3692
                        haveShadow_0 = _S672;

#line 3692
                    }
                    else
                    {

#line 3692
                        haveShadow_0 = false;

#line 3692
                    }
                    bool _S1031 = !_S1030;

#line 3693
                    if(_S1031)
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
                        float3 wiL_12 = float3(dot(_S1029, T_2), dot(_S1029, B_2), cosi_9);

#line 3696
                        thread Surface_0 _S1032 = surf_3;

#line 3696
                        float _S1033 = reflectivePdf_0(&_S1032, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3698
                            wDistant_0 = 1.0f;

#line 3698
                        }
                        else
                        {

#line 3698
                            float _S1034 = pl_11 * pl_11;

#line 3698
                            wDistant_0 = _S1034 / (_S1034 + _S1033 * _S1033);

#line 3698
                        }

#line 3698
                        thread Surface_0 _S1035 = surf_3;

#line 3698
                        Lobes_0 _S1036 = evalLobes_0(&_S1035, woL_8, wiL_12, kernelContext_54);
                        thread Lobes_0 l_11 = _S1036;
                        float3 _S1037 = (&l_11)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3700
                        (&l_11)->diffuse_0 = _S1037;

#line 3700
                        float3 _S1038 = float3(pl_11) ;
                        float3 cd_4 = thr_5 * _S1037 * leE_5 / _S1038 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_5 * (&l_11)->specular_1 * leE_5 / _S1038 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        if(_S1031)
                        {

#line 3703
                            Parts_addLight_0(&st_2->parts_0, depth_5, cls_6, cd_4 + cs_5, cd_4, cs_5, kernelContext_54);

#line 3703
                        }

                        if(haveShadow_0)
                        {
                            float3 _S1039 = cd_4 + cs_5;

#line 3707
                            float vv_2 = lum_0(_S1039);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S1030)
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
                            if(kernelContext_54->params_0[int(41)] == 0U)
                            {

#line 3710
                                float3 _S1040 = float3(cosi_9) ;
                                float3 _S1041 = cd_4 / _S1040;

#line 3711
                                float3 _S1042 = cs_5 / _S1040;

#line 3711
                                if(_S1030)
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
                                if(_S1030)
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
                                addSlot_0(pixel_10, 3U, _S1041, _S1042, _S1029, pTree_1, pEnvCat_1, kernelContext_54);

#line 3710
                            }

                            if(_S1031)
                            {

#line 3712
                                addLightGroup_0(pixel_10, kernelContext_54->params_0[int(110)] & 7U, _S1039, kernelContext_54);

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

            float3 _S1043 = thr_5 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3723
            float3 _S1044 = nrcQuery_0(p_39, n_21, kernelContext_54);

#line 3723
            Parts_add_0(&st_2->parts_0, depth_5, cls_6, _S1043 * _S1044, kernelContext_54);

#line 3723
            lambda_1 = lambda_2;

#line 3723
            alive_0 = false;

#line 3723
            thr_1 = thr_5;

            break;
        }



        bool _S1045 = depth_5 < 2U;
        if(_S1045)
        {

#line 3731
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_5 * 2U);

#line 3731
        }
        else
        {

#line 3732
            float _S1046 = Rng_next_0(&rng_6);

#line 3732
            float _S1047 = Rng_next_0(&rng_6);

#line 3732
            qLobe_0 = float2(_S1046, _S1047);

#line 3731
        }

        float lobe_0 = qLobe_0.x;

#line 3733
        float2 qBsdf_0;

        if(_S1045)
        {

#line 3735
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_5 * 2U);

#line 3735
        }
        else
        {

#line 3736
            float _S1048 = Rng_next_0(&rng_6);

#line 3736
            float _S1049 = Rng_next_0(&rng_6);

#line 3736
            qBsdf_0 = float2(_S1048, _S1049);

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
            _S900 = pSssBranch_0 > 0.0f;

#line 3747
        }
        else
        {

#line 3747
            _S900 = false;

#line 3747
        }

#line 3747
        if(_S900)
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
                float3 h_20 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_9, u2_9);
                float woh_0 = dot(woL_8, h_20);
                float3 wiL_13 = float3((2.0f * woh_0))  * h_20 - woL_8;
                float _S1050 = wiL_13.z;
                float3 _S1051 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S1050, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3764
                ok_0 = _S1050 > 0.0f;

#line 3764
                refracted_1 = false;

#line 3764
                sTr_1 = wiL_13;

#line 3764
                li_0 = 1U;

#line 3764
                w_16 = _S1051;

#line 3758
            }
            else
            {

#line 3766
                float _S1052 = pCoat_0 + pSheen_0;

#line 3766
                if(uLobe_1 < _S1052)
                {
                    float3 wiL_14 = cosineLocal_0(u1_9, u2_9);

                    float _S1053 = wiL_14.z;

#line 3770
                    float3 _S1054 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S1053, normalize(woL_8 + wiL_14).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S1053 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3770
                    ok_0 = true;

#line 3770
                    refracted_1 = false;

#line 3770
                    sTr_1 = wiL_14;

#line 3770
                    li_0 = 1U;

#line 3770
                    w_16 = _S1054;

#line 3766
                }
                else
                {



                    float _S1055 = _S1052 + pMetal_0;

#line 3772
                    if(uLobe_1 < _S1055)
                    {
                        float3 h_21 = sampleVndfAniso_0(woL_8, alphaX_1, _S845, u1_9, u2_9);
                        float woh_1 = dot(woL_8, h_21);
                        float3 wiL_15 = float3((2.0f * woh_1))  * h_21 - woL_8;
                        bool _S1056 = (wiL_15.z) > 0.0f;
                        float3 _S1057 = schlick_0(albedo_6, woh_1);

#line 3778
                        float _S1058 = woL_8.z;

#line 3778
                        thread Surface_0 _S1059 = surf_3;

#line 3778
                        float3 _S1060 = multiscatterFactor_0(&_S1059, _S1058, kernelContext_54);

#line 3778
                        float3 _S1061 = _S1057 * _S1060 * float3(G1Aniso_0(wiL_15, alphaX_1, _S845))  * float3(coatBaseScale_0) ;

#line 3778
                        ok_0 = _S1056;

#line 3778
                        refracted_1 = false;

#line 3778
                        sTr_1 = wiL_15;

#line 3778
                        li_0 = 1U;

#line 3778
                        w_16 = _S1061;

#line 3772
                    }
                    else
                    {

#line 3780
                        float _S1062 = _S1055 + pTrans_0;

#line 3780
                        if(uLobe_1 < _S1062)
                        {
                            float3 h_22 = sampleVndfAniso_0(woL_8, alphaX_1, _S845, u1_9, u2_9);
                            float woh_2 = dot(woL_8, h_22);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_4)))
                            {
                                float3 wiL_16 = float3((2.0f * woh_2))  * h_22 - woL_8;

                                float3 _S1063 = float3((G1Aniso_0(wiL_16, alphaX_1, _S845) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3788
                                ok_0 = (wiL_16.z) > 0.0f;

#line 3788
                                refracted_1 = false;

#line 3788
                                sTr_1 = wiL_16;

#line 3788
                                li_0 = 1U;

#line 3788
                                w_16 = _S1063;

#line 3784
                            }
                            else
                            {

#line 3792
                                float r_15 = 1.0f / eta_4;
                                float k_9 = 1.0f - r_15 * r_15 * (1.0f - woh_2 * woh_2);

#line 3793
                                float3 _S1064 = float3(r_15) ;
                                float3 wiL_17 = - woL_8 * _S1064 + float3((r_15 * woh_2 - sqrt(max(k_9, 0.0f))))  * h_22;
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


                                float3 _S1065 = albedo_6 * float3(G1Aniso_0(wiL_17, alphaX_1, _S845))  * _S1064 * _S1064 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3798
                                ok_0 = guidedUsed_0;

#line 3798
                                refracted_1 = true;

#line 3798
                                sTr_1 = wiL_17;

#line 3798
                                li_0 = 2U;

#line 3798
                                w_16 = _S1065;

#line 3784
                            }

#line 3780
                        }
                        else
                        {

#line 3801
                            if(uLobe_1 < (_S1062 + pSpec_0))
                            {
                                float3 h_23 = sampleVndfAniso_0(woL_8, alphaX_1, _S845, u1_9, u2_9);
                                float woh_3 = dot(woL_8, h_23);
                                float3 wiL_18 = float3((2.0f * woh_3))  * h_23 - woL_8;

                                float3 _S1066 = float3((fresnelDielectric_0(woh_3, hTMax_1) / fSel_4 * G1Aniso_0(wiL_18, alphaX_1, _S845) * coatBaseScale_0)) ;

#line 3807
                                ok_0 = (wiL_18.z) > 0.0f;

#line 3807
                                sTr_1 = wiL_18;

#line 3807
                                li_0 = 1U;

#line 3807
                                w_16 = _S1066;

#line 3801
                            }
                            else
                            {

#line 3811
                                float3 _S1067 = cosineLocal_0(u1_9, u2_9);
                                float3 _S1068 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3812
                                ok_0 = true;

#line 3812
                                sTr_1 = _S1067;

#line 3812
                                li_0 = 0U;

#line 3812
                                w_16 = _S1068;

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
                if(_S1045)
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
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_5 * 2U);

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
                    if(_S1045)
                    {

#line 3825
                        qFinal_0 = qLayer_0.x;

#line 3825
                    }
                    else
                    {

#line 3825
                        float _S1069 = Rng_next_0(&rng_6);

#line 3825
                        qFinal_0 = _S1069;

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
                    if(_S1045)
                    {

#line 3826
                        wDistant_0 = qLayer_0.y;

#line 3826
                    }
                    else
                    {

#line 3826
                        float _S1070 = Rng_next_0(&rng_6);

#line 3826
                        wDistant_0 = _S1070;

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
                float3 h_24 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_9, u2_9);
                float woh_4 = dot(woL_8, h_24);
                float3 wiL_19 = float3((2.0f * woh_4))  * h_24 - woL_8;
                float _S1071 = wiL_19.z;
                float3 _S1072 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S1071, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3834
                ok_0 = _S1071 > 0.0f;

#line 3834
                refracted_1 = false;

#line 3834
                sTr_1 = wiL_19;

#line 3834
                li_0 = 1U;

#line 3834
                w_16 = _S1072;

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

                    float _S1073 = wiL_20.z;

#line 3841
                    float3 _S1074 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S1073, normalize(woL_8 + wiL_20).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S1073 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3841
                    ok_0 = true;

#line 3841
                    refracted_1 = false;

#line 3841
                    sTr_1 = wiL_20;

#line 3841
                    li_0 = 1U;

#line 3841
                    w_16 = _S1074;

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
                            sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S845, u1_9, u2_9);

#line 3845
                        }
                        else
                        {

#line 3845
                            sTr_1 = sampleVndf_0(woL_8, _S845, u1_9, u2_9);

#line 3845
                        }
                        float woh_5 = dot(woL_8, sTr_1);
                        float3 wiL_21 = float3((2.0f * woh_5))  * sTr_1 - woL_8;
                        float _S1075 = wiL_21.z;

#line 3848
                        bool _S1076 = _S1075 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3850
                            _S901 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3850
                        }
                        else
                        {

#line 3850
                            _S901 = false;

#line 3850
                        }

#line 3850
                        if(_S901)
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
                            wEnv_0 = G1Aniso_0(wiL_21, alphaX_1, _S845);

#line 3852
                        }
                        else
                        {

#line 3852
                            wEnv_0 = G1_0(max(_S1075, 0.0f), _S845);

#line 3852
                        }
                        float _S1077 = woL_8.z;

#line 3853
                        thread Surface_0 _S1078 = surf_3;

#line 3853
                        float3 _S1079 = multiscatterFactor_0(&_S1078, _S1077, kernelContext_54);

#line 3853
                        float3 _S1080 = w_16 * _S1079 * float3(wEnv_0)  * float3(coatBaseScale_0) ;

#line 3853
                        ok_0 = _S1076;

#line 3853
                        refracted_1 = false;

#line 3853
                        sTr_1 = wiL_21;

#line 3853
                        li_0 = 1U;

#line 3853
                        w_16 = _S1080;

#line 3843
                    }
                    else
                    {

#line 3855
                        if(transmissionCompiled_0)
                        {

#line 3855
                            _S901 = lobe_0 < (metallic_5 + (1.0f - metallic_5) * transmission_2);

#line 3855
                        }
                        else
                        {

#line 3855
                            _S901 = false;

#line 3855
                        }

#line 3855
                        if(_S901)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3857
                                sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S845, u1_9, u2_9);

#line 3857
                            }
                            else
                            {

#line 3857
                                sTr_1 = sampleVndf_0(woL_8, _S845, u1_9, u2_9);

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
                                float _S1081 = wiL_22.z;

#line 3866
                                bool _S1082 = _S1081 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3867
                                    wEnv_0 = G1Aniso_0(wiL_22, alphaX_1, _S845);

#line 3867
                                }
                                else
                                {

#line 3867
                                    wEnv_0 = G1_0(max(_S1081, 0.0f), _S845);

#line 3867
                                }
                                float3 _S1083 = w_16 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((wEnv_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3868
                                ok_1 = _S1082;

#line 3868
                                refracted_1 = false;

#line 3868
                                wiL_7 = wiL_22;

#line 3868
                                li_0 = 1U;

#line 3868
                                w_17 = _S1083;

#line 3863
                            }
                            else
                            {

#line 3872
                                float r_16 = 1.0f / eta_4;
                                float k_10 = 1.0f - r_16 * r_16 * (1.0f - woh_6 * woh_6);
                                float3 wiL_23 = - woL_8 * float3(r_16)  + float3((r_16 * woh_6 - sqrt(max(k_10, 0.0f))))  * sTr_1;
                                float _S1084 = wiL_23.z;

#line 3875
                                if(_S1084 < 0.0f)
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
                                    wEnv_0 = G1Aniso_0(wiL_23, alphaX_1, _S845);

#line 3879
                                }
                                else
                                {

#line 3879
                                    wEnv_0 = G1_0(max(abs(_S1084), 0.0f), _S845);

#line 3879
                                }
                                float3 _S1085 = albedo_6 * ((float3(1.0f)  - w_16) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((wEnv_0 * r_16 * r_16 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3880
                                refracted_1 = true;

#line 3880
                                wiL_7 = wiL_23;

#line 3880
                                li_0 = 2U;

#line 3880
                                w_17 = _S1085;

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
                                    sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S845, u1_9, u2_9);

#line 3885
                                }
                                else
                                {

#line 3885
                                    sTr_1 = sampleVndf_0(woL_8, _S845, u1_9, u2_9);

#line 3885
                                }
                                float woh_7 = dot(woL_8, sTr_1);
                                float3 wiL_24 = float3((2.0f * woh_7))  * sTr_1 - woL_8;
                                float _S1086 = wiL_24.z;

#line 3888
                                bool _S1087 = _S1086 > 0.0f;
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
                                    wEnv_0 = G1Aniso_0(wiL_24, alphaX_1, _S845);

#line 3892
                                }
                                else
                                {

#line 3892
                                    wEnv_0 = G1_0(max(_S1086, 0.0f), _S845);

#line 3892
                                }
                                float3 _S1088 = w_16 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((wEnv_0 * coatBaseScale_0)) ;

#line 3893
                                ok_0 = _S1087;

#line 3893
                                sTr_1 = wiL_24;

#line 3893
                                li_0 = 1U;

#line 3893
                                w_16 = _S1088;

#line 3883
                            }
                            else
                            {

#line 3897
                                float3 _S1089 = cosineLocal_0(u1_9, u2_9);
                                float3 _S1090 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3898
                                ok_0 = true;

#line 3898
                                sTr_1 = _S1089;

#line 3898
                                li_0 = 0U;

#line 3898
                                w_16 = _S1090;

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


            float _S1091 = Rng_next_0(&rng_6);

#line 3909
            if(_S1091 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_1 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_9, u2_9, &gPdf_0);
                float _S1092 = dot(wiW_1, n_21);

#line 3914
                float3 gWiL_0 = float3(dot(wiW_1, T_2), dot(wiW_1, B_2), _S1092);
                if(_S1092 <= 9.9999997473787516e-05f)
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
                    thread Surface_0 _S1093 = surf_3;

#line 3915
                    float _S1094 = reflectivePdf_0(&_S1093, woL_8, gWiL_0);

#line 3925
                    float qFinal_1 = 0.5f * _S1094 + 0.5f * gPdf_0;

#line 3925
                    thread Surface_0 _S1095 = surf_3;

#line 3925
                    Lobes_0 _S1096 = evalLobes_0(&_S1095, woL_8, gWiL_0, kernelContext_54);

                    float3 _S1097 = (_S1096.diffuse_0 + _S1096.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3927
                    lobeCls_0 = 0U;

#line 3927
                    refracted_0 = false;

#line 3927
                    qFinal_0 = qFinal_1;

#line 3927
                    wiL_7 = gWiL_0;

#line 3927
                    w_17 = _S1097;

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

                    float3 wiW_2 = normalize(float3(sTr_1.x)  * T_2 + float3(sTr_1.y)  * B_2 + float3(sTr_1.z)  * n_21);

#line 3934
                    thread Surface_0 _S1098 = surf_3;

#line 3934
                    float _S1099 = reflectivePdf_0(&_S1098, woL_8, sTr_1);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_2);
                    float qFinal_2 = 0.5f * _S1099 + 0.5f * gPdf_1;

#line 3937
                    thread Surface_0 _S1100 = surf_3;

#line 3937
                    Lobes_0 _S1101 = evalLobes_0(&_S1100, woL_8, sTr_1, kernelContext_54);

                    float3 _S1102 = (_S1101.diffuse_0 + _S1101.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3939
                    qFinal_0 = qFinal_2;

#line 3939
                    w_17 = _S1102;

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
        if(_S672)
        {

#line 3946
            cls_7 = lobeCls_0;

#line 3946
        }
        else
        {

#line 3946
            cls_7 = cls_6;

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
                thread Surface_0 _S1103 = surf_3;

#line 3949
                float _S1104 = reflectivePdf_0(&_S1103, woL_8, wiL_7);

#line 3949
                wDistant_0 = _S1104;

#line 3949
            }

#line 3949
        }

#line 3949
        st_2->qPrev_0 = wDistant_0;
        st_2->prevInst_0 = _S670 + 1U;

        float3 dir_13 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_21);

        float side_0 = dot(dir_13, ng_2);
        if(refracted_0)
        {

#line 3955
            _S901 = side_0 >= 0.0f;

#line 3955
        }
        else
        {

#line 3955
            _S901 = side_0 <= 0.0f;

#line 3955
        }

#line 3955
        if(_S901)
        {

#line 3955
            dir_12 = dir_13;

#line 3955
            cls_6 = cls_7;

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
            sDir_0 = p_39;

#line 3957
        }
        else
        {

#line 3957
            sDir_0 = offsetRayT_0(hit_2, - ng_2, _S687);

#line 3957
        }
        float3 thr_7 = thr_5 * w_17;

        if(depth_5 >= (kernelContext_54->params_0)[int(82)])
        {
            float pr_3 = clamp(max(thr_7.x, max(thr_7.y, thr_7.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S1105 = Rng_next_0(&rng_6);

#line 3963
            if(_S1105 > pr_3)
            {

#line 3963
                org_10 = sDir_0;

#line 3963
                dir_12 = dir_13;

#line 3963
                cls_6 = cls_7;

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
        uint _S1106 = once_0 + 1U;

#line 2003
        org_10 = sDir_0;

#line 2003
        dir_12 = dir_13;

#line 2003
        cls_6 = cls_7;

#line 2003
        lambda_1 = lambda_2;

#line 2003
        once_0 = _S1106;

#line 2003
    }

#line 3968
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_10;
    st_2->dir_0 = dir_12;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_6;
    st_2->lambda_0 = lambda_1;
    if(depth_5 == 0U)
    {

#line 3974
        _S619 = st_2->gi_0;

#line 3974
    }
    else
    {

#line 3974
        _S619 = false;

#line 3974
    }

#line 3974
    if(_S619)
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
            *(kernelContext_54->restir_0+(so_2 + 15U + k_8)) = thr_1[k_8];
            *(kernelContext_54->restir_0+(so_2 + 18U + k_8)) = (&st_2->parts_0)->total_0[k_8];

#line 3978
            k_8 = k_8 + 1U;

#line 3978
        }

#line 3983
        *(kernelContext_54->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3974
    }

#line 3985
    return alive_0;
}



bool shadePathGuided_0(PathState_0 thread* st_3, const Hit_0 thread* hq_1, uint depth_6, uint pixel_11, uint sampleIdx_2, uint device* guideGrid_2, uint device* sceneExt_10, KernelContext_0 thread* kernelContext_55)
{
    thread ShadowRay_0 unusedShadow_0;

#line 3992
    bool _S1107 = shadePathCoreGuided_0(st_3, hq_1, depth_6, pixel_11, sampleIdx_2, &unusedShadow_0, guideGrid_2, sceneExt_10, kernelContext_55);
    return _S1107;
}


#line 4033
float3 giFinish_0(float3 pathTotal_0, uint pixel_12, KernelContext_0 thread* kernelContext_56)
{
    uint co_3 = restirBase_0(pixel_12, kernelContext_56->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_12);
    float wsum_5 = *(kernelContext_56->restir_0+so_3);
    float m_1 = *(kernelContext_56->restir_0+(so_3 + 1U)) + 1.0f;
    float _S1108 = *(kernelContext_56->restir_0+(so_3 + 2U));
    float3 _S1109 = float3(*(kernelContext_56->restir_0+(so_3 + 3U)), *(kernelContext_56->restir_0+(so_3 + 4U)), *(kernelContext_56->restir_0+(so_3 + 5U)));
    float3 _S1110 = float3(*(kernelContext_56->restir_0+(so_3 + 6U)), *(kernelContext_56->restir_0+(so_3 + 7U)), *(kernelContext_56->restir_0+(so_3 + 8U)));
    float3 _S1111 = float3(*(kernelContext_56->restir_0+(so_3 + 9U)), *(kernelContext_56->restir_0+(so_3 + 10U)), *(kernelContext_56->restir_0+(so_3 + 11U)));
    float3 _S1112 = float3(*(kernelContext_56->restir_0+(so_3 + 12U)), *(kernelContext_56->restir_0+(so_3 + 13U)), *(kernelContext_56->restir_0+(so_3 + 14U)));
    float _S1113 = *(kernelContext_56->restir_0+(so_3 + 15U));

#line 4044
    float _S1114 = *(kernelContext_56->restir_0+(so_3 + 16U));

#line 4044
    float _S1115 = *(kernelContext_56->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_56->restir_0+(so_3 + 18U)), *(kernelContext_56->restir_0+(so_3 + 19U)), *(kernelContext_56->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_56->restir_0+(so_3 + 21U));

#line 4046
    bool own_0;
    if((as_type<uint>((*(kernelContext_56->restir_0+(so_3 + 22U))))) != 0U)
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
            (&r_17)->state_0 = pcg_0(pixel_12 ^ (pcg_0(kernelContext_56->params_0[int(6)] * 2246822507U + 4660U + kernelContext_56->params_0[int(43)] * 1759714724U)));
            float _S1116 = Rng_next_0(&r_17);

#line 4060
            if((_S1116 * wsum_7) < wOwn_0)
            {


                float3 _S1117 = float3(*(kernelContext_56->restir_0+(co_3 + 16U)), *(kernelContext_56->restir_0+(co_3 + 17U)), *(kernelContext_56->restir_0+(co_3 + 18U)));
                float3 _S1118 = float3(*(kernelContext_56->restir_0+(co_3 + 19U)), *(kernelContext_56->restir_0+(co_3 + 20U)), *(kernelContext_56->restir_0+(co_3 + 21U)));
                if(_S1113 > 9.9999997473787516e-05f)
                {

#line 4066
                    pSel_4 = giTotal_0.x / _S1113;

#line 4066
                }
                else
                {

#line 4066
                    pSel_4 = 0.0f;

#line 4066
                }

#line 4066
                if(_S1114 > 9.9999997473787516e-05f)
                {

#line 4066
                    wsum_6 = giTotal_0.y / _S1114;

#line 4066
                }
                else
                {

#line 4066
                    wsum_6 = 0.0f;

#line 4066
                }

#line 4066
                if(_S1115 > 9.9999997473787516e-05f)
                {

#line 4066
                    W_1 = giTotal_0.z / _S1115;

#line 4066
                }
                else
                {

#line 4066
                    W_1 = 0.0f;

#line 4066
                }

#line 4066
                float3 _S1119 = float3(pSel_4, wsum_6, W_1);

#line 4066
                pSel_4 = pOwn_0;

#line 4066
                lSel_2 = _S1119;

#line 4066
                cSel_2 = cOwn_0;

#line 4066
                xSel_2 = _S1117;

#line 4066
                nSel_2 = _S1118;

#line 4060
            }
            else
            {

#line 4060
                pSel_4 = _S1108;

#line 4060
                lSel_2 = _S1112;

#line 4060
                cSel_2 = _S1109;

#line 4060
                xSel_2 = _S1110;

#line 4060
                nSel_2 = _S1111;

#line 4060
            }

#line 4060
            wsum_6 = wsum_7;

#line 4054
        }
        else
        {

#line 4054
            pSel_4 = _S1108;

#line 4054
            lSel_2 = _S1112;

#line 4054
            cSel_2 = _S1109;

#line 4054
            xSel_2 = _S1110;

#line 4054
            nSel_2 = _S1111;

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
        pSel_4 = _S1108;

#line 4071
        lSel_2 = _S1112;

#line 4071
        cSel_2 = _S1109;

#line 4071
        xSel_2 = _S1110;

#line 4071
        nSel_2 = _S1111;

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


        float3 _S1120 = float3(0.0f) ;

#line 4081
        W_1 = 0.0f;

#line 4081
        lSel_2 = _S1120;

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
        *(kernelContext_56->restir_0+(co_3 + 16U + k_11)) = xSel_2[k_11];
        *(kernelContext_56->restir_0+(co_3 + 19U + k_11)) = nSel_2[k_11];
        *(kernelContext_56->restir_0+(co_3 + 22U + k_11)) = lSel_2[k_11];

#line 4084
        k_11 = k_11 + 1U;

#line 4084
    }

#line 4090
    *(kernelContext_56->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_56->restir_0+(co_3 + 26U)) = m_1;
    float device* _S1121 = kernelContext_56->restir_0+(co_3 + 27U);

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
    *_S1121 = (as_type<float>((k_11)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_4, uint pixel_13, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_57)
{

#line 4098
    Parts_0 _S1122 = st_4->parts_0;

#line 4098
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 4101
        visLit_1 = st_4->visLit_0;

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
        visTotal_1 = st_4->visTotal_0;

#line 4102
    }
    else
    {

#line 4102
        visTotal_1 = 0.0f;

#line 4102
    }

#line 4102
    float3 _S1123 = (&st_4->parts_0)->total_0;

#line 4102
    bool _S1124;

    if(restirCompiled_0)
    {

#line 4104
        _S1124 = st_4->gi_0;

#line 4104
    }
    else
    {

#line 4104
        _S1124 = false;

#line 4104
    }

#line 4104
    float3 radiance_0;

#line 4104
    if(_S1124)
    {


        if((st_4->lambda_0) >= 0.0f)
        {

#line 4109
            *(kernelContext_57->restir_0+(restirScratch_0(pixel_13) + 22U)) = (as_type<float>((0U)));

#line 4108
        }

#line 4108
        float3 _S1125 = giFinish_0(_S1123, pixel_13, kernelContext_57);

#line 4108
        radiance_0 = _S1125;

#line 4104
    }
    else
    {

#line 4104
        radiance_0 = _S1123;

#line 4104
    }

#line 4112
    if(any(isnan(radiance_0)))
    {

#line 4112
        _S1124 = true;

#line 4112
    }
    else
    {

#line 4112
        _S1124 = any(isinf(radiance_0));

#line 4112
    }

#line 4112
    Parts_0 parts_1;

#line 4112
    if(_S1124)
    {
        float3 _S1126 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 4115
            (&parts_1)->total_0 = _S1126;

#line 4115
            (&parts_1)->directDiffuse_0 = _S1126;

#line 4115
            (&parts_1)->indirectDiffuse_0 = _S1126;

#line 4115
            (&parts_1)->specular_0 = _S1126;

#line 4115
            (&parts_1)->transmission_0 = _S1126;

#line 4115
            (&parts_1)->emission_0 = _S1126;

#line 4115
            visLit_1 = 0.0f;

#line 4115
            visTotal_1 = 0.0f;

#line 4115
        }
        else
        {

#line 4115
            parts_1 = _S1122;

#line 4115
        }

#line 4115
        radiance_0 = _S1126;

#line 4112
    }
    else
    {

#line 4112
        parts_1 = _S1122;

#line 4112
    }

#line 4123
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_57->params_0[int(32)] != 0U)
    {
        float l_12 = lum_0(radiance_0);
        uint _S1127 = 3U * pixel_13;

#line 4127
        float device* _S1128 = kernelContext_57->pixelStats_0+_S1127;

#line 4127
        *_S1128 = *_S1128 + 1.0f;
        float device* _S1129 = kernelContext_57->pixelStats_0+(_S1127 + 1U);

#line 4128
        *_S1129 = *_S1129 + l_12;
        float device* _S1130 = kernelContext_57->pixelStats_0+(_S1127 + 2U);

#line 4129
        *_S1130 = *_S1130 + l_12 * l_12;

#line 4124
    }

#line 4132
    if(lightingCompiled_0)
    {

#line 4132
        _S1124 = kernelContext_57->params_0[int(28)] != 0U;

#line 4132
    }
    else
    {

#line 4132
        _S1124 = false;

#line 4132
    }

#line 4132
    if(_S1124)
    {
        uint lo_1 = 89U * pixel_13;

#line 4100
        Parts_0 _S1131 = parts_1;

#line 4135
        float3 _S1132 = float3(0.0f) ;

#line 4135
        if(any((parts_1.directDiffuse_0) != _S1132))
        {
            float device* _S1133 = kernelContext_57->lighting_0+lo_1;

#line 4137
            *_S1133 = *_S1133 + _S1131.directDiffuse_0.x;
            float device* _S1134 = kernelContext_57->lighting_0+(lo_1 + 1U);

#line 4138
            *_S1134 = *_S1134 + _S1131.directDiffuse_0.y;
            float device* _S1135 = kernelContext_57->lighting_0+(lo_1 + 2U);

#line 4139
            *_S1135 = *_S1135 + _S1131.directDiffuse_0.z;

#line 4135
        }

#line 4100
        Parts_0 _S1136 = parts_1;

#line 4141
        if(any((parts_1.indirectDiffuse_0) != _S1132))
        {
            float device* _S1137 = kernelContext_57->lighting_0+(lo_1 + 3U);

#line 4143
            *_S1137 = *_S1137 + _S1136.indirectDiffuse_0.x;
            float device* _S1138 = kernelContext_57->lighting_0+(lo_1 + 4U);

#line 4144
            *_S1138 = *_S1138 + _S1136.indirectDiffuse_0.y;
            float device* _S1139 = kernelContext_57->lighting_0+(lo_1 + 5U);

#line 4145
            *_S1139 = *_S1139 + _S1136.indirectDiffuse_0.z;

#line 4141
        }

#line 4100
        Parts_0 _S1140 = parts_1;

#line 4147
        if(any((parts_1.specular_0) != _S1132))
        {
            float device* _S1141 = kernelContext_57->lighting_0+(lo_1 + 6U);

#line 4149
            *_S1141 = *_S1141 + _S1140.specular_0.x;
            float device* _S1142 = kernelContext_57->lighting_0+(lo_1 + 7U);

#line 4150
            *_S1142 = *_S1142 + _S1140.specular_0.y;
            float device* _S1143 = kernelContext_57->lighting_0+(lo_1 + 8U);

#line 4151
            *_S1143 = *_S1143 + _S1140.specular_0.z;

#line 4147
        }

#line 4100
        Parts_0 _S1144 = parts_1;

#line 4153
        if(any((parts_1.transmission_0) != _S1132))
        {
            float device* _S1145 = kernelContext_57->lighting_0+(lo_1 + 9U);

#line 4155
            *_S1145 = *_S1145 + _S1144.transmission_0.x;
            float device* _S1146 = kernelContext_57->lighting_0+(lo_1 + 10U);

#line 4156
            *_S1146 = *_S1146 + _S1144.transmission_0.y;
            float device* _S1147 = kernelContext_57->lighting_0+(lo_1 + 11U);

#line 4157
            *_S1147 = *_S1147 + _S1144.transmission_0.z;

#line 4153
        }

#line 4100
        Parts_0 _S1148 = parts_1;

#line 4159
        if(any((parts_1.emission_0) != _S1132))
        {
            float device* _S1149 = kernelContext_57->lighting_0+(lo_1 + 12U);

#line 4161
            *_S1149 = *_S1149 + _S1148.emission_0.x;
            float device* _S1150 = kernelContext_57->lighting_0+(lo_1 + 13U);

#line 4162
            *_S1150 = *_S1150 + _S1148.emission_0.y;
            float device* _S1151 = kernelContext_57->lighting_0+(lo_1 + 14U);

#line 4163
            *_S1151 = *_S1151 + _S1148.emission_0.z;

#line 4159
        }

#line 4165
        if(visLit_1 != 0.0f)
        {

#line 4166
            float device* _S1152 = kernelContext_57->lighting_0+(lo_1 + 15U);

#line 4166
            *_S1152 = *_S1152 + visLit_1;

#line 4165
        }

        if(visTotal_1 != 0.0f)
        {

#line 4168
            float device* _S1153 = kernelContext_57->lighting_0+(lo_1 + 16U);

#line 4168
            *_S1153 = *_S1153 + visTotal_1;

#line 4167
        }

#line 4132
    }

#line 4170
    return;
}


#line 14 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* restir_2 [[buffer(19)]], float device* vnormals_1 [[buffer(16)]], uint device* guideGrid_3 [[buffer(20)]], uint device* sceneExt_11 [[buffer(21)]])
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
    (&kernelContext_58)->sceneExt_0 = sceneExt_11;

    uint _S1154 = tid_0.x;

#line 16
    bool ran_0;

#line 16
    if(_S1154 >= params_1[int(0)])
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
    uint _S1155 = tid_0.y;

#line 18
    uint pixel_14 = _S1155 * (&kernelContext_58)->params_0[int(0)] + _S1154;
    uint o_23 = 3U * pixel_14;
    uint _S1156 = o_23 + 1U;

#line 20
    uint _S1157 = o_23 + 2U;

#line 20
    thread float3 accRad_1 = float3(*((&kernelContext_58)->accum_0+o_23), *((&kernelContext_58)->accum_0+_S1156), *((&kernelContext_58)->accum_0+_S1157));

#line 20
    ran_0 = false;

#line 20
    uint k_12 = 0U;

    for(;;)
    {

#line 22
        if(k_12 < ((&kernelContext_58)->params_0)[int(35)])
        {
        }
        else
        {

#line 22
            break;
        }

#line 22
        bool _S1158;

        if((&kernelContext_58)->params_0[int(32)] != 0U)
        {

#line 24
            bool _S1159 = pixelActive_0(pixel_14, &kernelContext_58);

#line 24
            _S1158 = !_S1159;

#line 24
        }
        else
        {

#line 24
            _S1158 = false;

#line 24
        }

#line 24
        if(_S1158)
        {

#line 25
            break;
        }

#line 26
        uint sampleIdx_3 = (&kernelContext_58)->params_0[int(6)] + k_12;

#line 26
        PathState_0 _S1160 = generatePathFor_0(_S1154, _S1155, sampleIdx_3, &kernelContext_58);
        thread PathState_0 st_5 = _S1160;

#line 27
        uint depth_7 = 0U;
        for(;;)
        {

#line 28
            if(depth_7 < ((&kernelContext_58)->params_0)[int(7)])
            {
            }
            else
            {

#line 28
                break;
            }

#line 28
            Hit_0 h_25;

            if(depth_7 == 0U)
            {

#line 30
                Hit_0 _S1161 = tracePrimary_0((&st_5)->org_0, (&st_5)->dir_0, &kernelContext_58);

#line 30
                h_25 = _S1161;

#line 30
            }
            else
            {

#line 30
                Hit_0 _S1162 = traceBounce_0((&st_5)->org_0, (&st_5)->dir_0, (&st_5)->cls_0, &kernelContext_58);

#line 30
                h_25 = _S1162;

#line 30
            }

#line 30
            thread Hit_0 _S1163 = h_25;

#line 30
            bool _S1164 = shadePathGuided_0(&st_5, &_S1163, depth_7, pixel_14, sampleIdx_3, (&kernelContext_58)->guideGrid_0, (&kernelContext_58)->sceneExt_0, &kernelContext_58);
            if(!_S1164)
            {

#line 32
                break;
            }

#line 28
            depth_7 = depth_7 + 1U;

#line 28
        }

#line 28
        thread PathState_0 _S1165 = st_5;

#line 28
        finishPathInto_0(&_S1165, pixel_14, &accRad_1, &kernelContext_58);

#line 22
        uint _S1166 = k_12 + 1U;

#line 22
        ran_0 = true;

#line 22
        k_12 = _S1166;

#line 22
    }

#line 37
    if(ran_0)
    {
        *((&kernelContext_58)->accum_0+o_23) = accRad_1.x;
        *((&kernelContext_58)->accum_0+_S1156) = accRad_1.y;
        *((&kernelContext_58)->accum_0+_S1157) = accRad_1.z;

#line 37
    }

#line 43
    return;
}

