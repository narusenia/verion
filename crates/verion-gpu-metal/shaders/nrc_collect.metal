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

#line 101
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}

struct Rng_0
{
    uint state_0;
};


#line 111
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S1 = pcg_0(this_0->state_0);

#line 113
    this_0->state_0 = _S1;
    return float(_S1 >> 8U) * 5.9604644775390625e-08f;
}


#line 122
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 134
    uint _S2 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S2].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S2].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}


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


#line 86 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* nrcSamples_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* materials_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* envPixels_0;
    float device* restir_0;
};


#line 142
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 142
    return (as_type<float>((kernelContext_0->params_0[i_0])));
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
    float _S3 = q_0.y * fn_0;

#line 1184
    float _S4 = min(floor(_S3), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S4 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S3 - _S4)) );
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
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_1)
{
    uint w_1 = kernelContext_1->params_0[int(0)];
    uint h_0 = kernelContext_1->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1199
    uint fullW_0;
    if(kernelContext_1->params_0[int(108)] > 0U)
    {

#line 1200
        fullW_0 = kernelContext_1->params_0[int(108)];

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
    if(kernelContext_1->params_0[int(109)] > 0U)
    {

#line 1201
        fullH_0 = kernelContext_1->params_0[int(109)];

#line 1201
    }
    else
    {

#line 1201
        fullH_0 = h_0;

#line 1201
    }
    float fpx_0 = float(px_0 + kernelContext_1->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_1->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_1->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_1->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1207
    float _S5 = pf_0(2U, kernelContext_1);

#line 1207
    float _S6 = pf_0(105U, kernelContext_1);

#line 1207
    float pixelAspect_0;

    if(_S6 > 0.0f)
    {

#line 1209
        float _S7 = pf_0(105U, kernelContext_1);

#line 1209
        pixelAspect_0 = _S7;

#line 1209
    }
    else
    {

#line 1209
        pixelAspect_0 = 1.0f;

#line 1209
    }
    float _S8 = float(fullW_0);

#line 1210
    float _S9 = float(fullH_0);

#line 1210
    float aspect_0 = _S8 / _S9 * pixelAspect_0;
    float _S10 = 2.0f * (fpx_0 + qPix_0.x) / _S8 - 1.0f;

#line 1211
    float _S11 = pf_0(39U, kernelContext_1);

#line 1211
    float u_0 = (_S10 + _S11) * aspect_0 * _S5;
    float _S12 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S9;

#line 1212
    float _S13 = pf_0(40U, kernelContext_1);

#line 1212
    float v_1 = (_S12 + _S13) * _S5;
    bool isOrtho_0 = (kernelContext_1->params_0[int(100)] & 1U) != 0U;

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
    float _S14 = pf_0(3U, kernelContext_1);

#line 1214
    float3 dc_0;


    if(_S14 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S15 = kernelContext_1->params_0[int(103)];

#line 1220
        float _S16 = pf_0(104U, kernelContext_1);

#line 1220
        float2 lp_0 = sampleAperture_0(qLens_0, _S14, _S15, _S16);
        if(isOrtho_0)
        {

#line 1221
            float _S17 = pf_0(4U, kernelContext_1);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S18 = normalize(float3(u_0, v_1, - _S17) - lens_1);

#line 1225
            lens_0 = lens_1;

#line 1225
            dc_0 = _S18;

#line 1221
        }
        else
        {

#line 1229
            float3 _S19 = float3(u_0, v_1, -1.0f);

#line 1229
            float _S20 = pf_0(4U, kernelContext_1);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S21 = normalize(_S19 * float3(_S20)  - lens_2);

#line 1231
            lens_0 = lens_2;

#line 1231
            dc_0 = _S21;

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
    float _S22 = pf_0(98U, kernelContext_1);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 1242
        float st_0 = _S23 * _S22;

#line 1242
        float _S24 = pf_0(9U, kernelContext_1);

#line 1242
        float _S25 = pf_0(13U, kernelContext_1);

#line 1242
        float _S26 = pf_0(17U, kernelContext_1);

#line 1249
        float3 _S27 = float3(_S24, _S25, _S26);

#line 1249
        float _S28 = pf_0(87U, kernelContext_1);

#line 1249
        float _S29 = pf_0(91U, kernelContext_1);

#line 1249
        float _S30 = pf_0(95U, kernelContext_1);

        float3 _S31 = float3(st_0) ;

#line 1248
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 1248
        float _S32 = pf_0(10U, kernelContext_1);

#line 1248
        float _S33 = pf_0(14U, kernelContext_1);

#line 1248
        float _S34 = pf_0(18U, kernelContext_1);

#line 1254
        float3 _S35 = float3(_S32, _S33, _S34);

#line 1254
        float _S36 = pf_0(88U, kernelContext_1);

#line 1254
        float _S37 = pf_0(92U, kernelContext_1);

#line 1254
        float _S38 = pf_0(96U, kernelContext_1);

#line 1253
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 1253
        float _S39 = pf_0(11U, kernelContext_1);

#line 1253
        float _S40 = pf_0(15U, kernelContext_1);

#line 1253
        float _S41 = pf_0(19U, kernelContext_1);

#line 1259
        float3 _S42 = float3(_S39, _S40, _S41);

#line 1259
        float _S43 = pf_0(89U, kernelContext_1);

#line 1259
        float _S44 = pf_0(93U, kernelContext_1);

#line 1259
        float _S45 = pf_0(97U, kernelContext_1);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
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
            uint _S46 = 4U * r_1;

#line 1273
            uint _S47 = 8U + _S46;

#line 1273
            uint _S48 = 9U + _S46;

#line 1273
            uint _S49 = 10U + _S46;

#line 1273
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_1->params_0[_S47]))) * lens_0.x + (as_type<float>((kernelContext_1->params_0[_S48]))) * lens_0.y + (as_type<float>((kernelContext_1->params_0[_S49]))) * lens_0.z + (as_type<float>((kernelContext_1->params_0[11U + _S46])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_1->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_1->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_1->params_0[_S49]))) * dc_0.z;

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
    float3 _S50 = float3(0.0f) ;

#line 1294
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 1294
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 1294
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 1294
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 1294
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 1294
    (&(&s_1)->parts_0)->emission_0 = _S50;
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
Hit_0 traceClosestMasked_0(float3 org_1, float3 dir_1, float tMin_0, float tMax_0, uint rayMask_0, KernelContext_0 thread* kernelContext_2)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = tMin_0;
    (&ray_0)->TMax_0 = tMax_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
    (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_2->scene_0), (rayMask_0), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 1307
        bool _S51 = ((&q_1)->next());

#line 1307
        if(_S51)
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
    uint _S52 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1309
    bool _S53 = _S52 == 1U;

#line 1309
    (&h_1)->hit_0 = _S53;

#line 1309
    uint _S54;
    if(_S53)
    {

#line 1310
        uint _S55 = ((&q_1)->get_committed_instance_id());

#line 1310
        _S54 = _S55;

#line 1310
    }
    else
    {

#line 1310
        _S54 = 0U;

#line 1310
    }

#line 1310
    (&h_1)->inst_0 = _S54;
    if((&h_1)->hit_0)
    {

#line 1311
        uint _S56 = ((&q_1)->get_committed_primitive_id());

#line 1311
        _S54 = _S56;

#line 1311
    }
    else
    {

#line 1311
        _S54 = 0U;

#line 1311
    }

#line 1311
    (&h_1)->prim_0 = _S54;

#line 1311
    float _S57;
    if((&h_1)->hit_0)
    {

#line 1312
        float _S58 = ((&q_1)->get_committed_distance());

#line 1312
        _S57 = _S58;

#line 1312
    }
    else
    {

#line 1312
        _S57 = 0.0f;

#line 1312
    }

#line 1312
    (&h_1)->t_0 = _S57;

#line 1312
    float2 _S59;
    if((&h_1)->hit_0)
    {

#line 1313
        float2 _S60 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1313
        _S59 = _S60;

#line 1313
    }
    else
    {

#line 1313
        _S59 = float2(0.0f) ;

#line 1313
    }

#line 1313
    (&h_1)->bary_0 = _S59;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1323
Hit_0 traceClosest_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_3)
{

#line 1323
    Hit_0 _S61 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 255U, kernelContext_3);

    return _S61;
}


#line 170
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_4)
{

#line 170
    uint _S62 = 3U * v_2;

#line 170
    return float3(kernelContext_4->positions_0[_S62], kernelContext_4->positions_0[_S62 + 1U], kernelContext_4->positions_0[_S62 + 2U]);
}


#line 172
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 186
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_5)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_5->instances_0[base_0]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_5->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_5->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_5->instances_0[base_0 + 11U]))));
    return xf_0;
}

float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 219
float3 transformPoint_0(uint base_1, float3 p_1, KernelContext_0 thread* kernelContext_6)
{

#line 219
    InstXform_0 _S63 = loadInstXform_0(base_1, kernelContext_6);

#line 219
    thread InstXform_0 _S64 = _S63;

#line 219
    float3 _S65 = xformPoint_0(&_S64, p_1);

    return _S65;
}


#line 231
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_7)
{

#line 231
    uint _S66 = 3U * v_3;

#line 231
    return float3(kernelContext_7->vnormals_0[_S66], kernelContext_7->vnormals_0[_S66 + 1U], kernelContext_7->vnormals_0[_S66 + 2U]);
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
    float3 _S67 = xf_2->r1_0.xyz;

#line 205
    float3 _S68 = xf_2->r2_0.xyz;

#line 205
    float3 c0_1 = cross(_S67, _S68);
    float3 _S69 = xf_2->r0_0.xyz;

#line 206
    float s_2;

#line 206
    if((dot(_S69, c0_1)) < 0.0f)
    {

#line 206
        s_2 = -1.0f;

#line 206
    }
    else
    {

#line 206
        s_2 = 1.0f;

#line 206
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_2)  * c0_1;
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S68, _S69);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S69, _S67);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_0, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 226
float3 transformNormal_0(uint base_2, float3 n_1, KernelContext_0 thread* kernelContext_8)
{

#line 226
    InstXform_0 _S70 = loadInstXform_0(base_2, kernelContext_8);

#line 226
    thread InstXform_0 _S71 = _S70;

#line 226
    NormalXform_0 _S72 = makeNormalXform_0(&_S71);

#line 226
    thread NormalXform_0 _S73 = _S72;

#line 226
    float3 _S74 = xformNormal_0(&_S73, n_1);

    return _S74;
}


#line 489
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_9)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_9->texInfo_0[ti_0 + 1U], kernelContext_9->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_9->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_9->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_9->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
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
    float _S75 = eta_0 * cost_0;

#line 282
    float rs_0 = (cosi_0 - _S75) / (cosi_0 + _S75);
    float _S76 = eta_0 * cosi_0;

#line 283
    float rp_0 = (_S76 - cost_0) / (_S76 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 4 "shaders/include/nrc_trace.slang"
struct NrcVertex_0
{
    float3 p_2;
    float3 n_2;
    float3 albedo_0;
    uint inst_1;
    bool eligible_0;
};

NrcVertex_0 nrcVertex_0(const Hit_0 thread* hq_0, float3 org_3, float3 dir_3, KernelContext_0 thread* kernelContext_10)
{

#line 13
    uint _S77 = hq_0->inst_0;

    uint inst_2 = hq_0->inst_0 * 16U;
    uint tri_0 = kernelContext_10->instances_0[inst_2 + 1U] + 3U * hq_0->prim_0;
    uint vo_0 = kernelContext_10->instances_0[inst_2];
    uint _S78 = inst_2 + 4U;

#line 18
    float3 _S79 = vertexPos_0(kernelContext_10->indices_0[tri_0] + vo_0, kernelContext_10);

#line 18
    float3 _S80 = transformPoint_0(_S78, _S79, kernelContext_10);
    uint _S81 = tri_0 + 1U;

#line 19
    float3 _S82 = vertexPos_0(kernelContext_10->indices_0[_S81] + vo_0, kernelContext_10);

#line 19
    float3 _S83 = transformPoint_0(_S78, _S82, kernelContext_10);
    uint _S84 = tri_0 + 2U;

#line 20
    float3 _S85 = vertexPos_0(kernelContext_10->indices_0[_S84] + vo_0, kernelContext_10);

#line 20
    float3 _S86 = transformPoint_0(_S78, _S85, kernelContext_10);
    float3 _S87 = _S83 - _S80;

#line 21
    float3 _S88 = _S86 - _S80;

#line 21
    float3 nOut_0 = normalize(cross(_S87, _S88));
    float3 wo_0 = - dir_3;
    bool outside_0 = (dot(nOut_0, wo_0)) > 0.0f;

#line 23
    float3 ng_0;
    if(outside_0)
    {

#line 24
        ng_0 = nOut_0;

#line 24
    }
    else
    {

#line 24
        ng_0 = - nOut_0;

#line 24
    }
    float3 hit_1 = org_3 + dir_3 * float3(hq_0->t_0) ;


    float3 e3_0 = hit_1 - _S80;
    float d11_0 = dot(_S87, _S87);
    float d12_0 = dot(_S87, _S88);
    float d22_0 = dot(_S88, _S88);
    float _S89 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
    float _S90 = dot(e3_0, _S87);

#line 33
    float _S91 = dot(e3_0, _S88);

#line 33
    float b1_0 = (d22_0 * _S90 - d12_0 * _S91) / _S89;
    float b2_0 = (d11_0 * _S91 - d12_0 * _S90) / _S89;
    float _S92 = 1.0f - b1_0 - b2_0;

#line 35
    float3 _S93 = vertexNormal_0(kernelContext_10->indices_0[tri_0] + vo_0, kernelContext_10);

#line 35
    float3 _S94 = float3(_S92)  * _S93;

#line 35
    float3 _S95 = vertexNormal_0(kernelContext_10->indices_0[_S81] + vo_0, kernelContext_10);

#line 35
    float3 _S96 = _S94 + float3(b1_0)  * _S95;

#line 35
    float3 _S97 = vertexNormal_0(kernelContext_10->indices_0[_S84] + vo_0, kernelContext_10);

#line 35
    float3 nsObj_0 = _S96 + float3(b2_0)  * _S97;

#line 35
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 37
        float3 _S98 = transformNormal_0(_S78, nsObj_0, kernelContext_10);

        float3 ns_1 = normalize(_S98);
        if((dot(ns_1, nOut_0)) < 0.0f)
        {

#line 40
            ns_0 = - ns_1;

#line 40
        }
        else
        {

#line 40
            ns_0 = ns_1;

#line 40
        }

#line 37
    }
    else
    {

#line 37
        ns_0 = nOut_0;

#line 37
    }

#line 37
    float3 n_3;

#line 43
    if(outside_0)
    {

#line 43
        n_3 = ns_0;

#line 43
    }
    else
    {

#line 43
        n_3 = - ns_0;

#line 43
    }
    uint mi_0 = kernelContext_10->instances_0[inst_2 + 2U] * 56U;
    float3 albedo_1 = float3(kernelContext_10->materials_0[mi_0], kernelContext_10->materials_0[mi_0 + 1U], kernelContext_10->materials_0[mi_0 + 2U]);
    uint texBase_0 = uint(kernelContext_10->materials_0[mi_0 + 10U]);
    uint texMR_0 = uint(kernelContext_10->materials_0[mi_0 + 11U]);
    float metallic_0 = kernelContext_10->materials_0[mi_0 + 6U];

#line 48
    float3 albedo_2;

#line 48
    float metallic_1;
    if((texBase_0 + texMR_0) > 0U)
    {
        float2 uv0_0 = float2(kernelContext_10->uvs_0[8U * (kernelContext_10->indices_0[tri_0] + vo_0)], kernelContext_10->uvs_0[8U * (kernelContext_10->indices_0[tri_0] + vo_0) + 1U]);


        float2 uv_1 = uv0_0 + float2(b1_0)  * (float2(kernelContext_10->uvs_0[8U * (kernelContext_10->indices_0[_S81] + vo_0)], kernelContext_10->uvs_0[8U * (kernelContext_10->indices_0[_S81] + vo_0) + 1U]) - uv0_0) + float2(b2_0)  * (float2(kernelContext_10->uvs_0[8U * (kernelContext_10->indices_0[_S84] + vo_0)], kernelContext_10->uvs_0[8U * (kernelContext_10->indices_0[_S84] + vo_0) + 1U]) - uv0_0);

        if(texBase_0 > 0U)
        {

#line 56
            float3 _S99 = sampleTexture_0(texBase_0 - 1U, uv_1, 0.0f, kernelContext_10);

#line 56
            albedo_2 = albedo_1 * _S99;

#line 56
        }
        else
        {

#line 56
            albedo_2 = albedo_1;

#line 56
        }

        if(texMR_0 > 0U)
        {

#line 58
            float3 _S100 = sampleTexture_0(texMR_0 - 1U, uv_1, 0.0f, kernelContext_10);

#line 58
            metallic_1 = metallic_0 * _S100.z;

#line 58
        }
        else
        {

#line 58
            metallic_1 = metallic_0;

#line 58
        }

#line 49
    }
    else
    {

#line 49
        metallic_1 = metallic_0;

#line 49
        albedo_2 = albedo_1;

#line 49
    }

#line 61
    float _S101 = max(kernelContext_10->materials_0[mi_0 + 18U], max(kernelContext_10->materials_0[mi_0 + 19U], kernelContext_10->materials_0[mi_0 + 20U]));
    thread NrcVertex_0 v_4;
    (&v_4)->p_2 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
    (&v_4)->n_2 = n_3;
    (&v_4)->inst_1 = _S77;

#line 65
    bool _S102;
    if(metallic_1 == 0.0f)
    {

#line 66
        _S102 = kernelContext_10->materials_0[mi_0 + 8U] == 0.0f;

#line 66
    }
    else
    {

#line 66
        _S102 = false;

#line 66
    }

#line 66
    if(_S102)
    {

#line 66
        _S102 = kernelContext_10->materials_0[mi_0 + 15U] == 0.0f;

#line 66
    }
    else
    {

#line 66
        _S102 = false;

#line 66
    }

#line 66
    if(_S102)
    {

#line 66
        _S102 = _S101 == 0.0f;

#line 66
    }
    else
    {

#line 66
        _S102 = false;

#line 66
    }

#line 66
    (&v_4)->eligible_0 = _S102;



    (&v_4)->albedo_0 = albedo_2 * float3((1.0f - fresnelDielectric_0(max(dot(wo_0, n_3), 0.05000000074505806f), kernelContext_10->materials_0[mi_0 + 9U]))) ;
    return v_4;
}


#line 289 "shaders/include/pt_core.slang"
void basis_0(float3 n_4, float3 thread* t_1, float3 thread* b_0)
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
    float3 _S103 = normalize(cross(n_4, a_1));

#line 292
    *b_0 = _S103;
    *t_1 = cross(_S103, n_4);
    return;
}


#line 233
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_2 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_2 * cos(phi_0), r_2 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 162 "shaders/include/nrc_trace.slang"
float3 cosineDir_0(float3 n_5, Rng_0 thread* rng_2)
{
    thread float3 t_2;

#line 164
    thread float3 b_1;
    basis_0(n_5, &t_2, &b_1);
    float _S104 = Rng_next_0(rng_2);

#line 166
    float _S105 = Rng_next_0(rng_2);

#line 166
    float3 l_0 = cosineLocal_0(_S104, _S105);
    return normalize(float3(l_0.x)  * t_2 + float3(l_0.y)  * b_1 + float3(l_0.z)  * n_5);
}


#line 333 "shaders/include/pt_core.slang"
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_11)
{

#line 333
    return kernelContext_11->lights_0[kernelContext_11->params_0[int(5)] * 20U + 5888U + 2U * inst_3];
}


#line 365
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_12)
{
    float _S106 = dot(d_0, float3((as_type<float>((kernelContext_12->lights_0[po_0]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 2U])))));
    float _S107 = dot(d_0, float3((as_type<float>((kernelContext_12->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_12->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 370
    float ph_0;
    if((abs(_S106) + abs(_S107)) > 1.00000001168609742e-07f)
    {

#line 371
        ph_0 = degrees_0(atan2(_S107, _S106));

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

    uint _S108 = min(uint(th_0), 179U);
    uint _S109 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S108);

    uint t_3 = po_0 + 9U;
    uint _S110 = t_3 + _S109 * 181U + _S108;
    uint _S111 = t_3 + (_S109 + 1U) * 181U + _S108;
    return mix(mix((as_type<float>((kernelContext_12->lights_0[_S110]))), (as_type<float>((kernelContext_12->lights_0[_S110 + 1U]))), ft_0), mix((as_type<float>((kernelContext_12->lights_0[_S111]))), (as_type<float>((kernelContext_12->lights_0[_S111 + 1U]))), ft_0), ph_0 - float(_S109));
}


#line 765
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_13)
{
    uint _S112 = instIdx_0 * 16U;

#line 767
    uint mi_1 = kernelContext_13->instances_0[_S112 + 2U] * 56U;
    float op_0 = kernelContext_13->materials_0[mi_1 + 22U];
    uint tex_1 = uint(kernelContext_13->materials_0[mi_1 + 23U]);

#line 769
    bool _S113;
    if(tex_1 > 0U)
    {

#line 770
        _S113 = op_0 > 0.0f;

#line 770
    }
    else
    {

#line 770
        _S113 = false;

#line 770
    }

#line 770
    float op_1;

#line 770
    if(_S113)
    {
        uint tri_1 = kernelContext_13->instances_0[_S112 + 1U] + 3U * prim_1;
        uint vo_1 = kernelContext_13->instances_0[_S112];
        float2 uv0_1 = float2(kernelContext_13->uvs_0[8U * (kernelContext_13->indices_0[tri_1] + vo_1)], kernelContext_13->uvs_0[8U * (kernelContext_13->indices_0[tri_1] + vo_1) + 1U]);
        uint _S114 = tri_1 + 1U;
        uint _S115 = tri_1 + 2U;

#line 776
        float3 _S116 = sampleTexture_0(tex_1 - 1U, uv0_1 + float2(bary_1.x)  * (float2(kernelContext_13->uvs_0[8U * (kernelContext_13->indices_0[_S114] + vo_1)], kernelContext_13->uvs_0[8U * (kernelContext_13->indices_0[_S114] + vo_1) + 1U]) - uv0_1) + float2(bary_1.y)  * (float2(kernelContext_13->uvs_0[8U * (kernelContext_13->indices_0[_S115] + vo_1)], kernelContext_13->uvs_0[8U * (kernelContext_13->indices_0[_S115] + vo_1) + 1U]) - uv0_1), 0.0f, kernelContext_13);

#line 776
        op_1 = op_0 * _S116.x;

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



bool occluded_0(float3 o_0, float3 d_1, float tmax_0, KernelContext_0 thread* kernelContext_14)
{

#line 784
    bool _S117;

    if(!alphaCompiled_0)
    {

#line 786
        _S117 = true;

#line 786
    }
    else
    {

#line 786
        _S117 = kernelContext_14->params_0[int(81)] == 0U;

#line 786
    }

#line 786
    if(_S117)
    {
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = o_0;
        (&ray_1)->Direction_0 = d_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_14->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 795
            bool _S118 = ((&q_2)->next());

#line 795
            if(_S118)
            {
            }
            else
            {

#line 795
                break;
            }

#line 795
        }
        uint _S119 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 796
        return _S119 == 1U;
    }

#line 796
    uint layer_0 = 0U;

#line 796
    float3 _S120 = o_0;

#line 796
    float _S121 = tmax_0;

    for(;;)
    {

#line 798
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 798
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S120;
        (&ray_2)->Direction_0 = d_1;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S121;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_14->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 807
            bool _S122 = ((&q_3)->next());

#line 807
            if(_S122)
            {
            }
            else
            {

#line 807
                break;
            }

#line 807
        }
        uint _S123 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 808
        if(_S123 != 1U)
        {

#line 809
            return false;
        }

#line 810
        uint _S124 = ((&q_3)->get_committed_instance_id());

#line 810
        uint _S125 = ((&q_3)->get_committed_primitive_id());

#line 810
        float2 _S126 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 810
        float _S127 = opacityAt_0(_S124, _S125, _S126, kernelContext_14);
        if(_S127 >= 1.0f)
        {

#line 812
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S120.x))) * 73856093U) ^ ((as_type<uint>((_S120.y))) * 19349663U)) ^ ((as_type<uint>((_S120.z))) * 83492791U)) ^ ((as_type<uint>((d_1.x))) * 2654435761U)) ^ ((as_type<uint>((d_1.y))) * 40503U)) ^ ((as_type<uint>((d_1.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S127)
        {

#line 821
            return true;
        }

#line 822
        float _S128 = ((&q_3)->get_committed_distance());

#line 822
        float adv_0 = _S128 + 9.9999997473787516e-05f;
        float3 _S129 = _S120 + d_1 * float3(adv_0) ;
        float _S130 = _S121 - adv_0;
        if(_S130 <= 0.0f)
        {

#line 826
            return false;
        }

#line 798
        layer_0 = layer_0 + 1U;

#line 798
        _S120 = _S129;

#line 798
        _S121 = _S130;

#line 798
    }

#line 828
    return true;
}


#line 465
uint sampleAlias_0(float device* table_0, uint base_3, uint n_6, float u_1)
{
    float x_1 = u_1 * float(n_6);
    uint _S131 = min(uint(x_1), n_6 - 1U);

    uint _S132 = base_3 + 2U * _S131;

#line 470
    uint _S133;

#line 470
    if((x_1 - float(_S131)) < table_0[_S132])
    {

#line 470
        _S133 = _S131;

#line 470
    }
    else
    {

#line 470
        _S133 = (as_type<uint>((table_0[_S132 + 1U])));

#line 470
    }

#line 470
    return _S133;
}


#line 407
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_15)
{
    uint o_1 = 3U * (j_0 * kernelContext_15->params_0[int(24)] + i_1);
    return float3(kernelContext_15->envPixels_0[o_1], kernelContext_15->envPixels_0[o_1 + 1U], kernelContext_15->envPixels_0[o_1 + 2U]);
}


#line 320
float lum_0(float3 c_0)
{

#line 320
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 473
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_16)
{
    uint w_2 = kernelContext_16->params_0[int(24)];
    uint h_5 = kernelContext_16->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_16->envMarginal_0, 0U, h_5, u1_1);
    uint i_2 = sampleAlias_0(kernelContext_16->envCond_0, j_1 * w_2 * 2U, w_2, u2_1);
    float phi_1 = ((float(i_2) + u3_0) / float(w_2) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 481
    float3 _S134 = envTexel_0(i_2, j_1, kernelContext_16);
    *le_0 = _S134;
    float _S135 = lum_0(_S134);

#line 483
    float _S136 = pf_0(26U, kernelContext_16);

#line 483
    *pdf_0 = _S135 * _S136;
    return float3(st_1 * sin(phi_1), cos(theta_0), - st_1 * cos(phi_1));
}


#line 76 "shaders/include/nrc_trace.slang"
float3 nrcDirect_0(const NrcVertex_0 thread* v_5, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_17)
{

#line 76
    bool chooseEnv_0;

#line 76
    bool _S137;

#line 76
    float3 _S138 = v_5->p_2;

#line 76
    float3 _S139 = v_5->n_2;



    float3 _S140 = float3(0.0f) ;
    uint _S141 = kernelContext_17->params_0[int(5)];
    uint emitterCount_0 = kernelContext_17->params_0[int(23)];
    bool hasEnv_0 = kernelContext_17->params_0[int(24)] > 0U;

#line 83
    float pEnv_0;
    if(hasEnv_0)
    {

#line 84
        if(emitterCount_0 > 0U)
        {

#line 84
            pEnv_0 = 0.5f;

#line 84
        }
        else
        {

#line 84
            pEnv_0 = 1.0f;

#line 84
        }

#line 84
    }
    else
    {

#line 84
        pEnv_0 = 0.0f;

#line 84
    }

#line 84
    uint li_0 = 0U;

#line 84
    float3 sum_0 = _S140;
    for(;;)
    {

#line 85
        if(li_0 < _S141)
        {
        }
        else
        {

#line 85
            break;
        }
        uint o_2 = li_0 * 20U;
        if(kernelContext_17->lights_0[o_2] == 3U)
        {

#line 88
            chooseEnv_0 = true;

#line 88
        }
        else
        {

#line 88
            uint _S142 = kernelContext_17->lights_0[o_2 + 14U];

#line 88
            uint _S143 = recvMask_0(v_5->inst_1, kernelContext_17);

#line 88
            chooseEnv_0 = (_S142 & _S143) == 0U;

#line 88
        }

#line 88
        if(chooseEnv_0)
        {

#line 89
            li_0 = li_0 + 1U;

#line 85
            continue;
        }



        float3 col_0 = float3((as_type<float>((kernelContext_17->lights_0[o_2 + 1U]))), (as_type<float>((kernelContext_17->lights_0[o_2 + 2U]))), (as_type<float>((kernelContext_17->lights_0[o_2 + 3U])))) * float3((as_type<float>((kernelContext_17->lights_0[o_2 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_17->lights_0[o_2 + 5U]))), (as_type<float>((kernelContext_17->lights_0[o_2 + 6U]))), (as_type<float>((kernelContext_17->lights_0[o_2 + 7U]))));

#line 91
        float dist_0;

#line 91
        float3 wi_0;

#line 91
        float3 li_1;



        if(kernelContext_17->lights_0[o_2] == 1U)
        {

#line 95
            wi_0 = - normalize(vec_0);

#line 95
            dist_0 = 1.00000001504746622e+30f;

#line 95
            li_1 = col_0;

#line 95
        }
        else
        {

#line 103
            float3 toL_0 = vec_0 - _S138;
            float d2_0 = dot(toL_0, toL_0);
            float dist_1 = sqrt(d2_0);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 li_2 = col_0 / float3(d2_0) ;
            uint _S144 = o_2 + 15U;

#line 108
            if(kernelContext_17->lights_0[_S144] != 0U)
            {

#line 108
                float _S145 = iesFactor_0(kernelContext_17->lights_0[_S144] - 1U, - wi_1, kernelContext_17);

#line 108
                wi_0 = li_2 * float3(_S145) ;

#line 108
            }
            else
            {

#line 108
                wi_0 = li_2;

#line 108
            }

            if(kernelContext_17->lights_0[o_2] == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_17->lights_0[o_2 + 8U]))), (as_type<float>((kernelContext_17->lights_0[o_2 + 9U]))), (as_type<float>((kernelContext_17->lights_0[o_2 + 10U])))), - wi_1) * (as_type<float>((kernelContext_17->lights_0[o_2 + 11U]))) + (as_type<float>((kernelContext_17->lights_0[o_2 + 12U]))));

#line 113
                li_1 = wi_0 * float3((att_0 * att_0)) ;

#line 110
            }
            else
            {

#line 110
                li_1 = wi_0;

#line 110
            }

#line 110
            wi_0 = wi_1;

#line 110
            dist_0 = dist_1;

#line 95
        }

#line 117
        float c_1 = dot(_S139, wi_0);
        if(c_1 > 0.0f)
        {

#line 118
            bool _S146 = occluded_0(_S138, wi_0, dist_0 - 0.0010000000474974513f, kernelContext_17);

#line 118
            _S137 = !_S146;

#line 118
        }
        else
        {

#line 118
            _S137 = false;

#line 118
        }

#line 118
        float3 sum_1;

#line 118
        if(_S137)
        {

#line 118
            sum_1 = sum_0 + li_1 * float3(c_1)  / float3(3.1415927410125732f) ;

#line 118
        }
        else
        {

#line 118
            sum_1 = sum_0;

#line 118
        }

#line 118
        sum_0 = sum_1;

#line 85
        li_0 = li_0 + 1U;

#line 85
    }

#line 121
    if(hasEnv_0)
    {

#line 121
        float _S147 = Rng_next_0(rng_3);

#line 121
        chooseEnv_0 = _S147 < pEnv_0;

#line 121
    }
    else
    {

#line 121
        chooseEnv_0 = false;

#line 121
    }
    if(emitterCount_0 > 0U)
    {

#line 122
        _S137 = !chooseEnv_0;

#line 122
    }
    else
    {

#line 122
        _S137 = false;

#line 122
    }

#line 122
    if(_S137)
    {
        float ue_0 = Rng_next_0(rng_3);
        float ua_0 = Rng_next_0(rng_3);
        float ub_0 = Rng_next_0(rng_3);

        uint e_0 = sampleAlias_0(kernelContext_17->emitCdf_0, 0U, emitterCount_0, ue_0) * 16U;
        float3 a_2 = float3(kernelContext_17->emitters_0[e_0], kernelContext_17->emitters_0[e_0 + 1U], kernelContext_17->emitters_0[e_0 + 2U]);
        float3 b_2 = float3(kernelContext_17->emitters_0[e_0 + 3U], kernelContext_17->emitters_0[e_0 + 4U], kernelContext_17->emitters_0[e_0 + 5U]);
        float3 c_2 = float3(kernelContext_17->emitters_0[e_0 + 6U], kernelContext_17->emitters_0[e_0 + 7U], kernelContext_17->emitters_0[e_0 + 8U]);
        float su_0 = sqrt(ua_0);

        float3 toL_1 = a_2 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - ub_0)))  + c_2 * float3((su_0 * ub_0))  - _S138;
        float d2_1 = dot(toL_1, toL_1);
        float dist_2 = sqrt(d2_1);
        float3 wi_2 = toL_1 / float3(dist_2) ;
        float cosl_0 = abs(dot(normalize(cross(b_2 - a_2, c_2 - a_2)), wi_2));
        float cosi_1 = dot(_S139, wi_2);
        if(cosi_1 > 0.0f)
        {

#line 140
            _S137 = cosl_0 > 9.9999997473787516e-06f;

#line 140
        }
        else
        {

#line 140
            _S137 = false;

#line 140
        }

#line 140
        if(_S137)
        {

#line 140
            uint _S148 = (as_type<uint>((kernelContext_17->emitters_0[e_0 + 14U])));

#line 140
            uint _S149 = recvMask_0(v_5->inst_1, kernelContext_17);

#line 140
            _S137 = (_S148 & _S149) != 0U;

#line 140
        }
        else
        {

#line 140
            _S137 = false;

#line 140
        }

#line 140
        if(_S137)
        {

#line 140
            bool _S150 = occluded_0(_S138, wi_2, dist_2 * 0.99900001287460327f, kernelContext_17);

#line 140
            _S137 = !_S150;

#line 140
        }
        else
        {

#line 140
            _S137 = false;

#line 140
        }

#line 140
        if(_S137)
        {

#line 140
            sum_0 = sum_0 + float3(kernelContext_17->emitters_0[e_0 + 9U], kernelContext_17->emitters_0[e_0 + 10U], kernelContext_17->emitters_0[e_0 + 11U]) / float3(((1.0f - pEnv_0) * kernelContext_17->emitters_0[e_0 + 13U] * d2_1 / (kernelContext_17->emitters_0[e_0 + 12U] * cosl_0)))  * float3(cosi_1)  / float3(3.1415927410125732f) ;

#line 140
        }

#line 122
    }

#line 146
    if(chooseEnv_0)
    {
        float e1_0 = Rng_next_0(rng_3);
        float e2_0 = Rng_next_0(rng_3);
        float e3_1 = Rng_next_0(rng_3);
        float e4_0 = Rng_next_0(rng_3);
        thread float pdfE_0;
        thread float3 leE_0;

#line 153
        float3 _S151 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_17);

        float cosi_2 = dot(_S139, _S151);
        if(pdfE_0 > 0.0f)
        {

#line 156
            chooseEnv_0 = cosi_2 > 0.0f;

#line 156
        }
        else
        {

#line 156
            chooseEnv_0 = false;

#line 156
        }

#line 156
        if(chooseEnv_0)
        {

#line 156
            bool _S152 = occluded_0(_S138, _S151, 1.00000001504746622e+30f, kernelContext_17);

#line 156
            chooseEnv_0 = !_S152;

#line 156
        }
        else
        {

#line 156
            chooseEnv_0 = false;

#line 156
        }

#line 156
        if(chooseEnv_0)
        {

#line 156
            sum_0 = sum_0 + leE_0 / float3((pEnv_0 * pdfE_0))  * float3(cosi_2)  / float3(3.1415927410125732f) ;

#line 156
        }

#line 146
    }

#line 159
    return sum_0;
}


#line 159 "shaders/include/pt_core.slang"
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_18)
{

#line 159
    float _S153 = pf_0(45U, kernelContext_18);

#line 159
    float _S154 = pf_0(46U, kernelContext_18);

#line 159
    float _S155 = pf_0(47U, kernelContext_18);

#line 159
    float _S156 = pf_0(48U, kernelContext_18);

#line 159
    return float4(_S153, _S154, _S155, _S156);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_3, KernelContext_0 thread* kernelContext_19)
{

#line 53
    float4 _S157 = nrcBounds_0(kernelContext_19);

#line 53
    return saturate((p_3 - _S157.xyz) * float3(_S157.w) );
}


#line 29
float nrcLevelRes_0(uint l_1)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_1)));
}


#line 24
uint nrcHash_0(uint3 c_3, uint level_0)
{
    return ((((c_3.x) ^ (c_3.y * 2654435761U)) ^ (c_3.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_2, uint level_1, uint k_0, uint thread* slot_0, float thread* w_3)
{

    float3 s_3 = u_2 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_3);
    float3 t_4 = s_3 - f_0;
    uint _S158 = k_0 & 1U;

#line 47
    uint _S159 = (k_0 >> 1U) & 1U;

#line 47
    uint _S160 = (k_0 >> 2U) & 1U;
    uint3 c_4 = uint3(f_0) + uint3(_S158, _S159, _S160);

#line 48
    float _S161;
    if(_S158 != 0U)
    {

#line 49
        _S161 = t_4.x;

#line 49
    }
    else
    {

#line 49
        _S161 = 1.0f - t_4.x;

#line 49
    }

#line 49
    float _S162;

#line 49
    if(_S159 != 0U)
    {

#line 49
        _S162 = t_4.y;

#line 49
    }
    else
    {

#line 49
        _S162 = 1.0f - t_4.y;

#line 49
    }

#line 49
    float _S163 = _S161 * _S162;

#line 49
    if(_S160 != 0U)
    {

#line 49
        _S161 = t_4.z;

#line 49
    }
    else
    {

#line 49
        _S161 = 1.0f - t_4.z;

#line 49
    }

#line 49
    *w_3 = _S163 * _S161;
    *slot_0 = (level_1 * 32768U + nrcHash_0(c_4, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_2)
{

#line 55
    float _S164;

#line 55
    if(x_2 > 20.0f)
    {

#line 55
        _S164 = x_2;

#line 55
    }
    else
    {

#line 55
        _S164 = log(1.0f + exp(x_2));

#line 55
    }

#line 55
    return _S164;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_3;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_0;
    array<float, int(3)> pre3_0;
    float3 y_0;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_4, float3 n_7, KernelContext_0 thread* kernelContext_20)
{

#line 57
    uint k_1;

#line 57
    float f0_0;

    thread NrcAct_0 a_3;

#line 59
    float3 _S165 = nrcUnit_0(p_4, kernelContext_20);

#line 59
    uint l_2 = 0U;

    for(;;)
    {

#line 61
        if(l_2 < 8U)
        {
        }
        else
        {

#line 61
            break;
        }

#line 61
        k_1 = 0U;

#line 61
        f0_0 = 0.0f;

#line 61
        float f1_0 = 0.0f;


        for(;;)
        {

#line 64
            if(k_1 < 8U)
            {
            }
            else
            {

#line 64
                break;
            }
            thread uint slot_1;
            thread float w_4;
            nrcCorner_0(_S165, l_2, k_1, &slot_1, &w_4);
            float f0_1 = f0_0 + w_4 * *(kernelContext_20->restir_0+slot_1);
            float f1_1 = f1_0 + w_4 * *(kernelContext_20->restir_0+(slot_1 + 1U));

#line 64
            k_1 = k_1 + 1U;

#line 64
            f0_0 = f0_1;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S166 = 2U * l_2;

#line 72
        (&a_3)->x_3[_S166] = f0_0;
        (&a_3)->x_3[_S166 + 1U] = f1_0;

#line 61
        l_2 = l_2 + 1U;

#line 61
    }

#line 61
    k_1 = 0U;

#line 75
    for(;;)
    {

#line 75
        if(k_1 < 3U)
        {
        }
        else
        {

#line 75
            break;
        }

#line 76
        (&a_3)->x_3[16U + k_1] = n_7[k_1];

#line 75
        k_1 = k_1 + 1U;

#line 75
    }

#line 75
    uint j_2 = 0U;

    for(;;)
    {

#line 77
        if(j_2 < 32U)
        {
        }
        else
        {

#line 77
            break;
        }
        float device* _S167 = kernelContext_20->restir_0+(524896U + j_2);

#line 79
        k_1 = 0U;

#line 79
        f0_0 = *_S167;
        for(;;)
        {

#line 80
            if(k_1 < 19U)
            {
            }
            else
            {

#line 80
                break;
            }

#line 81
            float s_4 = f0_0 + *(kernelContext_20->restir_0+(524288U + j_2 * 19U + k_1)) * (&a_3)->x_3[k_1];

#line 80
            k_1 = k_1 + 1U;

#line 80
            f0_0 = s_4;

#line 80
        }

        (&a_3)->a1_1[j_2] = max(f0_0, 0.0f);

#line 77
        j_2 = j_2 + 1U;

#line 77
    }

#line 77
    j_2 = 0U;

#line 84
    for(;;)
    {

#line 84
        if(j_2 < 32U)
        {
        }
        else
        {

#line 84
            break;
        }
        float device* _S168 = kernelContext_20->restir_0+(525952U + j_2);

#line 86
        k_1 = 0U;

#line 86
        f0_0 = *_S168;
        for(;;)
        {

#line 87
            if(k_1 < 32U)
            {
            }
            else
            {

#line 87
                break;
            }

#line 88
            float s_5 = f0_0 + *(kernelContext_20->restir_0+(524928U + j_2 * 32U + k_1)) * (&a_3)->a1_1[k_1];

#line 87
            k_1 = k_1 + 1U;

#line 87
            f0_0 = s_5;

#line 87
        }

        (&a_3)->a2_0[j_2] = max(f0_0, 0.0f);

#line 84
        j_2 = j_2 + 1U;

#line 84
    }

#line 84
    uint o_3 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_3 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S169 = kernelContext_20->restir_0+(526080U + o_3);

#line 93
        k_1 = 0U;

#line 93
        f0_0 = *_S169;
        for(;;)
        {

#line 94
            if(k_1 < 32U)
            {
            }
            else
            {

#line 94
                break;
            }

#line 95
            float s_6 = f0_0 + *(kernelContext_20->restir_0+(525984U + o_3 * 32U + k_1)) * (&a_3)->a2_0[k_1];

#line 94
            k_1 = k_1 + 1U;

#line 94
            f0_0 = s_6;

#line 94
        }

        (&a_3)->pre3_0[o_3] = f0_0;
        (&a_3)->y_0[o_3] = nrcSoftplus_0(f0_0);

#line 91
        o_3 = o_3 + 1U;

#line 91
    }

#line 99
    return a_3;
}

float3 nrcQuery_0(float3 p_5, float3 n_8, KernelContext_0 thread* kernelContext_21)
{

#line 102
    NrcAct_0 _S170 = nrcForward_0(p_5, n_8, kernelContext_21);

#line 102
    return _S170.y_0;
}


#line 19 "shaders/nrc_collect.slang"
[[kernel]] void nrc_collect(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* nrcSamples_1 [[buffer(20)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(10)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], float device* restir_2 [[buffer(19)]])
{

#line 19
    thread KernelContext_0 kernelContext_22;

#line 19
    (&kernelContext_22)->params_0 = params_1;

#line 19
    (&kernelContext_22)->nrcSamples_0 = nrcSamples_1;

#line 19
    (&kernelContext_22)->scene_0 = scene_1;

#line 19
    (&kernelContext_22)->instances_0 = instances_1;

#line 19
    (&kernelContext_22)->indices_0 = indices_1;

#line 19
    (&kernelContext_22)->positions_0 = positions_1;

#line 19
    (&kernelContext_22)->vnormals_0 = vnormals_1;

#line 19
    (&kernelContext_22)->materials_0 = materials_1;

#line 19
    (&kernelContext_22)->uvs_0 = uvs_1;

#line 19
    (&kernelContext_22)->texInfo_0 = texInfo_1;

#line 19
    (&kernelContext_22)->texHeap_0 = texHeap_1;

#line 19
    (&kernelContext_22)->lights_0 = lights_1;

#line 19
    (&kernelContext_22)->emitCdf_0 = emitCdf_1;

#line 19
    (&kernelContext_22)->emitters_0 = emitters_1;

#line 19
    (&kernelContext_22)->envMarginal_0 = envMarginal_1;

#line 19
    (&kernelContext_22)->envCond_0 = envCond_1;

#line 19
    (&kernelContext_22)->envPixels_0 = envPixels_1;

#line 19
    (&kernelContext_22)->restir_0 = restir_2;

    uint t_5 = tid_0.x;
    if(t_5 >= params_1[int(31)])
    {

#line 23
        return;
    }

#line 24
    uint o_4 = t_5 * 12U;
    uint _S171 = o_4 + 9U;

#line 25
    *((&kernelContext_22)->nrcSamples_0+_S171) = 0.0f;
    thread Rng_0 rng_4;
    (&rng_4)->state_0 = pcg_0(t_5 ^ (pcg_0((&kernelContext_22)->params_0[int(6)] * 2654435769U + (&kernelContext_22)->params_0[int(43)] * 1759714724U + 625341585U)));
    float _S172 = Rng_next_0(&rng_4);

#line 28
    uint _S173 = min(uint(_S172 * float((&kernelContext_22)->params_0[int(0)])), (&kernelContext_22)->params_0[int(0)] - 1U);
    float _S174 = Rng_next_0(&rng_4);

#line 29
    PathState_0 _S175 = generatePathFor_0(_S173, min(uint(_S174 * float((&kernelContext_22)->params_0[int(1)])), (&kernelContext_22)->params_0[int(1)] - 1U), (&kernelContext_22)->params_0[int(6)] * (&kernelContext_22)->params_0[int(31)] + t_5, &kernelContext_22);

#line 29
    Hit_0 _S176 = traceClosest_0(_S175.org_0, _S175.dir_0, &kernelContext_22);


    if(!_S176.hit_0)
    {

#line 33
        return;
    }

#line 33
    thread Hit_0 _S177 = _S176;

#line 33
    NrcVertex_0 _S178 = nrcVertex_0(&_S177, _S175.org_0, _S175.dir_0, &kernelContext_22);

    if(!_S178.eligible_0)
    {

#line 36
        return;
    }

#line 37
    float3 d1_0 = cosineDir_0(_S178.n_2, &rng_4);

#line 37
    Hit_0 _S179 = traceClosest_0(_S178.p_2, d1_0, &kernelContext_22);

    if(!_S179.hit_0)
    {

#line 40
        return;
    }

#line 40
    thread Hit_0 _S180 = _S179;

#line 40
    NrcVertex_0 _S181 = nrcVertex_0(&_S180, _S178.p_2, d1_0, &kernelContext_22);

    if(!_S181.eligible_0)
    {

#line 43
        return;
    }


    float3 _S182 = float3(0.0f) ;
    float3 _S183 = float3(1.0f) ;

#line 48
    float3 an_0 = _S181.n_2;

#line 48
    float3 at_0 = _S181.p_2;

#line 48
    uint j_3 = 0U;

#line 48
    float3 thr_1 = _S183;

#line 48
    float3 target_0 = _S182;


    for(;;)
    {

#line 51
        if(j_3 < 4U)
        {
        }
        else
        {

#line 51
            break;
        }
        float3 d_2 = cosineDir_0(an_0, &rng_4);

#line 53
        Hit_0 _S184 = traceClosest_0(at_0, d_2, &kernelContext_22);

        if(!_S184.hit_0)
        {

#line 55
            float _S185 = pf_0(20U, &kernelContext_22);

#line 55
            float _S186 = pf_0(21U, &kernelContext_22);

#line 55
            float _S187 = pf_0(22U, &kernelContext_22);

#line 55
            target_0 = target_0 + thr_1 * float3(_S185, _S186, _S187);


            break;
        }

#line 58
        thread Hit_0 _S188 = _S184;

#line 58
        NrcVertex_0 _S189 = nrcVertex_0(&_S188, at_0, d_2, &kernelContext_22);


        if(!_S189.eligible_0)
        {

#line 62
            return;
        }

#line 63
        float3 _S190 = thr_1 * _S189.albedo_0;

#line 63
        thread NrcVertex_0 _S191 = _S189;

#line 63
        float3 _S192 = nrcDirect_0(&_S191, &rng_4, &kernelContext_22);

#line 63
        float3 target_1 = target_0 + _S190 * _S192;



        uint _S193 = j_3 + 1U;

#line 67
        if(_S193 == 4U)
        {

#line 67
            float3 _S194 = nrcQuery_0(_S189.p_2, _S189.n_2, &kernelContext_22);

#line 67
            target_0 = target_1 + _S190 * _S194;

#line 67
        }
        else
        {

#line 67
            target_0 = target_1;

#line 67
        }

#line 51
        an_0 = _S189.n_2;

#line 51
        at_0 = _S189.p_2;

#line 51
        j_3 = _S193;

#line 51
        thr_1 = _S190;

#line 51
    }

#line 51
    uint k_2 = 0U;

#line 70
    for(;;)
    {

#line 70
        if(k_2 < 3U)
        {
        }
        else
        {

#line 70
            break;
        }
        *((&kernelContext_22)->nrcSamples_0+(o_4 + k_2)) = _S181.p_2[k_2];
        *((&kernelContext_22)->nrcSamples_0+(o_4 + 3U + k_2)) = _S181.n_2[k_2];
        *((&kernelContext_22)->nrcSamples_0+(o_4 + 6U + k_2)) = target_0[k_2];

#line 70
        k_2 = k_2 + 1U;

#line 70
    }

#line 76
    *((&kernelContext_22)->nrcSamples_0+_S171) = 1.0f;
    return;
}

