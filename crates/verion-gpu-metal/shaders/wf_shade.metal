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


#line 96 "shaders/include/wf_state.slang"
uint queuedPath_0(uint i_0, uint depth_0, KernelContext_0 thread* kernelContext_0)
{

#line 96
    bool _S1;

#line 96
    if(depth_0 == 0U)
    {

#line 96
        _S1 = kernelContext_0->params_0[int(32)] == 0U;

#line 96
    }
    else
    {

#line 96
        _S1 = false;

#line 96
    }

#line 96
    uint _S2;

#line 96
    if(_S1)
    {

#line 96
        _S2 = i_0;

#line 96
    }
    else
    {

#line 96
        _S2 = kernelContext_0->queueIn_0[i_0];

#line 96
    }

#line 96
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


#line 817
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

#line 826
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


#line 653
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 786
struct PathState_0
{
    float3 org_0;
    float3 dir_0;
    float3 thr_0;
    uint rng_0;
    uint cls_0;
    int chan_0;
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


#line 837
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 841
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 842
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 842
    }
    else
    {

#line 842
        fullW_0 = w_1;

#line 842
    }

#line 842
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 843
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 843
    }
    else
    {

#line 843
        fullH_0 = h_0;

#line 843
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 849
    float _S7 = pf_0(2U, kernelContext_2);

#line 849
    float _S8 = pf_0(105U, kernelContext_2);

#line 849
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 851
        float _S9 = pf_0(105U, kernelContext_2);

#line 851
        pixelAspect_0 = _S9;

#line 851
    }
    else
    {

#line 851
        pixelAspect_0 = 1.0f;

#line 851
    }
    float _S10 = float(fullW_0);

#line 852
    float _S11 = float(fullH_0);

#line 852
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 853
    float _S13 = pf_0(39U, kernelContext_2);

#line 853
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 854
    float _S15 = pf_0(40U, kernelContext_2);

#line 854
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 855
    float3 lens_0;
    if(isOrtho_0)
    {

#line 856
        lens_0 = float3(u_0, v_1, 0.0f);

#line 856
    }
    else
    {

#line 856
        lens_0 = float3(0.0f) ;

#line 856
    }

#line 856
    float _S16 = pf_0(3U, kernelContext_2);

#line 856
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 862
        float _S18 = pf_0(104U, kernelContext_2);

#line 862
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 863
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 867
            lens_0 = lens_1;

#line 867
            dc_0 = _S20;

#line 863
        }
        else
        {

#line 871
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 871
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 873
            lens_0 = lens_2;

#line 873
            dc_0 = _S23;

#line 863
        }

#line 859
    }
    else
    {

#line 878
        if(isOrtho_0)
        {

#line 878
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 878
        }
        else
        {

#line 878
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 878
        }

#line 859
    }

#line 880
    thread PathState_0 s_1;

#line 880
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 884
        float st_0 = _S25 * _S24;

#line 884
        float _S26 = pf_0(9U, kernelContext_2);

#line 884
        float _S27 = pf_0(13U, kernelContext_2);

#line 884
        float _S28 = pf_0(17U, kernelContext_2);

#line 891
        float3 _S29 = float3(_S26, _S27, _S28);

#line 891
        float _S30 = pf_0(87U, kernelContext_2);

#line 891
        float _S31 = pf_0(91U, kernelContext_2);

#line 891
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 890
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 890
        float _S34 = pf_0(10U, kernelContext_2);

#line 890
        float _S35 = pf_0(14U, kernelContext_2);

#line 890
        float _S36 = pf_0(18U, kernelContext_2);

#line 896
        float3 _S37 = float3(_S34, _S35, _S36);

#line 896
        float _S38 = pf_0(88U, kernelContext_2);

#line 896
        float _S39 = pf_0(92U, kernelContext_2);

#line 896
        float _S40 = pf_0(96U, kernelContext_2);

#line 895
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 895
        float _S41 = pf_0(11U, kernelContext_2);

#line 895
        float _S42 = pf_0(15U, kernelContext_2);

#line 895
        float _S43 = pf_0(19U, kernelContext_2);

#line 901
        float3 _S44 = float3(_S41, _S42, _S43);

#line 901
        float _S45 = pf_0(89U, kernelContext_2);

#line 901
        float _S46 = pf_0(93U, kernelContext_2);

#line 901
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 882
    }
    else
    {

#line 882
        uint r_1 = 0U;

#line 913
        for(;;)
        {

#line 913
            if(r_1 < 3U)
            {
            }
            else
            {

#line 913
                break;
            }
            uint _S48 = 4U * r_1;

#line 915
            uint _S49 = 8U + _S48;

#line 915
            uint _S50 = 9U + _S48;

#line 915
            uint _S51 = 10U + _S48;

#line 915
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

#line 913
            r_1 = r_1 + 1U;

#line 913
        }

#line 918
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 882
    }

#line 920
    (&s_1)->thr_0 = float3(1.0f) ;
    (&s_1)->rng_0 = (&rng_1)->state_1;
    (&s_1)->cls_0 = 0U;
    (&s_1)->chan_0 = int(-1);
    (&s_1)->pathLen_0 = 0.0f;
    (&s_1)->misPrev_0 = false;
    (&s_1)->restir_1 = false;
    (&s_1)->gi_0 = false;
    (&s_1)->qPrev_0 = 0.0f;
    (&s_1)->prevInst_0 = 0U;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S52 = float3(0.0f) ;

#line 932
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 932
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 932
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 932
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 932
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 932
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 2581
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2581
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2581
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


#line 58
PathState_0 loadPath_0(uint p_2, uint depth_1, KernelContext_0 thread* kernelContext_7)
{
    if(depth_1 == 0U)
    {

#line 61
        uint _S58 = p_2 % kernelContext_7->params_0[int(0)];

#line 61
        uint _S59 = p_2 / kernelContext_7->params_0[int(0)];

#line 61
        PathState_0 _S60 = generatePath_0(_S58, _S59, kernelContext_7);

#line 61
        return _S60;
    }

#line 61
    uint _S61 = pathCount_0(kernelContext_7);

    thread PathState_0 s_2;

#line 63
    float3 _S62 = get3_0(0U, p_2, kernelContext_7);
    (&s_2)->org_0 = _S62;

#line 64
    float3 _S63 = get3_0(3U, p_2, kernelContext_7);
    (&s_2)->dir_0 = _S63;

#line 65
    float3 _S64 = get3_0(6U, p_2, kernelContext_7);
    (&s_2)->thr_0 = _S64;
    (&s_2)->rng_0 = *(kernelContext_7->state_0+(9U * _S61 + p_2));
    uint device* _S65 = kernelContext_7->state_0+(10U * _S61 + p_2);
    (&s_2)->cls_0 = (*_S65) & 3U;
    (&s_2)->chan_0 = int(((*_S65) >> 2U) & 3U) - int(1);
    (&s_2)->misPrev_0 = ((*_S65) & 16U) != 0U;
    (&s_2)->restir_1 = ((*_S65) & 32U) != 0U;
    (&s_2)->gi_0 = ((*_S65) & 64U) != 0U;
    (&s_2)->prevInst_0 = (*_S65) >> 8U;

#line 74
    float _S66 = getF_0(11U, p_2, kernelContext_7);
    (&s_2)->pathLen_0 = _S66;

#line 75
    float _S67 = getF_0(12U, p_2, kernelContext_7);
    (&s_2)->qPrev_0 = _S67;
    float3 _S68 = float3(0.0f) ;

#line 77
    (&(&s_2)->parts_0)->total_0 = _S68;

#line 77
    (&(&s_2)->parts_0)->directDiffuse_0 = _S68;

#line 77
    (&(&s_2)->parts_0)->indirectDiffuse_0 = _S68;

#line 77
    (&(&s_2)->parts_0)->specular_0 = _S68;

#line 77
    (&(&s_2)->parts_0)->transmission_0 = _S68;

#line 77
    (&(&s_2)->parts_0)->emission_0 = _S68;

#line 77
    float3 _S69 = get3_0(13U, p_2, kernelContext_7);
    (&(&s_2)->parts_0)->total_0 = _S69;
    (&s_2)->visLit_0 = 0.0f;
    (&s_2)->visTotal_0 = 0.0f;
    if(kernelContext_7->params_0[int(28)] != 0U)
    {

#line 81
        float3 _S70 = get3_0(16U, p_2, kernelContext_7);

        (&(&s_2)->parts_0)->directDiffuse_0 = _S70;

#line 83
        float3 _S71 = get3_0(19U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->indirectDiffuse_0 = _S71;

#line 84
        float3 _S72 = get3_0(22U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->specular_0 = _S72;

#line 85
        float3 _S73 = get3_0(25U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->transmission_0 = _S73;

#line 86
        float3 _S74 = get3_0(28U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->emission_0 = _S74;

#line 87
        float _S75 = getF_0(31U, p_2, kernelContext_7);
        (&s_2)->visLit_0 = _S75;

#line 88
        float _S76 = getF_0(32U, p_2, kernelContext_7);
        (&s_2)->visTotal_0 = _S76;

#line 81
    }

#line 91
    return s_2;
}


#line 69 "shaders/include/pt_core.slang"
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1213
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1213
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1601
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S77 = (as_type<float>((0U)));

#line 1604
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S77;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S77;
    return;
}


#line 129
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 131
    bool _S78;
    if(depth_2 > 0U)
    {

#line 132
        _S78 = limit_0 > 0.0f;

#line 132
    }
    else
    {

#line 132
        _S78 = false;

#line 132
    }

#line 132
    float3 _S79;

#line 132
    if(_S78)
    {
        float _S80 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S80 > limit_0)
        {

#line 135
            _S79 = c_0 * float3((limit_0 / _S80)) ;

#line 135
        }
        else
        {

#line 135
            _S79 = c_0;

#line 135
        }

#line 132
    }
    else
    {

#line 132
        _S79 = c_0;

#line 132
    }

#line 138
    return _S79;
}


#line 692
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 695
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 694
    }
    else
    {

#line 696
        if(cls_1 == 0U)
        {

#line 697
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 696
        }
        else
        {

#line 698
            if(cls_1 == 1U)
            {

#line 699
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 698
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 698
            }

#line 696
        }

#line 694
    }

#line 702
    return;
}


#line 663
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 663
    float3 _S81 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S81;
    if(lightingCompiled_0)
    {

#line 668
        Parts_file_0(this_2, depth_4, cls_2, _S81);

#line 667
    }

    return;
}


#line 336
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_11)
{

#line 336
    bool _S82;

    if(any(isnan(rad_0)))
    {

#line 338
        _S82 = true;

#line 338
    }
    else
    {

#line 338
        _S82 = any(isinf(rad_0));

#line 338
    }

#line 338
    if(_S82)
    {

#line 339
        return;
    }

#line 340
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S83 = kernelContext_11->lighting_0+o_0;

#line 341
    *_S83 = *_S83 + rad_0.x;
    float device* _S84 = kernelContext_11->lighting_0+(o_0 + 1U);

#line 342
    *_S84 = *_S84 + rad_0.y;
    float device* _S85 = kernelContext_11->lighting_0+(o_0 + 2U);

#line 343
    *_S85 = *_S85 + rad_0.z;
    return;
}


#line 397
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_12)
{
    uint w_2 = kernelContext_12->params_0[int(24)];
    uint h_1 = kernelContext_12->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_1)), h_1 - 1U);
    return;
}


#line 390
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_13)
{
    uint o_1 = 3U * (j_1 * kernelContext_13->params_0[int(24)] + i_3);
    return float3(kernelContext_13->envPixels_0[o_1], kernelContext_13->envPixels_0[o_1 + 1U], kernelContext_13->envPixels_0[o_1 + 2U]);
}


#line 303
float lum_0(float3 c_3)
{

#line 303
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 441
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 443
    thread uint j_2;

#line 443
    envCoords_0(d_1, &i_4, &j_2, kernelContext_14);

#line 443
    float3 _S86 = envTexel_0(i_4, j_2, kernelContext_14);

    float _S87 = lum_0(_S86);

#line 445
    float _S88 = pf_0(26U, kernelContext_14);

#line 445
    return _S87 * _S88;
}


#line 416
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_2 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S89 = h_2 - 1U;

#line 423
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S89));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S90 = int(w_3);

#line 428
    int _S91 = i0_0 % _S90;

#line 428
    int _S92 = (_S91 + _S90) % _S90;

#line 428
    uint x0_0 = uint(_S92);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S89)));
    uint _S93 = min(y0_0 + 1U, _S89);

#line 431
    float3 _S94 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 431
    float3 _S95 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 431
    float3 _S96 = envTexel_0(x0_0, _S93, kernelContext_15);

#line 431
    float3 _S97 = envTexel_0(x1_0, _S93, kernelContext_15);

#line 436
    float3 _S98 = float3(tx_0) ;

#line 436
    return mix(mix(_S94, _S95, _S98), mix(_S96, _S97, _S98), float3(ty_0) );
}


#line 407
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_16)
{
    thread uint i_5;

#line 409
    thread uint j_3;

#line 409
    envCoords_0(d_3, &i_5, &j_3, kernelContext_16);

#line 409
    float3 _S99 = envTexel_0(i_5, j_3, kernelContext_16);

    return _S99;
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
    uint _S100 = 3U * v_3;

#line 155
    return float3(kernelContext_18->positions_0[_S100], kernelContext_18->positions_0[_S100 + 1U], kernelContext_18->positions_0[_S100 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_3)
{
    return float3(dot(xf_1->r0_0.xyz, p_3) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_3) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_3) + xf_1->r2_0.w);
}


#line 472
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_19)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_19->texInfo_0[ti_0 + 1U], kernelContext_19->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_19->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_19->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 728
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_20)
{
    uint _S101 = instIdx_0 * 16U;

#line 730
    uint mi_0 = kernelContext_20->instances_0[_S101 + 2U] * 44U;
    float op_0 = kernelContext_20->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_20->materials_0[mi_0 + 23U]);

#line 732
    bool _S102;
    if(tex_1 > 0U)
    {

#line 733
        _S102 = op_0 > 0.0f;

#line 733
    }
    else
    {

#line 733
        _S102 = false;

#line 733
    }

#line 733
    float op_1;

#line 733
    if(_S102)
    {
        uint tri_0 = kernelContext_20->instances_0[_S101 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_20->instances_0[_S101];
        float2 uv0_0 = float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0) + 1U]);
        uint _S103 = tri_0 + 1U;
        uint _S104 = tri_0 + 2U;

#line 739
        float3 _S105 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S103] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S103] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S104] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S104] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_20);

#line 739
        op_1 = op_0 * _S105.x;

#line 733
    }
    else
    {

#line 733
        op_1 = op_0;

#line 733
    }

#line 742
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


#line 747 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_21)
{
    bool _S106 = kernelContext_21->params_0[int(81)] == 0U;

#line 749
    uint layer_0 = 0U;

#line 749
    float3 _S107 = o_2;

#line 749
    float _S108 = tmax_0;
    for(;;)
    {

#line 750
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 750
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S107;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S108;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_21->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 759
            bool _S109 = ((&q_1)->next());

#line 759
            if(_S109)
            {
            }
            else
            {

#line 759
                break;
            }

#line 759
        }
        uint _S110 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 760
        if(_S110 != 1U)
        {

#line 761
            return false;
        }

#line 762
        if(_S106)
        {

#line 763
            return true;
        }

#line 764
        uint _S111 = ((&q_1)->get_committed_instance_id());

#line 764
        uint _S112 = ((&q_1)->get_committed_primitive_id());

#line 764
        float2 _S113 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 764
        float _S114 = opacityAt_0(_S111, _S112, _S113, kernelContext_21);
        if(_S114 >= 1.0f)
        {

#line 766
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S107.x))) * 73856093U) ^ ((as_type<uint>((_S107.y))) * 19349663U)) ^ ((as_type<uint>((_S107.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S114)
        {

#line 775
            return true;
        }

#line 776
        float _S115 = ((&q_1)->get_committed_distance());

#line 776
        float adv_0 = _S115 + 9.9999997473787516e-05f;
        float3 _S116 = _S107 + d_4 * float3(adv_0) ;
        float _S117 = _S108 - adv_0;
        if(_S117 <= 0.0f)
        {

#line 780
            return false;
        }

#line 750
        layer_0 = layer_0 + 1U;

#line 750
        _S107 = _S116;

#line 750
        _S108 = _S117;

#line 750
    }

#line 782
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_4, float3 ng_0, float rayT_0)
{

    return p_4 + ng_0 * float3(max(max(max(abs(p_4.x), abs(p_4.y)), max(abs(p_4.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1214 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1214
    return pixel_4 * 80U + 56U;
}


#line 216
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_22)
{

#line 216
    uint _S118 = 3U * v_4;

#line 216
    return float3(kernelContext_22->vnormals_0[_S118], kernelContext_22->vnormals_0[_S118 + 1U], kernelContext_22->vnormals_0[_S118 + 2U]);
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
    float3 _S119 = xf_2->r1_0.xyz;

#line 190
    float3 _S120 = xf_2->r2_0.xyz;

#line 190
    float3 c0_1 = cross(_S119, _S120);
    float3 _S121 = xf_2->r0_0.xyz;

#line 191
    float s_3;

#line 191
    if((dot(_S121, c0_1)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_3)  * cross(_S120, _S121);
    (&nx_0)->c2_0 = float3(s_3)  * cross(_S121, _S119);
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
    float3 _S122 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S122), 0.0f))  * _S122;
}

float3 shadingPointOffset_0(float3 p_5, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S123 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S124 = float3(b1_0) ;

#line 20
    float3 _S125 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S123 * n0_0 + _S124 * n1_0 + _S125 * n2_0, ng_1)) < 0.0f)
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
    return p_5 + _S123 * terminatorLift_0(p_5 - p0_0, float3(s_4)  * n0_0) + _S124 * terminatorLift_0(p_5 - p1_0, float3(s_4)  * n1_0) + _S125 * terminatorLift_0(p_5 - p2_0, float3(s_4)  * n2_0);
}


#line 317 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_23)
{

#line 317
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 20U + 5888U + 2U * inst_0 + 1U];
}


#line 316
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_24)
{

#line 316
    return kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 20U + 5888U + 2U * inst_1];
}


uint emitterLightGroup_0(float packed_0)
{

#line 320
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 321
float emitterSpreadCos_0(float packed_1)
{

#line 321
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 328
        return 1.0f;
    }

#line 329
    if(cosOut_0 <= cosHalf_0)
    {

#line 330
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 272
void basis_0(float3 n_2, float3 thread* t_0, float3 thread* b_0)
{

#line 272
    float3 a_1;

    if((abs(n_2.x)) > 0.89999997615814209f)
    {

#line 274
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 274
    }
    else
    {

#line 274
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 274
    }
    float3 _S126 = normalize(cross(n_2, a_1));

#line 275
    *b_0 = _S126;
    *t_0 = cross(_S126, n_2);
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
    float _S127 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S127) / (cosi_0 + _S127);
    float _S128 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S128 - cost_0) / (_S128 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 314
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_25)
{

#line 314
    return (as_type<float>((kernelContext_25->lights_0[kernelContext_25->params_0[int(5)] * 20U + i_6])));
}


#line 512
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_26)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S129 = min(uint(x_1), 30U);
    uint _S130 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S129);
    float fy_1 = y_0 - float(_S130);
    uint _S131 = _S130 * 32U + _S129;

#line 520
    float _S132 = albedoAt_0(_S131, kernelContext_26);

#line 520
    float _S133 = albedoAt_0(_S131 + 1U, kernelContext_26);

#line 520
    float a_2 = mix(_S132, _S133, fx_1);
    uint _S134 = (_S130 + 1U) * 32U + _S129;

#line 521
    float _S135 = albedoAt_0(_S134, kernelContext_26);

#line 521
    float _S136 = albedoAt_0(_S134 + 1U, kernelContext_26);
    return mix(a_2, mix(_S135, _S136, fx_1), fy_1);
}


#line 539
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_27)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S137 = min(uint(x_2), 14U);
    uint _S138 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S139 = x_2 - float(_S137);
    float _S140 = y_1 - float(_S138);
    float fz_0 = z_0 - float(z0_0);

#line 549
    uint k_0;
    if(outside_0)
    {

#line 550
        k_0 = 0U;

#line 550
    }
    else
    {

#line 550
        k_0 = 9U;

#line 550
    }

#line 550
    uint _S141 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 551
    k_0 = 0U;
    for(;;)
    {

#line 552
        if(k_0 < 2U)
        {
        }
        else
        {

#line 552
            break;
        }

        uint _S142 = 1280U + (_S141 + ((z0_0 + k_0) * 16U + _S138) * 16U + _S137);

#line 555
        float _S143 = albedoAt_0(_S142, kernelContext_27);

#line 555
        float _S144 = albedoAt_0(_S142 + 1U, kernelContext_27);

#line 555
        float a_3 = mix(_S143, _S144, _S139);
        uint _S145 = _S142 + 16U;

#line 556
        float _S146 = albedoAt_0(_S145, kernelContext_27);

#line 556
        float _S147 = albedoAt_0(_S145 + 1U, kernelContext_27);
        c_4[k_0] = mix(a_3, mix(_S146, _S147, _S139), _S140);

#line 552
        k_0 = k_0 + 1U;

#line 552
    }

#line 559
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_28)
{
    float x_3 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_2) * 15.0f;
    uint _S148 = min(uint(x_3), 14U);
    uint _S149 = min(uint(y_2), 14U);
    float fx_2 = x_3 - float(_S148);
    float fy_2 = y_2 - float(_S149);
    uint _S150 = 1024U + _S149 * 16U + _S148;

#line 571
    float _S151 = albedoAt_0(_S150, kernelContext_28);

#line 571
    float _S152 = albedoAt_0(_S150 + 1U, kernelContext_28);

#line 571
    float a_4 = mix(_S151, _S152, fx_2);
    uint _S153 = 1024U + (_S149 + 1U) * 16U + _S148;

#line 572
    float _S154 = albedoAt_0(_S153, kernelContext_28);

#line 572
    float _S155 = albedoAt_0(_S153 + 1U, kernelContext_28);
    return mix(a_4, mix(_S154, _S155, fx_2), fy_2);
}


#line 218
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 204
float3 transformPoint_0(uint base_1, float3 p_6, KernelContext_0 thread* kernelContext_29)
{

#line 204
    InstXform_0 _S156 = loadInstXform_0(base_1, kernelContext_29);

#line 204
    thread InstXform_0 _S157 = _S156;

#line 204
    float3 _S158 = xformPoint_0(&_S157, p_6);

    return _S158;
}


#line 990
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_30)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_30->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_30->instances_0[inst_2];
    uint _S159 = inst_2 + 4U;

#line 995
    float3 _S160 = vertexPos_0(kernelContext_30->indices_0[tri_1] + vo_1, kernelContext_30);

#line 995
    float3 _S161 = transformPoint_0(_S159, _S160, kernelContext_30);

#line 995
    float3 _S162 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 1U] + vo_1, kernelContext_30);

#line 995
    float3 _S163 = transformPoint_0(_S159, _S162, kernelContext_30);

#line 995
    float3 _S164 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 2U] + vo_1, kernelContext_30);

#line 995
    float3 _S165 = transformPoint_0(_S159, _S164, kernelContext_30);


    float3 c_5 = cross(_S163 - _S161, _S165 - _S161);
    float l2_0 = dot(c_5, c_5);

#line 999
    float3 _S166;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1000
        _S166 = c_5 * float3(rsqrt(l2_0)) ;

#line 1000
    }
    else
    {

#line 1000
        _S166 = float3(0.0f, 1.0f, 0.0f);

#line 1000
    }

#line 1000
    return _S166;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_31)
{

#line 1018
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1021
    uint hop_0 = 0U;

#line 1021
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1022
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1022
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1026
            return false;
        }

#line 1027
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_31->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1034
            bool _S167 = ((&q_2)->next());

#line 1034
            if(_S167)
            {
            }
            else
            {

#line 1034
                break;
            }

#line 1034
        }
        uint _S168 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 1035
        if(_S168 != 1U)
        {

#line 1036
            return false;
        }

#line 1037
        float dt_0 = ((&q_2)->get_committed_distance());
        uint _S169 = ((&q_2)->get_committed_instance_id());

#line 1038
        if(_S169 == targetInst_0)
        {
            uint prim_1 = ((&q_2)->get_committed_primitive_id());

#line 1040
            float3 _S170 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_31);

            if((dot(rd_0, _S170)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S170;
                *exitPrim_0 = prim_1;
                float2 _S171 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 1047
                *exitBary_0 = _S171;
                return true;
            }

#line 1038
        }

#line 1051
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1022
        hop_0 = hop_0 + 1U;

#line 1022
        walked_0 = walked_1;

#line 1022
    }

#line 1053
    return false;
}


#line 211
float3 transformNormal_0(uint base_2, float3 n_3, KernelContext_0 thread* kernelContext_32)
{

#line 211
    InstXform_0 _S172 = loadInstXform_0(base_2, kernelContext_32);

#line 211
    thread InstXform_0 _S173 = _S172;

#line 211
    NormalXform_0 _S174 = makeNormalXform_0(&_S173);

#line 211
    thread NormalXform_0 _S175 = _S174;

#line 211
    float3 _S176 = xformNormal_0(&_S175, n_3);

    return _S176;
}


#line 1058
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

#line 1068
    float3 _S177 = vertexNormal_0(i0_1, kernelContext_33);
    float3 _S178 = float3(b0_0)  * _S177;

#line 1069
    float3 _S179 = vertexNormal_0(i1_0, kernelContext_33);

#line 1069
    float3 _S180 = _S178 + float3(b1_1)  * _S179;

#line 1069
    float3 _S181 = vertexNormal_0(i2_0, kernelContext_33);

#line 1069
    float3 nsObj_0 = _S180 + float3(b2_1)  * _S181;

#line 1069
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1071
        float3 _S182 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_33);

        float3 ns_1 = normalize(_S182);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1074
            ns_0 = - ns_1;

#line 1074
        }
        else
        {

#line 1074
            ns_0 = ns_1;

#line 1074
        }

#line 1071
    }
    else
    {

#line 1071
        ns_0 = ngOut_0;

#line 1071
    }

#line 1077
    uint mi_1 = kernelContext_33->instances_0[inst_3 + 2U] * 44U;
    uint texNm_0 = uint(kernelContext_33->materials_0[mi_1 + 13U]);

#line 1078
    bool _S183;
    if(texNm_0 > 0U)
    {

#line 1079
        _S183 = bumpWeight_0 > 0.0099999997764825821f;

#line 1079
    }
    else
    {

#line 1079
        _S183 = false;

#line 1079
    }

#line 1079
    if(_S183)
    {
        uint _S184 = inst_3 + 4U;

#line 1081
        float3 _S185 = vertexPos_0(i0_1, kernelContext_33);

#line 1081
        float3 _S186 = transformPoint_0(_S184, _S185, kernelContext_33);

#line 1081
        float3 _S187 = vertexPos_0(i1_0, kernelContext_33);

#line 1081
        float3 _S188 = transformPoint_0(_S184, _S187, kernelContext_33);

#line 1081
        float3 _S189 = vertexPos_0(i2_0, kernelContext_33);

#line 1081
        float3 _S190 = transformPoint_0(_S184, _S189, kernelContext_33);


        float3 e1_0 = _S188 - _S186;
        float3 e2_0 = _S190 - _S186;
        uint _S191 = 8U * i0_1;

#line 1086
        float2 uv0_1 = float2(kernelContext_33->uvs_0[_S191], kernelContext_33->uvs_0[_S191 + 1U]);
        uint _S192 = 8U * i1_0;
        uint _S193 = 8U * i2_0;
        float2 _S194 = float2(kernelContext_33->uvs_0[_S192], kernelContext_33->uvs_0[_S192 + 1U]) - uv0_1;

#line 1089
        float2 _S195 = float2(kernelContext_33->uvs_0[_S193], kernelContext_33->uvs_0[_S193 + 1U]) - uv0_1;

#line 1089
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S194 + float2(b2_1)  * _S195;


        float _S196 = _S194.x;

#line 1092
        float _S197 = _S195.y;

#line 1092
        float _S198 = _S195.x;

#line 1092
        float _S199 = _S194.y;

#line 1092
        float det_0 = _S196 * _S197 - _S198 * _S199;

#line 1092
        float3 _S200 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S197)  - e2_0 * float3(_S199) ) / _S200;
        float3 dPdv_0 = (e2_0 * float3(_S196)  - e1_0 * float3(_S198) ) / _S200;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1096
            _S183 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1096
        }
        else
        {

#line 1096
            _S183 = false;

#line 1096
        }

#line 1096
        if(_S183)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1099
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1100
                bt_1 = - bt_0;

#line 1100
            }
            else
            {

#line 1100
                bt_1 = bt_0;

#line 1100
            }

#line 1100
            float3 _S201 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_33);

            float3 nt_0 = _S201 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_33->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1103
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1096
        }

#line 1079
    }

#line 1107
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1107
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1107
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_34)
{

#line 1127
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S202 = float3(1.0f) ;

#line 1130
    *rwThr_0 = _S202;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1131
    float3 _S203 = float3(1.0f) ;

    float3 sssAlpha_0 = _S203 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S204 = float3(9.9999997473787516e-05f) ;
    float3 _S205 = _S203 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S202 - sssAlpha_0), _S204)), float3(0.18000000715255737f) , _S202), _S204);


    float _S206 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S207 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S208 = - ngIn_0;

#line 1144
    thread float3 tIn_0;

#line 1144
    thread float3 bIn_0;
    basis_0(_S208, &tIn_0, &bIn_0);
    float _S209 = Rng_next_0(rng_2);

#line 1146
    float _S210 = Rng_next_0(rng_2);

#line 1146
    float3 dLoc_0 = cosineLocal_0(_S209, _S210);

#line 1146
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S208);

#line 1146
    uint step_0 = 0U;

#line 1146
    float3 pos_0 = _S207;


    for(;;)
    {

#line 1149
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1149
            break;
        }
        float3 _S211 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S211.x + _S211.y + _S211.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1154
            return false;
        }

#line 1155
        float3 cpdf_0 = _S211 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S212 = cpdf_0.x;

#line 1157
        uint ch_0;

#line 1157
        if(uc_0 < _S212)
        {

#line 1157
            ch_0 = 0U;

#line 1157
        }
        else
        {

#line 1157
            if(uc_0 < (_S212 + cpdf_0.y))
            {

#line 1157
                ch_0 = 1U;

#line 1157
            }
            else
            {

#line 1157
                ch_0 = 2U;

#line 1157
            }

#line 1157
        }

        float _S213 = Rng_next_0(rng_2);

#line 1159
        float tStep_0 = - log(max(1.0f - _S213, 9.99999997475242708e-07f)) / _S205[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1164
        bool _S214 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_34);
        if(_S214)
        {
            float3 tr_0 = exp(- _S205 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1170
                return false;
            }

#line 1171
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1173
            float3 _S215 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S206, kernelContext_34);
            *nExitShade_0 = _S215;
            return true;
        }

#line 1175
        float3 _S216 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S216;
        float3 tr_1 = exp(- _S205 * _S216);
        float pdfScat_0 = dot(cpdf_0, _S205 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1182
            return false;
        }

#line 1183
        *rwThr_0 = *rwThr_0 * (_S205 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S217 = Rng_next_0(rng_2);

#line 1186
        float cosT_0 = 1.0f - 2.0f * _S217;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S218 = Rng_next_0(rng_2);

#line 1188
        float phi_1 = 6.2831854820251465f * _S218;
        float3 _S219 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S220 = Rng_next_0(rng_2);

#line 1195
            if(_S220 > pr_0)
            {

#line 1196
                return false;
            }

#line 1197
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1192
        }

#line 1149
        uint _S221 = step_0 + 1U;

#line 1149
        rd_1 = _S219;

#line 1149
        step_0 = _S221;

#line 1149
        pos_0 = pos_1;

#line 1149
    }

#line 1200
    return false;
}


#line 63
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 147
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_35)
{
    uint w_4 = kernelContext_35->params_0[int(0)];
    uint _S222 = pixel_5 / w_4;

#line 150
    uint _S223 = _S222 * 32U / kernelContext_35->params_0[int(1)];

#line 150
    uint _S224 = _S223 * 32U;

#line 150
    uint _S225 = pixel_5 % w_4;

#line 150
    uint _S226 = _S225 * 32U / w_4;

#line 150
    uint tile_0 = _S224 + _S226;
    return ((kernelContext_35->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 348
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_36)
{
    float _S227 = dot(d_6, float3((as_type<float>((kernelContext_36->lights_0[po_0]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 2U])))));
    float _S228 = dot(d_6, float3((as_type<float>((kernelContext_36->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_36->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 353
    float ph_0;
    if((abs(_S227) + abs(_S228)) > 1.00000001168609742e-07f)
    {

#line 354
        ph_0 = degrees_0(atan2(_S228, _S227));

#line 354
    }
    else
    {

#line 354
        ph_0 = 0.0f;

#line 354
    }
    if(ph_0 < 0.0f)
    {

#line 355
        ph_0 = ph_0 + 360.0f;

#line 355
    }

    uint _S229 = min(uint(th_0), 179U);
    uint _S230 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S229);

    uint t_1 = po_0 + 9U;
    uint _S231 = t_1 + _S230 * 181U + _S229;
    uint _S232 = t_1 + (_S230 + 1U) * 181U + _S229;
    return mix(mix((as_type<float>((kernelContext_36->lights_0[_S231]))), (as_type<float>((kernelContext_36->lights_0[_S231 + 1U]))), ft_0), mix((as_type<float>((kernelContext_36->lights_0[_S232]))), (as_type<float>((kernelContext_36->lights_0[_S232 + 1U]))), ft_0), ph_0 - float(_S230));
}


#line 245
float DAniso_0(float3 h_6, float ax_0, float ay_0)
{
    float hx_0 = h_6.x / ax_0;
    float hy_0 = h_6.y / ay_0;
    float _S233 = h_6.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S233 * _S233;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S234 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S235 = v_5.x;

#line 235
    float _S236 = v_5.y;

#line 235
    return 2.0f * _S234 / (_S234 + sqrt(ax_1 * ax_1 * _S235 * _S235 + ay_1 * ay_1 * _S236 * _S236 + _S234 * _S234));
}


#line 253
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 482
struct Surface_0
{
    float3 albedo_1;
    float metallic_0;
    float alpha_1;
    float alphaX_0;
    float alphaY_0;
    float transmission_1;
    float ior_1;
    float eta_1;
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
};


#line 529
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_37)
{
    if(kernelContext_37->params_0[int(29)] == 0U)
    {

#line 532
        return float3(1.0f) ;
    }

#line 532
    float3 _S237 = s_5->albedo_1;

#line 532
    float _S238 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_5->alphaX_0 * s_5->alphaX_0 + s_5->alphaY_0 * s_5->alphaY_0)), kernelContext_37);

    return float3(1.0f)  + _S237 * float3((1.0f / max(_S238, 0.05000000074505806f) - 1.0f)) ;
}


#line 578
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


#line 504
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 588
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_38)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S239 = max(dot(woL_0, hh_0), 0.0f);

    float _S240 = woL_0.z;

#line 593
    float _S241 = 4.0f * _S240;

#line 593
    float core_0 = DAniso_0(hh_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(woL_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(wiL_0, s_6->alphaX_0, s_6->alphaY_0) / _S241;

#line 593
    float _S242 = s_6->transmission_1;

    thread Lobes_0 l_1;

#line 595
    float _S243 = s_6->metallic_0;

#line 595
    float3 _S244 = s_6->albedo_1;
    float3 _S245 = float3(s_6->metallic_0)  * schlick_0(s_6->albedo_1, _S239);

#line 596
    float3 _S246 = multiscatterFactor_0(s_6, _S240, kernelContext_38);
    float _S247 = 1.0f - _S243;

#line 597
    float _S248 = 1.0f - _S242;

#line 596
    (&l_1)->specular_1 = _S245 * _S246 * float3(core_0)  + float3((_S247 * (_S242 * fresnelDielectric_0(_S239, s_6->eta_1) * s_6->tComp_0 + _S248 * fresnelDielectric_0(_S239, s_6->ior_1)) * core_0)) ;

    float _S249 = wiL_0.z;

#line 598
    (&l_1)->diffuse_0 = float3((_S247 * _S248 * (1.0f - s_6->fSelEval_0)))  * _S244 * float3((_S249 / 3.1415927410125732f)) ;

#line 598
    float _S250 = s_6->sheenP_0;

    if((s_6->sheenP_0) > 0.0f)
    {

#line 600
        float3 _S251 = float3((1.0f - _S250)) ;

        (&l_1)->specular_1 = _S251 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S240, _S249, hh_0.z, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S251;

#line 600
    }

#line 600
    float _S252 = s_6->coat_0;

#line 605
    if((s_6->coat_0) > 0.0f)
    {

#line 605
        float3 _S253 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_1 = _S253 * (&l_1)->specular_1 + float3((_S252 * fresnelDielectric_0(_S239, 1.5f) * (D_0(hh_0.z, s_6->coatAlpha_0) * G1_0(_S240, s_6->coatAlpha_0) * G1_0(_S249, s_6->coatAlpha_0) / _S241))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S253;

#line 605
    }

#line 612
    return l_1;
}


#line 672
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_39)
{
    if(depth_5 > 0U)
    {

#line 674
        float3 _S254 = clampIndirect_0(depth_5, c_7, kernelContext_39);


        this_3->total_0 = this_3->total_0 + _S254;
        if(lightingCompiled_0)
        {

#line 679
            Parts_file_0(this_3, depth_5, cls_3, _S254);

#line 678
        }

#line 674
    }
    else
    {

#line 683
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 684
        }

#line 674
    }

#line 690
    return;
}


#line 369
void addSlot_0(uint pixel_6, uint slot_0, float3 u_1, float3 s_7, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_40)
{

#line 369
    bool _S255;

    if(any(isnan(u_1)))
    {

#line 371
        _S255 = true;

#line 371
    }
    else
    {

#line 371
        _S255 = any(isinf(u_1));

#line 371
    }

#line 371
    if(_S255)
    {

#line 371
        _S255 = true;

#line 371
    }
    else
    {

#line 371
        _S255 = any(isnan(s_7));

#line 371
    }

#line 371
    if(_S255)
    {

#line 371
        _S255 = true;

#line 371
    }
    else
    {

#line 371
        _S255 = any(isinf(s_7));

#line 371
    }

#line 371
    if(_S255)
    {

#line 372
        return;
    }

#line 373
    uint o_3 = 89U * pixel_6 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_1);
    float wd_0 = w_5 + lum_0(s_7);
    float device* _S256 = kernelContext_40->lighting_0+o_3;

#line 376
    *_S256 = *_S256 + u_1.x;
    float device* _S257 = kernelContext_40->lighting_0+(o_3 + 1U);

#line 377
    *_S257 = *_S257 + u_1.y;
    float device* _S258 = kernelContext_40->lighting_0+(o_3 + 2U);

#line 378
    *_S258 = *_S258 + u_1.z;
    float device* _S259 = kernelContext_40->lighting_0+(o_3 + 3U);

#line 379
    *_S259 = *_S259 + w_5;
    float device* _S260 = kernelContext_40->lighting_0+(o_3 + 4U);

#line 380
    *_S260 = *_S260 + w_5 * r_5;
    float device* _S261 = kernelContext_40->lighting_0+(o_3 + 5U);

#line 381
    *_S261 = *_S261 + s_7.x;
    float device* _S262 = kernelContext_40->lighting_0+(o_3 + 6U);

#line 382
    *_S262 = *_S262 + s_7.y;
    float device* _S263 = kernelContext_40->lighting_0+(o_3 + 7U);

#line 383
    *_S263 = *_S263 + s_7.z;
    float device* _S264 = kernelContext_40->lighting_0+(o_3 + 8U);

#line 384
    *_S264 = *_S264 + wd_0 * wi_0.x;
    float device* _S265 = kernelContext_40->lighting_0+(o_3 + 9U);

#line 385
    *_S265 = *_S265 + wd_0 * wi_0.y;
    float device* _S266 = kernelContext_40->lighting_0+(o_3 + 10U);

#line 386
    *_S266 = *_S266 + wd_0 * wi_0.z;
    float device* _S267 = kernelContext_40->lighting_0+(o_3 + 11U);

#line 387
    *_S267 = *_S267 + wd_0 * lit_0;
    return;
}


#line 617
float3 evalTransmissive_0(const Surface_0 thread* s_8, float3 woL_1, float3 wiL_1)
{

#line 617
    float _S268 = s_8->transmission_1;

#line 617
    bool _S269;

    if((s_8->transmission_1) <= 0.0f)
    {

#line 619
        _S269 = true;

#line 619
    }
    else
    {

#line 619
        _S269 = (s_8->metallic_0) >= 1.0f;

#line 619
    }

#line 619
    if(_S269)
    {

#line 619
        _S269 = true;

#line 619
    }
    else
    {

#line 619
        _S269 = (s_8->alpha_1) < 0.0020000000949949026f;

#line 619
    }

#line 619
    if(_S269)
    {

#line 619
        _S269 = true;

#line 619
    }
    else
    {

#line 619
        _S269 = (wiL_1.z) >= 0.0f;

#line 619
    }

#line 619
    if(_S269)
    {

#line 620
        return float3(0.0f) ;
    }

#line 620
    float _S270 = s_8->eta_1;
    if((abs(s_8->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 622
        return float3(0.0f) ;
    }

#line 623
    float3 ht_0 = - (woL_1 + float3(_S270)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 626
        return float3(0.0f) ;
    }

#line 627
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 627
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 628
        ht_2 = - ht_1;

#line 628
    }
    else
    {

#line 628
        ht_2 = ht_1;

#line 628
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 632
        _S269 = true;

#line 632
    }
    else
    {

#line 632
        _S269 = lh_0 >= 0.0f;

#line 632
    }

#line 632
    if(_S269)
    {

#line 633
        return float3(0.0f) ;
    }

#line 634
    float denom_0 = vh_0 + _S270 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 637
        return float3(0.0f) ;
    }



    return s_8->albedo_1 * float3(((1.0f - s_8->metallic_0) * _S268 * (1.0f - s_8->sheenP_0) * (1.0f - s_8->coatAtten_0) * s_8->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S270)) * DAniso_0(ht_2, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(woL_1, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(wiL_1, s_8->alphaX_0, s_8->alphaY_0)) / denom2_0))) ;
}


#line 1216
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1216
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1486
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


#line 1239
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S271 = Rng_next_0(rng_3);

#line 1247
    float angle_0 = _S271 * 6.2831854820251465f;
    float _S272 = Rng_next_0(rng_3);

#line 1248
    float rad_1 = sqrt(_S272) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1250
    bool _S273;
    if((*dx_0) != int(0))
    {

#line 1251
        _S273 = true;

#line 1251
    }
    else
    {

#line 1251
        _S273 = (*dy_0) != int(0);

#line 1251
    }

#line 1251
    return _S273;
}


#line 1219
bool restirCompatible_0(uint ro_1, float3 p_8, float3 n_5, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_42)
{
    if((as_type<uint>((*(kernelContext_42->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1222
        return false;
    }
    if((dot(float3(*(kernelContext_42->restir_0+(ro_1 + 11U)), *(kernelContext_42->restir_0+(ro_1 + 12U)), *(kernelContext_42->restir_0+(ro_1 + 13U))), n_5)) < 0.89999997615814209f)
    {

#line 1225
        return false;
    }

#line 1226
    if((abs(*(kernelContext_42->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1227
        return false;
    }

#line 1228
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_42->restir_0+(ro_1 + 15U));

#line 1230
        bool _S274;

        if((as_type<uint>((*(kernelContext_42->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1232
            _S274 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1232
        }
        else
        {

#line 1232
            _S274 = false;

#line 1232
        }

#line 1231
        return _S274;
    }


    return (length(float3(*(kernelContext_42->restir_0+(ro_1 + 8U)), *(kernelContext_42->restir_0+(ro_1 + 9U)), *(kernelContext_42->restir_0+(ro_1 + 10U))) - p_8)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 645
float3 evalReflective_0(const Surface_0 thread* s_9, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_43)
{

#line 645
    Lobes_0 _S275 = evalLobes_0(s_9, woL_2, wiL_2, kernelContext_43);


    return _S275.specular_1 + _S275.diffuse_0;
}


#line 1505
void restirGIPrepare_0(uint pixel_8, uint objMat_2, float3 p_9, float3 n_6, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_44)
{
    uint w_6 = kernelContext_44->params_0[int(0)];
    uint _S276 = kernelContext_44->params_0[int(6)] & 1U;
    float _S277 = float(max(kernelContext_44->params_0[int(38)], 1U));



    float3 _S278 = float3(0.0f) ;

#line 1513
    bool hasHistory_0;



    if(kernelContext_44->params_0[int(6)] > 0U)
    {

#line 1517
        hasHistory_0 = true;

#line 1517
    }
    else
    {

#line 1517
        hasHistory_0 = kernelContext_44->params_0[int(99)] != 0U;

#line 1517
    }

#line 1517
    uint k_1;

#line 1517
    float pSel_0;

#line 1517
    float mTotal_0;

#line 1517
    float wsum_0;

#line 1517
    float3 cSel_0;

#line 1517
    float3 xSel_0;

#line 1517
    float3 nSel_0;

#line 1517
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1518
        bool crossFrame_0;

        if(kernelContext_44->params_0[int(6)] == 0U)
        {

#line 1520
            crossFrame_0 = kernelContext_44->params_0[int(99)] != 0U;

#line 1520
        }
        else
        {

#line 1520
            crossFrame_0 = false;

#line 1520
        }
        uint _S279 = pixel_8 % w_6;

#line 1521
        int nx_2 = int(_S279);
        uint _S280 = pixel_8 / w_6;

#line 1522
        int ny_0 = int(_S280);

#line 1522
        uint _S281;

        if(crossFrame_0)
        {

#line 1524
            _S281 = 0U;

#line 1524
        }
        else
        {

#line 1524
            _S281 = kernelContext_44->params_0[int(85)];

#line 1524
        }
        int _S282 = int(kernelContext_44->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1528
        pSel_0 = 0.0f;

#line 1528
        cSel_0 = _S278;

#line 1528
        xSel_0 = _S278;

#line 1528
        nSel_0 = _S278;

#line 1528
        lSel_0 = _S278;

#line 1528
        k_1 = 0U;

#line 1528
        mTotal_0 = 0.0f;

#line 1528
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1529
            if(k_1 < (1U + _S281))
            {
            }
            else
            {

#line 1529
                break;
            }

#line 1529
            bool _S283;

#line 1529
            bool _S284;

#line 1529
            int ny_1;

#line 1529
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1535
                thread int dy_1;
                bool _S285 = sampleDiskOffset_0(_S282, &nrng_0, &dx_1, &dy_1);

#line 1536
                if(!_S285)
                {

#line 1537
                    k_1 = k_1 + 1U;

#line 1529
                    continue;
                }

#line 1538
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1540
                    hasHistory_0 = true;

#line 1540
                }
                else
                {

#line 1540
                    hasHistory_0 = ny_2 < int(0);

#line 1540
                }

#line 1540
                if(hasHistory_0)
                {

#line 1540
                    _S283 = true;

#line 1540
                }
                else
                {

#line 1540
                    _S283 = nx_4 >= int(w_6);

#line 1540
                }

#line 1540
                if(_S283)
                {

#line 1540
                    _S284 = true;

#line 1540
                }
                else
                {

#line 1540
                    _S284 = ny_2 >= int(kernelContext_44->params_0[int(1)]);

#line 1540
                }

#line 1540
                if(_S284)
                {

#line 1541
                    k_1 = k_1 + 1U;

#line 1529
                    continue;
                }

#line 1529
                ny_1 = ny_2;

#line 1529
                nx_3 = nx_4;



            }
            else
            {

#line 1533
                ny_1 = ny_0;

#line 1533
                nx_3 = nx_2;

#line 1533
            }

#line 1543
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S276 ^ 1U);

#line 1543
            float _S286 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1544
                hasHistory_0 = k_1 == 0U;

#line 1544
            }
            else
            {

#line 1544
                hasHistory_0 = false;

#line 1544
            }

#line 1544
            bool _S287 = restirCompatible_0(ro_2, p_9, n_6, pHitT_2, _S286, objMat_2, hasHistory_0, kernelContext_44);

#line 1544
            if(!_S287)
            {

#line 1545
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1546
            float _S288 = min(*(kernelContext_44->restir_0+(ro_2 + 26U)), _S277);
            if(_S288 <= 0.0f)
            {

#line 1548
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1549
            float mTotal_1 = mTotal_0 + _S288;
            if((as_type<uint>((*(kernelContext_44->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1550
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1552
            float3 pq_0 = float3(*(kernelContext_44->restir_0+(ro_2 + 8U)), *(kernelContext_44->restir_0+(ro_2 + 9U)), *(kernelContext_44->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_44->restir_0+(ro_2 + 16U)), *(kernelContext_44->restir_0+(ro_2 + 17U)), *(kernelContext_44->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_44->restir_0+(ro_2 + 19U)), *(kernelContext_44->restir_0+(ro_2 + 20U)), *(kernelContext_44->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_44->restir_0+(ro_2 + 22U)), *(kernelContext_44->restir_0+(ro_2 + 23U)), *(kernelContext_44->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_9;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_6, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1563
                _S283 = true;

#line 1563
            }
            else
            {

#line 1563
                _S283 = dR_0 < 0.0010000000474974513f;

#line 1563
            }

#line 1563
            if(_S283)
            {

#line 1563
                _S284 = true;

#line 1563
            }
            else
            {

#line 1563
                _S284 = dQ_0 < 0.0010000000474974513f;

#line 1563
            }

#line 1563
            bool _S289;

#line 1563
            if(_S284)
            {

#line 1563
                _S289 = true;

#line 1563
            }
            else
            {

#line 1563
                _S289 = cosR_0 < 0.05000000074505806f;

#line 1563
            }

#line 1563
            bool _S290;

#line 1563
            if(_S289)
            {

#line 1563
                _S290 = true;

#line 1563
            }
            else
            {

#line 1563
                _S290 = cosQ_0 < 0.05000000074505806f;

#line 1563
            }

#line 1563
            if(_S290)
            {

#line 1563
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1565
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1565
            bool _S291;
            if(jac_0 > 5.0f)
            {

#line 1566
                _S291 = true;

#line 1566
            }
            else
            {

#line 1566
                _S291 = jac_0 < 0.20000000298023224f;

#line 1566
            }

#line 1566
            if(_S291)
            {

#line 1566
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1529
            float3 _S292 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_44);

#line 1568
            float3 c_8 = _S292 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1569
            bool _S293;
            if(phat_0 <= 0.0f)
            {

#line 1570
                _S293 = true;

#line 1570
            }
            else
            {

#line 1570
                _S293 = !isfinite(phat_0);

#line 1570
            }

#line 1570
            bool _S294;

#line 1570
            if(_S293)
            {

#line 1570
                _S294 = true;

#line 1570
            }
            else
            {

#line 1570
                bool _S295 = occluded_0(p_9, wi_1, dR_0 * 0.99900001287460327f, kernelContext_44);

#line 1570
                _S294 = _S295;

#line 1570
            }

#line 1570
            if(_S294)
            {

#line 1570
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1572
            float wgt_0 = phat_0 * *(kernelContext_44->restir_0+(ro_2 + 25U)) * _S288 * jac_0;

#line 1572
            bool _S296;
            if(!isfinite(wgt_0))
            {

#line 1573
                _S296 = true;

#line 1573
            }
            else
            {

#line 1573
                _S296 = wgt_0 <= 0.0f;

#line 1573
            }

#line 1573
            if(_S296)
            {

#line 1573
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1575
            float wsum_1 = wsum_0 + wgt_0;
            float _S297 = Rng_next_0(rng_4);

#line 1576
            float pSel_1;

#line 1576
            float3 cSel_1;

#line 1576
            float3 xSel_1;

#line 1576
            float3 nSel_1;

#line 1576
            float3 lSel_1;

#line 1576
            if((_S297 * wsum_1) < wgt_0)
            {

#line 1576
                pSel_1 = phat_0;

#line 1576
                cSel_1 = c_8;

#line 1576
                xSel_1 = x2_0;

#line 1576
                nSel_1 = n2_1;

#line 1576
                lSel_1 = l2_1;

#line 1576
            }
            else
            {

#line 1576
                pSel_1 = pSel_0;

#line 1576
                cSel_1 = cSel_0;

#line 1576
                xSel_1 = xSel_0;

#line 1576
                nSel_1 = nSel_0;

#line 1576
                lSel_1 = lSel_0;

#line 1576
            }

#line 1576
            pSel_0 = pSel_1;

#line 1576
            cSel_0 = cSel_1;

#line 1576
            xSel_0 = xSel_1;

#line 1576
            nSel_0 = nSel_1;

#line 1576
            lSel_0 = lSel_1;

#line 1576
            mTotal_0 = mTotal_1;

#line 1576
            wsum_0 = wsum_1;

#line 1529
            k_1 = k_1 + 1U;

#line 1529
        }

#line 1518
    }
    else
    {

#line 1518
        pSel_0 = 0.0f;

#line 1518
        cSel_0 = _S278;

#line 1518
        xSel_0 = _S278;

#line 1518
        nSel_0 = _S278;

#line 1518
        lSel_0 = _S278;

#line 1518
        wsum_0 = 0.0f;

#line 1518
        mTotal_0 = 0.0f;

#line 1518
    }

#line 1586
    uint so_0 = restirScratch_0(pixel_8);
    *(kernelContext_44->restir_0+so_0) = wsum_0;
    *(kernelContext_44->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_44->restir_0+(so_0 + 2U)) = pSel_0;

#line 1589
    k_1 = 0U;
    for(;;)
    {

#line 1590
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1590
            break;
        }
        *(kernelContext_44->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_44->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_44->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_44->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1590
        k_1 = k_1 + 1U;

#line 1590
    }

#line 1597
    *(kernelContext_44->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 448
uint sampleAlias_0(float device* table_0, uint base_3, uint n_7, float u_2)
{
    float x_4 = u_2 * float(n_7);
    uint _S298 = min(uint(x_4), n_7 - 1U);

    uint _S299 = base_3 + 2U * _S298;

#line 453
    uint _S300;

#line 453
    if((x_4 - float(_S298)) < table_0[_S299])
    {

#line 453
        _S300 = _S298;

#line 453
    }
    else
    {

#line 453
        _S300 = (as_type<uint>((table_0[_S299 + 1U])));

#line 453
    }

#line 453
    return _S300;
}


#line 1257
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_10, float3 n_8, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_45)
{
    uint o_4 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_45->emitters_0[o_4], kernelContext_45->emitters_0[o_4 + 1U], kernelContext_45->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_45->emitters_0[o_4 + 3U], kernelContext_45->emitters_0[o_4 + 4U], kernelContext_45->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_45->emitters_0[o_4 + 6U], kernelContext_45->emitters_0[o_4 + 7U], kernelContext_45->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_10;
    float d2_0 = dot(toL_0, toL_0);
    float _S301 = sqrt(d2_0);

#line 1265
    *dist_0 = _S301;
    float3 _S302 = toL_0 / float3(max(_S301, 9.99999997475242708e-07f)) ;

#line 1266
    *wi_2 = _S302;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S302));
    *cosi_1 = dot(n_8, _S302);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_45->emitters_0[o_4 + 15U]);
    *g_0 = float3(kernelContext_45->emitters_0[o_4 + 9U], kernelContext_45->emitters_0[o_4 + 10U], kernelContext_45->emitters_0[o_4 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_45->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_45->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1273
    bool _S303;

    if((*cosi_1) > 0.0f)
    {

#line 1275
        _S303 = cosl_0 > 9.9999997473787516e-06f;

#line 1275
    }
    else
    {

#line 1275
        _S303 = false;

#line 1275
    }

#line 1275
    if(_S303)
    {

#line 1275
        _S303 = sp_0 > 0.0f;

#line 1275
    }
    else
    {

#line 1275
        _S303 = false;

#line 1275
    }

#line 1275
    if(_S303)
    {

#line 1275
        _S303 = d2_0 > 9.999999960041972e-13f;

#line 1275
    }
    else
    {

#line 1275
        _S303 = false;

#line 1275
    }

#line 1275
    if(_S303)
    {

#line 1275
        _S303 = ((as_type<uint>((kernelContext_45->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1275
    }
    else
    {

#line 1275
        _S303 = false;

#line 1275
    }

#line 1275
    return _S303;
}


#line 707
float reflectivePdf_0(const Surface_0 thread* s_10, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S304 = woL_4.z;

#line 711
    float _S305 = 4.0f * _S304;

    float _S306 = 1.0f - s_10->metallic_0;

#line 713
    float _S307 = 1.0f - s_10->transmission_1;
    float _S308 = wiL_3.z;
    float q_3 = (s_10->metallic_0 + _S306 * (s_10->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_10->eta_1) + _S307 * s_10->fSel_0)) * (G1Aniso_0(woL_4, s_10->alphaX_0, s_10->alphaY_0) * DAniso_0(hh_1, s_10->alphaX_0, s_10->alphaY_0) / _S305) + _S306 * _S307 * (1.0f - s_10->fSel_0) * _S308 / 3.1415927410125732f;

#line 715
    float _S309 = s_10->sheenP_0;

#line 715
    float q_4;
    if((s_10->sheenP_0) > 0.0f)
    {

#line 716
        q_4 = (1.0f - _S309) * q_3 + _S309 * _S308 / 3.1415927410125732f;

#line 716
    }
    else
    {

#line 716
        q_4 = q_3;

#line 716
    }

    if((s_10->coat_0) > 0.0f)
    {

#line 718
        q_4 = (1.0f - s_10->coatP_0) * q_4 + s_10->coatP_0 * (G1_0(_S304, s_10->coatAlpha_0) * D_0(hh_1.z, s_10->coatAlpha_0) / _S305);

#line 718
    }

#line 723
    return q_4;
}


#line 1279
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1279
    float _S310 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S311 = plsa_1 * plsa_1;

#line 1282
    return _S311 / max(_S311 + _S310 * _S310, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1299
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_11, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_46)
{

#line 1299
    uint selE_0;

#line 1299
    float q_5;

#line 1299
    float phat_1;

#line 1299
    float selPhat_0;

#line 1299
    float3 selX_0;

#line 1299
    bool hasHistory_1;

    uint w_7 = kernelContext_46->params_0[int(0)];
    uint cur_0 = kernelContext_46->params_0[int(6)] & 1U;
    uint _S312 = kernelContext_46->params_0[int(23)];
    float _S313 = float(max(kernelContext_46->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_46->params_0[int(37)], 1U));



    float3 _S314 = float3(0.0f) ;

#line 1309
    uint selE_1 = 0U;

#line 1309
    float selPhat_1 = 0.0f;

#line 1309
    float3 selX_1 = _S314;

#line 1309
    uint k_2 = 0U;

#line 1309
    float mTotal_2 = 0.0f;

#line 1309
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1311
        if(k_2 < (max(kernelContext_46->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1311
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_46->emitCdf_0, 0U, _S312, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_46->emitters_0[o_5], kernelContext_46->emitters_0[o_5 + 1U], kernelContext_46->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_46->emitters_0[o_5 + 3U], kernelContext_46->emitters_0[o_5 + 4U], kernelContext_46->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_46->emitters_0[o_5 + 6U], kernelContext_46->emitters_0[o_5 + 7U], kernelContext_46->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_46->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1324
            q_5 = kernelContext_46->emitters_0[o_5 + 13U] / area_0;

#line 1324
        }
        else
        {

#line 1324
            q_5 = 0.0f;

#line 1324
        }
        thread float3 wi_3;

#line 1325
        thread float3 g_1;
        thread float dist_1;

#line 1326
        thread float cosi_2;

#line 1326
        thread float plsa_2;

        if(q_5 > 0.0f)
        {

#line 1328
            bool _S315 = restirLight_0(lo_0, recv_1, x_7, p_11, n_9, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_46);

#line 1328
            hasHistory_1 = _S315;

#line 1328
        }
        else
        {

#line 1328
            hasHistory_1 = false;

#line 1328
        }

#line 1328
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1330
            float3 _S316 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_46);
            float _S317 = lum_0(_S316 * g_1);

#line 1331
            float _S318 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1331
            phat_1 = _S317 * _S318;

#line 1328
        }
        else
        {

#line 1328
            phat_1 = 0.0f;

#line 1328
        }

#line 1333
        float wgt_1 = phat_1 / max(q_5, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S319 = Rng_next_0(rng_5);

#line 1338
            if((_S319 * wsum_3) < wgt_1)
            {

#line 1338
                selE_0 = lo_0 + 1U;

#line 1338
                selPhat_0 = phat_1;

#line 1338
                selX_0 = x_7;

#line 1338
            }
            else
            {

#line 1338
                selE_0 = selE_1;

#line 1338
                selPhat_0 = selPhat_1;

#line 1338
                selX_0 = selX_1;

#line 1338
            }

#line 1338
            selE_1 = selE_0;

#line 1338
            selPhat_1 = selPhat_0;

#line 1338
            selX_1 = selX_0;

#line 1338
            wsum_2 = wsum_3;

#line 1335
        }

#line 1311
        k_2 = k_2 + 1U;

#line 1311
        mTotal_2 = mTotal_3;

#line 1311
    }

#line 1347
    if(kernelContext_46->params_0[int(6)] > 0U)
    {

#line 1347
        hasHistory_1 = true;

#line 1347
    }
    else
    {

#line 1347
        hasHistory_1 = kernelContext_46->params_0[int(99)] != 0U;

#line 1347
    }

#line 1347
    uint k_3;

#line 1347
    bool crossFrame_1;

#line 1347
    bool _S320;

#line 1347
    bool _S321;

#line 1347
    bool _S322;

#line 1347
    int ny_3;

#line 1347
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_46->params_0[int(6)] == 0U)
        {

#line 1350
            crossFrame_1 = kernelContext_46->params_0[int(99)] != 0U;

#line 1350
        }
        else
        {

#line 1350
            crossFrame_1 = false;

#line 1350
        }
        uint _S323 = pixel_9 % w_7;

#line 1351
        int nx_6 = int(_S323);
        uint _S324 = pixel_9 / w_7;

#line 1352
        int ny_4 = int(_S324);



        if(crossFrame_1)
        {

#line 1356
            k_2 = 0U;

#line 1356
        }
        else
        {

#line 1356
            k_2 = kernelContext_46->params_0[int(85)];

#line 1356
        }
        int _S325 = int(kernelContext_46->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_46->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_46->params_0[int(43)] * 1759714724U)));

#line 1361
        k_3 = 0U;
        for(;;)
        {

#line 1362
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1362
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1368
                thread int dy_2;
                bool _S326 = sampleDiskOffset_0(_S325, &nrng_1, &dx_2, &dy_2);

#line 1369
                if(!_S326)
                {

#line 1370
                    k_3 = k_3 + 1U;

#line 1362
                    continue;
                }

#line 1371
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1373
                    _S320 = true;

#line 1373
                }
                else
                {

#line 1373
                    _S320 = ny_5 < int(0);

#line 1373
                }

#line 1373
                if(_S320)
                {

#line 1373
                    _S321 = true;

#line 1373
                }
                else
                {

#line 1373
                    _S321 = nx_7 >= int(w_7);

#line 1373
                }

#line 1373
                if(_S321)
                {

#line 1373
                    _S322 = true;

#line 1373
                }
                else
                {

#line 1373
                    _S322 = ny_5 >= int(kernelContext_46->params_0[int(1)]);

#line 1373
                }

#line 1373
                if(_S322)
                {

#line 1374
                    k_3 = k_3 + 1U;

#line 1362
                    continue;
                }

#line 1362
                ny_3 = ny_5;

#line 1362
                nx_5 = nx_7;



            }
            else
            {

#line 1366
                ny_3 = ny_4;

#line 1366
                nx_5 = nx_6;

#line 1366
            }

#line 1376
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1376
            float _S327 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1377
                _S320 = k_3 == 0U;

#line 1377
            }
            else
            {

#line 1377
                _S320 = false;

#line 1377
            }

#line 1377
            bool _S328 = restirCompatible_0(ro_3, p_11, n_9, pHitT_3, _S327, objMat_3, _S320, kernelContext_46);

#line 1377
            if(!_S328)
            {

#line 1378
                k_3 = k_3 + 1U;

#line 1362
                continue;
            }

#line 1379
            float _S329 = min(*(kernelContext_46->restir_0+(ro_3 + 5U)), _S313);
            if(_S329 <= 0.0f)
            {

#line 1381
                k_3 = k_3 + 1U;

#line 1362
                continue;
            }

#line 1382
            uint ei_0 = (as_type<uint>((*(kernelContext_46->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S329;
            if(ei_0 == 0U)
            {

#line 1384
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1362
                continue;
            }

#line 1386
            float3 xc_0 = float3(*(kernelContext_46->restir_0+(ro_3 + 1U)), *(kernelContext_46->restir_0+(ro_3 + 2U)), *(kernelContext_46->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1387
            thread float3 g_2;
            thread float dist_2;

#line 1388
            thread float cosi_3;

#line 1388
            thread float plsa_3;

#line 1388
            bool _S330 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_11, n_9, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_46);

            if(_S330)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1392
                float3 _S331 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_46);
                float _S332 = lum_0(_S331 * g_2);

#line 1393
                float _S333 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1393
                q_5 = _S332 * _S333;

#line 1390
            }
            else
            {

#line 1390
                q_5 = 0.0f;

#line 1390
            }

#line 1395
            float wgt_2 = q_5 * *(kernelContext_46->restir_0+(ro_3 + 4U)) * _S329;
            if(wgt_2 > 0.0f)
            {

#line 1396
                _S321 = isfinite(wgt_2);

#line 1396
            }
            else
            {

#line 1396
                _S321 = false;

#line 1396
            }

#line 1396
            if(_S321)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S334 = Rng_next_0(rng_5);

#line 1399
                if((_S334 * wsum_4) < wgt_2)
                {

#line 1399
                    selE_0 = ei_0;

#line 1399
                    phat_1 = q_5;

#line 1399
                    selX_0 = xc_0;

#line 1399
                }
                else
                {

#line 1399
                    selE_0 = selE_1;

#line 1399
                    phat_1 = selPhat_1;

#line 1399
                    selX_0 = selX_1;

#line 1399
                }

#line 1399
                selPhat_0 = wsum_4;

#line 1396
            }
            else
            {

#line 1396
                selE_0 = selE_1;

#line 1396
                phat_1 = selPhat_1;

#line 1396
                selX_0 = selX_1;

#line 1396
                selPhat_0 = wsum_2;

#line 1396
            }

#line 1396
            selE_1 = selE_0;

#line 1396
            selPhat_1 = phat_1;

#line 1396
            selX_1 = selX_0;

#line 1396
            mTotal_2 = mTotal_4;

#line 1396
            wsum_2 = selPhat_0;

#line 1362
            k_3 = k_3 + 1U;

#line 1362
        }

#line 1348
    }

#line 1408
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1409
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1409
    }
    else
    {

#line 1409
        crossFrame_1 = false;

#line 1409
    }

#line 1409
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S335 = selE_1 - 1U;

#line 1416
        thread float3 wi_5;

#line 1416
        thread float3 g_3;
        thread float dist_3;

#line 1417
        thread float cosi_4;

#line 1417
        thread float plsa_4;

#line 1417
        bool _S336 = restirLight_0(_S335, recv_1, selX_1, p_11, n_9, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_46);

#line 1417
        bool _S337 = occluded_0(p_11, wi_5, dist_3 * 0.99900001287460327f, kernelContext_46);

        (&r_6)->occ_0 = _S337;
        if(!_S337)
        {

#line 1426
            if(hasHistory_1)
            {
                if(kernelContext_46->params_0[int(6)] == 0U)
                {

#line 1428
                    crossFrame_1 = kernelContext_46->params_0[int(99)] != 0U;

#line 1428
                }
                else
                {

#line 1428
                    crossFrame_1 = false;

#line 1428
                }
                uint _S338 = pixel_9 % w_7;

#line 1429
                int nx_8 = int(_S338);
                uint _S339 = pixel_9 / w_7;

#line 1430
                int ny_6 = int(_S339);
                if(crossFrame_1)
                {

#line 1431
                    k_2 = 0U;

#line 1431
                }
                else
                {

#line 1431
                    k_2 = kernelContext_46->params_0[int(85)];

#line 1431
                }
                int _S340 = int(kernelContext_46->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_46->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_46->params_0[int(43)] * 1759714724U)));

#line 1434
                k_3 = 0U;

#line 1434
                q_5 = mInit_0;
                for(;;)
                {

#line 1435
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1435
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1441
                        thread int dy_3;
                        bool _S341 = sampleDiskOffset_0(_S340, &nrng_2, &dx_3, &dy_3);

#line 1442
                        if(!_S341)
                        {

#line 1443
                            k_3 = k_3 + 1U;

#line 1435
                            continue;
                        }

#line 1444
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1446
                            hasHistory_1 = true;

#line 1446
                        }
                        else
                        {

#line 1446
                            hasHistory_1 = ny_7 < int(0);

#line 1446
                        }

#line 1446
                        if(hasHistory_1)
                        {

#line 1446
                            _S320 = true;

#line 1446
                        }
                        else
                        {

#line 1446
                            _S320 = nx_9 >= int(w_7);

#line 1446
                        }

#line 1446
                        if(_S320)
                        {

#line 1446
                            _S321 = true;

#line 1446
                        }
                        else
                        {

#line 1446
                            _S321 = ny_7 >= int(kernelContext_46->params_0[int(1)]);

#line 1446
                        }

#line 1446
                        if(_S321)
                        {

#line 1447
                            k_3 = k_3 + 1U;

#line 1435
                            continue;
                        }

#line 1435
                        ny_3 = ny_7;

#line 1435
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1439
                        ny_3 = ny_6;

#line 1439
                        nx_5 = nx_8;

#line 1439
                    }

#line 1449
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1449
                    float _S342 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1450
                        hasHistory_1 = k_3 == 0U;

#line 1450
                    }
                    else
                    {

#line 1450
                        hasHistory_1 = false;

#line 1450
                    }

#line 1450
                    bool _S343 = restirCompatible_0(ro_4, p_11, n_9, pHitT_3, _S342, objMat_3, hasHistory_1, kernelContext_46);

#line 1450
                    if(!_S343)
                    {

#line 1451
                        k_3 = k_3 + 1U;

#line 1435
                        continue;
                    }

#line 1452
                    float _S344 = min(*(kernelContext_46->restir_0+(ro_4 + 5U)), _S313);
                    if(_S344 <= 0.0f)
                    {

#line 1454
                        k_3 = k_3 + 1U;

#line 1435
                        continue;
                    }

#line 1455
                    if(crossFrame_1)
                    {

#line 1455
                        _S320 = k_3 == 0U;

#line 1455
                    }
                    else
                    {

#line 1455
                        _S320 = false;

#line 1455
                    }

#line 1455
                    if(_S320)
                    {

#line 1455
                        selX_0 = p_11;

#line 1455
                    }
                    else
                    {

#line 1455
                        selX_0 = float3(*(kernelContext_46->restir_0+(ro_4 + 8U)), *(kernelContext_46->restir_0+(ro_4 + 9U)), *(kernelContext_46->restir_0+(ro_4 + 10U)));

#line 1455
                    }
                    if(crossFrame_1)
                    {

#line 1456
                        _S321 = k_3 == 0U;

#line 1456
                    }
                    else
                    {

#line 1456
                        _S321 = false;

#line 1456
                    }

#line 1456
                    float3 qn_0;

#line 1456
                    if(_S321)
                    {

#line 1456
                        qn_0 = n_9;

#line 1456
                    }
                    else
                    {

#line 1456
                        qn_0 = float3(*(kernelContext_46->restir_0+(ro_4 + 11U)), *(kernelContext_46->restir_0+(ro_4 + 12U)), *(kernelContext_46->restir_0+(ro_4 + 13U)));

#line 1456
                    }
                    if((length(selX_0 - p_11)) < 9.9999997473787516e-05f)
                    {

#line 1457
                        q_5 = q_5 + _S344;


                        k_3 = k_3 + 1U;

#line 1435
                        continue;
                    }

#line 1462
                    thread float3 qwi_0;

#line 1462
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1463
                    thread float qcosi_0;

#line 1463
                    thread float qplsa_0;

#line 1463
                    bool _S345 = restirLight_0(_S335, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_46);

                    if(_S345)
                    {

#line 1465
                        bool _S346 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_46);

#line 1465
                        _S322 = !_S346;

#line 1465
                    }
                    else
                    {

#line 1465
                        _S322 = false;

#line 1465
                    }

#line 1464
                    if(_S322)
                    {

#line 1464
                        phat_1 = q_5 + _S344;

#line 1464
                    }
                    else
                    {

#line 1464
                        phat_1 = q_5;

#line 1464
                    }

#line 1464
                    q_5 = phat_1;

#line 1435
                    k_3 = k_3 + 1U;

#line 1435
                }

#line 1426
            }
            else
            {

#line 1426
                q_5 = mInit_0;

#line 1426
            }

#line 1471
            float wOut_0 = wsum_2 / max(q_5 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1472
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1472
            }
            else
            {

#line 1472
                hasHistory_1 = false;

#line 1472
            }

#line 1472
            if(hasHistory_1)
            {

#line 1472
                selPhat_1 = wOut_0;

#line 1472
            }
            else
            {

#line 1472
                selPhat_1 = 0.0f;

#line 1472
            }

#line 1472
            (&r_6)->W_0 = selPhat_1;

#line 1420
        }

#line 1414
    }

#line 1475
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_46->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_46->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_46->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_46->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S347 = kernelContext_46->restir_0+(co_2 + 4U);

#line 1480
    if((&r_6)->occ_0)
    {

#line 1480
        selPhat_1 = 0.0f;

#line 1480
    }
    else
    {

#line 1480
        selPhat_1 = (&r_6)->W_0;

#line 1480
    }

#line 1480
    *_S347 = selPhat_1;
    *(kernelContext_46->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 456
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_47)
{
    uint w_8 = kernelContext_47->params_0[int(24)];
    uint h_7 = kernelContext_47->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_47->envMarginal_0, 0U, h_7, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_47->envCond_0, j_4 * w_8 * 2U, w_8, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_7) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 464
    float3 _S348 = envTexel_0(i_7, j_4, kernelContext_47);
    *le_0 = _S348;
    float _S349 = lum_0(_S348);

#line 466
    float _S350 = pf_0(26U, kernelContext_47);

#line 466
    *pdf_0 = _S349 * _S350;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 144
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_48)
{

#line 144
    float _S351 = pf_0(45U, kernelContext_48);

#line 144
    float _S352 = pf_0(46U, kernelContext_48);

#line 144
    float _S353 = pf_0(47U, kernelContext_48);

#line 144
    float _S354 = pf_0(48U, kernelContext_48);

#line 144
    return float4(_S351, _S352, _S353, _S354);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_12, KernelContext_0 thread* kernelContext_49)
{

#line 53
    float4 _S355 = nrcBounds_0(kernelContext_49);

#line 53
    return saturate((p_12 - _S355.xyz) * float3(_S355.w) );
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
void nrcCorner_0(float3 u_3, uint level_1, uint k_4, uint thread* slot_1, float thread* w_9)
{

    float3 s_11 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_11);
    float3 t_2 = s_11 - f_2;
    uint _S356 = k_4 & 1U;

#line 47
    uint _S357 = (k_4 >> 1U) & 1U;

#line 47
    uint _S358 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S356, _S357, _S358);

#line 48
    float _S359;
    if(_S356 != 0U)
    {

#line 49
        _S359 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S359 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S360;

#line 49
    if(_S357 != 0U)
    {

#line 49
        _S360 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S360 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S361 = _S359 * _S360;

#line 49
    if(_S358 != 0U)
    {

#line 49
        _S359 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S359 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_9 = _S361 * _S359;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S362;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S362 = x_8;

#line 55
    }
    else
    {

#line 55
        _S362 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S362;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_9;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_3;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_13, float3 n_10, KernelContext_0 thread* kernelContext_50)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S363 = nrcUnit_0(p_13, kernelContext_50);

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
        k_5 = 0U;

#line 61
        f0_1 = 0.0f;

#line 61
        float f1_0 = 0.0f;


        for(;;)
        {

#line 64
            if(k_5 < 8U)
            {
            }
            else
            {

#line 64
                break;
            }
            thread uint slot_2;
            thread float w_10;
            nrcCorner_0(_S363, l_3, k_5, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_50->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_50->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S364 = 2U * l_3;

#line 72
        (&a_7)->x_9[_S364] = f0_1;
        (&a_7)->x_9[_S364 + 1U] = f1_0;

#line 61
        l_3 = l_3 + 1U;

#line 61
    }

#line 61
    k_5 = 0U;

#line 75
    for(;;)
    {

#line 75
        if(k_5 < 3U)
        {
        }
        else
        {

#line 75
            break;
        }

#line 76
        (&a_7)->x_9[16U + k_5] = n_10[k_5];

#line 75
        k_5 = k_5 + 1U;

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
        float device* _S365 = kernelContext_50->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S365;
        for(;;)
        {

#line 80
            if(k_5 < 19U)
            {
            }
            else
            {

#line 80
                break;
            }

#line 81
            float s_12 = f0_1 + *(kernelContext_50->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_7)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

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
        float device* _S366 = kernelContext_50->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S366;
        for(;;)
        {

#line 87
            if(k_5 < 32U)
            {
            }
            else
            {

#line 87
                break;
            }

#line 88
            float s_13 = f0_1 + *(kernelContext_50->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_7)->a1_1[k_5];

#line 87
            k_5 = k_5 + 1U;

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
        float device* _S367 = kernelContext_50->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S367;
        for(;;)
        {

#line 94
            if(k_5 < 32U)
            {
            }
            else
            {

#line 94
                break;
            }

#line 95
            float s_14 = f0_1 + *(kernelContext_50->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_7)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_14;

#line 94
        }

        (&a_7)->pre3_0[o_6] = f0_1;
        (&a_7)->y_3[o_6] = nrcSoftplus_0(f0_1);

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
    NrcAct_0 _S368 = nrcForward_0(p_14, n_11, kernelContext_51);

#line 102
    return _S368.y_3;
}


#line 280 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S369 = vh_1.x;

#line 283
    float _S370 = vh_1.y;

#line 283
    float lensq_0 = _S369 * _S369 + _S370 * _S370;

#line 283
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 284
        t1_0 = float3(- _S370, _S369, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 284
    }
    else
    {

#line 284
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 284
    }

    float r_7 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_8 = r_7 * cos(phi_3);

    float s_15 = 0.5f * (1.0f + vh_1.z);
    float _S371 = 1.0f - a_8 * a_8;

#line 291
    float b_2 = (1.0f - s_15) * sqrt(_S371) + s_15 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_0 + float3(b_2)  * cross(vh_1, t1_0) + float3(sqrt(max(0.0f, _S371 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_3, u2_3);
}


#line 806
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_3;
    float2 bary_2;
    bool hasBary_0;
};


#line 1610
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_10, uint sampleIdx_1, KernelContext_0 thread* kernelContext_52)
{

#line 1610
    bool _S372;

#line 1610
    uint k_6;

#line 1610
    int chan_1;

#line 1610
    bool _S373;

#line 1610
    bool _S374;

#line 1610
    bool chooseEnv_0;

#line 1610
    bool _S375;

#line 1610
    bool _S376;

#line 1610
    bool suits_0;

#line 1610
    bool track_0;

#line 1610
    float dist_4;

#line 1610
    float vv_0;

#line 1610
    float us_0;

#line 1610
    float _S377;

#line 1610
    float _S378;

#line 1610
    float3 wi_6;

#line 1610
    float3 li_0;

#line 1610
    float3 li_1;

#line 1610
    float _S379 = pf_0(20U, kernelContext_52);

#line 1610
    float _S380 = pf_0(21U, kernelContext_52);

#line 1610
    float _S381 = pf_0(22U, kernelContext_52);

    float3 _S382 = float3(_S379, _S380, _S381);

#line 1612
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1613
        alive_0 = kernelContext_52->params_0[int(28)] != 0U;

#line 1613
    }
    else
    {

#line 1613
        alive_0 = false;

#line 1613
    }
    uint _S383 = kernelContext_52->params_0[int(5)];
    uint emitterCount_0 = kernelContext_52->params_0[int(23)];
    bool hasEnv_0 = kernelContext_52->params_0[int(24)] > 0U;

#line 1616
    float wDist_0;

    if(hasEnv_0)
    {

#line 1618
        if(emitterCount_0 > 0U)
        {

#line 1618
            wDist_0 = 0.5f;

#line 1618
        }
        else
        {

#line 1618
            wDist_0 = 1.0f;

#line 1618
        }

#line 1618
    }
    else
    {

#line 1618
        wDist_0 = 0.0f;

#line 1618
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1620
    uint cls_4 = st_2->cls_0;

#line 1620
    float3 dir_1 = st_2->dir_0;

#line 1620
    float3 org_1 = st_2->org_0;

#line 1620
    int chan_2 = st_2->chan_0;

#line 1620
    uint once_0 = 0U;

#line 1620
    float3 thr_1 = st_2->thr_0;

#line 1627
    for(;;)
    {

#line 1627
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1627
            chan_1 = chan_2;

#line 1627
            alive_0 = true;

#line 1627
            break;
        }

#line 1627
        float wB_0;

#line 1627
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1631
                _S372 = depth_6 == 0U;

#line 1631
            }
            else
            {

#line 1631
                _S372 = false;

#line 1631
            }

#line 1631
            if(_S372)
            {

#line 1631
                _S372 = kernelContext_52->params_0[int(36)] != 0U;

#line 1631
            }
            else
            {

#line 1631
                _S372 = false;

#line 1631
            }

#line 1631
            if(_S372)
            {

#line 1631
                restirClear_0(pixel_10, kernelContext_52);

#line 1631
            }


            bool _S384 = depth_6 == 0U;

#line 1634
            if(_S384)
            {

#line 1634
                _S372 = kernelContext_52->params_0[int(42)] != 0U;

#line 1634
            }
            else
            {

#line 1634
                _S372 = false;

#line 1634
            }

#line 1634
            if(_S372)
            {

#line 1634
                chan_1 = chan_2;

#line 1634
                alive_0 = false;


                break;
            }

            float3 _S385 = thr_1 * _S382;

#line 1640
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S385, kernelContext_52);
            if(alive_0)
            {

#line 1641
                addLightGroup_0(pixel_10, kernelContext_52->params_0[int(110)] & 7U, _S385, kernelContext_52);

#line 1641
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1648
                        _S372 = depth_6 == 1U;

#line 1648
                    }
                    else
                    {

#line 1648
                        _S372 = false;

#line 1648
                    }

#line 1648
                    if(_S372)
                    {

#line 1648
                        wDist_0 = 1.0f;

#line 1648
                    }

#line 1648
                    float _S386 = envPdf_0(dir_1, kernelContext_52);

#line 1648
                    float pl_0 = wDist_0 * _S386;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1650
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1650
                    }
                    else
                    {

#line 1650
                        wDist_0 = 1.0f;

#line 1650
                    }

#line 1650
                    wB_0 = wDist_0;

#line 1646
                }
                else
                {

#line 1646
                    wB_0 = 1.0f;

#line 1646
                }

#line 1652
                if(_S384)
                {

#line 1652
                    float3 _S387 = envRadianceBilinear_0(dir_1, kernelContext_52);

#line 1652
                    envCol_0 = _S387;

#line 1652
                }
                else
                {

#line 1652
                    float3 _S388 = envRadiance_0(dir_1, kernelContext_52);

#line 1652
                    envCol_0 = _S388;

#line 1652
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1653
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, envContrib_0, kernelContext_52);

                if(alive_0)
                {

#line 1655
                    addLightGroup_0(pixel_10, kernelContext_52->params_0[int(110)] & 7U, envContrib_0, kernelContext_52);

#line 1655
                }

#line 1643
            }

#line 1643
            chan_1 = chan_2;

#line 1643
            alive_0 = false;

#line 1658
            break;
        }

#line 1658
        uint _S389 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S390 = inst_5 + 3U;

#line 1662
        uint instFlags_0 = kernelContext_52->instances_0[_S390] >> 24U;
        bool _S391 = depth_6 == 0U;

#line 1663
        if(_S391)
        {

#line 1663
            _S372 = (instFlags_0 & 32U) != 0U;

#line 1663
        }
        else
        {

#line 1663
            _S372 = false;

#line 1663
        }

#line 1663
        if(_S372)
        {

#line 1663
            chan_1 = chan_2;

#line 1663
            alive_0 = false;



            break;
        }

#line 1667
        uint _S392 = hq_0->prim_2;

        uint tri_3 = kernelContext_52->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_52->instances_0[inst_5];
        uint i0_2 = kernelContext_52->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_52->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_52->indices_0[tri_3 + 2U] + vo_3;

#line 1673
        InstXform_0 _S393 = loadInstXform_0(inst_5 + 4U, kernelContext_52);

#line 1673
        float3 _S394 = vertexPos_0(i0_2, kernelContext_52);

#line 1673
        thread InstXform_0 _S395 = _S393;

#line 1673
        float3 _S396 = xformPoint_0(&_S395, _S394);

#line 1673
        float3 _S397 = vertexPos_0(i1_1, kernelContext_52);

#line 1673
        thread InstXform_0 _S398 = _S393;

#line 1673
        float3 _S399 = xformPoint_0(&_S398, _S397);

#line 1673
        float3 _S400 = vertexPos_0(i2_1, kernelContext_52);

#line 1673
        thread InstXform_0 _S401 = _S393;

#line 1673
        float3 _S402 = xformPoint_0(&_S401, _S400);

#line 1679
        float3 e1_1 = _S399 - _S396;
        float3 e2_1 = _S402 - _S396;
        float3 _S403 = cross(e1_1, e2_1);

#line 1681
        float3 nOut_0 = normalize(_S403);
        float3 wo_2 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1684
            envCol_0 = nOut_0;

#line 1684
        }
        else
        {

#line 1684
            envCol_0 = - nOut_0;

#line 1684
        }

#line 1684
        float _S404 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S404) ;

#line 1687
        float b1_2;

#line 1687
        float b2_2;

#line 1693
        if(hq_0->hasBary_0)
        {

            float _S405 = hq_0->bary_2.y;

#line 1696
            b1_2 = hq_0->bary_2.x;

#line 1696
            b2_2 = _S405;

#line 1693
        }
        else
        {

#line 1700
            float3 e3_0 = hit_1 - _S396;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S406 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S407 = dot(e3_0, e1_1);

#line 1705
            float _S408 = dot(e3_0, e2_1);
            float _S409 = (d11_0 * _S408 - d12_0 * _S407) / _S406;

#line 1706
            b1_2 = (d22_0 * _S407 - d12_0 * _S408) / _S406;

#line 1706
            b2_2 = _S409;

#line 1693
        }

#line 1708
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1708
        bool _S410;

#line 1708
        uint lobeCls_0;

#line 1708
        float3 ns_2;

#line 1708
        float3 p_15;

#line 1708
        float3 n_12;

#line 1708
        float3 albedo_2;

        if(kernelContext_52->params_0[int(81)] != 0U)
        {

#line 1710
            float _S411 = opacityAt_0(_S389, _S392, float2(b1_2, b2_2), kernelContext_52);


            if(_S411 < 1.0f)
            {

#line 1713
                float _S412 = Rng_next_0(&rng_6);

#line 1713
                _S410 = _S412 >= _S411;

#line 1713
            }
            else
            {

#line 1713
                _S410 = false;

#line 1713
            }

#line 1713
            if(_S410)
            {
                uint miPass_0 = kernelContext_52->instances_0[inst_5 + 2U] * 44U;
                float volDens_0 = kernelContext_52->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1717
                    alive_0 = volDens_0 > 0.0f;

#line 1717
                }
                else
                {

#line 1717
                    alive_0 = false;

#line 1717
                }

#line 1717
                if(alive_0)
                {

#line 1717
                    alive_0 = outside_1;

#line 1717
                }
                else
                {

#line 1717
                    alive_0 = false;

#line 1717
                }

#line 1717
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_52->materials_0[miPass_0 + 28U], kernelContext_52->materials_0[miPass_0 + 29U], kernelContext_52->materials_0[miPass_0 + 30U]);
                    float3 _S413 = float3(1.0f) ;

#line 1720
                    float3 sigmaA_0 = ((_S413 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S414 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1721
                    k_6 = 0U;

#line 1721
                    ns_2 = _S414;

#line 1721
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1724
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1724
                            alive_0 = false;

#line 1724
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

#line 1733
                            bool _S415 = ((&wq_0)->next());

#line 1733
                            if(_S415)
                            {
                            }
                            else
                            {

#line 1733
                                break;
                            }

#line 1733
                        }
                        uint _S416 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1734
                        if(_S416 != 1U)
                        {

#line 1734
                            alive_0 = false;
                            break;
                        }

#line 1736
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S417 = ((&wq_0)->get_committed_instance_id());

#line 1738
                        uint _S418 = ((&wq_0)->get_committed_primitive_id());

#line 1738
                        float2 _S419 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1738
                        float _S420 = opacityAt_0(_S417, _S418, _S419, kernelContext_52);
                        if(_S420 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1742
                            ns_2 = wOrg_0;

#line 1742
                            wDist_0 = wDist_1;

#line 1724
                            continue;
                        }

#line 1724
                        alive_0 = true;

#line 1724
                        wDist_0 = wDist_1;

#line 1745
                        break;
                    }
                    if(alive_0)
                    {

#line 1747
                        p_15 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1747
                    }
                    else
                    {

#line 1747
                        p_15 = float3(0.0f) ;

#line 1747
                    }
                    if(hasEnv_0)
                    {

#line 1748
                        float3 _S421 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_52);

#line 1748
                        n_12 = _S421;

#line 1748
                    }
                    else
                    {

#line 1748
                        n_12 = _S382;

#line 1748
                    }

                    float3 _S422 = float3(0.0f) ;

#line 1750
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1751
                        if(lobeCls_0 < _S383)
                        {
                        }
                        else
                        {

#line 1751
                            albedo_2 = _S422;

#line 1751
                            break;
                        }
                        uint so_1 = lobeCls_0 * 20U;
                        if(kernelContext_52->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_52->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 7U])))));
                            float _S423 = sWi_0.y;

#line 1757
                            if(_S423 > 0.0f)
                            {

#line 1757
                                bool _S424 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_52);

#line 1757
                                _S372 = !_S424;

#line 1757
                            }
                            else
                            {

#line 1757
                                _S372 = false;

#line 1757
                            }

#line 1757
                            if(_S372)
                            {

#line 1757
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_52->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_52->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_52->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S423)) , _S422, float3(0.2800000011920929f) );

#line 1757
                            }
                            else
                            {

#line 1757
                                albedo_2 = _S422;

#line 1757
                            }

#line 1762
                            break;
                        }

#line 1751
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1751
                    }

#line 1751
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S413 - p_15) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2)), kernelContext_52);

#line 1767
                    if(!alive_0)
                    {

#line 1767
                        chan_1 = chan_2;

#line 1767
                        alive_0 = false;


                        break;
                    }

#line 1770
                    thr_1 = thr_1 * p_15;

#line 1717
                }

#line 1717
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1717
                chan_1 = chan_2;

#line 1717
                alive_0 = true;

#line 1775
                break;
            }

#line 1710
        }

#line 1778
        float3 _S425 = offsetRayT_0(hit_1, envCol_0, _S404);
        bool _S426 = depth_6 == 1U;

#line 1779
        if(_S426)
        {

#line 1779
            _S410 = st_2->gi_0;

#line 1779
        }
        else
        {

#line 1779
            _S410 = false;

#line 1779
        }

#line 1779
        if(_S410)
        {

            uint _S427 = restirBase_0(pixel_10, kernelContext_52->params_0[int(6)] & 1U);

#line 1782
            k_6 = 0U;
            for(;;)
            {

#line 1783
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1783
                    break;
                }
                *(kernelContext_52->restir_0+(_S427 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_52->restir_0+(_S427 + 19U + k_6)) = envCol_0[k_6];

#line 1783
                k_6 = k_6 + 1U;

#line 1783
            }

#line 1788
            *(kernelContext_52->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 1779
        }

#line 1779
        float3 _S428 = vertexNormal_0(i0_2, kernelContext_52);

#line 1779
        float3 _S429 = vertexNormal_0(i1_1, kernelContext_52);

#line 1779
        float3 _S430 = vertexNormal_0(i2_1, kernelContext_52);

#line 1779
        float3 _S431 = float3(b0_1) ;

#line 1796
        float3 nsObj_1 = _S431 * _S428 + float3(b1_2)  * _S429 + float3(b2_2)  * _S430;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1798
            thread InstXform_0 _S432 = _S393;

#line 1798
            NormalXform_0 _S433 = makeNormalXform_0(&_S432);

#line 1798
            thread NormalXform_0 _S434 = _S433;

#line 1798
            float3 _S435 = xformNormal_0(&_S434, _S428);

#line 1798
            thread NormalXform_0 _S436 = _S433;

#line 1798
            float3 _S437 = xformNormal_0(&_S436, _S429);

#line 1798
            thread NormalXform_0 _S438 = _S433;

#line 1798
            float3 _S439 = xformNormal_0(&_S438, _S430);

#line 1804
            float3 ns_3 = normalize(_S431 * _S435 + float3(b1_2)  * _S437 + float3(b2_2)  * _S439);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1805
                ns_2 = - ns_3;

#line 1805
            }
            else
            {

#line 1805
                ns_2 = ns_3;

#line 1805
            }

#line 1805
            p_15 = offsetRayT_0(shadingPointOffset_0(hit_1, _S396, _S399, _S402, _S435, _S437, _S439, b1_2, b2_2, envCol_0), envCol_0, _S404);

#line 1798
        }
        else
        {

#line 1798
            ns_2 = nOut_0;

#line 1798
            p_15 = _S425;

#line 1798
        }

#line 1810
        if(outside_1)
        {

#line 1810
            n_12 = ns_2;

#line 1810
        }
        else
        {

#line 1810
            n_12 = - ns_2;

#line 1810
        }


        uint _S440 = inst_5 + 2U;

#line 1813
        uint mi_2 = kernelContext_52->instances_0[_S440] * 44U;
        uint matFlags_0 = (as_type<uint>((kernelContext_52->materials_0[mi_2 + 35U])));
        float3 albedo_3 = float3(kernelContext_52->materials_0[mi_2], kernelContext_52->materials_0[mi_2 + 1U], kernelContext_52->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S441 = 8U * i0_2;
            uint _S442 = 8U * i1_1;
            uint _S443 = 8U * i2_1;

#line 1820
            albedo_2 = albedo_3 * (_S431 * float3(kernelContext_52->uvs_0[_S441 + 4U], kernelContext_52->uvs_0[_S441 + 5U], kernelContext_52->uvs_0[_S441 + 6U]) + float3(b1_2)  * float3(kernelContext_52->uvs_0[_S442 + 4U], kernelContext_52->uvs_0[_S442 + 5U], kernelContext_52->uvs_0[_S442 + 6U]) + float3(b2_2)  * float3(kernelContext_52->uvs_0[_S443 + 4U], kernelContext_52->uvs_0[_S443 + 5U], kernelContext_52->uvs_0[_S443 + 6U]));

#line 1816
        }
        else
        {

#line 1816
            albedo_2 = albedo_3;

#line 1816
        }

#line 1824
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
        float2 _S444 = float2(1.0f) ;
        float3 _S445 = float3(1.0f) ;
        float3 _S446 = float3(1.0f, 0.5f, 1.0f);

#line 1846
        float3 _S447 = float3(0.0f) ;

#line 1846
        bool _S448;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0) > 0U)
        {

#line 1848
            _S448 = true;

#line 1848
        }
        else
        {

#line 1848
            _S448 = aniso_0 > 9.9999997473787516e-05f;

#line 1848
        }

#line 1848
        bool _S449;

#line 1848
        bool _S450;

#line 1848
        bool hasUvTg_0;

#line 1848
        float texCoatMul_0;

#line 1848
        float texCoatRoughMul_0;

#line 1848
        float texSheenRoughMul_0;

#line 1848
        float texTransMul_0;

#line 1848
        float texSssMul_0;

#line 1848
        float3 albedo_4;

#line 1848
        float3 texEmission_0;

#line 1848
        float3 anisoTexVal_0;

#line 1848
        float3 texSheenColMul_0;

#line 1848
        float3 n_13;

#line 1848
        float3 uvTg_0;

#line 1848
        float2 texRM_0;

#line 1848
        if(_S448)
        {
            uint _S451 = 8U * i0_2;

#line 1850
            float2 uv0_2 = float2(kernelContext_52->uvs_0[_S451], kernelContext_52->uvs_0[_S451 + 1U]);
            uint _S452 = 8U * i1_1;
            uint _S453 = 8U * i2_1;
            float2 _S454 = float2(kernelContext_52->uvs_0[_S452], kernelContext_52->uvs_0[_S452 + 1U]) - uv0_2;

#line 1853
            float2 _S455 = float2(kernelContext_52->uvs_0[_S453], kernelContext_52->uvs_0[_S453 + 1U]) - uv0_2;

#line 1853
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S454 + float2(b2_2)  * _S455;


            float _S456 = _S454.x;

#line 1856
            float _S457 = _S455.y;

#line 1856
            float _S458 = _S456 * _S457;

#line 1856
            float _S459 = _S454.y;

#line 1856
            float _S460 = _S455.x;

#line 1856
            float uvPerWorld_0 = sqrt(abs(_S458 - _S459 * _S460) / max(length(_S403), 9.99999968265522539e-21f));
            float _S461 = st_2->pathLen_0;

#line 1857
            float _S462 = pf_0(27U, kernelContext_52);

#line 1857
            float footprint_1 = _S461 * _S462 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_52->uvs_0[_S451 + 2U], kernelContext_52->uvs_0[_S451 + 3U]);

#line 1863
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_52->uvs_0[_S452 + 2U], kernelContext_52->uvs_0[_S452 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_52->uvs_0[_S453 + 2U], kernelContext_52->uvs_0[_S453 + 3U]) - u10_0);

#line 1861
                }
                else
                {

#line 1861
                    texRM_0 = uv_2;

#line 1861
                }

#line 1861
                float3 _S463 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_52);

#line 1861
                albedo_4 = albedo_2 * _S463;

#line 1858
            }
            else
            {

#line 1858
                albedo_4 = albedo_2;

#line 1858
            }

#line 1870
            if(texMR_0 > 0U)
            {

#line 1870
                float3 _S464 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1870
                texRM_0 = _S464.yz;

#line 1870
            }
            else
            {

#line 1870
                texRM_0 = _S444;

#line 1870
            }

            if(texEm_0 > 0U)
            {

#line 1872
                float3 _S465 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1872
                texEmission_0 = _S465;

#line 1872
            }
            else
            {

#line 1872
                texEmission_0 = _S445;

#line 1872
            }

            if(texAniso_0 > 0U)
            {

#line 1874
                float3 _S466 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1874
                anisoTexVal_0 = _S466;

#line 1874
            }
            else
            {

#line 1874
                anisoTexVal_0 = _S446;

#line 1874
            }

            if(texCoat_0 > 0U)
            {

#line 1876
                float3 _S467 = sampleTexture_0(texCoat_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1876
                texCoatMul_0 = _S467.x;

#line 1876
            }
            else
            {

#line 1876
                texCoatMul_0 = 1.0f;

#line 1876
            }

            if(texCoatRough_0 > 0U)
            {

#line 1878
                float3 _S468 = sampleTexture_0(texCoatRough_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1878
                texCoatRoughMul_0 = _S468.y;

#line 1878
            }
            else
            {

#line 1878
                texCoatRoughMul_0 = 1.0f;

#line 1878
            }

            if(texSheenCol_0 > 0U)
            {

#line 1880
                float3 _S469 = sampleTexture_0(texSheenCol_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1880
                texSheenColMul_0 = _S469;

#line 1880
            }
            else
            {

#line 1880
                texSheenColMul_0 = _S445;

#line 1880
            }

            if(texSheenRough_0 > 0U)
            {

#line 1882
                float3 _S470 = sampleTexture_0(texSheenRough_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1882
                texSheenRoughMul_0 = _S470.x;

#line 1882
            }
            else
            {

#line 1882
                texSheenRoughMul_0 = 1.0f;

#line 1882
            }

            if(texTrans_0 > 0U)
            {

#line 1884
                float3 _S471 = sampleTexture_0(texTrans_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1884
                texTransMul_0 = _S471.x;

#line 1884
            }
            else
            {

#line 1884
                texTransMul_0 = 1.0f;

#line 1884
            }

            if(texSss_0 > 0U)
            {

#line 1886
                float3 _S472 = sampleTexture_0(texSss_0 - 1U, uv_2, footprint_1, kernelContext_52);

#line 1886
                texSssMul_0 = _S472.x;

#line 1886
            }
            else
            {

#line 1886
                texSssMul_0 = 1.0f;

#line 1886
            }

            bool _S473 = texNm_1 > 0U;

#line 1888
            if(_S473)
            {

#line 1888
                _S449 = true;

#line 1888
            }
            else
            {

#line 1888
                _S449 = aniso_0 > 9.9999997473787516e-05f;

#line 1888
            }

#line 1888
            if(_S449)
            {

                float det_1 = _S458 - _S460 * _S459;

#line 1891
                float3 _S474 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S457)  - e2_1 * float3(_S459) ) / _S474;
                float3 dPdv_1 = (e2_1 * float3(_S456)  - e1_1 * float3(_S460) ) / _S474;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1895
                    _S450 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1895
                }
                else
                {

#line 1895
                    _S450 = false;

#line 1895
                }

#line 1895
                if(_S450)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S473)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1903
                            n_13 = - bt_2;

#line 1903
                        }
                        else
                        {

#line 1903
                            n_13 = bt_2;

#line 1903
                        }

#line 1903
                        float3 _S475 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_52);

                        float3 nt_1 = _S475 * float3(2.0f)  - float3(1.0f) ;
                        uint _S476 = mi_2 + 14U;

#line 1906
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_52->materials_0[_S476]))  * tg_3 + float3((nt_1.y * kernelContext_52->materials_0[_S476]))  * n_13 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1907
                            uvTg_0 = ns_4;

#line 1907
                        }
                        else
                        {

#line 1907
                            uvTg_0 = - ns_4;

#line 1907
                        }

#line 1907
                        n_13 = uvTg_0;

#line 1900
                    }
                    else
                    {

#line 1900
                        n_13 = n_12;

#line 1900
                    }

#line 1900
                    hasUvTg_0 = true;

#line 1900
                    uvTg_0 = tg_3;

#line 1895
                }
                else
                {

#line 1895
                    n_13 = n_12;

#line 1895
                    hasUvTg_0 = false;

#line 1895
                    uvTg_0 = _S447;

#line 1895
                }

#line 1888
            }
            else
            {

#line 1888
                n_13 = n_12;

#line 1888
                hasUvTg_0 = false;

#line 1888
                uvTg_0 = _S447;

#line 1888
            }

#line 1848
        }
        else
        {

#line 1848
            n_13 = n_12;

#line 1848
            texEmission_0 = _S445;

#line 1848
            texRM_0 = _S444;

#line 1848
            texTransMul_0 = 1.0f;

#line 1848
            texSssMul_0 = 1.0f;

#line 1848
            hasUvTg_0 = false;

#line 1848
            uvTg_0 = _S447;

#line 1848
            anisoTexVal_0 = _S446;

#line 1848
            texCoatMul_0 = 1.0f;

#line 1848
            texCoatRoughMul_0 = 1.0f;

#line 1848
            texSheenColMul_0 = _S445;

#line 1848
            texSheenRoughMul_0 = 1.0f;

#line 1848
            albedo_4 = albedo_2;

#line 1848
        }

#line 1914
        float woN_0 = dot(n_13, wo_2);

#line 1914
        float3 n_14;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1915
            n_14 = normalize(n_13 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1915
        }
        else
        {

#line 1915
            n_14 = n_13;

#line 1915
        }


        float3 _S477 = float3(kernelContext_52->materials_0[mi_2 + 3U], kernelContext_52->materials_0[mi_2 + 4U], kernelContext_52->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1920
            uint _S478 = emitMask_0(_S389, kernelContext_52);

#line 1920
            uint _S479 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_52);

#line 1920
            _S449 = (_S478 & _S479) == 0U;

#line 1920
        }
        else
        {

#line 1920
            _S449 = false;

#line 1920
        }

#line 1920
        float3 le_1;

#line 1920
        if(_S449)
        {

#line 1920
            le_1 = _S447;

#line 1920
        }
        else
        {

#line 1920
            le_1 = _S477;

#line 1920
        }

#line 1920
        float3 _S480 = float3(0.0f) ;

#line 1920
        float eta_2;

        if(any(le_1 > _S480))
        {

            uint eb_0 = kernelContext_52->instances_0[_S390] & 16777215U;

            bool _S481 = eb_0 != 0U;

#line 1927
            if(_S481)
            {
                uint e_2 = (eb_0 - 1U + _S392) * 16U;
                float _S482 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                float _S483 = areaSpreadFactor_0(_S482, kernelContext_52->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1934
                        _S450 = _S426;

#line 1934
                    }
                    else
                    {

#line 1934
                        _S450 = false;

#line 1934
                    }

#line 1934
                    if(_S450)
                    {

#line 1934
                        wB_0 = 1.0f;

#line 1934
                    }
                    else
                    {

#line 1934
                        wB_0 = 1.0f - wDist_0;

#line 1934
                    }

#line 1934
                    float pl_1 = wB_0 * kernelContext_52->emitters_0[e_2 + 13U] * _S404 * _S404 / (kernelContext_52->emitters_0[e_2 + 12U] * _S482);

#line 1934
                    wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1932
                }
                else
                {

#line 1932
                    wB_0 = 1.0f;

#line 1932
                }

#line 1924
                float _S484 = wB_0;

#line 1924
                wB_0 = _S483;

#line 1924
                eta_2 = _S484;


            }
            else
            {

#line 1927
                wB_0 = 1.0f;

#line 1927
                eta_2 = 1.0f;

#line 1927
            }

#line 1939
            float3 emitContrib_0 = thr_1 * (le_1 * float3(wB_0) ) * float3(eta_2) ;

#line 1939
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, emitContrib_0, kernelContext_52);

            if(alive_0)
            {
                if(_S481)
                {

#line 1943
                    k_6 = emitterLightGroup_0(kernelContext_52->emitters_0[(eb_0 - 1U + _S392) * 16U + 15U]);

#line 1943
                }
                else
                {

#line 1943
                    k_6 = 0U;

#line 1943
                }

#line 1943
                addLightGroup_0(pixel_10, k_6, emitContrib_0, kernelContext_52);

#line 1941
            }

#line 1946
            if(_S426)
            {

#line 1946
                _S450 = st_2->gi_0;

#line 1946
            }
            else
            {

#line 1946
                _S450 = false;

#line 1946
            }

#line 1946
            if(_S450)
            {


                uint _S485 = restirScratch_0(pixel_10) + 18U;

#line 1950
                k_6 = 0U;
                for(;;)
                {

#line 1951
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1951
                        break;
                    }

#line 1952
                    float device* _S486 = kernelContext_52->restir_0+(_S485 + k_6);

#line 1952
                    *_S486 = *_S486 + emitContrib_0[k_6];

#line 1951
                    k_6 = k_6 + 1U;

#line 1951
                }

#line 1946
            }

#line 1922
        }

#line 1955
        float metallic_1 = kernelContext_52->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_52->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = clamp(kernelContext_52->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);
        float ior_2 = kernelContext_52->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_52->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1960
            _S450 = transmission_2 > 0.0f;

#line 1960
        }
        else
        {

#line 1960
            _S450 = false;

#line 1960
        }

#line 1960
        float sss_0;

#line 1960
        float3 thr_2;

#line 1960
        if(_S450)
        {


            if(chan_2 < int(0))
            {
                float _S487 = Rng_next_0(&rng_6);

#line 1966
                int _S488 = min(int(_S487 * 3.0f), int(2));
                if(_S488 == int(0))
                {

#line 1967
                    wB_0 = 1.0f;

#line 1967
                }
                else
                {

#line 1967
                    wB_0 = 0.0f;

#line 1967
                }

#line 1967
                if(_S488 == int(1))
                {

#line 1967
                    eta_2 = 1.0f;

#line 1967
                }
                else
                {

#line 1967
                    eta_2 = 0.0f;

#line 1967
                }

#line 1967
                if(_S488 == int(2))
                {

#line 1967
                    sss_0 = 1.0f;

#line 1967
                }
                else
                {

#line 1967
                    sss_0 = 0.0f;

#line 1967
                }

#line 1967
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1967
                chan_1 = _S488;

#line 1967
                thr_2 = thr_3;

#line 1964
            }
            else
            {

#line 1964
                chan_1 = chan_2;

#line 1964
                thr_2 = thr_1;

#line 1964
            }

#line 1964
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1960
        }
        else
        {

#line 1960
            wB_0 = ior_2;

#line 1960
            chan_1 = chan_2;

#line 1960
            thr_2 = thr_1;

#line 1960
        }

#line 1960
        bool _S489;

#line 1973
        if(_S426)
        {

#line 1973
            _S489 = st_2->gi_0;

#line 1973
        }
        else
        {

#line 1973
            _S489 = false;

#line 1973
        }

#line 1973
        bool _S490;

#line 1973
        if(_S489)
        {

#line 1973
            _S490 = transmission_2 > 0.0f;

#line 1973
        }
        else
        {

#line 1973
            _S490 = false;

#line 1973
        }

#line 1973
        if(_S490)
        {

#line 1974
            *(kernelContext_52->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1973
        }

        float _S491 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1976
            eta_2 = wB_0;

#line 1976
        }
        else
        {

#line 1976
            eta_2 = 1.0f / wB_0;

#line 1976
        }

        if(sssCompiled_0)
        {

#line 1978
            sss_0 = clamp(kernelContext_52->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 1978
        }
        else
        {

#line 1978
            sss_0 = 0.0f;

#line 1978
        }

#line 1978
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1979
            sssRad_1 = float3(kernelContext_52->materials_0[mi_2 + 25U], kernelContext_52->materials_0[mi_2 + 26U], kernelContext_52->materials_0[mi_2 + 27U]);

#line 1979
        }
        else
        {

#line 1979
            sssRad_1 = _S447;

#line 1979
        }
        float _S492 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1980
        bool _S493;
        if(sssCompiled_0)
        {

#line 1981
            _S493 = outside_1;

#line 1981
        }
        else
        {

#line 1981
            _S493 = false;

#line 1981
        }

#line 1981
        bool _S494;

#line 1981
        if(_S493)
        {

#line 1981
            _S494 = sss_0 > 0.0010000000474974513f;

#line 1981
        }
        else
        {

#line 1981
            _S494 = false;

#line 1981
        }

#line 1981
        bool _S495;

#line 1981
        if(_S494)
        {

#line 1981
            _S495 = _S492 > 9.9999997473787516e-06f;

#line 1981
        }
        else
        {

#line 1981
            _S495 = false;

#line 1981
        }

#line 1981
        bool _S496;

#line 1981
        if(_S495)
        {

#line 1981
            _S496 = metallic_1 < 0.99900001287460327f;

#line 1981
        }
        else
        {

#line 1981
            _S496 = false;

#line 1981
        }

#line 1981
        bool useRwSss_0;

#line 1981
        if(_S496)
        {

#line 1981
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1981
        }
        else
        {

#line 1981
            useRwSss_0 = false;

#line 1981
        }

#line 1981
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1982
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1982
        }
        else
        {

#line 1982
            sssEff_0 = 0.0f;

#line 1982
        }

        thread float3 T_2;

#line 1984
        thread float3 B_2;

#line 1984
        float alphaX_1;

#line 1984
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_14 * float3(dot(n_14, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S497 = normalize(tg_4);

#line 1994
                    T_2 = _S497;
                    B_2 = cross(n_14, _S497);

#line 1992
                }
                else
                {

#line 1999
                    basis_0(n_14, &T_2, &B_2);

#line 1992
                }

#line 1989
            }
            else
            {

#line 2004
                basis_0(n_14, &T_2, &B_2);

#line 1989
            }

#line 2006
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S498 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S499 = mapDir_1.x;

#line 2016
                    float _S500 = mapDir_1.y;

#line 2016
                    qLobe_0 = float2(cs_1 * _S499 - sn_0 * _S500, sn_0 * _S499 + cs_1 * _S500);

#line 2013
                }
                else
                {

#line 2013
                    qLobe_0 = _S498;

#line 2013
                }

#line 2013
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2009
            }
            else
            {

#line 2009
                qLobe_0 = _S498;

#line 2009
                alphaX_1 = aniso_0;

#line 2009
            }

#line 2020
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_14, tRot_0);

#line 2022
            alphaX_1 = max(mix(_S491, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1987
        }
        else
        {

#line 2028
            basis_0(n_14, &T_2, &B_2);

#line 2028
            alphaX_1 = _S491;

#line 1987
        }

#line 2030
        float _S501 = max(dot(wo_2, n_14), 9.9999997473787516e-05f);

#line 2030
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S501);
        float fSel_1 = fresnelDielectric_0(_S501, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_4;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S491;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S491;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S491 * _S491));

#line 2042
        bool _S502;
        if(kernelContext_52->params_0[int(29)] != 0U)
        {

#line 2043
            _S502 = transmission_2 < 1.0f;

#line 2043
        }
        else
        {

#line 2043
            _S502 = false;

#line 2043
        }

#line 2043
        float _S503;
        if(_S502)
        {

#line 2044
            float _S504 = ggxAlbedo_0(_S501, alphaEff_0, kernelContext_52);

#line 2044
            _S503 = fSel_1 * _S504;

#line 2044
        }
        else
        {

#line 2044
            _S503 = fSel_1;

#line 2044
        }

#line 2043
        (&surf_3)->fSelEval_0 = _S503;

#line 2048
        (&surf_3)->tComp_0 = 1.0f;

#line 2048
        bool _S505;
        if(kernelContext_52->params_0[int(29)] != 0U)
        {

#line 2049
            _S505 = transmission_2 > 0.0f;

#line 2049
        }
        else
        {

#line 2049
            _S505 = false;

#line 2049
        }

#line 2049
        bool _S506;

#line 2049
        if(_S505)
        {

#line 2049
            _S506 = rough_1 > 0.0f;

#line 2049
        }
        else
        {

#line 2049
            _S506 = false;

#line 2049
        }

#line 2049
        if(_S506)
        {

#line 2049
            float _S507 = dielectricAlbedo_0(_S501, rough_1, wB_0, outside_1, kernelContext_52);
            (&surf_3)->tComp_0 = 1.0f / max(_S507, 0.10000000149011612f);

#line 2049
        }

#line 2049
        float _S508;


        if(outside_1)
        {

#line 2052
            _S508 = clamp(kernelContext_52->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2052
        }
        else
        {

#line 2052
            _S508 = 0.0f;

#line 2052
        }

#line 2052
        (&surf_3)->coat_0 = _S508;
        float coatR_0 = clamp(kernelContext_52->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
        (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S501, 1.5f);
        (&surf_3)->coatP_0 = _S508 * coatF_0;

#line 2056
        bool _S509;
        if(kernelContext_52->params_0[int(29)] != 0U)
        {

#line 2057
            _S509 = ((&surf_3)->coat_0) > 0.0f;

#line 2057
        }
        else
        {

#line 2057
            _S509 = false;

#line 2057
        }

#line 2057
        float _S510;
        if(_S509)
        {

#line 2058
            float _S511 = ggxAlbedo_0(_S501, (&surf_3)->coatAlpha_0, kernelContext_52);

#line 2058
            _S510 = (&surf_3)->coatP_0 * _S511;

#line 2058
        }
        else
        {

#line 2058
            _S510 = (&surf_3)->coatP_0;

#line 2058
        }

#line 2057
        (&surf_3)->coatAtten_0 = _S510;

#line 2057
        float3 _S512;


        if(outside_1)
        {

#line 2060
            _S512 = float3(kernelContext_52->materials_0[mi_2 + 18U], kernelContext_52->materials_0[mi_2 + 19U], kernelContext_52->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2060
        }
        else
        {

#line 2060
            _S512 = _S447;

#line 2060
        }

#line 2060
        (&surf_3)->sheenColor_0 = _S512;
        float _S513 = max(_S512.x, max(_S512.y, _S512.z));
        float _S514 = max(kernelContext_52->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S514 * _S514;

#line 2063
        float _S515;
        if(_S513 > 0.0f)
        {

#line 2064
            float _S516 = sheenAlbedo_0(_S501, _S514, kernelContext_52);

#line 2064
            _S515 = _S513 * _S516;

#line 2064
        }
        else
        {

#line 2064
            _S515 = 0.0f;

#line 2064
        }

#line 2064
        (&surf_3)->sheenP_0 = _S515;

#line 2064
        bool _S517;

#line 2071
        if(sssCompiled_0)
        {

#line 2071
            _S517 = sssEff_0 > 0.0f;

#line 2071
        }
        else
        {

#line 2071
            _S517 = false;

#line 2071
        }

#line 2071
        float metallic_2;

#line 2071
        float transmission_3;

#line 2071
        float diffSurfaceShare_0;

#line 2071
        float neeSurfaceScale_0;

#line 2071
        float fSel_2;

#line 2071
        float pSssBranch_0;

#line 2071
        float3 p_16;

#line 2071
        float3 n_15;

#line 2071
        float3 woL_8;

#line 2071
        float3 ng_2;

#line 2071
        float3 hit_2;

#line 2071
        float3 thr_4;

#line 2071
        float3 albedo_5;

#line 2071
        if(_S517)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S518 = Rng_next_0(&rng_6);

#line 2075
            if(_S518 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2077
                thread float3 ngExit_1;

#line 2077
                thread float3 nExit_1;

#line 2077
                thread float3 rwThr_1;

#line 2077
                bool _S519 = randomWalkSss_0(_S389, hit_1, envCol_0, albedo_4, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_52);
                if(!_S519)
                {

#line 2078
                    alive_0 = false;

#line 2078
                    thr_1 = thr_2;
                    break;
                }


                float3 _S520 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S521 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2091
                (&surf_3)->albedo_1 = _S445;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S447;

#line 2100
                metallic_2 = 0.0f;

#line 2100
                transmission_3 = 0.0f;

#line 2100
                p_16 = _S520;

#line 2100
                n_15 = nExit_1;

#line 2100
                woL_8 = _S521;

#line 2100
                diffSurfaceShare_0 = 1.0f;

#line 2100
                neeSurfaceScale_0 = 1.0f;

#line 2100
                ng_2 = ngExit_1;

#line 2100
                hit_2 = pExit_1;

#line 2100
                fSel_2 = 0.0f;

#line 2100
                pSssBranch_0 = 0.0f;

#line 2100
                thr_4 = thr_5;

#line 2100
                albedo_5 = _S445;

#line 2075
            }
            else
            {

#line 2105
                float _S522 = 1.0f - sssEff_0;
                float _S523 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2106
                metallic_2 = metallic_1;

#line 2106
                transmission_3 = transmission_2;

#line 2106
                p_16 = p_15;

#line 2106
                n_15 = n_14;

#line 2106
                woL_8 = woL_7;

#line 2106
                diffSurfaceShare_0 = _S522;

#line 2106
                neeSurfaceScale_0 = _S523;

#line 2106
                ng_2 = envCol_0;

#line 2106
                hit_2 = hit_1;

#line 2106
                fSel_2 = fSel_1;

#line 2106
                pSssBranch_0 = pSssBranch_1;

#line 2106
                thr_4 = thr_2;

#line 2106
                albedo_5 = albedo_4;

#line 2075
            }

#line 2071
        }
        else
        {

#line 2071
            metallic_2 = metallic_1;

#line 2071
            transmission_3 = transmission_2;

#line 2071
            p_16 = p_15;

#line 2071
            n_15 = n_14;

#line 2071
            woL_8 = woL_7;

#line 2071
            diffSurfaceShare_0 = 1.0f;

#line 2071
            neeSurfaceScale_0 = 1.0f;

#line 2071
            ng_2 = envCol_0;

#line 2071
            hit_2 = hit_1;

#line 2071
            fSel_2 = fSel_1;

#line 2071
            pSssBranch_0 = 0.0f;

#line 2071
            thr_4 = thr_2;

#line 2071
            albedo_5 = albedo_4;

#line 2071
        }

#line 2071
        bool _S524;

#line 2112
        if(nrcCompiled_0)
        {

#line 2112
            _S524 = kernelContext_52->params_0[int(44)] != 0U;

#line 2112
        }
        else
        {

#line 2112
            _S524 = false;

#line 2112
        }

#line 2112
        bool _S525;

#line 2112
        if(_S524)
        {

#line 2112
            _S525 = _S426;

#line 2112
        }
        else
        {

#line 2112
            _S525 = false;

#line 2112
        }

#line 2112
        bool _S526;

#line 2112
        if(_S525)
        {

#line 2112
            _S526 = cls_4 == 0U;

#line 2112
        }
        else
        {

#line 2112
            _S526 = false;

#line 2112
        }

#line 2112
        bool _S527;

#line 2112
        if(_S526)
        {

#line 2112
            _S527 = !st_2->gi_0;

#line 2112
        }
        else
        {

#line 2112
            _S527 = false;

#line 2112
        }

#line 2112
        bool _S528;

#line 2112
        if(_S527)
        {

#line 2112
            bool _S529 = nrcFallback_0(pixel_10, kernelContext_52);

#line 2112
            _S528 = !_S529;

#line 2112
        }
        else
        {

#line 2112
            _S528 = false;

#line 2112
        }

#line 2112
        bool _S530;
        if(_S528)
        {

#line 2113
            _S530 = metallic_2 == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S530 = false;

#line 2113
        }

#line 2113
        bool _S531;

#line 2113
        if(_S530)
        {

#line 2113
            _S531 = transmission_3 == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S531 = false;

#line 2113
        }

#line 2113
        bool _S532;

#line 2113
        if(_S531)
        {

#line 2113
            _S532 = ((&surf_3)->coat_0) == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S532 = false;

#line 2113
        }

#line 2113
        bool _S533;

#line 2113
        if(_S532)
        {

#line 2113
            _S533 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S533 = false;

#line 2113
        }

#line 2113
        bool nrcCut_0;

#line 2113
        if(_S533)
        {

#line 2113
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2113
        }
        else
        {

#line 2113
            nrcCut_0 = false;

#line 2113
        }

#line 2113
        k_6 = 0U;



        for(;;)
        {

#line 2117
            if(k_6 < _S383)
            {
            }
            else
            {

#line 2117
                break;
            }
            uint o_7 = k_6 * 20U;
            float3 col_0 = float3((as_type<float>((kernelContext_52->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_52->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_52->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_52->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 2124
                if(alive_0)
                {

#line 2124
                    _S373 = _S391;

#line 2124
                }
                else
                {

#line 2124
                    _S373 = false;

#line 2124
                }

#line 2124
                _S373 = !_S373;

#line 2124
            }
            else
            {

#line 2124
                _S373 = false;

#line 2124
            }

#line 2124
            if(_S373)
            {

#line 2125
                k_6 = k_6 + 1U;

#line 2117
                continue;
            }

#line 2127
            uint _S534 = kernelContext_52->lights_0[o_7 + 14U];

#line 2127
            uint _S535 = recvMask_0(_S389, kernelContext_52);

#line 2127
            if((_S534 & _S535) == 0U)
            {

#line 2128
                k_6 = k_6 + 1U;

#line 2117
                continue;
            }

#line 2129
            float lRadius_0 = (as_type<float>((kernelContext_52->lights_0[o_7 + 16U])));



            if(kernelContext_52->lights_0[o_7] == 1U)
            {

#line 2133
                _S374 = true;

#line 2133
            }
            else
            {

#line 2133
                _S374 = virt_0;

#line 2133
            }

#line 2133
            if(_S374)
            {
                float3 wi_7 = - normalize(vec_0);
                if(kernelContext_52->lights_0[o_7] == 1U)
                {

#line 2136
                    chooseEnv_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 2136
                }
                else
                {

#line 2136
                    chooseEnv_0 = false;

#line 2136
                }

#line 2136
                if(chooseEnv_0)
                {
                    float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                    float u1_4 = Rng_next_0(&rng_6);
                    float u2_4 = Rng_next_0(&rng_6);
                    float cosT_3 = mix(cosMax_0, 1.0f, u1_4);
                    float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                    float phi_4 = 6.2831854820251465f * u2_4;
                    thread float3 lt_0;

#line 2144
                    thread float3 lb_0;
                    basis_0(wi_7, &lt_0, &lb_0);

#line 2145
                    wi_6 = normalize(lt_0 * float3((cos(phi_4) * sinT_1))  + lb_0 * float3((sin(phi_4) * sinT_1))  + wi_7 * float3(cosT_3) );

#line 2136
                }
                else
                {

#line 2136
                    wi_6 = wi_7;

#line 2136
                }

#line 2136
                dist_4 = 1.00000001504746622e+30f;

#line 2136
                li_0 = col_0;

#line 2133
            }
            else
            {

#line 2153
                float3 toL_1 = vec_0 - p_16;
                float _S536 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                float dist_5 = sqrt(_S536);
                float3 wi_8 = toL_1 / float3(dist_5) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 2157
                    chooseEnv_0 = dist_5 > lRadius_0;

#line 2157
                }
                else
                {

#line 2157
                    chooseEnv_0 = false;

#line 2157
                }

#line 2157
                if(chooseEnv_0)
                {
                    float _S537 = Rng_next_0(&rng_6);

#line 2159
                    float r_8 = lRadius_0 * sqrt(_S537);
                    float _S538 = Rng_next_0(&rng_6);

#line 2160
                    float phi_5 = 6.2831854820251465f * _S538;
                    thread float3 lt_1;

#line 2161
                    thread float3 lb_1;
                    basis_0(wi_8, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_5))  + lb_1 * float3(sin(phi_5)) ) * float3(r_8)  - p_16;

                    float dist_6 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2166
                    wi_6 = toS_0 / float3(dist_6) ;

#line 2166
                    dist_4 = dist_6;

#line 2157
                }
                else
                {

#line 2157
                    wi_6 = wi_8;

#line 2157
                    dist_4 = dist_5;

#line 2157
                }

#line 2169
                float3 li_2 = col_0 / float3(_S536) ;
                uint _S539 = o_7 + 15U;

#line 2170
                if(kernelContext_52->lights_0[_S539] != 0U)
                {

#line 2170
                    float _S540 = iesFactor_0(kernelContext_52->lights_0[_S539] - 1U, - wi_6, kernelContext_52);

#line 2170
                    li_0 = li_2 * float3(_S540) ;

#line 2170
                }
                else
                {

#line 2170
                    li_0 = li_2;

#line 2170
                }

                if(kernelContext_52->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_52->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_52->lights_0[o_7 + 10U])))), - wi_6) * (as_type<float>((kernelContext_52->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_52->lights_0[o_7 + 12U]))));

#line 2175
                    li_1 = li_0 * float3((att_0 * att_0)) ;

#line 2172
                }
                else
                {

#line 2172
                    li_1 = li_0;

#line 2172
                }

#line 2172
                li_0 = li_1;

#line 2133
            }

#line 2179
            float c_12 = dot(n_15, wi_6);
            if(c_12 > 0.0f)
            {

#line 2180
                bool _S541 = occluded_0(p_16, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_52);


                if(alive_0)
                {

#line 2183
                    track_0 = _S391;

#line 2183
                }
                else
                {

#line 2183
                    track_0 = false;

#line 2183
                }
                bool _S542 = !_S541;

#line 2184
                if(_S542)
                {

#line 2184
                    chooseEnv_0 = true;

#line 2184
                }
                else
                {

#line 2184
                    chooseEnv_0 = track_0;

#line 2184
                }

#line 2184
                if(chooseEnv_0)
                {
                    float3 _S543 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2186
                    thread Surface_0 _S544 = surf_3;

#line 2186
                    Lobes_0 _S545 = evalLobes_0(&_S544, woL_8, _S543, kernelContext_52);

#line 2186
                    thread Lobes_0 l_4 = _S545;
                    float3 _S546 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2187
                    (&l_4)->diffuse_0 = _S546;
                    float3 cd_1 = thr_4 * _S546 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S542)
                    {

#line 2190
                        _S375 = !virt_0;

#line 2190
                    }
                    else
                    {

#line 2190
                        _S375 = false;

#line 2190
                    }

#line 2190
                    if(_S375)
                    {

#line 2190
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_52);

#line 2190
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2194
                            vv_0 = 0.0f;

#line 2194
                        }
                        else
                        {

#line 2194
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2194
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S541)
                        {

#line 2196
                            us_0 = 0.0f;

#line 2196
                        }
                        else
                        {

#line 2196
                            us_0 = vv_0;

#line 2196
                        }

#line 2196
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S547 = kernelContext_52->lights_0[o_7 + 13U];

#line 2197
                        float3 _S548 = float3(c_12) ;

#line 2197
                        float3 _S549 = cd_1 / _S548;

#line 2197
                        float3 _S550 = cs_2 / _S548;

#line 2197
                        if(_S541)
                        {

#line 2197
                            _S377 = 0.0f;

#line 2197
                        }
                        else
                        {

#line 2197
                            _S377 = 1.0f;

#line 2197
                        }

#line 2197
                        if(_S541)
                        {

#line 2197
                            _S378 = 0.0f;

#line 2197
                        }
                        else
                        {

#line 2197
                            _S378 = c_12;

#line 2197
                        }

#line 2197
                        addSlot_0(pixel_10, _S547, _S549, _S550, wi_6, _S377, _S378, kernelContext_52);
                        if(_S542)
                        {

#line 2198
                            _S376 = !virt_0;

#line 2198
                        }
                        else
                        {

#line 2198
                            _S376 = false;

#line 2198
                        }

#line 2198
                        if(_S376)
                        {

#line 2198
                            addLightGroup_0(pixel_10, kernelContext_52->lights_0[o_7 + 17U], cd_1 + cs_2, kernelContext_52);

#line 2198
                        }

#line 2192
                    }

#line 2184
                }

#line 2180
            }
            else
            {

#line 2203
                if(!virt_0)
                {

#line 2203
                    chooseEnv_0 = transmission_3 > 0.0f;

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

#line 2203
                    _S375 = metallic_2 < 1.0f;

#line 2203
                }
                else
                {

#line 2203
                    _S375 = false;

#line 2203
                }

#line 2203
                if(_S375)
                {

#line 2203
                    _S376 = _S491 >= 0.0020000000949949026f;

#line 2203
                }
                else
                {

#line 2203
                    _S376 = false;

#line 2203
                }

#line 2203
                if(_S376)
                {

#line 2203
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2203
                }
                else
                {

#line 2203
                    suits_0 = false;

#line 2203
                }

#line 2203
                if(suits_0)
                {

#line 2203
                    bool _S551 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S404), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_52);


                    if(!_S551)
                    {
                        float3 _S552 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2208
                        thread Surface_0 _S553 = surf_3;

#line 2208
                        float3 _S554 = evalTransmissive_0(&_S553, woL_8, _S552);
                        float3 ct_0 = thr_4 * _S554 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S480))
                        {

#line 2211
                            if(_S391)
                            {

#line 2211
                                lobeCls_0 = 2U;

#line 2211
                            }
                            else
                            {

#line 2211
                                lobeCls_0 = cls_4;

#line 2211
                            }

#line 2211
                            Parts_add_0(&st_2->parts_0, depth_6, lobeCls_0, ct_0, kernelContext_52);

#line 2210
                        }

#line 2206
                    }

#line 2203
                }

#line 2180
            }

#line 2117
            k_6 = k_6 + 1U;

#line 2117
        }

#line 2219
        uint _S555 = _S389 + 1U;

#line 2219
        uint objMat_4 = packObjMat_0(_S555, kernelContext_52->instances_0[_S440] + 1U);

#line 2219
        float _S556 = pf_0(11U, kernelContext_52);

#line 2219
        float _S557 = pf_0(15U, kernelContext_52);

#line 2219
        float _S558 = pf_0(19U, kernelContext_52);
        float3 camOrg_0 = float3(_S556, _S557, _S558);

#line 2220
        float _S559 = pf_0(10U, kernelContext_52);

#line 2220
        float _S560 = pf_0(14U, kernelContext_52);

#line 2220
        float _S561 = pf_0(18U, kernelContext_52);

        float _S562 = max(dot(p_16 - camOrg_0, - float3(_S559, _S560, _S561)), 0.0f);
        if(restirCompiled_0)
        {

#line 2223
            _S373 = _S391;

#line 2223
        }
        else
        {

#line 2223
            _S373 = false;

#line 2223
        }

#line 2223
        if(_S373)
        {

#line 2223
            _S374 = kernelContext_52->params_0[int(36)] != 0U;

#line 2223
        }
        else
        {

#line 2223
            _S374 = false;

#line 2223
        }

#line 2223
        bool _S563;

#line 2223
        bool reDI_0;

#line 2223
        bool ok_0;

#line 2223
        if(_S374)
        {

#line 2223
            float _S564 = pf_0(3U, kernelContext_52);

            if(_S564 == 0.0f)
            {

#line 2225
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2225
            }
            else
            {

#line 2225
                chooseEnv_0 = false;

#line 2225
            }

#line 2225
            if(chooseEnv_0)
            {

#line 2225
                _S375 = sssEff_0 <= 0.0099999997764825821f;

#line 2225
            }
            else
            {

#line 2225
                _S375 = false;

#line 2225
            }

#line 2225
            if(_S375)
            {

#line 2225
                _S376 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2225
            }
            else
            {

#line 2225
                _S376 = false;

#line 2225
            }
            if(_S376)
            {

#line 2226
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2226
                    suits_0 = true;

#line 2226
                }
                else
                {

#line 2226
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2226
                }

#line 2226
            }
            else
            {

#line 2226
                suits_0 = false;

#line 2226
            }
            if(suits_0)
            {

#line 2227
                _S563 = (kernelContext_52->params_0[int(36)] & 1U) != 0U;

#line 2227
            }
            else
            {

#line 2227
                _S563 = false;

#line 2227
            }

#line 2227
            if(_S563)
            {

#line 2227
                reDI_0 = emitterCount_0 > 0U;

#line 2227
            }
            else
            {

#line 2227
                reDI_0 = false;

#line 2227
            }

            if(suits_0)
            {

#line 2229
                ok_0 = (kernelContext_52->params_0[int(36)] & 2U) != 0U;

#line 2229
            }
            else
            {

#line 2229
                ok_0 = false;

#line 2229
            }

#line 2229
            if(ok_0)
            {

#line 2229
                track_0 = !alive_0;

#line 2229
            }
            else
            {

#line 2229
                track_0 = false;

#line 2229
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 2232
                restirGbuffer_0(pixel_10, p_16, n_15, _S562, (&surf_3)->alpha_1, objMat_4, kernelContext_52);


                if(track_0)
                {

#line 2235
                    thread Surface_0 _S565 = surf_3;

#line 2235
                    restirGIPrepare_0(pixel_10, objMat_4, p_16, n_15, _S562, &_S565, T_2, B_2, woL_8, &rng_6, kernelContext_52);

#line 2235
                }

#line 2232
            }
            else
            {

#line 2232
                restirClear_0(pixel_10, kernelContext_52);

#line 2232
            }

#line 2223
        }
        else
        {

#line 2223
            reDI_0 = false;

#line 2223
        }

#line 2241
        if(reDI_0)
        {

#line 2241
            uint _S566 = recvMask_0(_S389, kernelContext_52);

#line 2241
            thread Surface_0 _S567 = surf_3;

#line 2241
            RestirPick_0 _S568 = restirDI_0(pixel_10, _S566, objMat_4, p_16, n_15, _S562, &_S567, T_2, B_2, woL_8, &rng_6, kernelContext_52);


            if(_S568.valid_0)
            {


                uint _S569 = _S568.e_1 - 1U;

#line 2248
                uint _S570 = recvMask_0(_S389, kernelContext_52);

#line 2246
                thread float3 wi_9;

#line 2246
                thread float3 g_4;
                thread float dist_7;

#line 2247
                thread float cosi_5;

#line 2247
                thread float plsa_5;

#line 2247
                bool _S571 = restirLight_0(_S569, _S570, _S568.x_6, p_16, n_15, &wi_9, &dist_7, &cosi_5, &g_4, &plsa_5, kernelContext_52);


                bool _S572 = !_S568.occ_0;

#line 2250
                if(_S572)
                {

#line 2250
                    chooseEnv_0 = true;

#line 2250
                }
                else
                {

#line 2250
                    chooseEnv_0 = alive_0;

#line 2250
                }

#line 2250
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_5);

#line 2252
                    thread Surface_0 _S573 = surf_3;

#line 2252
                    float _S574 = restirMis_0(&_S573, woL_8, wiL_7, plsa_5);

#line 2252
                    thread Surface_0 _S575 = surf_3;

#line 2252
                    Lobes_0 _S576 = evalLobes_0(&_S575, woL_8, wiL_7, kernelContext_52);

#line 2252
                    float3 _S577 = float3((_S574 * _S568.W_0)) ;


                    float3 cd_2 = thr_4 * _S576.diffuse_0 * g_4 * _S577;
                    float3 cs_3 = thr_4 * _S576.specular_1 * g_4 * _S577;
                    if(_S572)
                    {
                        float3 _S578 = cd_2 + cs_3;

#line 2259
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, _S578, cd_2, cs_3, kernelContext_52);
                        if(alive_0)
                        {

#line 2260
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_52->emitters_0[_S569 * 16U + 15U]), _S578, kernelContext_52);

#line 2260
                        }

#line 2257
                    }

#line 2263
                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S568.occ_0)
                        {

#line 2267
                            dist_4 = 0.0f;

#line 2267
                        }
                        else
                        {

#line 2267
                            dist_4 = vv_1;

#line 2267
                        }

#line 2267
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S579 = cd_2 / float3(cosi_5) ;

#line 2268
                        float3 _S580 = cs_3 / float3(cosi_5) ;

#line 2268
                        float3 _S581 = wi_9;

#line 2268
                        if(_S568.occ_0)
                        {

#line 2268
                            vv_0 = 0.0f;

#line 2268
                        }
                        else
                        {

#line 2268
                            vv_0 = 1.0f;

#line 2268
                        }

#line 2268
                        if(_S568.occ_0)
                        {

#line 2268
                            us_0 = 0.0f;

#line 2268
                        }
                        else
                        {

#line 2268
                            us_0 = cosi_5;

#line 2268
                        }

#line 2268
                        addSlot_0(pixel_10, 3U, _S579, _S580, _S581, vv_0, us_0, kernelContext_52);

#line 2263
                    }

#line 2250
                }

#line 2244
            }

#line 2241
        }

#line 2275
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2276
            if(hasEnv_0)
            {

#line 2276
                dist_4 = 1.0f;

#line 2276
            }
            else
            {

#line 2276
                dist_4 = 0.0f;

#line 2276
            }

#line 2276
        }
        else
        {

#line 2276
            dist_4 = wDist_0;

#line 2276
        }
        if(hasEnv_0)
        {

#line 2277
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2277
        }
        else
        {

#line 2277
            chooseEnv_0 = false;

#line 2277
        }
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_52->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2279
            _S375 = !chooseEnv_0;

#line 2279
        }
        else
        {

#line 2279
            _S375 = false;

#line 2279
        }

#line 2279
        if(_S375)
        {

#line 2279
            _S376 = !reDI_0;

#line 2279
        }
        else
        {

#line 2279
            _S376 = false;

#line 2279
        }

#line 2279
        if(_S376)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_6 < 2U)
            {

#line 2283
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2283
            }
            else
            {

#line 2284
                float _S582 = Rng_next_0(&rng_6);

#line 2284
                float _S583 = Rng_next_0(&rng_6);

#line 2284
                qLobe_0 = float2(_S582, _S583);

#line 2283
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
            uint _S584 = e_3 + 15U;

#line 2300
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_52->emitters_0[_S584]);
            if(cosi_6 > 0.0f)
            {

#line 2301
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2301
            }
            else
            {

#line 2301
                suits_0 = false;

#line 2301
            }

#line 2301
            if(suits_0)
            {

#line 2301
                _S563 = sp_1 > 0.0f;

#line 2301
            }
            else
            {

#line 2301
                _S563 = false;

#line 2301
            }

#line 2301
            if(_S563)
            {

#line 2301
                uint _S585 = (as_type<uint>((kernelContext_52->emitters_0[e_3 + 14U])));

#line 2301
                uint _S586 = recvMask_0(_S389, kernelContext_52);

#line 2301
                ok_0 = (_S585 & _S586) != 0U;

#line 2301
            }
            else
            {

#line 2301
                ok_0 = false;

#line 2301
            }

#line 2301
            if(ok_0)
            {

#line 2301
                bool _S587 = occluded_0(p_16, wi_10, dist_8 * 0.99900001287460327f, kernelContext_52);


                if(alive_0)
                {

#line 2304
                    track_0 = _S391;

#line 2304
                }
                else
                {

#line 2304
                    track_0 = false;

#line 2304
                }
                bool _S588 = !_S587;

#line 2305
                bool _S589;

#line 2305
                if(_S588)
                {

#line 2305
                    _S589 = true;

#line 2305
                }
                else
                {

#line 2305
                    _S589 = track_0;

#line 2305
                }

#line 2305
                if(_S589)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_52->emitters_0[e_3 + 13U] * d2_1 / (kernelContext_52->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_10, T_2), dot(wi_10, B_2), cosi_6);

#line 2308
                    thread Surface_0 _S590 = surf_3;

#line 2308
                    float _S591 = reflectivePdf_0(&_S590, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2310
                        vv_0 = 1.0f;

#line 2310
                    }
                    else
                    {

#line 2310
                        float _S592 = pl_2 * pl_2;

#line 2310
                        vv_0 = _S592 / (_S592 + _S591 * _S591);

#line 2310
                    }
                    float3 le_2 = float3(kernelContext_52->emitters_0[e_3 + 9U], kernelContext_52->emitters_0[e_3 + 10U], kernelContext_52->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2311
                    thread Surface_0 _S593 = surf_3;

#line 2311
                    Lobes_0 _S594 = evalLobes_0(&_S593, woL_8, wiL_8, kernelContext_52);
                    thread Lobes_0 l_5 = _S594;
                    float3 _S595 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2313
                    (&l_5)->diffuse_0 = _S595;

#line 2313
                    float3 _S596 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S595 * le_2 / _S596 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S596 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S588)
                    {

#line 2316
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_52);

#line 2316
                    }

                    if(track_0)
                    {
                        float3 _S597 = cd_3 + cs_4;

#line 2320
                        float vv_2 = lum_0(_S597);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S587)
                        {

#line 2322
                            us_0 = 0.0f;

#line 2322
                        }
                        else
                        {

#line 2322
                            us_0 = vv_2;

#line 2322
                        }

#line 2322
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2322
                        float3 _S598 = float3(cosi_6) ;
                        float3 _S599 = cd_3 / _S598;

#line 2323
                        float3 _S600 = cs_4 / _S598;

#line 2323
                        if(_S587)
                        {

#line 2323
                            _S377 = 0.0f;

#line 2323
                        }
                        else
                        {

#line 2323
                            _S377 = 1.0f;

#line 2323
                        }

#line 2323
                        if(_S587)
                        {

#line 2323
                            _S378 = 0.0f;

#line 2323
                        }
                        else
                        {

#line 2323
                            _S378 = cosi_6;

#line 2323
                        }

#line 2323
                        addSlot_0(pixel_10, 3U, _S599, _S600, wi_10, _S377, _S378, kernelContext_52);
                        if(_S588)
                        {

#line 2324
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_52->emitters_0[_S584]), _S597, kernelContext_52);

#line 2324
                        }

#line 2318
                    }

#line 2305
                }

#line 2301
            }

#line 2279
        }

#line 2331
        if(chooseEnv_0)
        {

            if(depth_6 < 2U)
            {

#line 2334
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2334
            }
            else
            {

#line 2335
                float _S601 = Rng_next_0(&rng_6);

#line 2335
                float _S602 = Rng_next_0(&rng_6);

#line 2335
                qLobe_0 = float2(_S601, _S602);

#line 2334
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2341
            float3 _S603 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_52);

            float cosi_7 = dot(n_15, _S603);
            if(pdfE_0 > 0.0f)
            {

#line 2344
                suits_0 = cosi_7 > 0.0f;

#line 2344
            }
            else
            {

#line 2344
                suits_0 = false;

#line 2344
            }

#line 2344
            if(suits_0)
            {

#line 2344
                bool _S604 = occluded_0(p_16, _S603, 1.00000001504746622e+30f, kernelContext_52);


                if(alive_0)
                {

#line 2347
                    track_0 = _S391;

#line 2347
                }
                else
                {

#line 2347
                    track_0 = false;

#line 2347
                }
                bool _S605 = !_S604;

#line 2348
                if(_S605)
                {

#line 2348
                    _S563 = true;

#line 2348
                }
                else
                {

#line 2348
                    _S563 = track_0;

#line 2348
                }

#line 2348
                if(_S563)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S603, T_2), dot(_S603, B_2), cosi_7);

#line 2351
                    thread Surface_0 _S606 = surf_3;

#line 2351
                    float _S607 = reflectivePdf_0(&_S606, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2353
                        vv_0 = 1.0f;

#line 2353
                    }
                    else
                    {

#line 2353
                        float _S608 = pl_3 * pl_3;

#line 2353
                        vv_0 = _S608 / (_S608 + _S607 * _S607);

#line 2353
                    }

#line 2353
                    thread Surface_0 _S609 = surf_3;

#line 2353
                    Lobes_0 _S610 = evalLobes_0(&_S609, woL_8, wiL_9, kernelContext_52);
                    thread Lobes_0 l_6 = _S610;
                    float3 _S611 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2355
                    (&l_6)->diffuse_0 = _S611;

#line 2355
                    float3 _S612 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S611 * leE_0 / _S612 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S612 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S605)
                    {

#line 2358
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_52);

#line 2358
                    }

                    if(track_0)
                    {
                        float3 _S613 = cd_4 + cs_5;

#line 2362
                        float vv_3 = lum_0(_S613);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S604)
                        {

#line 2364
                            us_0 = 0.0f;

#line 2364
                        }
                        else
                        {

#line 2364
                            us_0 = vv_3;

#line 2364
                        }

#line 2364
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_52->params_0[int(41)] == 0U)
                        {

#line 2365
                            float3 _S614 = float3(cosi_7) ;
                            float3 _S615 = cd_4 / _S614;

#line 2366
                            float3 _S616 = cs_5 / _S614;

#line 2366
                            if(_S604)
                            {

#line 2366
                                _S377 = 0.0f;

#line 2366
                            }
                            else
                            {

#line 2366
                                _S377 = 1.0f;

#line 2366
                            }

#line 2366
                            if(_S604)
                            {

#line 2366
                                _S378 = 0.0f;

#line 2366
                            }
                            else
                            {

#line 2366
                                _S378 = cosi_7;

#line 2366
                            }

#line 2366
                            addSlot_0(pixel_10, 3U, _S615, _S616, _S603, _S377, _S378, kernelContext_52);

#line 2365
                        }

                        if(_S605)
                        {

#line 2367
                            addLightGroup_0(pixel_10, kernelContext_52->params_0[int(110)] & 7U, _S613, kernelContext_52);

#line 2367
                        }

#line 2360
                    }

#line 2348
                }

#line 2344
            }

#line 2331
        }

#line 2374
        if(nrcCut_0)
        {

            float3 _S617 = thr_4 * albedo_5 * float3((1.0f - fSel_2)) ;

#line 2377
            float3 _S618 = nrcQuery_0(p_16, n_15, kernelContext_52);

#line 2377
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S617 * _S618, kernelContext_52);

#line 2377
            alive_0 = false;

#line 2377
            thr_1 = thr_4;

            break;
        }



        bool _S619 = depth_6 < 2U;
        if(_S619)
        {

#line 2385
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 2385
        }
        else
        {

#line 2386
            float _S620 = Rng_next_0(&rng_6);

#line 2386
            float _S621 = Rng_next_0(&rng_6);

#line 2386
            qLobe_0 = float2(_S620, _S621);

#line 2385
        }

        float lobe_0 = qLobe_0.x;

#line 2387
        float2 qBsdf_0;

        if(_S619)
        {

#line 2389
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 2389
        }
        else
        {

#line 2390
            float _S622 = Rng_next_0(&rng_6);

#line 2390
            float _S623 = Rng_next_0(&rng_6);

#line 2390
            qBsdf_0 = float2(_S622, _S623);

#line 2389
        }

        float u1_5 = qBsdf_0.x;
        float u2_5 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2401
        if(sssCompiled_0)
        {

#line 2401
            suits_0 = pSssBranch_0 > 0.0f;

#line 2401
        }
        else
        {

#line 2401
            suits_0 = false;

#line 2401
        }

#line 2401
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S624 = pBase_0 * (1.0f - metallic_2);

#line 2409
            float pTrans_0 = _S624 * transmission_3;
            float pSpec_0 = _S624 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_8 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_0 = dot(woL_8, h_8);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_8 - woL_8;
                float _S625 = wiL_10.z;
                float3 _S626 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S625, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2418
                ok_0 = _S625 > 0.0f;

#line 2418
                lobeCls_0 = 1U;

#line 2418
                track_0 = false;

#line 2418
                wi_6 = wiL_10;

#line 2418
                li_0 = _S626;

#line 2412
            }
            else
            {

#line 2420
                float _S627 = pCoat_0 + pSheen_0;

#line 2420
                if(uLobe_0 < _S627)
                {
                    float3 wiL_11 = cosineLocal_0(u1_5, u2_5);

                    float _S628 = wiL_11.z;

#line 2424
                    float3 _S629 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S628, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S628 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2424
                    ok_0 = true;

#line 2424
                    lobeCls_0 = 1U;

#line 2424
                    track_0 = false;

#line 2424
                    wi_6 = wiL_11;

#line 2424
                    li_0 = _S629;

#line 2420
                }
                else
                {



                    float _S630 = _S627 + pMetal_0;

#line 2426
                    if(uLobe_0 < _S630)
                    {
                        float3 h_9 = sampleVndfAniso_0(woL_8, alphaX_1, _S491, u1_5, u2_5);
                        float woh_1 = dot(woL_8, h_9);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_9 - woL_8;
                        bool _S631 = (wiL_12.z) > 0.0f;
                        float3 _S632 = schlick_0(albedo_5, woh_1);

#line 2432
                        float _S633 = woL_8.z;

#line 2432
                        thread Surface_0 _S634 = surf_3;

#line 2432
                        float3 _S635 = multiscatterFactor_0(&_S634, _S633, kernelContext_52);

#line 2432
                        float3 _S636 = _S632 * _S635 * float3(G1Aniso_0(wiL_12, alphaX_1, _S491))  * float3(coatBaseScale_0) ;

#line 2432
                        ok_0 = _S631;

#line 2432
                        lobeCls_0 = 1U;

#line 2432
                        track_0 = false;

#line 2432
                        wi_6 = wiL_12;

#line 2432
                        li_0 = _S636;

#line 2426
                    }
                    else
                    {

#line 2434
                        float _S637 = _S630 + pTrans_0;

#line 2434
                        if(uLobe_0 < _S637)
                        {
                            float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S491, u1_5, u2_5);
                            float woh_2 = dot(woL_8, h_10);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_10 - woL_8;

                                float3 _S638 = float3((G1Aniso_0(wiL_13, alphaX_1, _S491) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2442
                                ok_0 = (wiL_13.z) > 0.0f;

#line 2442
                                lobeCls_0 = 1U;

#line 2442
                                track_0 = false;

#line 2442
                                wi_6 = wiL_13;

#line 2442
                                li_0 = _S638;

#line 2438
                            }
                            else
                            {

#line 2446
                                float r_9 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_9 * r_9 * (1.0f - woh_2 * woh_2);

#line 2447
                                float3 _S639 = float3(r_9) ;
                                float3 wiL_14 = - woL_8 * _S639 + float3((r_9 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_10;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2449
                                    _S563 = k_7 > 0.0f;

#line 2449
                                }
                                else
                                {

#line 2449
                                    _S563 = false;

#line 2449
                                }


                                float3 _S640 = albedo_5 * float3(G1Aniso_0(wiL_14, alphaX_1, _S491))  * _S639 * _S639 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2452
                                ok_0 = _S563;

#line 2452
                                lobeCls_0 = 2U;

#line 2452
                                track_0 = true;

#line 2452
                                wi_6 = wiL_14;

#line 2452
                                li_0 = _S640;

#line 2438
                            }

#line 2434
                        }
                        else
                        {

#line 2455
                            if(uLobe_0 < (_S637 + pSpec_0))
                            {
                                float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S491, u1_5, u2_5);
                                float woh_3 = dot(woL_8, h_11);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_11 - woL_8;

                                float3 _S641 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S491) * coatBaseScale_0)) ;

#line 2461
                                ok_0 = (wiL_15.z) > 0.0f;

#line 2461
                                lobeCls_0 = 1U;

#line 2461
                                wi_6 = wiL_15;

#line 2461
                                li_0 = _S641;

#line 2455
                            }
                            else
                            {

#line 2465
                                float3 _S642 = cosineLocal_0(u1_5, u2_5);
                                float3 _S643 = albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2466
                                ok_0 = true;

#line 2466
                                lobeCls_0 = 0U;

#line 2466
                                wi_6 = _S642;

#line 2466
                                li_0 = _S643;

#line 2455
                            }

#line 2455
                            track_0 = false;

#line 2434
                        }

#line 2426
                    }

#line 2420
                }

#line 2412
            }

#line 2401
        }
        else
        {

#line 2472
            if(_S619)
            {

#line 2472
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2472
                    _S563 = true;

#line 2472
                }
                else
                {

#line 2472
                    _S563 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2472
                }

#line 2472
            }
            else
            {

#line 2472
                _S563 = false;

#line 2472
            }

#line 2472
            float2 qLayer_0;
            if(_S563)
            {

#line 2473
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 2473
            }
            else
            {

#line 2473
                qLayer_0 = float2(1.0f, 1.0f);

#line 2473
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2475
                if(_S619)
                {

#line 2475
                    vv_0 = qLayer_0.x;

#line 2475
                }
                else
                {

#line 2475
                    float _S644 = Rng_next_0(&rng_6);

#line 2475
                    vv_0 = _S644;

#line 2475
                }

#line 2475
            }
            else
            {

#line 2475
                vv_0 = 1.0f;

#line 2475
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2476
                if(_S619)
                {

#line 2476
                    us_0 = qLayer_0.y;

#line 2476
                }
                else
                {

#line 2476
                    float _S645 = Rng_next_0(&rng_6);

#line 2476
                    us_0 = _S645;

#line 2476
                }

#line 2476
            }
            else
            {

#line 2476
                us_0 = 1.0f;

#line 2476
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_12 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_4 = dot(woL_8, h_12);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_12 - woL_8;
                float _S646 = wiL_16.z;
                float3 _S647 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S646, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2483
                ok_0 = _S646 > 0.0f;

#line 2483
                lobeCls_0 = 1U;

#line 2483
                track_0 = false;

#line 2483
                wi_6 = wiL_16;

#line 2483
                li_0 = _S647;

#line 2477
            }
            else
            {

#line 2485
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_5, u2_5);

                    float _S648 = wiL_17.z;

#line 2490
                    float3 _S649 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S648, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S648 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2490
                    ok_0 = true;

#line 2490
                    lobeCls_0 = 1U;

#line 2490
                    track_0 = false;

#line 2490
                    wi_6 = wiL_17;

#line 2490
                    li_0 = _S649;

#line 2485
                }
                else
                {

#line 2492
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_13 = sampleVndfAniso_0(woL_8, alphaX_1, _S491, u1_5, u2_5);
                        float woh_5 = dot(woL_8, h_13);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_13 - woL_8;
                        bool _S650 = (wiL_18.z) > 0.0f;
                        float3 _S651 = schlick_0(albedo_5, woh_5);

#line 2498
                        float _S652 = woL_8.z;

#line 2498
                        thread Surface_0 _S653 = surf_3;

#line 2498
                        float3 _S654 = multiscatterFactor_0(&_S653, _S652, kernelContext_52);

#line 2498
                        float3 _S655 = _S651 * _S654 * float3(G1Aniso_0(wiL_18, alphaX_1, _S491))  * float3(coatBaseScale_0) ;

#line 2498
                        ok_0 = _S650;

#line 2498
                        lobeCls_0 = 1U;

#line 2498
                        track_0 = false;

#line 2498
                        wi_6 = wiL_18;

#line 2498
                        li_0 = _S655;

#line 2492
                    }
                    else
                    {

#line 2500
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S491, u1_5, u2_5);
                            float woh_6 = dot(woL_8, h_14);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_14 - woL_8;

                                float3 _S656 = float3((G1Aniso_0(wiL_19, alphaX_1, _S491) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2508
                                ok_0 = (wiL_19.z) > 0.0f;

#line 2508
                                lobeCls_0 = 1U;

#line 2508
                                track_0 = false;

#line 2508
                                wi_6 = wiL_19;

#line 2508
                                li_0 = _S656;

#line 2504
                            }
                            else
                            {

#line 2512
                                float r_10 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_10 * r_10 * (1.0f - woh_6 * woh_6);

#line 2513
                                float3 _S657 = float3(r_10) ;
                                float3 wiL_20 = - woL_8 * _S657 + float3((r_10 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_14;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2515
                                    ok_0 = k_8 > 0.0f;

#line 2515
                                }
                                else
                                {

#line 2515
                                    ok_0 = false;

#line 2515
                                }



                                float3 _S658 = albedo_5 * float3(G1Aniso_0(wiL_20, alphaX_1, _S491))  * _S657 * _S657 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2519
                                lobeCls_0 = 2U;

#line 2519
                                track_0 = true;

#line 2519
                                wi_6 = wiL_20;

#line 2519
                                li_0 = _S658;

#line 2504
                            }

#line 2500
                        }
                        else
                        {

#line 2522
                            if(u3_1 < fSel_2)
                            {
                                float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S491, u1_5, u2_5);
                                float woh_7 = dot(woL_8, h_15);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_15 - woL_8;

                                float3 _S659 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S491) * coatBaseScale_0)) ;

#line 2528
                                ok_0 = (wiL_21.z) > 0.0f;

#line 2528
                                lobeCls_0 = 1U;

#line 2528
                                wi_6 = wiL_21;

#line 2528
                                li_0 = _S659;

#line 2522
                            }
                            else
                            {

#line 2532
                                float3 _S660 = cosineLocal_0(u1_5, u2_5);
                                float3 _S661 = albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2533
                                ok_0 = true;

#line 2533
                                lobeCls_0 = 0U;

#line 2533
                                wi_6 = _S660;

#line 2533
                                li_0 = _S661;

#line 2522
                            }

#line 2522
                            track_0 = false;

#line 2500
                        }

#line 2492
                    }

#line 2485
                }

#line 2477
            }

#line 2401
        }

#line 2537
        if(!ok_0)
        {

#line 2537
            alive_0 = false;

#line 2537
            thr_1 = thr_4;
            break;
        }

#line 2538
        uint cls_5;
        if(_S391)
        {

#line 2539
            cls_5 = lobeCls_0;

#line 2539
        }
        else
        {

#line 2539
            cls_5 = cls_4;

#line 2539
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2542
            vv_0 = 0.0f;

#line 2542
        }
        else
        {

#line 2542
            thread Surface_0 _S662 = surf_3;

#line 2542
            float _S663 = reflectivePdf_0(&_S662, woL_8, wi_6);

#line 2542
            vv_0 = _S663;

#line 2542
        }

#line 2542
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S555;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_15);

        float side_0 = dot(dir_2, ng_2);
        if(track_0)
        {

#line 2548
            _S563 = side_0 >= 0.0f;

#line 2548
        }
        else
        {

#line 2548
            _S563 = side_0 <= 0.0f;

#line 2548
        }

#line 2548
        if(_S563)
        {

#line 2548
            dir_1 = dir_2;

#line 2548
            cls_4 = cls_5;

#line 2548
            alive_0 = false;

#line 2548
            thr_1 = thr_4;
            break;
        }

#line 2550
        if(side_0 > 0.0f)
        {

#line 2550
            li_1 = p_16;

#line 2550
        }
        else
        {

#line 2550
            li_1 = offsetRayT_0(hit_2, - ng_2, _S404);

#line 2550
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_52->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S664 = Rng_next_0(&rng_6);

#line 2556
            if(_S664 > pr_1)
            {

#line 2556
                org_1 = li_1;

#line 2556
                dir_1 = dir_2;

#line 2556
                cls_4 = cls_5;

#line 2556
                alive_0 = false;

#line 2556
                thr_1 = thr_6;
                break;
            }

#line 2557
            thr_1 = thr_6 / float3(pr_1) ;

#line 2553
        }
        else
        {

#line 2553
            thr_1 = thr_6;

#line 2553
        }

#line 1627
        uint _S665 = once_0 + 1U;

#line 1627
        cls_4 = cls_5;

#line 1627
        dir_1 = dir_2;

#line 1627
        org_1 = li_1;

#line 1627
        chan_2 = chan_1;

#line 1627
        once_0 = _S665;

#line 1627
    }

#line 2561
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 2567
        _S372 = st_2->gi_0;

#line 2567
    }
    else
    {

#line 2567
        _S372 = false;

#line 2567
    }

#line 2567
    if(_S372)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 2570
        k_6 = 0U;
        for(;;)
        {

#line 2571
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2571
                break;
            }
            *(kernelContext_52->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_52->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2571
            k_6 = k_6 + 1U;

#line 2571
        }

#line 2576
        *(kernelContext_52->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2567
    }

#line 2578
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_17, float v_6, KernelContext_0 thread* kernelContext_53)
{

#line 27
    uint _S666 = pathCount_0(kernelContext_53);

#line 27
    *(kernelContext_53->state_0+(f_3 * _S666 + p_17)) = (as_type<uint>((v_6)));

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




void storePath_0(const PathState_0 thread* s_16, uint p_19, KernelContext_0 thread* kernelContext_55)
{

#line 35
    uint _S667 = pathCount_0(kernelContext_55);

#line 35
    put3_0(0U, p_19, s_16->org_0, kernelContext_55);

#line 35
    put3_0(3U, p_19, s_16->dir_0, kernelContext_55);

#line 35
    put3_0(6U, p_19, s_16->thr_0, kernelContext_55);

#line 41
    *(kernelContext_55->state_0+(9U * _S667 + p_19)) = s_16->rng_0;
    uint device* _S668 = kernelContext_55->state_0+(10U * _S667 + p_19);

#line 42
    uint _S669 = (s_16->cls_0) | (uint(s_16->chan_0 + int(1)) << 2U);

#line 42
    uint _S670;

#line 42
    if(s_16->misPrev_0)
    {

#line 42
        _S670 = 16U;

#line 42
    }
    else
    {

#line 42
        _S670 = 0U;

#line 42
    }

#line 42
    uint _S671 = _S669 | _S670;

#line 42
    if(s_16->restir_1)
    {

#line 42
        _S670 = 32U;

#line 42
    }
    else
    {

#line 42
        _S670 = 0U;

#line 42
    }

#line 42
    uint _S672 = _S671 | _S670;

#line 42
    if(s_16->gi_0)
    {

#line 42
        _S670 = 64U;

#line 42
    }
    else
    {

#line 42
        _S670 = 0U;

#line 42
    }

#line 42
    *_S668 = (_S672 | _S670) | ((s_16->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_19, s_16->pathLen_0, kernelContext_55);

#line 42
    putF_0(12U, p_19, s_16->qPrev_0, kernelContext_55);

#line 42
    put3_0(13U, p_19, (&s_16->parts_0)->total_0, kernelContext_55);



    if(kernelContext_55->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_19, (&s_16->parts_0)->directDiffuse_0, kernelContext_55);

#line 46
        put3_0(19U, p_19, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_55);

#line 46
        put3_0(22U, p_19, (&s_16->parts_0)->specular_0, kernelContext_55);

#line 46
        put3_0(25U, p_19, (&s_16->parts_0)->transmission_0, kernelContext_55);

#line 46
        put3_0(28U, p_19, (&s_16->parts_0)->emission_0, kernelContext_55);

#line 46
        putF_0(31U, p_19, s_16->visLit_0, kernelContext_55);

#line 46
        putF_0(32U, p_19, s_16->visTotal_0, kernelContext_55);

#line 46
    }

#line 56
    return;
}


#line 2604 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_56)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_56->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_56->restir_0+so_3);
    float m_1 = *(kernelContext_56->restir_0+(so_3 + 1U)) + 1.0f;
    float _S673 = *(kernelContext_56->restir_0+(so_3 + 2U));
    float3 _S674 = float3(*(kernelContext_56->restir_0+(so_3 + 3U)), *(kernelContext_56->restir_0+(so_3 + 4U)), *(kernelContext_56->restir_0+(so_3 + 5U)));
    float3 _S675 = float3(*(kernelContext_56->restir_0+(so_3 + 6U)), *(kernelContext_56->restir_0+(so_3 + 7U)), *(kernelContext_56->restir_0+(so_3 + 8U)));
    float3 _S676 = float3(*(kernelContext_56->restir_0+(so_3 + 9U)), *(kernelContext_56->restir_0+(so_3 + 10U)), *(kernelContext_56->restir_0+(so_3 + 11U)));
    float3 _S677 = float3(*(kernelContext_56->restir_0+(so_3 + 12U)), *(kernelContext_56->restir_0+(so_3 + 13U)), *(kernelContext_56->restir_0+(so_3 + 14U)));
    float _S678 = *(kernelContext_56->restir_0+(so_3 + 15U));

#line 2615
    float _S679 = *(kernelContext_56->restir_0+(so_3 + 16U));

#line 2615
    float _S680 = *(kernelContext_56->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_56->restir_0+(so_3 + 18U)), *(kernelContext_56->restir_0+(so_3 + 19U)), *(kernelContext_56->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_56->restir_0+(so_3 + 21U));

#line 2617
    bool own_0;
    if((as_type<uint>((*(kernelContext_56->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2618
        own_0 = qPrev_1 > 0.0f;

#line 2618
    }
    else
    {

#line 2618
        own_0 = false;

#line 2618
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2619
    float pSel_2;

#line 2619
    float wsum_6;

#line 2619
    float W_1;

#line 2619
    float3 lSel_2;

#line 2619
    float3 cSel_2;

#line 2619
    float3 xSel_2;

#line 2619
    float3 nSel_2;

#line 2619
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
            float _S681 = Rng_next_0(&r_11);

#line 2631
            if((_S681 * wsum_7) < wOwn_0)
            {


                float3 _S682 = float3(*(kernelContext_56->restir_0+(co_3 + 16U)), *(kernelContext_56->restir_0+(co_3 + 17U)), *(kernelContext_56->restir_0+(co_3 + 18U)));
                float3 _S683 = float3(*(kernelContext_56->restir_0+(co_3 + 19U)), *(kernelContext_56->restir_0+(co_3 + 20U)), *(kernelContext_56->restir_0+(co_3 + 21U)));
                if(_S678 > 9.9999997473787516e-05f)
                {

#line 2637
                    pSel_2 = giTotal_0.x / _S678;

#line 2637
                }
                else
                {

#line 2637
                    pSel_2 = 0.0f;

#line 2637
                }

#line 2637
                if(_S679 > 9.9999997473787516e-05f)
                {

#line 2637
                    wsum_6 = giTotal_0.y / _S679;

#line 2637
                }
                else
                {

#line 2637
                    wsum_6 = 0.0f;

#line 2637
                }

#line 2637
                if(_S680 > 9.9999997473787516e-05f)
                {

#line 2637
                    W_1 = giTotal_0.z / _S680;

#line 2637
                }
                else
                {

#line 2637
                    W_1 = 0.0f;

#line 2637
                }

#line 2637
                float3 _S684 = float3(pSel_2, wsum_6, W_1);

#line 2637
                pSel_2 = pOwn_0;

#line 2637
                lSel_2 = _S684;

#line 2637
                cSel_2 = cOwn_0;

#line 2637
                xSel_2 = _S682;

#line 2637
                nSel_2 = _S683;

#line 2631
            }
            else
            {

#line 2631
                pSel_2 = _S673;

#line 2631
                lSel_2 = _S677;

#line 2631
                cSel_2 = _S674;

#line 2631
                xSel_2 = _S675;

#line 2631
                nSel_2 = _S676;

#line 2631
            }

#line 2631
            wsum_6 = wsum_7;

#line 2625
        }
        else
        {

#line 2625
            pSel_2 = _S673;

#line 2625
            lSel_2 = _S677;

#line 2625
            cSel_2 = _S674;

#line 2625
            xSel_2 = _S675;

#line 2625
            nSel_2 = _S676;

#line 2625
            wsum_6 = wsum_5;

#line 2625
        }

#line 2625
        result_0 = d0_0;

#line 2621
    }
    else
    {

#line 2642
        float3 result_1 = d0_0 + giTotal_0;

#line 2642
        pSel_2 = _S673;

#line 2642
        lSel_2 = _S677;

#line 2642
        cSel_2 = _S674;

#line 2642
        xSel_2 = _S675;

#line 2642
        nSel_2 = _S676;

#line 2642
        wsum_6 = wsum_5;

#line 2642
        result_0 = result_1;

#line 2621
    }

#line 2647
    if(pSel_2 > 0.0f)
    {

#line 2647
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2647
    }
    else
    {

#line 2647
        W_1 = 0.0f;

#line 2647
    }
    if(!isfinite(W_1))
    {

#line 2648
        own_0 = true;

#line 2648
    }
    else
    {

#line 2648
        own_0 = W_1 < 0.0f;

#line 2648
    }

#line 2648
    if(own_0)
    {

#line 2648
        own_0 = true;

#line 2648
    }
    else
    {

#line 2648
        own_0 = any(isnan(lSel_2));

#line 2648
    }

#line 2648
    if(own_0)
    {

#line 2648
        own_0 = true;

#line 2648
    }
    else
    {

#line 2648
        own_0 = any(isinf(lSel_2));

#line 2648
    }

#line 2648
    if(own_0)
    {


        float3 _S685 = float3(0.0f) ;

#line 2652
        W_1 = 0.0f;

#line 2652
        lSel_2 = _S685;

#line 2652
        pSel_2 = 0.0f;

#line 2648
    }

#line 2654
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2654
    uint k_9 = 0U;
    for(;;)
    {

#line 2655
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2655
            break;
        }
        *(kernelContext_56->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_56->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_56->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2655
        k_9 = k_9 + 1U;

#line 2655
    }

#line 2661
    *(kernelContext_56->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_56->restir_0+(co_3 + 26U)) = m_1;
    float device* _S686 = kernelContext_56->restir_0+(co_3 + 27U);

#line 2663
    if(pSel_2 > 0.0f)
    {

#line 2663
        k_9 = 1U;

#line 2663
    }
    else
    {

#line 2663
        k_9 = 0U;

#line 2663
    }

#line 2663
    *_S686 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_57)
{

#line 2669
    Parts_0 _S687 = st_3->parts_0;

#line 2669
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2672
        visLit_1 = st_3->visLit_0;

#line 2672
    }
    else
    {

#line 2672
        visLit_1 = 0.0f;

#line 2672
    }

#line 2672
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2673
        visTotal_1 = st_3->visTotal_0;

#line 2673
    }
    else
    {

#line 2673
        visTotal_1 = 0.0f;

#line 2673
    }

#line 2673
    float3 _S688 = (&st_3->parts_0)->total_0;

#line 2673
    bool _S689;

    if(restirCompiled_0)
    {

#line 2675
        _S689 = st_3->gi_0;

#line 2675
    }
    else
    {

#line 2675
        _S689 = false;

#line 2675
    }

#line 2675
    float3 radiance_0;

#line 2675
    if(_S689)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2680
            *(kernelContext_57->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 2679
        }

#line 2679
        float3 _S690 = giFinish_0(_S688, pixel_12, kernelContext_57);

#line 2679
        radiance_0 = _S690;

#line 2675
    }
    else
    {

#line 2675
        radiance_0 = _S688;

#line 2675
    }

#line 2683
    if(any(isnan(radiance_0)))
    {

#line 2683
        _S689 = true;

#line 2683
    }
    else
    {

#line 2683
        _S689 = any(isinf(radiance_0));

#line 2683
    }

#line 2683
    Parts_0 parts_1;

#line 2683
    if(_S689)
    {
        float3 _S691 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2686
            (&parts_1)->total_0 = _S691;

#line 2686
            (&parts_1)->directDiffuse_0 = _S691;

#line 2686
            (&parts_1)->indirectDiffuse_0 = _S691;

#line 2686
            (&parts_1)->specular_0 = _S691;

#line 2686
            (&parts_1)->transmission_0 = _S691;

#line 2686
            (&parts_1)->emission_0 = _S691;

#line 2686
            visLit_1 = 0.0f;

#line 2686
            visTotal_1 = 0.0f;

#line 2686
        }
        else
        {

#line 2686
            parts_1 = _S687;

#line 2686
        }

#line 2686
        radiance_0 = _S691;

#line 2683
    }
    else
    {

#line 2683
        parts_1 = _S687;

#line 2683
    }

#line 2694
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_57->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S692 = 3U * pixel_12;

#line 2698
        float device* _S693 = kernelContext_57->pixelStats_0+_S692;

#line 2698
        *_S693 = *_S693 + 1.0f;
        float device* _S694 = kernelContext_57->pixelStats_0+(_S692 + 1U);

#line 2699
        *_S694 = *_S694 + l_7;
        float device* _S695 = kernelContext_57->pixelStats_0+(_S692 + 2U);

#line 2700
        *_S695 = *_S695 + l_7 * l_7;

#line 2695
    }

#line 2703
    if(lightingCompiled_0)
    {

#line 2703
        _S689 = kernelContext_57->params_0[int(28)] != 0U;

#line 2703
    }
    else
    {

#line 2703
        _S689 = false;

#line 2703
    }

#line 2703
    if(_S689)
    {
        uint lo_1 = 89U * pixel_12;

#line 2671
        Parts_0 _S696 = parts_1;

#line 2706
        float3 _S697 = float3(0.0f) ;

#line 2706
        if(any((parts_1.directDiffuse_0) != _S697))
        {
            float device* _S698 = kernelContext_57->lighting_0+lo_1;

#line 2708
            *_S698 = *_S698 + _S696.directDiffuse_0.x;
            float device* _S699 = kernelContext_57->lighting_0+(lo_1 + 1U);

#line 2709
            *_S699 = *_S699 + _S696.directDiffuse_0.y;
            float device* _S700 = kernelContext_57->lighting_0+(lo_1 + 2U);

#line 2710
            *_S700 = *_S700 + _S696.directDiffuse_0.z;

#line 2706
        }

#line 2671
        Parts_0 _S701 = parts_1;

#line 2712
        if(any((parts_1.indirectDiffuse_0) != _S697))
        {
            float device* _S702 = kernelContext_57->lighting_0+(lo_1 + 3U);

#line 2714
            *_S702 = *_S702 + _S701.indirectDiffuse_0.x;
            float device* _S703 = kernelContext_57->lighting_0+(lo_1 + 4U);

#line 2715
            *_S703 = *_S703 + _S701.indirectDiffuse_0.y;
            float device* _S704 = kernelContext_57->lighting_0+(lo_1 + 5U);

#line 2716
            *_S704 = *_S704 + _S701.indirectDiffuse_0.z;

#line 2712
        }

#line 2671
        Parts_0 _S705 = parts_1;

#line 2718
        if(any((parts_1.specular_0) != _S697))
        {
            float device* _S706 = kernelContext_57->lighting_0+(lo_1 + 6U);

#line 2720
            *_S706 = *_S706 + _S705.specular_0.x;
            float device* _S707 = kernelContext_57->lighting_0+(lo_1 + 7U);

#line 2721
            *_S707 = *_S707 + _S705.specular_0.y;
            float device* _S708 = kernelContext_57->lighting_0+(lo_1 + 8U);

#line 2722
            *_S708 = *_S708 + _S705.specular_0.z;

#line 2718
        }

#line 2671
        Parts_0 _S709 = parts_1;

#line 2724
        if(any((parts_1.transmission_0) != _S697))
        {
            float device* _S710 = kernelContext_57->lighting_0+(lo_1 + 9U);

#line 2726
            *_S710 = *_S710 + _S709.transmission_0.x;
            float device* _S711 = kernelContext_57->lighting_0+(lo_1 + 10U);

#line 2727
            *_S711 = *_S711 + _S709.transmission_0.y;
            float device* _S712 = kernelContext_57->lighting_0+(lo_1 + 11U);

#line 2728
            *_S712 = *_S712 + _S709.transmission_0.z;

#line 2724
        }

#line 2671
        Parts_0 _S713 = parts_1;

#line 2730
        if(any((parts_1.emission_0) != _S697))
        {
            float device* _S714 = kernelContext_57->lighting_0+(lo_1 + 12U);

#line 2732
            *_S714 = *_S714 + _S713.emission_0.x;
            float device* _S715 = kernelContext_57->lighting_0+(lo_1 + 13U);

#line 2733
            *_S715 = *_S715 + _S713.emission_0.y;
            float device* _S716 = kernelContext_57->lighting_0+(lo_1 + 14U);

#line 2734
            *_S716 = *_S716 + _S713.emission_0.z;

#line 2730
        }

#line 2736
        if(visLit_1 != 0.0f)
        {

#line 2737
            float device* _S717 = kernelContext_57->lighting_0+(lo_1 + 15U);

#line 2737
            *_S717 = *_S717 + visLit_1;

#line 2736
        }

        if(visTotal_1 != 0.0f)
        {

#line 2739
            float device* _S718 = kernelContext_57->lighting_0+(lo_1 + 16U);

#line 2739
            *_S718 = *_S718 + visTotal_1;

#line 2738
        }

#line 2703
    }

#line 2741
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_13, KernelContext_0 thread* kernelContext_58)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2746
    finishPathInto_0(st_4, pixel_13, &accRad_1, kernelContext_58);

    uint o_8 = 3U * pixel_13;
    float device* _S719 = kernelContext_58->accum_0+o_8;

#line 2749
    *_S719 = *_S719 + accRad_1.x;
    float device* _S720 = kernelContext_58->accum_0+(o_8 + 1U);

#line 2750
    *_S720 = *_S720 + accRad_1.y;
    float device* _S721 = kernelContext_58->accum_0+(o_8 + 2U);

#line 2751
    *_S721 = *_S721 + accRad_1.z;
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
    uint _S722 = queuedPath_0(i_8, d_9, &kernelContext_59);

#line 12
    PathState_0 _S723 = loadPath_0(_S722, d_9, &kernelContext_59);

    thread PathState_0 st_5 = _S723;
    thread Hit_0 h_16;
    uint _S724 = 4U * _S722;

#line 16
    (&h_16)->hit_0 = (*((&kernelContext_59)->hits_0+_S724)) != 0U;
    (&h_16)->inst_4 = *((&kernelContext_59)->hits_0+(_S724 + 1U));
    (&h_16)->prim_2 = *((&kernelContext_59)->hits_0+(_S724 + 2U));
    (&h_16)->t_3 = (as_type<float>((*((&kernelContext_59)->hits_0+(_S724 + 3U)))));
    (&h_16)->bary_2 = float2(0.0f) ;
    (&h_16)->hasBary_0 = false;
    uint _S725 = (&kernelContext_59)->params_0[int(6)];

#line 22
    thread Hit_0 _S726 = h_16;

#line 22
    bool _S727 = shadePath_0(&st_5, &_S726, d_9, _S722, _S725, &kernelContext_59);

#line 22
    bool _S728;

#line 22
    if(_S727)
    {

#line 22
        _S728 = (d_9 + 1U) < ((&kernelContext_59)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S728 = false;

#line 22
    }

#line 22
    if(_S728)
    {

#line 22
        thread PathState_0 _S729 = st_5;

#line 22
        storePath_0(&_S729, _S722, &kernelContext_59);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_59)->counts_0+(d_9 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_59)->queueOut_0+slot_3) = _S722;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S730 = st_5;

#line 22
        finishPath_0(&_S730, _S722, &kernelContext_59);

#line 22
    }

#line 31
    return;
}

