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
            

#line 124 "shaders/include/pt_core.slang"
constant array<uint2, int(8)> LATTICE_0 = { { uint2(3242174889U, 2447445413U), uint2(2654435769U, 1779033703U), uint2(3144134277U, 1013904242U), uint2(2773480762U, 1359893119U), uint2(2600822924U, 528734635U), uint2(1541459225U, 3518319154U), uint2(2734261102U, 1313084713U), uint2(1899447441U, 3049323471U) } };

#line 15 "shaders/include/wf_state.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* counts_0;
    uint device* queueIn_0;
    uint device* state_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* hits_0;
};


#line 118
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
    bool restir_0;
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
    (&s_1)->restir_0 = false;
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


#line 1164 "shaders/include/pt_core.slang"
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
Hit_0 traceClosestMasked_0(float3 org_1, float3 dir_1, float tMin_0, float tMax_0, uint rayMask_0, KernelContext_0 thread* kernelContext_7)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = tMin_0;
    (&ray_0)->TMax_0 = tMax_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
    (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_7->scene_0), (rayMask_0), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 1307
        bool _S58 = ((&q_1)->next());

#line 1307
        if(_S58)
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
    uint _S59 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1309
    bool _S60 = _S59 == 1U;

#line 1309
    (&h_1)->hit_0 = _S60;

#line 1309
    uint _S61;
    if(_S60)
    {

#line 1310
        uint _S62 = ((&q_1)->get_committed_instance_id());

#line 1310
        _S61 = _S62;

#line 1310
    }
    else
    {

#line 1310
        _S61 = 0U;

#line 1310
    }

#line 1310
    (&h_1)->inst_0 = _S61;
    if((&h_1)->hit_0)
    {

#line 1311
        uint _S63 = ((&q_1)->get_committed_primitive_id());

#line 1311
        _S61 = _S63;

#line 1311
    }
    else
    {

#line 1311
        _S61 = 0U;

#line 1311
    }

#line 1311
    (&h_1)->prim_0 = _S61;

#line 1311
    float _S64;
    if((&h_1)->hit_0)
    {

#line 1312
        float _S65 = ((&q_1)->get_committed_distance());

#line 1312
        _S64 = _S65;

#line 1312
    }
    else
    {

#line 1312
        _S64 = 0.0f;

#line 1312
    }

#line 1312
    (&h_1)->t_0 = _S64;

#line 1312
    float2 _S66;
    if((&h_1)->hit_0)
    {

#line 1313
        float2 _S67 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1313
        _S66 = _S67;

#line 1313
    }
    else
    {

#line 1313
        _S66 = float2(0.0f) ;

#line 1313
    }

#line 1313
    (&h_1)->bary_0 = _S66;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1334
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_8)
{

#line 1334
    float _S68 = pf_0(101U, kernelContext_8);

#line 1334
    float _S69 = pf_0(102U, kernelContext_8);

#line 1334
    bool _S70;



    if(_S68 <= 0.0f)
    {

#line 1338
        _S70 = _S69 <= 0.0f;

#line 1338
    }
    else
    {

#line 1338
        _S70 = false;

#line 1338
    }

#line 1338
    if(_S70)
    {

#line 1338
        Hit_0 _S71 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_8);
        return _S71;
    }

#line 1339
    float _S72 = pf_0(10U, kernelContext_8);

#line 1339
    float _S73 = pf_0(14U, kernelContext_8);

#line 1339
    float _S74 = pf_0(18U, kernelContext_8);

    float _S75 = max(dot(dir_2, normalize(- float3(_S72, _S73, _S74))), 9.9999997473787516e-06f);

#line 1341
    float tMin_1;
    if(_S68 > 0.0f)
    {

#line 1342
        tMin_1 = _S68 / _S75;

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
    if(_S69 > 0.0f)
    {

#line 1343
        tMax_1 = _S69 / _S75;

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
    Hit_0 _S76 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_8);

    return _S76;
}


#line 1328
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_9)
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
    Hit_0 _S77 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_9);
    return _S77;
}


#line 6 "shaders/wf_extend.slang"
[[kernel]] void wf_extend(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* hits_1 [[buffer(21)]])
{

#line 6
    thread KernelContext_0 kernelContext_10;

#line 6
    (&kernelContext_10)->params_0 = params_1;

#line 6
    (&kernelContext_10)->counts_0 = counts_1;

#line 6
    (&kernelContext_10)->queueIn_0 = queueIn_1;

#line 6
    (&kernelContext_10)->state_0 = state_2;

#line 6
    (&kernelContext_10)->scene_0 = scene_1;

#line 6
    (&kernelContext_10)->hits_0 = hits_1;

    uint d_0 = params_1[int(30)];
    uint i_2 = tid_0.x;
    if(i_2 >= (*(counts_1+d_0)))
    {

#line 11
        return;
    }

#line 11
    uint _S78 = queuedPath_0(i_2, d_0, &kernelContext_10);


    bool _S79 = d_0 == 0U;

#line 14
    float3 org_4;

#line 14
    float3 dir_4;

#line 14
    if(_S79)
    {
        uint _S80 = _S78 % (&kernelContext_10)->params_0[int(0)];

#line 16
        uint _S81 = _S78 / (&kernelContext_10)->params_0[int(0)];

#line 16
        PathState_0 _S82 = generatePath_0(_S80, _S81, &kernelContext_10);

#line 16
        org_4 = _S82.org_0;

#line 16
        dir_4 = _S82.dir_0;

#line 14
    }
    else
    {

#line 14
        float3 _S83 = get3_0(0U, _S78, &kernelContext_10);

#line 14
        float3 _S84 = get3_0(3U, _S78, &kernelContext_10);

#line 14
        org_4 = _S83;

#line 14
        dir_4 = _S84;

#line 14
    }

#line 14
    Hit_0 h_2;

#line 25
    if(_S79)
    {

#line 25
        Hit_0 _S85 = tracePrimary_0(org_4, dir_4, &kernelContext_10);

#line 25
        h_2 = _S85;

#line 25
    }
    else
    {

#line 25
        uint _S86 = pathCount_0(&kernelContext_10);

#line 25
        Hit_0 _S87 = traceBounce_0(org_4, dir_4, (*((&kernelContext_10)->state_0+(10U * _S86 + _S78))) & 3U, &kernelContext_10);

#line 25
        h_2 = _S87;

#line 25
    }
    uint o_0 = 5U * _S78;
    uint device* _S88 = (&kernelContext_10)->hits_0+o_0;

#line 27
    uint _S89;

#line 27
    if(h_2.hit_0)
    {

#line 27
        _S89 = h_2.inst_0;

#line 27
    }
    else
    {

#line 27
        _S89 = 4294967295U;

#line 27
    }

#line 27
    *_S88 = _S89;
    *((&kernelContext_10)->hits_0+(o_0 + 1U)) = h_2.prim_0;
    *((&kernelContext_10)->hits_0+(o_0 + 2U)) = (as_type<uint>((h_2.t_0)));
    *((&kernelContext_10)->hits_0+(o_0 + 3U)) = (as_type<uint>((h_2.bary_0.x)));
    *((&kernelContext_10)->hits_0+(o_0 + 4U)) = (as_type<uint>((h_2.bary_0.y)));
    return;
}

