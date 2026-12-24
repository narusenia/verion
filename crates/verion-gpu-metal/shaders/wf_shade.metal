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
    float device* lighting_0;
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


#line 790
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

#line 799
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


#line 626
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 759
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


#line 810
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 814
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 815
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 815
    }
    else
    {

#line 815
        fullW_0 = w_1;

#line 815
    }

#line 815
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 816
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 816
    }
    else
    {

#line 816
        fullH_0 = h_0;

#line 816
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 822
    float _S7 = pf_0(2U, kernelContext_2);

#line 822
    float _S8 = pf_0(105U, kernelContext_2);

#line 822
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 824
        float _S9 = pf_0(105U, kernelContext_2);

#line 824
        pixelAspect_0 = _S9;

#line 824
    }
    else
    {

#line 824
        pixelAspect_0 = 1.0f;

#line 824
    }
    float _S10 = float(fullW_0);

#line 825
    float _S11 = float(fullH_0);

#line 825
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 826
    float _S13 = pf_0(39U, kernelContext_2);

#line 826
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 827
    float _S15 = pf_0(40U, kernelContext_2);

#line 827
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 828
    float3 lens_0;
    if(isOrtho_0)
    {

#line 829
        lens_0 = float3(u_0, v_1, 0.0f);

#line 829
    }
    else
    {

#line 829
        lens_0 = float3(0.0f) ;

#line 829
    }

#line 829
    float _S16 = pf_0(3U, kernelContext_2);

#line 829
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 835
        float _S18 = pf_0(104U, kernelContext_2);

#line 835
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 836
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 840
            lens_0 = lens_1;

#line 840
            dc_0 = _S20;

#line 836
        }
        else
        {

#line 844
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 844
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 846
            lens_0 = lens_2;

#line 846
            dc_0 = _S23;

#line 836
        }

#line 832
    }
    else
    {

#line 851
        if(isOrtho_0)
        {

#line 851
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 851
        }
        else
        {

#line 851
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 851
        }

#line 832
    }

#line 853
    thread PathState_0 s_1;

#line 853
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 857
        float st_0 = _S25 * _S24;

#line 857
        float _S26 = pf_0(9U, kernelContext_2);

#line 857
        float _S27 = pf_0(13U, kernelContext_2);

#line 857
        float _S28 = pf_0(17U, kernelContext_2);

#line 864
        float3 _S29 = float3(_S26, _S27, _S28);

#line 864
        float _S30 = pf_0(87U, kernelContext_2);

#line 864
        float _S31 = pf_0(91U, kernelContext_2);

#line 864
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 863
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 863
        float _S34 = pf_0(10U, kernelContext_2);

#line 863
        float _S35 = pf_0(14U, kernelContext_2);

#line 863
        float _S36 = pf_0(18U, kernelContext_2);

#line 869
        float3 _S37 = float3(_S34, _S35, _S36);

#line 869
        float _S38 = pf_0(88U, kernelContext_2);

#line 869
        float _S39 = pf_0(92U, kernelContext_2);

#line 869
        float _S40 = pf_0(96U, kernelContext_2);

#line 868
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 868
        float _S41 = pf_0(11U, kernelContext_2);

#line 868
        float _S42 = pf_0(15U, kernelContext_2);

#line 868
        float _S43 = pf_0(19U, kernelContext_2);

#line 874
        float3 _S44 = float3(_S41, _S42, _S43);

#line 874
        float _S45 = pf_0(89U, kernelContext_2);

#line 874
        float _S46 = pf_0(93U, kernelContext_2);

#line 874
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 855
    }
    else
    {

#line 855
        uint r_1 = 0U;

#line 886
        for(;;)
        {

#line 886
            if(r_1 < 3U)
            {
            }
            else
            {

#line 886
                break;
            }
            uint _S48 = 4U * r_1;

#line 888
            uint _S49 = 8U + _S48;

#line 888
            uint _S50 = 9U + _S48;

#line 888
            uint _S51 = 10U + _S48;

#line 888
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

#line 886
            r_1 = r_1 + 1U;

#line 886
        }

#line 891
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 855
    }

#line 893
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

#line 905
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 905
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 905
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 905
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 905
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 905
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 2457
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2457
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2457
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

#line 1186
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1186
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1573
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S77 = (as_type<float>((0U)));

#line 1576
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


#line 665
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 668
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 667
    }
    else
    {

#line 669
        if(cls_1 == 0U)
        {

#line 670
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 669
        }
        else
        {

#line 671
            if(cls_1 == 1U)
            {

#line 672
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 671
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 671
            }

#line 669
        }

#line 667
    }

#line 675
    return;
}


#line 636
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 636
    float3 _S81 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S81;
    if(lightingCompiled_0)
    {

#line 641
        Parts_file_0(this_2, depth_4, cls_2, _S81);

#line 640
    }

    return;
}


#line 370
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_1)), h_1 - 1U);
    return;
}


#line 363
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 303
float lum_0(float3 c_3)
{

#line 303
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 414
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 416
    thread uint j_2;

#line 416
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 416
    float3 _S82 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S83 = lum_0(_S82);

#line 418
    float _S84 = pf_0(26U, kernelContext_13);

#line 418
    return _S83 * _S84;
}


#line 389
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    uint w_3 = kernelContext_14->params_0[int(24)];
    uint h_2 = kernelContext_14->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S85 = h_2 - 1U;

#line 396
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S85));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S86 = int(w_3);

#line 401
    int _S87 = i0_0 % _S86;

#line 401
    int _S88 = (_S87 + _S86) % _S86;

#line 401
    uint x0_0 = uint(_S88);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S85)));
    uint _S89 = min(y0_0 + 1U, _S85);

#line 404
    float3 _S90 = envTexel_0(x0_0, y0_0, kernelContext_14);

#line 404
    float3 _S91 = envTexel_0(x1_0, y0_0, kernelContext_14);

#line 404
    float3 _S92 = envTexel_0(x0_0, _S89, kernelContext_14);

#line 404
    float3 _S93 = envTexel_0(x1_0, _S89, kernelContext_14);

#line 409
    float3 _S94 = float3(tx_0) ;

#line 409
    return mix(mix(_S90, _S91, _S94), mix(_S92, _S93, _S94), float3(ty_0) );
}


#line 380
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_15)
{
    thread uint i_5;

#line 382
    thread uint j_3;

#line 382
    envCoords_0(d_3, &i_5, &j_3, kernelContext_15);

#line 382
    float3 _S95 = envTexel_0(i_5, j_3, kernelContext_15);

    return _S95;
}


#line 157
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 171
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_16)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_16->instances_0[base_0]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_16->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_16->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 155
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_17)
{

#line 155
    uint _S96 = 3U * v_3;

#line 155
    return float3(kernelContext_17->positions_0[_S96], kernelContext_17->positions_0[_S96 + 1U], kernelContext_17->positions_0[_S96 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_3)
{
    return float3(dot(xf_1->r0_0.xyz, p_3) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_3) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_3) + xf_1->r2_0.w);
}


#line 445
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_18)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_18->texInfo_0[ti_0 + 1U], kernelContext_18->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_18->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_18->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 701
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_19)
{
    uint _S97 = instIdx_0 * 16U;

#line 703
    uint mi_0 = kernelContext_19->instances_0[_S97 + 2U] * 36U;
    float op_0 = kernelContext_19->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_19->materials_0[mi_0 + 23U]);

#line 705
    bool _S98;
    if(tex_1 > 0U)
    {

#line 706
        _S98 = op_0 > 0.0f;

#line 706
    }
    else
    {

#line 706
        _S98 = false;

#line 706
    }

#line 706
    float op_1;

#line 706
    if(_S98)
    {
        uint tri_0 = kernelContext_19->instances_0[_S97 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_19->instances_0[_S97];
        float2 uv0_0 = float2(kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[tri_0] + vo_0)], kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[tri_0] + vo_0) + 1U]);
        uint _S99 = tri_0 + 1U;
        uint _S100 = tri_0 + 2U;

#line 712
        float3 _S101 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S99] + vo_0)], kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S99] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S100] + vo_0)], kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S100] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_19);

#line 712
        op_1 = op_0 * _S101.x;

#line 706
    }
    else
    {

#line 706
        op_1 = op_0;

#line 706
    }

#line 715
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


#line 720 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_1, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_20)
{
    bool _S102 = kernelContext_20->params_0[int(81)] == 0U;

#line 722
    uint layer_0 = 0U;

#line 722
    float3 _S103 = o_1;

#line 722
    float _S104 = tmax_0;
    for(;;)
    {

#line 723
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 723
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S103;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S104;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_20->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 732
            bool _S105 = ((&q_1)->next());

#line 732
            if(_S105)
            {
            }
            else
            {

#line 732
                break;
            }

#line 732
        }
        uint _S106 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 733
        if(_S106 != 1U)
        {

#line 734
            return false;
        }

#line 735
        if(_S102)
        {

#line 736
            return true;
        }

#line 737
        uint _S107 = ((&q_1)->get_committed_instance_id());

#line 737
        uint _S108 = ((&q_1)->get_committed_primitive_id());

#line 737
        float2 _S109 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 737
        float _S110 = opacityAt_0(_S107, _S108, _S109, kernelContext_20);
        if(_S110 >= 1.0f)
        {

#line 739
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S103.x))) * 73856093U) ^ ((as_type<uint>((_S103.y))) * 19349663U)) ^ ((as_type<uint>((_S103.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S110)
        {

#line 748
            return true;
        }

#line 749
        float _S111 = ((&q_1)->get_committed_distance());

#line 749
        float adv_0 = _S111 + 9.9999997473787516e-05f;
        float3 _S112 = _S103 + d_4 * float3(adv_0) ;
        float _S113 = _S104 - adv_0;
        if(_S113 <= 0.0f)
        {

#line 753
            return false;
        }

#line 723
        layer_0 = layer_0 + 1U;

#line 723
        _S103 = _S112;

#line 723
        _S104 = _S113;

#line 723
    }

#line 755
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_4, float3 ng_0, float rayT_0)
{

    return p_4 + ng_0 * float3(max(max(max(abs(p_4.x), abs(p_4.y)), max(abs(p_4.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1187 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_3)
{

#line 1187
    return pixel_3 * 80U + 56U;
}


#line 216
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_21)
{

#line 216
    uint _S114 = 3U * v_4;

#line 216
    return float3(kernelContext_21->vnormals_0[_S114], kernelContext_21->vnormals_0[_S114 + 1U], kernelContext_21->vnormals_0[_S114 + 2U]);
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
    float3 _S115 = xf_2->r1_0.xyz;

#line 190
    float3 _S116 = xf_2->r2_0.xyz;

#line 190
    float3 c0_1 = cross(_S115, _S116);
    float3 _S117 = xf_2->r0_0.xyz;

#line 191
    float s_3;

#line 191
    if((dot(_S117, c0_1)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_3)  * cross(_S116, _S117);
    (&nx_0)->c2_0 = float3(s_3)  * cross(_S117, _S115);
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
    float3 _S118 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S118), 0.0f))  * _S118;
}

float3 shadingPointOffset_0(float3 p_5, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S119 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S120 = float3(b1_0) ;

#line 20
    float3 _S121 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S119 * n0_0 + _S120 * n1_0 + _S121 * n2_0, ng_1)) < 0.0f)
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
    return p_5 + _S119 * terminatorLift_0(p_5 - p0_0, float3(s_4)  * n0_0) + _S120 * terminatorLift_0(p_5 - p1_0, float3(s_4)  * n1_0) + _S121 * terminatorLift_0(p_5 - p2_0, float3(s_4)  * n2_0);
}


#line 317 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_22)
{

#line 317
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 316
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_23)
{

#line 316
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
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
    float3 _S122 = normalize(cross(n_2, a_1));

#line 275
    *b_0 = _S122;
    *t_0 = cross(_S122, n_2);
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
    float _S123 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S123) / (cosi_0 + _S123);
    float _S124 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S124 - cost_0) / (_S124 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 314
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_24)
{

#line 314
    return (as_type<float>((kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 16U + i_6])));
}


#line 485
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_25)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S125 = min(uint(x_1), 30U);
    uint _S126 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S125);
    float fy_1 = y_0 - float(_S126);
    uint _S127 = _S126 * 32U + _S125;

#line 493
    float _S128 = albedoAt_0(_S127, kernelContext_25);

#line 493
    float _S129 = albedoAt_0(_S127 + 1U, kernelContext_25);

#line 493
    float a_2 = mix(_S128, _S129, fx_1);
    uint _S130 = (_S126 + 1U) * 32U + _S125;

#line 494
    float _S131 = albedoAt_0(_S130, kernelContext_25);

#line 494
    float _S132 = albedoAt_0(_S130 + 1U, kernelContext_25);
    return mix(a_2, mix(_S131, _S132, fx_1), fy_1);
}


#line 512
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_26)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S133 = min(uint(x_2), 14U);
    uint _S134 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S135 = x_2 - float(_S133);
    float _S136 = y_1 - float(_S134);
    float fz_0 = z_0 - float(z0_0);

#line 522
    uint k_0;
    if(outside_0)
    {

#line 523
        k_0 = 0U;

#line 523
    }
    else
    {

#line 523
        k_0 = 9U;

#line 523
    }

#line 523
    uint _S137 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 524
    k_0 = 0U;
    for(;;)
    {

#line 525
        if(k_0 < 2U)
        {
        }
        else
        {

#line 525
            break;
        }

        uint _S138 = 1280U + (_S137 + ((z0_0 + k_0) * 16U + _S134) * 16U + _S133);

#line 528
        float _S139 = albedoAt_0(_S138, kernelContext_26);

#line 528
        float _S140 = albedoAt_0(_S138 + 1U, kernelContext_26);

#line 528
        float a_3 = mix(_S139, _S140, _S135);
        uint _S141 = _S138 + 16U;

#line 529
        float _S142 = albedoAt_0(_S141, kernelContext_26);

#line 529
        float _S143 = albedoAt_0(_S141 + 1U, kernelContext_26);
        c_4[k_0] = mix(a_3, mix(_S142, _S143, _S135), _S136);

#line 525
        k_0 = k_0 + 1U;

#line 525
    }

#line 532
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_27)
{
    float x_3 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_2) * 15.0f;
    uint _S144 = min(uint(x_3), 14U);
    uint _S145 = min(uint(y_2), 14U);
    float fx_2 = x_3 - float(_S144);
    float fy_2 = y_2 - float(_S145);
    uint _S146 = 1024U + _S145 * 16U + _S144;

#line 544
    float _S147 = albedoAt_0(_S146, kernelContext_27);

#line 544
    float _S148 = albedoAt_0(_S146 + 1U, kernelContext_27);

#line 544
    float a_4 = mix(_S147, _S148, fx_2);
    uint _S149 = 1024U + (_S145 + 1U) * 16U + _S144;

#line 545
    float _S150 = albedoAt_0(_S149, kernelContext_27);

#line 545
    float _S151 = albedoAt_0(_S149 + 1U, kernelContext_27);
    return mix(a_4, mix(_S150, _S151, fx_2), fy_2);
}


#line 218
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 204
float3 transformPoint_0(uint base_1, float3 p_6, KernelContext_0 thread* kernelContext_28)
{

#line 204
    InstXform_0 _S152 = loadInstXform_0(base_1, kernelContext_28);

#line 204
    thread InstXform_0 _S153 = _S152;

#line 204
    float3 _S154 = xformPoint_0(&_S153, p_6);

    return _S154;
}


#line 963
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_29)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_29->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_29->instances_0[inst_2];
    uint _S155 = inst_2 + 4U;

#line 968
    float3 _S156 = vertexPos_0(kernelContext_29->indices_0[tri_1] + vo_1, kernelContext_29);

#line 968
    float3 _S157 = transformPoint_0(_S155, _S156, kernelContext_29);

#line 968
    float3 _S158 = vertexPos_0(kernelContext_29->indices_0[tri_1 + 1U] + vo_1, kernelContext_29);

#line 968
    float3 _S159 = transformPoint_0(_S155, _S158, kernelContext_29);

#line 968
    float3 _S160 = vertexPos_0(kernelContext_29->indices_0[tri_1 + 2U] + vo_1, kernelContext_29);

#line 968
    float3 _S161 = transformPoint_0(_S155, _S160, kernelContext_29);


    float3 c_5 = cross(_S159 - _S157, _S161 - _S157);
    float l2_0 = dot(c_5, c_5);

#line 972
    float3 _S162;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 973
        _S162 = c_5 * float3(rsqrt(l2_0)) ;

#line 973
    }
    else
    {

#line 973
        _S162 = float3(0.0f, 1.0f, 0.0f);

#line 973
    }

#line 973
    return _S162;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_30)
{

#line 991
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 994
    uint hop_0 = 0U;

#line 994
    float walked_0 = 0.0f;
    for(;;)
    {

#line 995
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 995
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 999
            return false;
        }

#line 1000
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_30->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1007
            bool _S163 = ((&q_2)->next());

#line 1007
            if(_S163)
            {
            }
            else
            {

#line 1007
                break;
            }

#line 1007
        }
        uint _S164 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 1008
        if(_S164 != 1U)
        {

#line 1009
            return false;
        }

#line 1010
        float dt_0 = ((&q_2)->get_committed_distance());
        uint _S165 = ((&q_2)->get_committed_instance_id());

#line 1011
        if(_S165 == targetInst_0)
        {
            uint prim_1 = ((&q_2)->get_committed_primitive_id());

#line 1013
            float3 _S166 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_30);

            if((dot(rd_0, _S166)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S166;
                *exitPrim_0 = prim_1;
                float2 _S167 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 1020
                *exitBary_0 = _S167;
                return true;
            }

#line 1011
        }

#line 1024
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 995
        hop_0 = hop_0 + 1U;

#line 995
        walked_0 = walked_1;

#line 995
    }

#line 1026
    return false;
}


#line 211
float3 transformNormal_0(uint base_2, float3 n_3, KernelContext_0 thread* kernelContext_31)
{

#line 211
    InstXform_0 _S168 = loadInstXform_0(base_2, kernelContext_31);

#line 211
    thread InstXform_0 _S169 = _S168;

#line 211
    NormalXform_0 _S170 = makeNormalXform_0(&_S169);

#line 211
    thread NormalXform_0 _S171 = _S170;

#line 211
    float3 _S172 = xformNormal_0(&_S171, n_3);

    return _S172;
}


#line 1031
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_32)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_32->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_32->instances_0[inst_3];
    uint i0_1 = kernelContext_32->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_32->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_32->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1041
    float3 _S173 = vertexNormal_0(i0_1, kernelContext_32);
    float3 _S174 = float3(b0_0)  * _S173;

#line 1042
    float3 _S175 = vertexNormal_0(i1_0, kernelContext_32);

#line 1042
    float3 _S176 = _S174 + float3(b1_1)  * _S175;

#line 1042
    float3 _S177 = vertexNormal_0(i2_0, kernelContext_32);

#line 1042
    float3 nsObj_0 = _S176 + float3(b2_1)  * _S177;

#line 1042
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1044
        float3 _S178 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_32);

        float3 ns_1 = normalize(_S178);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1047
            ns_0 = - ns_1;

#line 1047
        }
        else
        {

#line 1047
            ns_0 = ns_1;

#line 1047
        }

#line 1044
    }
    else
    {

#line 1044
        ns_0 = ngOut_0;

#line 1044
    }

#line 1050
    uint mi_1 = kernelContext_32->instances_0[inst_3 + 2U] * 36U;
    uint texNm_0 = uint(kernelContext_32->materials_0[mi_1 + 13U]);

#line 1051
    bool _S179;
    if(texNm_0 > 0U)
    {

#line 1052
        _S179 = bumpWeight_0 > 0.0099999997764825821f;

#line 1052
    }
    else
    {

#line 1052
        _S179 = false;

#line 1052
    }

#line 1052
    if(_S179)
    {
        uint _S180 = inst_3 + 4U;

#line 1054
        float3 _S181 = vertexPos_0(i0_1, kernelContext_32);

#line 1054
        float3 _S182 = transformPoint_0(_S180, _S181, kernelContext_32);

#line 1054
        float3 _S183 = vertexPos_0(i1_0, kernelContext_32);

#line 1054
        float3 _S184 = transformPoint_0(_S180, _S183, kernelContext_32);

#line 1054
        float3 _S185 = vertexPos_0(i2_0, kernelContext_32);

#line 1054
        float3 _S186 = transformPoint_0(_S180, _S185, kernelContext_32);


        float3 e1_0 = _S184 - _S182;
        float3 e2_0 = _S186 - _S182;
        uint _S187 = 2U * i0_1;

#line 1059
        float2 uv0_1 = float2(kernelContext_32->uvs_0[_S187], kernelContext_32->uvs_0[_S187 + 1U]);
        uint _S188 = 2U * i1_0;
        uint _S189 = 2U * i2_0;
        float2 _S190 = float2(kernelContext_32->uvs_0[_S188], kernelContext_32->uvs_0[_S188 + 1U]) - uv0_1;

#line 1062
        float2 _S191 = float2(kernelContext_32->uvs_0[_S189], kernelContext_32->uvs_0[_S189 + 1U]) - uv0_1;

#line 1062
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S190 + float2(b2_1)  * _S191;


        float _S192 = _S190.x;

#line 1065
        float _S193 = _S191.y;

#line 1065
        float _S194 = _S191.x;

#line 1065
        float _S195 = _S190.y;

#line 1065
        float det_0 = _S192 * _S193 - _S194 * _S195;

#line 1065
        float3 _S196 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S193)  - e2_0 * float3(_S195) ) / _S196;
        float3 dPdv_0 = (e2_0 * float3(_S192)  - e1_0 * float3(_S194) ) / _S196;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1069
            _S179 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1069
        }
        else
        {

#line 1069
            _S179 = false;

#line 1069
        }

#line 1069
        if(_S179)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1072
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1073
                bt_1 = - bt_0;

#line 1073
            }
            else
            {

#line 1073
                bt_1 = bt_0;

#line 1073
            }

#line 1073
            float3 _S197 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_32);

            float3 nt_0 = _S197 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_32->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1076
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1069
        }

#line 1052
    }

#line 1080
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1080
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1080
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_33)
{

#line 1100
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S198 = float3(1.0f) ;

#line 1103
    *rwThr_0 = _S198;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1104
    float3 _S199 = float3(1.0f) ;

    float3 sssAlpha_0 = _S199 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S200 = float3(9.9999997473787516e-05f) ;
    float3 _S201 = _S199 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S198 - sssAlpha_0), _S200)), float3(0.18000000715255737f) , _S198), _S200);


    float _S202 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S203 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S204 = - ngIn_0;

#line 1117
    thread float3 tIn_0;

#line 1117
    thread float3 bIn_0;
    basis_0(_S204, &tIn_0, &bIn_0);
    float _S205 = Rng_next_0(rng_2);

#line 1119
    float _S206 = Rng_next_0(rng_2);

#line 1119
    float3 dLoc_0 = cosineLocal_0(_S205, _S206);

#line 1119
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S204);

#line 1119
    uint step_0 = 0U;

#line 1119
    float3 pos_0 = _S203;


    for(;;)
    {

#line 1122
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1122
            break;
        }
        float3 _S207 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S207.x + _S207.y + _S207.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1127
            return false;
        }

#line 1128
        float3 cpdf_0 = _S207 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S208 = cpdf_0.x;

#line 1130
        uint ch_0;

#line 1130
        if(uc_0 < _S208)
        {

#line 1130
            ch_0 = 0U;

#line 1130
        }
        else
        {

#line 1130
            if(uc_0 < (_S208 + cpdf_0.y))
            {

#line 1130
                ch_0 = 1U;

#line 1130
            }
            else
            {

#line 1130
                ch_0 = 2U;

#line 1130
            }

#line 1130
        }

        float _S209 = Rng_next_0(rng_2);

#line 1132
        float tStep_0 = - log(max(1.0f - _S209, 9.99999997475242708e-07f)) / _S201[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1137
        bool _S210 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_33);
        if(_S210)
        {
            float3 tr_0 = exp(- _S201 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1143
                return false;
            }

#line 1144
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1146
            float3 _S211 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S202, kernelContext_33);
            *nExitShade_0 = _S211;
            return true;
        }

#line 1148
        float3 _S212 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S212;
        float3 tr_1 = exp(- _S201 * _S212);
        float pdfScat_0 = dot(cpdf_0, _S201 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1155
            return false;
        }

#line 1156
        *rwThr_0 = *rwThr_0 * (_S201 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S213 = Rng_next_0(rng_2);

#line 1159
        float cosT_0 = 1.0f - 2.0f * _S213;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S214 = Rng_next_0(rng_2);

#line 1161
        float phi_1 = 6.2831854820251465f * _S214;
        float3 _S215 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S216 = Rng_next_0(rng_2);

#line 1168
            if(_S216 > pr_0)
            {

#line 1169
                return false;
            }

#line 1170
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1165
        }

#line 1122
        uint _S217 = step_0 + 1U;

#line 1122
        rd_1 = _S215;

#line 1122
        step_0 = _S217;

#line 1122
        pos_0 = pos_1;

#line 1122
    }

#line 1173
    return false;
}


#line 63
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 147
bool nrcFallback_0(uint pixel_4, KernelContext_0 thread* kernelContext_34)
{
    uint w_4 = kernelContext_34->params_0[int(0)];
    uint _S218 = pixel_4 / w_4;

#line 150
    uint _S219 = _S218 * 32U / kernelContext_34->params_0[int(1)];

#line 150
    uint _S220 = _S219 * 32U;

#line 150
    uint _S221 = pixel_4 % w_4;

#line 150
    uint _S222 = _S221 * 32U / w_4;

#line 150
    uint tile_0 = _S220 + _S222;
    return ((kernelContext_34->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 321
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_35)
{
    float _S223 = dot(d_6, float3((as_type<float>((kernelContext_35->lights_0[po_0]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 2U])))));
    float _S224 = dot(d_6, float3((as_type<float>((kernelContext_35->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_35->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 326
    float ph_0;
    if((abs(_S223) + abs(_S224)) > 1.00000001168609742e-07f)
    {

#line 327
        ph_0 = degrees_0(atan2(_S224, _S223));

#line 327
    }
    else
    {

#line 327
        ph_0 = 0.0f;

#line 327
    }
    if(ph_0 < 0.0f)
    {

#line 328
        ph_0 = ph_0 + 360.0f;

#line 328
    }

    uint _S225 = min(uint(th_0), 179U);
    uint _S226 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S225);

    uint t_1 = po_0 + 9U;
    uint _S227 = t_1 + _S226 * 181U + _S225;
    uint _S228 = t_1 + (_S226 + 1U) * 181U + _S225;
    return mix(mix((as_type<float>((kernelContext_35->lights_0[_S227]))), (as_type<float>((kernelContext_35->lights_0[_S227 + 1U]))), ft_0), mix((as_type<float>((kernelContext_35->lights_0[_S228]))), (as_type<float>((kernelContext_35->lights_0[_S228 + 1U]))), ft_0), ph_0 - float(_S226));
}


#line 245
float DAniso_0(float3 h_6, float ax_0, float ay_0)
{
    float hx_0 = h_6.x / ax_0;
    float hy_0 = h_6.y / ay_0;
    float _S229 = h_6.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S229 * _S229;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S230 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S231 = v_5.x;

#line 235
    float _S232 = v_5.y;

#line 235
    return 2.0f * _S230 / (_S230 + sqrt(ax_1 * ax_1 * _S231 * _S231 + ay_1 * ay_1 * _S232 * _S232 + _S230 * _S230));
}


#line 253
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 455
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


#line 502
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_36)
{
    if(kernelContext_36->params_0[int(29)] == 0U)
    {

#line 505
        return float3(1.0f) ;
    }

#line 505
    float3 _S233 = s_5->albedo_1;

#line 505
    float _S234 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_5->alphaX_0 * s_5->alphaX_0 + s_5->alphaY_0 * s_5->alphaY_0)), kernelContext_36);

    return float3(1.0f)  + _S233 * float3((1.0f / max(_S234, 0.05000000074505806f) - 1.0f)) ;
}


#line 551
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


#line 477
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 561
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_37)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S235 = max(dot(woL_0, hh_0), 0.0f);

    float _S236 = woL_0.z;

#line 566
    float _S237 = 4.0f * _S236;

#line 566
    float core_0 = DAniso_0(hh_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(woL_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(wiL_0, s_6->alphaX_0, s_6->alphaY_0) / _S237;

#line 566
    float _S238 = s_6->transmission_1;

    thread Lobes_0 l_1;

#line 568
    float _S239 = s_6->metallic_0;

#line 568
    float3 _S240 = s_6->albedo_1;
    float3 _S241 = float3(s_6->metallic_0)  * schlick_0(s_6->albedo_1, _S235);

#line 569
    float3 _S242 = multiscatterFactor_0(s_6, _S236, kernelContext_37);
    float _S243 = 1.0f - _S239;

#line 570
    float _S244 = 1.0f - _S238;

#line 569
    (&l_1)->specular_1 = _S241 * _S242 * float3(core_0)  + float3((_S243 * (_S238 * fresnelDielectric_0(_S235, s_6->eta_1) * s_6->tComp_0 + _S244 * fresnelDielectric_0(_S235, s_6->ior_1)) * core_0)) ;

    float _S245 = wiL_0.z;

#line 571
    (&l_1)->diffuse_0 = float3((_S243 * _S244 * (1.0f - s_6->fSelEval_0)))  * _S240 * float3((_S245 / 3.1415927410125732f)) ;

#line 571
    float _S246 = s_6->sheenP_0;

    if((s_6->sheenP_0) > 0.0f)
    {

#line 573
        float3 _S247 = float3((1.0f - _S246)) ;

        (&l_1)->specular_1 = _S247 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S236, _S245, hh_0.z, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S247;

#line 573
    }

#line 573
    float _S248 = s_6->coat_0;

#line 578
    if((s_6->coat_0) > 0.0f)
    {

#line 578
        float3 _S249 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_1 = _S249 * (&l_1)->specular_1 + float3((_S248 * fresnelDielectric_0(_S235, 1.5f) * (D_0(hh_0.z, s_6->coatAlpha_0) * G1_0(_S236, s_6->coatAlpha_0) * G1_0(_S245, s_6->coatAlpha_0) / _S237))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S249;

#line 578
    }

#line 585
    return l_1;
}


#line 645
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_38)
{
    if(depth_5 > 0U)
    {

#line 647
        float3 _S250 = clampIndirect_0(depth_5, c_7, kernelContext_38);


        this_3->total_0 = this_3->total_0 + _S250;
        if(lightingCompiled_0)
        {

#line 652
            Parts_file_0(this_3, depth_5, cls_3, _S250);

#line 651
        }

#line 647
    }
    else
    {

#line 656
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 657
        }

#line 647
    }

#line 663
    return;
}


#line 342
void addSlot_0(uint pixel_5, uint slot_0, float3 u_1, float3 s_7, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_39)
{

#line 342
    bool _S251;

    if(any(isnan(u_1)))
    {

#line 344
        _S251 = true;

#line 344
    }
    else
    {

#line 344
        _S251 = any(isinf(u_1));

#line 344
    }

#line 344
    if(_S251)
    {

#line 344
        _S251 = true;

#line 344
    }
    else
    {

#line 344
        _S251 = any(isnan(s_7));

#line 344
    }

#line 344
    if(_S251)
    {

#line 344
        _S251 = true;

#line 344
    }
    else
    {

#line 344
        _S251 = any(isinf(s_7));

#line 344
    }

#line 344
    if(_S251)
    {

#line 345
        return;
    }

#line 346
    uint o_2 = 65U * pixel_5 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_1);
    float wd_0 = w_5 + lum_0(s_7);
    float device* _S252 = kernelContext_39->lighting_0+o_2;

#line 349
    *_S252 = *_S252 + u_1.x;
    float device* _S253 = kernelContext_39->lighting_0+(o_2 + 1U);

#line 350
    *_S253 = *_S253 + u_1.y;
    float device* _S254 = kernelContext_39->lighting_0+(o_2 + 2U);

#line 351
    *_S254 = *_S254 + u_1.z;
    float device* _S255 = kernelContext_39->lighting_0+(o_2 + 3U);

#line 352
    *_S255 = *_S255 + w_5;
    float device* _S256 = kernelContext_39->lighting_0+(o_2 + 4U);

#line 353
    *_S256 = *_S256 + w_5 * r_5;
    float device* _S257 = kernelContext_39->lighting_0+(o_2 + 5U);

#line 354
    *_S257 = *_S257 + s_7.x;
    float device* _S258 = kernelContext_39->lighting_0+(o_2 + 6U);

#line 355
    *_S258 = *_S258 + s_7.y;
    float device* _S259 = kernelContext_39->lighting_0+(o_2 + 7U);

#line 356
    *_S259 = *_S259 + s_7.z;
    float device* _S260 = kernelContext_39->lighting_0+(o_2 + 8U);

#line 357
    *_S260 = *_S260 + wd_0 * wi_0.x;
    float device* _S261 = kernelContext_39->lighting_0+(o_2 + 9U);

#line 358
    *_S261 = *_S261 + wd_0 * wi_0.y;
    float device* _S262 = kernelContext_39->lighting_0+(o_2 + 10U);

#line 359
    *_S262 = *_S262 + wd_0 * wi_0.z;
    float device* _S263 = kernelContext_39->lighting_0+(o_2 + 11U);

#line 360
    *_S263 = *_S263 + wd_0 * lit_0;
    return;
}


#line 590
float3 evalTransmissive_0(const Surface_0 thread* s_8, float3 woL_1, float3 wiL_1)
{

#line 590
    float _S264 = s_8->transmission_1;

#line 590
    bool _S265;

    if((s_8->transmission_1) <= 0.0f)
    {

#line 592
        _S265 = true;

#line 592
    }
    else
    {

#line 592
        _S265 = (s_8->metallic_0) >= 1.0f;

#line 592
    }

#line 592
    if(_S265)
    {

#line 592
        _S265 = true;

#line 592
    }
    else
    {

#line 592
        _S265 = (s_8->alpha_1) < 0.0020000000949949026f;

#line 592
    }

#line 592
    if(_S265)
    {

#line 592
        _S265 = true;

#line 592
    }
    else
    {

#line 592
        _S265 = (wiL_1.z) >= 0.0f;

#line 592
    }

#line 592
    if(_S265)
    {

#line 593
        return float3(0.0f) ;
    }

#line 593
    float _S266 = s_8->eta_1;
    if((abs(s_8->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 595
        return float3(0.0f) ;
    }

#line 596
    float3 ht_0 = - (woL_1 + float3(_S266)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 599
        return float3(0.0f) ;
    }

#line 600
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 600
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 601
        ht_2 = - ht_1;

#line 601
    }
    else
    {

#line 601
        ht_2 = ht_1;

#line 601
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 605
        _S265 = true;

#line 605
    }
    else
    {

#line 605
        _S265 = lh_0 >= 0.0f;

#line 605
    }

#line 605
    if(_S265)
    {

#line 606
        return float3(0.0f) ;
    }

#line 607
    float denom_0 = vh_0 + _S266 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 610
        return float3(0.0f) ;
    }



    return s_8->albedo_1 * float3(((1.0f - s_8->metallic_0) * _S264 * (1.0f - s_8->sheenP_0) * (1.0f - s_8->coatAtten_0) * s_8->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S266)) * DAniso_0(ht_2, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(woL_1, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(wiL_1, s_8->alphaX_0, s_8->alphaY_0)) / denom2_0))) ;
}


#line 1189
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1189
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1458
void restirGbuffer_0(uint pixel_6, float3 p_7, float3 n_4, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_40)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_40->params_0[int(6)] & 1U);
    *(kernelContext_40->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_40->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_40->restir_0+(co_1 + 8U)) = p_7.x;
    *(kernelContext_40->restir_0+(co_1 + 9U)) = p_7.y;
    *(kernelContext_40->restir_0+(co_1 + 10U)) = p_7.z;
    *(kernelContext_40->restir_0+(co_1 + 11U)) = n_4.x;
    *(kernelContext_40->restir_0+(co_1 + 12U)) = n_4.y;
    *(kernelContext_40->restir_0+(co_1 + 13U)) = n_4.z;
    *(kernelContext_40->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_40->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1212
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S267 = Rng_next_0(rng_3);

#line 1220
    float angle_0 = _S267 * 6.2831854820251465f;
    float _S268 = Rng_next_0(rng_3);

#line 1221
    float rad_0 = sqrt(_S268) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1223
    bool _S269;
    if((*dx_0) != int(0))
    {

#line 1224
        _S269 = true;

#line 1224
    }
    else
    {

#line 1224
        _S269 = (*dy_0) != int(0);

#line 1224
    }

#line 1224
    return _S269;
}


#line 1192
bool restirCompatible_0(uint ro_1, float3 p_8, float3 n_5, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_41)
{
    if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1195
        return false;
    }
    if((dot(float3(*(kernelContext_41->restir_0+(ro_1 + 11U)), *(kernelContext_41->restir_0+(ro_1 + 12U)), *(kernelContext_41->restir_0+(ro_1 + 13U))), n_5)) < 0.89999997615814209f)
    {

#line 1198
        return false;
    }

#line 1199
    if((abs(*(kernelContext_41->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1200
        return false;
    }

#line 1201
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_41->restir_0+(ro_1 + 15U));

#line 1203
        bool _S270;

        if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1205
            _S270 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1205
        }
        else
        {

#line 1205
            _S270 = false;

#line 1205
        }

#line 1204
        return _S270;
    }


    return (length(float3(*(kernelContext_41->restir_0+(ro_1 + 8U)), *(kernelContext_41->restir_0+(ro_1 + 9U)), *(kernelContext_41->restir_0+(ro_1 + 10U))) - p_8)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 618
float3 evalReflective_0(const Surface_0 thread* s_9, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_42)
{

#line 618
    Lobes_0 _S271 = evalLobes_0(s_9, woL_2, wiL_2, kernelContext_42);


    return _S271.specular_1 + _S271.diffuse_0;
}


#line 1477
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_9, float3 n_6, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_43)
{
    uint w_6 = kernelContext_43->params_0[int(0)];
    uint _S272 = kernelContext_43->params_0[int(6)] & 1U;
    float _S273 = float(max(kernelContext_43->params_0[int(38)], 1U));



    float3 _S274 = float3(0.0f) ;

#line 1485
    bool hasHistory_0;



    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1489
        hasHistory_0 = true;

#line 1489
    }
    else
    {

#line 1489
        hasHistory_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1489
    }

#line 1489
    uint k_1;

#line 1489
    float pSel_0;

#line 1489
    float mTotal_0;

#line 1489
    float wsum_0;

#line 1489
    float3 cSel_0;

#line 1489
    float3 xSel_0;

#line 1489
    float3 nSel_0;

#line 1489
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1490
        bool crossFrame_0;

        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1492
            crossFrame_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1492
        }
        else
        {

#line 1492
            crossFrame_0 = false;

#line 1492
        }
        uint _S275 = pixel_7 % w_6;

#line 1493
        int nx_2 = int(_S275);
        uint _S276 = pixel_7 / w_6;

#line 1494
        int ny_0 = int(_S276);

#line 1494
        uint _S277;

        if(crossFrame_0)
        {

#line 1496
            _S277 = 0U;

#line 1496
        }
        else
        {

#line 1496
            _S277 = kernelContext_43->params_0[int(85)];

#line 1496
        }
        int _S278 = int(kernelContext_43->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1500
        pSel_0 = 0.0f;

#line 1500
        cSel_0 = _S274;

#line 1500
        xSel_0 = _S274;

#line 1500
        nSel_0 = _S274;

#line 1500
        lSel_0 = _S274;

#line 1500
        k_1 = 0U;

#line 1500
        mTotal_0 = 0.0f;

#line 1500
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1501
            if(k_1 < (1U + _S277))
            {
            }
            else
            {

#line 1501
                break;
            }

#line 1501
            bool _S279;

#line 1501
            bool _S280;

#line 1501
            int ny_1;

#line 1501
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1507
                thread int dy_1;
                bool _S281 = sampleDiskOffset_0(_S278, &nrng_0, &dx_1, &dy_1);

#line 1508
                if(!_S281)
                {

#line 1509
                    k_1 = k_1 + 1U;

#line 1501
                    continue;
                }

#line 1510
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1512
                    hasHistory_0 = true;

#line 1512
                }
                else
                {

#line 1512
                    hasHistory_0 = ny_2 < int(0);

#line 1512
                }

#line 1512
                if(hasHistory_0)
                {

#line 1512
                    _S279 = true;

#line 1512
                }
                else
                {

#line 1512
                    _S279 = nx_4 >= int(w_6);

#line 1512
                }

#line 1512
                if(_S279)
                {

#line 1512
                    _S280 = true;

#line 1512
                }
                else
                {

#line 1512
                    _S280 = ny_2 >= int(kernelContext_43->params_0[int(1)]);

#line 1512
                }

#line 1512
                if(_S280)
                {

#line 1513
                    k_1 = k_1 + 1U;

#line 1501
                    continue;
                }

#line 1501
                ny_1 = ny_2;

#line 1501
                nx_3 = nx_4;



            }
            else
            {

#line 1505
                ny_1 = ny_0;

#line 1505
                nx_3 = nx_2;

#line 1505
            }

#line 1515
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S272 ^ 1U);

#line 1515
            float _S282 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1516
                hasHistory_0 = k_1 == 0U;

#line 1516
            }
            else
            {

#line 1516
                hasHistory_0 = false;

#line 1516
            }

#line 1516
            bool _S283 = restirCompatible_0(ro_2, p_9, n_6, pHitT_2, _S282, objMat_2, hasHistory_0, kernelContext_43);

#line 1516
            if(!_S283)
            {

#line 1517
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1518
            float _S284 = min(*(kernelContext_43->restir_0+(ro_2 + 26U)), _S273);
            if(_S284 <= 0.0f)
            {

#line 1520
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1521
            float mTotal_1 = mTotal_0 + _S284;
            if((as_type<uint>((*(kernelContext_43->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1522
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1524
            float3 pq_0 = float3(*(kernelContext_43->restir_0+(ro_2 + 8U)), *(kernelContext_43->restir_0+(ro_2 + 9U)), *(kernelContext_43->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_43->restir_0+(ro_2 + 16U)), *(kernelContext_43->restir_0+(ro_2 + 17U)), *(kernelContext_43->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_43->restir_0+(ro_2 + 19U)), *(kernelContext_43->restir_0+(ro_2 + 20U)), *(kernelContext_43->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_43->restir_0+(ro_2 + 22U)), *(kernelContext_43->restir_0+(ro_2 + 23U)), *(kernelContext_43->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_9;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_6, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1535
                _S279 = true;

#line 1535
            }
            else
            {

#line 1535
                _S279 = dR_0 < 0.0010000000474974513f;

#line 1535
            }

#line 1535
            if(_S279)
            {

#line 1535
                _S280 = true;

#line 1535
            }
            else
            {

#line 1535
                _S280 = dQ_0 < 0.0010000000474974513f;

#line 1535
            }

#line 1535
            bool _S285;

#line 1535
            if(_S280)
            {

#line 1535
                _S285 = true;

#line 1535
            }
            else
            {

#line 1535
                _S285 = cosR_0 < 0.05000000074505806f;

#line 1535
            }

#line 1535
            bool _S286;

#line 1535
            if(_S285)
            {

#line 1535
                _S286 = true;

#line 1535
            }
            else
            {

#line 1535
                _S286 = cosQ_0 < 0.05000000074505806f;

#line 1535
            }

#line 1535
            if(_S286)
            {

#line 1535
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1537
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1537
            bool _S287;
            if(jac_0 > 5.0f)
            {

#line 1538
                _S287 = true;

#line 1538
            }
            else
            {

#line 1538
                _S287 = jac_0 < 0.20000000298023224f;

#line 1538
            }

#line 1538
            if(_S287)
            {

#line 1538
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1501
            float3 _S288 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_43);

#line 1540
            float3 c_8 = _S288 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1541
            bool _S289;
            if(phat_0 <= 0.0f)
            {

#line 1542
                _S289 = true;

#line 1542
            }
            else
            {

#line 1542
                _S289 = !isfinite(phat_0);

#line 1542
            }

#line 1542
            bool _S290;

#line 1542
            if(_S289)
            {

#line 1542
                _S290 = true;

#line 1542
            }
            else
            {

#line 1542
                bool _S291 = occluded_0(p_9, wi_1, dR_0 * 0.99900001287460327f, kernelContext_43);

#line 1542
                _S290 = _S291;

#line 1542
            }

#line 1542
            if(_S290)
            {

#line 1542
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1544
            float wgt_0 = phat_0 * *(kernelContext_43->restir_0+(ro_2 + 25U)) * _S284 * jac_0;

#line 1544
            bool _S292;
            if(!isfinite(wgt_0))
            {

#line 1545
                _S292 = true;

#line 1545
            }
            else
            {

#line 1545
                _S292 = wgt_0 <= 0.0f;

#line 1545
            }

#line 1545
            if(_S292)
            {

#line 1545
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1547
            float wsum_1 = wsum_0 + wgt_0;
            float _S293 = Rng_next_0(rng_4);

#line 1548
            float pSel_1;

#line 1548
            float3 cSel_1;

#line 1548
            float3 xSel_1;

#line 1548
            float3 nSel_1;

#line 1548
            float3 lSel_1;

#line 1548
            if((_S293 * wsum_1) < wgt_0)
            {

#line 1548
                pSel_1 = phat_0;

#line 1548
                cSel_1 = c_8;

#line 1548
                xSel_1 = x2_0;

#line 1548
                nSel_1 = n2_1;

#line 1548
                lSel_1 = l2_1;

#line 1548
            }
            else
            {

#line 1548
                pSel_1 = pSel_0;

#line 1548
                cSel_1 = cSel_0;

#line 1548
                xSel_1 = xSel_0;

#line 1548
                nSel_1 = nSel_0;

#line 1548
                lSel_1 = lSel_0;

#line 1548
            }

#line 1548
            pSel_0 = pSel_1;

#line 1548
            cSel_0 = cSel_1;

#line 1548
            xSel_0 = xSel_1;

#line 1548
            nSel_0 = nSel_1;

#line 1548
            lSel_0 = lSel_1;

#line 1548
            mTotal_0 = mTotal_1;

#line 1548
            wsum_0 = wsum_1;

#line 1501
            k_1 = k_1 + 1U;

#line 1501
        }

#line 1490
    }
    else
    {

#line 1490
        pSel_0 = 0.0f;

#line 1490
        cSel_0 = _S274;

#line 1490
        xSel_0 = _S274;

#line 1490
        nSel_0 = _S274;

#line 1490
        lSel_0 = _S274;

#line 1490
        wsum_0 = 0.0f;

#line 1490
        mTotal_0 = 0.0f;

#line 1490
    }

#line 1558
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_43->restir_0+so_0) = wsum_0;
    *(kernelContext_43->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_43->restir_0+(so_0 + 2U)) = pSel_0;

#line 1561
    k_1 = 0U;
    for(;;)
    {

#line 1562
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1562
            break;
        }
        *(kernelContext_43->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1562
        k_1 = k_1 + 1U;

#line 1562
    }

#line 1569
    *(kernelContext_43->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 421
uint sampleAlias_0(float device* table_0, uint base_3, uint n_7, float u_2)
{
    float x_4 = u_2 * float(n_7);
    uint _S294 = min(uint(x_4), n_7 - 1U);

    uint _S295 = base_3 + 2U * _S294;

#line 426
    uint _S296;

#line 426
    if((x_4 - float(_S294)) < table_0[_S295])
    {

#line 426
        _S296 = _S294;

#line 426
    }
    else
    {

#line 426
        _S296 = (as_type<uint>((table_0[_S295 + 1U])));

#line 426
    }

#line 426
    return _S296;
}


#line 1230
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_10, float3 n_8, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_44)
{
    uint o_3 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_44->emitters_0[o_3], kernelContext_44->emitters_0[o_3 + 1U], kernelContext_44->emitters_0[o_3 + 2U]);
    float3 b_1 = float3(kernelContext_44->emitters_0[o_3 + 3U], kernelContext_44->emitters_0[o_3 + 4U], kernelContext_44->emitters_0[o_3 + 5U]);
    float3 c_9 = float3(kernelContext_44->emitters_0[o_3 + 6U], kernelContext_44->emitters_0[o_3 + 7U], kernelContext_44->emitters_0[o_3 + 8U]);
    float3 toL_0 = x_5 - p_10;
    float d2_0 = dot(toL_0, toL_0);
    float _S297 = sqrt(d2_0);

#line 1238
    *dist_0 = _S297;
    float3 _S298 = toL_0 / float3(max(_S297, 9.99999997475242708e-07f)) ;

#line 1239
    *wi_2 = _S298;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S298));
    *cosi_1 = dot(n_8, _S298);
    *g_0 = float3(kernelContext_44->emitters_0[o_3 + 9U], kernelContext_44->emitters_0[o_3 + 10U], kernelContext_44->emitters_0[o_3 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_44->emitters_0[o_3 + 13U] * d2_0 / (max(kernelContext_44->emitters_0[o_3 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1245
    bool _S299;

    if((*cosi_1) > 0.0f)
    {

#line 1247
        _S299 = cosl_0 > 9.9999997473787516e-06f;

#line 1247
    }
    else
    {

#line 1247
        _S299 = false;

#line 1247
    }

#line 1247
    if(_S299)
    {

#line 1247
        _S299 = d2_0 > 9.999999960041972e-13f;

#line 1247
    }
    else
    {

#line 1247
        _S299 = false;

#line 1247
    }

#line 1247
    if(_S299)
    {

#line 1247
        _S299 = ((as_type<uint>((kernelContext_44->emitters_0[o_3 + 14U]))) & recv_0) != 0U;

#line 1247
    }
    else
    {

#line 1247
        _S299 = false;

#line 1247
    }

#line 1247
    return _S299;
}


#line 680
float reflectivePdf_0(const Surface_0 thread* s_10, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S300 = woL_4.z;

#line 684
    float _S301 = 4.0f * _S300;

    float _S302 = 1.0f - s_10->metallic_0;

#line 686
    float _S303 = 1.0f - s_10->transmission_1;
    float _S304 = wiL_3.z;
    float q_3 = (s_10->metallic_0 + _S302 * (s_10->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_10->eta_1) + _S303 * s_10->fSel_0)) * (G1Aniso_0(woL_4, s_10->alphaX_0, s_10->alphaY_0) * DAniso_0(hh_1, s_10->alphaX_0, s_10->alphaY_0) / _S301) + _S302 * _S303 * (1.0f - s_10->fSel_0) * _S304 / 3.1415927410125732f;

#line 688
    float _S305 = s_10->sheenP_0;

#line 688
    float q_4;
    if((s_10->sheenP_0) > 0.0f)
    {

#line 689
        q_4 = (1.0f - _S305) * q_3 + _S305 * _S304 / 3.1415927410125732f;

#line 689
    }
    else
    {

#line 689
        q_4 = q_3;

#line 689
    }

    if((s_10->coat_0) > 0.0f)
    {

#line 691
        q_4 = (1.0f - s_10->coatP_0) * q_4 + s_10->coatP_0 * (G1_0(_S300, s_10->coatAlpha_0) * D_0(hh_1.z, s_10->coatAlpha_0) / _S301);

#line 691
    }

#line 696
    return q_4;
}


#line 1251
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1251
    float _S306 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S307 = plsa_1 * plsa_1;

#line 1254
    return _S307 / max(_S307 + _S306 * _S306, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1271
RestirPick_0 restirDI_0(uint pixel_8, uint recv_1, uint objMat_3, float3 p_11, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_45)
{

#line 1271
    uint selE_0;

#line 1271
    float q_5;

#line 1271
    float phat_1;

#line 1271
    float selPhat_0;

#line 1271
    float3 selX_0;

#line 1271
    bool hasHistory_1;

    uint w_7 = kernelContext_45->params_0[int(0)];
    uint cur_0 = kernelContext_45->params_0[int(6)] & 1U;
    uint _S308 = kernelContext_45->params_0[int(23)];
    float _S309 = float(max(kernelContext_45->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_45->params_0[int(37)], 1U));



    float3 _S310 = float3(0.0f) ;

#line 1281
    uint selE_1 = 0U;

#line 1281
    float selPhat_1 = 0.0f;

#line 1281
    float3 selX_1 = _S310;

#line 1281
    uint k_2 = 0U;

#line 1281
    float mTotal_2 = 0.0f;

#line 1281
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1283
        if(k_2 < (max(kernelContext_45->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1283
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_45->emitCdf_0, 0U, _S308, ue_0);
        uint o_4 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_45->emitters_0[o_4], kernelContext_45->emitters_0[o_4 + 1U], kernelContext_45->emitters_0[o_4 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_45->emitters_0[o_4 + 3U], kernelContext_45->emitters_0[o_4 + 4U], kernelContext_45->emitters_0[o_4 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_45->emitters_0[o_4 + 6U], kernelContext_45->emitters_0[o_4 + 7U], kernelContext_45->emitters_0[o_4 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_45->emitters_0[o_4 + 12U];
        if(area_0 > 0.0f)
        {

#line 1296
            q_5 = kernelContext_45->emitters_0[o_4 + 13U] / area_0;

#line 1296
        }
        else
        {

#line 1296
            q_5 = 0.0f;

#line 1296
        }
        thread float3 wi_3;

#line 1297
        thread float3 g_1;
        thread float dist_1;

#line 1298
        thread float cosi_2;

#line 1298
        thread float plsa_2;

        if(q_5 > 0.0f)
        {

#line 1300
            bool _S311 = restirLight_0(lo_0, recv_1, x_7, p_11, n_9, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_45);

#line 1300
            hasHistory_1 = _S311;

#line 1300
        }
        else
        {

#line 1300
            hasHistory_1 = false;

#line 1300
        }

#line 1300
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1302
            float3 _S312 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_45);
            float _S313 = lum_0(_S312 * g_1);

#line 1303
            float _S314 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1303
            phat_1 = _S313 * _S314;

#line 1300
        }
        else
        {

#line 1300
            phat_1 = 0.0f;

#line 1300
        }

#line 1305
        float wgt_1 = phat_1 / max(q_5, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S315 = Rng_next_0(rng_5);

#line 1310
            if((_S315 * wsum_3) < wgt_1)
            {

#line 1310
                selE_0 = lo_0 + 1U;

#line 1310
                selPhat_0 = phat_1;

#line 1310
                selX_0 = x_7;

#line 1310
            }
            else
            {

#line 1310
                selE_0 = selE_1;

#line 1310
                selPhat_0 = selPhat_1;

#line 1310
                selX_0 = selX_1;

#line 1310
            }

#line 1310
            selE_1 = selE_0;

#line 1310
            selPhat_1 = selPhat_0;

#line 1310
            selX_1 = selX_0;

#line 1310
            wsum_2 = wsum_3;

#line 1307
        }

#line 1283
        k_2 = k_2 + 1U;

#line 1283
        mTotal_2 = mTotal_3;

#line 1283
    }

#line 1319
    if(kernelContext_45->params_0[int(6)] > 0U)
    {

#line 1319
        hasHistory_1 = true;

#line 1319
    }
    else
    {

#line 1319
        hasHistory_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1319
    }

#line 1319
    uint k_3;

#line 1319
    bool crossFrame_1;

#line 1319
    bool _S316;

#line 1319
    bool _S317;

#line 1319
    bool _S318;

#line 1319
    int ny_3;

#line 1319
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_45->params_0[int(6)] == 0U)
        {

#line 1322
            crossFrame_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1322
        }
        else
        {

#line 1322
            crossFrame_1 = false;

#line 1322
        }
        uint _S319 = pixel_8 % w_7;

#line 1323
        int nx_6 = int(_S319);
        uint _S320 = pixel_8 / w_7;

#line 1324
        int ny_4 = int(_S320);



        if(crossFrame_1)
        {

#line 1328
            k_2 = 0U;

#line 1328
        }
        else
        {

#line 1328
            k_2 = kernelContext_45->params_0[int(85)];

#line 1328
        }
        int _S321 = int(kernelContext_45->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1333
        k_3 = 0U;
        for(;;)
        {

#line 1334
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1334
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1340
                thread int dy_2;
                bool _S322 = sampleDiskOffset_0(_S321, &nrng_1, &dx_2, &dy_2);

#line 1341
                if(!_S322)
                {

#line 1342
                    k_3 = k_3 + 1U;

#line 1334
                    continue;
                }

#line 1343
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1345
                    _S316 = true;

#line 1345
                }
                else
                {

#line 1345
                    _S316 = ny_5 < int(0);

#line 1345
                }

#line 1345
                if(_S316)
                {

#line 1345
                    _S317 = true;

#line 1345
                }
                else
                {

#line 1345
                    _S317 = nx_7 >= int(w_7);

#line 1345
                }

#line 1345
                if(_S317)
                {

#line 1345
                    _S318 = true;

#line 1345
                }
                else
                {

#line 1345
                    _S318 = ny_5 >= int(kernelContext_45->params_0[int(1)]);

#line 1345
                }

#line 1345
                if(_S318)
                {

#line 1346
                    k_3 = k_3 + 1U;

#line 1334
                    continue;
                }

#line 1334
                ny_3 = ny_5;

#line 1334
                nx_5 = nx_7;



            }
            else
            {

#line 1338
                ny_3 = ny_4;

#line 1338
                nx_5 = nx_6;

#line 1338
            }

#line 1348
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1348
            float _S323 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1349
                _S316 = k_3 == 0U;

#line 1349
            }
            else
            {

#line 1349
                _S316 = false;

#line 1349
            }

#line 1349
            bool _S324 = restirCompatible_0(ro_3, p_11, n_9, pHitT_3, _S323, objMat_3, _S316, kernelContext_45);

#line 1349
            if(!_S324)
            {

#line 1350
                k_3 = k_3 + 1U;

#line 1334
                continue;
            }

#line 1351
            float _S325 = min(*(kernelContext_45->restir_0+(ro_3 + 5U)), _S309);
            if(_S325 <= 0.0f)
            {

#line 1353
                k_3 = k_3 + 1U;

#line 1334
                continue;
            }

#line 1354
            uint ei_0 = (as_type<uint>((*(kernelContext_45->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S325;
            if(ei_0 == 0U)
            {

#line 1356
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1334
                continue;
            }

#line 1358
            float3 xc_0 = float3(*(kernelContext_45->restir_0+(ro_3 + 1U)), *(kernelContext_45->restir_0+(ro_3 + 2U)), *(kernelContext_45->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1359
            thread float3 g_2;
            thread float dist_2;

#line 1360
            thread float cosi_3;

#line 1360
            thread float plsa_3;

#line 1360
            bool _S326 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_11, n_9, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_45);

            if(_S326)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1364
                float3 _S327 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_45);
                float _S328 = lum_0(_S327 * g_2);

#line 1365
                float _S329 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1365
                q_5 = _S328 * _S329;

#line 1362
            }
            else
            {

#line 1362
                q_5 = 0.0f;

#line 1362
            }

#line 1367
            float wgt_2 = q_5 * *(kernelContext_45->restir_0+(ro_3 + 4U)) * _S325;
            if(wgt_2 > 0.0f)
            {

#line 1368
                _S317 = isfinite(wgt_2);

#line 1368
            }
            else
            {

#line 1368
                _S317 = false;

#line 1368
            }

#line 1368
            if(_S317)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S330 = Rng_next_0(rng_5);

#line 1371
                if((_S330 * wsum_4) < wgt_2)
                {

#line 1371
                    selE_0 = ei_0;

#line 1371
                    phat_1 = q_5;

#line 1371
                    selX_0 = xc_0;

#line 1371
                }
                else
                {

#line 1371
                    selE_0 = selE_1;

#line 1371
                    phat_1 = selPhat_1;

#line 1371
                    selX_0 = selX_1;

#line 1371
                }

#line 1371
                selPhat_0 = wsum_4;

#line 1368
            }
            else
            {

#line 1368
                selE_0 = selE_1;

#line 1368
                phat_1 = selPhat_1;

#line 1368
                selX_0 = selX_1;

#line 1368
                selPhat_0 = wsum_2;

#line 1368
            }

#line 1368
            selE_1 = selE_0;

#line 1368
            selPhat_1 = phat_1;

#line 1368
            selX_1 = selX_0;

#line 1368
            mTotal_2 = mTotal_4;

#line 1368
            wsum_2 = selPhat_0;

#line 1334
            k_3 = k_3 + 1U;

#line 1334
        }

#line 1320
    }

#line 1380
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1381
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1381
    }
    else
    {

#line 1381
        crossFrame_1 = false;

#line 1381
    }

#line 1381
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S331 = selE_1 - 1U;

#line 1388
        thread float3 wi_5;

#line 1388
        thread float3 g_3;
        thread float dist_3;

#line 1389
        thread float cosi_4;

#line 1389
        thread float plsa_4;

#line 1389
        bool _S332 = restirLight_0(_S331, recv_1, selX_1, p_11, n_9, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_45);

#line 1389
        bool _S333 = occluded_0(p_11, wi_5, dist_3 * 0.99900001287460327f, kernelContext_45);

        (&r_6)->occ_0 = _S333;
        if(!_S333)
        {

#line 1398
            if(hasHistory_1)
            {
                if(kernelContext_45->params_0[int(6)] == 0U)
                {

#line 1400
                    crossFrame_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1400
                }
                else
                {

#line 1400
                    crossFrame_1 = false;

#line 1400
                }
                uint _S334 = pixel_8 % w_7;

#line 1401
                int nx_8 = int(_S334);
                uint _S335 = pixel_8 / w_7;

#line 1402
                int ny_6 = int(_S335);
                if(crossFrame_1)
                {

#line 1403
                    k_2 = 0U;

#line 1403
                }
                else
                {

#line 1403
                    k_2 = kernelContext_45->params_0[int(85)];

#line 1403
                }
                int _S336 = int(kernelContext_45->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1406
                k_3 = 0U;

#line 1406
                q_5 = mInit_0;
                for(;;)
                {

#line 1407
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1407
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1413
                        thread int dy_3;
                        bool _S337 = sampleDiskOffset_0(_S336, &nrng_2, &dx_3, &dy_3);

#line 1414
                        if(!_S337)
                        {

#line 1415
                            k_3 = k_3 + 1U;

#line 1407
                            continue;
                        }

#line 1416
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1418
                            hasHistory_1 = true;

#line 1418
                        }
                        else
                        {

#line 1418
                            hasHistory_1 = ny_7 < int(0);

#line 1418
                        }

#line 1418
                        if(hasHistory_1)
                        {

#line 1418
                            _S316 = true;

#line 1418
                        }
                        else
                        {

#line 1418
                            _S316 = nx_9 >= int(w_7);

#line 1418
                        }

#line 1418
                        if(_S316)
                        {

#line 1418
                            _S317 = true;

#line 1418
                        }
                        else
                        {

#line 1418
                            _S317 = ny_7 >= int(kernelContext_45->params_0[int(1)]);

#line 1418
                        }

#line 1418
                        if(_S317)
                        {

#line 1419
                            k_3 = k_3 + 1U;

#line 1407
                            continue;
                        }

#line 1407
                        ny_3 = ny_7;

#line 1407
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1411
                        ny_3 = ny_6;

#line 1411
                        nx_5 = nx_8;

#line 1411
                    }

#line 1421
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1421
                    float _S338 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1422
                        hasHistory_1 = k_3 == 0U;

#line 1422
                    }
                    else
                    {

#line 1422
                        hasHistory_1 = false;

#line 1422
                    }

#line 1422
                    bool _S339 = restirCompatible_0(ro_4, p_11, n_9, pHitT_3, _S338, objMat_3, hasHistory_1, kernelContext_45);

#line 1422
                    if(!_S339)
                    {

#line 1423
                        k_3 = k_3 + 1U;

#line 1407
                        continue;
                    }

#line 1424
                    float _S340 = min(*(kernelContext_45->restir_0+(ro_4 + 5U)), _S309);
                    if(_S340 <= 0.0f)
                    {

#line 1426
                        k_3 = k_3 + 1U;

#line 1407
                        continue;
                    }

#line 1427
                    if(crossFrame_1)
                    {

#line 1427
                        _S316 = k_3 == 0U;

#line 1427
                    }
                    else
                    {

#line 1427
                        _S316 = false;

#line 1427
                    }

#line 1427
                    if(_S316)
                    {

#line 1427
                        selX_0 = p_11;

#line 1427
                    }
                    else
                    {

#line 1427
                        selX_0 = float3(*(kernelContext_45->restir_0+(ro_4 + 8U)), *(kernelContext_45->restir_0+(ro_4 + 9U)), *(kernelContext_45->restir_0+(ro_4 + 10U)));

#line 1427
                    }
                    if(crossFrame_1)
                    {

#line 1428
                        _S317 = k_3 == 0U;

#line 1428
                    }
                    else
                    {

#line 1428
                        _S317 = false;

#line 1428
                    }

#line 1428
                    float3 qn_0;

#line 1428
                    if(_S317)
                    {

#line 1428
                        qn_0 = n_9;

#line 1428
                    }
                    else
                    {

#line 1428
                        qn_0 = float3(*(kernelContext_45->restir_0+(ro_4 + 11U)), *(kernelContext_45->restir_0+(ro_4 + 12U)), *(kernelContext_45->restir_0+(ro_4 + 13U)));

#line 1428
                    }
                    if((length(selX_0 - p_11)) < 9.9999997473787516e-05f)
                    {

#line 1429
                        q_5 = q_5 + _S340;


                        k_3 = k_3 + 1U;

#line 1407
                        continue;
                    }

#line 1434
                    thread float3 qwi_0;

#line 1434
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1435
                    thread float qcosi_0;

#line 1435
                    thread float qplsa_0;

#line 1435
                    bool _S341 = restirLight_0(_S331, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_45);

                    if(_S341)
                    {

#line 1437
                        bool _S342 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_45);

#line 1437
                        _S318 = !_S342;

#line 1437
                    }
                    else
                    {

#line 1437
                        _S318 = false;

#line 1437
                    }

#line 1436
                    if(_S318)
                    {

#line 1436
                        phat_1 = q_5 + _S340;

#line 1436
                    }
                    else
                    {

#line 1436
                        phat_1 = q_5;

#line 1436
                    }

#line 1436
                    q_5 = phat_1;

#line 1407
                    k_3 = k_3 + 1U;

#line 1407
                }

#line 1398
            }
            else
            {

#line 1398
                q_5 = mInit_0;

#line 1398
            }

#line 1443
            float wOut_0 = wsum_2 / max(q_5 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1444
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1444
            }
            else
            {

#line 1444
                hasHistory_1 = false;

#line 1444
            }

#line 1444
            if(hasHistory_1)
            {

#line 1444
                selPhat_1 = wOut_0;

#line 1444
            }
            else
            {

#line 1444
                selPhat_1 = 0.0f;

#line 1444
            }

#line 1444
            (&r_6)->W_0 = selPhat_1;

#line 1392
        }

#line 1386
    }

#line 1447
    uint co_2 = restirBase_0(pixel_8, cur_0);
    *(kernelContext_45->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_45->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_45->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_45->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S343 = kernelContext_45->restir_0+(co_2 + 4U);

#line 1452
    if((&r_6)->occ_0)
    {

#line 1452
        selPhat_1 = 0.0f;

#line 1452
    }
    else
    {

#line 1452
        selPhat_1 = (&r_6)->W_0;

#line 1452
    }

#line 1452
    *_S343 = selPhat_1;
    *(kernelContext_45->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 429
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_46)
{
    uint w_8 = kernelContext_46->params_0[int(24)];
    uint h_7 = kernelContext_46->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_46->envMarginal_0, 0U, h_7, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_46->envCond_0, j_4 * w_8 * 2U, w_8, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_7) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 437
    float3 _S344 = envTexel_0(i_7, j_4, kernelContext_46);
    *le_0 = _S344;
    float _S345 = lum_0(_S344);

#line 439
    float _S346 = pf_0(26U, kernelContext_46);

#line 439
    *pdf_0 = _S345 * _S346;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 144
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_47)
{

#line 144
    float _S347 = pf_0(45U, kernelContext_47);

#line 144
    float _S348 = pf_0(46U, kernelContext_47);

#line 144
    float _S349 = pf_0(47U, kernelContext_47);

#line 144
    float _S350 = pf_0(48U, kernelContext_47);

#line 144
    return float4(_S347, _S348, _S349, _S350);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_12, KernelContext_0 thread* kernelContext_48)
{

#line 53
    float4 _S351 = nrcBounds_0(kernelContext_48);

#line 53
    return saturate((p_12 - _S351.xyz) * float3(_S351.w) );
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
    uint _S352 = k_4 & 1U;

#line 47
    uint _S353 = (k_4 >> 1U) & 1U;

#line 47
    uint _S354 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S352, _S353, _S354);

#line 48
    float _S355;
    if(_S352 != 0U)
    {

#line 49
        _S355 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S355 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S356;

#line 49
    if(_S353 != 0U)
    {

#line 49
        _S356 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S356 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S357 = _S355 * _S356;

#line 49
    if(_S354 != 0U)
    {

#line 49
        _S355 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S355 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_9 = _S357 * _S355;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S358;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S358 = x_8;

#line 55
    }
    else
    {

#line 55
        _S358 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S358;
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
NrcAct_0 nrcForward_0(float3 p_13, float3 n_10, KernelContext_0 thread* kernelContext_49)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S359 = nrcUnit_0(p_13, kernelContext_49);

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
            nrcCorner_0(_S359, l_3, k_5, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_49->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_49->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S360 = 2U * l_3;

#line 72
        (&a_7)->x_9[_S360] = f0_1;
        (&a_7)->x_9[_S360 + 1U] = f1_0;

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
        float device* _S361 = kernelContext_49->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S361;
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
            float s_12 = f0_1 + *(kernelContext_49->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_7)->x_9[k_5];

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
        float device* _S362 = kernelContext_49->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S362;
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
            float s_13 = f0_1 + *(kernelContext_49->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_7)->a1_1[k_5];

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
    uint o_5 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_5 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S363 = kernelContext_49->restir_0+(526080U + o_5);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S363;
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
            float s_14 = f0_1 + *(kernelContext_49->restir_0+(525984U + o_5 * 32U + k_5)) * (&a_7)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_14;

#line 94
        }

        (&a_7)->pre3_0[o_5] = f0_1;
        (&a_7)->y_3[o_5] = nrcSoftplus_0(f0_1);

#line 91
        o_5 = o_5 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_14, float3 n_11, KernelContext_0 thread* kernelContext_50)
{

#line 102
    NrcAct_0 _S364 = nrcForward_0(p_14, n_11, kernelContext_50);

#line 102
    return _S364.y_3;
}


#line 280 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S365 = vh_1.x;

#line 283
    float _S366 = vh_1.y;

#line 283
    float lensq_0 = _S365 * _S365 + _S366 * _S366;

#line 283
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 284
        t1_0 = float3(- _S366, _S365, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S367 = 1.0f - a_8 * a_8;

#line 291
    float b_2 = (1.0f - s_15) * sqrt(_S367) + s_15 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_0 + float3(b_2)  * cross(vh_1, t1_0) + float3(sqrt(max(0.0f, _S367 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_3, u2_3);
}


#line 779
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_3;
    float2 bary_2;
    bool hasBary_0;
};


#line 1582
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_9, uint sampleIdx_1, KernelContext_0 thread* kernelContext_51)
{

#line 1582
    bool _S368;

#line 1582
    uint k_6;

#line 1582
    int chan_1;

#line 1582
    bool _S369;

#line 1582
    bool _S370;

#line 1582
    bool chooseEnv_0;

#line 1582
    bool _S371;

#line 1582
    bool _S372;

#line 1582
    bool suits_0;

#line 1582
    bool track_0;

#line 1582
    float dist_4;

#line 1582
    float vv_0;

#line 1582
    float us_0;

#line 1582
    float _S373;

#line 1582
    float _S374;

#line 1582
    float3 wi_6;

#line 1582
    float3 li_0;

#line 1582
    float _S375 = pf_0(20U, kernelContext_51);

#line 1582
    float _S376 = pf_0(21U, kernelContext_51);

#line 1582
    float _S377 = pf_0(22U, kernelContext_51);

    float3 _S378 = float3(_S375, _S376, _S377);

#line 1584
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1585
        alive_0 = kernelContext_51->params_0[int(28)] != 0U;

#line 1585
    }
    else
    {

#line 1585
        alive_0 = false;

#line 1585
    }
    uint _S379 = kernelContext_51->params_0[int(5)];
    uint emitterCount_0 = kernelContext_51->params_0[int(23)];
    bool hasEnv_0 = kernelContext_51->params_0[int(24)] > 0U;

#line 1588
    float wDist_0;

    if(hasEnv_0)
    {

#line 1590
        if(emitterCount_0 > 0U)
        {

#line 1590
            wDist_0 = 0.5f;

#line 1590
        }
        else
        {

#line 1590
            wDist_0 = 1.0f;

#line 1590
        }

#line 1590
    }
    else
    {

#line 1590
        wDist_0 = 0.0f;

#line 1590
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1592
    uint cls_4 = st_2->cls_0;

#line 1592
    float3 dir_1 = st_2->dir_0;

#line 1592
    float3 org_1 = st_2->org_0;

#line 1592
    int chan_2 = st_2->chan_0;

#line 1592
    uint once_0 = 0U;

#line 1592
    float3 thr_1 = st_2->thr_0;

#line 1599
    for(;;)
    {

#line 1599
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1599
            chan_1 = chan_2;

#line 1599
            alive_0 = true;

#line 1599
            break;
        }

#line 1599
        float wB_0;

#line 1599
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1603
                alive_0 = depth_6 == 0U;

#line 1603
            }
            else
            {

#line 1603
                alive_0 = false;

#line 1603
            }

#line 1603
            if(alive_0)
            {

#line 1603
                alive_0 = kernelContext_51->params_0[int(36)] != 0U;

#line 1603
            }
            else
            {

#line 1603
                alive_0 = false;

#line 1603
            }

#line 1603
            if(alive_0)
            {

#line 1603
                restirClear_0(pixel_9, kernelContext_51);

#line 1603
            }


            bool _S380 = depth_6 == 0U;

#line 1606
            if(_S380)
            {

#line 1606
                alive_0 = kernelContext_51->params_0[int(42)] != 0U;

#line 1606
            }
            else
            {

#line 1606
                alive_0 = false;

#line 1606
            }

#line 1606
            if(alive_0)
            {

#line 1606
                chan_1 = chan_2;

#line 1606
                alive_0 = false;


                break;
            }

#line 1609
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S378, kernelContext_51);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1618
                        alive_0 = depth_6 == 1U;

#line 1618
                    }
                    else
                    {

#line 1618
                        alive_0 = false;

#line 1618
                    }

#line 1618
                    if(alive_0)
                    {

#line 1618
                        wDist_0 = 1.0f;

#line 1618
                    }

#line 1618
                    float _S381 = envPdf_0(dir_1, kernelContext_51);

#line 1618
                    float pl_0 = wDist_0 * _S381;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1620
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1620
                    }
                    else
                    {

#line 1620
                        wDist_0 = 1.0f;

#line 1620
                    }

#line 1620
                    wB_0 = wDist_0;

#line 1616
                }
                else
                {

#line 1616
                    wB_0 = 1.0f;

#line 1616
                }

#line 1622
                if(_S380)
                {

#line 1622
                    float3 _S382 = envRadianceBilinear_0(dir_1, kernelContext_51);

#line 1622
                    envCol_0 = _S382;

#line 1622
                }
                else
                {

#line 1622
                    float3 _S383 = envRadiance_0(dir_1, kernelContext_51);

#line 1622
                    envCol_0 = _S383;

#line 1622
                }

#line 1622
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * envCol_0 * float3(wB_0) , kernelContext_51);

#line 1613
            }

#line 1613
            chan_1 = chan_2;

#line 1613
            alive_0 = false;

#line 1625
            break;
        }

#line 1625
        uint _S384 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S385 = inst_5 + 3U;

#line 1629
        uint instFlags_0 = kernelContext_51->instances_0[_S385] >> 24U;
        bool _S386 = depth_6 == 0U;

#line 1630
        if(_S386)
        {

#line 1630
            _S368 = (instFlags_0 & 32U) != 0U;

#line 1630
        }
        else
        {

#line 1630
            _S368 = false;

#line 1630
        }

#line 1630
        if(_S368)
        {

#line 1630
            chan_1 = chan_2;

#line 1630
            alive_0 = false;



            break;
        }

#line 1634
        uint _S387 = hq_0->prim_2;

        uint tri_3 = kernelContext_51->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_51->instances_0[inst_5];
        uint i0_2 = kernelContext_51->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_51->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_51->indices_0[tri_3 + 2U] + vo_3;

#line 1640
        InstXform_0 _S388 = loadInstXform_0(inst_5 + 4U, kernelContext_51);

#line 1640
        float3 _S389 = vertexPos_0(i0_2, kernelContext_51);

#line 1640
        thread InstXform_0 _S390 = _S388;

#line 1640
        float3 _S391 = xformPoint_0(&_S390, _S389);

#line 1640
        float3 _S392 = vertexPos_0(i1_1, kernelContext_51);

#line 1640
        thread InstXform_0 _S393 = _S388;

#line 1640
        float3 _S394 = xformPoint_0(&_S393, _S392);

#line 1640
        float3 _S395 = vertexPos_0(i2_1, kernelContext_51);

#line 1640
        thread InstXform_0 _S396 = _S388;

#line 1640
        float3 _S397 = xformPoint_0(&_S396, _S395);

#line 1646
        float3 e1_1 = _S394 - _S391;
        float3 e2_1 = _S397 - _S391;
        float3 _S398 = cross(e1_1, e2_1);

#line 1648
        float3 nOut_0 = normalize(_S398);
        float3 wo_2 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1651
            envCol_0 = nOut_0;

#line 1651
        }
        else
        {

#line 1651
            envCol_0 = - nOut_0;

#line 1651
        }

#line 1651
        float _S399 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S399) ;

#line 1654
        float b1_2;

#line 1654
        float b2_2;

#line 1660
        if(hq_0->hasBary_0)
        {

            float _S400 = hq_0->bary_2.y;

#line 1663
            b1_2 = hq_0->bary_2.x;

#line 1663
            b2_2 = _S400;

#line 1660
        }
        else
        {

#line 1667
            float3 e3_0 = hit_1 - _S391;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S401 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S402 = dot(e3_0, e1_1);

#line 1672
            float _S403 = dot(e3_0, e2_1);
            float _S404 = (d11_0 * _S403 - d12_0 * _S402) / _S401;

#line 1673
            b1_2 = (d22_0 * _S402 - d12_0 * _S403) / _S401;

#line 1673
            b2_2 = _S404;

#line 1660
        }

#line 1675
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1675
        bool _S405;

#line 1675
        uint lobeCls_0;

#line 1675
        float3 ns_2;

#line 1675
        float3 p_15;

#line 1675
        float3 n_12;

#line 1675
        float3 albedo_2;

        if(kernelContext_51->params_0[int(81)] != 0U)
        {

#line 1677
            float _S406 = opacityAt_0(_S384, _S387, float2(b1_2, b2_2), kernelContext_51);


            if(_S406 < 1.0f)
            {

#line 1680
                float _S407 = Rng_next_0(&rng_6);

#line 1680
                _S405 = _S407 >= _S406;

#line 1680
            }
            else
            {

#line 1680
                _S405 = false;

#line 1680
            }

#line 1680
            if(_S405)
            {
                uint miPass_0 = kernelContext_51->instances_0[inst_5 + 2U] * 36U;
                float volDens_0 = kernelContext_51->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1684
                    alive_0 = volDens_0 > 0.0f;

#line 1684
                }
                else
                {

#line 1684
                    alive_0 = false;

#line 1684
                }

#line 1684
                if(alive_0)
                {

#line 1684
                    alive_0 = outside_1;

#line 1684
                }
                else
                {

#line 1684
                    alive_0 = false;

#line 1684
                }

#line 1684
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_51->materials_0[miPass_0 + 28U], kernelContext_51->materials_0[miPass_0 + 29U], kernelContext_51->materials_0[miPass_0 + 30U]);
                    float3 _S408 = float3(1.0f) ;

#line 1687
                    float3 sigmaA_0 = ((_S408 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S409 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1688
                    k_6 = 0U;

#line 1688
                    ns_2 = _S409;

#line 1688
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1691
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1691
                            alive_0 = false;

#line 1691
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_1;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_51->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1700
                            bool _S410 = ((&wq_0)->next());

#line 1700
                            if(_S410)
                            {
                            }
                            else
                            {

#line 1700
                                break;
                            }

#line 1700
                        }
                        uint _S411 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1701
                        if(_S411 != 1U)
                        {

#line 1701
                            alive_0 = false;
                            break;
                        }

#line 1703
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S412 = ((&wq_0)->get_committed_instance_id());

#line 1705
                        uint _S413 = ((&wq_0)->get_committed_primitive_id());

#line 1705
                        float2 _S414 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1705
                        float _S415 = opacityAt_0(_S412, _S413, _S414, kernelContext_51);
                        if(_S415 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1709
                            ns_2 = wOrg_0;

#line 1709
                            wDist_0 = wDist_1;

#line 1691
                            continue;
                        }

#line 1691
                        alive_0 = true;

#line 1691
                        wDist_0 = wDist_1;

#line 1712
                        break;
                    }
                    if(alive_0)
                    {

#line 1714
                        p_15 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1714
                    }
                    else
                    {

#line 1714
                        p_15 = float3(0.0f) ;

#line 1714
                    }
                    if(hasEnv_0)
                    {

#line 1715
                        float3 _S416 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_51);

#line 1715
                        n_12 = _S416;

#line 1715
                    }
                    else
                    {

#line 1715
                        n_12 = _S378;

#line 1715
                    }

                    float3 _S417 = float3(0.0f) ;

#line 1717
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1718
                        if(lobeCls_0 < _S379)
                        {
                        }
                        else
                        {

#line 1718
                            albedo_2 = _S417;

#line 1718
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_51->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_51->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 7U])))));
                            float _S418 = sWi_0.y;

#line 1724
                            if(_S418 > 0.0f)
                            {

#line 1724
                                bool _S419 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_51);

#line 1724
                                _S368 = !_S419;

#line 1724
                            }
                            else
                            {

#line 1724
                                _S368 = false;

#line 1724
                            }

#line 1724
                            if(_S368)
                            {

#line 1724
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_51->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_51->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S418)) , _S417, float3(0.2800000011920929f) );

#line 1724
                            }
                            else
                            {

#line 1724
                                albedo_2 = _S417;

#line 1724
                            }

#line 1729
                            break;
                        }

#line 1718
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1718
                    }

#line 1718
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S408 - p_15) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2)), kernelContext_51);

#line 1734
                    if(!alive_0)
                    {

#line 1734
                        chan_1 = chan_2;

#line 1734
                        alive_0 = false;


                        break;
                    }

#line 1737
                    thr_1 = thr_1 * p_15;

#line 1684
                }

#line 1684
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1684
                chan_1 = chan_2;

#line 1684
                alive_0 = true;

#line 1742
                break;
            }

#line 1677
        }

#line 1745
        float3 _S420 = offsetRayT_0(hit_1, envCol_0, _S399);
        bool _S421 = depth_6 == 1U;

#line 1746
        if(_S421)
        {

#line 1746
            _S405 = st_2->gi_0;

#line 1746
        }
        else
        {

#line 1746
            _S405 = false;

#line 1746
        }

#line 1746
        if(_S405)
        {

            uint _S422 = restirBase_0(pixel_9, kernelContext_51->params_0[int(6)] & 1U);

#line 1749
            k_6 = 0U;
            for(;;)
            {

#line 1750
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1750
                    break;
                }
                *(kernelContext_51->restir_0+(_S422 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_51->restir_0+(_S422 + 19U + k_6)) = envCol_0[k_6];

#line 1750
                k_6 = k_6 + 1U;

#line 1750
            }

#line 1755
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((1U)));

#line 1746
        }

#line 1746
        float3 _S423 = vertexNormal_0(i0_2, kernelContext_51);

#line 1746
        float3 _S424 = vertexNormal_0(i1_1, kernelContext_51);

#line 1746
        float3 _S425 = vertexNormal_0(i2_1, kernelContext_51);

#line 1746
        float3 _S426 = float3(b0_1) ;

#line 1763
        float3 nsObj_1 = _S426 * _S423 + float3(b1_2)  * _S424 + float3(b2_2)  * _S425;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1765
            thread InstXform_0 _S427 = _S388;

#line 1765
            NormalXform_0 _S428 = makeNormalXform_0(&_S427);

#line 1765
            thread NormalXform_0 _S429 = _S428;

#line 1765
            float3 _S430 = xformNormal_0(&_S429, _S423);

#line 1765
            thread NormalXform_0 _S431 = _S428;

#line 1765
            float3 _S432 = xformNormal_0(&_S431, _S424);

#line 1765
            thread NormalXform_0 _S433 = _S428;

#line 1765
            float3 _S434 = xformNormal_0(&_S433, _S425);

#line 1771
            float3 ns_3 = normalize(_S426 * _S430 + float3(b1_2)  * _S432 + float3(b2_2)  * _S434);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1772
                ns_2 = - ns_3;

#line 1772
            }
            else
            {

#line 1772
                ns_2 = ns_3;

#line 1772
            }

#line 1772
            p_15 = offsetRayT_0(shadingPointOffset_0(hit_1, _S391, _S394, _S397, _S430, _S432, _S434, b1_2, b2_2, envCol_0), envCol_0, _S399);

#line 1765
        }
        else
        {

#line 1765
            ns_2 = nOut_0;

#line 1765
            p_15 = _S420;

#line 1765
        }

#line 1777
        if(outside_1)
        {

#line 1777
            n_12 = ns_2;

#line 1777
        }
        else
        {

#line 1777
            n_12 = - ns_2;

#line 1777
        }


        uint _S435 = inst_5 + 2U;

#line 1780
        uint mi_2 = kernelContext_51->instances_0[_S435] * 36U;
        float3 albedo_3 = float3(kernelContext_51->materials_0[mi_2], kernelContext_51->materials_0[mi_2 + 1U], kernelContext_51->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_51->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_51->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_51->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_51->materials_0[mi_2 + 13U]);
        float aniso_0 = clamp(kernelContext_51->materials_0[mi_2 + 32U], 0.0f, 1.0f);
        float anisoRot_0 = kernelContext_51->materials_0[mi_2 + 33U];
        uint texAniso_0 = uint(kernelContext_51->materials_0[mi_2 + 34U]);
        float2 _S436 = float2(1.0f) ;
        float3 _S437 = float3(1.0f) ;
        float3 _S438 = float3(1.0f, 0.5f, 1.0f);
        float3 _S439 = float3(0.0f) ;

#line 1793
        bool _S440;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0) > 0U)
        {

#line 1795
            _S440 = true;

#line 1795
        }
        else
        {

#line 1795
            _S440 = aniso_0 > 9.9999997473787516e-05f;

#line 1795
        }

#line 1795
        bool _S441;

#line 1795
        bool _S442;

#line 1795
        bool hasUvTg_0;

#line 1795
        float3 texEmission_0;

#line 1795
        float3 anisoTexVal_0;

#line 1795
        float3 n_13;

#line 1795
        float3 uvTg_0;

#line 1795
        float2 texRM_0;

#line 1795
        if(_S440)
        {
            uint _S443 = 2U * i0_2;

#line 1797
            float2 uv0_2 = float2(kernelContext_51->uvs_0[_S443], kernelContext_51->uvs_0[_S443 + 1U]);
            uint _S444 = 2U * i1_1;
            uint _S445 = 2U * i2_1;
            float2 _S446 = float2(kernelContext_51->uvs_0[_S444], kernelContext_51->uvs_0[_S444 + 1U]) - uv0_2;

#line 1800
            float2 _S447 = float2(kernelContext_51->uvs_0[_S445], kernelContext_51->uvs_0[_S445 + 1U]) - uv0_2;

#line 1800
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S446 + float2(b2_2)  * _S447;


            float _S448 = _S446.x;

#line 1803
            float _S449 = _S447.y;

#line 1803
            float _S450 = _S448 * _S449;

#line 1803
            float _S451 = _S446.y;

#line 1803
            float _S452 = _S447.x;

#line 1803
            float uvPerWorld_0 = sqrt(abs(_S450 - _S451 * _S452) / max(length(_S398), 9.99999968265522539e-21f));
            float _S453 = st_2->pathLen_0;

#line 1804
            float _S454 = pf_0(27U, kernelContext_51);

#line 1804
            float footprint_1 = _S453 * _S454 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1805
                float3 _S455 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1805
                albedo_2 = albedo_3 * _S455;

#line 1805
            }
            else
            {

#line 1805
                albedo_2 = albedo_3;

#line 1805
            }

            if(texMR_0 > 0U)
            {

#line 1807
                float3 _S456 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1807
                texRM_0 = _S456.yz;

#line 1807
            }
            else
            {

#line 1807
                texRM_0 = _S436;

#line 1807
            }

            if(texEm_0 > 0U)
            {

#line 1809
                float3 _S457 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1809
                texEmission_0 = _S457;

#line 1809
            }
            else
            {

#line 1809
                texEmission_0 = _S437;

#line 1809
            }

            if(texAniso_0 > 0U)
            {

#line 1811
                float3 _S458 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1811
                anisoTexVal_0 = _S458;

#line 1811
            }
            else
            {

#line 1811
                anisoTexVal_0 = _S438;

#line 1811
            }

            bool _S459 = texNm_1 > 0U;

#line 1813
            if(_S459)
            {

#line 1813
                _S441 = true;

#line 1813
            }
            else
            {

#line 1813
                _S441 = aniso_0 > 9.9999997473787516e-05f;

#line 1813
            }

#line 1813
            if(_S441)
            {

                float det_1 = _S450 - _S452 * _S451;

#line 1816
                float3 _S460 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S449)  - e2_1 * float3(_S451) ) / _S460;
                float3 dPdv_1 = (e2_1 * float3(_S448)  - e1_1 * float3(_S452) ) / _S460;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1820
                    _S442 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1820
                }
                else
                {

#line 1820
                    _S442 = false;

#line 1820
                }

#line 1820
                if(_S442)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S459)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1828
                            n_13 = - bt_2;

#line 1828
                        }
                        else
                        {

#line 1828
                            n_13 = bt_2;

#line 1828
                        }

#line 1828
                        float3 _S461 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_51);

                        float3 nt_1 = _S461 * float3(2.0f)  - float3(1.0f) ;
                        uint _S462 = mi_2 + 14U;

#line 1831
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_51->materials_0[_S462]))  * tg_3 + float3((nt_1.y * kernelContext_51->materials_0[_S462]))  * n_13 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1832
                            uvTg_0 = ns_4;

#line 1832
                        }
                        else
                        {

#line 1832
                            uvTg_0 = - ns_4;

#line 1832
                        }

#line 1832
                        n_13 = uvTg_0;

#line 1825
                    }
                    else
                    {

#line 1825
                        n_13 = n_12;

#line 1825
                    }

#line 1825
                    hasUvTg_0 = true;

#line 1825
                    uvTg_0 = tg_3;

#line 1820
                }
                else
                {

#line 1820
                    n_13 = n_12;

#line 1820
                    hasUvTg_0 = false;

#line 1820
                    uvTg_0 = _S439;

#line 1820
                }

#line 1813
            }
            else
            {

#line 1813
                n_13 = n_12;

#line 1813
                hasUvTg_0 = false;

#line 1813
                uvTg_0 = _S439;

#line 1813
            }

#line 1795
        }
        else
        {

#line 1795
            n_13 = n_12;

#line 1795
            texEmission_0 = _S437;

#line 1795
            texRM_0 = _S436;

#line 1795
            hasUvTg_0 = false;

#line 1795
            uvTg_0 = _S439;

#line 1795
            anisoTexVal_0 = _S438;

#line 1795
            albedo_2 = albedo_3;

#line 1795
        }

#line 1839
        float woN_0 = dot(n_13, wo_2);

#line 1839
        float3 n_14;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1840
            n_14 = normalize(n_13 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1840
        }
        else
        {

#line 1840
            n_14 = n_13;

#line 1840
        }


        float3 _S463 = float3(kernelContext_51->materials_0[mi_2 + 3U], kernelContext_51->materials_0[mi_2 + 4U], kernelContext_51->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1845
            uint _S464 = emitMask_0(_S384, kernelContext_51);

#line 1845
            uint _S465 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_51);

#line 1845
            _S441 = (_S464 & _S465) == 0U;

#line 1845
        }
        else
        {

#line 1845
            _S441 = false;

#line 1845
        }

#line 1845
        float3 le_1;

#line 1845
        if(_S441)
        {

#line 1845
            le_1 = _S439;

#line 1845
        }
        else
        {

#line 1845
            le_1 = _S463;

#line 1845
        }

#line 1845
        float3 _S466 = float3(0.0f) ;

#line 1845
        bool _S467;

        if(any(le_1 > _S466))
        {

            uint eb_0 = kernelContext_51->instances_0[_S385] & 16777215U;
            if(st_2->misPrev_0)
            {

#line 1851
                _S442 = eb_0 != 0U;

#line 1851
            }
            else
            {

#line 1851
                _S442 = false;

#line 1851
            }

#line 1851
            if(_S442)
            {
                uint e_2 = (eb_0 - 1U + _S387) * 16U;
                float _S468 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1855
                    _S467 = _S421;

#line 1855
                }
                else
                {

#line 1855
                    _S467 = false;

#line 1855
                }

#line 1855
                if(_S467)
                {

#line 1855
                    wB_0 = 1.0f;

#line 1855
                }
                else
                {

#line 1855
                    wB_0 = 1.0f - wDist_0;

#line 1855
                }

#line 1855
                float pl_1 = wB_0 * kernelContext_51->emitters_0[e_2 + 13U] * _S399 * _S399 / (kernelContext_51->emitters_0[e_2 + 12U] * _S468);

#line 1855
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1851
            }
            else
            {

#line 1851
                wB_0 = 1.0f;

#line 1851
            }

#line 1858
            float3 _S469 = thr_1 * le_1 * float3(wB_0) ;

#line 1858
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S469, kernelContext_51);
            if(_S421)
            {

#line 1859
                _S467 = st_2->gi_0;

#line 1859
            }
            else
            {

#line 1859
                _S467 = false;

#line 1859
            }

#line 1859
            if(_S467)
            {


                uint _S470 = restirScratch_0(pixel_9) + 18U;

#line 1863
                k_6 = 0U;
                for(;;)
                {

#line 1864
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1864
                        break;
                    }

#line 1865
                    float device* _S471 = kernelContext_51->restir_0+(_S470 + k_6);

#line 1865
                    *_S471 = *_S471 + _S469[k_6];

#line 1864
                    k_6 = k_6 + 1U;

#line 1864
                }

#line 1859
            }

#line 1847
        }

#line 1868
        float metallic_1 = kernelContext_51->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_51->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_51->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_51->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_51->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1873
            _S442 = transmission_2 > 0.0f;

#line 1873
        }
        else
        {

#line 1873
            _S442 = false;

#line 1873
        }

#line 1873
        float eta_2;

#line 1873
        float sss_0;

#line 1873
        float3 thr_2;

#line 1873
        if(_S442)
        {


            if(chan_2 < int(0))
            {
                float _S472 = Rng_next_0(&rng_6);

#line 1879
                int _S473 = min(int(_S472 * 3.0f), int(2));
                if(_S473 == int(0))
                {

#line 1880
                    wB_0 = 1.0f;

#line 1880
                }
                else
                {

#line 1880
                    wB_0 = 0.0f;

#line 1880
                }

#line 1880
                if(_S473 == int(1))
                {

#line 1880
                    eta_2 = 1.0f;

#line 1880
                }
                else
                {

#line 1880
                    eta_2 = 0.0f;

#line 1880
                }

#line 1880
                if(_S473 == int(2))
                {

#line 1880
                    sss_0 = 1.0f;

#line 1880
                }
                else
                {

#line 1880
                    sss_0 = 0.0f;

#line 1880
                }

#line 1880
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1880
                chan_1 = _S473;

#line 1880
                thr_2 = thr_3;

#line 1877
            }
            else
            {

#line 1877
                chan_1 = chan_2;

#line 1877
                thr_2 = thr_1;

#line 1877
            }

#line 1877
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1873
        }
        else
        {

#line 1873
            wB_0 = ior_2;

#line 1873
            chan_1 = chan_2;

#line 1873
            thr_2 = thr_1;

#line 1873
        }

#line 1886
        if(_S421)
        {

#line 1886
            _S467 = st_2->gi_0;

#line 1886
        }
        else
        {

#line 1886
            _S467 = false;

#line 1886
        }

#line 1886
        bool _S474;

#line 1886
        if(_S467)
        {

#line 1886
            _S474 = transmission_2 > 0.0f;

#line 1886
        }
        else
        {

#line 1886
            _S474 = false;

#line 1886
        }

#line 1886
        if(_S474)
        {

#line 1887
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((0U)));

#line 1886
        }

        float _S475 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1889
            eta_2 = wB_0;

#line 1889
        }
        else
        {

#line 1889
            eta_2 = 1.0f / wB_0;

#line 1889
        }

        if(sssCompiled_0)
        {

#line 1891
            sss_0 = kernelContext_51->materials_0[mi_2 + 24U];

#line 1891
        }
        else
        {

#line 1891
            sss_0 = 0.0f;

#line 1891
        }

#line 1891
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1892
            sssRad_1 = float3(kernelContext_51->materials_0[mi_2 + 25U], kernelContext_51->materials_0[mi_2 + 26U], kernelContext_51->materials_0[mi_2 + 27U]);

#line 1892
        }
        else
        {

#line 1892
            sssRad_1 = _S439;

#line 1892
        }
        float _S476 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1893
        bool _S477;
        if(sssCompiled_0)
        {

#line 1894
            _S477 = outside_1;

#line 1894
        }
        else
        {

#line 1894
            _S477 = false;

#line 1894
        }

#line 1894
        bool _S478;

#line 1894
        if(_S477)
        {

#line 1894
            _S478 = sss_0 > 0.0010000000474974513f;

#line 1894
        }
        else
        {

#line 1894
            _S478 = false;

#line 1894
        }

#line 1894
        bool _S479;

#line 1894
        if(_S478)
        {

#line 1894
            _S479 = _S476 > 9.9999997473787516e-06f;

#line 1894
        }
        else
        {

#line 1894
            _S479 = false;

#line 1894
        }

#line 1894
        bool _S480;

#line 1894
        if(_S479)
        {

#line 1894
            _S480 = metallic_1 < 0.99900001287460327f;

#line 1894
        }
        else
        {

#line 1894
            _S480 = false;

#line 1894
        }

#line 1894
        bool useRwSss_0;

#line 1894
        if(_S480)
        {

#line 1894
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1894
        }
        else
        {

#line 1894
            useRwSss_0 = false;

#line 1894
        }

#line 1894
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1895
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1895
        }
        else
        {

#line 1895
            sssEff_0 = 0.0f;

#line 1895
        }

        thread float3 T_2;

#line 1897
        thread float3 B_2;

#line 1897
        float alphaX_1;

#line 1897
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_14 * float3(dot(n_14, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S481 = normalize(tg_4);

#line 1907
                    T_2 = _S481;
                    B_2 = cross(n_14, _S481);

#line 1905
                }
                else
                {

#line 1912
                    basis_0(n_14, &T_2, &B_2);

#line 1905
                }

#line 1902
            }
            else
            {

#line 1917
                basis_0(n_14, &T_2, &B_2);

#line 1902
            }

#line 1919
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S482 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S483 = mapDir_1.x;

#line 1929
                    float _S484 = mapDir_1.y;

#line 1929
                    qLobe_0 = float2(cs_1 * _S483 - sn_0 * _S484, sn_0 * _S483 + cs_1 * _S484);

#line 1926
                }
                else
                {

#line 1926
                    qLobe_0 = _S482;

#line 1926
                }

#line 1926
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 1922
            }
            else
            {

#line 1922
                qLobe_0 = _S482;

#line 1922
                alphaX_1 = aniso_0;

#line 1922
            }

#line 1933
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_14, tRot_0);

#line 1935
            alphaX_1 = max(mix(_S475, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1900
        }
        else
        {

#line 1941
            basis_0(n_14, &T_2, &B_2);

#line 1941
            alphaX_1 = _S475;

#line 1900
        }

#line 1943
        float _S485 = max(dot(wo_2, n_14), 9.9999997473787516e-05f);

#line 1943
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S485);
        float fSel_1 = fresnelDielectric_0(_S485, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S475;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S475;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S475 * _S475));

#line 1955
        bool _S486;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1956
            _S486 = transmission_2 < 1.0f;

#line 1956
        }
        else
        {

#line 1956
            _S486 = false;

#line 1956
        }

#line 1956
        float _S487;
        if(_S486)
        {

#line 1957
            float _S488 = ggxAlbedo_0(_S485, alphaEff_0, kernelContext_51);

#line 1957
            _S487 = fSel_1 * _S488;

#line 1957
        }
        else
        {

#line 1957
            _S487 = fSel_1;

#line 1957
        }

#line 1956
        (&surf_3)->fSelEval_0 = _S487;

#line 1961
        (&surf_3)->tComp_0 = 1.0f;

#line 1961
        bool _S489;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1962
            _S489 = transmission_2 > 0.0f;

#line 1962
        }
        else
        {

#line 1962
            _S489 = false;

#line 1962
        }

#line 1962
        bool _S490;

#line 1962
        if(_S489)
        {

#line 1962
            _S490 = rough_1 > 0.0f;

#line 1962
        }
        else
        {

#line 1962
            _S490 = false;

#line 1962
        }

#line 1962
        if(_S490)
        {

#line 1962
            float _S491 = dielectricAlbedo_0(_S485, rough_1, wB_0, outside_1, kernelContext_51);
            (&surf_3)->tComp_0 = 1.0f / max(_S491, 0.10000000149011612f);

#line 1962
        }

#line 1962
        float _S492;


        if(outside_1)
        {

#line 1965
            _S492 = kernelContext_51->materials_0[mi_2 + 15U];

#line 1965
        }
        else
        {

#line 1965
            _S492 = 0.0f;

#line 1965
        }

#line 1965
        (&surf_3)->coat_0 = _S492;
        uint _S493 = mi_2 + 16U;

#line 1966
        (&surf_3)->coatAlpha_0 = max(kernelContext_51->materials_0[_S493] * kernelContext_51->materials_0[_S493], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S485, 1.5f);
        (&surf_3)->coatP_0 = _S492 * coatF_0;

#line 1968
        bool _S494;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1969
            _S494 = ((&surf_3)->coat_0) > 0.0f;

#line 1969
        }
        else
        {

#line 1969
            _S494 = false;

#line 1969
        }

#line 1969
        float _S495;
        if(_S494)
        {

#line 1970
            float _S496 = ggxAlbedo_0(_S485, (&surf_3)->coatAlpha_0, kernelContext_51);

#line 1970
            _S495 = (&surf_3)->coatP_0 * _S496;

#line 1970
        }
        else
        {

#line 1970
            _S495 = (&surf_3)->coatP_0;

#line 1970
        }

#line 1969
        (&surf_3)->coatAtten_0 = _S495;

#line 1969
        float3 _S497;


        if(outside_1)
        {

#line 1972
            _S497 = float3(kernelContext_51->materials_0[mi_2 + 18U], kernelContext_51->materials_0[mi_2 + 19U], kernelContext_51->materials_0[mi_2 + 20U]);

#line 1972
        }
        else
        {

#line 1972
            _S497 = _S439;

#line 1972
        }

#line 1972
        (&surf_3)->sheenColor_0 = _S497;
        float _S498 = max(_S497.x, max(_S497.y, _S497.z));
        float _S499 = max(kernelContext_51->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S499 * _S499;

#line 1975
        float _S500;
        if(_S498 > 0.0f)
        {

#line 1976
            float _S501 = sheenAlbedo_0(_S485, _S499, kernelContext_51);

#line 1976
            _S500 = _S498 * _S501;

#line 1976
        }
        else
        {

#line 1976
            _S500 = 0.0f;

#line 1976
        }

#line 1976
        (&surf_3)->sheenP_0 = _S500;

#line 1976
        bool _S502;

#line 1983
        if(sssCompiled_0)
        {

#line 1983
            _S502 = sssEff_0 > 0.0f;

#line 1983
        }
        else
        {

#line 1983
            _S502 = false;

#line 1983
        }

#line 1983
        float metallic_2;

#line 1983
        float transmission_3;

#line 1983
        float diffSurfaceShare_0;

#line 1983
        float neeSurfaceScale_0;

#line 1983
        float fSel_2;

#line 1983
        float pSssBranch_0;

#line 1983
        float3 p_16;

#line 1983
        float3 n_15;

#line 1983
        float3 woL_8;

#line 1983
        float3 ng_2;

#line 1983
        float3 hit_2;

#line 1983
        float3 thr_4;

#line 1983
        float3 albedo_4;

#line 1983
        if(_S502)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S503 = Rng_next_0(&rng_6);

#line 1987
            if(_S503 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1989
                thread float3 ngExit_1;

#line 1989
                thread float3 nExit_1;

#line 1989
                thread float3 rwThr_1;

#line 1989
                bool _S504 = randomWalkSss_0(_S384, hit_1, envCol_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_51);
                if(!_S504)
                {

#line 1990
                    alive_0 = false;

#line 1990
                    thr_1 = thr_2;
                    break;
                }


                float3 _S505 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S506 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2003
                (&surf_3)->albedo_1 = _S437;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S439;

#line 2012
                metallic_2 = 0.0f;

#line 2012
                transmission_3 = 0.0f;

#line 2012
                p_16 = _S505;

#line 2012
                n_15 = nExit_1;

#line 2012
                woL_8 = _S506;

#line 2012
                diffSurfaceShare_0 = 1.0f;

#line 2012
                neeSurfaceScale_0 = 1.0f;

#line 2012
                ng_2 = ngExit_1;

#line 2012
                hit_2 = pExit_1;

#line 2012
                fSel_2 = 0.0f;

#line 2012
                pSssBranch_0 = 0.0f;

#line 2012
                thr_4 = thr_5;

#line 2012
                albedo_4 = _S437;

#line 1987
            }
            else
            {

#line 2017
                float _S507 = 1.0f - sssEff_0;
                float _S508 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2018
                metallic_2 = metallic_1;

#line 2018
                transmission_3 = transmission_2;

#line 2018
                p_16 = p_15;

#line 2018
                n_15 = n_14;

#line 2018
                woL_8 = woL_7;

#line 2018
                diffSurfaceShare_0 = _S507;

#line 2018
                neeSurfaceScale_0 = _S508;

#line 2018
                ng_2 = envCol_0;

#line 2018
                hit_2 = hit_1;

#line 2018
                fSel_2 = fSel_1;

#line 2018
                pSssBranch_0 = pSssBranch_1;

#line 2018
                thr_4 = thr_2;

#line 2018
                albedo_4 = albedo_2;

#line 1987
            }

#line 1983
        }
        else
        {

#line 1983
            metallic_2 = metallic_1;

#line 1983
            transmission_3 = transmission_2;

#line 1983
            p_16 = p_15;

#line 1983
            n_15 = n_14;

#line 1983
            woL_8 = woL_7;

#line 1983
            diffSurfaceShare_0 = 1.0f;

#line 1983
            neeSurfaceScale_0 = 1.0f;

#line 1983
            ng_2 = envCol_0;

#line 1983
            hit_2 = hit_1;

#line 1983
            fSel_2 = fSel_1;

#line 1983
            pSssBranch_0 = 0.0f;

#line 1983
            thr_4 = thr_2;

#line 1983
            albedo_4 = albedo_2;

#line 1983
        }

#line 1983
        bool _S509;

#line 2024
        if(nrcCompiled_0)
        {

#line 2024
            _S509 = kernelContext_51->params_0[int(44)] != 0U;

#line 2024
        }
        else
        {

#line 2024
            _S509 = false;

#line 2024
        }

#line 2024
        bool _S510;

#line 2024
        if(_S509)
        {

#line 2024
            _S510 = _S421;

#line 2024
        }
        else
        {

#line 2024
            _S510 = false;

#line 2024
        }

#line 2024
        bool _S511;

#line 2024
        if(_S510)
        {

#line 2024
            _S511 = cls_4 == 0U;

#line 2024
        }
        else
        {

#line 2024
            _S511 = false;

#line 2024
        }

#line 2024
        bool _S512;

#line 2024
        if(_S511)
        {

#line 2024
            _S512 = !st_2->gi_0;

#line 2024
        }
        else
        {

#line 2024
            _S512 = false;

#line 2024
        }

#line 2024
        bool _S513;

#line 2024
        if(_S512)
        {

#line 2024
            bool _S514 = nrcFallback_0(pixel_9, kernelContext_51);

#line 2024
            _S513 = !_S514;

#line 2024
        }
        else
        {

#line 2024
            _S513 = false;

#line 2024
        }

#line 2024
        bool _S515;
        if(_S513)
        {

#line 2025
            _S515 = metallic_2 == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S515 = false;

#line 2025
        }

#line 2025
        bool _S516;

#line 2025
        if(_S515)
        {

#line 2025
            _S516 = transmission_3 == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S516 = false;

#line 2025
        }

#line 2025
        bool _S517;

#line 2025
        if(_S516)
        {

#line 2025
            _S517 = ((&surf_3)->coat_0) == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S517 = false;

#line 2025
        }

#line 2025
        bool _S518;

#line 2025
        if(_S517)
        {

#line 2025
            _S518 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S518 = false;

#line 2025
        }

#line 2025
        bool nrcCut_0;

#line 2025
        if(_S518)
        {

#line 2025
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2025
        }
        else
        {

#line 2025
            nrcCut_0 = false;

#line 2025
        }

#line 2025
        k_6 = 0U;



        for(;;)
        {

#line 2029
            if(k_6 < _S379)
            {
            }
            else
            {

#line 2029
                break;
            }
            uint o_6 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_51->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_51->lights_0[o_6 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_51->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 7U]))));

            bool virt_0 = kernelContext_51->lights_0[o_6] == 3U;
            if(virt_0)
            {

#line 2036
                if(alive_0)
                {

#line 2036
                    _S369 = _S386;

#line 2036
                }
                else
                {

#line 2036
                    _S369 = false;

#line 2036
                }

#line 2036
                _S369 = !_S369;

#line 2036
            }
            else
            {

#line 2036
                _S369 = false;

#line 2036
            }

#line 2036
            if(_S369)
            {

#line 2037
                k_6 = k_6 + 1U;

#line 2029
                continue;
            }

#line 2039
            uint _S519 = kernelContext_51->lights_0[o_6 + 14U];

#line 2039
            uint _S520 = recvMask_0(_S384, kernelContext_51);

#line 2039
            if((_S519 & _S520) == 0U)
            {

#line 2040
                k_6 = k_6 + 1U;

#line 2029
                continue;
            }

#line 2044
            if(kernelContext_51->lights_0[o_6] == 1U)
            {

#line 2044
                _S370 = true;

#line 2044
            }
            else
            {

#line 2044
                _S370 = virt_0;

#line 2044
            }

#line 2044
            if(_S370)
            {

#line 2044
                wi_6 = - normalize(vec_0);

#line 2044
                dist_4 = 1.00000001504746622e+30f;

#line 2044
                li_0 = col_0;

#line 2044
            }
            else
            {

#line 2052
                float3 toL_1 = vec_0 - p_16;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S521 = o_6 + 15U;

#line 2057
                if(kernelContext_51->lights_0[_S521] != 0U)
                {

#line 2057
                    float _S522 = iesFactor_0(kernelContext_51->lights_0[_S521] - 1U, - wi_7, kernelContext_51);

#line 2057
                    wi_6 = li_1 * float3(_S522) ;

#line 2057
                }
                else
                {

#line 2057
                    wi_6 = li_1;

#line 2057
                }

                if(kernelContext_51->lights_0[o_6] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_51->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 10U])))), - wi_7) * (as_type<float>((kernelContext_51->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_51->lights_0[o_6 + 12U]))));

#line 2062
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 2059
                }
                else
                {

#line 2059
                    li_0 = wi_6;

#line 2059
                }

#line 2059
                wi_6 = wi_7;

#line 2059
                dist_4 = dist_5;

#line 2044
            }

#line 2066
            float c_12 = dot(n_15, wi_6);
            if(c_12 > 0.0f)
            {

#line 2067
                bool _S523 = occluded_0(p_16, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_51);


                if(alive_0)
                {

#line 2070
                    track_0 = _S386;

#line 2070
                }
                else
                {

#line 2070
                    track_0 = false;

#line 2070
                }
                bool _S524 = !_S523;

#line 2071
                if(_S524)
                {

#line 2071
                    chooseEnv_0 = true;

#line 2071
                }
                else
                {

#line 2071
                    chooseEnv_0 = track_0;

#line 2071
                }

#line 2071
                if(chooseEnv_0)
                {
                    float3 _S525 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2073
                    thread Surface_0 _S526 = surf_3;

#line 2073
                    Lobes_0 _S527 = evalLobes_0(&_S526, woL_8, _S525, kernelContext_51);

#line 2073
                    thread Lobes_0 l_4 = _S527;
                    float3 _S528 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2074
                    (&l_4)->diffuse_0 = _S528;
                    float3 cd_1 = thr_4 * _S528 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S524)
                    {

#line 2077
                        _S371 = !virt_0;

#line 2077
                    }
                    else
                    {

#line 2077
                        _S371 = false;

#line 2077
                    }

#line 2077
                    if(_S371)
                    {

#line 2077
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_51);

#line 2077
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2081
                            vv_0 = 0.0f;

#line 2081
                        }
                        else
                        {

#line 2081
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2081
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S523)
                        {

#line 2083
                            us_0 = 0.0f;

#line 2083
                        }
                        else
                        {

#line 2083
                            us_0 = vv_0;

#line 2083
                        }

#line 2083
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S529 = kernelContext_51->lights_0[o_6 + 13U];

#line 2084
                        float3 _S530 = float3(c_12) ;

#line 2084
                        float3 _S531 = cd_1 / _S530;

#line 2084
                        float3 _S532 = cs_2 / _S530;

#line 2084
                        if(_S523)
                        {

#line 2084
                            _S373 = 0.0f;

#line 2084
                        }
                        else
                        {

#line 2084
                            _S373 = 1.0f;

#line 2084
                        }

#line 2084
                        if(_S523)
                        {

#line 2084
                            _S374 = 0.0f;

#line 2084
                        }
                        else
                        {

#line 2084
                            _S374 = c_12;

#line 2084
                        }

#line 2084
                        addSlot_0(pixel_9, _S529, _S531, _S532, wi_6, _S373, _S374, kernelContext_51);

#line 2079
                    }

#line 2071
                }

#line 2067
            }
            else
            {

#line 2088
                if(!virt_0)
                {

#line 2088
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2088
                }
                else
                {

#line 2088
                    chooseEnv_0 = false;

#line 2088
                }

#line 2088
                if(chooseEnv_0)
                {

#line 2088
                    _S371 = metallic_2 < 1.0f;

#line 2088
                }
                else
                {

#line 2088
                    _S371 = false;

#line 2088
                }

#line 2088
                if(_S371)
                {

#line 2088
                    _S372 = _S475 >= 0.0020000000949949026f;

#line 2088
                }
                else
                {

#line 2088
                    _S372 = false;

#line 2088
                }

#line 2088
                if(_S372)
                {

#line 2088
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2088
                }
                else
                {

#line 2088
                    suits_0 = false;

#line 2088
                }

#line 2088
                if(suits_0)
                {

#line 2088
                    bool _S533 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S399), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_51);


                    if(!_S533)
                    {
                        float3 _S534 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2093
                        thread Surface_0 _S535 = surf_3;

#line 2093
                        float3 _S536 = evalTransmissive_0(&_S535, woL_8, _S534);
                        float3 ct_0 = thr_4 * _S536 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S466))
                        {

#line 2096
                            if(_S386)
                            {

#line 2096
                                lobeCls_0 = 2U;

#line 2096
                            }
                            else
                            {

#line 2096
                                lobeCls_0 = cls_4;

#line 2096
                            }

#line 2096
                            Parts_add_0(&st_2->parts_0, depth_6, lobeCls_0, ct_0, kernelContext_51);

#line 2095
                        }

#line 2091
                    }

#line 2088
                }

#line 2067
            }

#line 2029
            k_6 = k_6 + 1U;

#line 2029
        }

#line 2104
        uint _S537 = _S384 + 1U;

#line 2104
        uint objMat_4 = packObjMat_0(_S537, kernelContext_51->instances_0[_S435] + 1U);

#line 2104
        float _S538 = pf_0(11U, kernelContext_51);

#line 2104
        float _S539 = pf_0(15U, kernelContext_51);

#line 2104
        float _S540 = pf_0(19U, kernelContext_51);
        float3 camOrg_0 = float3(_S538, _S539, _S540);

#line 2105
        float _S541 = pf_0(10U, kernelContext_51);

#line 2105
        float _S542 = pf_0(14U, kernelContext_51);

#line 2105
        float _S543 = pf_0(18U, kernelContext_51);

        float _S544 = max(dot(p_16 - camOrg_0, - float3(_S541, _S542, _S543)), 0.0f);
        if(restirCompiled_0)
        {

#line 2108
            _S369 = _S386;

#line 2108
        }
        else
        {

#line 2108
            _S369 = false;

#line 2108
        }

#line 2108
        if(_S369)
        {

#line 2108
            _S370 = kernelContext_51->params_0[int(36)] != 0U;

#line 2108
        }
        else
        {

#line 2108
            _S370 = false;

#line 2108
        }

#line 2108
        bool _S545;

#line 2108
        bool reDI_0;

#line 2108
        bool refracted_0;

#line 2108
        if(_S370)
        {

#line 2108
            float _S546 = pf_0(3U, kernelContext_51);

            if(_S546 == 0.0f)
            {

#line 2110
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2110
            }
            else
            {

#line 2110
                chooseEnv_0 = false;

#line 2110
            }

#line 2110
            if(chooseEnv_0)
            {

#line 2110
                _S371 = sssEff_0 <= 0.0099999997764825821f;

#line 2110
            }
            else
            {

#line 2110
                _S371 = false;

#line 2110
            }

#line 2110
            if(_S371)
            {

#line 2110
                _S372 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2110
            }
            else
            {

#line 2110
                _S372 = false;

#line 2110
            }
            if(_S372)
            {

#line 2111
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2111
                    suits_0 = true;

#line 2111
                }
                else
                {

#line 2111
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2111
                }

#line 2111
            }
            else
            {

#line 2111
                suits_0 = false;

#line 2111
            }
            if(suits_0)
            {

#line 2112
                _S545 = (kernelContext_51->params_0[int(36)] & 1U) != 0U;

#line 2112
            }
            else
            {

#line 2112
                _S545 = false;

#line 2112
            }

#line 2112
            if(_S545)
            {

#line 2112
                reDI_0 = emitterCount_0 > 0U;

#line 2112
            }
            else
            {

#line 2112
                reDI_0 = false;

#line 2112
            }

            if(suits_0)
            {

#line 2114
                track_0 = (kernelContext_51->params_0[int(36)] & 2U) != 0U;

#line 2114
            }
            else
            {

#line 2114
                track_0 = false;

#line 2114
            }

#line 2114
            if(track_0)
            {

#line 2114
                refracted_0 = !alive_0;

#line 2114
            }
            else
            {

#line 2114
                refracted_0 = false;

#line 2114
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = refracted_0;
            if(suits_0)
            {

#line 2117
                restirGbuffer_0(pixel_9, p_16, n_15, _S544, (&surf_3)->alpha_1, objMat_4, kernelContext_51);


                if(refracted_0)
                {

#line 2120
                    thread Surface_0 _S547 = surf_3;

#line 2120
                    restirGIPrepare_0(pixel_9, objMat_4, p_16, n_15, _S544, &_S547, T_2, B_2, woL_8, &rng_6, kernelContext_51);

#line 2120
                }

#line 2117
            }
            else
            {

#line 2117
                restirClear_0(pixel_9, kernelContext_51);

#line 2117
            }

#line 2108
        }
        else
        {

#line 2108
            reDI_0 = false;

#line 2108
        }

#line 2126
        if(reDI_0)
        {

#line 2126
            uint _S548 = recvMask_0(_S384, kernelContext_51);

#line 2126
            thread Surface_0 _S549 = surf_3;

#line 2126
            RestirPick_0 _S550 = restirDI_0(pixel_9, _S548, objMat_4, p_16, n_15, _S544, &_S549, T_2, B_2, woL_8, &rng_6, kernelContext_51);


            if(_S550.valid_0)
            {


                uint _S551 = _S550.e_1 - 1U;

#line 2133
                uint _S552 = recvMask_0(_S384, kernelContext_51);

#line 2131
                thread float3 wi_8;

#line 2131
                thread float3 g_4;
                thread float dist_6;

#line 2132
                thread float cosi_5;

#line 2132
                thread float plsa_5;

#line 2132
                bool _S553 = restirLight_0(_S551, _S552, _S550.x_6, p_16, n_15, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_51);


                bool _S554 = !_S550.occ_0;

#line 2135
                if(_S554)
                {

#line 2135
                    chooseEnv_0 = true;

#line 2135
                }
                else
                {

#line 2135
                    chooseEnv_0 = alive_0;

#line 2135
                }

#line 2135
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2137
                    thread Surface_0 _S555 = surf_3;

#line 2137
                    float _S556 = restirMis_0(&_S555, woL_8, wiL_7, plsa_5);

#line 2137
                    thread Surface_0 _S557 = surf_3;

#line 2137
                    Lobes_0 _S558 = evalLobes_0(&_S557, woL_8, wiL_7, kernelContext_51);

#line 2137
                    float3 _S559 = float3((_S556 * _S550.W_0)) ;


                    float3 cd_2 = thr_4 * _S558.diffuse_0 * g_4 * _S559;
                    float3 cs_3 = thr_4 * _S558.specular_1 * g_4 * _S559;
                    if(_S554)
                    {

#line 2142
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_3, cd_2, cs_3, kernelContext_51);

#line 2142
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S550.occ_0)
                        {

#line 2148
                            dist_4 = 0.0f;

#line 2148
                        }
                        else
                        {

#line 2148
                            dist_4 = vv_1;

#line 2148
                        }

#line 2148
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S560 = cd_2 / float3(cosi_5) ;

#line 2149
                        float3 _S561 = cs_3 / float3(cosi_5) ;

#line 2149
                        float3 _S562 = wi_8;

#line 2149
                        if(_S550.occ_0)
                        {

#line 2149
                            vv_0 = 0.0f;

#line 2149
                        }
                        else
                        {

#line 2149
                            vv_0 = 1.0f;

#line 2149
                        }

#line 2149
                        if(_S550.occ_0)
                        {

#line 2149
                            us_0 = 0.0f;

#line 2149
                        }
                        else
                        {

#line 2149
                            us_0 = cosi_5;

#line 2149
                        }

#line 2149
                        addSlot_0(pixel_9, 3U, _S560, _S561, _S562, vv_0, us_0, kernelContext_51);

#line 2144
                    }

#line 2135
                }

#line 2129
            }

#line 2126
        }

#line 2156
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2157
            if(hasEnv_0)
            {

#line 2157
                dist_4 = 1.0f;

#line 2157
            }
            else
            {

#line 2157
                dist_4 = 0.0f;

#line 2157
            }

#line 2157
        }
        else
        {

#line 2157
            dist_4 = wDist_0;

#line 2157
        }
        if(hasEnv_0)
        {

#line 2158
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2158
        }
        else
        {

#line 2158
            chooseEnv_0 = false;

#line 2158
        }
        uint qmcPixelSeed_0 = pixel_9 ^ (kernelContext_51->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2160
            _S371 = !chooseEnv_0;

#line 2160
        }
        else
        {

#line 2160
            _S371 = false;

#line 2160
        }

#line 2160
        if(_S371)
        {

#line 2160
            _S372 = !reDI_0;

#line 2160
        }
        else
        {

#line 2160
            _S372 = false;

#line 2160
        }

#line 2160
        if(_S372)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_6 < 2U)
            {

#line 2164
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2164
            }
            else
            {

#line 2165
                float _S563 = Rng_next_0(&rng_6);

#line 2165
                float _S564 = Rng_next_0(&rng_6);

#line 2165
                qLobe_0 = float2(_S563, _S564);

#line 2164
            }


            float ub_1 = qLobe_0.y;

            uint e_3 = sampleAlias_0(kernelContext_51->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_9 = float3(kernelContext_51->emitters_0[e_3], kernelContext_51->emitters_0[e_3 + 1U], kernelContext_51->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_51->emitters_0[e_3 + 3U], kernelContext_51->emitters_0[e_3 + 4U], kernelContext_51->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_51->emitters_0[e_3 + 6U], kernelContext_51->emitters_0[e_3 + 7U], kernelContext_51->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(qLobe_0.x);

            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_16;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_9, c_13 - a_9)), wi_9));
            float cosi_6 = dot(n_15, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 2181
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2181
            }
            else
            {

#line 2181
                suits_0 = false;

#line 2181
            }

#line 2181
            if(suits_0)
            {

#line 2181
                uint _S565 = (as_type<uint>((kernelContext_51->emitters_0[e_3 + 14U])));

#line 2181
                uint _S566 = recvMask_0(_S384, kernelContext_51);

#line 2181
                _S545 = (_S565 & _S566) != 0U;

#line 2181
            }
            else
            {

#line 2181
                _S545 = false;

#line 2181
            }

#line 2181
            if(_S545)
            {

#line 2181
                bool _S567 = occluded_0(p_16, wi_9, dist_7 * 0.99900001287460327f, kernelContext_51);


                if(alive_0)
                {

#line 2184
                    track_0 = _S386;

#line 2184
                }
                else
                {

#line 2184
                    track_0 = false;

#line 2184
                }
                bool _S568 = !_S567;

#line 2185
                if(_S568)
                {

#line 2185
                    refracted_0 = true;

#line 2185
                }
                else
                {

#line 2185
                    refracted_0 = track_0;

#line 2185
                }

#line 2185
                if(refracted_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_51->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_51->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 2188
                    thread Surface_0 _S569 = surf_3;

#line 2188
                    float _S570 = reflectivePdf_0(&_S569, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2190
                        vv_0 = 1.0f;

#line 2190
                    }
                    else
                    {

#line 2190
                        float _S571 = pl_2 * pl_2;

#line 2190
                        vv_0 = _S571 / (_S571 + _S570 * _S570);

#line 2190
                    }
                    float3 le_2 = float3(kernelContext_51->emitters_0[e_3 + 9U], kernelContext_51->emitters_0[e_3 + 10U], kernelContext_51->emitters_0[e_3 + 11U]);

#line 2191
                    thread Surface_0 _S572 = surf_3;

#line 2191
                    Lobes_0 _S573 = evalLobes_0(&_S572, woL_8, wiL_8, kernelContext_51);
                    thread Lobes_0 l_5 = _S573;
                    float3 _S574 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2193
                    (&l_5)->diffuse_0 = _S574;

#line 2193
                    float3 _S575 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S574 * le_2 / _S575 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S575 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S568)
                    {

#line 2196
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_51);

#line 2196
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S567)
                        {

#line 2202
                            us_0 = 0.0f;

#line 2202
                        }
                        else
                        {

#line 2202
                            us_0 = vv_2;

#line 2202
                        }

#line 2202
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2202
                        float3 _S576 = float3(cosi_6) ;
                        float3 _S577 = cd_3 / _S576;

#line 2203
                        float3 _S578 = cs_4 / _S576;

#line 2203
                        if(_S567)
                        {

#line 2203
                            _S373 = 0.0f;

#line 2203
                        }
                        else
                        {

#line 2203
                            _S373 = 1.0f;

#line 2203
                        }

#line 2203
                        if(_S567)
                        {

#line 2203
                            _S374 = 0.0f;

#line 2203
                        }
                        else
                        {

#line 2203
                            _S374 = cosi_6;

#line 2203
                        }

#line 2203
                        addSlot_0(pixel_9, 3U, _S577, _S578, wi_9, _S373, _S374, kernelContext_51);

#line 2198
                    }

#line 2185
                }

#line 2181
            }

#line 2160
        }

#line 2209
        if(chooseEnv_0)
        {

            if(depth_6 < 2U)
            {

#line 2212
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2212
            }
            else
            {

#line 2213
                float _S579 = Rng_next_0(&rng_6);

#line 2213
                float _S580 = Rng_next_0(&rng_6);

#line 2213
                qLobe_0 = float2(_S579, _S580);

#line 2212
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2219
            float3 _S581 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_51);

            float cosi_7 = dot(n_15, _S581);
            if(pdfE_0 > 0.0f)
            {

#line 2222
                suits_0 = cosi_7 > 0.0f;

#line 2222
            }
            else
            {

#line 2222
                suits_0 = false;

#line 2222
            }

#line 2222
            if(suits_0)
            {

#line 2222
                bool _S582 = occluded_0(p_16, _S581, 1.00000001504746622e+30f, kernelContext_51);


                if(alive_0)
                {

#line 2225
                    track_0 = _S386;

#line 2225
                }
                else
                {

#line 2225
                    track_0 = false;

#line 2225
                }
                bool _S583 = !_S582;

#line 2226
                if(_S583)
                {

#line 2226
                    _S545 = true;

#line 2226
                }
                else
                {

#line 2226
                    _S545 = track_0;

#line 2226
                }

#line 2226
                if(_S545)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S581, T_2), dot(_S581, B_2), cosi_7);

#line 2229
                    thread Surface_0 _S584 = surf_3;

#line 2229
                    float _S585 = reflectivePdf_0(&_S584, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2231
                        vv_0 = 1.0f;

#line 2231
                    }
                    else
                    {

#line 2231
                        float _S586 = pl_3 * pl_3;

#line 2231
                        vv_0 = _S586 / (_S586 + _S585 * _S585);

#line 2231
                    }

#line 2231
                    thread Surface_0 _S587 = surf_3;

#line 2231
                    Lobes_0 _S588 = evalLobes_0(&_S587, woL_8, wiL_9, kernelContext_51);
                    thread Lobes_0 l_6 = _S588;
                    float3 _S589 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2233
                    (&l_6)->diffuse_0 = _S589;

#line 2233
                    float3 _S590 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S589 * leE_0 / _S590 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S590 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S583)
                    {

#line 2236
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_51);

#line 2236
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_5);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S582)
                        {

#line 2242
                            us_0 = 0.0f;

#line 2242
                        }
                        else
                        {

#line 2242
                            us_0 = vv_3;

#line 2242
                        }

#line 2242
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_51->params_0[int(41)] == 0U)
                        {

#line 2243
                            float3 _S591 = float3(cosi_7) ;
                            float3 _S592 = cd_4 / _S591;

#line 2244
                            float3 _S593 = cs_5 / _S591;

#line 2244
                            if(_S582)
                            {

#line 2244
                                _S373 = 0.0f;

#line 2244
                            }
                            else
                            {

#line 2244
                                _S373 = 1.0f;

#line 2244
                            }

#line 2244
                            if(_S582)
                            {

#line 2244
                                _S374 = 0.0f;

#line 2244
                            }
                            else
                            {

#line 2244
                                _S374 = cosi_7;

#line 2244
                            }

#line 2244
                            addSlot_0(pixel_9, 3U, _S592, _S593, _S581, _S373, _S374, kernelContext_51);

#line 2243
                        }

#line 2238
                    }

#line 2226
                }

#line 2222
            }

#line 2209
        }

#line 2250
        if(nrcCut_0)
        {

            float3 _S594 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 2253
            float3 _S595 = nrcQuery_0(p_16, n_15, kernelContext_51);

#line 2253
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S594 * _S595, kernelContext_51);

#line 2253
            alive_0 = false;

#line 2253
            thr_1 = thr_4;

            break;
        }



        bool _S596 = depth_6 < 2U;
        if(_S596)
        {

#line 2261
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 2261
        }
        else
        {

#line 2262
            float _S597 = Rng_next_0(&rng_6);

#line 2262
            float _S598 = Rng_next_0(&rng_6);

#line 2262
            qLobe_0 = float2(_S597, _S598);

#line 2261
        }

        float lobe_0 = qLobe_0.x;

#line 2263
        float2 qBsdf_0;

        if(_S596)
        {

#line 2265
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 2265
        }
        else
        {

#line 2266
            float _S599 = Rng_next_0(&rng_6);

#line 2266
            float _S600 = Rng_next_0(&rng_6);

#line 2266
            qBsdf_0 = float2(_S599, _S600);

#line 2265
        }

        float u1_4 = qBsdf_0.x;
        float u2_4 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2277
        if(sssCompiled_0)
        {

#line 2277
            suits_0 = pSssBranch_0 > 0.0f;

#line 2277
        }
        else
        {

#line 2277
            suits_0 = false;

#line 2277
        }

#line 2277
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S601 = pBase_0 * (1.0f - metallic_2);

#line 2285
            float pTrans_0 = _S601 * transmission_3;
            float pSpec_0 = _S601 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_8 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_0 = dot(woL_8, h_8);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_8 - woL_8;
                float _S602 = wiL_10.z;
                float3 _S603 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S602, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2294
                track_0 = _S602 > 0.0f;

#line 2294
                lobeCls_0 = 1U;

#line 2294
                refracted_0 = false;

#line 2294
                wi_6 = wiL_10;

#line 2294
                li_0 = _S603;

#line 2288
            }
            else
            {

#line 2296
                float _S604 = pCoat_0 + pSheen_0;

#line 2296
                if(uLobe_0 < _S604)
                {
                    float3 wiL_11 = cosineLocal_0(u1_4, u2_4);

                    float _S605 = wiL_11.z;

#line 2300
                    float3 _S606 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S605, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S605 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2300
                    track_0 = true;

#line 2300
                    lobeCls_0 = 1U;

#line 2300
                    refracted_0 = false;

#line 2300
                    wi_6 = wiL_11;

#line 2300
                    li_0 = _S606;

#line 2296
                }
                else
                {



                    float _S607 = _S604 + pMetal_0;

#line 2302
                    if(uLobe_0 < _S607)
                    {
                        float3 h_9 = sampleVndfAniso_0(woL_8, alphaX_1, _S475, u1_4, u2_4);
                        float woh_1 = dot(woL_8, h_9);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_9 - woL_8;
                        bool _S608 = (wiL_12.z) > 0.0f;
                        float3 _S609 = schlick_0(albedo_4, woh_1);

#line 2308
                        float _S610 = woL_8.z;

#line 2308
                        thread Surface_0 _S611 = surf_3;

#line 2308
                        float3 _S612 = multiscatterFactor_0(&_S611, _S610, kernelContext_51);

#line 2308
                        float3 _S613 = _S609 * _S612 * float3(G1Aniso_0(wiL_12, alphaX_1, _S475))  * float3(coatBaseScale_0) ;

#line 2308
                        track_0 = _S608;

#line 2308
                        lobeCls_0 = 1U;

#line 2308
                        refracted_0 = false;

#line 2308
                        wi_6 = wiL_12;

#line 2308
                        li_0 = _S613;

#line 2302
                    }
                    else
                    {

#line 2310
                        float _S614 = _S607 + pTrans_0;

#line 2310
                        if(uLobe_0 < _S614)
                        {
                            float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S475, u1_4, u2_4);
                            float woh_2 = dot(woL_8, h_10);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_10 - woL_8;

                                float3 _S615 = float3((G1Aniso_0(wiL_13, alphaX_1, _S475) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2318
                                track_0 = (wiL_13.z) > 0.0f;

#line 2318
                                lobeCls_0 = 1U;

#line 2318
                                refracted_0 = false;

#line 2318
                                wi_6 = wiL_13;

#line 2318
                                li_0 = _S615;

#line 2314
                            }
                            else
                            {

#line 2322
                                float r_8 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 2323
                                float3 _S616 = float3(r_8) ;
                                float3 wiL_14 = - woL_8 * _S616 + float3((r_8 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_10;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2325
                                    _S545 = k_7 > 0.0f;

#line 2325
                                }
                                else
                                {

#line 2325
                                    _S545 = false;

#line 2325
                                }


                                float3 _S617 = albedo_4 * float3(G1Aniso_0(wiL_14, alphaX_1, _S475))  * _S616 * _S616 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2328
                                track_0 = _S545;

#line 2328
                                lobeCls_0 = 2U;

#line 2328
                                refracted_0 = true;

#line 2328
                                wi_6 = wiL_14;

#line 2328
                                li_0 = _S617;

#line 2314
                            }

#line 2310
                        }
                        else
                        {

#line 2331
                            if(uLobe_0 < (_S614 + pSpec_0))
                            {
                                float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S475, u1_4, u2_4);
                                float woh_3 = dot(woL_8, h_11);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_11 - woL_8;

                                float3 _S618 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S475) * coatBaseScale_0)) ;

#line 2337
                                track_0 = (wiL_15.z) > 0.0f;

#line 2337
                                lobeCls_0 = 1U;

#line 2337
                                wi_6 = wiL_15;

#line 2337
                                li_0 = _S618;

#line 2331
                            }
                            else
                            {

#line 2341
                                float3 _S619 = cosineLocal_0(u1_4, u2_4);
                                float3 _S620 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2342
                                track_0 = true;

#line 2342
                                lobeCls_0 = 0U;

#line 2342
                                wi_6 = _S619;

#line 2342
                                li_0 = _S620;

#line 2331
                            }

#line 2331
                            refracted_0 = false;

#line 2310
                        }

#line 2302
                    }

#line 2296
                }

#line 2288
            }

#line 2277
        }
        else
        {

#line 2348
            if(_S596)
            {

#line 2348
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2348
                    _S545 = true;

#line 2348
                }
                else
                {

#line 2348
                    _S545 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2348
                }

#line 2348
            }
            else
            {

#line 2348
                _S545 = false;

#line 2348
            }

#line 2348
            float2 qLayer_0;
            if(_S545)
            {

#line 2349
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 2349
            }
            else
            {

#line 2349
                qLayer_0 = float2(1.0f, 1.0f);

#line 2349
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2351
                if(_S596)
                {

#line 2351
                    vv_0 = qLayer_0.x;

#line 2351
                }
                else
                {

#line 2351
                    float _S621 = Rng_next_0(&rng_6);

#line 2351
                    vv_0 = _S621;

#line 2351
                }

#line 2351
            }
            else
            {

#line 2351
                vv_0 = 1.0f;

#line 2351
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2352
                if(_S596)
                {

#line 2352
                    us_0 = qLayer_0.y;

#line 2352
                }
                else
                {

#line 2352
                    float _S622 = Rng_next_0(&rng_6);

#line 2352
                    us_0 = _S622;

#line 2352
                }

#line 2352
            }
            else
            {

#line 2352
                us_0 = 1.0f;

#line 2352
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_12 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_4 = dot(woL_8, h_12);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_12 - woL_8;
                float _S623 = wiL_16.z;
                float3 _S624 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S623, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2359
                track_0 = _S623 > 0.0f;

#line 2359
                lobeCls_0 = 1U;

#line 2359
                refracted_0 = false;

#line 2359
                wi_6 = wiL_16;

#line 2359
                li_0 = _S624;

#line 2353
            }
            else
            {

#line 2361
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_4, u2_4);

                    float _S625 = wiL_17.z;

#line 2366
                    float3 _S626 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S625, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S625 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2366
                    track_0 = true;

#line 2366
                    lobeCls_0 = 1U;

#line 2366
                    refracted_0 = false;

#line 2366
                    wi_6 = wiL_17;

#line 2366
                    li_0 = _S626;

#line 2361
                }
                else
                {

#line 2368
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_13 = sampleVndfAniso_0(woL_8, alphaX_1, _S475, u1_4, u2_4);
                        float woh_5 = dot(woL_8, h_13);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_13 - woL_8;
                        bool _S627 = (wiL_18.z) > 0.0f;
                        float3 _S628 = schlick_0(albedo_4, woh_5);

#line 2374
                        float _S629 = woL_8.z;

#line 2374
                        thread Surface_0 _S630 = surf_3;

#line 2374
                        float3 _S631 = multiscatterFactor_0(&_S630, _S629, kernelContext_51);

#line 2374
                        float3 _S632 = _S628 * _S631 * float3(G1Aniso_0(wiL_18, alphaX_1, _S475))  * float3(coatBaseScale_0) ;

#line 2374
                        track_0 = _S627;

#line 2374
                        lobeCls_0 = 1U;

#line 2374
                        refracted_0 = false;

#line 2374
                        wi_6 = wiL_18;

#line 2374
                        li_0 = _S632;

#line 2368
                    }
                    else
                    {

#line 2376
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S475, u1_4, u2_4);
                            float woh_6 = dot(woL_8, h_14);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_14 - woL_8;

                                float3 _S633 = float3((G1Aniso_0(wiL_19, alphaX_1, _S475) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2384
                                track_0 = (wiL_19.z) > 0.0f;

#line 2384
                                lobeCls_0 = 1U;

#line 2384
                                refracted_0 = false;

#line 2384
                                wi_6 = wiL_19;

#line 2384
                                li_0 = _S633;

#line 2380
                            }
                            else
                            {

#line 2388
                                float r_9 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2389
                                float3 _S634 = float3(r_9) ;
                                float3 wiL_20 = - woL_8 * _S634 + float3((r_9 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_14;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2391
                                    track_0 = k_8 > 0.0f;

#line 2391
                                }
                                else
                                {

#line 2391
                                    track_0 = false;

#line 2391
                                }



                                float3 _S635 = albedo_4 * float3(G1Aniso_0(wiL_20, alphaX_1, _S475))  * _S634 * _S634 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2395
                                lobeCls_0 = 2U;

#line 2395
                                refracted_0 = true;

#line 2395
                                wi_6 = wiL_20;

#line 2395
                                li_0 = _S635;

#line 2380
                            }

#line 2376
                        }
                        else
                        {

#line 2398
                            if(u3_1 < fSel_2)
                            {
                                float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S475, u1_4, u2_4);
                                float woh_7 = dot(woL_8, h_15);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_15 - woL_8;

                                float3 _S636 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S475) * coatBaseScale_0)) ;

#line 2404
                                track_0 = (wiL_21.z) > 0.0f;

#line 2404
                                lobeCls_0 = 1U;

#line 2404
                                wi_6 = wiL_21;

#line 2404
                                li_0 = _S636;

#line 2398
                            }
                            else
                            {

#line 2408
                                float3 _S637 = cosineLocal_0(u1_4, u2_4);
                                float3 _S638 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2409
                                track_0 = true;

#line 2409
                                lobeCls_0 = 0U;

#line 2409
                                wi_6 = _S637;

#line 2409
                                li_0 = _S638;

#line 2398
                            }

#line 2398
                            refracted_0 = false;

#line 2376
                        }

#line 2368
                    }

#line 2361
                }

#line 2353
            }

#line 2277
        }

#line 2413
        if(!track_0)
        {

#line 2413
            alive_0 = false;

#line 2413
            thr_1 = thr_4;
            break;
        }

#line 2414
        uint cls_5;
        if(_S386)
        {

#line 2415
            cls_5 = lobeCls_0;

#line 2415
        }
        else
        {

#line 2415
            cls_5 = cls_4;

#line 2415
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 2418
            vv_0 = 0.0f;

#line 2418
        }
        else
        {

#line 2418
            thread Surface_0 _S639 = surf_3;

#line 2418
            float _S640 = reflectivePdf_0(&_S639, woL_8, wi_6);

#line 2418
            vv_0 = _S640;

#line 2418
        }

#line 2418
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S537;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_15);

        float side_0 = dot(dir_2, ng_2);
        if(refracted_0)
        {

#line 2424
            _S545 = side_0 >= 0.0f;

#line 2424
        }
        else
        {

#line 2424
            _S545 = side_0 <= 0.0f;

#line 2424
        }

#line 2424
        if(_S545)
        {

#line 2424
            dir_1 = dir_2;

#line 2424
            cls_4 = cls_5;

#line 2424
            alive_0 = false;

#line 2424
            thr_1 = thr_4;
            break;
        }

#line 2425
        float3 _S641;
        if(side_0 > 0.0f)
        {

#line 2426
            _S641 = p_16;

#line 2426
        }
        else
        {

#line 2426
            _S641 = offsetRayT_0(hit_2, - ng_2, _S399);

#line 2426
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_51->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S642 = Rng_next_0(&rng_6);

#line 2432
            if(_S642 > pr_1)
            {

#line 2432
                org_1 = _S641;

#line 2432
                dir_1 = dir_2;

#line 2432
                cls_4 = cls_5;

#line 2432
                alive_0 = false;

#line 2432
                thr_1 = thr_6;
                break;
            }

#line 2433
            thr_1 = thr_6 / float3(pr_1) ;

#line 2429
        }
        else
        {

#line 2429
            thr_1 = thr_6;

#line 2429
        }

#line 1599
        uint _S643 = once_0 + 1U;

#line 1599
        cls_4 = cls_5;

#line 1599
        dir_1 = dir_2;

#line 1599
        org_1 = _S641;

#line 1599
        chan_2 = chan_1;

#line 1599
        once_0 = _S643;

#line 1599
    }

#line 2437
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 2443
        _S368 = st_2->gi_0;

#line 2443
    }
    else
    {

#line 2443
        _S368 = false;

#line 2443
    }

#line 2443
    if(_S368)
    {

        uint so_2 = restirScratch_0(pixel_9);

#line 2446
        k_6 = 0U;
        for(;;)
        {

#line 2447
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2447
                break;
            }
            *(kernelContext_51->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_51->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2447
            k_6 = k_6 + 1U;

#line 2447
        }

#line 2452
        *(kernelContext_51->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2443
    }

#line 2454
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_17, float v_6, KernelContext_0 thread* kernelContext_52)
{

#line 27
    uint _S644 = pathCount_0(kernelContext_52);

#line 27
    *(kernelContext_52->state_0+(f_3 * _S644 + p_17)) = (as_type<uint>((v_6)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_18, float3 v_7, KernelContext_0 thread* kernelContext_53)
{

#line 29
    putF_0(f_4, p_18, v_7.x, kernelContext_53);

#line 29
    putF_0(f_4 + 1U, p_18, v_7.y, kernelContext_53);

#line 29
    putF_0(f_4 + 2U, p_18, v_7.z, kernelContext_53);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_16, uint p_19, KernelContext_0 thread* kernelContext_54)
{

#line 35
    uint _S645 = pathCount_0(kernelContext_54);

#line 35
    put3_0(0U, p_19, s_16->org_0, kernelContext_54);

#line 35
    put3_0(3U, p_19, s_16->dir_0, kernelContext_54);

#line 35
    put3_0(6U, p_19, s_16->thr_0, kernelContext_54);

#line 41
    *(kernelContext_54->state_0+(9U * _S645 + p_19)) = s_16->rng_0;
    uint device* _S646 = kernelContext_54->state_0+(10U * _S645 + p_19);

#line 42
    uint _S647 = (s_16->cls_0) | (uint(s_16->chan_0 + int(1)) << 2U);

#line 42
    uint _S648;

#line 42
    if(s_16->misPrev_0)
    {

#line 42
        _S648 = 16U;

#line 42
    }
    else
    {

#line 42
        _S648 = 0U;

#line 42
    }

#line 42
    uint _S649 = _S647 | _S648;

#line 42
    if(s_16->restir_1)
    {

#line 42
        _S648 = 32U;

#line 42
    }
    else
    {

#line 42
        _S648 = 0U;

#line 42
    }

#line 42
    uint _S650 = _S649 | _S648;

#line 42
    if(s_16->gi_0)
    {

#line 42
        _S648 = 64U;

#line 42
    }
    else
    {

#line 42
        _S648 = 0U;

#line 42
    }

#line 42
    *_S646 = (_S650 | _S648) | ((s_16->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_19, s_16->pathLen_0, kernelContext_54);

#line 42
    putF_0(12U, p_19, s_16->qPrev_0, kernelContext_54);

#line 42
    put3_0(13U, p_19, (&s_16->parts_0)->total_0, kernelContext_54);



    if(kernelContext_54->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_19, (&s_16->parts_0)->directDiffuse_0, kernelContext_54);

#line 46
        put3_0(19U, p_19, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_54);

#line 46
        put3_0(22U, p_19, (&s_16->parts_0)->specular_0, kernelContext_54);

#line 46
        put3_0(25U, p_19, (&s_16->parts_0)->transmission_0, kernelContext_54);

#line 46
        put3_0(28U, p_19, (&s_16->parts_0)->emission_0, kernelContext_54);

#line 46
        putF_0(31U, p_19, s_16->visLit_0, kernelContext_54);

#line 46
        putF_0(32U, p_19, s_16->visTotal_0, kernelContext_54);

#line 46
    }

#line 56
    return;
}


#line 2480 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_10, KernelContext_0 thread* kernelContext_55)
{
    uint co_3 = restirBase_0(pixel_10, kernelContext_55->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_10);
    float wsum_5 = *(kernelContext_55->restir_0+so_3);
    float m_1 = *(kernelContext_55->restir_0+(so_3 + 1U)) + 1.0f;
    float _S651 = *(kernelContext_55->restir_0+(so_3 + 2U));
    float3 _S652 = float3(*(kernelContext_55->restir_0+(so_3 + 3U)), *(kernelContext_55->restir_0+(so_3 + 4U)), *(kernelContext_55->restir_0+(so_3 + 5U)));
    float3 _S653 = float3(*(kernelContext_55->restir_0+(so_3 + 6U)), *(kernelContext_55->restir_0+(so_3 + 7U)), *(kernelContext_55->restir_0+(so_3 + 8U)));
    float3 _S654 = float3(*(kernelContext_55->restir_0+(so_3 + 9U)), *(kernelContext_55->restir_0+(so_3 + 10U)), *(kernelContext_55->restir_0+(so_3 + 11U)));
    float3 _S655 = float3(*(kernelContext_55->restir_0+(so_3 + 12U)), *(kernelContext_55->restir_0+(so_3 + 13U)), *(kernelContext_55->restir_0+(so_3 + 14U)));
    float _S656 = *(kernelContext_55->restir_0+(so_3 + 15U));

#line 2491
    float _S657 = *(kernelContext_55->restir_0+(so_3 + 16U));

#line 2491
    float _S658 = *(kernelContext_55->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_55->restir_0+(so_3 + 18U)), *(kernelContext_55->restir_0+(so_3 + 19U)), *(kernelContext_55->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_55->restir_0+(so_3 + 21U));

#line 2493
    bool own_0;
    if((as_type<uint>((*(kernelContext_55->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2494
        own_0 = qPrev_1 > 0.0f;

#line 2494
    }
    else
    {

#line 2494
        own_0 = false;

#line 2494
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2495
    float pSel_2;

#line 2495
    float wsum_6;

#line 2495
    float W_1;

#line 2495
    float3 lSel_2;

#line 2495
    float3 cSel_2;

#line 2495
    float3 xSel_2;

#line 2495
    float3 nSel_2;

#line 2495
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_10;
            (&r_10)->state_1 = pcg_0(pixel_10 ^ (pcg_0(kernelContext_55->params_0[int(6)] * 2246822507U + 4660U + kernelContext_55->params_0[int(43)] * 1759714724U)));
            float _S659 = Rng_next_0(&r_10);

#line 2507
            if((_S659 * wsum_7) < wOwn_0)
            {


                float3 _S660 = float3(*(kernelContext_55->restir_0+(co_3 + 16U)), *(kernelContext_55->restir_0+(co_3 + 17U)), *(kernelContext_55->restir_0+(co_3 + 18U)));
                float3 _S661 = float3(*(kernelContext_55->restir_0+(co_3 + 19U)), *(kernelContext_55->restir_0+(co_3 + 20U)), *(kernelContext_55->restir_0+(co_3 + 21U)));
                if(_S656 > 9.9999997473787516e-05f)
                {

#line 2513
                    pSel_2 = giTotal_0.x / _S656;

#line 2513
                }
                else
                {

#line 2513
                    pSel_2 = 0.0f;

#line 2513
                }

#line 2513
                if(_S657 > 9.9999997473787516e-05f)
                {

#line 2513
                    wsum_6 = giTotal_0.y / _S657;

#line 2513
                }
                else
                {

#line 2513
                    wsum_6 = 0.0f;

#line 2513
                }

#line 2513
                if(_S658 > 9.9999997473787516e-05f)
                {

#line 2513
                    W_1 = giTotal_0.z / _S658;

#line 2513
                }
                else
                {

#line 2513
                    W_1 = 0.0f;

#line 2513
                }

#line 2513
                float3 _S662 = float3(pSel_2, wsum_6, W_1);

#line 2513
                pSel_2 = pOwn_0;

#line 2513
                lSel_2 = _S662;

#line 2513
                cSel_2 = cOwn_0;

#line 2513
                xSel_2 = _S660;

#line 2513
                nSel_2 = _S661;

#line 2507
            }
            else
            {

#line 2507
                pSel_2 = _S651;

#line 2507
                lSel_2 = _S655;

#line 2507
                cSel_2 = _S652;

#line 2507
                xSel_2 = _S653;

#line 2507
                nSel_2 = _S654;

#line 2507
            }

#line 2507
            wsum_6 = wsum_7;

#line 2501
        }
        else
        {

#line 2501
            pSel_2 = _S651;

#line 2501
            lSel_2 = _S655;

#line 2501
            cSel_2 = _S652;

#line 2501
            xSel_2 = _S653;

#line 2501
            nSel_2 = _S654;

#line 2501
            wsum_6 = wsum_5;

#line 2501
        }

#line 2501
        result_0 = d0_0;

#line 2497
    }
    else
    {

#line 2518
        float3 result_1 = d0_0 + giTotal_0;

#line 2518
        pSel_2 = _S651;

#line 2518
        lSel_2 = _S655;

#line 2518
        cSel_2 = _S652;

#line 2518
        xSel_2 = _S653;

#line 2518
        nSel_2 = _S654;

#line 2518
        wsum_6 = wsum_5;

#line 2518
        result_0 = result_1;

#line 2497
    }

#line 2523
    if(pSel_2 > 0.0f)
    {

#line 2523
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2523
    }
    else
    {

#line 2523
        W_1 = 0.0f;

#line 2523
    }
    if(!isfinite(W_1))
    {

#line 2524
        own_0 = true;

#line 2524
    }
    else
    {

#line 2524
        own_0 = W_1 < 0.0f;

#line 2524
    }

#line 2524
    if(own_0)
    {

#line 2524
        own_0 = true;

#line 2524
    }
    else
    {

#line 2524
        own_0 = any(isnan(lSel_2));

#line 2524
    }

#line 2524
    if(own_0)
    {

#line 2524
        own_0 = true;

#line 2524
    }
    else
    {

#line 2524
        own_0 = any(isinf(lSel_2));

#line 2524
    }

#line 2524
    if(own_0)
    {


        float3 _S663 = float3(0.0f) ;

#line 2528
        W_1 = 0.0f;

#line 2528
        lSel_2 = _S663;

#line 2528
        pSel_2 = 0.0f;

#line 2524
    }

#line 2530
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2530
    uint k_9 = 0U;
    for(;;)
    {

#line 2531
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2531
            break;
        }
        *(kernelContext_55->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_55->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_55->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2531
        k_9 = k_9 + 1U;

#line 2531
    }

#line 2537
    *(kernelContext_55->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_55->restir_0+(co_3 + 26U)) = m_1;
    float device* _S664 = kernelContext_55->restir_0+(co_3 + 27U);

#line 2539
    if(pSel_2 > 0.0f)
    {

#line 2539
        k_9 = 1U;

#line 2539
    }
    else
    {

#line 2539
        k_9 = 0U;

#line 2539
    }

#line 2539
    *_S664 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_11, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_56)
{

#line 2545
    Parts_0 _S665 = st_3->parts_0;

#line 2545
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2548
        visLit_1 = st_3->visLit_0;

#line 2548
    }
    else
    {

#line 2548
        visLit_1 = 0.0f;

#line 2548
    }

#line 2548
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2549
        visTotal_1 = st_3->visTotal_0;

#line 2549
    }
    else
    {

#line 2549
        visTotal_1 = 0.0f;

#line 2549
    }

#line 2549
    float3 _S666 = (&st_3->parts_0)->total_0;

#line 2549
    bool _S667;

    if(restirCompiled_0)
    {

#line 2551
        _S667 = st_3->gi_0;

#line 2551
    }
    else
    {

#line 2551
        _S667 = false;

#line 2551
    }

#line 2551
    float3 radiance_0;

#line 2551
    if(_S667)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2556
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_11) + 22U)) = (as_type<float>((0U)));

#line 2555
        }

#line 2555
        float3 _S668 = giFinish_0(_S666, pixel_11, kernelContext_56);

#line 2555
        radiance_0 = _S668;

#line 2551
    }
    else
    {

#line 2551
        radiance_0 = _S666;

#line 2551
    }

#line 2559
    if(any(isnan(radiance_0)))
    {

#line 2559
        _S667 = true;

#line 2559
    }
    else
    {

#line 2559
        _S667 = any(isinf(radiance_0));

#line 2559
    }

#line 2559
    Parts_0 parts_1;

#line 2559
    if(_S667)
    {
        float3 _S669 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2562
            (&parts_1)->total_0 = _S669;

#line 2562
            (&parts_1)->directDiffuse_0 = _S669;

#line 2562
            (&parts_1)->indirectDiffuse_0 = _S669;

#line 2562
            (&parts_1)->specular_0 = _S669;

#line 2562
            (&parts_1)->transmission_0 = _S669;

#line 2562
            (&parts_1)->emission_0 = _S669;

#line 2562
            visLit_1 = 0.0f;

#line 2562
            visTotal_1 = 0.0f;

#line 2562
        }
        else
        {

#line 2562
            parts_1 = _S665;

#line 2562
        }

#line 2562
        radiance_0 = _S669;

#line 2559
    }
    else
    {

#line 2559
        parts_1 = _S665;

#line 2559
    }

#line 2570
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_56->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S670 = 3U * pixel_11;

#line 2574
        float device* _S671 = kernelContext_56->pixelStats_0+_S670;

#line 2574
        *_S671 = *_S671 + 1.0f;
        float device* _S672 = kernelContext_56->pixelStats_0+(_S670 + 1U);

#line 2575
        *_S672 = *_S672 + l_7;
        float device* _S673 = kernelContext_56->pixelStats_0+(_S670 + 2U);

#line 2576
        *_S673 = *_S673 + l_7 * l_7;

#line 2571
    }

#line 2579
    if(lightingCompiled_0)
    {

#line 2579
        _S667 = kernelContext_56->params_0[int(28)] != 0U;

#line 2579
    }
    else
    {

#line 2579
        _S667 = false;

#line 2579
    }

#line 2579
    if(_S667)
    {
        uint lo_1 = 65U * pixel_11;

#line 2547
        Parts_0 _S674 = parts_1;

#line 2582
        float3 _S675 = float3(0.0f) ;

#line 2582
        if(any((parts_1.directDiffuse_0) != _S675))
        {
            float device* _S676 = kernelContext_56->lighting_0+lo_1;

#line 2584
            *_S676 = *_S676 + _S674.directDiffuse_0.x;
            float device* _S677 = kernelContext_56->lighting_0+(lo_1 + 1U);

#line 2585
            *_S677 = *_S677 + _S674.directDiffuse_0.y;
            float device* _S678 = kernelContext_56->lighting_0+(lo_1 + 2U);

#line 2586
            *_S678 = *_S678 + _S674.directDiffuse_0.z;

#line 2582
        }

#line 2547
        Parts_0 _S679 = parts_1;

#line 2588
        if(any((parts_1.indirectDiffuse_0) != _S675))
        {
            float device* _S680 = kernelContext_56->lighting_0+(lo_1 + 3U);

#line 2590
            *_S680 = *_S680 + _S679.indirectDiffuse_0.x;
            float device* _S681 = kernelContext_56->lighting_0+(lo_1 + 4U);

#line 2591
            *_S681 = *_S681 + _S679.indirectDiffuse_0.y;
            float device* _S682 = kernelContext_56->lighting_0+(lo_1 + 5U);

#line 2592
            *_S682 = *_S682 + _S679.indirectDiffuse_0.z;

#line 2588
        }

#line 2547
        Parts_0 _S683 = parts_1;

#line 2594
        if(any((parts_1.specular_0) != _S675))
        {
            float device* _S684 = kernelContext_56->lighting_0+(lo_1 + 6U);

#line 2596
            *_S684 = *_S684 + _S683.specular_0.x;
            float device* _S685 = kernelContext_56->lighting_0+(lo_1 + 7U);

#line 2597
            *_S685 = *_S685 + _S683.specular_0.y;
            float device* _S686 = kernelContext_56->lighting_0+(lo_1 + 8U);

#line 2598
            *_S686 = *_S686 + _S683.specular_0.z;

#line 2594
        }

#line 2547
        Parts_0 _S687 = parts_1;

#line 2600
        if(any((parts_1.transmission_0) != _S675))
        {
            float device* _S688 = kernelContext_56->lighting_0+(lo_1 + 9U);

#line 2602
            *_S688 = *_S688 + _S687.transmission_0.x;
            float device* _S689 = kernelContext_56->lighting_0+(lo_1 + 10U);

#line 2603
            *_S689 = *_S689 + _S687.transmission_0.y;
            float device* _S690 = kernelContext_56->lighting_0+(lo_1 + 11U);

#line 2604
            *_S690 = *_S690 + _S687.transmission_0.z;

#line 2600
        }

#line 2547
        Parts_0 _S691 = parts_1;

#line 2606
        if(any((parts_1.emission_0) != _S675))
        {
            float device* _S692 = kernelContext_56->lighting_0+(lo_1 + 12U);

#line 2608
            *_S692 = *_S692 + _S691.emission_0.x;
            float device* _S693 = kernelContext_56->lighting_0+(lo_1 + 13U);

#line 2609
            *_S693 = *_S693 + _S691.emission_0.y;
            float device* _S694 = kernelContext_56->lighting_0+(lo_1 + 14U);

#line 2610
            *_S694 = *_S694 + _S691.emission_0.z;

#line 2606
        }

#line 2612
        if(visLit_1 != 0.0f)
        {

#line 2613
            float device* _S695 = kernelContext_56->lighting_0+(lo_1 + 15U);

#line 2613
            *_S695 = *_S695 + visLit_1;

#line 2612
        }

        if(visTotal_1 != 0.0f)
        {

#line 2615
            float device* _S696 = kernelContext_56->lighting_0+(lo_1 + 16U);

#line 2615
            *_S696 = *_S696 + visTotal_1;

#line 2614
        }

#line 2579
    }

#line 2617
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_12, KernelContext_0 thread* kernelContext_57)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2622
    finishPathInto_0(st_4, pixel_12, &accRad_1, kernelContext_57);

    uint o_7 = 3U * pixel_12;
    float device* _S697 = kernelContext_57->accum_0+o_7;

#line 2625
    *_S697 = *_S697 + accRad_1.x;
    float device* _S698 = kernelContext_57->accum_0+(o_7 + 1U);

#line 2626
    *_S698 = *_S698 + accRad_1.y;
    float device* _S699 = kernelContext_57->accum_0+(o_7 + 2U);

#line 2627
    *_S699 = *_S699 + accRad_1.z;
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 7
    thread KernelContext_0 kernelContext_58;

#line 7
    (&kernelContext_58)->params_0 = params_1;

#line 7
    (&kernelContext_58)->counts_0 = counts_1;

#line 7
    (&kernelContext_58)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_58)->state_0 = state_2;

#line 7
    (&kernelContext_58)->hits_0 = hits_1;

#line 7
    (&kernelContext_58)->restir_0 = restir_2;

#line 7
    (&kernelContext_58)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_58)->instances_0 = instances_1;

#line 7
    (&kernelContext_58)->indices_0 = indices_1;

#line 7
    (&kernelContext_58)->positions_0 = positions_1;

#line 7
    (&kernelContext_58)->materials_0 = materials_1;

#line 7
    (&kernelContext_58)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_58)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_58)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_58)->scene_0 = scene_1;

#line 7
    (&kernelContext_58)->lights_0 = lights_1;

#line 7
    (&kernelContext_58)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_58)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_58)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_58)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_58)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_58)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_58)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_58)->pixelStats_0 = pixelStats_1;

#line 7
    (&kernelContext_58)->accum_0 = accum_1;

    uint d_9 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_9)))
    {

#line 12
        return;
    }

#line 12
    uint _S700 = queuedPath_0(i_8, d_9, &kernelContext_58);

#line 12
    PathState_0 _S701 = loadPath_0(_S700, d_9, &kernelContext_58);

    thread PathState_0 st_5 = _S701;
    thread Hit_0 h_16;
    uint _S702 = 4U * _S700;

#line 16
    (&h_16)->hit_0 = (*((&kernelContext_58)->hits_0+_S702)) != 0U;
    (&h_16)->inst_4 = *((&kernelContext_58)->hits_0+(_S702 + 1U));
    (&h_16)->prim_2 = *((&kernelContext_58)->hits_0+(_S702 + 2U));
    (&h_16)->t_3 = (as_type<float>((*((&kernelContext_58)->hits_0+(_S702 + 3U)))));
    (&h_16)->bary_2 = float2(0.0f) ;
    (&h_16)->hasBary_0 = false;
    uint _S703 = (&kernelContext_58)->params_0[int(6)];

#line 22
    thread Hit_0 _S704 = h_16;

#line 22
    bool _S705 = shadePath_0(&st_5, &_S704, d_9, _S700, _S703, &kernelContext_58);

#line 22
    bool _S706;

#line 22
    if(_S705)
    {

#line 22
        _S706 = (d_9 + 1U) < ((&kernelContext_58)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S706 = false;

#line 22
    }

#line 22
    if(_S706)
    {

#line 22
        thread PathState_0 _S707 = st_5;

#line 22
        storePath_0(&_S707, _S700, &kernelContext_58);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_58)->counts_0+(d_9 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_58)->queueOut_0+slot_3) = _S700;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S708 = st_5;

#line 22
        finishPath_0(&_S708, _S700, &kernelContext_58);

#line 22
    }

#line 31
    return;
}

