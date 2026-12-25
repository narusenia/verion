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


#line 109 "shaders/include/pt_core.slang"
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
    float device* pixelStats_0;
    float device* accum_0;
};


#line 98 "shaders/include/wf_state.slang"
uint queuedPath_0(uint i_0, uint depth_0, KernelContext_0 thread* kernelContext_0)
{

#line 98
    bool _S1;

#line 98
    if(depth_0 == 0U)
    {

#line 98
        _S1 = kernelContext_0->params_0[int(32)] == 0U;

#line 98
    }
    else
    {

#line 98
        _S1 = false;

#line 98
    }

#line 98
    uint _S2;

#line 98
    if(_S1)
    {

#line 98
        _S2 = i_0;

#line 98
    }
    else
    {

#line 98
        _S2 = kernelContext_0->queueIn_0[i_0];

#line 98
    }

#line 98
    return _S2;
}


#line 86 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 107
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 119
    uint _S3 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S3].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S3].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 127
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 860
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

#line 869
    float _S5 = min(floor(_S4), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S5 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S4 - _S5)) );
}


#line 93
struct Rng_0
{
    uint state_1;
};


#line 96
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S6 = pcg_0(this_0->state_1);

#line 98
    this_0->state_1 = _S6;
    return float(_S6 >> 8U) * 5.9604644775390625e-08f;
}


#line 668
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 829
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
    float visLit_0;
    float visTotal_0;
    Parts_0 parts_0;
};


#line 880
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 884
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 885
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 885
    }
    else
    {

#line 885
        fullW_0 = w_1;

#line 885
    }

#line 885
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 886
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 886
    }
    else
    {

#line 886
        fullH_0 = h_0;

#line 886
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 892
    float _S7 = pf_0(2U, kernelContext_2);

#line 892
    float _S8 = pf_0(105U, kernelContext_2);

#line 892
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 894
        float _S9 = pf_0(105U, kernelContext_2);

#line 894
        pixelAspect_0 = _S9;

#line 894
    }
    else
    {

#line 894
        pixelAspect_0 = 1.0f;

#line 894
    }
    float _S10 = float(fullW_0);

#line 895
    float _S11 = float(fullH_0);

#line 895
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 896
    float _S13 = pf_0(39U, kernelContext_2);

#line 896
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 897
    float _S15 = pf_0(40U, kernelContext_2);

#line 897
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 898
    float3 lens_0;
    if(isOrtho_0)
    {

#line 899
        lens_0 = float3(u_0, v_1, 0.0f);

#line 899
    }
    else
    {

#line 899
        lens_0 = float3(0.0f) ;

#line 899
    }

#line 899
    float _S16 = pf_0(3U, kernelContext_2);

#line 899
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 905
        float _S18 = pf_0(104U, kernelContext_2);

#line 905
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 906
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 910
            lens_0 = lens_1;

#line 910
            dc_0 = _S20;

#line 906
        }
        else
        {

#line 914
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 914
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 916
            lens_0 = lens_2;

#line 916
            dc_0 = _S23;

#line 906
        }

#line 902
    }
    else
    {

#line 921
        if(isOrtho_0)
        {

#line 921
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 921
        }
        else
        {

#line 921
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 921
        }

#line 902
    }

#line 923
    thread PathState_0 s_1;

#line 923
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 927
        float st_0 = _S25 * _S24;

#line 927
        float _S26 = pf_0(9U, kernelContext_2);

#line 927
        float _S27 = pf_0(13U, kernelContext_2);

#line 927
        float _S28 = pf_0(17U, kernelContext_2);

#line 934
        float3 _S29 = float3(_S26, _S27, _S28);

#line 934
        float _S30 = pf_0(87U, kernelContext_2);

#line 934
        float _S31 = pf_0(91U, kernelContext_2);

#line 934
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 933
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 933
        float _S34 = pf_0(10U, kernelContext_2);

#line 933
        float _S35 = pf_0(14U, kernelContext_2);

#line 933
        float _S36 = pf_0(18U, kernelContext_2);

#line 939
        float3 _S37 = float3(_S34, _S35, _S36);

#line 939
        float _S38 = pf_0(88U, kernelContext_2);

#line 939
        float _S39 = pf_0(92U, kernelContext_2);

#line 939
        float _S40 = pf_0(96U, kernelContext_2);

#line 938
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 938
        float _S41 = pf_0(11U, kernelContext_2);

#line 938
        float _S42 = pf_0(15U, kernelContext_2);

#line 938
        float _S43 = pf_0(19U, kernelContext_2);

#line 944
        float3 _S44 = float3(_S41, _S42, _S43);

#line 944
        float _S45 = pf_0(89U, kernelContext_2);

#line 944
        float _S46 = pf_0(93U, kernelContext_2);

#line 944
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 925
    }
    else
    {

#line 925
        uint r_1 = 0U;

#line 956
        for(;;)
        {

#line 956
            if(r_1 < 3U)
            {
            }
            else
            {

#line 956
                break;
            }
            uint _S48 = 4U * r_1;

#line 958
            uint _S49 = 8U + _S48;

#line 958
            uint _S50 = 9U + _S48;

#line 958
            uint _S51 = 10U + _S48;

#line 958
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

#line 956
            r_1 = r_1 + 1U;

#line 956
        }

#line 961
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 925
    }

#line 963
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
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S52 = float3(0.0f) ;

#line 975
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 975
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 975
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 975
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 975
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 975
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 2658
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2658
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2658
    return _S53;
}


#line 25 "shaders/include/wf_state.slang"
uint pathCount_0(KernelContext_0 thread* kernelContext_4)
{

#line 25
    return kernelContext_4->params_0[int(31)];
}

float getF_0(uint f_0, uint p_0, KernelContext_0 thread* kernelContext_5)
{

#line 28
    uint _S54 = pathCount_0(kernelContext_5);

#line 28
    return (as_type<float>((*(kernelContext_5->state_0+(f_0 * _S54 + p_0)))));
}


#line 30
float3 get3_0(uint f_1, uint p_1, KernelContext_0 thread* kernelContext_6)
{

#line 30
    float _S55 = getF_0(f_1, p_1, kernelContext_6);

#line 30
    float _S56 = getF_0(f_1 + 1U, p_1, kernelContext_6);

#line 30
    float _S57 = getF_0(f_1 + 2U, p_1, kernelContext_6);

#line 30
    return float3(_S55, _S56, _S57);
}


#line 60
PathState_0 loadPath_0(uint p_2, uint depth_1, KernelContext_0 thread* kernelContext_7)
{
    if(depth_1 == 0U)
    {

#line 63
        uint _S58 = p_2 % kernelContext_7->params_0[int(0)];

#line 63
        uint _S59 = p_2 / kernelContext_7->params_0[int(0)];

#line 63
        PathState_0 _S60 = generatePath_0(_S58, _S59, kernelContext_7);

#line 63
        return _S60;
    }

#line 63
    uint _S61 = pathCount_0(kernelContext_7);

    thread PathState_0 s_2;

#line 65
    float3 _S62 = get3_0(0U, p_2, kernelContext_7);
    (&s_2)->org_0 = _S62;

#line 66
    float3 _S63 = get3_0(3U, p_2, kernelContext_7);
    (&s_2)->dir_0 = _S63;

#line 67
    float3 _S64 = get3_0(6U, p_2, kernelContext_7);
    (&s_2)->thr_0 = _S64;
    (&s_2)->rng_0 = *(kernelContext_7->state_0+(9U * _S61 + p_2));
    uint device* _S65 = kernelContext_7->state_0+(10U * _S61 + p_2);

#line 70
    uint flags_0 = *_S65;
    (&s_2)->cls_0 = (*_S65) & 3U;

#line 71
    float _S66 = getF_0(16U, p_2, kernelContext_7);
    (&s_2)->lambda_0 = _S66;
    (&s_2)->misPrev_0 = (flags_0 & 16U) != 0U;
    (&s_2)->restir_1 = (flags_0 & 32U) != 0U;
    (&s_2)->gi_0 = (flags_0 & 64U) != 0U;
    (&s_2)->prevInst_0 = flags_0 >> 8U;

#line 76
    float _S67 = getF_0(11U, p_2, kernelContext_7);
    (&s_2)->pathLen_0 = _S67;

#line 77
    float _S68 = getF_0(12U, p_2, kernelContext_7);
    (&s_2)->qPrev_0 = _S68;
    float3 _S69 = float3(0.0f) ;

#line 79
    (&(&s_2)->parts_0)->total_0 = _S69;

#line 79
    (&(&s_2)->parts_0)->directDiffuse_0 = _S69;

#line 79
    (&(&s_2)->parts_0)->indirectDiffuse_0 = _S69;

#line 79
    (&(&s_2)->parts_0)->specular_0 = _S69;

#line 79
    (&(&s_2)->parts_0)->transmission_0 = _S69;

#line 79
    (&(&s_2)->parts_0)->emission_0 = _S69;

#line 79
    float3 _S70 = get3_0(13U, p_2, kernelContext_7);
    (&(&s_2)->parts_0)->total_0 = _S70;
    (&s_2)->visLit_0 = 0.0f;
    (&s_2)->visTotal_0 = 0.0f;
    if(kernelContext_7->params_0[int(28)] != 0U)
    {

#line 83
        float3 _S71 = get3_0(17U, p_2, kernelContext_7);

        (&(&s_2)->parts_0)->directDiffuse_0 = _S71;

#line 85
        float3 _S72 = get3_0(20U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->indirectDiffuse_0 = _S72;

#line 86
        float3 _S73 = get3_0(23U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->specular_0 = _S73;

#line 87
        float3 _S74 = get3_0(26U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->transmission_0 = _S74;

#line 88
        float3 _S75 = get3_0(29U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->emission_0 = _S75;

#line 89
        float _S76 = getF_0(32U, p_2, kernelContext_7);
        (&s_2)->visLit_0 = _S76;

#line 90
        float _S77 = getF_0(33U, p_2, kernelContext_7);
        (&s_2)->visTotal_0 = _S77;

#line 83
    }

#line 93
    return s_2;
}


#line 69 "shaders/include/pt_core.slang"
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1256
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1256
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1644
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S78 = (as_type<float>((0U)));

#line 1647
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S78;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S78;
    return;
}


#line 129
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 131
    bool _S79;
    if(depth_2 > 0U)
    {

#line 132
        _S79 = limit_0 > 0.0f;

#line 132
    }
    else
    {

#line 132
        _S79 = false;

#line 132
    }

#line 132
    float3 _S80;

#line 132
    if(_S79)
    {
        float _S81 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S81 > limit_0)
        {

#line 135
            _S80 = c_0 * float3((limit_0 / _S81)) ;

#line 135
        }
        else
        {

#line 135
            _S80 = c_0;

#line 135
        }

#line 132
    }
    else
    {

#line 132
        _S80 = c_0;

#line 132
    }

#line 138
    return _S80;
}


#line 707
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 710
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 709
    }
    else
    {

#line 711
        if(cls_1 == 0U)
        {

#line 712
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 711
        }
        else
        {

#line 713
            if(cls_1 == 1U)
            {

#line 714
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 713
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 713
            }

#line 711
        }

#line 709
    }

#line 717
    return;
}


#line 678
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 678
    float3 _S82 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S82;
    if(lightingCompiled_0)
    {

#line 683
        Parts_file_0(this_2, depth_4, cls_2, _S82);

#line 682
    }

    return;
}


#line 338
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_11)
{

#line 338
    bool _S83;

    if(any(isnan(rad_0)))
    {

#line 340
        _S83 = true;

#line 340
    }
    else
    {

#line 340
        _S83 = any(isinf(rad_0));

#line 340
    }

#line 340
    if(_S83)
    {

#line 341
        return;
    }

#line 342
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S84 = kernelContext_11->lighting_0+o_0;

#line 343
    *_S84 = *_S84 + rad_0.x;
    float device* _S85 = kernelContext_11->lighting_0+(o_0 + 1U);

#line 344
    *_S85 = *_S85 + rad_0.y;
    float device* _S86 = kernelContext_11->lighting_0+(o_0 + 2U);

#line 345
    *_S86 = *_S86 + rad_0.z;
    return;
}


#line 399
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_12)
{
    uint w_2 = kernelContext_12->params_0[int(24)];
    uint h_1 = kernelContext_12->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_1)), h_1 - 1U);
    return;
}


#line 392
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_13)
{
    uint o_1 = 3U * (j_1 * kernelContext_13->params_0[int(24)] + i_3);
    return float3(kernelContext_13->envPixels_0[o_1], kernelContext_13->envPixels_0[o_1 + 1U], kernelContext_13->envPixels_0[o_1 + 2U]);
}


#line 305
float lum_0(float3 c_3)
{

#line 305
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 443
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 445
    thread uint j_2;

#line 445
    envCoords_0(d_1, &i_4, &j_2, kernelContext_14);

#line 445
    float3 _S87 = envTexel_0(i_4, j_2, kernelContext_14);

    float _S88 = lum_0(_S87);

#line 447
    float _S89 = pf_0(26U, kernelContext_14);

#line 447
    return _S88 * _S89;
}


#line 418
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_2 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S90 = h_2 - 1U;

#line 425
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S90));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S91 = int(w_3);

#line 430
    int _S92 = i0_0 % _S91;

#line 430
    int _S93 = (_S92 + _S91) % _S91;

#line 430
    uint x0_0 = uint(_S93);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S90)));
    uint _S94 = min(y0_0 + 1U, _S90);

#line 433
    float3 _S95 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 433
    float3 _S96 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 433
    float3 _S97 = envTexel_0(x0_0, _S94, kernelContext_15);

#line 433
    float3 _S98 = envTexel_0(x1_0, _S94, kernelContext_15);

#line 438
    float3 _S99 = float3(tx_0) ;

#line 438
    return mix(mix(_S95, _S96, _S99), mix(_S97, _S98, _S99), float3(ty_0) );
}


#line 409
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_16)
{
    thread uint i_5;

#line 411
    thread uint j_3;

#line 411
    envCoords_0(d_3, &i_5, &j_3, kernelContext_16);

#line 411
    float3 _S100 = envTexel_0(i_5, j_3, kernelContext_16);

    return _S100;
}


#line 157
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 171
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_17)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 155
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_18)
{

#line 155
    uint _S101 = 3U * v_3;

#line 155
    return float3(kernelContext_18->positions_0[_S101], kernelContext_18->positions_0[_S101 + 1U], kernelContext_18->positions_0[_S101 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_3)
{
    return float3(dot(xf_1->r0_0.xyz, p_3) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_3) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_3) + xf_1->r2_0.w);
}


#line 474
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_19)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_19->texInfo_0[ti_0 + 1U], kernelContext_19->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_19->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_19->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 743
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_20)
{
    uint _S102 = instIdx_0 * 16U;

#line 745
    uint mi_0 = kernelContext_20->instances_0[_S102 + 2U] * 48U;
    float op_0 = kernelContext_20->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_20->materials_0[mi_0 + 23U]);

#line 747
    bool _S103;
    if(tex_1 > 0U)
    {

#line 748
        _S103 = op_0 > 0.0f;

#line 748
    }
    else
    {

#line 748
        _S103 = false;

#line 748
    }

#line 748
    float op_1;

#line 748
    if(_S103)
    {
        uint tri_0 = kernelContext_20->instances_0[_S102 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_20->instances_0[_S102];
        float2 uv0_0 = float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0) + 1U]);
        uint _S104 = tri_0 + 1U;
        uint _S105 = tri_0 + 2U;

#line 754
        float3 _S106 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S104] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S104] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S105] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S105] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_20);

#line 754
        op_1 = op_0 * _S106.x;

#line 748
    }
    else
    {

#line 748
        op_1 = op_0;

#line 748
    }

#line 757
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


#line 762 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_21)
{
    bool _S107 = kernelContext_21->params_0[int(81)] == 0U;

#line 764
    uint layer_0 = 0U;

#line 764
    float3 _S108 = o_2;

#line 764
    float _S109 = tmax_0;
    for(;;)
    {

#line 765
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 765
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S108;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S109;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_21->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 774
            bool _S110 = ((&q_1)->next());

#line 774
            if(_S110)
            {
            }
            else
            {

#line 774
                break;
            }

#line 774
        }
        uint _S111 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 775
        if(_S111 != 1U)
        {

#line 776
            return false;
        }

#line 777
        if(_S107)
        {

#line 778
            return true;
        }

#line 779
        uint _S112 = ((&q_1)->get_committed_instance_id());

#line 779
        uint _S113 = ((&q_1)->get_committed_primitive_id());

#line 779
        float2 _S114 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 779
        float _S115 = opacityAt_0(_S112, _S113, _S114, kernelContext_21);
        if(_S115 >= 1.0f)
        {

#line 781
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S108.x))) * 73856093U) ^ ((as_type<uint>((_S108.y))) * 19349663U)) ^ ((as_type<uint>((_S108.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S115)
        {

#line 790
            return true;
        }

#line 791
        float _S116 = ((&q_1)->get_committed_distance());

#line 791
        float adv_0 = _S116 + 9.9999997473787516e-05f;
        float3 _S117 = _S108 + d_4 * float3(adv_0) ;
        float _S118 = _S109 - adv_0;
        if(_S118 <= 0.0f)
        {

#line 795
            return false;
        }

#line 765
        layer_0 = layer_0 + 1U;

#line 765
        _S108 = _S117;

#line 765
        _S109 = _S118;

#line 765
    }

#line 797
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_4, float3 ng_0, float rayT_0)
{

    return p_4 + ng_0 * float3(max(max(max(abs(p_4.x), abs(p_4.y)), max(abs(p_4.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1257 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1257
    return pixel_4 * 80U + 56U;
}


#line 216
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_22)
{

#line 216
    uint _S119 = 3U * v_4;

#line 216
    return float3(kernelContext_22->vnormals_0[_S119], kernelContext_22->vnormals_0[_S119 + 1U], kernelContext_22->vnormals_0[_S119 + 2U]);
}


#line 164
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 188
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S120 = xf_2->r1_0.xyz;

#line 190
    float3 _S121 = xf_2->r2_0.xyz;

#line 190
    float3 c0_1 = cross(_S120, _S121);
    float3 _S122 = xf_2->r0_0.xyz;

#line 191
    float s_3;

#line 191
    if((dot(_S122, c0_1)) < 0.0f)
    {

#line 191
        s_3 = -1.0f;

#line 191
    }
    else
    {

#line 191
        s_3 = 1.0f;

#line 191
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_3)  * c0_1;
    (&nx_0)->c1_0 = float3(s_3)  * cross(_S121, _S122);
    (&nx_0)->c2_0 = float3(s_3)  * cross(_S122, _S120);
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
    float3 _S123 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S123), 0.0f))  * _S123;
}

float3 shadingPointOffset_0(float3 p_5, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S124 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S125 = float3(b1_0) ;

#line 20
    float3 _S126 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S124 * n0_0 + _S125 * n1_0 + _S126 * n2_0, ng_1)) < 0.0f)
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
    return p_5 + _S124 * terminatorLift_0(p_5 - p0_0, float3(s_4)  * n0_0) + _S125 * terminatorLift_0(p_5 - p1_0, float3(s_4)  * n1_0) + _S126 * terminatorLift_0(p_5 - p2_0, float3(s_4)  * n2_0);
}


#line 319 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_23)
{

#line 319
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 20U + 5888U + 2U * inst_0 + 1U];
}


#line 318
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_24)
{

#line 318
    return kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 20U + 5888U + 2U * inst_1];
}


uint emitterLightGroup_0(float packed_0)
{

#line 322
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 323
float emitterSpreadCos_0(float packed_1)
{

#line 323
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 330
        return 1.0f;
    }

#line 331
    if(cosOut_0 <= cosHalf_0)
    {

#line 332
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 806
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


#line 274
void basis_0(float3 n_2, float3 thread* t_0, float3 thread* b_0)
{

#line 274
    float3 a_1;

    if((abs(n_2.x)) > 0.89999997615814209f)
    {

#line 276
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 276
    }
    else
    {

#line 276
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 276
    }
    float3 _S127 = normalize(cross(n_2, a_1));

#line 277
    *b_0 = _S127;
    *t_0 = cross(_S127, n_2);
    return;
}


#line 261
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 265
        return 1.0f;
    }

#line 266
    float cost_0 = sqrt(1.0f - s2_0);
    float _S128 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S128) / (cosi_0 + _S128);
    float _S129 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S129 - cost_0) / (_S129 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 316
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_25)
{

#line 316
    return (as_type<float>((kernelContext_25->lights_0[kernelContext_25->params_0[int(5)] * 20U + i_6])));
}


#line 517
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_26)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S130 = min(uint(x_1), 30U);
    uint _S131 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S130);
    float fy_1 = y_0 - float(_S131);
    uint _S132 = _S131 * 32U + _S130;

#line 525
    float _S133 = albedoAt_0(_S132, kernelContext_26);

#line 525
    float _S134 = albedoAt_0(_S132 + 1U, kernelContext_26);

#line 525
    float a_2 = mix(_S133, _S134, fx_1);
    uint _S135 = (_S131 + 1U) * 32U + _S130;

#line 526
    float _S136 = albedoAt_0(_S135, kernelContext_26);

#line 526
    float _S137 = albedoAt_0(_S135 + 1U, kernelContext_26);
    return mix(a_2, mix(_S136, _S137, fx_1), fy_1);
}


#line 544
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_1, bool outside_0, KernelContext_0 thread* kernelContext_27)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_1 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S138 = min(uint(x_2), 14U);
    uint _S139 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S140 = x_2 - float(_S138);
    float _S141 = y_1 - float(_S139);
    float fz_0 = z_0 - float(z0_0);

#line 554
    uint k_0;
    if(outside_0)
    {

#line 555
        k_0 = 0U;

#line 555
    }
    else
    {

#line 555
        k_0 = 9U;

#line 555
    }

#line 555
    uint _S142 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 556
    k_0 = 0U;
    for(;;)
    {

#line 557
        if(k_0 < 2U)
        {
        }
        else
        {

#line 557
            break;
        }

        uint _S143 = 1280U + (_S142 + ((z0_0 + k_0) * 16U + _S139) * 16U + _S138);

#line 560
        float _S144 = albedoAt_0(_S143, kernelContext_27);

#line 560
        float _S145 = albedoAt_0(_S143 + 1U, kernelContext_27);

#line 560
        float a_3 = mix(_S144, _S145, _S140);
        uint _S146 = _S143 + 16U;

#line 561
        float _S147 = albedoAt_0(_S146, kernelContext_27);

#line 561
        float _S148 = albedoAt_0(_S146 + 1U, kernelContext_27);
        c_4[k_0] = mix(a_3, mix(_S147, _S148, _S140), _S141);

#line 557
        k_0 = k_0 + 1U;

#line 557
    }

#line 564
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_28)
{
    float x_3 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_2) * 15.0f;
    uint _S149 = min(uint(x_3), 14U);
    uint _S150 = min(uint(y_2), 14U);
    float fx_2 = x_3 - float(_S149);
    float fy_2 = y_2 - float(_S150);
    uint _S151 = 1024U + _S150 * 16U + _S149;

#line 576
    float _S152 = albedoAt_0(_S151, kernelContext_28);

#line 576
    float _S153 = albedoAt_0(_S151 + 1U, kernelContext_28);

#line 576
    float a_4 = mix(_S152, _S153, fx_2);
    uint _S154 = 1024U + (_S150 + 1U) * 16U + _S149;

#line 577
    float _S155 = albedoAt_0(_S154, kernelContext_28);

#line 577
    float _S156 = albedoAt_0(_S154 + 1U, kernelContext_28);
    return mix(a_4, mix(_S155, _S156, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S157 = rgb_0.x;

#line 58
    float _S158 = rgb_0.y;

#line 58
    float _S159 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S157 - 0.014611000195145607f * _S158 + 0.039239998906850815f * _S159, -0.17695799469947815f * _S157 + 1.2392250299453735f * _S158 - 0.0622670017182827f * _S159, 0.048197001218795776f * _S157 - 0.034299999475479126f * _S158 + 0.98610299825668335f * _S159), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S160 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S160;
    float _S161 = n1_1 * cos1_0;

#line 110
    float _S162 = n2_1 * _S160;

#line 110
    *rs_1 = (_S161 - _S162) / max(_S161 + _S162, 9.99999997475242708e-07f);
    float _S163 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S163 - n1_1 * *cos2_0) / max(_S163 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
    return;
}


float airyReflectancePol_0(float r12_0, float r23_0, float cosDelta_0)
{
    float r12Sq_0 = r12_0 * r12_0;
    float r23Sq_0 = r23_0 * r23_0;
    float cross2_0 = 2.0f * r12_0 * r23_0 * cosDelta_0;


    return saturate((r12Sq_0 + r23Sq_0 + cross2_0) / max(1.0f + r12Sq_0 * r23Sq_0 + cross2_0, 9.99999997475242708e-07f));
}




float evalThinFilmAirySingle_0(float cosI_0, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_0, float baseF0Lam_0, float lamNm_0)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_0, iorBase_0), baseF0Lam_0, metallic_0);
    }
    thread float r12s_0;

#line 142
    thread float r12p_0;

#line 142
    thread float cos2_1;
    fresnelAmplitudesDielectric_0(cosI_0, 1.0f, iorFilm_0, &r12s_0, &r12p_0, &cos2_1);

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
    float _S164 = lam_3 - 442.0f;

#line 22
    float _S165;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S165 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S165 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S164 * _S165;
    float _S166 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S165 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S165 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S166 * _S165;
    float _S167 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S165 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S165 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S167 * _S165;
    float x_4 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S168 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S165 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S165 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S168 * _S165;
    float _S169 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S165 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S165 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S169 * _S165;
    float y_3 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S170 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S165 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S165 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S170 * _S165;
    float _S171 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S165 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S165 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S171 * _S165;

    return float3(x_4, y_3, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S172 = xyz_0.x;

#line 43
    float _S173 = xyz_0.y;

#line 43
    float _S174 = xyz_0.z;



    return float3(3.2404541969299316f * _S172 - 1.5371384620666504f * _S173 - 0.49853140115737915f * _S174, -0.96926599740982056f * _S172 + 1.8760107755661011f * _S173 + 0.041556000709533691f * _S174, 0.055643398314714432f * _S172 - 0.20402589440345764f * _S173 + 1.057225227355957f * _S174) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_1, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_1, float3 albedo_0)
{

#line 177
    float3 _S175 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S175;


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

        float3 acc_1 = acc_0 + float3(evalThinFilmAirySingle_0(cosI_1, iorFilm_1, thicknessNm_1, iorBase_1, metallic_1, baseF0_0, lam_5))  * spectralCmfRgb_0(lam_5);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_0 = acc_1;

#line 180
    }

#line 187
    return saturate(acc_0 * float3(0.125f) );
}


#line 218 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_1, float u2_1)
{
    float r_3 = sqrt(u1_1);
    float phi_0 = 6.2831854820251465f * u2_1;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_1)));
}


#line 204
float3 transformPoint_0(uint base_1, float3 p_6, KernelContext_0 thread* kernelContext_29)
{

#line 204
    InstXform_0 _S176 = loadInstXform_0(base_1, kernelContext_29);

#line 204
    thread InstXform_0 _S177 = _S176;

#line 204
    float3 _S178 = xformPoint_0(&_S177, p_6);

    return _S178;
}


#line 1033
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_30)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_30->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_30->instances_0[inst_2];
    uint _S179 = inst_2 + 4U;

#line 1038
    float3 _S180 = vertexPos_0(kernelContext_30->indices_0[tri_1] + vo_1, kernelContext_30);

#line 1038
    float3 _S181 = transformPoint_0(_S179, _S180, kernelContext_30);

#line 1038
    float3 _S182 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 1U] + vo_1, kernelContext_30);

#line 1038
    float3 _S183 = transformPoint_0(_S179, _S182, kernelContext_30);

#line 1038
    float3 _S184 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 2U] + vo_1, kernelContext_30);

#line 1038
    float3 _S185 = transformPoint_0(_S179, _S184, kernelContext_30);


    float3 c_5 = cross(_S183 - _S181, _S185 - _S181);
    float l2_0 = dot(c_5, c_5);

#line 1042
    float3 _S186;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1043
        _S186 = c_5 * float3(rsqrt(l2_0)) ;

#line 1043
    }
    else
    {

#line 1043
        _S186 = float3(0.0f, 1.0f, 0.0f);

#line 1043
    }

#line 1043
    return _S186;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_31)
{

#line 1061
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1064
    uint hop_0 = 0U;

#line 1064
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1065
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1065
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1069
            return false;
        }

#line 1070
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_31->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1077
            bool _S187 = ((&q_2)->next());

#line 1077
            if(_S187)
            {
            }
            else
            {

#line 1077
                break;
            }

#line 1077
        }
        uint _S188 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 1078
        if(_S188 != 1U)
        {

#line 1079
            return false;
        }

#line 1080
        float dt_0 = ((&q_2)->get_committed_distance());
        uint _S189 = ((&q_2)->get_committed_instance_id());

#line 1081
        if(_S189 == targetInst_0)
        {
            uint prim_1 = ((&q_2)->get_committed_primitive_id());

#line 1083
            float3 _S190 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_31);

            if((dot(rd_0, _S190)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S190;
                *exitPrim_0 = prim_1;
                float2 _S191 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 1090
                *exitBary_0 = _S191;
                return true;
            }

#line 1081
        }

#line 1094
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1065
        hop_0 = hop_0 + 1U;

#line 1065
        walked_0 = walked_1;

#line 1065
    }

#line 1096
    return false;
}


#line 211
float3 transformNormal_0(uint base_2, float3 n_3, KernelContext_0 thread* kernelContext_32)
{

#line 211
    InstXform_0 _S192 = loadInstXform_0(base_2, kernelContext_32);

#line 211
    thread InstXform_0 _S193 = _S192;

#line 211
    NormalXform_0 _S194 = makeNormalXform_0(&_S193);

#line 211
    thread NormalXform_0 _S195 = _S194;

#line 211
    float3 _S196 = xformNormal_0(&_S195, n_3);

    return _S196;
}


#line 1101
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_33)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_33->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_33->instances_0[inst_3];
    uint i0_1 = kernelContext_33->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_33->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_33->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1111
    float3 _S197 = vertexNormal_0(i0_1, kernelContext_33);
    float3 _S198 = float3(b0_0)  * _S197;

#line 1112
    float3 _S199 = vertexNormal_0(i1_0, kernelContext_33);

#line 1112
    float3 _S200 = _S198 + float3(b1_1)  * _S199;

#line 1112
    float3 _S201 = vertexNormal_0(i2_0, kernelContext_33);

#line 1112
    float3 nsObj_0 = _S200 + float3(b2_1)  * _S201;

#line 1112
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1114
        float3 _S202 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_33);

        float3 ns_1 = normalize(_S202);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1117
            ns_0 = - ns_1;

#line 1117
        }
        else
        {

#line 1117
            ns_0 = ns_1;

#line 1117
        }

#line 1114
    }
    else
    {

#line 1114
        ns_0 = ngOut_0;

#line 1114
    }

#line 1120
    uint mi_1 = kernelContext_33->instances_0[inst_3 + 2U] * 48U;
    uint texNm_0 = uint(kernelContext_33->materials_0[mi_1 + 13U]);

#line 1121
    bool _S203;
    if(texNm_0 > 0U)
    {

#line 1122
        _S203 = bumpWeight_0 > 0.0099999997764825821f;

#line 1122
    }
    else
    {

#line 1122
        _S203 = false;

#line 1122
    }

#line 1122
    if(_S203)
    {
        uint _S204 = inst_3 + 4U;

#line 1124
        float3 _S205 = vertexPos_0(i0_1, kernelContext_33);

#line 1124
        float3 _S206 = transformPoint_0(_S204, _S205, kernelContext_33);

#line 1124
        float3 _S207 = vertexPos_0(i1_0, kernelContext_33);

#line 1124
        float3 _S208 = transformPoint_0(_S204, _S207, kernelContext_33);

#line 1124
        float3 _S209 = vertexPos_0(i2_0, kernelContext_33);

#line 1124
        float3 _S210 = transformPoint_0(_S204, _S209, kernelContext_33);


        float3 e1_0 = _S208 - _S206;
        float3 e2_0 = _S210 - _S206;
        uint _S211 = 8U * i0_1;

#line 1129
        float2 uv0_1 = float2(kernelContext_33->uvs_0[_S211], kernelContext_33->uvs_0[_S211 + 1U]);
        uint _S212 = 8U * i1_0;
        uint _S213 = 8U * i2_0;
        float2 _S214 = float2(kernelContext_33->uvs_0[_S212], kernelContext_33->uvs_0[_S212 + 1U]) - uv0_1;

#line 1132
        float2 _S215 = float2(kernelContext_33->uvs_0[_S213], kernelContext_33->uvs_0[_S213 + 1U]) - uv0_1;

#line 1132
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S214 + float2(b2_1)  * _S215;


        float _S216 = _S214.x;

#line 1135
        float _S217 = _S215.y;

#line 1135
        float _S218 = _S215.x;

#line 1135
        float _S219 = _S214.y;

#line 1135
        float det_0 = _S216 * _S217 - _S218 * _S219;

#line 1135
        float3 _S220 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S217)  - e2_0 * float3(_S219) ) / _S220;
        float3 dPdv_0 = (e2_0 * float3(_S216)  - e1_0 * float3(_S218) ) / _S220;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1139
            _S203 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1139
        }
        else
        {

#line 1139
            _S203 = false;

#line 1139
        }

#line 1139
        if(_S203)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1142
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1143
                bt_1 = - bt_0;

#line 1143
            }
            else
            {

#line 1143
                bt_1 = bt_0;

#line 1143
            }

#line 1143
            float3 _S221 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_33);

            float3 nt_0 = _S221 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_33->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1146
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1139
        }

#line 1122
    }

#line 1150
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1150
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1150
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_34)
{

#line 1170
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S222 = float3(1.0f) ;

#line 1173
    *rwThr_0 = _S222;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1174
    float3 _S223 = float3(1.0f) ;

    float3 sssAlpha_0 = _S223 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S224 = float3(9.9999997473787516e-05f) ;
    float3 _S225 = _S223 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S222 - sssAlpha_0), _S224)), float3(0.18000000715255737f) , _S222), _S224);


    float _S226 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S227 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S228 = - ngIn_0;

#line 1187
    thread float3 tIn_0;

#line 1187
    thread float3 bIn_0;
    basis_0(_S228, &tIn_0, &bIn_0);
    float _S229 = Rng_next_0(rng_2);

#line 1189
    float _S230 = Rng_next_0(rng_2);

#line 1189
    float3 dLoc_0 = cosineLocal_0(_S229, _S230);

#line 1189
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S228);

#line 1189
    uint step_0 = 0U;

#line 1189
    float3 pos_0 = _S227;


    for(;;)
    {

#line 1192
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1192
            break;
        }
        float3 _S231 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S231.x + _S231.y + _S231.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1197
            return false;
        }

#line 1198
        float3 cpdf_0 = _S231 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S232 = cpdf_0.x;

#line 1200
        uint ch_0;

#line 1200
        if(uc_0 < _S232)
        {

#line 1200
            ch_0 = 0U;

#line 1200
        }
        else
        {

#line 1200
            if(uc_0 < (_S232 + cpdf_0.y))
            {

#line 1200
                ch_0 = 1U;

#line 1200
            }
            else
            {

#line 1200
                ch_0 = 2U;

#line 1200
            }

#line 1200
        }

        float _S233 = Rng_next_0(rng_2);

#line 1202
        float tStep_0 = - log(max(1.0f - _S233, 9.99999997475242708e-07f)) / _S225[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1207
        bool _S234 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_34);
        if(_S234)
        {
            float3 tr_0 = exp(- _S225 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1213
                return false;
            }

#line 1214
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1216
            float3 _S235 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S226, kernelContext_34);
            *nExitShade_0 = _S235;
            return true;
        }

#line 1218
        float3 _S236 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S236;
        float3 tr_1 = exp(- _S225 * _S236);
        float pdfScat_0 = dot(cpdf_0, _S225 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1225
            return false;
        }

#line 1226
        *rwThr_0 = *rwThr_0 * (_S225 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S237 = Rng_next_0(rng_2);

#line 1229
        float cosT_0 = 1.0f - 2.0f * _S237;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S238 = Rng_next_0(rng_2);

#line 1231
        float phi_1 = 6.2831854820251465f * _S238;
        float3 _S239 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S240 = Rng_next_0(rng_2);

#line 1238
            if(_S240 > pr_0)
            {

#line 1239
                return false;
            }

#line 1240
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1235
        }

#line 1192
        uint _S241 = step_0 + 1U;

#line 1192
        rd_1 = _S239;

#line 1192
        step_0 = _S241;

#line 1192
        pos_0 = pos_1;

#line 1192
    }

#line 1243
    return false;
}


#line 63
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 147
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_35)
{
    uint w_4 = kernelContext_35->params_0[int(0)];
    uint _S242 = pixel_5 / w_4;

#line 150
    uint _S243 = _S242 * 32U / kernelContext_35->params_0[int(1)];

#line 150
    uint _S244 = _S243 * 32U;

#line 150
    uint _S245 = pixel_5 % w_4;

#line 150
    uint _S246 = _S245 * 32U / w_4;

#line 150
    uint tile_0 = _S244 + _S246;
    return ((kernelContext_35->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 350
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_36)
{
    float _S247 = dot(d_6, float3((as_type<float>((kernelContext_36->lights_0[po_0]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 2U])))));
    float _S248 = dot(d_6, float3((as_type<float>((kernelContext_36->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_36->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 355
    float ph_0;
    if((abs(_S247) + abs(_S248)) > 1.00000001168609742e-07f)
    {

#line 356
        ph_0 = degrees_0(atan2(_S248, _S247));

#line 356
    }
    else
    {

#line 356
        ph_0 = 0.0f;

#line 356
    }
    if(ph_0 < 0.0f)
    {

#line 357
        ph_0 = ph_0 + 360.0f;

#line 357
    }

    uint _S249 = min(uint(th_0), 179U);
    uint _S250 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S249);

    uint t_1 = po_0 + 9U;
    uint _S251 = t_1 + _S250 * 181U + _S249;
    uint _S252 = t_1 + (_S250 + 1U) * 181U + _S249;
    return mix(mix((as_type<float>((kernelContext_36->lights_0[_S251]))), (as_type<float>((kernelContext_36->lights_0[_S251 + 1U]))), ft_0), mix((as_type<float>((kernelContext_36->lights_0[_S252]))), (as_type<float>((kernelContext_36->lights_0[_S252 + 1U]))), ft_0), ph_0 - float(_S250));
}


#line 245
float DAniso_0(float3 h_6, float ax_0, float ay_0)
{
    float hx_0 = h_6.x / ax_0;
    float hy_0 = h_6.y / ay_0;
    float _S253 = h_6.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S253 * _S253;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S254 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S255 = v_5.x;

#line 235
    float _S256 = v_5.y;

#line 235
    return 2.0f * _S254 / (_S254 + sqrt(ax_1 * ax_1 * _S255 * _S255 + ay_1 * ay_1 * _S256 * _S256 + _S254 * _S254));
}


#line 253
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 484
struct Surface_0
{
    float3 albedo_2;
    float metallic_2;
    float alpha_1;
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


#line 534
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_37)
{
    if(kernelContext_37->params_0[int(29)] == 0U)
    {

#line 537
        return float3(1.0f) ;
    }

#line 537
    float3 _S257 = s_5->albedo_2;

#line 537
    float _S258 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_5->alphaX_0 * s_5->alphaX_0 + s_5->alphaY_0 * s_5->alphaY_0)), kernelContext_37);

    return float3(1.0f)  + _S257 * float3((1.0f / max(_S258, 0.05000000074505806f) - 1.0f)) ;
}


#line 583
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{



    return (2.0f + 1.0f / alpha_2) * pow(sqrt(max(1.0f - hz_0 * hz_0, 0.0f)), 1.0f / alpha_2) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 238
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_8 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_8 * d_8);
}


#line 225
float G1_0(float cosT_1, float alpha_4)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 509
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 593
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_38)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S259 = max(dot(woL_0, hh_0), 0.0f);

    float _S260 = woL_0.z;

#line 598
    float _S261 = 4.0f * _S260;

#line 598
    float core_0 = DAniso_0(hh_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(woL_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(wiL_0, s_6->alphaX_0, s_6->alphaY_0) / _S261;

#line 598
    float _S262 = s_6->transmission_1;

#line 598
    float3 _S263 = s_6->albedo_2;

    float3 fMetal_0 = schlick_0(s_6->albedo_2, _S259);

#line 600
    float _S264 = s_6->ior_2;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S259, s_6->ior_2)) ;
    float3 fDielTrans_0 = float3(fresnelDielectric_0(_S259, s_6->eta_2)) ;

#line 602
    float _S265 = s_6->iridescence_0;

#line 602
    float3 fMetal_1;

#line 602
    float3 fDielTrans_1;

#line 602
    float3 fDielOpaque_1;
    if((s_6->iridescence_0) > 0.0f)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S259, s_6->iridescenceIor_0, s_6->iridescenceThickness_0, _S264, s_6->metallic_2, _S263);
        float3 _S266 = float3(_S265) ;
        float3 _S267 = mix(fDielOpaque_0, fIrid_0, _S266);
        float3 _S268 = mix(fDielTrans_0, fIrid_0, _S266);

#line 608
        fMetal_1 = mix(fMetal_0, fIrid_0, _S266);

#line 608
        fDielTrans_1 = _S268;

#line 608
        fDielOpaque_1 = _S267;

#line 603
    }
    else
    {

#line 603
        fMetal_1 = fMetal_0;

#line 603
        fDielTrans_1 = fDielTrans_0;

#line 603
        fDielOpaque_1 = fDielOpaque_0;

#line 603
    }

#line 610
    thread Lobes_0 l_1;

#line 610
    float _S269 = s_6->metallic_2;
    float3 _S270 = float3(s_6->metallic_2)  * fMetal_1;

#line 611
    float3 _S271 = multiscatterFactor_0(s_6, _S260, kernelContext_38);

#line 611
    float3 _S272 = float3(core_0) ;
    float _S273 = 1.0f - _S269;

#line 612
    float _S274 = 1.0f - _S262;

#line 611
    (&l_1)->specular_1 = _S270 * _S271 * _S272 + float3(_S273)  * (float3(_S262)  * fDielTrans_1 * float3(s_6->tComp_0)  + float3(_S274)  * fDielOpaque_1) * _S272;

    float _S275 = wiL_0.z;

#line 613
    (&l_1)->diffuse_0 = float3((_S273 * _S274 * (1.0f - s_6->fSelEval_0)))  * _S263 * float3((_S275 / 3.1415927410125732f)) ;

#line 613
    float _S276 = s_6->sheenP_0;

    if((s_6->sheenP_0) > 0.0f)
    {

#line 615
        float3 _S277 = float3((1.0f - _S276)) ;

        (&l_1)->specular_1 = _S277 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S260, _S275, hh_0.z, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S277;

#line 615
    }

#line 615
    float _S278 = s_6->coat_0;

#line 620
    if((s_6->coat_0) > 0.0f)
    {

#line 620
        float3 _S279 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_1 = _S279 * (&l_1)->specular_1 + float3((_S278 * fresnelDielectric_0(_S259, 1.5f) * (D_0(hh_0.z, s_6->coatAlpha_0) * G1_0(_S260, s_6->coatAlpha_0) * G1_0(_S275, s_6->coatAlpha_0) / _S261))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S279;

#line 620
    }

#line 627
    return l_1;
}


#line 687
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_39)
{
    if(depth_5 > 0U)
    {

#line 689
        float3 _S280 = clampIndirect_0(depth_5, c_7, kernelContext_39);


        this_3->total_0 = this_3->total_0 + _S280;
        if(lightingCompiled_0)
        {

#line 694
            Parts_file_0(this_3, depth_5, cls_3, _S280);

#line 693
        }

#line 689
    }
    else
    {

#line 698
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 699
        }

#line 689
    }

#line 705
    return;
}


#line 371
void addSlot_0(uint pixel_6, uint slot_0, float3 u_3, float3 s_7, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_40)
{

#line 371
    bool _S281;

    if(any(isnan(u_3)))
    {

#line 373
        _S281 = true;

#line 373
    }
    else
    {

#line 373
        _S281 = any(isinf(u_3));

#line 373
    }

#line 373
    if(_S281)
    {

#line 373
        _S281 = true;

#line 373
    }
    else
    {

#line 373
        _S281 = any(isnan(s_7));

#line 373
    }

#line 373
    if(_S281)
    {

#line 373
        _S281 = true;

#line 373
    }
    else
    {

#line 373
        _S281 = any(isinf(s_7));

#line 373
    }

#line 373
    if(_S281)
    {

#line 374
        return;
    }

#line 375
    uint o_3 = 89U * pixel_6 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_7);
    float device* _S282 = kernelContext_40->lighting_0+o_3;

#line 378
    *_S282 = *_S282 + u_3.x;
    float device* _S283 = kernelContext_40->lighting_0+(o_3 + 1U);

#line 379
    *_S283 = *_S283 + u_3.y;
    float device* _S284 = kernelContext_40->lighting_0+(o_3 + 2U);

#line 380
    *_S284 = *_S284 + u_3.z;
    float device* _S285 = kernelContext_40->lighting_0+(o_3 + 3U);

#line 381
    *_S285 = *_S285 + w_5;
    float device* _S286 = kernelContext_40->lighting_0+(o_3 + 4U);

#line 382
    *_S286 = *_S286 + w_5 * r_5;
    float device* _S287 = kernelContext_40->lighting_0+(o_3 + 5U);

#line 383
    *_S287 = *_S287 + s_7.x;
    float device* _S288 = kernelContext_40->lighting_0+(o_3 + 6U);

#line 384
    *_S288 = *_S288 + s_7.y;
    float device* _S289 = kernelContext_40->lighting_0+(o_3 + 7U);

#line 385
    *_S289 = *_S289 + s_7.z;
    float device* _S290 = kernelContext_40->lighting_0+(o_3 + 8U);

#line 386
    *_S290 = *_S290 + wd_0 * wi_0.x;
    float device* _S291 = kernelContext_40->lighting_0+(o_3 + 9U);

#line 387
    *_S291 = *_S291 + wd_0 * wi_0.y;
    float device* _S292 = kernelContext_40->lighting_0+(o_3 + 10U);

#line 388
    *_S292 = *_S292 + wd_0 * wi_0.z;
    float device* _S293 = kernelContext_40->lighting_0+(o_3 + 11U);

#line 389
    *_S293 = *_S293 + wd_0 * lit_0;
    return;
}


#line 632
float3 evalTransmissive_0(const Surface_0 thread* s_8, float3 woL_1, float3 wiL_1)
{

#line 632
    float _S294 = s_8->transmission_1;

#line 632
    bool _S295;

    if((s_8->transmission_1) <= 0.0f)
    {

#line 634
        _S295 = true;

#line 634
    }
    else
    {

#line 634
        _S295 = (s_8->metallic_2) >= 1.0f;

#line 634
    }

#line 634
    if(_S295)
    {

#line 634
        _S295 = true;

#line 634
    }
    else
    {

#line 634
        _S295 = (s_8->alpha_1) < 0.0020000000949949026f;

#line 634
    }

#line 634
    if(_S295)
    {

#line 634
        _S295 = true;

#line 634
    }
    else
    {

#line 634
        _S295 = (wiL_1.z) >= 0.0f;

#line 634
    }

#line 634
    if(_S295)
    {

#line 635
        return float3(0.0f) ;
    }

#line 635
    float _S296 = s_8->eta_2;
    if((abs(s_8->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 637
        return float3(0.0f) ;
    }

#line 638
    float3 ht_0 = - (woL_1 + float3(_S296)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 641
        return float3(0.0f) ;
    }

#line 642
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 642
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 643
        ht_2 = - ht_1;

#line 643
    }
    else
    {

#line 643
        ht_2 = ht_1;

#line 643
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 647
        _S295 = true;

#line 647
    }
    else
    {

#line 647
        _S295 = lh_0 >= 0.0f;

#line 647
    }

#line 647
    if(_S295)
    {

#line 648
        return float3(0.0f) ;
    }

#line 649
    float denom_0 = vh_0 + _S296 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 652
        return float3(0.0f) ;
    }



    return s_8->albedo_2 * float3(((1.0f - s_8->metallic_2) * _S294 * (1.0f - s_8->sheenP_0) * (1.0f - s_8->coatAtten_0) * s_8->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S296)) * DAniso_0(ht_2, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(woL_1, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(wiL_1, s_8->alphaX_0, s_8->alphaY_0)) / denom2_0))) ;
}


#line 1259
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1259
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1529
void restirGbuffer_0(uint pixel_7, float3 p_7, float3 n_4, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_41)
{
    uint co_1 = restirBase_0(pixel_7, kernelContext_41->params_0[int(6)] & 1U);
    *(kernelContext_41->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_41->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_41->restir_0+(co_1 + 8U)) = p_7.x;
    *(kernelContext_41->restir_0+(co_1 + 9U)) = p_7.y;
    *(kernelContext_41->restir_0+(co_1 + 10U)) = p_7.z;
    *(kernelContext_41->restir_0+(co_1 + 11U)) = n_4.x;
    *(kernelContext_41->restir_0+(co_1 + 12U)) = n_4.y;
    *(kernelContext_41->restir_0+(co_1 + 13U)) = n_4.z;
    *(kernelContext_41->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_41->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1282
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S297 = Rng_next_0(rng_3);

#line 1290
    float angle_0 = _S297 * 6.2831854820251465f;
    float _S298 = Rng_next_0(rng_3);

#line 1291
    float rad_1 = sqrt(_S298) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1293
    bool _S299;
    if((*dx_0) != int(0))
    {

#line 1294
        _S299 = true;

#line 1294
    }
    else
    {

#line 1294
        _S299 = (*dy_0) != int(0);

#line 1294
    }

#line 1294
    return _S299;
}


#line 1262
bool restirCompatible_0(uint ro_1, float3 p_8, float3 n_5, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_42)
{
    if((as_type<uint>((*(kernelContext_42->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1265
        return false;
    }
    if((dot(float3(*(kernelContext_42->restir_0+(ro_1 + 11U)), *(kernelContext_42->restir_0+(ro_1 + 12U)), *(kernelContext_42->restir_0+(ro_1 + 13U))), n_5)) < 0.89999997615814209f)
    {

#line 1268
        return false;
    }

#line 1269
    if((abs(*(kernelContext_42->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1270
        return false;
    }

#line 1271
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_42->restir_0+(ro_1 + 15U));

#line 1273
        bool _S300;

        if((as_type<uint>((*(kernelContext_42->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1275
            _S300 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1275
        }
        else
        {

#line 1275
            _S300 = false;

#line 1275
        }

#line 1274
        return _S300;
    }


    return (length(float3(*(kernelContext_42->restir_0+(ro_1 + 8U)), *(kernelContext_42->restir_0+(ro_1 + 9U)), *(kernelContext_42->restir_0+(ro_1 + 10U))) - p_8)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 660
float3 evalReflective_0(const Surface_0 thread* s_9, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_43)
{

#line 660
    Lobes_0 _S301 = evalLobes_0(s_9, woL_2, wiL_2, kernelContext_43);


    return _S301.specular_1 + _S301.diffuse_0;
}


#line 1548
void restirGIPrepare_0(uint pixel_8, uint objMat_2, float3 p_9, float3 n_6, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_44)
{
    uint w_6 = kernelContext_44->params_0[int(0)];
    uint _S302 = kernelContext_44->params_0[int(6)] & 1U;
    float _S303 = float(max(kernelContext_44->params_0[int(38)], 1U));



    float3 _S304 = float3(0.0f) ;

#line 1556
    bool hasHistory_0;



    if(kernelContext_44->params_0[int(6)] > 0U)
    {

#line 1560
        hasHistory_0 = true;

#line 1560
    }
    else
    {

#line 1560
        hasHistory_0 = kernelContext_44->params_0[int(99)] != 0U;

#line 1560
    }

#line 1560
    uint k_2;

#line 1560
    float pSel_0;

#line 1560
    float mTotal_0;

#line 1560
    float wsum_0;

#line 1560
    float3 cSel_0;

#line 1560
    float3 xSel_0;

#line 1560
    float3 nSel_0;

#line 1560
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1561
        bool crossFrame_0;

        if(kernelContext_44->params_0[int(6)] == 0U)
        {

#line 1563
            crossFrame_0 = kernelContext_44->params_0[int(99)] != 0U;

#line 1563
        }
        else
        {

#line 1563
            crossFrame_0 = false;

#line 1563
        }
        uint _S305 = pixel_8 % w_6;

#line 1564
        int nx_2 = int(_S305);
        uint _S306 = pixel_8 / w_6;

#line 1565
        int ny_0 = int(_S306);

#line 1565
        uint _S307;

        if(crossFrame_0)
        {

#line 1567
            _S307 = 0U;

#line 1567
        }
        else
        {

#line 1567
            _S307 = kernelContext_44->params_0[int(85)];

#line 1567
        }
        int _S308 = int(kernelContext_44->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1571
        pSel_0 = 0.0f;

#line 1571
        cSel_0 = _S304;

#line 1571
        xSel_0 = _S304;

#line 1571
        nSel_0 = _S304;

#line 1571
        lSel_0 = _S304;

#line 1571
        k_2 = 0U;

#line 1571
        mTotal_0 = 0.0f;

#line 1571
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1572
            if(k_2 < (1U + _S307))
            {
            }
            else
            {

#line 1572
                break;
            }

#line 1572
            bool _S309;

#line 1572
            bool _S310;

#line 1572
            int ny_1;

#line 1572
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1578
                thread int dy_1;
                bool _S311 = sampleDiskOffset_0(_S308, &nrng_0, &dx_1, &dy_1);

#line 1579
                if(!_S311)
                {

#line 1580
                    k_2 = k_2 + 1U;

#line 1572
                    continue;
                }

#line 1581
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1583
                    hasHistory_0 = true;

#line 1583
                }
                else
                {

#line 1583
                    hasHistory_0 = ny_2 < int(0);

#line 1583
                }

#line 1583
                if(hasHistory_0)
                {

#line 1583
                    _S309 = true;

#line 1583
                }
                else
                {

#line 1583
                    _S309 = nx_4 >= int(w_6);

#line 1583
                }

#line 1583
                if(_S309)
                {

#line 1583
                    _S310 = true;

#line 1583
                }
                else
                {

#line 1583
                    _S310 = ny_2 >= int(kernelContext_44->params_0[int(1)]);

#line 1583
                }

#line 1583
                if(_S310)
                {

#line 1584
                    k_2 = k_2 + 1U;

#line 1572
                    continue;
                }

#line 1572
                ny_1 = ny_2;

#line 1572
                nx_3 = nx_4;



            }
            else
            {

#line 1576
                ny_1 = ny_0;

#line 1576
                nx_3 = nx_2;

#line 1576
            }

#line 1586
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S302 ^ 1U);

#line 1586
            float _S312 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1587
                hasHistory_0 = k_2 == 0U;

#line 1587
            }
            else
            {

#line 1587
                hasHistory_0 = false;

#line 1587
            }

#line 1587
            bool _S313 = restirCompatible_0(ro_2, p_9, n_6, pHitT_2, _S312, objMat_2, hasHistory_0, kernelContext_44);

#line 1587
            if(!_S313)
            {

#line 1588
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1589
            float _S314 = min(*(kernelContext_44->restir_0+(ro_2 + 26U)), _S303);
            if(_S314 <= 0.0f)
            {

#line 1591
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1592
            float mTotal_1 = mTotal_0 + _S314;
            if((as_type<uint>((*(kernelContext_44->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1593
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1595
            float3 pq_0 = float3(*(kernelContext_44->restir_0+(ro_2 + 8U)), *(kernelContext_44->restir_0+(ro_2 + 9U)), *(kernelContext_44->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_44->restir_0+(ro_2 + 16U)), *(kernelContext_44->restir_0+(ro_2 + 17U)), *(kernelContext_44->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_44->restir_0+(ro_2 + 19U)), *(kernelContext_44->restir_0+(ro_2 + 20U)), *(kernelContext_44->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_44->restir_0+(ro_2 + 22U)), *(kernelContext_44->restir_0+(ro_2 + 23U)), *(kernelContext_44->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_9;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_6, wi_1);
            float cosR_0 = abs(dot(n2_2, wi_1));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1606
                _S309 = true;

#line 1606
            }
            else
            {

#line 1606
                _S309 = dR_0 < 0.0010000000474974513f;

#line 1606
            }

#line 1606
            if(_S309)
            {

#line 1606
                _S310 = true;

#line 1606
            }
            else
            {

#line 1606
                _S310 = dQ_0 < 0.0010000000474974513f;

#line 1606
            }

#line 1606
            bool _S315;

#line 1606
            if(_S310)
            {

#line 1606
                _S315 = true;

#line 1606
            }
            else
            {

#line 1606
                _S315 = cosR_0 < 0.05000000074505806f;

#line 1606
            }

#line 1606
            bool _S316;

#line 1606
            if(_S315)
            {

#line 1606
                _S316 = true;

#line 1606
            }
            else
            {

#line 1606
                _S316 = cosQ_0 < 0.05000000074505806f;

#line 1606
            }

#line 1606
            if(_S316)
            {

#line 1606
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1608
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1608
            bool _S317;
            if(jac_0 > 5.0f)
            {

#line 1609
                _S317 = true;

#line 1609
            }
            else
            {

#line 1609
                _S317 = jac_0 < 0.20000000298023224f;

#line 1609
            }

#line 1609
            if(_S317)
            {

#line 1609
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1572
            float3 _S318 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_44);

#line 1611
            float3 c_8 = _S318 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1612
            bool _S319;
            if(phat_0 <= 0.0f)
            {

#line 1613
                _S319 = true;

#line 1613
            }
            else
            {

#line 1613
                _S319 = !isfinite(phat_0);

#line 1613
            }

#line 1613
            bool _S320;

#line 1613
            if(_S319)
            {

#line 1613
                _S320 = true;

#line 1613
            }
            else
            {

#line 1613
                bool _S321 = occluded_0(p_9, wi_1, dR_0 * 0.99900001287460327f, kernelContext_44);

#line 1613
                _S320 = _S321;

#line 1613
            }

#line 1613
            if(_S320)
            {

#line 1613
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1615
            float wgt_0 = phat_0 * *(kernelContext_44->restir_0+(ro_2 + 25U)) * _S314 * jac_0;

#line 1615
            bool _S322;
            if(!isfinite(wgt_0))
            {

#line 1616
                _S322 = true;

#line 1616
            }
            else
            {

#line 1616
                _S322 = wgt_0 <= 0.0f;

#line 1616
            }

#line 1616
            if(_S322)
            {

#line 1616
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1618
            float wsum_1 = wsum_0 + wgt_0;
            float _S323 = Rng_next_0(rng_4);

#line 1619
            float pSel_1;

#line 1619
            float3 cSel_1;

#line 1619
            float3 xSel_1;

#line 1619
            float3 nSel_1;

#line 1619
            float3 lSel_1;

#line 1619
            if((_S323 * wsum_1) < wgt_0)
            {

#line 1619
                pSel_1 = phat_0;

#line 1619
                cSel_1 = c_8;

#line 1619
                xSel_1 = x2_0;

#line 1619
                nSel_1 = n2_2;

#line 1619
                lSel_1 = l2_1;

#line 1619
            }
            else
            {

#line 1619
                pSel_1 = pSel_0;

#line 1619
                cSel_1 = cSel_0;

#line 1619
                xSel_1 = xSel_0;

#line 1619
                nSel_1 = nSel_0;

#line 1619
                lSel_1 = lSel_0;

#line 1619
            }

#line 1619
            pSel_0 = pSel_1;

#line 1619
            cSel_0 = cSel_1;

#line 1619
            xSel_0 = xSel_1;

#line 1619
            nSel_0 = nSel_1;

#line 1619
            lSel_0 = lSel_1;

#line 1619
            mTotal_0 = mTotal_1;

#line 1619
            wsum_0 = wsum_1;

#line 1572
            k_2 = k_2 + 1U;

#line 1572
        }

#line 1561
    }
    else
    {

#line 1561
        pSel_0 = 0.0f;

#line 1561
        cSel_0 = _S304;

#line 1561
        xSel_0 = _S304;

#line 1561
        nSel_0 = _S304;

#line 1561
        lSel_0 = _S304;

#line 1561
        wsum_0 = 0.0f;

#line 1561
        mTotal_0 = 0.0f;

#line 1561
    }

#line 1629
    uint so_0 = restirScratch_0(pixel_8);
    *(kernelContext_44->restir_0+so_0) = wsum_0;
    *(kernelContext_44->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_44->restir_0+(so_0 + 2U)) = pSel_0;

#line 1632
    k_2 = 0U;
    for(;;)
    {

#line 1633
        if(k_2 < 3U)
        {
        }
        else
        {

#line 1633
            break;
        }
        *(kernelContext_44->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_44->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_44->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_44->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1633
        k_2 = k_2 + 1U;

#line 1633
    }

#line 1640
    *(kernelContext_44->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 450
uint sampleAlias_0(float device* table_0, uint base_3, uint n_7, float u_4)
{
    float x_5 = u_4 * float(n_7);
    uint _S324 = min(uint(x_5), n_7 - 1U);

    uint _S325 = base_3 + 2U * _S324;

#line 455
    uint _S326;

#line 455
    if((x_5 - float(_S324)) < table_0[_S325])
    {

#line 455
        _S326 = _S324;

#line 455
    }
    else
    {

#line 455
        _S326 = (as_type<uint>((table_0[_S325 + 1U])));

#line 455
    }

#line 455
    return _S326;
}


#line 1300
bool restirLight_0(uint e_0, uint recv_0, float3 x_6, float3 p_10, float3 n_8, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_45)
{
    uint o_4 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_45->emitters_0[o_4], kernelContext_45->emitters_0[o_4 + 1U], kernelContext_45->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_45->emitters_0[o_4 + 3U], kernelContext_45->emitters_0[o_4 + 4U], kernelContext_45->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_45->emitters_0[o_4 + 6U], kernelContext_45->emitters_0[o_4 + 7U], kernelContext_45->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_6 - p_10;
    float d2_0 = dot(toL_0, toL_0);
    float _S327 = sqrt(d2_0);

#line 1308
    *dist_0 = _S327;
    float3 _S328 = toL_0 / float3(max(_S327, 9.99999997475242708e-07f)) ;

#line 1309
    *wi_2 = _S328;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S328));
    *cosi_1 = dot(n_8, _S328);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_45->emitters_0[o_4 + 15U]);
    *g_0 = float3(kernelContext_45->emitters_0[o_4 + 9U], kernelContext_45->emitters_0[o_4 + 10U], kernelContext_45->emitters_0[o_4 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_45->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_45->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1316
    bool _S329;

    if((*cosi_1) > 0.0f)
    {

#line 1318
        _S329 = cosl_0 > 9.9999997473787516e-06f;

#line 1318
    }
    else
    {

#line 1318
        _S329 = false;

#line 1318
    }

#line 1318
    if(_S329)
    {

#line 1318
        _S329 = sp_0 > 0.0f;

#line 1318
    }
    else
    {

#line 1318
        _S329 = false;

#line 1318
    }

#line 1318
    if(_S329)
    {

#line 1318
        _S329 = d2_0 > 9.999999960041972e-13f;

#line 1318
    }
    else
    {

#line 1318
        _S329 = false;

#line 1318
    }

#line 1318
    if(_S329)
    {

#line 1318
        _S329 = ((as_type<uint>((kernelContext_45->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1318
    }
    else
    {

#line 1318
        _S329 = false;

#line 1318
    }

#line 1318
    return _S329;
}


#line 722
float reflectivePdf_0(const Surface_0 thread* s_10, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S330 = woL_4.z;

#line 726
    float _S331 = 4.0f * _S330;

    float _S332 = 1.0f - s_10->metallic_2;

#line 728
    float _S333 = 1.0f - s_10->transmission_1;
    float _S334 = wiL_3.z;
    float q_3 = (s_10->metallic_2 + _S332 * (s_10->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_10->eta_2) + _S333 * s_10->fSel_0)) * (G1Aniso_0(woL_4, s_10->alphaX_0, s_10->alphaY_0) * DAniso_0(hh_1, s_10->alphaX_0, s_10->alphaY_0) / _S331) + _S332 * _S333 * (1.0f - s_10->fSel_0) * _S334 / 3.1415927410125732f;

#line 730
    float _S335 = s_10->sheenP_0;

#line 730
    float q_4;
    if((s_10->sheenP_0) > 0.0f)
    {

#line 731
        q_4 = (1.0f - _S335) * q_3 + _S335 * _S334 / 3.1415927410125732f;

#line 731
    }
    else
    {

#line 731
        q_4 = q_3;

#line 731
    }

    if((s_10->coat_0) > 0.0f)
    {

#line 733
        q_4 = (1.0f - s_10->coatP_0) * q_4 + s_10->coatP_0 * (G1_0(_S330, s_10->coatAlpha_0) * D_0(hh_1.z, s_10->coatAlpha_0) / _S331);

#line 733
    }

#line 738
    return q_4;
}


#line 1322
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1322
    float _S336 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S337 = plsa_1 * plsa_1;

#line 1325
    return _S337 / max(_S337 + _S336 * _S336, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_7;
    float W_0;
    bool occ_0;
};


#line 1342
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_11, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_46)
{

#line 1342
    uint selE_0;

#line 1342
    float q_5;

#line 1342
    float phat_1;

#line 1342
    float selPhat_0;

#line 1342
    float3 selX_0;

#line 1342
    bool hasHistory_1;

    uint w_7 = kernelContext_46->params_0[int(0)];
    uint cur_0 = kernelContext_46->params_0[int(6)] & 1U;
    uint _S338 = kernelContext_46->params_0[int(23)];
    float _S339 = float(max(kernelContext_46->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_46->params_0[int(37)], 1U));



    float3 _S340 = float3(0.0f) ;

#line 1352
    uint selE_1 = 0U;

#line 1352
    float selPhat_1 = 0.0f;

#line 1352
    float3 selX_1 = _S340;

#line 1352
    uint k_3 = 0U;

#line 1352
    float mTotal_2 = 0.0f;

#line 1352
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1354
        if(k_3 < (max(kernelContext_46->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1354
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_46->emitCdf_0, 0U, _S338, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_8 = float3(kernelContext_46->emitters_0[o_5], kernelContext_46->emitters_0[o_5 + 1U], kernelContext_46->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_46->emitters_0[o_5 + 3U], kernelContext_46->emitters_0[o_5 + 4U], kernelContext_46->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_46->emitters_0[o_5 + 6U], kernelContext_46->emitters_0[o_5 + 7U], kernelContext_46->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_46->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1367
            q_5 = kernelContext_46->emitters_0[o_5 + 13U] / area_0;

#line 1367
        }
        else
        {

#line 1367
            q_5 = 0.0f;

#line 1367
        }
        thread float3 wi_3;

#line 1368
        thread float3 g_1;
        thread float dist_1;

#line 1369
        thread float cosi_2;

#line 1369
        thread float plsa_2;

        if(q_5 > 0.0f)
        {

#line 1371
            bool _S341 = restirLight_0(lo_0, recv_1, x_8, p_11, n_9, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_46);

#line 1371
            hasHistory_1 = _S341;

#line 1371
        }
        else
        {

#line 1371
            hasHistory_1 = false;

#line 1371
        }

#line 1371
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1373
            float3 _S342 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_46);
            float _S343 = lum_0(_S342 * g_1);

#line 1374
            float _S344 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1374
            phat_1 = _S343 * _S344;

#line 1371
        }
        else
        {

#line 1371
            phat_1 = 0.0f;

#line 1371
        }

#line 1376
        float wgt_1 = phat_1 / max(q_5, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S345 = Rng_next_0(rng_5);

#line 1381
            if((_S345 * wsum_3) < wgt_1)
            {

#line 1381
                selE_0 = lo_0 + 1U;

#line 1381
                selPhat_0 = phat_1;

#line 1381
                selX_0 = x_8;

#line 1381
            }
            else
            {

#line 1381
                selE_0 = selE_1;

#line 1381
                selPhat_0 = selPhat_1;

#line 1381
                selX_0 = selX_1;

#line 1381
            }

#line 1381
            selE_1 = selE_0;

#line 1381
            selPhat_1 = selPhat_0;

#line 1381
            selX_1 = selX_0;

#line 1381
            wsum_2 = wsum_3;

#line 1378
        }

#line 1354
        k_3 = k_3 + 1U;

#line 1354
        mTotal_2 = mTotal_3;

#line 1354
    }

#line 1390
    if(kernelContext_46->params_0[int(6)] > 0U)
    {

#line 1390
        hasHistory_1 = true;

#line 1390
    }
    else
    {

#line 1390
        hasHistory_1 = kernelContext_46->params_0[int(99)] != 0U;

#line 1390
    }

#line 1390
    uint k_4;

#line 1390
    bool crossFrame_1;

#line 1390
    bool _S346;

#line 1390
    bool _S347;

#line 1390
    bool _S348;

#line 1390
    int ny_3;

#line 1390
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_46->params_0[int(6)] == 0U)
        {

#line 1393
            crossFrame_1 = kernelContext_46->params_0[int(99)] != 0U;

#line 1393
        }
        else
        {

#line 1393
            crossFrame_1 = false;

#line 1393
        }
        uint _S349 = pixel_9 % w_7;

#line 1394
        int nx_6 = int(_S349);
        uint _S350 = pixel_9 / w_7;

#line 1395
        int ny_4 = int(_S350);



        if(crossFrame_1)
        {

#line 1399
            k_3 = 0U;

#line 1399
        }
        else
        {

#line 1399
            k_3 = kernelContext_46->params_0[int(85)];

#line 1399
        }
        int _S351 = int(kernelContext_46->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_46->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_46->params_0[int(43)] * 1759714724U)));

#line 1404
        k_4 = 0U;
        for(;;)
        {

#line 1405
            if(k_4 < (1U + k_3))
            {
            }
            else
            {

#line 1405
                break;
            }


            if(k_4 > 0U)
            {
                thread int dx_2;

#line 1411
                thread int dy_2;
                bool _S352 = sampleDiskOffset_0(_S351, &nrng_1, &dx_2, &dy_2);

#line 1412
                if(!_S352)
                {

#line 1413
                    k_4 = k_4 + 1U;

#line 1405
                    continue;
                }

#line 1414
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1416
                    _S346 = true;

#line 1416
                }
                else
                {

#line 1416
                    _S346 = ny_5 < int(0);

#line 1416
                }

#line 1416
                if(_S346)
                {

#line 1416
                    _S347 = true;

#line 1416
                }
                else
                {

#line 1416
                    _S347 = nx_7 >= int(w_7);

#line 1416
                }

#line 1416
                if(_S347)
                {

#line 1416
                    _S348 = true;

#line 1416
                }
                else
                {

#line 1416
                    _S348 = ny_5 >= int(kernelContext_46->params_0[int(1)]);

#line 1416
                }

#line 1416
                if(_S348)
                {

#line 1417
                    k_4 = k_4 + 1U;

#line 1405
                    continue;
                }

#line 1405
                ny_3 = ny_5;

#line 1405
                nx_5 = nx_7;



            }
            else
            {

#line 1409
                ny_3 = ny_4;

#line 1409
                nx_5 = nx_6;

#line 1409
            }

#line 1419
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1419
            float _S353 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1420
                _S346 = k_4 == 0U;

#line 1420
            }
            else
            {

#line 1420
                _S346 = false;

#line 1420
            }

#line 1420
            bool _S354 = restirCompatible_0(ro_3, p_11, n_9, pHitT_3, _S353, objMat_3, _S346, kernelContext_46);

#line 1420
            if(!_S354)
            {

#line 1421
                k_4 = k_4 + 1U;

#line 1405
                continue;
            }

#line 1422
            float _S355 = min(*(kernelContext_46->restir_0+(ro_3 + 5U)), _S339);
            if(_S355 <= 0.0f)
            {

#line 1424
                k_4 = k_4 + 1U;

#line 1405
                continue;
            }

#line 1425
            uint ei_0 = (as_type<uint>((*(kernelContext_46->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S355;
            if(ei_0 == 0U)
            {

#line 1427
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1405
                continue;
            }

#line 1429
            float3 xc_0 = float3(*(kernelContext_46->restir_0+(ro_3 + 1U)), *(kernelContext_46->restir_0+(ro_3 + 2U)), *(kernelContext_46->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1430
            thread float3 g_2;
            thread float dist_2;

#line 1431
            thread float cosi_3;

#line 1431
            thread float plsa_3;

#line 1431
            bool _S356 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_11, n_9, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_46);

            if(_S356)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1435
                float3 _S357 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_46);
                float _S358 = lum_0(_S357 * g_2);

#line 1436
                float _S359 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1436
                q_5 = _S358 * _S359;

#line 1433
            }
            else
            {

#line 1433
                q_5 = 0.0f;

#line 1433
            }

#line 1438
            float wgt_2 = q_5 * *(kernelContext_46->restir_0+(ro_3 + 4U)) * _S355;
            if(wgt_2 > 0.0f)
            {

#line 1439
                _S347 = isfinite(wgt_2);

#line 1439
            }
            else
            {

#line 1439
                _S347 = false;

#line 1439
            }

#line 1439
            if(_S347)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S360 = Rng_next_0(rng_5);

#line 1442
                if((_S360 * wsum_4) < wgt_2)
                {

#line 1442
                    selE_0 = ei_0;

#line 1442
                    phat_1 = q_5;

#line 1442
                    selX_0 = xc_0;

#line 1442
                }
                else
                {

#line 1442
                    selE_0 = selE_1;

#line 1442
                    phat_1 = selPhat_1;

#line 1442
                    selX_0 = selX_1;

#line 1442
                }

#line 1442
                selPhat_0 = wsum_4;

#line 1439
            }
            else
            {

#line 1439
                selE_0 = selE_1;

#line 1439
                phat_1 = selPhat_1;

#line 1439
                selX_0 = selX_1;

#line 1439
                selPhat_0 = wsum_2;

#line 1439
            }

#line 1439
            selE_1 = selE_0;

#line 1439
            selPhat_1 = phat_1;

#line 1439
            selX_1 = selX_0;

#line 1439
            mTotal_2 = mTotal_4;

#line 1439
            wsum_2 = selPhat_0;

#line 1405
            k_4 = k_4 + 1U;

#line 1405
        }

#line 1391
    }

#line 1451
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1452
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1452
    }
    else
    {

#line 1452
        crossFrame_1 = false;

#line 1452
    }

#line 1452
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_7 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S361 = selE_1 - 1U;

#line 1459
        thread float3 wi_5;

#line 1459
        thread float3 g_3;
        thread float dist_3;

#line 1460
        thread float cosi_4;

#line 1460
        thread float plsa_4;

#line 1460
        bool _S362 = restirLight_0(_S361, recv_1, selX_1, p_11, n_9, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_46);

#line 1460
        bool _S363 = occluded_0(p_11, wi_5, dist_3 * 0.99900001287460327f, kernelContext_46);

        (&r_6)->occ_0 = _S363;
        if(!_S363)
        {

#line 1469
            if(hasHistory_1)
            {
                if(kernelContext_46->params_0[int(6)] == 0U)
                {

#line 1471
                    crossFrame_1 = kernelContext_46->params_0[int(99)] != 0U;

#line 1471
                }
                else
                {

#line 1471
                    crossFrame_1 = false;

#line 1471
                }
                uint _S364 = pixel_9 % w_7;

#line 1472
                int nx_8 = int(_S364);
                uint _S365 = pixel_9 / w_7;

#line 1473
                int ny_6 = int(_S365);
                if(crossFrame_1)
                {

#line 1474
                    k_3 = 0U;

#line 1474
                }
                else
                {

#line 1474
                    k_3 = kernelContext_46->params_0[int(85)];

#line 1474
                }
                int _S366 = int(kernelContext_46->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_46->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_46->params_0[int(43)] * 1759714724U)));

#line 1477
                k_4 = 0U;

#line 1477
                q_5 = mInit_0;
                for(;;)
                {

#line 1478
                    if(k_4 < (1U + k_3))
                    {
                    }
                    else
                    {

#line 1478
                        break;
                    }


                    if(k_4 > 0U)
                    {
                        thread int dx_3;

#line 1484
                        thread int dy_3;
                        bool _S367 = sampleDiskOffset_0(_S366, &nrng_2, &dx_3, &dy_3);

#line 1485
                        if(!_S367)
                        {

#line 1486
                            k_4 = k_4 + 1U;

#line 1478
                            continue;
                        }

#line 1487
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1489
                            hasHistory_1 = true;

#line 1489
                        }
                        else
                        {

#line 1489
                            hasHistory_1 = ny_7 < int(0);

#line 1489
                        }

#line 1489
                        if(hasHistory_1)
                        {

#line 1489
                            _S346 = true;

#line 1489
                        }
                        else
                        {

#line 1489
                            _S346 = nx_9 >= int(w_7);

#line 1489
                        }

#line 1489
                        if(_S346)
                        {

#line 1489
                            _S347 = true;

#line 1489
                        }
                        else
                        {

#line 1489
                            _S347 = ny_7 >= int(kernelContext_46->params_0[int(1)]);

#line 1489
                        }

#line 1489
                        if(_S347)
                        {

#line 1490
                            k_4 = k_4 + 1U;

#line 1478
                            continue;
                        }

#line 1478
                        ny_3 = ny_7;

#line 1478
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1482
                        ny_3 = ny_6;

#line 1482
                        nx_5 = nx_8;

#line 1482
                    }

#line 1492
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1492
                    float _S368 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1493
                        hasHistory_1 = k_4 == 0U;

#line 1493
                    }
                    else
                    {

#line 1493
                        hasHistory_1 = false;

#line 1493
                    }

#line 1493
                    bool _S369 = restirCompatible_0(ro_4, p_11, n_9, pHitT_3, _S368, objMat_3, hasHistory_1, kernelContext_46);

#line 1493
                    if(!_S369)
                    {

#line 1494
                        k_4 = k_4 + 1U;

#line 1478
                        continue;
                    }

#line 1495
                    float _S370 = min(*(kernelContext_46->restir_0+(ro_4 + 5U)), _S339);
                    if(_S370 <= 0.0f)
                    {

#line 1497
                        k_4 = k_4 + 1U;

#line 1478
                        continue;
                    }

#line 1498
                    if(crossFrame_1)
                    {

#line 1498
                        _S346 = k_4 == 0U;

#line 1498
                    }
                    else
                    {

#line 1498
                        _S346 = false;

#line 1498
                    }

#line 1498
                    if(_S346)
                    {

#line 1498
                        selX_0 = p_11;

#line 1498
                    }
                    else
                    {

#line 1498
                        selX_0 = float3(*(kernelContext_46->restir_0+(ro_4 + 8U)), *(kernelContext_46->restir_0+(ro_4 + 9U)), *(kernelContext_46->restir_0+(ro_4 + 10U)));

#line 1498
                    }
                    if(crossFrame_1)
                    {

#line 1499
                        _S347 = k_4 == 0U;

#line 1499
                    }
                    else
                    {

#line 1499
                        _S347 = false;

#line 1499
                    }

#line 1499
                    float3 qn_0;

#line 1499
                    if(_S347)
                    {

#line 1499
                        qn_0 = n_9;

#line 1499
                    }
                    else
                    {

#line 1499
                        qn_0 = float3(*(kernelContext_46->restir_0+(ro_4 + 11U)), *(kernelContext_46->restir_0+(ro_4 + 12U)), *(kernelContext_46->restir_0+(ro_4 + 13U)));

#line 1499
                    }
                    if((length(selX_0 - p_11)) < 9.9999997473787516e-05f)
                    {

#line 1500
                        q_5 = q_5 + _S370;


                        k_4 = k_4 + 1U;

#line 1478
                        continue;
                    }

#line 1505
                    thread float3 qwi_0;

#line 1505
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1506
                    thread float qcosi_0;

#line 1506
                    thread float qplsa_0;

#line 1506
                    bool _S371 = restirLight_0(_S361, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_46);

                    if(_S371)
                    {

#line 1508
                        bool _S372 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_46);

#line 1508
                        _S348 = !_S372;

#line 1508
                    }
                    else
                    {

#line 1508
                        _S348 = false;

#line 1508
                    }

#line 1507
                    if(_S348)
                    {

#line 1507
                        phat_1 = q_5 + _S370;

#line 1507
                    }
                    else
                    {

#line 1507
                        phat_1 = q_5;

#line 1507
                    }

#line 1507
                    q_5 = phat_1;

#line 1478
                    k_4 = k_4 + 1U;

#line 1478
                }

#line 1469
            }
            else
            {

#line 1469
                q_5 = mInit_0;

#line 1469
            }

#line 1514
            float wOut_0 = wsum_2 / max(q_5 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1515
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1515
            }
            else
            {

#line 1515
                hasHistory_1 = false;

#line 1515
            }

#line 1515
            if(hasHistory_1)
            {

#line 1515
                selPhat_1 = wOut_0;

#line 1515
            }
            else
            {

#line 1515
                selPhat_1 = 0.0f;

#line 1515
            }

#line 1515
            (&r_6)->W_0 = selPhat_1;

#line 1463
        }

#line 1457
    }

#line 1518
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_46->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_46->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_46->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_46->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S373 = kernelContext_46->restir_0+(co_2 + 4U);

#line 1523
    if((&r_6)->occ_0)
    {

#line 1523
        selPhat_1 = 0.0f;

#line 1523
    }
    else
    {

#line 1523
        selPhat_1 = (&r_6)->W_0;

#line 1523
    }

#line 1523
    *_S373 = selPhat_1;
    *(kernelContext_46->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 458
float3 envSample_0(float u1_2, float u2_2, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_47)
{
    uint w_8 = kernelContext_47->params_0[int(24)];
    uint h_7 = kernelContext_47->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_47->envMarginal_0, 0U, h_7, u1_2);
    uint i_7 = sampleAlias_0(kernelContext_47->envCond_0, j_4 * w_8 * 2U, w_8, u2_2);
    float phi_2 = ((float(i_7) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_7) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 466
    float3 _S374 = envTexel_0(i_7, j_4, kernelContext_47);
    *le_0 = _S374;
    float _S375 = lum_0(_S374);

#line 468
    float _S376 = pf_0(26U, kernelContext_47);

#line 468
    *pdf_0 = _S375 * _S376;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 144
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_48)
{

#line 144
    float _S377 = pf_0(45U, kernelContext_48);

#line 144
    float _S378 = pf_0(46U, kernelContext_48);

#line 144
    float _S379 = pf_0(47U, kernelContext_48);

#line 144
    float _S380 = pf_0(48U, kernelContext_48);

#line 144
    return float4(_S377, _S378, _S379, _S380);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_12, KernelContext_0 thread* kernelContext_49)
{

#line 53
    float4 _S381 = nrcBounds_0(kernelContext_49);

#line 53
    return saturate((p_12 - _S381.xyz) * float3(_S381.w) );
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
void nrcCorner_0(float3 u_5, uint level_1, uint k_5, uint thread* slot_1, float thread* w_9)
{

    float3 s_11 = u_5 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_11);
    float3 t_2 = s_11 - f_2;
    uint _S382 = k_5 & 1U;

#line 47
    uint _S383 = (k_5 >> 1U) & 1U;

#line 47
    uint _S384 = (k_5 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S382, _S383, _S384);

#line 48
    float _S385;
    if(_S382 != 0U)
    {

#line 49
        _S385 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S385 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S386;

#line 49
    if(_S383 != 0U)
    {

#line 49
        _S386 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S386 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S387 = _S385 * _S386;

#line 49
    if(_S384 != 0U)
    {

#line 49
        _S385 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S385 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_9 = _S387 * _S385;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_9)
{

#line 55
    float _S388;

#line 55
    if(x_9 > 20.0f)
    {

#line 55
        _S388 = x_9;

#line 55
    }
    else
    {

#line 55
        _S388 = log(1.0f + exp(x_9));

#line 55
    }

#line 55
    return _S388;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_10;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_4;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_13, float3 n_10, KernelContext_0 thread* kernelContext_50)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S389 = nrcUnit_0(p_13, kernelContext_50);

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
            nrcCorner_0(_S389, l_3, k_6, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_50->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_50->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S390 = 2U * l_3;

#line 72
        (&a_7)->x_10[_S390] = f0_1;
        (&a_7)->x_10[_S390 + 1U] = f1_0;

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
        (&a_7)->x_10[16U + k_6] = n_10[k_6];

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
        float device* _S391 = kernelContext_50->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S391;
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
            float s_12 = f0_1 + *(kernelContext_50->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_10[k_6];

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
        float device* _S392 = kernelContext_50->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S392;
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
            float s_13 = f0_1 + *(kernelContext_50->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_7)->a1_1[k_6];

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
    uint o_6 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_6 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S393 = kernelContext_50->restir_0+(526080U + o_6);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S393;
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
            float s_14 = f0_1 + *(kernelContext_50->restir_0+(525984U + o_6 * 32U + k_6)) * (&a_7)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_14;

#line 94
        }

        (&a_7)->pre3_0[o_6] = f0_1;
        (&a_7)->y_4[o_6] = nrcSoftplus_0(f0_1);

#line 91
        o_6 = o_6 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_14, float3 n_11, KernelContext_0 thread* kernelContext_51)
{

#line 102
    NrcAct_0 _S394 = nrcForward_0(p_14, n_11, kernelContext_51);

#line 102
    return _S394.y_4;
}


#line 282 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S395 = vh_1.x;

#line 285
    float _S396 = vh_1.y;

#line 285
    float lensq_0 = _S395 * _S395 + _S396 * _S396;

#line 285
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 286
        t1_1 = float3(- _S396, _S395, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 286
    }
    else
    {

#line 286
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 286
    }

    float r_7 = sqrt(u1_3);
    float phi_3 = 6.2831854820251465f * u2_3;
    float a_8 = r_7 * cos(phi_3);

    float s_15 = 0.5f * (1.0f + vh_1.z);
    float _S397 = 1.0f - a_8 * a_8;

#line 293
    float b_2 = (1.0f - s_15) * sqrt(_S397) + s_15 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_2)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S397 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_4, float u2_4)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_4, u2_4);
}


#line 849
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_3;
    float2 bary_2;
    bool hasBary_0;
};


#line 1653
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_10, uint sampleIdx_1, KernelContext_0 thread* kernelContext_52)
{

#line 1653
    bool _S398;

#line 1653
    uint k_7;

#line 1653
    bool _S399;

#line 1653
    bool _S400;

#line 1653
    bool chooseEnv_0;

#line 1653
    bool _S401;

#line 1653
    bool _S402;

#line 1653
    bool suits_0;

#line 1653
    bool track_0;

#line 1653
    float dist_4;

#line 1653
    float vv_0;

#line 1653
    float us_0;

#line 1653
    float _S403;

#line 1653
    float _S404;

#line 1653
    float3 wi_6;

#line 1653
    float3 li_0;

#line 1653
    float3 li_1;

#line 1653
    float _S405 = pf_0(20U, kernelContext_52);

#line 1653
    float _S406 = pf_0(21U, kernelContext_52);

#line 1653
    float _S407 = pf_0(22U, kernelContext_52);

    float3 _S408 = float3(_S405, _S406, _S407);

#line 1655
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1656
        alive_0 = kernelContext_52->params_0[int(28)] != 0U;

#line 1656
    }
    else
    {

#line 1656
        alive_0 = false;

#line 1656
    }
    uint _S409 = kernelContext_52->params_0[int(5)];
    uint emitterCount_0 = kernelContext_52->params_0[int(23)];
    bool hasEnv_0 = kernelContext_52->params_0[int(24)] > 0U;

#line 1659
    float wDist_0;

    if(hasEnv_0)
    {

#line 1661
        if(emitterCount_0 > 0U)
        {

#line 1661
            wDist_0 = 0.5f;

#line 1661
        }
        else
        {

#line 1661
            wDist_0 = 1.0f;

#line 1661
        }

#line 1661
    }
    else
    {

#line 1661
        wDist_0 = 0.0f;

#line 1661
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1663
    uint cls_4 = st_2->cls_0;

#line 1663
    float3 dir_1 = st_2->dir_0;

#line 1663
    float3 org_1 = st_2->org_0;

#line 1663
    float lambda_1 = st_2->lambda_0;

#line 1663
    uint once_0 = 0U;

#line 1663
    float3 thr_1 = st_2->thr_0;

#line 1670
    for(;;)
    {

#line 1670
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1670
            alive_0 = true;

#line 1670
            break;
        }

#line 1670
        float wB_0;

#line 1670
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1674
                _S398 = depth_6 == 0U;

#line 1674
            }
            else
            {

#line 1674
                _S398 = false;

#line 1674
            }

#line 1674
            if(_S398)
            {

#line 1674
                _S398 = kernelContext_52->params_0[int(36)] != 0U;

#line 1674
            }
            else
            {

#line 1674
                _S398 = false;

#line 1674
            }

#line 1674
            if(_S398)
            {

#line 1674
                restirClear_0(pixel_10, kernelContext_52);

#line 1674
            }


            bool _S410 = depth_6 == 0U;

#line 1677
            if(_S410)
            {

#line 1677
                _S398 = kernelContext_52->params_0[int(42)] != 0U;

#line 1677
            }
            else
            {

#line 1677
                _S398 = false;

#line 1677
            }

#line 1677
            if(_S398)
            {

#line 1677
                alive_0 = false;


                break;
            }

            float3 _S411 = thr_1 * _S408;

#line 1683
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S411, kernelContext_52);
            if(alive_0)
            {

#line 1684
                addLightGroup_0(pixel_10, kernelContext_52->params_0[int(110)] & 7U, _S411, kernelContext_52);

#line 1684
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1691
                        _S398 = depth_6 == 1U;

#line 1691
                    }
                    else
                    {

#line 1691
                        _S398 = false;

#line 1691
                    }

#line 1691
                    if(_S398)
                    {

#line 1691
                        wDist_0 = 1.0f;

#line 1691
                    }

#line 1691
                    float _S412 = envPdf_0(dir_1, kernelContext_52);

#line 1691
                    float pl_0 = wDist_0 * _S412;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1693
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1693
                    }
                    else
                    {

#line 1693
                        wDist_0 = 1.0f;

#line 1693
                    }

#line 1693
                    wB_0 = wDist_0;

#line 1689
                }
                else
                {

#line 1689
                    wB_0 = 1.0f;

#line 1689
                }

#line 1695
                if(_S410)
                {

#line 1695
                    float3 _S413 = envRadianceBilinear_0(dir_1, kernelContext_52);

#line 1695
                    envCol_0 = _S413;

#line 1695
                }
                else
                {

#line 1695
                    float3 _S414 = envRadiance_0(dir_1, kernelContext_52);

#line 1695
                    envCol_0 = _S414;

#line 1695
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1696
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, envContrib_0, kernelContext_52);

                if(alive_0)
                {

#line 1698
                    addLightGroup_0(pixel_10, kernelContext_52->params_0[int(110)] & 7U, envContrib_0, kernelContext_52);

#line 1698
                }

#line 1686
            }

#line 1686
            alive_0 = false;

#line 1701
            break;
        }

#line 1701
        uint _S415 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S416 = inst_5 + 3U;

#line 1705
        uint instFlags_0 = kernelContext_52->instances_0[_S416] >> 24U;
        bool _S417 = depth_6 == 0U;

#line 1706
        if(_S417)
        {

#line 1706
            _S398 = (instFlags_0 & 32U) != 0U;

#line 1706
        }
        else
        {

#line 1706
            _S398 = false;

#line 1706
        }

#line 1706
        if(_S398)
        {

#line 1706
            alive_0 = false;



            break;
        }

#line 1710
        uint _S418 = hq_0->prim_2;

        uint tri_3 = kernelContext_52->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_52->instances_0[inst_5];
        uint i0_2 = kernelContext_52->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_52->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_52->indices_0[tri_3 + 2U] + vo_3;

#line 1716
        InstXform_0 _S419 = loadInstXform_0(inst_5 + 4U, kernelContext_52);

#line 1716
        float3 _S420 = vertexPos_0(i0_2, kernelContext_52);

#line 1716
        thread InstXform_0 _S421 = _S419;

#line 1716
        float3 _S422 = xformPoint_0(&_S421, _S420);

#line 1716
        float3 _S423 = vertexPos_0(i1_1, kernelContext_52);

#line 1716
        thread InstXform_0 _S424 = _S419;

#line 1716
        float3 _S425 = xformPoint_0(&_S424, _S423);

#line 1716
        float3 _S426 = vertexPos_0(i2_1, kernelContext_52);

#line 1716
        thread InstXform_0 _S427 = _S419;

#line 1716
        float3 _S428 = xformPoint_0(&_S427, _S426);

#line 1722
        float3 e1_1 = _S425 - _S422;
        float3 e2_1 = _S428 - _S422;
        float3 _S429 = cross(e1_1, e2_1);

#line 1724
        float3 nOut_0 = normalize(_S429);
        float3 wo_2 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1727
            envCol_0 = nOut_0;

#line 1727
        }
        else
        {

#line 1727
            envCol_0 = - nOut_0;

#line 1727
        }

#line 1727
        float _S430 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S430) ;

#line 1730
        float b1_2;

#line 1730
        float b2_2;

#line 1736
        if(hq_0->hasBary_0)
        {

            float _S431 = hq_0->bary_2.y;

#line 1739
            b1_2 = hq_0->bary_2.x;

#line 1739
            b2_2 = _S431;

#line 1736
        }
        else
        {

#line 1743
            float3 e3_0 = hit_1 - _S422;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S432 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S433 = dot(e3_0, e1_1);

#line 1748
            float _S434 = dot(e3_0, e2_1);
            float _S435 = (d11_0 * _S434 - d12_0 * _S433) / _S432;

#line 1749
            b1_2 = (d22_0 * _S433 - d12_0 * _S434) / _S432;

#line 1749
            b2_2 = _S435;

#line 1736
        }

#line 1751
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1751
        bool _S436;

#line 1751
        uint lobeCls_0;

#line 1751
        float3 ns_2;

#line 1751
        float3 p_15;

#line 1751
        float3 n_12;

#line 1751
        float3 albedo_3;

        if(kernelContext_52->params_0[int(81)] != 0U)
        {

#line 1753
            float _S437 = opacityAt_0(_S415, _S418, float2(b1_2, b2_2), kernelContext_52);


            if(_S437 < 1.0f)
            {

#line 1756
                float _S438 = Rng_next_0(&rng_6);

#line 1756
                _S436 = _S438 >= _S437;

#line 1756
            }
            else
            {

#line 1756
                _S436 = false;

#line 1756
            }

#line 1756
            if(_S436)
            {
                uint miPass_0 = kernelContext_52->instances_0[inst_5 + 2U] * 48U;
                float volDens_0 = kernelContext_52->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1760
                    alive_0 = volDens_0 > 0.0f;

#line 1760
                }
                else
                {

#line 1760
                    alive_0 = false;

#line 1760
                }

#line 1760
                if(alive_0)
                {

#line 1760
                    alive_0 = outside_1;

#line 1760
                }
                else
                {

#line 1760
                    alive_0 = false;

#line 1760
                }

#line 1760
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_52->materials_0[miPass_0 + 28U], kernelContext_52->materials_0[miPass_0 + 29U], kernelContext_52->materials_0[miPass_0 + 30U]);
                    float3 _S439 = float3(1.0f) ;

#line 1763
                    float3 sigmaA_0 = ((_S439 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S440 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1764
                    k_7 = 0U;

#line 1764
                    ns_2 = _S440;

#line 1764
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1767
                        if(k_7 < 6U)
                        {
                        }
                        else
                        {

#line 1767
                            alive_0 = false;

#line 1767
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_1;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_52->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1776
                            bool _S441 = ((&wq_0)->next());

#line 1776
                            if(_S441)
                            {
                            }
                            else
                            {

#line 1776
                                break;
                            }

#line 1776
                        }
                        uint _S442 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1777
                        if(_S442 != 1U)
                        {

#line 1777
                            alive_0 = false;
                            break;
                        }

#line 1779
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S443 = ((&wq_0)->get_committed_instance_id());

#line 1781
                        uint _S444 = ((&wq_0)->get_committed_primitive_id());

#line 1781
                        float2 _S445 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1781
                        float _S446 = opacityAt_0(_S443, _S444, _S445, kernelContext_52);
                        if(_S446 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_7 = k_7 + 1U;

#line 1785
                            ns_2 = wOrg_0;

#line 1785
                            wDist_0 = wDist_1;

#line 1767
                            continue;
                        }

#line 1767
                        alive_0 = true;

#line 1767
                        wDist_0 = wDist_1;

#line 1788
                        break;
                    }
                    if(alive_0)
                    {

#line 1790
                        p_15 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1790
                    }
                    else
                    {

#line 1790
                        p_15 = float3(0.0f) ;

#line 1790
                    }
                    if(hasEnv_0)
                    {

#line 1791
                        float3 _S447 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_52);

#line 1791
                        n_12 = _S447;

#line 1791
                    }
                    else
                    {

#line 1791
                        n_12 = _S408;

#line 1791
                    }

                    float3 _S448 = float3(0.0f) ;

#line 1793
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1794
                        if(lobeCls_0 < _S409)
                        {
                        }
                        else
                        {

#line 1794
                            albedo_3 = _S448;

#line 1794
                            break;
                        }
                        uint so_1 = lobeCls_0 * 20U;
                        if(kernelContext_52->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_52->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 7U])))));
                            float _S449 = sWi_0.y;

#line 1800
                            if(_S449 > 0.0f)
                            {

#line 1800
                                bool _S450 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_52);

#line 1800
                                _S398 = !_S450;

#line 1800
                            }
                            else
                            {

#line 1800
                                _S398 = false;

#line 1800
                            }

#line 1800
                            if(_S398)
                            {

#line 1800
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_52->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_52->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S449)) , _S448, float3(0.2800000011920929f) );

#line 1800
                            }
                            else
                            {

#line 1800
                                albedo_3 = _S448;

#line 1800
                            }

#line 1805
                            break;
                        }

#line 1794
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1794
                    }

#line 1794
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S439 - p_15) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_3)), kernelContext_52);

#line 1810
                    if(!alive_0)
                    {

#line 1810
                        alive_0 = false;


                        break;
                    }

#line 1813
                    thr_1 = thr_1 * p_15;

#line 1760
                }

#line 1760
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1760
                alive_0 = true;

#line 1818
                break;
            }

#line 1753
        }

#line 1821
        float3 _S451 = offsetRayT_0(hit_1, envCol_0, _S430);
        bool _S452 = depth_6 == 1U;

#line 1822
        if(_S452)
        {

#line 1822
            _S436 = st_2->gi_0;

#line 1822
        }
        else
        {

#line 1822
            _S436 = false;

#line 1822
        }

#line 1822
        if(_S436)
        {

            uint _S453 = restirBase_0(pixel_10, kernelContext_52->params_0[int(6)] & 1U);

#line 1825
            k_7 = 0U;
            for(;;)
            {

#line 1826
                if(k_7 < 3U)
                {
                }
                else
                {

#line 1826
                    break;
                }
                *(kernelContext_52->restir_0+(_S453 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_52->restir_0+(_S453 + 19U + k_7)) = envCol_0[k_7];

#line 1826
                k_7 = k_7 + 1U;

#line 1826
            }

#line 1831
            *(kernelContext_52->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 1822
        }

#line 1822
        float3 _S454 = vertexNormal_0(i0_2, kernelContext_52);

#line 1822
        float3 _S455 = vertexNormal_0(i1_1, kernelContext_52);

#line 1822
        float3 _S456 = vertexNormal_0(i2_1, kernelContext_52);

#line 1822
        float3 _S457 = float3(b0_1) ;

#line 1839
        float3 nsObj_1 = _S457 * _S454 + float3(b1_2)  * _S455 + float3(b2_2)  * _S456;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1841
            thread InstXform_0 _S458 = _S419;

#line 1841
            NormalXform_0 _S459 = makeNormalXform_0(&_S458);

#line 1841
            thread NormalXform_0 _S460 = _S459;

#line 1841
            float3 _S461 = xformNormal_0(&_S460, _S454);

#line 1841
            thread NormalXform_0 _S462 = _S459;

#line 1841
            float3 _S463 = xformNormal_0(&_S462, _S455);

#line 1841
            thread NormalXform_0 _S464 = _S459;

#line 1841
            float3 _S465 = xformNormal_0(&_S464, _S456);

#line 1847
            float3 ns_3 = normalize(_S457 * _S461 + float3(b1_2)  * _S463 + float3(b2_2)  * _S465);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1848
                ns_2 = - ns_3;

#line 1848
            }
            else
            {

#line 1848
                ns_2 = ns_3;

#line 1848
            }

#line 1848
            p_15 = offsetRayT_0(shadingPointOffset_0(hit_1, _S422, _S425, _S428, _S461, _S463, _S465, b1_2, b2_2, envCol_0), envCol_0, _S430);

#line 1841
        }
        else
        {

#line 1841
            ns_2 = nOut_0;

#line 1841
            p_15 = _S451;

#line 1841
        }

#line 1853
        if(outside_1)
        {

#line 1853
            n_12 = ns_2;

#line 1853
        }
        else
        {

#line 1853
            n_12 = - ns_2;

#line 1853
        }


        uint _S466 = inst_5 + 2U;

#line 1856
        uint mi_2 = kernelContext_52->instances_0[_S466] * 48U;
        uint matFlags_0 = (as_type<uint>((kernelContext_52->materials_0[mi_2 + 35U])));
        float3 albedo_4 = float3(kernelContext_52->materials_0[mi_2], kernelContext_52->materials_0[mi_2 + 1U], kernelContext_52->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S467 = 8U * i0_2;
            uint _S468 = 8U * i1_1;
            uint _S469 = 8U * i2_1;

#line 1863
            albedo_3 = albedo_4 * (_S457 * float3(kernelContext_52->uvs_0[_S467 + 4U], kernelContext_52->uvs_0[_S467 + 5U], kernelContext_52->uvs_0[_S467 + 6U]) + float3(b1_2)  * float3(kernelContext_52->uvs_0[_S468 + 4U], kernelContext_52->uvs_0[_S468 + 5U], kernelContext_52->uvs_0[_S468 + 6U]) + float3(b2_2)  * float3(kernelContext_52->uvs_0[_S469 + 4U], kernelContext_52->uvs_0[_S469 + 5U], kernelContext_52->uvs_0[_S469 + 6U]));

#line 1859
        }
        else
        {

#line 1859
            albedo_3 = albedo_4;

#line 1859
        }

#line 1867
        uint texBase_0 = uint(kernelContext_52->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_52->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_52->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_52->materials_0[mi_2 + 13U]);
        float aniso_0 = clamp(kernelContext_52->materials_0[mi_2 + 32U], 0.0f, 1.0f);
        float anisoRot_0 = kernelContext_52->materials_0[mi_2 + 33U];
        uint texAniso_0 = uint(kernelContext_52->materials_0[mi_2 + 34U]);
        uint texCoat_0 = uint(kernelContext_52->materials_0[mi_2 + 36U]);
        uint texCoatRough_0 = uint(kernelContext_52->materials_0[mi_2 + 37U]);
        uint texSheenCol_0 = uint(kernelContext_52->materials_0[mi_2 + 38U]);
        uint texSheenRough_0 = uint(kernelContext_52->materials_0[mi_2 + 39U]);
        uint texTrans_0 = uint(kernelContext_52->materials_0[mi_2 + 40U]);
        uint texSss_0 = uint(kernelContext_52->materials_0[mi_2 + 41U]);
        uint texIrid_0 = uint(kernelContext_52->materials_0[mi_2 + 46U]);
        uint texIridThick_0 = uint(kernelContext_52->materials_0[mi_2 + 47U]);
        float2 _S470 = float2(1.0f) ;
        float3 _S471 = float3(1.0f) ;
        float3 _S472 = float3(1.0f, 0.5f, 1.0f);

#line 1893
        float3 _S473 = float3(0.0f) ;

#line 1893
        bool _S474;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0) > 0U)
        {

#line 1895
            _S474 = true;

#line 1895
        }
        else
        {

#line 1895
            _S474 = aniso_0 > 9.9999997473787516e-05f;

#line 1895
        }

#line 1895
        bool _S475;

#line 1895
        bool _S476;

#line 1895
        bool hasUvTg_0;

#line 1895
        float texCoatMul_0;

#line 1895
        float texCoatRoughMul_0;

#line 1895
        float texSheenRoughMul_0;

#line 1895
        float texTransMul_0;

#line 1895
        float texSssMul_0;

#line 1895
        float texIridMul_0;

#line 1895
        float texIridThickVal_0;

#line 1895
        float3 albedo_5;

#line 1895
        float3 texEmission_0;

#line 1895
        float3 anisoTexVal_0;

#line 1895
        float3 texSheenColMul_0;

#line 1895
        float3 n_13;

#line 1895
        float3 uvTg_0;

#line 1895
        float2 texRM_0;

#line 1895
        if(_S474)
        {
            uint _S477 = 8U * i0_2;

#line 1897
            float2 uv0_2 = float2(kernelContext_52->uvs_0[_S477], kernelContext_52->uvs_0[_S477 + 1U]);
            uint _S478 = 8U * i1_1;
            uint _S479 = 8U * i2_1;
            float2 _S480 = float2(kernelContext_52->uvs_0[_S478], kernelContext_52->uvs_0[_S478 + 1U]) - uv0_2;

#line 1900
            float2 _S481 = float2(kernelContext_52->uvs_0[_S479], kernelContext_52->uvs_0[_S479 + 1U]) - uv0_2;

#line 1900
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S480 + float2(b2_2)  * _S481;


            float _S482 = _S480.x;

#line 1903
            float _S483 = _S481.y;

#line 1903
            float _S484 = _S482 * _S483;

#line 1903
            float _S485 = _S480.y;

#line 1903
            float _S486 = _S481.x;

#line 1903
            float uvPerWorld_0 = sqrt(abs(_S484 - _S485 * _S486) / max(length(_S429), 9.99999968265522539e-21f));
            float _S487 = st_2->pathLen_0;

#line 1904
            float _S488 = pf_0(27U, kernelContext_52);

#line 1904
            float footprint_1 = _S487 * _S488 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_52->uvs_0[_S477 + 2U], kernelContext_52->uvs_0[_S477 + 3U]);

#line 1910
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_52->uvs_0[_S478 + 2U], kernelContext_52->uvs_0[_S478 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_52->uvs_0[_S479 + 2U], kernelContext_52->uvs_0[_S479 + 3U]) - u10_0);

#line 1908
                }
                else
                {

#line 1908
                    texRM_0 = uv_2;

#line 1908
                }

#line 1908
                float3 _S489 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_52);

#line 1908
                albedo_5 = albedo_3 * _S489;

#line 1905
            }
            else
            {

#line 1905
                albedo_5 = albedo_3;

#line 1905
            }

#line 1917
            if(texMR_0 > 0U)
            {

#line 1917
                float3 _S490 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1917
                texRM_0 = _S490.yz;

#line 1917
            }
            else
            {

#line 1917
                texRM_0 = _S470;

#line 1917
            }

            if(texEm_0 > 0U)
            {

#line 1919
                float3 _S491 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1919
                texEmission_0 = _S491;

#line 1919
            }
            else
            {

#line 1919
                texEmission_0 = _S471;

#line 1919
            }

            if(texAniso_0 > 0U)
            {

#line 1921
                float3 _S492 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1921
                anisoTexVal_0 = _S492;

#line 1921
            }
            else
            {

#line 1921
                anisoTexVal_0 = _S472;

#line 1921
            }

            if(texCoat_0 > 0U)
            {

#line 1923
                float3 _S493 = sampleTexture_0(texCoat_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1923
                texCoatMul_0 = _S493.x;

#line 1923
            }
            else
            {

#line 1923
                texCoatMul_0 = 1.0f;

#line 1923
            }

            if(texCoatRough_0 > 0U)
            {

#line 1925
                float3 _S494 = sampleTexture_0(texCoatRough_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1925
                texCoatRoughMul_0 = _S494.y;

#line 1925
            }
            else
            {

#line 1925
                texCoatRoughMul_0 = 1.0f;

#line 1925
            }

            if(texSheenCol_0 > 0U)
            {

#line 1927
                float3 _S495 = sampleTexture_0(texSheenCol_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1927
                texSheenColMul_0 = _S495;

#line 1927
            }
            else
            {

#line 1927
                texSheenColMul_0 = _S471;

#line 1927
            }

            if(texSheenRough_0 > 0U)
            {

#line 1929
                float3 _S496 = sampleTexture_0(texSheenRough_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1929
                texSheenRoughMul_0 = _S496.x;

#line 1929
            }
            else
            {

#line 1929
                texSheenRoughMul_0 = 1.0f;

#line 1929
            }

            if(texTrans_0 > 0U)
            {

#line 1931
                float3 _S497 = sampleTexture_0(texTrans_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1931
                texTransMul_0 = _S497.x;

#line 1931
            }
            else
            {

#line 1931
                texTransMul_0 = 1.0f;

#line 1931
            }

            if(texSss_0 > 0U)
            {

#line 1933
                float3 _S498 = sampleTexture_0(texSss_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1933
                texSssMul_0 = _S498.x;

#line 1933
            }
            else
            {

#line 1933
                texSssMul_0 = 1.0f;

#line 1933
            }

            if(texIrid_0 > 0U)
            {

#line 1935
                float3 _S499 = sampleTexture_0(texIrid_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1935
                texIridMul_0 = _S499.x;

#line 1935
            }
            else
            {

#line 1935
                texIridMul_0 = 1.0f;

#line 1935
            }

            if(texIridThick_0 > 0U)
            {

#line 1937
                float3 _S500 = sampleTexture_0(texIridThick_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1937
                texIridThickVal_0 = _S500.y;

#line 1937
            }
            else
            {

#line 1937
                texIridThickVal_0 = 1.0f;

#line 1937
            }

            bool _S501 = texNm_1 > 0U;

#line 1939
            if(_S501)
            {

#line 1939
                _S475 = true;

#line 1939
            }
            else
            {

#line 1939
                _S475 = aniso_0 > 9.9999997473787516e-05f;

#line 1939
            }

#line 1939
            if(_S475)
            {

                float det_1 = _S484 - _S486 * _S485;

#line 1942
                float3 _S502 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S483)  - e2_1 * float3(_S485) ) / _S502;
                float3 dPdv_1 = (e2_1 * float3(_S482)  - e1_1 * float3(_S486) ) / _S502;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1946
                    _S476 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1946
                }
                else
                {

#line 1946
                    _S476 = false;

#line 1946
                }

#line 1946
                if(_S476)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S501)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1954
                            n_13 = - bt_2;

#line 1954
                        }
                        else
                        {

#line 1954
                            n_13 = bt_2;

#line 1954
                        }

#line 1954
                        float3 _S503 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_52);

                        float3 nt_1 = _S503 * float3(2.0f)  - float3(1.0f) ;
                        uint _S504 = mi_2 + 14U;

#line 1957
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_52->materials_0[_S504]))  * tg_3 + float3((nt_1.y * kernelContext_52->materials_0[_S504]))  * n_13 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1958
                            uvTg_0 = ns_4;

#line 1958
                        }
                        else
                        {

#line 1958
                            uvTg_0 = - ns_4;

#line 1958
                        }

#line 1958
                        n_13 = uvTg_0;

#line 1951
                    }
                    else
                    {

#line 1951
                        n_13 = n_12;

#line 1951
                    }

#line 1951
                    hasUvTg_0 = true;

#line 1951
                    uvTg_0 = tg_3;

#line 1946
                }
                else
                {

#line 1946
                    n_13 = n_12;

#line 1946
                    hasUvTg_0 = false;

#line 1946
                    uvTg_0 = _S473;

#line 1946
                }

#line 1939
            }
            else
            {

#line 1939
                n_13 = n_12;

#line 1939
                hasUvTg_0 = false;

#line 1939
                uvTg_0 = _S473;

#line 1939
            }

#line 1895
        }
        else
        {

#line 1895
            n_13 = n_12;

#line 1895
            texEmission_0 = _S471;

#line 1895
            texRM_0 = _S470;

#line 1895
            texTransMul_0 = 1.0f;

#line 1895
            texSssMul_0 = 1.0f;

#line 1895
            hasUvTg_0 = false;

#line 1895
            uvTg_0 = _S473;

#line 1895
            anisoTexVal_0 = _S472;

#line 1895
            texCoatMul_0 = 1.0f;

#line 1895
            texCoatRoughMul_0 = 1.0f;

#line 1895
            texSheenColMul_0 = _S471;

#line 1895
            texSheenRoughMul_0 = 1.0f;

#line 1895
            texIridMul_0 = 1.0f;

#line 1895
            texIridThickVal_0 = 1.0f;

#line 1895
            albedo_5 = albedo_3;

#line 1895
        }

#line 1965
        float woN_0 = dot(n_13, wo_2);

#line 1965
        float3 n_14;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1966
            n_14 = normalize(n_13 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1966
        }
        else
        {

#line 1966
            n_14 = n_13;

#line 1966
        }


        float3 _S505 = float3(kernelContext_52->materials_0[mi_2 + 3U], kernelContext_52->materials_0[mi_2 + 4U], kernelContext_52->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1971
            uint _S506 = emitMask_0(_S415, kernelContext_52);

#line 1971
            uint _S507 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_52);

#line 1971
            _S475 = (_S506 & _S507) == 0U;

#line 1971
        }
        else
        {

#line 1971
            _S475 = false;

#line 1971
        }

#line 1971
        float3 le_1;

#line 1971
        if(_S475)
        {

#line 1971
            le_1 = _S473;

#line 1971
        }
        else
        {

#line 1971
            le_1 = _S505;

#line 1971
        }

#line 1971
        float3 _S508 = float3(0.0f) ;

#line 1971
        float lambda_2;

        if(any(le_1 > _S508))
        {

            uint eb_0 = kernelContext_52->instances_0[_S416] & 16777215U;

            bool _S509 = eb_0 != 0U;

#line 1978
            if(_S509)
            {
                uint e_2 = (eb_0 - 1U + _S418) * 16U;
                float _S510 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                float _S511 = areaSpreadFactor_0(_S510, kernelContext_52->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1985
                        _S476 = _S452;

#line 1985
                    }
                    else
                    {

#line 1985
                        _S476 = false;

#line 1985
                    }

#line 1985
                    if(_S476)
                    {

#line 1985
                        wB_0 = 1.0f;

#line 1985
                    }
                    else
                    {

#line 1985
                        wB_0 = 1.0f - wDist_0;

#line 1985
                    }

#line 1985
                    float pl_1 = wB_0 * kernelContext_52->emitters_0[e_2 + 13U] * _S430 * _S430 / (kernelContext_52->emitters_0[e_2 + 12U] * _S510);

#line 1985
                    wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1983
                }
                else
                {

#line 1983
                    wB_0 = 1.0f;

#line 1983
                }

#line 1975
                float _S512 = wB_0;

#line 1975
                wB_0 = _S511;

#line 1975
                lambda_2 = _S512;


            }
            else
            {

#line 1978
                wB_0 = 1.0f;

#line 1978
                lambda_2 = 1.0f;

#line 1978
            }

#line 1990
            float3 emitContrib_0 = thr_1 * (le_1 * float3(wB_0) ) * float3(lambda_2) ;

#line 1990
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, emitContrib_0, kernelContext_52);

            if(alive_0)
            {
                if(_S509)
                {

#line 1994
                    k_7 = emitterLightGroup_0(kernelContext_52->emitters_0[(eb_0 - 1U + _S418) * 16U + 15U]);

#line 1994
                }
                else
                {

#line 1994
                    k_7 = 0U;

#line 1994
                }

#line 1994
                addLightGroup_0(pixel_10, k_7, emitContrib_0, kernelContext_52);

#line 1992
            }

#line 1997
            if(_S452)
            {

#line 1997
                _S476 = st_2->gi_0;

#line 1997
            }
            else
            {

#line 1997
                _S476 = false;

#line 1997
            }

#line 1997
            if(_S476)
            {


                uint _S513 = restirScratch_0(pixel_10) + 18U;

#line 2001
                k_7 = 0U;
                for(;;)
                {

#line 2002
                    if(k_7 < 3U)
                    {
                    }
                    else
                    {

#line 2002
                        break;
                    }

#line 2003
                    float device* _S514 = kernelContext_52->restir_0+(_S513 + k_7);

#line 2003
                    *_S514 = *_S514 + emitContrib_0[k_7];

#line 2002
                    k_7 = k_7 + 1U;

#line 2002
                }

#line 1997
            }

#line 1973
        }

#line 2006
        float metallic_3 = kernelContext_52->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_52->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = clamp(kernelContext_52->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);
        float ior_3 = kernelContext_52->materials_0[mi_2 + 9U];
        float dispersion_1 = kernelContext_52->materials_0[mi_2 + 21U];
        if(dispersion_1 > 0.0f)
        {

#line 2011
            _S476 = transmission_2 > 0.0f;

#line 2011
        }
        else
        {

#line 2011
            _S476 = false;

#line 2011
        }

#line 2011
        float3 thr_2;

#line 2011
        if(_S476)
        {

#line 2017
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_52->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_3 = thr_1 * spectralWeight_0(lambda_3);

#line 2022
                wB_0 = lambda_3;

#line 2022
                thr_2 = thr_3;

#line 2017
            }
            else
            {

#line 2017
                wB_0 = lambda_1;

#line 2017
                thr_2 = thr_1;

#line 2017
            }

#line 1668
            float _S515 = wB_0;

#line 1668
            wB_0 = dispersiveIor_0(ior_3, dispersion_1, wB_0);

#line 1668
            lambda_2 = _S515;

#line 2011
        }
        else
        {

#line 2011
            wB_0 = ior_3;

#line 2011
            lambda_2 = lambda_1;

#line 2011
            thr_2 = thr_1;

#line 2011
        }

#line 2011
        bool _S516;

#line 2028
        if(_S452)
        {

#line 2028
            _S516 = st_2->gi_0;

#line 2028
        }
        else
        {

#line 2028
            _S516 = false;

#line 2028
        }

#line 2028
        bool _S517;

#line 2028
        if(_S516)
        {

#line 2028
            _S517 = transmission_2 > 0.0f;

#line 2028
        }
        else
        {

#line 2028
            _S517 = false;

#line 2028
        }

#line 2028
        if(_S517)
        {

#line 2029
            *(kernelContext_52->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2028
        }

        float _S518 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2030
        float eta_3;
        if(outside_1)
        {

#line 2031
            eta_3 = wB_0;

#line 2031
        }
        else
        {

#line 2031
            eta_3 = 1.0f / wB_0;

#line 2031
        }

#line 2031
        float sss_0;

        if(sssCompiled_0)
        {

#line 2033
            sss_0 = clamp(kernelContext_52->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2033
        }
        else
        {

#line 2033
            sss_0 = 0.0f;

#line 2033
        }

#line 2033
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 2034
            sssRad_1 = float3(kernelContext_52->materials_0[mi_2 + 25U], kernelContext_52->materials_0[mi_2 + 26U], kernelContext_52->materials_0[mi_2 + 27U]);

#line 2034
        }
        else
        {

#line 2034
            sssRad_1 = _S473;

#line 2034
        }
        float _S519 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 2035
        bool _S520;
        if(sssCompiled_0)
        {

#line 2036
            _S520 = outside_1;

#line 2036
        }
        else
        {

#line 2036
            _S520 = false;

#line 2036
        }

#line 2036
        bool _S521;

#line 2036
        if(_S520)
        {

#line 2036
            _S521 = sss_0 > 0.0010000000474974513f;

#line 2036
        }
        else
        {

#line 2036
            _S521 = false;

#line 2036
        }

#line 2036
        bool _S522;

#line 2036
        if(_S521)
        {

#line 2036
            _S522 = _S519 > 9.9999997473787516e-06f;

#line 2036
        }
        else
        {

#line 2036
            _S522 = false;

#line 2036
        }

#line 2036
        bool _S523;

#line 2036
        if(_S522)
        {

#line 2036
            _S523 = metallic_3 < 0.99900001287460327f;

#line 2036
        }
        else
        {

#line 2036
            _S523 = false;

#line 2036
        }

#line 2036
        bool useRwSss_0;

#line 2036
        if(_S523)
        {

#line 2036
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 2036
        }
        else
        {

#line 2036
            useRwSss_0 = false;

#line 2036
        }

#line 2036
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2037
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2037
        }
        else
        {

#line 2037
            sssEff_0 = 0.0f;

#line 2037
        }

        thread float3 T_2;

#line 2039
        thread float3 B_2;

#line 2039
        float alphaX_1;

#line 2039
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_14 * float3(dot(n_14, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S524 = normalize(tg_4);

#line 2049
                    T_2 = _S524;
                    B_2 = cross(n_14, _S524);

#line 2047
                }
                else
                {

#line 2054
                    basis_0(n_14, &T_2, &B_2);

#line 2047
                }

#line 2044
            }
            else
            {

#line 2059
                basis_0(n_14, &T_2, &B_2);

#line 2044
            }

#line 2061
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S525 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S526 = mapDir_1.x;

#line 2071
                    float _S527 = mapDir_1.y;

#line 2071
                    qLobe_0 = float2(cs_1 * _S526 - sn_0 * _S527, sn_0 * _S526 + cs_1 * _S527);

#line 2068
                }
                else
                {

#line 2068
                    qLobe_0 = _S525;

#line 2068
                }

#line 2068
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2064
            }
            else
            {

#line 2064
                qLobe_0 = _S525;

#line 2064
                alphaX_1 = aniso_0;

#line 2064
            }

#line 2075
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_14, tRot_0);

#line 2077
            alphaX_1 = max(mix(_S518, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2042
        }
        else
        {

#line 2083
            basis_0(n_14, &T_2, &B_2);

#line 2083
            alphaX_1 = _S518;

#line 2042
        }

#line 2085
        float _S528 = max(dot(wo_2, n_14), 9.9999997473787516e-05f);

#line 2085
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S528);
        float fSel_1 = fresnelDielectric_0(_S528, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_3;
        (&surf_3)->alpha_1 = _S518;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S518;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_2 = wB_0;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S518 * _S518));

#line 2097
        bool _S529;
        if(kernelContext_52->params_0[int(29)] != 0U)
        {

#line 2098
            _S529 = transmission_2 < 1.0f;

#line 2098
        }
        else
        {

#line 2098
            _S529 = false;

#line 2098
        }

#line 2098
        float _S530;
        if(_S529)
        {

#line 2099
            float _S531 = ggxAlbedo_0(_S528, alphaEff_0, kernelContext_52);

#line 2099
            _S530 = fSel_1 * _S531;

#line 2099
        }
        else
        {

#line 2099
            _S530 = fSel_1;

#line 2099
        }

#line 2098
        (&surf_3)->fSelEval_0 = _S530;

#line 2103
        (&surf_3)->tComp_0 = 1.0f;

#line 2103
        bool _S532;
        if(kernelContext_52->params_0[int(29)] != 0U)
        {

#line 2104
            _S532 = transmission_2 > 0.0f;

#line 2104
        }
        else
        {

#line 2104
            _S532 = false;

#line 2104
        }

#line 2104
        bool _S533;

#line 2104
        if(_S532)
        {

#line 2104
            _S533 = rough_1 > 0.0f;

#line 2104
        }
        else
        {

#line 2104
            _S533 = false;

#line 2104
        }

#line 2104
        if(_S533)
        {

#line 2104
            float _S534 = dielectricAlbedo_0(_S528, rough_1, wB_0, outside_1, kernelContext_52);
            (&surf_3)->tComp_0 = 1.0f / max(_S534, 0.10000000149011612f);

#line 2104
        }

#line 2104
        float _S535;


        if(outside_1)
        {

#line 2107
            _S535 = clamp(kernelContext_52->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2107
        }
        else
        {

#line 2107
            _S535 = 0.0f;

#line 2107
        }

#line 2107
        (&surf_3)->coat_0 = _S535;
        float coatR_0 = clamp(kernelContext_52->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
        (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S528, 1.5f);
        (&surf_3)->coatP_0 = _S535 * coatF_0;

#line 2111
        bool _S536;
        if(kernelContext_52->params_0[int(29)] != 0U)
        {

#line 2112
            _S536 = ((&surf_3)->coat_0) > 0.0f;

#line 2112
        }
        else
        {

#line 2112
            _S536 = false;

#line 2112
        }

#line 2112
        float _S537;
        if(_S536)
        {

#line 2113
            float _S538 = ggxAlbedo_0(_S528, (&surf_3)->coatAlpha_0, kernelContext_52);

#line 2113
            _S537 = (&surf_3)->coatP_0 * _S538;

#line 2113
        }
        else
        {

#line 2113
            _S537 = (&surf_3)->coatP_0;

#line 2113
        }

#line 2112
        (&surf_3)->coatAtten_0 = _S537;

#line 2112
        float3 _S539;


        if(outside_1)
        {

#line 2115
            _S539 = float3(kernelContext_52->materials_0[mi_2 + 18U], kernelContext_52->materials_0[mi_2 + 19U], kernelContext_52->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2115
        }
        else
        {

#line 2115
            _S539 = _S473;

#line 2115
        }

#line 2115
        (&surf_3)->sheenColor_0 = _S539;
        float _S540 = max(_S539.x, max(_S539.y, _S539.z));
        float _S541 = max(kernelContext_52->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S541 * _S541;

#line 2118
        float _S542;
        if(_S540 > 0.0f)
        {

#line 2119
            float _S543 = sheenAlbedo_0(_S528, _S541, kernelContext_52);

#line 2119
            _S542 = _S540 * _S543;

#line 2119
        }
        else
        {

#line 2119
            _S542 = 0.0f;

#line 2119
        }

#line 2119
        (&surf_3)->sheenP_0 = _S542;

#line 2119
        float _S544;
        if(outside_1)
        {

#line 2120
            _S544 = clamp(kernelContext_52->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 2120
        }
        else
        {

#line 2120
            _S544 = 0.0f;

#line 2120
        }

#line 2120
        (&surf_3)->iridescence_0 = _S544;
        (&surf_3)->iridescenceIor_0 = max(kernelContext_52->materials_0[mi_2 + 43U], 1.0f);
        (&surf_3)->iridescenceThickness_0 = mix(kernelContext_52->materials_0[mi_2 + 44U], kernelContext_52->materials_0[mi_2 + 45U], texIridThickVal_0);

#line 2122
        bool _S545;
        if(_S544 > 0.0f)
        {

#line 2123
            _S545 = metallic_3 < 1.0f;

#line 2123
        }
        else
        {

#line 2123
            _S545 = false;

#line 2123
        }

#line 2123
        bool _S546;

#line 2123
        if(_S545)
        {

#line 2123
            _S546 = transmission_2 < 1.0f;

#line 2123
        }
        else
        {

#line 2123
            _S546 = false;

#line 2123
        }

#line 2123
        float fSel_2;

#line 2123
        if(_S546)
        {
            float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S528, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 0.0f, albedo_5);

            float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
            (&surf_3)->fSel_0 = fSel_3;
            if(kernelContext_52->params_0[int(29)] != 0U)
            {

#line 2129
                float _S547 = ggxAlbedo_0(_S528, alphaEff_0, kernelContext_52);

#line 2129
                fSel_2 = fSel_3 * _S547;

#line 2129
            }
            else
            {

#line 2129
                fSel_2 = fSel_3;

#line 2129
            }

#line 2129
            (&surf_3)->fSelEval_0 = fSel_2;

#line 2129
            fSel_2 = fSel_3;

#line 2123
        }
        else
        {

#line 2123
            fSel_2 = fSel_1;

#line 2123
        }

#line 2123
        bool _S548;

#line 2137
        if(sssCompiled_0)
        {

#line 2137
            _S548 = sssEff_0 > 0.0f;

#line 2137
        }
        else
        {

#line 2137
            _S548 = false;

#line 2137
        }

#line 2137
        float metallic_4;

#line 2137
        float transmission_3;

#line 2137
        float diffSurfaceShare_0;

#line 2137
        float neeSurfaceScale_0;

#line 2137
        float fSel_4;

#line 2137
        float pSssBranch_0;

#line 2137
        float3 p_16;

#line 2137
        float3 n_15;

#line 2137
        float3 woL_8;

#line 2137
        float3 ng_2;

#line 2137
        float3 hit_2;

#line 2137
        float3 thr_4;

#line 2137
        float3 albedo_6;

#line 2137
        if(_S548)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_3) * (1.0f - transmission_2) * (1.0f - fSel_2) * sssEff_0;
            float _S549 = Rng_next_0(&rng_6);

#line 2141
            if(_S549 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2143
                thread float3 ngExit_1;

#line 2143
                thread float3 nExit_1;

#line 2143
                thread float3 rwThr_1;

#line 2143
                bool _S550 = randomWalkSss_0(_S415, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_52);
                if(!_S550)
                {

#line 2144
                    lambda_1 = lambda_2;

#line 2144
                    alive_0 = false;

#line 2144
                    thr_1 = thr_2;
                    break;
                }


                float3 _S551 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S552 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2157
                (&surf_3)->albedo_2 = _S471;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S473;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2167
                metallic_4 = 0.0f;

#line 2167
                transmission_3 = 0.0f;

#line 2167
                p_16 = _S551;

#line 2167
                n_15 = nExit_1;

#line 2167
                woL_8 = _S552;

#line 2167
                diffSurfaceShare_0 = 1.0f;

#line 2167
                neeSurfaceScale_0 = 1.0f;

#line 2167
                ng_2 = ngExit_1;

#line 2167
                hit_2 = pExit_1;

#line 2167
                fSel_4 = 0.0f;

#line 2167
                pSssBranch_0 = 0.0f;

#line 2167
                thr_4 = thr_5;

#line 2167
                albedo_6 = _S471;

#line 2141
            }
            else
            {

#line 2172
                float _S553 = 1.0f - sssEff_0;
                float _S554 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2173
                metallic_4 = metallic_3;

#line 2173
                transmission_3 = transmission_2;

#line 2173
                p_16 = p_15;

#line 2173
                n_15 = n_14;

#line 2173
                woL_8 = woL_7;

#line 2173
                diffSurfaceShare_0 = _S553;

#line 2173
                neeSurfaceScale_0 = _S554;

#line 2173
                ng_2 = envCol_0;

#line 2173
                hit_2 = hit_1;

#line 2173
                fSel_4 = fSel_2;

#line 2173
                pSssBranch_0 = pSssBranch_1;

#line 2173
                thr_4 = thr_2;

#line 2173
                albedo_6 = albedo_5;

#line 2141
            }

#line 2137
        }
        else
        {

#line 2137
            metallic_4 = metallic_3;

#line 2137
            transmission_3 = transmission_2;

#line 2137
            p_16 = p_15;

#line 2137
            n_15 = n_14;

#line 2137
            woL_8 = woL_7;

#line 2137
            diffSurfaceShare_0 = 1.0f;

#line 2137
            neeSurfaceScale_0 = 1.0f;

#line 2137
            ng_2 = envCol_0;

#line 2137
            hit_2 = hit_1;

#line 2137
            fSel_4 = fSel_2;

#line 2137
            pSssBranch_0 = 0.0f;

#line 2137
            thr_4 = thr_2;

#line 2137
            albedo_6 = albedo_5;

#line 2137
        }

#line 2137
        bool _S555;

#line 2179
        if(nrcCompiled_0)
        {

#line 2179
            _S555 = kernelContext_52->params_0[int(44)] != 0U;

#line 2179
        }
        else
        {

#line 2179
            _S555 = false;

#line 2179
        }

#line 2179
        bool _S556;

#line 2179
        if(_S555)
        {

#line 2179
            _S556 = _S452;

#line 2179
        }
        else
        {

#line 2179
            _S556 = false;

#line 2179
        }

#line 2179
        bool _S557;

#line 2179
        if(_S556)
        {

#line 2179
            _S557 = cls_4 == 0U;

#line 2179
        }
        else
        {

#line 2179
            _S557 = false;

#line 2179
        }

#line 2179
        bool _S558;

#line 2179
        if(_S557)
        {

#line 2179
            _S558 = !st_2->gi_0;

#line 2179
        }
        else
        {

#line 2179
            _S558 = false;

#line 2179
        }

#line 2179
        bool _S559;

#line 2179
        if(_S558)
        {

#line 2179
            bool _S560 = nrcFallback_0(pixel_10, kernelContext_52);

#line 2179
            _S559 = !_S560;

#line 2179
        }
        else
        {

#line 2179
            _S559 = false;

#line 2179
        }

#line 2179
        bool _S561;
        if(_S559)
        {

#line 2180
            _S561 = metallic_4 == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S561 = false;

#line 2180
        }

#line 2180
        bool _S562;

#line 2180
        if(_S561)
        {

#line 2180
            _S562 = transmission_3 == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S562 = false;

#line 2180
        }

#line 2180
        bool _S563;

#line 2180
        if(_S562)
        {

#line 2180
            _S563 = ((&surf_3)->coat_0) == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S563 = false;

#line 2180
        }

#line 2180
        bool _S564;

#line 2180
        if(_S563)
        {

#line 2180
            _S564 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S564 = false;

#line 2180
        }

#line 2180
        bool nrcCut_0;

#line 2180
        if(_S564)
        {

#line 2180
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2180
        }
        else
        {

#line 2180
            nrcCut_0 = false;

#line 2180
        }

#line 2180
        k_7 = 0U;



        for(;;)
        {

#line 2184
            if(k_7 < _S409)
            {
            }
            else
            {

#line 2184
                break;
            }
            uint o_7 = k_7 * 20U;
            float3 col_0 = float3((as_type<float>((kernelContext_52->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_52->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_52->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_52->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 2191
                if(alive_0)
                {

#line 2191
                    _S399 = _S417;

#line 2191
                }
                else
                {

#line 2191
                    _S399 = false;

#line 2191
                }

#line 2191
                _S399 = !_S399;

#line 2191
            }
            else
            {

#line 2191
                _S399 = false;

#line 2191
            }

#line 2191
            if(_S399)
            {

#line 2192
                k_7 = k_7 + 1U;

#line 2184
                continue;
            }

#line 2194
            uint _S565 = kernelContext_52->lights_0[o_7 + 14U];

#line 2194
            uint _S566 = recvMask_0(_S415, kernelContext_52);

#line 2194
            if((_S565 & _S566) == 0U)
            {

#line 2195
                k_7 = k_7 + 1U;

#line 2184
                continue;
            }

#line 2196
            float lRadius_0 = (as_type<float>((kernelContext_52->lights_0[o_7 + 16U])));



            if(kernelContext_52->lights_0[o_7] == 1U)
            {

#line 2200
                _S400 = true;

#line 2200
            }
            else
            {

#line 2200
                _S400 = virt_0;

#line 2200
            }

#line 2200
            if(_S400)
            {
                float3 wi_7 = - normalize(vec_0);
                if(kernelContext_52->lights_0[o_7] == 1U)
                {

#line 2203
                    chooseEnv_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 2203
                }
                else
                {

#line 2203
                    chooseEnv_0 = false;

#line 2203
                }

#line 2203
                if(chooseEnv_0)
                {
                    float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                    float u1_5 = Rng_next_0(&rng_6);
                    float u2_5 = Rng_next_0(&rng_6);
                    float cosT_3 = mix(cosMax_0, 1.0f, u1_5);
                    float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                    float phi_4 = 6.2831854820251465f * u2_5;
                    thread float3 lt_0;

#line 2211
                    thread float3 lb_0;
                    basis_0(wi_7, &lt_0, &lb_0);

#line 2212
                    wi_6 = normalize(lt_0 * float3((cos(phi_4) * sinT_1))  + lb_0 * float3((sin(phi_4) * sinT_1))  + wi_7 * float3(cosT_3) );

#line 2203
                }
                else
                {

#line 2203
                    wi_6 = wi_7;

#line 2203
                }

#line 2203
                dist_4 = 1.00000001504746622e+30f;

#line 2203
                li_0 = col_0;

#line 2200
            }
            else
            {

#line 2220
                float3 toL_1 = vec_0 - p_16;
                float _S567 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                float dist_5 = sqrt(_S567);
                float3 wi_8 = toL_1 / float3(dist_5) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 2224
                    chooseEnv_0 = dist_5 > lRadius_0;

#line 2224
                }
                else
                {

#line 2224
                    chooseEnv_0 = false;

#line 2224
                }

#line 2224
                if(chooseEnv_0)
                {
                    float _S568 = Rng_next_0(&rng_6);

#line 2226
                    float r_8 = lRadius_0 * sqrt(_S568);
                    float _S569 = Rng_next_0(&rng_6);

#line 2227
                    float phi_5 = 6.2831854820251465f * _S569;
                    thread float3 lt_1;

#line 2228
                    thread float3 lb_1;
                    basis_0(wi_8, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_5))  + lb_1 * float3(sin(phi_5)) ) * float3(r_8)  - p_16;

                    float dist_6 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2233
                    wi_6 = toS_0 / float3(dist_6) ;

#line 2233
                    dist_4 = dist_6;

#line 2224
                }
                else
                {

#line 2224
                    wi_6 = wi_8;

#line 2224
                    dist_4 = dist_5;

#line 2224
                }

#line 2236
                float3 li_2 = col_0 / float3(_S567) ;
                uint _S570 = o_7 + 15U;

#line 2237
                if(kernelContext_52->lights_0[_S570] != 0U)
                {

#line 2237
                    float _S571 = iesFactor_0(kernelContext_52->lights_0[_S570] - 1U, - wi_6, kernelContext_52);

#line 2237
                    li_0 = li_2 * float3(_S571) ;

#line 2237
                }
                else
                {

#line 2237
                    li_0 = li_2;

#line 2237
                }

                if(kernelContext_52->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_52->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 10U])))), - wi_6) * (as_type<float>((kernelContext_52->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_52->lights_0[o_7 + 12U]))));

#line 2242
                    li_1 = li_0 * float3((att_0 * att_0)) ;

#line 2239
                }
                else
                {

#line 2239
                    li_1 = li_0;

#line 2239
                }

#line 2239
                li_0 = li_1;

#line 2200
            }

#line 2246
            float c_12 = dot(n_15, wi_6);
            if(c_12 > 0.0f)
            {

#line 2247
                bool _S572 = occluded_0(p_16, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_52);


                if(alive_0)
                {

#line 2250
                    track_0 = _S417;

#line 2250
                }
                else
                {

#line 2250
                    track_0 = false;

#line 2250
                }
                bool _S573 = !_S572;

#line 2251
                if(_S573)
                {

#line 2251
                    chooseEnv_0 = true;

#line 2251
                }
                else
                {

#line 2251
                    chooseEnv_0 = track_0;

#line 2251
                }

#line 2251
                if(chooseEnv_0)
                {
                    float3 _S574 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2253
                    thread Surface_0 _S575 = surf_3;

#line 2253
                    Lobes_0 _S576 = evalLobes_0(&_S575, woL_8, _S574, kernelContext_52);

#line 2253
                    thread Lobes_0 l_4 = _S576;
                    float3 _S577 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2254
                    (&l_4)->diffuse_0 = _S577;
                    float3 cd_1 = thr_4 * _S577 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S573)
                    {

#line 2257
                        _S401 = !virt_0;

#line 2257
                    }
                    else
                    {

#line 2257
                        _S401 = false;

#line 2257
                    }

#line 2257
                    if(_S401)
                    {

#line 2257
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_52);

#line 2257
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2261
                            vv_0 = 0.0f;

#line 2261
                        }
                        else
                        {

#line 2261
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2261
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S572)
                        {

#line 2263
                            us_0 = 0.0f;

#line 2263
                        }
                        else
                        {

#line 2263
                            us_0 = vv_0;

#line 2263
                        }

#line 2263
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S578 = kernelContext_52->lights_0[o_7 + 13U];

#line 2264
                        float3 _S579 = float3(c_12) ;

#line 2264
                        float3 _S580 = cd_1 / _S579;

#line 2264
                        float3 _S581 = cs_2 / _S579;

#line 2264
                        if(_S572)
                        {

#line 2264
                            _S403 = 0.0f;

#line 2264
                        }
                        else
                        {

#line 2264
                            _S403 = 1.0f;

#line 2264
                        }

#line 2264
                        if(_S572)
                        {

#line 2264
                            _S404 = 0.0f;

#line 2264
                        }
                        else
                        {

#line 2264
                            _S404 = c_12;

#line 2264
                        }

#line 2264
                        addSlot_0(pixel_10, _S578, _S580, _S581, wi_6, _S403, _S404, kernelContext_52);
                        if(_S573)
                        {

#line 2265
                            _S402 = !virt_0;

#line 2265
                        }
                        else
                        {

#line 2265
                            _S402 = false;

#line 2265
                        }

#line 2265
                        if(_S402)
                        {

#line 2265
                            addLightGroup_0(pixel_10, kernelContext_52->lights_0[o_7 + 17U], cd_1 + cs_2, kernelContext_52);

#line 2265
                        }

#line 2259
                    }

#line 2251
                }

#line 2247
            }
            else
            {

#line 2270
                if(!virt_0)
                {

#line 2270
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2270
                }
                else
                {

#line 2270
                    chooseEnv_0 = false;

#line 2270
                }

#line 2270
                if(chooseEnv_0)
                {

#line 2270
                    _S401 = metallic_4 < 1.0f;

#line 2270
                }
                else
                {

#line 2270
                    _S401 = false;

#line 2270
                }

#line 2270
                if(_S401)
                {

#line 2270
                    _S402 = _S518 >= 0.0020000000949949026f;

#line 2270
                }
                else
                {

#line 2270
                    _S402 = false;

#line 2270
                }

#line 2270
                if(_S402)
                {

#line 2270
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2270
                }
                else
                {

#line 2270
                    suits_0 = false;

#line 2270
                }

#line 2270
                if(suits_0)
                {

#line 2270
                    bool _S582 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S430), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_52);


                    if(!_S582)
                    {
                        float3 _S583 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2275
                        thread Surface_0 _S584 = surf_3;

#line 2275
                        float3 _S585 = evalTransmissive_0(&_S584, woL_8, _S583);
                        float3 ct_0 = thr_4 * _S585 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S508))
                        {

#line 2278
                            if(_S417)
                            {

#line 2278
                                lobeCls_0 = 2U;

#line 2278
                            }
                            else
                            {

#line 2278
                                lobeCls_0 = cls_4;

#line 2278
                            }

#line 2278
                            Parts_add_0(&st_2->parts_0, depth_6, lobeCls_0, ct_0, kernelContext_52);

#line 2277
                        }

#line 2273
                    }

#line 2270
                }

#line 2247
            }

#line 2184
            k_7 = k_7 + 1U;

#line 2184
        }

#line 2286
        uint _S586 = _S415 + 1U;

#line 2286
        uint objMat_4 = packObjMat_0(_S586, kernelContext_52->instances_0[_S466] + 1U);

#line 2286
        float _S587 = pf_0(11U, kernelContext_52);

#line 2286
        float _S588 = pf_0(15U, kernelContext_52);

#line 2286
        float _S589 = pf_0(19U, kernelContext_52);
        float3 camOrg_0 = float3(_S587, _S588, _S589);

#line 2287
        float _S590 = pf_0(10U, kernelContext_52);

#line 2287
        float _S591 = pf_0(14U, kernelContext_52);

#line 2287
        float _S592 = pf_0(18U, kernelContext_52);

        float _S593 = max(dot(p_16 - camOrg_0, - float3(_S590, _S591, _S592)), 0.0f);
        if(restirCompiled_0)
        {

#line 2290
            _S399 = _S417;

#line 2290
        }
        else
        {

#line 2290
            _S399 = false;

#line 2290
        }

#line 2290
        if(_S399)
        {

#line 2290
            _S400 = kernelContext_52->params_0[int(36)] != 0U;

#line 2290
        }
        else
        {

#line 2290
            _S400 = false;

#line 2290
        }

#line 2290
        bool _S594;

#line 2290
        bool reDI_0;

#line 2290
        bool ok_0;

#line 2290
        if(_S400)
        {

#line 2290
            float _S595 = pf_0(3U, kernelContext_52);

            if(_S595 == 0.0f)
            {

#line 2292
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2292
            }
            else
            {

#line 2292
                chooseEnv_0 = false;

#line 2292
            }

#line 2292
            if(chooseEnv_0)
            {

#line 2292
                _S401 = sssEff_0 <= 0.0099999997764825821f;

#line 2292
            }
            else
            {

#line 2292
                _S401 = false;

#line 2292
            }

#line 2292
            if(_S401)
            {

#line 2292
                _S402 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2292
            }
            else
            {

#line 2292
                _S402 = false;

#line 2292
            }
            if(_S402)
            {

#line 2293
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2293
                    suits_0 = true;

#line 2293
                }
                else
                {

#line 2293
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2293
                }

#line 2293
            }
            else
            {

#line 2293
                suits_0 = false;

#line 2293
            }
            if(suits_0)
            {

#line 2294
                _S594 = (kernelContext_52->params_0[int(36)] & 1U) != 0U;

#line 2294
            }
            else
            {

#line 2294
                _S594 = false;

#line 2294
            }

#line 2294
            if(_S594)
            {

#line 2294
                reDI_0 = emitterCount_0 > 0U;

#line 2294
            }
            else
            {

#line 2294
                reDI_0 = false;

#line 2294
            }

            if(suits_0)
            {

#line 2296
                ok_0 = (kernelContext_52->params_0[int(36)] & 2U) != 0U;

#line 2296
            }
            else
            {

#line 2296
                ok_0 = false;

#line 2296
            }

#line 2296
            if(ok_0)
            {

#line 2296
                track_0 = !alive_0;

#line 2296
            }
            else
            {

#line 2296
                track_0 = false;

#line 2296
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 2299
                restirGbuffer_0(pixel_10, p_16, n_15, _S593, (&surf_3)->alpha_1, objMat_4, kernelContext_52);


                if(track_0)
                {

#line 2302
                    thread Surface_0 _S596 = surf_3;

#line 2302
                    restirGIPrepare_0(pixel_10, objMat_4, p_16, n_15, _S593, &_S596, T_2, B_2, woL_8, &rng_6, kernelContext_52);

#line 2302
                }

#line 2299
            }
            else
            {

#line 2299
                restirClear_0(pixel_10, kernelContext_52);

#line 2299
            }

#line 2290
        }
        else
        {

#line 2290
            reDI_0 = false;

#line 2290
        }

#line 2308
        if(reDI_0)
        {

#line 2308
            uint _S597 = recvMask_0(_S415, kernelContext_52);

#line 2308
            thread Surface_0 _S598 = surf_3;

#line 2308
            RestirPick_0 _S599 = restirDI_0(pixel_10, _S597, objMat_4, p_16, n_15, _S593, &_S598, T_2, B_2, woL_8, &rng_6, kernelContext_52);


            if(_S599.valid_0)
            {


                uint _S600 = _S599.e_1 - 1U;

#line 2315
                uint _S601 = recvMask_0(_S415, kernelContext_52);

#line 2313
                thread float3 wi_9;

#line 2313
                thread float3 g_4;
                thread float dist_7;

#line 2314
                thread float cosi_5;

#line 2314
                thread float plsa_5;

#line 2314
                bool _S602 = restirLight_0(_S600, _S601, _S599.x_7, p_16, n_15, &wi_9, &dist_7, &cosi_5, &g_4, &plsa_5, kernelContext_52);


                bool _S603 = !_S599.occ_0;

#line 2317
                if(_S603)
                {

#line 2317
                    chooseEnv_0 = true;

#line 2317
                }
                else
                {

#line 2317
                    chooseEnv_0 = alive_0;

#line 2317
                }

#line 2317
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_5);

#line 2319
                    thread Surface_0 _S604 = surf_3;

#line 2319
                    float _S605 = restirMis_0(&_S604, woL_8, wiL_7, plsa_5);

#line 2319
                    thread Surface_0 _S606 = surf_3;

#line 2319
                    Lobes_0 _S607 = evalLobes_0(&_S606, woL_8, wiL_7, kernelContext_52);

#line 2319
                    float3 _S608 = float3((_S605 * _S599.W_0)) ;


                    float3 cd_2 = thr_4 * _S607.diffuse_0 * g_4 * _S608;
                    float3 cs_3 = thr_4 * _S607.specular_1 * g_4 * _S608;
                    if(_S603)
                    {
                        float3 _S609 = cd_2 + cs_3;

#line 2326
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, _S609, cd_2, cs_3, kernelContext_52);
                        if(alive_0)
                        {

#line 2327
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_52->emitters_0[_S600 * 16U + 15U]), _S609, kernelContext_52);

#line 2327
                        }

#line 2324
                    }

#line 2330
                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S599.occ_0)
                        {

#line 2334
                            dist_4 = 0.0f;

#line 2334
                        }
                        else
                        {

#line 2334
                            dist_4 = vv_1;

#line 2334
                        }

#line 2334
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S610 = cd_2 / float3(cosi_5) ;

#line 2335
                        float3 _S611 = cs_3 / float3(cosi_5) ;

#line 2335
                        float3 _S612 = wi_9;

#line 2335
                        if(_S599.occ_0)
                        {

#line 2335
                            vv_0 = 0.0f;

#line 2335
                        }
                        else
                        {

#line 2335
                            vv_0 = 1.0f;

#line 2335
                        }

#line 2335
                        if(_S599.occ_0)
                        {

#line 2335
                            us_0 = 0.0f;

#line 2335
                        }
                        else
                        {

#line 2335
                            us_0 = cosi_5;

#line 2335
                        }

#line 2335
                        addSlot_0(pixel_10, 3U, _S610, _S611, _S612, vv_0, us_0, kernelContext_52);

#line 2330
                    }

#line 2317
                }

#line 2311
            }

#line 2308
        }

#line 2342
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2343
            if(hasEnv_0)
            {

#line 2343
                dist_4 = 1.0f;

#line 2343
            }
            else
            {

#line 2343
                dist_4 = 0.0f;

#line 2343
            }

#line 2343
        }
        else
        {

#line 2343
            dist_4 = wDist_0;

#line 2343
        }
        if(hasEnv_0)
        {

#line 2344
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2344
        }
        else
        {

#line 2344
            chooseEnv_0 = false;

#line 2344
        }
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_52->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2346
            _S401 = !chooseEnv_0;

#line 2346
        }
        else
        {

#line 2346
            _S401 = false;

#line 2346
        }

#line 2346
        if(_S401)
        {

#line 2346
            _S402 = !reDI_0;

#line 2346
        }
        else
        {

#line 2346
            _S402 = false;

#line 2346
        }

#line 2346
        if(_S402)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_6 < 2U)
            {

#line 2350
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2350
            }
            else
            {

#line 2351
                float _S613 = Rng_next_0(&rng_6);

#line 2351
                float _S614 = Rng_next_0(&rng_6);

#line 2351
                qLobe_0 = float2(_S613, _S614);

#line 2350
            }


            float ub_1 = qLobe_0.y;

            uint e_3 = sampleAlias_0(kernelContext_52->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_9 = float3(kernelContext_52->emitters_0[e_3], kernelContext_52->emitters_0[e_3 + 1U], kernelContext_52->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_52->emitters_0[e_3 + 3U], kernelContext_52->emitters_0[e_3 + 4U], kernelContext_52->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_52->emitters_0[e_3 + 6U], kernelContext_52->emitters_0[e_3 + 7U], kernelContext_52->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(qLobe_0.x);

            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_16;
            float d2_1 = dot(toL_2, toL_2);
            float dist_8 = sqrt(d2_1);
            float3 wi_10 = toL_2 / float3(dist_8) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_9, c_13 - a_9)), wi_10));
            float cosi_6 = dot(n_15, wi_10);
            uint _S615 = e_3 + 15U;

#line 2367
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_52->emitters_0[_S615]);
            if(cosi_6 > 0.0f)
            {

#line 2368
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2368
            }
            else
            {

#line 2368
                suits_0 = false;

#line 2368
            }

#line 2368
            if(suits_0)
            {

#line 2368
                _S594 = sp_1 > 0.0f;

#line 2368
            }
            else
            {

#line 2368
                _S594 = false;

#line 2368
            }

#line 2368
            if(_S594)
            {

#line 2368
                uint _S616 = (as_type<uint>((kernelContext_52->emitters_0[e_3 + 14U])));

#line 2368
                uint _S617 = recvMask_0(_S415, kernelContext_52);

#line 2368
                ok_0 = (_S616 & _S617) != 0U;

#line 2368
            }
            else
            {

#line 2368
                ok_0 = false;

#line 2368
            }

#line 2368
            if(ok_0)
            {

#line 2368
                bool _S618 = occluded_0(p_16, wi_10, dist_8 * 0.99900001287460327f, kernelContext_52);


                if(alive_0)
                {

#line 2371
                    track_0 = _S417;

#line 2371
                }
                else
                {

#line 2371
                    track_0 = false;

#line 2371
                }
                bool _S619 = !_S618;

#line 2372
                bool _S620;

#line 2372
                if(_S619)
                {

#line 2372
                    _S620 = true;

#line 2372
                }
                else
                {

#line 2372
                    _S620 = track_0;

#line 2372
                }

#line 2372
                if(_S620)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_52->emitters_0[e_3 + 13U] * d2_1 / (kernelContext_52->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_10, T_2), dot(wi_10, B_2), cosi_6);

#line 2375
                    thread Surface_0 _S621 = surf_3;

#line 2375
                    float _S622 = reflectivePdf_0(&_S621, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2377
                        vv_0 = 1.0f;

#line 2377
                    }
                    else
                    {

#line 2377
                        float _S623 = pl_2 * pl_2;

#line 2377
                        vv_0 = _S623 / (_S623 + _S622 * _S622);

#line 2377
                    }
                    float3 le_2 = float3(kernelContext_52->emitters_0[e_3 + 9U], kernelContext_52->emitters_0[e_3 + 10U], kernelContext_52->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2378
                    thread Surface_0 _S624 = surf_3;

#line 2378
                    Lobes_0 _S625 = evalLobes_0(&_S624, woL_8, wiL_8, kernelContext_52);
                    thread Lobes_0 l_5 = _S625;
                    float3 _S626 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2380
                    (&l_5)->diffuse_0 = _S626;

#line 2380
                    float3 _S627 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S626 * le_2 / _S627 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S627 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S619)
                    {

#line 2383
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_52);

#line 2383
                    }

                    if(track_0)
                    {
                        float3 _S628 = cd_3 + cs_4;

#line 2387
                        float vv_2 = lum_0(_S628);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S618)
                        {

#line 2389
                            us_0 = 0.0f;

#line 2389
                        }
                        else
                        {

#line 2389
                            us_0 = vv_2;

#line 2389
                        }

#line 2389
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2389
                        float3 _S629 = float3(cosi_6) ;
                        float3 _S630 = cd_3 / _S629;

#line 2390
                        float3 _S631 = cs_4 / _S629;

#line 2390
                        if(_S618)
                        {

#line 2390
                            _S403 = 0.0f;

#line 2390
                        }
                        else
                        {

#line 2390
                            _S403 = 1.0f;

#line 2390
                        }

#line 2390
                        if(_S618)
                        {

#line 2390
                            _S404 = 0.0f;

#line 2390
                        }
                        else
                        {

#line 2390
                            _S404 = cosi_6;

#line 2390
                        }

#line 2390
                        addSlot_0(pixel_10, 3U, _S630, _S631, wi_10, _S403, _S404, kernelContext_52);
                        if(_S619)
                        {

#line 2391
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_52->emitters_0[_S615]), _S628, kernelContext_52);

#line 2391
                        }

#line 2385
                    }

#line 2372
                }

#line 2368
            }

#line 2346
        }

#line 2398
        if(chooseEnv_0)
        {

            if(depth_6 < 2U)
            {

#line 2401
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2401
            }
            else
            {

#line 2402
                float _S632 = Rng_next_0(&rng_6);

#line 2402
                float _S633 = Rng_next_0(&rng_6);

#line 2402
                qLobe_0 = float2(_S632, _S633);

#line 2401
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2408
            float3 _S634 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_52);

            float cosi_7 = dot(n_15, _S634);
            if(pdfE_0 > 0.0f)
            {

#line 2411
                suits_0 = cosi_7 > 0.0f;

#line 2411
            }
            else
            {

#line 2411
                suits_0 = false;

#line 2411
            }

#line 2411
            if(suits_0)
            {

#line 2411
                bool _S635 = occluded_0(p_16, _S634, 1.00000001504746622e+30f, kernelContext_52);


                if(alive_0)
                {

#line 2414
                    track_0 = _S417;

#line 2414
                }
                else
                {

#line 2414
                    track_0 = false;

#line 2414
                }
                bool _S636 = !_S635;

#line 2415
                if(_S636)
                {

#line 2415
                    _S594 = true;

#line 2415
                }
                else
                {

#line 2415
                    _S594 = track_0;

#line 2415
                }

#line 2415
                if(_S594)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S634, T_2), dot(_S634, B_2), cosi_7);

#line 2418
                    thread Surface_0 _S637 = surf_3;

#line 2418
                    float _S638 = reflectivePdf_0(&_S637, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2420
                        vv_0 = 1.0f;

#line 2420
                    }
                    else
                    {

#line 2420
                        float _S639 = pl_3 * pl_3;

#line 2420
                        vv_0 = _S639 / (_S639 + _S638 * _S638);

#line 2420
                    }

#line 2420
                    thread Surface_0 _S640 = surf_3;

#line 2420
                    Lobes_0 _S641 = evalLobes_0(&_S640, woL_8, wiL_9, kernelContext_52);
                    thread Lobes_0 l_6 = _S641;
                    float3 _S642 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2422
                    (&l_6)->diffuse_0 = _S642;

#line 2422
                    float3 _S643 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S642 * leE_0 / _S643 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S643 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S636)
                    {

#line 2425
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_52);

#line 2425
                    }

                    if(track_0)
                    {
                        float3 _S644 = cd_4 + cs_5;

#line 2429
                        float vv_3 = lum_0(_S644);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S635)
                        {

#line 2431
                            us_0 = 0.0f;

#line 2431
                        }
                        else
                        {

#line 2431
                            us_0 = vv_3;

#line 2431
                        }

#line 2431
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_52->params_0[int(41)] == 0U)
                        {

#line 2432
                            float3 _S645 = float3(cosi_7) ;
                            float3 _S646 = cd_4 / _S645;

#line 2433
                            float3 _S647 = cs_5 / _S645;

#line 2433
                            if(_S635)
                            {

#line 2433
                                _S403 = 0.0f;

#line 2433
                            }
                            else
                            {

#line 2433
                                _S403 = 1.0f;

#line 2433
                            }

#line 2433
                            if(_S635)
                            {

#line 2433
                                _S404 = 0.0f;

#line 2433
                            }
                            else
                            {

#line 2433
                                _S404 = cosi_7;

#line 2433
                            }

#line 2433
                            addSlot_0(pixel_10, 3U, _S646, _S647, _S634, _S403, _S404, kernelContext_52);

#line 2432
                        }

                        if(_S636)
                        {

#line 2434
                            addLightGroup_0(pixel_10, kernelContext_52->params_0[int(110)] & 7U, _S644, kernelContext_52);

#line 2434
                        }

#line 2427
                    }

#line 2415
                }

#line 2411
            }

#line 2398
        }

#line 2441
        if(nrcCut_0)
        {

            float3 _S648 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 2444
            float3 _S649 = nrcQuery_0(p_16, n_15, kernelContext_52);

#line 2444
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S648 * _S649, kernelContext_52);

#line 2444
            lambda_1 = lambda_2;

#line 2444
            alive_0 = false;

#line 2444
            thr_1 = thr_4;

            break;
        }



        bool _S650 = depth_6 < 2U;
        if(_S650)
        {

#line 2452
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 2452
        }
        else
        {

#line 2453
            float _S651 = Rng_next_0(&rng_6);

#line 2453
            float _S652 = Rng_next_0(&rng_6);

#line 2453
            qLobe_0 = float2(_S651, _S652);

#line 2452
        }

        float lobe_0 = qLobe_0.x;

#line 2454
        float2 qBsdf_0;

        if(_S650)
        {

#line 2456
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 2456
        }
        else
        {

#line 2457
            float _S653 = Rng_next_0(&rng_6);

#line 2457
            float _S654 = Rng_next_0(&rng_6);

#line 2457
            qBsdf_0 = float2(_S653, _S654);

#line 2456
        }

        float u1_6 = qBsdf_0.x;
        float u2_6 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 2468
        if(sssCompiled_0)
        {

#line 2468
            suits_0 = pSssBranch_0 > 0.0f;

#line 2468
        }
        else
        {

#line 2468
            suits_0 = false;

#line 2468
        }

#line 2468
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_4;
            float _S655 = pBase_0 * (1.0f - metallic_4);

#line 2476
            float pTrans_0 = _S655 * transmission_3;
            float pSpec_0 = _S655 * (1.0f - transmission_3) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_8 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_0 = dot(woL_8, h_8);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_8 - woL_8;
                float _S656 = wiL_10.z;
                float3 _S657 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S656, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2485
                ok_0 = _S656 > 0.0f;

#line 2485
                lobeCls_0 = 1U;

#line 2485
                track_0 = false;

#line 2485
                wi_6 = wiL_10;

#line 2485
                li_0 = _S657;

#line 2479
            }
            else
            {

#line 2487
                float _S658 = pCoat_0 + pSheen_0;

#line 2487
                if(uLobe_0 < _S658)
                {
                    float3 wiL_11 = cosineLocal_0(u1_6, u2_6);

                    float _S659 = wiL_11.z;

#line 2491
                    float3 _S660 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S659, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S659 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2491
                    ok_0 = true;

#line 2491
                    lobeCls_0 = 1U;

#line 2491
                    track_0 = false;

#line 2491
                    wi_6 = wiL_11;

#line 2491
                    li_0 = _S660;

#line 2487
                }
                else
                {



                    float _S661 = _S658 + pMetal_0;

#line 2493
                    if(uLobe_0 < _S661)
                    {
                        float3 h_9 = sampleVndfAniso_0(woL_8, alphaX_1, _S518, u1_6, u2_6);
                        float woh_1 = dot(woL_8, h_9);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_9 - woL_8;
                        bool _S662 = (wiL_12.z) > 0.0f;
                        float3 _S663 = schlick_0(albedo_6, woh_1);

#line 2499
                        float _S664 = woL_8.z;

#line 2499
                        thread Surface_0 _S665 = surf_3;

#line 2499
                        float3 _S666 = multiscatterFactor_0(&_S665, _S664, kernelContext_52);

#line 2499
                        float3 _S667 = _S663 * _S666 * float3(G1Aniso_0(wiL_12, alphaX_1, _S518))  * float3(coatBaseScale_0) ;

#line 2499
                        ok_0 = _S662;

#line 2499
                        lobeCls_0 = 1U;

#line 2499
                        track_0 = false;

#line 2499
                        wi_6 = wiL_12;

#line 2499
                        li_0 = _S667;

#line 2493
                    }
                    else
                    {

#line 2501
                        float _S668 = _S661 + pTrans_0;

#line 2501
                        if(uLobe_0 < _S668)
                        {
                            float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S518, u1_6, u2_6);
                            float woh_2 = dot(woL_8, h_10);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_10 - woL_8;

                                float3 _S669 = float3((G1Aniso_0(wiL_13, alphaX_1, _S518) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2509
                                ok_0 = (wiL_13.z) > 0.0f;

#line 2509
                                lobeCls_0 = 1U;

#line 2509
                                track_0 = false;

#line 2509
                                wi_6 = wiL_13;

#line 2509
                                li_0 = _S669;

#line 2505
                            }
                            else
                            {

#line 2513
                                float r_9 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_2 * woh_2);

#line 2514
                                float3 _S670 = float3(r_9) ;
                                float3 wiL_14 = - woL_8 * _S670 + float3((r_9 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_10;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2516
                                    _S594 = k_8 > 0.0f;

#line 2516
                                }
                                else
                                {

#line 2516
                                    _S594 = false;

#line 2516
                                }


                                float3 _S671 = albedo_6 * float3(G1Aniso_0(wiL_14, alphaX_1, _S518))  * _S670 * _S670 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2519
                                ok_0 = _S594;

#line 2519
                                lobeCls_0 = 2U;

#line 2519
                                track_0 = true;

#line 2519
                                wi_6 = wiL_14;

#line 2519
                                li_0 = _S671;

#line 2505
                            }

#line 2501
                        }
                        else
                        {

#line 2522
                            if(uLobe_0 < (_S668 + pSpec_0))
                            {
                                float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S518, u1_6, u2_6);
                                float woh_3 = dot(woL_8, h_11);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_11 - woL_8;

                                float3 _S672 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_4 * G1Aniso_0(wiL_15, alphaX_1, _S518) * coatBaseScale_0)) ;

#line 2528
                                ok_0 = (wiL_15.z) > 0.0f;

#line 2528
                                lobeCls_0 = 1U;

#line 2528
                                wi_6 = wiL_15;

#line 2528
                                li_0 = _S672;

#line 2522
                            }
                            else
                            {

#line 2532
                                float3 _S673 = cosineLocal_0(u1_6, u2_6);
                                float3 _S674 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2533
                                ok_0 = true;

#line 2533
                                lobeCls_0 = 0U;

#line 2533
                                wi_6 = _S673;

#line 2533
                                li_0 = _S674;

#line 2522
                            }

#line 2522
                            track_0 = false;

#line 2501
                        }

#line 2493
                    }

#line 2487
                }

#line 2479
            }

#line 2468
        }
        else
        {

#line 2539
            if(_S650)
            {

#line 2539
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2539
                    _S594 = true;

#line 2539
                }
                else
                {

#line 2539
                    _S594 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2539
                }

#line 2539
            }
            else
            {

#line 2539
                _S594 = false;

#line 2539
            }

#line 2539
            float2 qLayer_0;
            if(_S594)
            {

#line 2540
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 2540
            }
            else
            {

#line 2540
                qLayer_0 = float2(1.0f, 1.0f);

#line 2540
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2542
                if(_S650)
                {

#line 2542
                    vv_0 = qLayer_0.x;

#line 2542
                }
                else
                {

#line 2542
                    float _S675 = Rng_next_0(&rng_6);

#line 2542
                    vv_0 = _S675;

#line 2542
                }

#line 2542
            }
            else
            {

#line 2542
                vv_0 = 1.0f;

#line 2542
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2543
                if(_S650)
                {

#line 2543
                    us_0 = qLayer_0.y;

#line 2543
                }
                else
                {

#line 2543
                    float _S676 = Rng_next_0(&rng_6);

#line 2543
                    us_0 = _S676;

#line 2543
                }

#line 2543
            }
            else
            {

#line 2543
                us_0 = 1.0f;

#line 2543
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_12 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_4 = dot(woL_8, h_12);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_12 - woL_8;
                float _S677 = wiL_16.z;
                float3 _S678 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S677, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2550
                ok_0 = _S677 > 0.0f;

#line 2550
                lobeCls_0 = 1U;

#line 2550
                track_0 = false;

#line 2550
                wi_6 = wiL_16;

#line 2550
                li_0 = _S678;

#line 2544
            }
            else
            {

#line 2552
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_6, u2_6);

                    float _S679 = wiL_17.z;

#line 2557
                    float3 _S680 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S679, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S679 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2557
                    ok_0 = true;

#line 2557
                    lobeCls_0 = 1U;

#line 2557
                    track_0 = false;

#line 2557
                    wi_6 = wiL_17;

#line 2557
                    li_0 = _S680;

#line 2552
                }
                else
                {

#line 2559
                    if(lobe_0 < metallic_4)
                    {
                        float3 h_13 = sampleVndfAniso_0(woL_8, alphaX_1, _S518, u1_6, u2_6);
                        float woh_5 = dot(woL_8, h_13);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_13 - woL_8;
                        bool _S681 = (wiL_18.z) > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(((&surf_3)->iridescence_0) > 0.0f)
                        {

#line 2566
                            wi_6 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 1.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 2566
                        }
                        else
                        {

#line 2566
                            wi_6 = fM_0;

#line 2566
                        }

                        float _S682 = woL_8.z;

#line 2568
                        thread Surface_0 _S683 = surf_3;

#line 2568
                        float3 _S684 = multiscatterFactor_0(&_S683, _S682, kernelContext_52);

#line 2568
                        float3 _S685 = wi_6 * _S684 * float3(G1Aniso_0(wiL_18, alphaX_1, _S518))  * float3(coatBaseScale_0) ;

#line 2568
                        ok_0 = _S681;

#line 2568
                        lobeCls_0 = 1U;

#line 2568
                        track_0 = false;

#line 2568
                        wi_6 = wiL_18;

#line 2568
                        li_0 = _S685;

#line 2559
                    }
                    else
                    {

#line 2570
                        if(lobe_0 < (metallic_4 + (1.0f - metallic_4) * transmission_3))
                        {
                            float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S518, u1_6, u2_6);
                            float woh_6 = dot(woL_8, h_14);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_3);

                            if(((&surf_3)->iridescence_0) > 0.0f)
                            {

#line 2576
                                wi_6 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 2576
                            }
                            else
                            {

#line 2576
                                wi_6 = float3(fDie_0) ;

#line 2576
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_14 - woL_8;

                                float3 _S686 = wi_6 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_19, alphaX_1, _S518) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2582
                                ok_0 = (wiL_19.z) > 0.0f;

#line 2582
                                lobeCls_0 = 1U;

#line 2582
                                track_0 = false;

#line 2582
                                li_0 = wiL_19;

#line 2582
                                li_1 = _S686;

#line 2578
                            }
                            else
                            {

#line 2586
                                float r_10 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_10 * r_10 * (1.0f - woh_6 * woh_6);
                                float3 wiL_20 = - woL_8 * float3(r_10)  + float3((r_10 * woh_6 - sqrt(max(k_9, 0.0f))))  * h_14;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2589
                                    ok_0 = k_9 > 0.0f;

#line 2589
                                }
                                else
                                {

#line 2589
                                    ok_0 = false;

#line 2589
                                }



                                float3 _S687 = albedo_6 * ((float3(1.0f)  - wi_6) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((G1Aniso_0(wiL_20, alphaX_1, _S518) * r_10 * r_10 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2593
                                lobeCls_0 = 2U;

#line 2593
                                track_0 = true;

#line 2593
                                li_0 = wiL_20;

#line 2593
                                li_1 = _S687;

#line 2578
                            }

#line 2578
                            wi_6 = li_0;

#line 2578
                            li_0 = li_1;

#line 2570
                        }
                        else
                        {

#line 2596
                            if(u3_1 < fSel_4)
                            {
                                float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S518, u1_6, u2_6);
                                float woh_7 = dot(woL_8, h_15);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_15 - woL_8;
                                bool _S688 = (wiL_21.z) > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, wB_0)) ;
                                if(((&surf_3)->iridescence_0) > 0.0f)
                                {

#line 2603
                                    wi_6 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 2603
                                }
                                else
                                {

#line 2603
                                    wi_6 = fD_0;

#line 2603
                                }

                                float3 _S689 = wi_6 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_21, alphaX_1, _S518) * coatBaseScale_0)) ;

#line 2605
                                ok_0 = _S688;

#line 2605
                                lobeCls_0 = 1U;

#line 2605
                                wi_6 = wiL_21;

#line 2605
                                li_0 = _S689;

#line 2596
                            }
                            else
                            {

#line 2609
                                float3 _S690 = cosineLocal_0(u1_6, u2_6);
                                float3 _S691 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2610
                                ok_0 = true;

#line 2610
                                lobeCls_0 = 0U;

#line 2610
                                wi_6 = _S690;

#line 2610
                                li_0 = _S691;

#line 2596
                            }

#line 2596
                            track_0 = false;

#line 2570
                        }

#line 2559
                    }

#line 2552
                }

#line 2544
            }

#line 2468
        }

#line 2614
        if(!ok_0)
        {

#line 2614
            lambda_1 = lambda_2;

#line 2614
            alive_0 = false;

#line 2614
            thr_1 = thr_4;
            break;
        }

#line 2615
        uint cls_5;
        if(_S417)
        {

#line 2616
            cls_5 = lobeCls_0;

#line 2616
        }
        else
        {

#line 2616
            cls_5 = cls_4;

#line 2616
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2619
            vv_0 = 0.0f;

#line 2619
        }
        else
        {

#line 2619
            thread Surface_0 _S692 = surf_3;

#line 2619
            float _S693 = reflectivePdf_0(&_S692, woL_8, wi_6);

#line 2619
            vv_0 = _S693;

#line 2619
        }

#line 2619
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S586;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_15);

        float side_0 = dot(dir_2, ng_2);
        if(track_0)
        {

#line 2625
            _S594 = side_0 >= 0.0f;

#line 2625
        }
        else
        {

#line 2625
            _S594 = side_0 <= 0.0f;

#line 2625
        }

#line 2625
        if(_S594)
        {

#line 2625
            dir_1 = dir_2;

#line 2625
            cls_4 = cls_5;

#line 2625
            lambda_1 = lambda_2;

#line 2625
            alive_0 = false;

#line 2625
            thr_1 = thr_4;
            break;
        }

#line 2627
        if(side_0 > 0.0f)
        {

#line 2627
            li_1 = p_16;

#line 2627
        }
        else
        {

#line 2627
            li_1 = offsetRayT_0(hit_2, - ng_2, _S430);

#line 2627
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_52->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S694 = Rng_next_0(&rng_6);

#line 2633
            if(_S694 > pr_1)
            {

#line 2633
                org_1 = li_1;

#line 2633
                dir_1 = dir_2;

#line 2633
                cls_4 = cls_5;

#line 2633
                lambda_1 = lambda_2;

#line 2633
                alive_0 = false;

#line 2633
                thr_1 = thr_6;
                break;
            }

#line 2634
            thr_1 = thr_6 / float3(pr_1) ;

#line 2630
        }
        else
        {

#line 2630
            thr_1 = thr_6;

#line 2630
        }

#line 1670
        uint _S695 = once_0 + 1U;

#line 1670
        cls_4 = cls_5;

#line 1670
        dir_1 = dir_2;

#line 1670
        org_1 = li_1;

#line 1670
        lambda_1 = lambda_2;

#line 1670
        once_0 = _S695;

#line 1670
    }

#line 2638
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->lambda_0 = lambda_1;
    if(depth_6 == 0U)
    {

#line 2644
        _S398 = st_2->gi_0;

#line 2644
    }
    else
    {

#line 2644
        _S398 = false;

#line 2644
    }

#line 2644
    if(_S398)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 2647
        k_7 = 0U;
        for(;;)
        {

#line 2648
            if(k_7 < 3U)
            {
            }
            else
            {

#line 2648
                break;
            }
            *(kernelContext_52->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_52->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 2648
            k_7 = k_7 + 1U;

#line 2648
        }

#line 2653
        *(kernelContext_52->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2644
    }

#line 2655
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_17, float v_6, KernelContext_0 thread* kernelContext_53)
{

#line 27
    uint _S696 = pathCount_0(kernelContext_53);

#line 27
    *(kernelContext_53->state_0+(f_3 * _S696 + p_17)) = (as_type<uint>((v_6)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_18, float3 v_7, KernelContext_0 thread* kernelContext_54)
{

#line 29
    putF_0(f_4, p_18, v_7.x, kernelContext_54);

#line 29
    putF_0(f_4 + 1U, p_18, v_7.y, kernelContext_54);

#line 29
    putF_0(f_4 + 2U, p_18, v_7.z, kernelContext_54);

#line 29
    return;
}


#line 36
void storePath_0(const PathState_0 thread* s_16, uint p_19, KernelContext_0 thread* kernelContext_55)
{

#line 36
    uint _S697 = pathCount_0(kernelContext_55);

#line 36
    put3_0(0U, p_19, s_16->org_0, kernelContext_55);

#line 36
    put3_0(3U, p_19, s_16->dir_0, kernelContext_55);

#line 36
    put3_0(6U, p_19, s_16->thr_0, kernelContext_55);

#line 42
    *(kernelContext_55->state_0+(9U * _S697 + p_19)) = s_16->rng_0;
    uint device* _S698 = kernelContext_55->state_0+(10U * _S697 + p_19);

#line 43
    uint _S699 = s_16->cls_0;

#line 43
    uint _S700;

#line 43
    if(s_16->misPrev_0)
    {

#line 43
        _S700 = 16U;

#line 43
    }
    else
    {

#line 43
        _S700 = 0U;

#line 43
    }

#line 43
    uint _S701 = _S699 | _S700;

#line 43
    if(s_16->restir_1)
    {

#line 43
        _S700 = 32U;

#line 43
    }
    else
    {

#line 43
        _S700 = 0U;

#line 43
    }

#line 43
    uint _S702 = _S701 | _S700;

#line 43
    if(s_16->gi_0)
    {

#line 43
        _S700 = 64U;

#line 43
    }
    else
    {

#line 43
        _S700 = 0U;

#line 43
    }

#line 43
    *_S698 = (_S702 | _S700) | ((s_16->prevInst_0) << 8U);

#line 43
    putF_0(11U, p_19, s_16->pathLen_0, kernelContext_55);

#line 43
    putF_0(12U, p_19, s_16->qPrev_0, kernelContext_55);

#line 43
    put3_0(13U, p_19, (&s_16->parts_0)->total_0, kernelContext_55);

#line 43
    putF_0(16U, p_19, s_16->lambda_0, kernelContext_55);

#line 48
    if(kernelContext_55->params_0[int(28)] != 0U)
    {

#line 48
        put3_0(17U, p_19, (&s_16->parts_0)->directDiffuse_0, kernelContext_55);

#line 48
        put3_0(20U, p_19, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_55);

#line 48
        put3_0(23U, p_19, (&s_16->parts_0)->specular_0, kernelContext_55);

#line 48
        put3_0(26U, p_19, (&s_16->parts_0)->transmission_0, kernelContext_55);

#line 48
        put3_0(29U, p_19, (&s_16->parts_0)->emission_0, kernelContext_55);

#line 48
        putF_0(32U, p_19, s_16->visLit_0, kernelContext_55);

#line 48
        putF_0(33U, p_19, s_16->visTotal_0, kernelContext_55);

#line 48
    }

#line 58
    return;
}


#line 2681 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_56)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_56->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_56->restir_0+so_3);
    float m_1 = *(kernelContext_56->restir_0+(so_3 + 1U)) + 1.0f;
    float _S703 = *(kernelContext_56->restir_0+(so_3 + 2U));
    float3 _S704 = float3(*(kernelContext_56->restir_0+(so_3 + 3U)), *(kernelContext_56->restir_0+(so_3 + 4U)), *(kernelContext_56->restir_0+(so_3 + 5U)));
    float3 _S705 = float3(*(kernelContext_56->restir_0+(so_3 + 6U)), *(kernelContext_56->restir_0+(so_3 + 7U)), *(kernelContext_56->restir_0+(so_3 + 8U)));
    float3 _S706 = float3(*(kernelContext_56->restir_0+(so_3 + 9U)), *(kernelContext_56->restir_0+(so_3 + 10U)), *(kernelContext_56->restir_0+(so_3 + 11U)));
    float3 _S707 = float3(*(kernelContext_56->restir_0+(so_3 + 12U)), *(kernelContext_56->restir_0+(so_3 + 13U)), *(kernelContext_56->restir_0+(so_3 + 14U)));
    float _S708 = *(kernelContext_56->restir_0+(so_3 + 15U));

#line 2692
    float _S709 = *(kernelContext_56->restir_0+(so_3 + 16U));

#line 2692
    float _S710 = *(kernelContext_56->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_56->restir_0+(so_3 + 18U)), *(kernelContext_56->restir_0+(so_3 + 19U)), *(kernelContext_56->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_56->restir_0+(so_3 + 21U));

#line 2694
    bool own_0;
    if((as_type<uint>((*(kernelContext_56->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2695
        own_0 = qPrev_1 > 0.0f;

#line 2695
    }
    else
    {

#line 2695
        own_0 = false;

#line 2695
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2696
    float pSel_2;

#line 2696
    float wsum_6;

#line 2696
    float W_1;

#line 2696
    float3 lSel_2;

#line 2696
    float3 cSel_2;

#line 2696
    float3 xSel_2;

#line 2696
    float3 nSel_2;

#line 2696
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_11;
            (&r_11)->state_1 = pcg_0(pixel_11 ^ (pcg_0(kernelContext_56->params_0[int(6)] * 2246822507U + 4660U + kernelContext_56->params_0[int(43)] * 1759714724U)));
            float _S711 = Rng_next_0(&r_11);

#line 2708
            if((_S711 * wsum_7) < wOwn_0)
            {


                float3 _S712 = float3(*(kernelContext_56->restir_0+(co_3 + 16U)), *(kernelContext_56->restir_0+(co_3 + 17U)), *(kernelContext_56->restir_0+(co_3 + 18U)));
                float3 _S713 = float3(*(kernelContext_56->restir_0+(co_3 + 19U)), *(kernelContext_56->restir_0+(co_3 + 20U)), *(kernelContext_56->restir_0+(co_3 + 21U)));
                if(_S708 > 9.9999997473787516e-05f)
                {

#line 2714
                    pSel_2 = giTotal_0.x / _S708;

#line 2714
                }
                else
                {

#line 2714
                    pSel_2 = 0.0f;

#line 2714
                }

#line 2714
                if(_S709 > 9.9999997473787516e-05f)
                {

#line 2714
                    wsum_6 = giTotal_0.y / _S709;

#line 2714
                }
                else
                {

#line 2714
                    wsum_6 = 0.0f;

#line 2714
                }

#line 2714
                if(_S710 > 9.9999997473787516e-05f)
                {

#line 2714
                    W_1 = giTotal_0.z / _S710;

#line 2714
                }
                else
                {

#line 2714
                    W_1 = 0.0f;

#line 2714
                }

#line 2714
                float3 _S714 = float3(pSel_2, wsum_6, W_1);

#line 2714
                pSel_2 = pOwn_0;

#line 2714
                lSel_2 = _S714;

#line 2714
                cSel_2 = cOwn_0;

#line 2714
                xSel_2 = _S712;

#line 2714
                nSel_2 = _S713;

#line 2708
            }
            else
            {

#line 2708
                pSel_2 = _S703;

#line 2708
                lSel_2 = _S707;

#line 2708
                cSel_2 = _S704;

#line 2708
                xSel_2 = _S705;

#line 2708
                nSel_2 = _S706;

#line 2708
            }

#line 2708
            wsum_6 = wsum_7;

#line 2702
        }
        else
        {

#line 2702
            pSel_2 = _S703;

#line 2702
            lSel_2 = _S707;

#line 2702
            cSel_2 = _S704;

#line 2702
            xSel_2 = _S705;

#line 2702
            nSel_2 = _S706;

#line 2702
            wsum_6 = wsum_5;

#line 2702
        }

#line 2702
        result_0 = d0_0;

#line 2698
    }
    else
    {

#line 2719
        float3 result_1 = d0_0 + giTotal_0;

#line 2719
        pSel_2 = _S703;

#line 2719
        lSel_2 = _S707;

#line 2719
        cSel_2 = _S704;

#line 2719
        xSel_2 = _S705;

#line 2719
        nSel_2 = _S706;

#line 2719
        wsum_6 = wsum_5;

#line 2719
        result_0 = result_1;

#line 2698
    }

#line 2724
    if(pSel_2 > 0.0f)
    {

#line 2724
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2724
    }
    else
    {

#line 2724
        W_1 = 0.0f;

#line 2724
    }
    if(!isfinite(W_1))
    {

#line 2725
        own_0 = true;

#line 2725
    }
    else
    {

#line 2725
        own_0 = W_1 < 0.0f;

#line 2725
    }

#line 2725
    if(own_0)
    {

#line 2725
        own_0 = true;

#line 2725
    }
    else
    {

#line 2725
        own_0 = any(isnan(lSel_2));

#line 2725
    }

#line 2725
    if(own_0)
    {

#line 2725
        own_0 = true;

#line 2725
    }
    else
    {

#line 2725
        own_0 = any(isinf(lSel_2));

#line 2725
    }

#line 2725
    if(own_0)
    {


        float3 _S715 = float3(0.0f) ;

#line 2729
        W_1 = 0.0f;

#line 2729
        lSel_2 = _S715;

#line 2729
        pSel_2 = 0.0f;

#line 2725
    }

#line 2731
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2731
    uint k_10 = 0U;
    for(;;)
    {

#line 2732
        if(k_10 < 3U)
        {
        }
        else
        {

#line 2732
            break;
        }
        *(kernelContext_56->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_56->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_56->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 2732
        k_10 = k_10 + 1U;

#line 2732
    }

#line 2738
    *(kernelContext_56->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_56->restir_0+(co_3 + 26U)) = m_1;
    float device* _S716 = kernelContext_56->restir_0+(co_3 + 27U);

#line 2740
    if(pSel_2 > 0.0f)
    {

#line 2740
        k_10 = 1U;

#line 2740
    }
    else
    {

#line 2740
        k_10 = 0U;

#line 2740
    }

#line 2740
    *_S716 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_57)
{

#line 2746
    Parts_0 _S717 = st_3->parts_0;

#line 2746
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2749
        visLit_1 = st_3->visLit_0;

#line 2749
    }
    else
    {

#line 2749
        visLit_1 = 0.0f;

#line 2749
    }

#line 2749
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2750
        visTotal_1 = st_3->visTotal_0;

#line 2750
    }
    else
    {

#line 2750
        visTotal_1 = 0.0f;

#line 2750
    }

#line 2750
    float3 _S718 = (&st_3->parts_0)->total_0;

#line 2750
    bool _S719;

    if(restirCompiled_0)
    {

#line 2752
        _S719 = st_3->gi_0;

#line 2752
    }
    else
    {

#line 2752
        _S719 = false;

#line 2752
    }

#line 2752
    float3 radiance_0;

#line 2752
    if(_S719)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 2757
            *(kernelContext_57->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 2756
        }

#line 2756
        float3 _S720 = giFinish_0(_S718, pixel_12, kernelContext_57);

#line 2756
        radiance_0 = _S720;

#line 2752
    }
    else
    {

#line 2752
        radiance_0 = _S718;

#line 2752
    }

#line 2760
    if(any(isnan(radiance_0)))
    {

#line 2760
        _S719 = true;

#line 2760
    }
    else
    {

#line 2760
        _S719 = any(isinf(radiance_0));

#line 2760
    }

#line 2760
    Parts_0 parts_1;

#line 2760
    if(_S719)
    {
        float3 _S721 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2763
            (&parts_1)->total_0 = _S721;

#line 2763
            (&parts_1)->directDiffuse_0 = _S721;

#line 2763
            (&parts_1)->indirectDiffuse_0 = _S721;

#line 2763
            (&parts_1)->specular_0 = _S721;

#line 2763
            (&parts_1)->transmission_0 = _S721;

#line 2763
            (&parts_1)->emission_0 = _S721;

#line 2763
            visLit_1 = 0.0f;

#line 2763
            visTotal_1 = 0.0f;

#line 2763
        }
        else
        {

#line 2763
            parts_1 = _S717;

#line 2763
        }

#line 2763
        radiance_0 = _S721;

#line 2760
    }
    else
    {

#line 2760
        parts_1 = _S717;

#line 2760
    }

#line 2771
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_57->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S722 = 3U * pixel_12;

#line 2775
        float device* _S723 = kernelContext_57->pixelStats_0+_S722;

#line 2775
        *_S723 = *_S723 + 1.0f;
        float device* _S724 = kernelContext_57->pixelStats_0+(_S722 + 1U);

#line 2776
        *_S724 = *_S724 + l_7;
        float device* _S725 = kernelContext_57->pixelStats_0+(_S722 + 2U);

#line 2777
        *_S725 = *_S725 + l_7 * l_7;

#line 2772
    }

#line 2780
    if(lightingCompiled_0)
    {

#line 2780
        _S719 = kernelContext_57->params_0[int(28)] != 0U;

#line 2780
    }
    else
    {

#line 2780
        _S719 = false;

#line 2780
    }

#line 2780
    if(_S719)
    {
        uint lo_1 = 89U * pixel_12;

#line 2748
        Parts_0 _S726 = parts_1;

#line 2783
        float3 _S727 = float3(0.0f) ;

#line 2783
        if(any((parts_1.directDiffuse_0) != _S727))
        {
            float device* _S728 = kernelContext_57->lighting_0+lo_1;

#line 2785
            *_S728 = *_S728 + _S726.directDiffuse_0.x;
            float device* _S729 = kernelContext_57->lighting_0+(lo_1 + 1U);

#line 2786
            *_S729 = *_S729 + _S726.directDiffuse_0.y;
            float device* _S730 = kernelContext_57->lighting_0+(lo_1 + 2U);

#line 2787
            *_S730 = *_S730 + _S726.directDiffuse_0.z;

#line 2783
        }

#line 2748
        Parts_0 _S731 = parts_1;

#line 2789
        if(any((parts_1.indirectDiffuse_0) != _S727))
        {
            float device* _S732 = kernelContext_57->lighting_0+(lo_1 + 3U);

#line 2791
            *_S732 = *_S732 + _S731.indirectDiffuse_0.x;
            float device* _S733 = kernelContext_57->lighting_0+(lo_1 + 4U);

#line 2792
            *_S733 = *_S733 + _S731.indirectDiffuse_0.y;
            float device* _S734 = kernelContext_57->lighting_0+(lo_1 + 5U);

#line 2793
            *_S734 = *_S734 + _S731.indirectDiffuse_0.z;

#line 2789
        }

#line 2748
        Parts_0 _S735 = parts_1;

#line 2795
        if(any((parts_1.specular_0) != _S727))
        {
            float device* _S736 = kernelContext_57->lighting_0+(lo_1 + 6U);

#line 2797
            *_S736 = *_S736 + _S735.specular_0.x;
            float device* _S737 = kernelContext_57->lighting_0+(lo_1 + 7U);

#line 2798
            *_S737 = *_S737 + _S735.specular_0.y;
            float device* _S738 = kernelContext_57->lighting_0+(lo_1 + 8U);

#line 2799
            *_S738 = *_S738 + _S735.specular_0.z;

#line 2795
        }

#line 2748
        Parts_0 _S739 = parts_1;

#line 2801
        if(any((parts_1.transmission_0) != _S727))
        {
            float device* _S740 = kernelContext_57->lighting_0+(lo_1 + 9U);

#line 2803
            *_S740 = *_S740 + _S739.transmission_0.x;
            float device* _S741 = kernelContext_57->lighting_0+(lo_1 + 10U);

#line 2804
            *_S741 = *_S741 + _S739.transmission_0.y;
            float device* _S742 = kernelContext_57->lighting_0+(lo_1 + 11U);

#line 2805
            *_S742 = *_S742 + _S739.transmission_0.z;

#line 2801
        }

#line 2748
        Parts_0 _S743 = parts_1;

#line 2807
        if(any((parts_1.emission_0) != _S727))
        {
            float device* _S744 = kernelContext_57->lighting_0+(lo_1 + 12U);

#line 2809
            *_S744 = *_S744 + _S743.emission_0.x;
            float device* _S745 = kernelContext_57->lighting_0+(lo_1 + 13U);

#line 2810
            *_S745 = *_S745 + _S743.emission_0.y;
            float device* _S746 = kernelContext_57->lighting_0+(lo_1 + 14U);

#line 2811
            *_S746 = *_S746 + _S743.emission_0.z;

#line 2807
        }

#line 2813
        if(visLit_1 != 0.0f)
        {

#line 2814
            float device* _S747 = kernelContext_57->lighting_0+(lo_1 + 15U);

#line 2814
            *_S747 = *_S747 + visLit_1;

#line 2813
        }

        if(visTotal_1 != 0.0f)
        {

#line 2816
            float device* _S748 = kernelContext_57->lighting_0+(lo_1 + 16U);

#line 2816
            *_S748 = *_S748 + visTotal_1;

#line 2815
        }

#line 2780
    }

#line 2818
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_13, KernelContext_0 thread* kernelContext_58)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2823
    finishPathInto_0(st_4, pixel_13, &accRad_1, kernelContext_58);

    uint o_8 = 3U * pixel_13;
    float device* _S749 = kernelContext_58->accum_0+o_8;

#line 2826
    *_S749 = *_S749 + accRad_1.x;
    float device* _S750 = kernelContext_58->accum_0+(o_8 + 1U);

#line 2827
    *_S750 = *_S750 + accRad_1.y;
    float device* _S751 = kernelContext_58->accum_0+(o_8 + 2U);

#line 2828
    *_S751 = *_S751 + accRad_1.z;
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 7
    thread KernelContext_0 kernelContext_59;

#line 7
    (&kernelContext_59)->params_0 = params_1;

#line 7
    (&kernelContext_59)->counts_0 = counts_1;

#line 7
    (&kernelContext_59)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_59)->state_0 = state_2;

#line 7
    (&kernelContext_59)->hits_0 = hits_1;

#line 7
    (&kernelContext_59)->restir_0 = restir_2;

#line 7
    (&kernelContext_59)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_59)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_59)->instances_0 = instances_1;

#line 7
    (&kernelContext_59)->indices_0 = indices_1;

#line 7
    (&kernelContext_59)->positions_0 = positions_1;

#line 7
    (&kernelContext_59)->materials_0 = materials_1;

#line 7
    (&kernelContext_59)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_59)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_59)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_59)->scene_0 = scene_1;

#line 7
    (&kernelContext_59)->lights_0 = lights_1;

#line 7
    (&kernelContext_59)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_59)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_59)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_59)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_59)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_59)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_59)->pixelStats_0 = pixelStats_1;

#line 7
    (&kernelContext_59)->accum_0 = accum_1;

    uint d_9 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_9)))
    {

#line 12
        return;
    }

#line 12
    uint _S752 = queuedPath_0(i_8, d_9, &kernelContext_59);

#line 12
    PathState_0 _S753 = loadPath_0(_S752, d_9, &kernelContext_59);

    thread PathState_0 st_5 = _S753;
    thread Hit_0 h_16;
    uint _S754 = 4U * _S752;

#line 16
    (&h_16)->hit_0 = (*((&kernelContext_59)->hits_0+_S754)) != 0U;
    (&h_16)->inst_4 = *((&kernelContext_59)->hits_0+(_S754 + 1U));
    (&h_16)->prim_2 = *((&kernelContext_59)->hits_0+(_S754 + 2U));
    (&h_16)->t_3 = (as_type<float>((*((&kernelContext_59)->hits_0+(_S754 + 3U)))));
    (&h_16)->bary_2 = float2(0.0f) ;
    (&h_16)->hasBary_0 = false;
    uint _S755 = (&kernelContext_59)->params_0[int(6)];

#line 22
    thread Hit_0 _S756 = h_16;

#line 22
    bool _S757 = shadePath_0(&st_5, &_S756, d_9, _S752, _S755, &kernelContext_59);

#line 22
    bool _S758;

#line 22
    if(_S757)
    {

#line 22
        _S758 = (d_9 + 1U) < ((&kernelContext_59)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S758 = false;

#line 22
    }

#line 22
    if(_S758)
    {

#line 22
        thread PathState_0 _S759 = st_5;

#line 22
        storePath_0(&_S759, _S752, &kernelContext_59);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_59)->counts_0+(d_9 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_59)->queueOut_0+slot_3) = _S752;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S760 = st_5;

#line 22
        finishPath_0(&_S760, _S752, &kernelContext_59);

#line 22
    }

#line 31
    return;
}

