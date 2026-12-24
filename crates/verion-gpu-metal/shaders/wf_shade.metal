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


#line 2439
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2439
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2439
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

#line 1175
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1175
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1562
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S77 = (as_type<float>((0U)));

#line 1565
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
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_20->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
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


#line 1176 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_3)
{

#line 1176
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


#line 952
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_29)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_29->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_29->instances_0[inst_2];
    uint _S155 = inst_2 + 4U;

#line 957
    float3 _S156 = vertexPos_0(kernelContext_29->indices_0[tri_1] + vo_1, kernelContext_29);

#line 957
    float3 _S157 = transformPoint_0(_S155, _S156, kernelContext_29);

#line 957
    float3 _S158 = vertexPos_0(kernelContext_29->indices_0[tri_1 + 1U] + vo_1, kernelContext_29);

#line 957
    float3 _S159 = transformPoint_0(_S155, _S158, kernelContext_29);

#line 957
    float3 _S160 = vertexPos_0(kernelContext_29->indices_0[tri_1 + 2U] + vo_1, kernelContext_29);

#line 957
    float3 _S161 = transformPoint_0(_S155, _S160, kernelContext_29);


    float3 c_5 = cross(_S159 - _S157, _S161 - _S157);
    float l2_0 = dot(c_5, c_5);

#line 961
    float3 _S162;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 962
        _S162 = c_5 * float3(rsqrt(l2_0)) ;

#line 962
    }
    else
    {

#line 962
        _S162 = float3(0.0f, 1.0f, 0.0f);

#line 962
    }

#line 962
    return _S162;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_30)
{

#line 980
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 983
    uint hop_0 = 0U;

#line 983
    float walked_0 = 0.0f;
    for(;;)
    {

#line 984
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 984
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 988
            return false;
        }

#line 989
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_30->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 996
            bool _S163 = ((&q_2)->next());

#line 996
            if(_S163)
            {
            }
            else
            {

#line 996
                break;
            }

#line 996
        }
        uint _S164 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 997
        if(_S164 != 1U)
        {

#line 998
            return false;
        }

#line 999
        float dt_0 = ((&q_2)->get_committed_distance());
        uint _S165 = ((&q_2)->get_committed_instance_id());

#line 1000
        if(_S165 == targetInst_0)
        {
            uint prim_1 = ((&q_2)->get_committed_primitive_id());

#line 1002
            float3 _S166 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_30);

            if((dot(rd_0, _S166)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S166;
                *exitPrim_0 = prim_1;
                float2 _S167 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 1009
                *exitBary_0 = _S167;
                return true;
            }

#line 1000
        }

#line 1013
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 984
        hop_0 = hop_0 + 1U;

#line 984
        walked_0 = walked_1;

#line 984
    }

#line 1015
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


#line 1020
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

#line 1030
    float3 _S173 = vertexNormal_0(i0_1, kernelContext_32);
    float3 _S174 = float3(b0_0)  * _S173;

#line 1031
    float3 _S175 = vertexNormal_0(i1_0, kernelContext_32);

#line 1031
    float3 _S176 = _S174 + float3(b1_1)  * _S175;

#line 1031
    float3 _S177 = vertexNormal_0(i2_0, kernelContext_32);

#line 1031
    float3 nsObj_0 = _S176 + float3(b2_1)  * _S177;

#line 1031
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1033
        float3 _S178 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_32);

        float3 ns_1 = normalize(_S178);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1036
            ns_0 = - ns_1;

#line 1036
        }
        else
        {

#line 1036
            ns_0 = ns_1;

#line 1036
        }

#line 1033
    }
    else
    {

#line 1033
        ns_0 = ngOut_0;

#line 1033
    }

#line 1039
    uint mi_1 = kernelContext_32->instances_0[inst_3 + 2U] * 36U;
    uint texNm_0 = uint(kernelContext_32->materials_0[mi_1 + 13U]);

#line 1040
    bool _S179;
    if(texNm_0 > 0U)
    {

#line 1041
        _S179 = bumpWeight_0 > 0.0099999997764825821f;

#line 1041
    }
    else
    {

#line 1041
        _S179 = false;

#line 1041
    }

#line 1041
    if(_S179)
    {
        uint _S180 = inst_3 + 4U;

#line 1043
        float3 _S181 = vertexPos_0(i0_1, kernelContext_32);

#line 1043
        float3 _S182 = transformPoint_0(_S180, _S181, kernelContext_32);

#line 1043
        float3 _S183 = vertexPos_0(i1_0, kernelContext_32);

#line 1043
        float3 _S184 = transformPoint_0(_S180, _S183, kernelContext_32);

#line 1043
        float3 _S185 = vertexPos_0(i2_0, kernelContext_32);

#line 1043
        float3 _S186 = transformPoint_0(_S180, _S185, kernelContext_32);


        float3 e1_0 = _S184 - _S182;
        float3 e2_0 = _S186 - _S182;
        uint _S187 = 2U * i0_1;

#line 1048
        float2 uv0_1 = float2(kernelContext_32->uvs_0[_S187], kernelContext_32->uvs_0[_S187 + 1U]);
        uint _S188 = 2U * i1_0;
        uint _S189 = 2U * i2_0;
        float2 _S190 = float2(kernelContext_32->uvs_0[_S188], kernelContext_32->uvs_0[_S188 + 1U]) - uv0_1;

#line 1051
        float2 _S191 = float2(kernelContext_32->uvs_0[_S189], kernelContext_32->uvs_0[_S189 + 1U]) - uv0_1;

#line 1051
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S190 + float2(b2_1)  * _S191;


        float _S192 = _S190.x;

#line 1054
        float _S193 = _S191.y;

#line 1054
        float _S194 = _S191.x;

#line 1054
        float _S195 = _S190.y;

#line 1054
        float det_0 = _S192 * _S193 - _S194 * _S195;

#line 1054
        float3 _S196 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S193)  - e2_0 * float3(_S195) ) / _S196;
        float3 dPdv_0 = (e2_0 * float3(_S192)  - e1_0 * float3(_S194) ) / _S196;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1058
            _S179 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1058
        }
        else
        {

#line 1058
            _S179 = false;

#line 1058
        }

#line 1058
        if(_S179)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1061
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1062
                bt_1 = - bt_0;

#line 1062
            }
            else
            {

#line 1062
                bt_1 = bt_0;

#line 1062
            }

#line 1062
            float3 _S197 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_32);

            float3 nt_0 = _S197 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_32->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1065
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1058
        }

#line 1041
    }

#line 1069
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1069
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1069
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_33)
{

#line 1089
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S198 = float3(1.0f) ;

#line 1092
    *rwThr_0 = _S198;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1093
    float3 _S199 = float3(1.0f) ;

    float3 sssAlpha_0 = _S199 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S200 = float3(9.9999997473787516e-05f) ;
    float3 _S201 = _S199 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S198 - sssAlpha_0), _S200)), float3(0.18000000715255737f) , _S198), _S200);


    float _S202 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S203 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S204 = - ngIn_0;

#line 1106
    thread float3 tIn_0;

#line 1106
    thread float3 bIn_0;
    basis_0(_S204, &tIn_0, &bIn_0);
    float _S205 = Rng_next_0(rng_2);

#line 1108
    float _S206 = Rng_next_0(rng_2);

#line 1108
    float3 dLoc_0 = cosineLocal_0(_S205, _S206);

#line 1108
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S204);

#line 1108
    uint step_0 = 0U;

#line 1108
    float3 pos_0 = _S203;


    for(;;)
    {

#line 1111
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1111
            break;
        }
        float3 _S207 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S207.x + _S207.y + _S207.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1116
            return false;
        }

#line 1117
        float3 cpdf_0 = _S207 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S208 = cpdf_0.x;

#line 1119
        uint ch_0;

#line 1119
        if(uc_0 < _S208)
        {

#line 1119
            ch_0 = 0U;

#line 1119
        }
        else
        {

#line 1119
            if(uc_0 < (_S208 + cpdf_0.y))
            {

#line 1119
                ch_0 = 1U;

#line 1119
            }
            else
            {

#line 1119
                ch_0 = 2U;

#line 1119
            }

#line 1119
        }

        float _S209 = Rng_next_0(rng_2);

#line 1121
        float tStep_0 = - log(max(1.0f - _S209, 9.99999997475242708e-07f)) / _S201[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1126
        bool _S210 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_33);
        if(_S210)
        {
            float3 tr_0 = exp(- _S201 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1132
                return false;
            }

#line 1133
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1135
            float3 _S211 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S202, kernelContext_33);
            *nExitShade_0 = _S211;
            return true;
        }

#line 1137
        float3 _S212 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S212;
        float3 tr_1 = exp(- _S201 * _S212);
        float pdfScat_0 = dot(cpdf_0, _S201 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1144
            return false;
        }

#line 1145
        *rwThr_0 = *rwThr_0 * (_S201 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S213 = Rng_next_0(rng_2);

#line 1148
        float cosT_0 = 1.0f - 2.0f * _S213;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S214 = Rng_next_0(rng_2);

#line 1150
        float phi_1 = 6.2831854820251465f * _S214;
        float3 _S215 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S216 = Rng_next_0(rng_2);

#line 1157
            if(_S216 > pr_0)
            {

#line 1158
                return false;
            }

#line 1159
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1154
        }

#line 1111
        uint _S217 = step_0 + 1U;

#line 1111
        rd_1 = _S215;

#line 1111
        step_0 = _S217;

#line 1111
        pos_0 = pos_1;

#line 1111
    }

#line 1162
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


#line 1178
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1178
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1447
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


#line 1201
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S267 = Rng_next_0(rng_3);

#line 1209
    float angle_0 = _S267 * 6.2831854820251465f;
    float _S268 = Rng_next_0(rng_3);

#line 1210
    float rad_0 = sqrt(_S268) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1212
    bool _S269;
    if((*dx_0) != int(0))
    {

#line 1213
        _S269 = true;

#line 1213
    }
    else
    {

#line 1213
        _S269 = (*dy_0) != int(0);

#line 1213
    }

#line 1213
    return _S269;
}


#line 1181
bool restirCompatible_0(uint ro_1, float3 p_8, float3 n_5, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_41)
{
    if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1184
        return false;
    }
    if((dot(float3(*(kernelContext_41->restir_0+(ro_1 + 11U)), *(kernelContext_41->restir_0+(ro_1 + 12U)), *(kernelContext_41->restir_0+(ro_1 + 13U))), n_5)) < 0.89999997615814209f)
    {

#line 1187
        return false;
    }

#line 1188
    if((abs(*(kernelContext_41->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1189
        return false;
    }

#line 1190
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_41->restir_0+(ro_1 + 15U));

#line 1192
        bool _S270;

        if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1194
            _S270 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1194
        }
        else
        {

#line 1194
            _S270 = false;

#line 1194
        }

#line 1193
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


#line 1466
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_9, float3 n_6, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_43)
{
    uint w_6 = kernelContext_43->params_0[int(0)];
    uint _S272 = kernelContext_43->params_0[int(6)] & 1U;
    float _S273 = float(max(kernelContext_43->params_0[int(38)], 1U));



    float3 _S274 = float3(0.0f) ;

#line 1474
    bool hasHistory_0;



    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1478
        hasHistory_0 = true;

#line 1478
    }
    else
    {

#line 1478
        hasHistory_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1478
    }

#line 1478
    uint k_1;

#line 1478
    float pSel_0;

#line 1478
    float mTotal_0;

#line 1478
    float wsum_0;

#line 1478
    float3 cSel_0;

#line 1478
    float3 xSel_0;

#line 1478
    float3 nSel_0;

#line 1478
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1479
        bool crossFrame_0;

        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1481
            crossFrame_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1481
        }
        else
        {

#line 1481
            crossFrame_0 = false;

#line 1481
        }
        uint _S275 = pixel_7 % w_6;

#line 1482
        int nx_2 = int(_S275);
        uint _S276 = pixel_7 / w_6;

#line 1483
        int ny_0 = int(_S276);

#line 1483
        uint _S277;

        if(crossFrame_0)
        {

#line 1485
            _S277 = 0U;

#line 1485
        }
        else
        {

#line 1485
            _S277 = kernelContext_43->params_0[int(85)];

#line 1485
        }
        int _S278 = int(kernelContext_43->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1489
        pSel_0 = 0.0f;

#line 1489
        cSel_0 = _S274;

#line 1489
        xSel_0 = _S274;

#line 1489
        nSel_0 = _S274;

#line 1489
        lSel_0 = _S274;

#line 1489
        k_1 = 0U;

#line 1489
        mTotal_0 = 0.0f;

#line 1489
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1490
            if(k_1 < (1U + _S277))
            {
            }
            else
            {

#line 1490
                break;
            }

#line 1490
            bool _S279;

#line 1490
            bool _S280;

#line 1490
            int ny_1;

#line 1490
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1496
                thread int dy_1;
                bool _S281 = sampleDiskOffset_0(_S278, &nrng_0, &dx_1, &dy_1);

#line 1497
                if(!_S281)
                {

#line 1498
                    k_1 = k_1 + 1U;

#line 1490
                    continue;
                }

#line 1499
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1501
                    hasHistory_0 = true;

#line 1501
                }
                else
                {

#line 1501
                    hasHistory_0 = ny_2 < int(0);

#line 1501
                }

#line 1501
                if(hasHistory_0)
                {

#line 1501
                    _S279 = true;

#line 1501
                }
                else
                {

#line 1501
                    _S279 = nx_4 >= int(w_6);

#line 1501
                }

#line 1501
                if(_S279)
                {

#line 1501
                    _S280 = true;

#line 1501
                }
                else
                {

#line 1501
                    _S280 = ny_2 >= int(kernelContext_43->params_0[int(1)]);

#line 1501
                }

#line 1501
                if(_S280)
                {

#line 1502
                    k_1 = k_1 + 1U;

#line 1490
                    continue;
                }

#line 1490
                ny_1 = ny_2;

#line 1490
                nx_3 = nx_4;



            }
            else
            {

#line 1494
                ny_1 = ny_0;

#line 1494
                nx_3 = nx_2;

#line 1494
            }

#line 1504
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S272 ^ 1U);

#line 1504
            float _S282 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1505
                hasHistory_0 = k_1 == 0U;

#line 1505
            }
            else
            {

#line 1505
                hasHistory_0 = false;

#line 1505
            }

#line 1505
            bool _S283 = restirCompatible_0(ro_2, p_9, n_6, pHitT_2, _S282, objMat_2, hasHistory_0, kernelContext_43);

#line 1505
            if(!_S283)
            {

#line 1506
                k_1 = k_1 + 1U;

#line 1490
                continue;
            }

#line 1507
            float _S284 = min(*(kernelContext_43->restir_0+(ro_2 + 26U)), _S273);
            if(_S284 <= 0.0f)
            {

#line 1509
                k_1 = k_1 + 1U;

#line 1490
                continue;
            }

#line 1510
            float mTotal_1 = mTotal_0 + _S284;
            if((as_type<uint>((*(kernelContext_43->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1511
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1490
                continue;
            }

#line 1513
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

#line 1524
                _S279 = true;

#line 1524
            }
            else
            {

#line 1524
                _S279 = dR_0 < 0.0010000000474974513f;

#line 1524
            }

#line 1524
            if(_S279)
            {

#line 1524
                _S280 = true;

#line 1524
            }
            else
            {

#line 1524
                _S280 = dQ_0 < 0.0010000000474974513f;

#line 1524
            }

#line 1524
            bool _S285;

#line 1524
            if(_S280)
            {

#line 1524
                _S285 = true;

#line 1524
            }
            else
            {

#line 1524
                _S285 = cosR_0 < 0.05000000074505806f;

#line 1524
            }

#line 1524
            bool _S286;

#line 1524
            if(_S285)
            {

#line 1524
                _S286 = true;

#line 1524
            }
            else
            {

#line 1524
                _S286 = cosQ_0 < 0.05000000074505806f;

#line 1524
            }

#line 1524
            if(_S286)
            {

#line 1524
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1490
                continue;
            }

#line 1526
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1526
            bool _S287;
            if(jac_0 > 5.0f)
            {

#line 1527
                _S287 = true;

#line 1527
            }
            else
            {

#line 1527
                _S287 = jac_0 < 0.20000000298023224f;

#line 1527
            }

#line 1527
            if(_S287)
            {

#line 1527
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1490
                continue;
            }

#line 1490
            float3 _S288 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_43);

#line 1529
            float3 c_8 = _S288 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1530
            bool _S289;
            if(phat_0 <= 0.0f)
            {

#line 1531
                _S289 = true;

#line 1531
            }
            else
            {

#line 1531
                _S289 = !isfinite(phat_0);

#line 1531
            }

#line 1531
            bool _S290;

#line 1531
            if(_S289)
            {

#line 1531
                _S290 = true;

#line 1531
            }
            else
            {

#line 1531
                bool _S291 = occluded_0(p_9, wi_1, dR_0 * 0.99900001287460327f, kernelContext_43);

#line 1531
                _S290 = _S291;

#line 1531
            }

#line 1531
            if(_S290)
            {

#line 1531
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1490
                continue;
            }

#line 1533
            float wgt_0 = phat_0 * *(kernelContext_43->restir_0+(ro_2 + 25U)) * _S284 * jac_0;

#line 1533
            bool _S292;
            if(!isfinite(wgt_0))
            {

#line 1534
                _S292 = true;

#line 1534
            }
            else
            {

#line 1534
                _S292 = wgt_0 <= 0.0f;

#line 1534
            }

#line 1534
            if(_S292)
            {

#line 1534
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1490
                continue;
            }

#line 1536
            float wsum_1 = wsum_0 + wgt_0;
            float _S293 = Rng_next_0(rng_4);

#line 1537
            float pSel_1;

#line 1537
            float3 cSel_1;

#line 1537
            float3 xSel_1;

#line 1537
            float3 nSel_1;

#line 1537
            float3 lSel_1;

#line 1537
            if((_S293 * wsum_1) < wgt_0)
            {

#line 1537
                pSel_1 = phat_0;

#line 1537
                cSel_1 = c_8;

#line 1537
                xSel_1 = x2_0;

#line 1537
                nSel_1 = n2_1;

#line 1537
                lSel_1 = l2_1;

#line 1537
            }
            else
            {

#line 1537
                pSel_1 = pSel_0;

#line 1537
                cSel_1 = cSel_0;

#line 1537
                xSel_1 = xSel_0;

#line 1537
                nSel_1 = nSel_0;

#line 1537
                lSel_1 = lSel_0;

#line 1537
            }

#line 1537
            pSel_0 = pSel_1;

#line 1537
            cSel_0 = cSel_1;

#line 1537
            xSel_0 = xSel_1;

#line 1537
            nSel_0 = nSel_1;

#line 1537
            lSel_0 = lSel_1;

#line 1537
            mTotal_0 = mTotal_1;

#line 1537
            wsum_0 = wsum_1;

#line 1490
            k_1 = k_1 + 1U;

#line 1490
        }

#line 1479
    }
    else
    {

#line 1479
        pSel_0 = 0.0f;

#line 1479
        cSel_0 = _S274;

#line 1479
        xSel_0 = _S274;

#line 1479
        nSel_0 = _S274;

#line 1479
        lSel_0 = _S274;

#line 1479
        wsum_0 = 0.0f;

#line 1479
        mTotal_0 = 0.0f;

#line 1479
    }

#line 1547
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_43->restir_0+so_0) = wsum_0;
    *(kernelContext_43->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_43->restir_0+(so_0 + 2U)) = pSel_0;

#line 1550
    k_1 = 0U;
    for(;;)
    {

#line 1551
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1551
            break;
        }
        *(kernelContext_43->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1551
        k_1 = k_1 + 1U;

#line 1551
    }

#line 1558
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


#line 1219
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_10, float3 n_8, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_44)
{
    uint o_3 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_44->emitters_0[o_3], kernelContext_44->emitters_0[o_3 + 1U], kernelContext_44->emitters_0[o_3 + 2U]);
    float3 b_1 = float3(kernelContext_44->emitters_0[o_3 + 3U], kernelContext_44->emitters_0[o_3 + 4U], kernelContext_44->emitters_0[o_3 + 5U]);
    float3 c_9 = float3(kernelContext_44->emitters_0[o_3 + 6U], kernelContext_44->emitters_0[o_3 + 7U], kernelContext_44->emitters_0[o_3 + 8U]);
    float3 toL_0 = x_5 - p_10;
    float d2_0 = dot(toL_0, toL_0);
    float _S297 = sqrt(d2_0);

#line 1227
    *dist_0 = _S297;
    float3 _S298 = toL_0 / float3(max(_S297, 9.99999997475242708e-07f)) ;

#line 1228
    *wi_2 = _S298;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S298));
    *cosi_1 = dot(n_8, _S298);
    *g_0 = float3(kernelContext_44->emitters_0[o_3 + 9U], kernelContext_44->emitters_0[o_3 + 10U], kernelContext_44->emitters_0[o_3 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_44->emitters_0[o_3 + 13U] * d2_0 / (max(kernelContext_44->emitters_0[o_3 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1234
    bool _S299;

    if((*cosi_1) > 0.0f)
    {

#line 1236
        _S299 = cosl_0 > 9.9999997473787516e-06f;

#line 1236
    }
    else
    {

#line 1236
        _S299 = false;

#line 1236
    }

#line 1236
    if(_S299)
    {

#line 1236
        _S299 = d2_0 > 9.999999960041972e-13f;

#line 1236
    }
    else
    {

#line 1236
        _S299 = false;

#line 1236
    }

#line 1236
    if(_S299)
    {

#line 1236
        _S299 = ((as_type<uint>((kernelContext_44->emitters_0[o_3 + 14U]))) & recv_0) != 0U;

#line 1236
    }
    else
    {

#line 1236
        _S299 = false;

#line 1236
    }

#line 1236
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


#line 1240
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1240
    float _S306 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S307 = plsa_1 * plsa_1;

#line 1243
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


#line 1260
RestirPick_0 restirDI_0(uint pixel_8, uint recv_1, uint objMat_3, float3 p_11, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_45)
{

#line 1260
    uint selE_0;

#line 1260
    float q_5;

#line 1260
    float phat_1;

#line 1260
    float selPhat_0;

#line 1260
    float3 selX_0;

#line 1260
    bool hasHistory_1;

    uint w_7 = kernelContext_45->params_0[int(0)];
    uint cur_0 = kernelContext_45->params_0[int(6)] & 1U;
    uint _S308 = kernelContext_45->params_0[int(23)];
    float _S309 = float(max(kernelContext_45->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_45->params_0[int(37)], 1U));



    float3 _S310 = float3(0.0f) ;

#line 1270
    uint selE_1 = 0U;

#line 1270
    float selPhat_1 = 0.0f;

#line 1270
    float3 selX_1 = _S310;

#line 1270
    uint k_2 = 0U;

#line 1270
    float mTotal_2 = 0.0f;

#line 1270
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1272
        if(k_2 < (max(kernelContext_45->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1272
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

#line 1285
            q_5 = kernelContext_45->emitters_0[o_4 + 13U] / area_0;

#line 1285
        }
        else
        {

#line 1285
            q_5 = 0.0f;

#line 1285
        }
        thread float3 wi_3;

#line 1286
        thread float3 g_1;
        thread float dist_1;

#line 1287
        thread float cosi_2;

#line 1287
        thread float plsa_2;

        if(q_5 > 0.0f)
        {

#line 1289
            bool _S311 = restirLight_0(lo_0, recv_1, x_7, p_11, n_9, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_45);

#line 1289
            hasHistory_1 = _S311;

#line 1289
        }
        else
        {

#line 1289
            hasHistory_1 = false;

#line 1289
        }

#line 1289
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1291
            float3 _S312 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_45);
            float _S313 = lum_0(_S312 * g_1);

#line 1292
            float _S314 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1292
            phat_1 = _S313 * _S314;

#line 1289
        }
        else
        {

#line 1289
            phat_1 = 0.0f;

#line 1289
        }

#line 1294
        float wgt_1 = phat_1 / max(q_5, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S315 = Rng_next_0(rng_5);

#line 1299
            if((_S315 * wsum_3) < wgt_1)
            {

#line 1299
                selE_0 = lo_0 + 1U;

#line 1299
                selPhat_0 = phat_1;

#line 1299
                selX_0 = x_7;

#line 1299
            }
            else
            {

#line 1299
                selE_0 = selE_1;

#line 1299
                selPhat_0 = selPhat_1;

#line 1299
                selX_0 = selX_1;

#line 1299
            }

#line 1299
            selE_1 = selE_0;

#line 1299
            selPhat_1 = selPhat_0;

#line 1299
            selX_1 = selX_0;

#line 1299
            wsum_2 = wsum_3;

#line 1296
        }

#line 1272
        k_2 = k_2 + 1U;

#line 1272
        mTotal_2 = mTotal_3;

#line 1272
    }

#line 1308
    if(kernelContext_45->params_0[int(6)] > 0U)
    {

#line 1308
        hasHistory_1 = true;

#line 1308
    }
    else
    {

#line 1308
        hasHistory_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1308
    }

#line 1308
    uint k_3;

#line 1308
    bool crossFrame_1;

#line 1308
    bool _S316;

#line 1308
    bool _S317;

#line 1308
    bool _S318;

#line 1308
    int ny_3;

#line 1308
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_45->params_0[int(6)] == 0U)
        {

#line 1311
            crossFrame_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1311
        }
        else
        {

#line 1311
            crossFrame_1 = false;

#line 1311
        }
        uint _S319 = pixel_8 % w_7;

#line 1312
        int nx_6 = int(_S319);
        uint _S320 = pixel_8 / w_7;

#line 1313
        int ny_4 = int(_S320);



        if(crossFrame_1)
        {

#line 1317
            k_2 = 0U;

#line 1317
        }
        else
        {

#line 1317
            k_2 = kernelContext_45->params_0[int(85)];

#line 1317
        }
        int _S321 = int(kernelContext_45->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1322
        k_3 = 0U;
        for(;;)
        {

#line 1323
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1323
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1329
                thread int dy_2;
                bool _S322 = sampleDiskOffset_0(_S321, &nrng_1, &dx_2, &dy_2);

#line 1330
                if(!_S322)
                {

#line 1331
                    k_3 = k_3 + 1U;

#line 1323
                    continue;
                }

#line 1332
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1334
                    _S316 = true;

#line 1334
                }
                else
                {

#line 1334
                    _S316 = ny_5 < int(0);

#line 1334
                }

#line 1334
                if(_S316)
                {

#line 1334
                    _S317 = true;

#line 1334
                }
                else
                {

#line 1334
                    _S317 = nx_7 >= int(w_7);

#line 1334
                }

#line 1334
                if(_S317)
                {

#line 1334
                    _S318 = true;

#line 1334
                }
                else
                {

#line 1334
                    _S318 = ny_5 >= int(kernelContext_45->params_0[int(1)]);

#line 1334
                }

#line 1334
                if(_S318)
                {

#line 1335
                    k_3 = k_3 + 1U;

#line 1323
                    continue;
                }

#line 1323
                ny_3 = ny_5;

#line 1323
                nx_5 = nx_7;



            }
            else
            {

#line 1327
                ny_3 = ny_4;

#line 1327
                nx_5 = nx_6;

#line 1327
            }

#line 1337
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1337
            float _S323 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1338
                _S316 = k_3 == 0U;

#line 1338
            }
            else
            {

#line 1338
                _S316 = false;

#line 1338
            }

#line 1338
            bool _S324 = restirCompatible_0(ro_3, p_11, n_9, pHitT_3, _S323, objMat_3, _S316, kernelContext_45);

#line 1338
            if(!_S324)
            {

#line 1339
                k_3 = k_3 + 1U;

#line 1323
                continue;
            }

#line 1340
            float _S325 = min(*(kernelContext_45->restir_0+(ro_3 + 5U)), _S309);
            if(_S325 <= 0.0f)
            {

#line 1342
                k_3 = k_3 + 1U;

#line 1323
                continue;
            }

#line 1343
            uint ei_0 = (as_type<uint>((*(kernelContext_45->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S325;
            if(ei_0 == 0U)
            {

#line 1345
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1323
                continue;
            }

#line 1347
            float3 xc_0 = float3(*(kernelContext_45->restir_0+(ro_3 + 1U)), *(kernelContext_45->restir_0+(ro_3 + 2U)), *(kernelContext_45->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1348
            thread float3 g_2;
            thread float dist_2;

#line 1349
            thread float cosi_3;

#line 1349
            thread float plsa_3;

#line 1349
            bool _S326 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_11, n_9, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_45);

            if(_S326)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1353
                float3 _S327 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_45);
                float _S328 = lum_0(_S327 * g_2);

#line 1354
                float _S329 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1354
                q_5 = _S328 * _S329;

#line 1351
            }
            else
            {

#line 1351
                q_5 = 0.0f;

#line 1351
            }

#line 1356
            float wgt_2 = q_5 * *(kernelContext_45->restir_0+(ro_3 + 4U)) * _S325;
            if(wgt_2 > 0.0f)
            {

#line 1357
                _S317 = isfinite(wgt_2);

#line 1357
            }
            else
            {

#line 1357
                _S317 = false;

#line 1357
            }

#line 1357
            if(_S317)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S330 = Rng_next_0(rng_5);

#line 1360
                if((_S330 * wsum_4) < wgt_2)
                {

#line 1360
                    selE_0 = ei_0;

#line 1360
                    phat_1 = q_5;

#line 1360
                    selX_0 = xc_0;

#line 1360
                }
                else
                {

#line 1360
                    selE_0 = selE_1;

#line 1360
                    phat_1 = selPhat_1;

#line 1360
                    selX_0 = selX_1;

#line 1360
                }

#line 1360
                selPhat_0 = wsum_4;

#line 1357
            }
            else
            {

#line 1357
                selE_0 = selE_1;

#line 1357
                phat_1 = selPhat_1;

#line 1357
                selX_0 = selX_1;

#line 1357
                selPhat_0 = wsum_2;

#line 1357
            }

#line 1357
            selE_1 = selE_0;

#line 1357
            selPhat_1 = phat_1;

#line 1357
            selX_1 = selX_0;

#line 1357
            mTotal_2 = mTotal_4;

#line 1357
            wsum_2 = selPhat_0;

#line 1323
            k_3 = k_3 + 1U;

#line 1323
        }

#line 1309
    }

#line 1369
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1370
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1370
    }
    else
    {

#line 1370
        crossFrame_1 = false;

#line 1370
    }

#line 1370
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S331 = selE_1 - 1U;

#line 1377
        thread float3 wi_5;

#line 1377
        thread float3 g_3;
        thread float dist_3;

#line 1378
        thread float cosi_4;

#line 1378
        thread float plsa_4;

#line 1378
        bool _S332 = restirLight_0(_S331, recv_1, selX_1, p_11, n_9, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_45);

#line 1378
        bool _S333 = occluded_0(p_11, wi_5, dist_3 * 0.99900001287460327f, kernelContext_45);

        (&r_6)->occ_0 = _S333;
        if(!_S333)
        {

#line 1387
            if(hasHistory_1)
            {
                if(kernelContext_45->params_0[int(6)] == 0U)
                {

#line 1389
                    crossFrame_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1389
                }
                else
                {

#line 1389
                    crossFrame_1 = false;

#line 1389
                }
                uint _S334 = pixel_8 % w_7;

#line 1390
                int nx_8 = int(_S334);
                uint _S335 = pixel_8 / w_7;

#line 1391
                int ny_6 = int(_S335);
                if(crossFrame_1)
                {

#line 1392
                    k_2 = 0U;

#line 1392
                }
                else
                {

#line 1392
                    k_2 = kernelContext_45->params_0[int(85)];

#line 1392
                }
                int _S336 = int(kernelContext_45->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1395
                k_3 = 0U;

#line 1395
                q_5 = mInit_0;
                for(;;)
                {

#line 1396
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1396
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1402
                        thread int dy_3;
                        bool _S337 = sampleDiskOffset_0(_S336, &nrng_2, &dx_3, &dy_3);

#line 1403
                        if(!_S337)
                        {

#line 1404
                            k_3 = k_3 + 1U;

#line 1396
                            continue;
                        }

#line 1405
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1407
                            hasHistory_1 = true;

#line 1407
                        }
                        else
                        {

#line 1407
                            hasHistory_1 = ny_7 < int(0);

#line 1407
                        }

#line 1407
                        if(hasHistory_1)
                        {

#line 1407
                            _S316 = true;

#line 1407
                        }
                        else
                        {

#line 1407
                            _S316 = nx_9 >= int(w_7);

#line 1407
                        }

#line 1407
                        if(_S316)
                        {

#line 1407
                            _S317 = true;

#line 1407
                        }
                        else
                        {

#line 1407
                            _S317 = ny_7 >= int(kernelContext_45->params_0[int(1)]);

#line 1407
                        }

#line 1407
                        if(_S317)
                        {

#line 1408
                            k_3 = k_3 + 1U;

#line 1396
                            continue;
                        }

#line 1396
                        ny_3 = ny_7;

#line 1396
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1400
                        ny_3 = ny_6;

#line 1400
                        nx_5 = nx_8;

#line 1400
                    }

#line 1410
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1410
                    float _S338 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1411
                        hasHistory_1 = k_3 == 0U;

#line 1411
                    }
                    else
                    {

#line 1411
                        hasHistory_1 = false;

#line 1411
                    }

#line 1411
                    bool _S339 = restirCompatible_0(ro_4, p_11, n_9, pHitT_3, _S338, objMat_3, hasHistory_1, kernelContext_45);

#line 1411
                    if(!_S339)
                    {

#line 1412
                        k_3 = k_3 + 1U;

#line 1396
                        continue;
                    }

#line 1413
                    float _S340 = min(*(kernelContext_45->restir_0+(ro_4 + 5U)), _S309);
                    if(_S340 <= 0.0f)
                    {

#line 1415
                        k_3 = k_3 + 1U;

#line 1396
                        continue;
                    }

#line 1416
                    if(crossFrame_1)
                    {

#line 1416
                        _S316 = k_3 == 0U;

#line 1416
                    }
                    else
                    {

#line 1416
                        _S316 = false;

#line 1416
                    }

#line 1416
                    if(_S316)
                    {

#line 1416
                        selX_0 = p_11;

#line 1416
                    }
                    else
                    {

#line 1416
                        selX_0 = float3(*(kernelContext_45->restir_0+(ro_4 + 8U)), *(kernelContext_45->restir_0+(ro_4 + 9U)), *(kernelContext_45->restir_0+(ro_4 + 10U)));

#line 1416
                    }
                    if(crossFrame_1)
                    {

#line 1417
                        _S317 = k_3 == 0U;

#line 1417
                    }
                    else
                    {

#line 1417
                        _S317 = false;

#line 1417
                    }

#line 1417
                    float3 qn_0;

#line 1417
                    if(_S317)
                    {

#line 1417
                        qn_0 = n_9;

#line 1417
                    }
                    else
                    {

#line 1417
                        qn_0 = float3(*(kernelContext_45->restir_0+(ro_4 + 11U)), *(kernelContext_45->restir_0+(ro_4 + 12U)), *(kernelContext_45->restir_0+(ro_4 + 13U)));

#line 1417
                    }
                    if((length(selX_0 - p_11)) < 9.9999997473787516e-05f)
                    {

#line 1418
                        q_5 = q_5 + _S340;


                        k_3 = k_3 + 1U;

#line 1396
                        continue;
                    }

#line 1423
                    thread float3 qwi_0;

#line 1423
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1424
                    thread float qcosi_0;

#line 1424
                    thread float qplsa_0;

#line 1424
                    bool _S341 = restirLight_0(_S331, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_45);

                    if(_S341)
                    {

#line 1426
                        bool _S342 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_45);

#line 1426
                        _S318 = !_S342;

#line 1426
                    }
                    else
                    {

#line 1426
                        _S318 = false;

#line 1426
                    }

#line 1425
                    if(_S318)
                    {

#line 1425
                        phat_1 = q_5 + _S340;

#line 1425
                    }
                    else
                    {

#line 1425
                        phat_1 = q_5;

#line 1425
                    }

#line 1425
                    q_5 = phat_1;

#line 1396
                    k_3 = k_3 + 1U;

#line 1396
                }

#line 1387
            }
            else
            {

#line 1387
                q_5 = mInit_0;

#line 1387
            }

#line 1432
            float wOut_0 = wsum_2 / max(q_5 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1433
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1433
            }
            else
            {

#line 1433
                hasHistory_1 = false;

#line 1433
            }

#line 1433
            if(hasHistory_1)
            {

#line 1433
                selPhat_1 = wOut_0;

#line 1433
            }
            else
            {

#line 1433
                selPhat_1 = 0.0f;

#line 1433
            }

#line 1433
            (&r_6)->W_0 = selPhat_1;

#line 1381
        }

#line 1375
    }

#line 1436
    uint co_2 = restirBase_0(pixel_8, cur_0);
    *(kernelContext_45->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_45->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_45->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_45->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S343 = kernelContext_45->restir_0+(co_2 + 4U);

#line 1441
    if((&r_6)->occ_0)
    {

#line 1441
        selPhat_1 = 0.0f;

#line 1441
    }
    else
    {

#line 1441
        selPhat_1 = (&r_6)->W_0;

#line 1441
    }

#line 1441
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


#line 1571
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_9, uint sampleIdx_1, KernelContext_0 thread* kernelContext_51)
{

#line 1571
    bool _S368;

#line 1571
    uint k_6;

#line 1571
    int chan_1;

#line 1571
    bool _S369;

#line 1571
    bool _S370;

#line 1571
    bool chooseEnv_0;

#line 1571
    bool _S371;

#line 1571
    bool _S372;

#line 1571
    bool suits_0;

#line 1571
    bool track_0;

#line 1571
    float dist_4;

#line 1571
    float vv_0;

#line 1571
    float us_0;

#line 1571
    float _S373;

#line 1571
    float _S374;

#line 1571
    float3 wi_6;

#line 1571
    float3 li_0;

#line 1571
    float _S375 = pf_0(20U, kernelContext_51);

#line 1571
    float _S376 = pf_0(21U, kernelContext_51);

#line 1571
    float _S377 = pf_0(22U, kernelContext_51);

    float3 _S378 = float3(_S375, _S376, _S377);

#line 1573
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1574
        alive_0 = kernelContext_51->params_0[int(28)] != 0U;

#line 1574
    }
    else
    {

#line 1574
        alive_0 = false;

#line 1574
    }
    uint _S379 = kernelContext_51->params_0[int(5)];
    uint emitterCount_0 = kernelContext_51->params_0[int(23)];
    bool hasEnv_0 = kernelContext_51->params_0[int(24)] > 0U;

#line 1577
    float wDist_0;

    if(hasEnv_0)
    {

#line 1579
        if(emitterCount_0 > 0U)
        {

#line 1579
            wDist_0 = 0.5f;

#line 1579
        }
        else
        {

#line 1579
            wDist_0 = 1.0f;

#line 1579
        }

#line 1579
    }
    else
    {

#line 1579
        wDist_0 = 0.0f;

#line 1579
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1581
    uint cls_4 = st_2->cls_0;

#line 1581
    float3 dir_1 = st_2->dir_0;

#line 1581
    float3 org_1 = st_2->org_0;

#line 1581
    int chan_2 = st_2->chan_0;

#line 1581
    uint once_0 = 0U;

#line 1581
    float3 thr_1 = st_2->thr_0;

#line 1588
    for(;;)
    {

#line 1588
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1588
            chan_1 = chan_2;

#line 1588
            alive_0 = true;

#line 1588
            break;
        }

#line 1588
        float wB_0;

#line 1588
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1592
                alive_0 = depth_6 == 0U;

#line 1592
            }
            else
            {

#line 1592
                alive_0 = false;

#line 1592
            }

#line 1592
            if(alive_0)
            {

#line 1592
                alive_0 = kernelContext_51->params_0[int(36)] != 0U;

#line 1592
            }
            else
            {

#line 1592
                alive_0 = false;

#line 1592
            }

#line 1592
            if(alive_0)
            {

#line 1592
                restirClear_0(pixel_9, kernelContext_51);

#line 1592
            }


            bool _S380 = depth_6 == 0U;

#line 1595
            if(_S380)
            {

#line 1595
                alive_0 = kernelContext_51->params_0[int(42)] != 0U;

#line 1595
            }
            else
            {

#line 1595
                alive_0 = false;

#line 1595
            }

#line 1595
            if(alive_0)
            {

#line 1595
                chan_1 = chan_2;

#line 1595
                alive_0 = false;


                break;
            }

#line 1598
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S378, kernelContext_51);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1607
                        alive_0 = depth_6 == 1U;

#line 1607
                    }
                    else
                    {

#line 1607
                        alive_0 = false;

#line 1607
                    }

#line 1607
                    if(alive_0)
                    {

#line 1607
                        wDist_0 = 1.0f;

#line 1607
                    }

#line 1607
                    float _S381 = envPdf_0(dir_1, kernelContext_51);

#line 1607
                    float pl_0 = wDist_0 * _S381;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1609
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1609
                    }
                    else
                    {

#line 1609
                        wDist_0 = 1.0f;

#line 1609
                    }

#line 1609
                    wB_0 = wDist_0;

#line 1605
                }
                else
                {

#line 1605
                    wB_0 = 1.0f;

#line 1605
                }

#line 1611
                if(_S380)
                {

#line 1611
                    float3 _S382 = envRadianceBilinear_0(dir_1, kernelContext_51);

#line 1611
                    envCol_0 = _S382;

#line 1611
                }
                else
                {

#line 1611
                    float3 _S383 = envRadiance_0(dir_1, kernelContext_51);

#line 1611
                    envCol_0 = _S383;

#line 1611
                }

#line 1611
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * envCol_0 * float3(wB_0) , kernelContext_51);

#line 1602
            }

#line 1602
            chan_1 = chan_2;

#line 1602
            alive_0 = false;

#line 1614
            break;
        }

#line 1614
        uint _S384 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;

#line 1617
        uint _S385 = hq_0->prim_2;
        uint tri_3 = kernelContext_51->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_51->instances_0[inst_5];
        uint i0_2 = kernelContext_51->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_51->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_51->indices_0[tri_3 + 2U] + vo_3;

#line 1622
        InstXform_0 _S386 = loadInstXform_0(inst_5 + 4U, kernelContext_51);

#line 1622
        float3 _S387 = vertexPos_0(i0_2, kernelContext_51);

#line 1622
        thread InstXform_0 _S388 = _S386;

#line 1622
        float3 _S389 = xformPoint_0(&_S388, _S387);

#line 1622
        float3 _S390 = vertexPos_0(i1_1, kernelContext_51);

#line 1622
        thread InstXform_0 _S391 = _S386;

#line 1622
        float3 _S392 = xformPoint_0(&_S391, _S390);

#line 1622
        float3 _S393 = vertexPos_0(i2_1, kernelContext_51);

#line 1622
        thread InstXform_0 _S394 = _S386;

#line 1622
        float3 _S395 = xformPoint_0(&_S394, _S393);

#line 1628
        float3 e1_1 = _S392 - _S389;
        float3 e2_1 = _S395 - _S389;
        float3 _S396 = cross(e1_1, e2_1);

#line 1630
        float3 nOut_0 = normalize(_S396);
        float3 wo_2 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1633
            envCol_0 = nOut_0;

#line 1633
        }
        else
        {

#line 1633
            envCol_0 = - nOut_0;

#line 1633
        }

#line 1633
        float _S397 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S397) ;

#line 1636
        float b1_2;

#line 1636
        float b2_2;

#line 1642
        if(hq_0->hasBary_0)
        {

            float _S398 = hq_0->bary_2.y;

#line 1645
            b1_2 = hq_0->bary_2.x;

#line 1645
            b2_2 = _S398;

#line 1642
        }
        else
        {

#line 1649
            float3 e3_0 = hit_1 - _S389;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S399 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S400 = dot(e3_0, e1_1);

#line 1654
            float _S401 = dot(e3_0, e2_1);
            float _S402 = (d11_0 * _S401 - d12_0 * _S400) / _S399;

#line 1655
            b1_2 = (d22_0 * _S400 - d12_0 * _S401) / _S399;

#line 1655
            b2_2 = _S402;

#line 1642
        }

#line 1657
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1657
        uint lobeCls_0;

#line 1657
        float3 ns_2;

#line 1657
        float3 p_15;

#line 1657
        float3 n_12;

#line 1657
        float3 albedo_2;

        if(kernelContext_51->params_0[int(81)] != 0U)
        {

#line 1659
            float _S403 = opacityAt_0(_S384, _S385, float2(b1_2, b2_2), kernelContext_51);


            if(_S403 < 1.0f)
            {

#line 1662
                float _S404 = Rng_next_0(&rng_6);

#line 1662
                _S368 = _S404 >= _S403;

#line 1662
            }
            else
            {

#line 1662
                _S368 = false;

#line 1662
            }

#line 1662
            if(_S368)
            {
                uint miPass_0 = kernelContext_51->instances_0[inst_5 + 2U] * 36U;
                float volDens_0 = kernelContext_51->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1666
                    alive_0 = volDens_0 > 0.0f;

#line 1666
                }
                else
                {

#line 1666
                    alive_0 = false;

#line 1666
                }

#line 1666
                if(alive_0)
                {

#line 1666
                    alive_0 = outside_1;

#line 1666
                }
                else
                {

#line 1666
                    alive_0 = false;

#line 1666
                }

#line 1666
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_51->materials_0[miPass_0 + 28U], kernelContext_51->materials_0[miPass_0 + 29U], kernelContext_51->materials_0[miPass_0 + 30U]);
                    float3 _S405 = float3(1.0f) ;

#line 1669
                    float3 sigmaA_0 = ((_S405 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S406 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1670
                    k_6 = 0U;

#line 1670
                    ns_2 = _S406;

#line 1670
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1673
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1673
                            alive_0 = false;

#line 1673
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

#line 1682
                            bool _S407 = ((&wq_0)->next());

#line 1682
                            if(_S407)
                            {
                            }
                            else
                            {

#line 1682
                                break;
                            }

#line 1682
                        }
                        uint _S408 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1683
                        if(_S408 != 1U)
                        {

#line 1683
                            alive_0 = false;
                            break;
                        }

#line 1685
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S409 = ((&wq_0)->get_committed_instance_id());

#line 1687
                        uint _S410 = ((&wq_0)->get_committed_primitive_id());

#line 1687
                        float2 _S411 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1687
                        float _S412 = opacityAt_0(_S409, _S410, _S411, kernelContext_51);
                        if(_S412 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1691
                            ns_2 = wOrg_0;

#line 1691
                            wDist_0 = wDist_1;

#line 1673
                            continue;
                        }

#line 1673
                        alive_0 = true;

#line 1673
                        wDist_0 = wDist_1;

#line 1694
                        break;
                    }
                    if(alive_0)
                    {

#line 1696
                        p_15 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1696
                    }
                    else
                    {

#line 1696
                        p_15 = float3(0.0f) ;

#line 1696
                    }
                    if(hasEnv_0)
                    {

#line 1697
                        float3 _S413 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_51);

#line 1697
                        n_12 = _S413;

#line 1697
                    }
                    else
                    {

#line 1697
                        n_12 = _S378;

#line 1697
                    }

                    float3 _S414 = float3(0.0f) ;

#line 1699
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1700
                        if(lobeCls_0 < _S379)
                        {
                        }
                        else
                        {

#line 1700
                            albedo_2 = _S414;

#line 1700
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_51->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_51->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 7U])))));
                            float _S415 = sWi_0.y;

#line 1706
                            if(_S415 > 0.0f)
                            {

#line 1706
                                bool _S416 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_51);

#line 1706
                                _S368 = !_S416;

#line 1706
                            }
                            else
                            {

#line 1706
                                _S368 = false;

#line 1706
                            }

#line 1706
                            if(_S368)
                            {

#line 1706
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_51->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_51->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S415)) , _S414, float3(0.2800000011920929f) );

#line 1706
                            }
                            else
                            {

#line 1706
                                albedo_2 = _S414;

#line 1706
                            }

#line 1711
                            break;
                        }

#line 1700
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1700
                    }

#line 1700
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S405 - p_15) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2)), kernelContext_51);

#line 1716
                    if(!alive_0)
                    {

#line 1716
                        chan_1 = chan_2;

#line 1716
                        alive_0 = false;


                        break;
                    }

#line 1719
                    thr_1 = thr_1 * p_15;

#line 1666
                }

#line 1666
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1666
                chan_1 = chan_2;

#line 1666
                alive_0 = true;

#line 1724
                break;
            }

#line 1659
        }

#line 1727
        float3 _S417 = offsetRayT_0(hit_1, envCol_0, _S397);
        bool _S418 = depth_6 == 1U;

#line 1728
        if(_S418)
        {

#line 1728
            _S368 = st_2->gi_0;

#line 1728
        }
        else
        {

#line 1728
            _S368 = false;

#line 1728
        }

#line 1728
        if(_S368)
        {

            uint _S419 = restirBase_0(pixel_9, kernelContext_51->params_0[int(6)] & 1U);

#line 1731
            k_6 = 0U;
            for(;;)
            {

#line 1732
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1732
                    break;
                }
                *(kernelContext_51->restir_0+(_S419 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_51->restir_0+(_S419 + 19U + k_6)) = envCol_0[k_6];

#line 1732
                k_6 = k_6 + 1U;

#line 1732
            }

#line 1737
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((1U)));

#line 1728
        }

#line 1728
        float3 _S420 = vertexNormal_0(i0_2, kernelContext_51);

#line 1728
        float3 _S421 = vertexNormal_0(i1_1, kernelContext_51);

#line 1728
        float3 _S422 = vertexNormal_0(i2_1, kernelContext_51);

#line 1728
        float3 _S423 = float3(b0_1) ;

#line 1745
        float3 nsObj_1 = _S423 * _S420 + float3(b1_2)  * _S421 + float3(b2_2)  * _S422;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1747
            thread InstXform_0 _S424 = _S386;

#line 1747
            NormalXform_0 _S425 = makeNormalXform_0(&_S424);

#line 1747
            thread NormalXform_0 _S426 = _S425;

#line 1747
            float3 _S427 = xformNormal_0(&_S426, _S420);

#line 1747
            thread NormalXform_0 _S428 = _S425;

#line 1747
            float3 _S429 = xformNormal_0(&_S428, _S421);

#line 1747
            thread NormalXform_0 _S430 = _S425;

#line 1747
            float3 _S431 = xformNormal_0(&_S430, _S422);

#line 1753
            float3 ns_3 = normalize(_S423 * _S427 + float3(b1_2)  * _S429 + float3(b2_2)  * _S431);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1754
                ns_2 = - ns_3;

#line 1754
            }
            else
            {

#line 1754
                ns_2 = ns_3;

#line 1754
            }

#line 1754
            p_15 = offsetRayT_0(shadingPointOffset_0(hit_1, _S389, _S392, _S395, _S427, _S429, _S431, b1_2, b2_2, envCol_0), envCol_0, _S397);

#line 1747
        }
        else
        {

#line 1747
            ns_2 = nOut_0;

#line 1747
            p_15 = _S417;

#line 1747
        }

#line 1759
        if(outside_1)
        {

#line 1759
            n_12 = ns_2;

#line 1759
        }
        else
        {

#line 1759
            n_12 = - ns_2;

#line 1759
        }


        uint _S432 = inst_5 + 2U;

#line 1762
        uint mi_2 = kernelContext_51->instances_0[_S432] * 36U;
        float3 albedo_3 = float3(kernelContext_51->materials_0[mi_2], kernelContext_51->materials_0[mi_2 + 1U], kernelContext_51->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_51->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_51->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_51->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_51->materials_0[mi_2 + 13U]);
        float aniso_0 = clamp(kernelContext_51->materials_0[mi_2 + 32U], 0.0f, 1.0f);
        float anisoRot_0 = kernelContext_51->materials_0[mi_2 + 33U];
        uint texAniso_0 = uint(kernelContext_51->materials_0[mi_2 + 34U]);
        float2 _S433 = float2(1.0f) ;
        float3 _S434 = float3(1.0f) ;
        float3 _S435 = float3(1.0f, 0.5f, 1.0f);
        float3 _S436 = float3(0.0f) ;

#line 1775
        bool _S437;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0) > 0U)
        {

#line 1777
            _S437 = true;

#line 1777
        }
        else
        {

#line 1777
            _S437 = aniso_0 > 9.9999997473787516e-05f;

#line 1777
        }

#line 1777
        bool _S438;

#line 1777
        bool _S439;

#line 1777
        bool hasUvTg_0;

#line 1777
        float3 texEmission_0;

#line 1777
        float3 anisoTexVal_0;

#line 1777
        float3 n_13;

#line 1777
        float3 uvTg_0;

#line 1777
        float2 texRM_0;

#line 1777
        if(_S437)
        {
            uint _S440 = 2U * i0_2;

#line 1779
            float2 uv0_2 = float2(kernelContext_51->uvs_0[_S440], kernelContext_51->uvs_0[_S440 + 1U]);
            uint _S441 = 2U * i1_1;
            uint _S442 = 2U * i2_1;
            float2 _S443 = float2(kernelContext_51->uvs_0[_S441], kernelContext_51->uvs_0[_S441 + 1U]) - uv0_2;

#line 1782
            float2 _S444 = float2(kernelContext_51->uvs_0[_S442], kernelContext_51->uvs_0[_S442 + 1U]) - uv0_2;

#line 1782
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S443 + float2(b2_2)  * _S444;


            float _S445 = _S443.x;

#line 1785
            float _S446 = _S444.y;

#line 1785
            float _S447 = _S445 * _S446;

#line 1785
            float _S448 = _S443.y;

#line 1785
            float _S449 = _S444.x;

#line 1785
            float uvPerWorld_0 = sqrt(abs(_S447 - _S448 * _S449) / max(length(_S396), 9.99999968265522539e-21f));
            float _S450 = st_2->pathLen_0;

#line 1786
            float _S451 = pf_0(27U, kernelContext_51);

#line 1786
            float footprint_1 = _S450 * _S451 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1787
                float3 _S452 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1787
                albedo_2 = albedo_3 * _S452;

#line 1787
            }
            else
            {

#line 1787
                albedo_2 = albedo_3;

#line 1787
            }

            if(texMR_0 > 0U)
            {

#line 1789
                float3 _S453 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1789
                texRM_0 = _S453.yz;

#line 1789
            }
            else
            {

#line 1789
                texRM_0 = _S433;

#line 1789
            }

            if(texEm_0 > 0U)
            {

#line 1791
                float3 _S454 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1791
                texEmission_0 = _S454;

#line 1791
            }
            else
            {

#line 1791
                texEmission_0 = _S434;

#line 1791
            }

            if(texAniso_0 > 0U)
            {

#line 1793
                float3 _S455 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1793
                anisoTexVal_0 = _S455;

#line 1793
            }
            else
            {

#line 1793
                anisoTexVal_0 = _S435;

#line 1793
            }

            bool _S456 = texNm_1 > 0U;

#line 1795
            if(_S456)
            {

#line 1795
                _S438 = true;

#line 1795
            }
            else
            {

#line 1795
                _S438 = aniso_0 > 9.9999997473787516e-05f;

#line 1795
            }

#line 1795
            if(_S438)
            {

                float det_1 = _S447 - _S449 * _S448;

#line 1798
                float3 _S457 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S446)  - e2_1 * float3(_S448) ) / _S457;
                float3 dPdv_1 = (e2_1 * float3(_S445)  - e1_1 * float3(_S449) ) / _S457;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1802
                    _S439 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1802
                }
                else
                {

#line 1802
                    _S439 = false;

#line 1802
                }

#line 1802
                if(_S439)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S456)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1810
                            n_13 = - bt_2;

#line 1810
                        }
                        else
                        {

#line 1810
                            n_13 = bt_2;

#line 1810
                        }

#line 1810
                        float3 _S458 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_51);

                        float3 nt_1 = _S458 * float3(2.0f)  - float3(1.0f) ;
                        uint _S459 = mi_2 + 14U;

#line 1813
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_51->materials_0[_S459]))  * tg_3 + float3((nt_1.y * kernelContext_51->materials_0[_S459]))  * n_13 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1814
                            uvTg_0 = ns_4;

#line 1814
                        }
                        else
                        {

#line 1814
                            uvTg_0 = - ns_4;

#line 1814
                        }

#line 1814
                        n_13 = uvTg_0;

#line 1807
                    }
                    else
                    {

#line 1807
                        n_13 = n_12;

#line 1807
                    }

#line 1807
                    hasUvTg_0 = true;

#line 1807
                    uvTg_0 = tg_3;

#line 1802
                }
                else
                {

#line 1802
                    n_13 = n_12;

#line 1802
                    hasUvTg_0 = false;

#line 1802
                    uvTg_0 = _S436;

#line 1802
                }

#line 1795
            }
            else
            {

#line 1795
                n_13 = n_12;

#line 1795
                hasUvTg_0 = false;

#line 1795
                uvTg_0 = _S436;

#line 1795
            }

#line 1777
        }
        else
        {

#line 1777
            n_13 = n_12;

#line 1777
            texEmission_0 = _S434;

#line 1777
            texRM_0 = _S433;

#line 1777
            hasUvTg_0 = false;

#line 1777
            uvTg_0 = _S436;

#line 1777
            anisoTexVal_0 = _S435;

#line 1777
            albedo_2 = albedo_3;

#line 1777
        }

#line 1821
        float woN_0 = dot(n_13, wo_2);

#line 1821
        float3 n_14;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1822
            n_14 = normalize(n_13 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1822
        }
        else
        {

#line 1822
            n_14 = n_13;

#line 1822
        }


        float3 _S460 = float3(kernelContext_51->materials_0[mi_2 + 3U], kernelContext_51->materials_0[mi_2 + 4U], kernelContext_51->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1827
            uint _S461 = emitMask_0(_S384, kernelContext_51);

#line 1827
            uint _S462 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_51);

#line 1827
            _S438 = (_S461 & _S462) == 0U;

#line 1827
        }
        else
        {

#line 1827
            _S438 = false;

#line 1827
        }

#line 1827
        float3 le_1;

#line 1827
        if(_S438)
        {

#line 1827
            le_1 = _S436;

#line 1827
        }
        else
        {

#line 1827
            le_1 = _S460;

#line 1827
        }

#line 1827
        float3 _S463 = float3(0.0f) ;

#line 1827
        bool _S464;

        if(any(le_1 > _S463))
        {

            uint eb_0 = kernelContext_51->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1833
                _S439 = eb_0 != 0U;

#line 1833
            }
            else
            {

#line 1833
                _S439 = false;

#line 1833
            }

#line 1833
            if(_S439)
            {
                uint e_2 = (eb_0 - 1U + _S385) * 16U;
                float _S465 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1837
                    _S464 = _S418;

#line 1837
                }
                else
                {

#line 1837
                    _S464 = false;

#line 1837
                }

#line 1837
                if(_S464)
                {

#line 1837
                    wB_0 = 1.0f;

#line 1837
                }
                else
                {

#line 1837
                    wB_0 = 1.0f - wDist_0;

#line 1837
                }

#line 1837
                float pl_1 = wB_0 * kernelContext_51->emitters_0[e_2 + 13U] * _S397 * _S397 / (kernelContext_51->emitters_0[e_2 + 12U] * _S465);

#line 1837
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1833
            }
            else
            {

#line 1833
                wB_0 = 1.0f;

#line 1833
            }

#line 1840
            float3 _S466 = thr_1 * le_1 * float3(wB_0) ;

#line 1840
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S466, kernelContext_51);
            if(_S418)
            {

#line 1841
                _S464 = st_2->gi_0;

#line 1841
            }
            else
            {

#line 1841
                _S464 = false;

#line 1841
            }

#line 1841
            if(_S464)
            {


                uint _S467 = restirScratch_0(pixel_9) + 18U;

#line 1845
                k_6 = 0U;
                for(;;)
                {

#line 1846
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1846
                        break;
                    }

#line 1847
                    float device* _S468 = kernelContext_51->restir_0+(_S467 + k_6);

#line 1847
                    *_S468 = *_S468 + _S466[k_6];

#line 1846
                    k_6 = k_6 + 1U;

#line 1846
                }

#line 1841
            }

#line 1829
        }

#line 1850
        float metallic_1 = kernelContext_51->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_51->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_51->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_51->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_51->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1855
            _S439 = transmission_2 > 0.0f;

#line 1855
        }
        else
        {

#line 1855
            _S439 = false;

#line 1855
        }

#line 1855
        float eta_2;

#line 1855
        float sss_0;

#line 1855
        float3 thr_2;

#line 1855
        if(_S439)
        {


            if(chan_2 < int(0))
            {
                float _S469 = Rng_next_0(&rng_6);

#line 1861
                int _S470 = min(int(_S469 * 3.0f), int(2));
                if(_S470 == int(0))
                {

#line 1862
                    wB_0 = 1.0f;

#line 1862
                }
                else
                {

#line 1862
                    wB_0 = 0.0f;

#line 1862
                }

#line 1862
                if(_S470 == int(1))
                {

#line 1862
                    eta_2 = 1.0f;

#line 1862
                }
                else
                {

#line 1862
                    eta_2 = 0.0f;

#line 1862
                }

#line 1862
                if(_S470 == int(2))
                {

#line 1862
                    sss_0 = 1.0f;

#line 1862
                }
                else
                {

#line 1862
                    sss_0 = 0.0f;

#line 1862
                }

#line 1862
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1862
                chan_1 = _S470;

#line 1862
                thr_2 = thr_3;

#line 1859
            }
            else
            {

#line 1859
                chan_1 = chan_2;

#line 1859
                thr_2 = thr_1;

#line 1859
            }

#line 1859
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1855
        }
        else
        {

#line 1855
            wB_0 = ior_2;

#line 1855
            chan_1 = chan_2;

#line 1855
            thr_2 = thr_1;

#line 1855
        }

#line 1868
        if(_S418)
        {

#line 1868
            _S464 = st_2->gi_0;

#line 1868
        }
        else
        {

#line 1868
            _S464 = false;

#line 1868
        }

#line 1868
        bool _S471;

#line 1868
        if(_S464)
        {

#line 1868
            _S471 = transmission_2 > 0.0f;

#line 1868
        }
        else
        {

#line 1868
            _S471 = false;

#line 1868
        }

#line 1868
        if(_S471)
        {

#line 1869
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((0U)));

#line 1868
        }

        float _S472 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1871
            eta_2 = wB_0;

#line 1871
        }
        else
        {

#line 1871
            eta_2 = 1.0f / wB_0;

#line 1871
        }

        if(sssCompiled_0)
        {

#line 1873
            sss_0 = kernelContext_51->materials_0[mi_2 + 24U];

#line 1873
        }
        else
        {

#line 1873
            sss_0 = 0.0f;

#line 1873
        }

#line 1873
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1874
            sssRad_1 = float3(kernelContext_51->materials_0[mi_2 + 25U], kernelContext_51->materials_0[mi_2 + 26U], kernelContext_51->materials_0[mi_2 + 27U]);

#line 1874
        }
        else
        {

#line 1874
            sssRad_1 = _S436;

#line 1874
        }
        float _S473 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1875
        bool _S474;
        if(sssCompiled_0)
        {

#line 1876
            _S474 = outside_1;

#line 1876
        }
        else
        {

#line 1876
            _S474 = false;

#line 1876
        }

#line 1876
        bool _S475;

#line 1876
        if(_S474)
        {

#line 1876
            _S475 = sss_0 > 0.0010000000474974513f;

#line 1876
        }
        else
        {

#line 1876
            _S475 = false;

#line 1876
        }

#line 1876
        bool _S476;

#line 1876
        if(_S475)
        {

#line 1876
            _S476 = _S473 > 9.9999997473787516e-06f;

#line 1876
        }
        else
        {

#line 1876
            _S476 = false;

#line 1876
        }

#line 1876
        bool _S477;

#line 1876
        if(_S476)
        {

#line 1876
            _S477 = metallic_1 < 0.99900001287460327f;

#line 1876
        }
        else
        {

#line 1876
            _S477 = false;

#line 1876
        }

#line 1876
        bool useRwSss_0;

#line 1876
        if(_S477)
        {

#line 1876
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1876
        }
        else
        {

#line 1876
            useRwSss_0 = false;

#line 1876
        }

#line 1876
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1877
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1877
        }
        else
        {

#line 1877
            sssEff_0 = 0.0f;

#line 1877
        }

        thread float3 T_2;

#line 1879
        thread float3 B_2;

#line 1879
        float alphaX_1;

#line 1879
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_14 * float3(dot(n_14, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S478 = normalize(tg_4);

#line 1889
                    T_2 = _S478;
                    B_2 = cross(n_14, _S478);

#line 1887
                }
                else
                {

#line 1894
                    basis_0(n_14, &T_2, &B_2);

#line 1887
                }

#line 1884
            }
            else
            {

#line 1899
                basis_0(n_14, &T_2, &B_2);

#line 1884
            }

#line 1901
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S479 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S480 = mapDir_1.x;

#line 1911
                    float _S481 = mapDir_1.y;

#line 1911
                    qLobe_0 = float2(cs_1 * _S480 - sn_0 * _S481, sn_0 * _S480 + cs_1 * _S481);

#line 1908
                }
                else
                {

#line 1908
                    qLobe_0 = _S479;

#line 1908
                }

#line 1908
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 1904
            }
            else
            {

#line 1904
                qLobe_0 = _S479;

#line 1904
                alphaX_1 = aniso_0;

#line 1904
            }

#line 1915
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_14, tRot_0);

#line 1917
            alphaX_1 = max(mix(_S472, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1882
        }
        else
        {

#line 1923
            basis_0(n_14, &T_2, &B_2);

#line 1923
            alphaX_1 = _S472;

#line 1882
        }

#line 1925
        float _S482 = max(dot(wo_2, n_14), 9.9999997473787516e-05f);

#line 1925
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S482);
        float fSel_1 = fresnelDielectric_0(_S482, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S472;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S472;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S472 * _S472));

#line 1937
        bool _S483;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1938
            _S483 = transmission_2 < 1.0f;

#line 1938
        }
        else
        {

#line 1938
            _S483 = false;

#line 1938
        }

#line 1938
        float _S484;
        if(_S483)
        {

#line 1939
            float _S485 = ggxAlbedo_0(_S482, alphaEff_0, kernelContext_51);

#line 1939
            _S484 = fSel_1 * _S485;

#line 1939
        }
        else
        {

#line 1939
            _S484 = fSel_1;

#line 1939
        }

#line 1938
        (&surf_3)->fSelEval_0 = _S484;

#line 1943
        (&surf_3)->tComp_0 = 1.0f;

#line 1943
        bool _S486;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1944
            _S486 = transmission_2 > 0.0f;

#line 1944
        }
        else
        {

#line 1944
            _S486 = false;

#line 1944
        }

#line 1944
        bool _S487;

#line 1944
        if(_S486)
        {

#line 1944
            _S487 = rough_1 > 0.0f;

#line 1944
        }
        else
        {

#line 1944
            _S487 = false;

#line 1944
        }

#line 1944
        if(_S487)
        {

#line 1944
            float _S488 = dielectricAlbedo_0(_S482, rough_1, wB_0, outside_1, kernelContext_51);
            (&surf_3)->tComp_0 = 1.0f / max(_S488, 0.10000000149011612f);

#line 1944
        }

#line 1944
        float _S489;


        if(outside_1)
        {

#line 1947
            _S489 = kernelContext_51->materials_0[mi_2 + 15U];

#line 1947
        }
        else
        {

#line 1947
            _S489 = 0.0f;

#line 1947
        }

#line 1947
        (&surf_3)->coat_0 = _S489;
        uint _S490 = mi_2 + 16U;

#line 1948
        (&surf_3)->coatAlpha_0 = max(kernelContext_51->materials_0[_S490] * kernelContext_51->materials_0[_S490], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S482, 1.5f);
        (&surf_3)->coatP_0 = _S489 * coatF_0;

#line 1950
        bool _S491;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1951
            _S491 = ((&surf_3)->coat_0) > 0.0f;

#line 1951
        }
        else
        {

#line 1951
            _S491 = false;

#line 1951
        }

#line 1951
        float _S492;
        if(_S491)
        {

#line 1952
            float _S493 = ggxAlbedo_0(_S482, (&surf_3)->coatAlpha_0, kernelContext_51);

#line 1952
            _S492 = (&surf_3)->coatP_0 * _S493;

#line 1952
        }
        else
        {

#line 1952
            _S492 = (&surf_3)->coatP_0;

#line 1952
        }

#line 1951
        (&surf_3)->coatAtten_0 = _S492;

#line 1951
        float3 _S494;


        if(outside_1)
        {

#line 1954
            _S494 = float3(kernelContext_51->materials_0[mi_2 + 18U], kernelContext_51->materials_0[mi_2 + 19U], kernelContext_51->materials_0[mi_2 + 20U]);

#line 1954
        }
        else
        {

#line 1954
            _S494 = _S436;

#line 1954
        }

#line 1954
        (&surf_3)->sheenColor_0 = _S494;
        float _S495 = max(_S494.x, max(_S494.y, _S494.z));
        float _S496 = max(kernelContext_51->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S496 * _S496;

#line 1957
        float _S497;
        if(_S495 > 0.0f)
        {

#line 1958
            float _S498 = sheenAlbedo_0(_S482, _S496, kernelContext_51);

#line 1958
            _S497 = _S495 * _S498;

#line 1958
        }
        else
        {

#line 1958
            _S497 = 0.0f;

#line 1958
        }

#line 1958
        (&surf_3)->sheenP_0 = _S497;

#line 1958
        bool _S499;

#line 1965
        if(sssCompiled_0)
        {

#line 1965
            _S499 = sssEff_0 > 0.0f;

#line 1965
        }
        else
        {

#line 1965
            _S499 = false;

#line 1965
        }

#line 1965
        float metallic_2;

#line 1965
        float transmission_3;

#line 1965
        float diffSurfaceShare_0;

#line 1965
        float neeSurfaceScale_0;

#line 1965
        float fSel_2;

#line 1965
        float pSssBranch_0;

#line 1965
        float3 p_16;

#line 1965
        float3 n_15;

#line 1965
        float3 woL_8;

#line 1965
        float3 ng_2;

#line 1965
        float3 hit_2;

#line 1965
        float3 thr_4;

#line 1965
        float3 albedo_4;

#line 1965
        if(_S499)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S500 = Rng_next_0(&rng_6);

#line 1969
            if(_S500 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1971
                thread float3 ngExit_1;

#line 1971
                thread float3 nExit_1;

#line 1971
                thread float3 rwThr_1;

#line 1971
                bool _S501 = randomWalkSss_0(_S384, hit_1, envCol_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_51);
                if(!_S501)
                {

#line 1972
                    alive_0 = false;

#line 1972
                    thr_1 = thr_2;
                    break;
                }


                float3 _S502 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S503 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1985
                (&surf_3)->albedo_1 = _S434;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S436;

#line 1994
                metallic_2 = 0.0f;

#line 1994
                transmission_3 = 0.0f;

#line 1994
                p_16 = _S502;

#line 1994
                n_15 = nExit_1;

#line 1994
                woL_8 = _S503;

#line 1994
                diffSurfaceShare_0 = 1.0f;

#line 1994
                neeSurfaceScale_0 = 1.0f;

#line 1994
                ng_2 = ngExit_1;

#line 1994
                hit_2 = pExit_1;

#line 1994
                fSel_2 = 0.0f;

#line 1994
                pSssBranch_0 = 0.0f;

#line 1994
                thr_4 = thr_5;

#line 1994
                albedo_4 = _S434;

#line 1969
            }
            else
            {

#line 1999
                float _S504 = 1.0f - sssEff_0;
                float _S505 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2000
                metallic_2 = metallic_1;

#line 2000
                transmission_3 = transmission_2;

#line 2000
                p_16 = p_15;

#line 2000
                n_15 = n_14;

#line 2000
                woL_8 = woL_7;

#line 2000
                diffSurfaceShare_0 = _S504;

#line 2000
                neeSurfaceScale_0 = _S505;

#line 2000
                ng_2 = envCol_0;

#line 2000
                hit_2 = hit_1;

#line 2000
                fSel_2 = fSel_1;

#line 2000
                pSssBranch_0 = pSssBranch_1;

#line 2000
                thr_4 = thr_2;

#line 2000
                albedo_4 = albedo_2;

#line 1969
            }

#line 1965
        }
        else
        {

#line 1965
            metallic_2 = metallic_1;

#line 1965
            transmission_3 = transmission_2;

#line 1965
            p_16 = p_15;

#line 1965
            n_15 = n_14;

#line 1965
            woL_8 = woL_7;

#line 1965
            diffSurfaceShare_0 = 1.0f;

#line 1965
            neeSurfaceScale_0 = 1.0f;

#line 1965
            ng_2 = envCol_0;

#line 1965
            hit_2 = hit_1;

#line 1965
            fSel_2 = fSel_1;

#line 1965
            pSssBranch_0 = 0.0f;

#line 1965
            thr_4 = thr_2;

#line 1965
            albedo_4 = albedo_2;

#line 1965
        }

#line 1965
        bool _S506;

#line 2006
        if(nrcCompiled_0)
        {

#line 2006
            _S506 = kernelContext_51->params_0[int(44)] != 0U;

#line 2006
        }
        else
        {

#line 2006
            _S506 = false;

#line 2006
        }

#line 2006
        bool _S507;

#line 2006
        if(_S506)
        {

#line 2006
            _S507 = _S418;

#line 2006
        }
        else
        {

#line 2006
            _S507 = false;

#line 2006
        }

#line 2006
        bool _S508;

#line 2006
        if(_S507)
        {

#line 2006
            _S508 = cls_4 == 0U;

#line 2006
        }
        else
        {

#line 2006
            _S508 = false;

#line 2006
        }

#line 2006
        bool _S509;

#line 2006
        if(_S508)
        {

#line 2006
            _S509 = !st_2->gi_0;

#line 2006
        }
        else
        {

#line 2006
            _S509 = false;

#line 2006
        }

#line 2006
        bool _S510;

#line 2006
        if(_S509)
        {

#line 2006
            bool _S511 = nrcFallback_0(pixel_9, kernelContext_51);

#line 2006
            _S510 = !_S511;

#line 2006
        }
        else
        {

#line 2006
            _S510 = false;

#line 2006
        }

#line 2006
        bool _S512;
        if(_S510)
        {

#line 2007
            _S512 = metallic_2 == 0.0f;

#line 2007
        }
        else
        {

#line 2007
            _S512 = false;

#line 2007
        }

#line 2007
        bool _S513;

#line 2007
        if(_S512)
        {

#line 2007
            _S513 = transmission_3 == 0.0f;

#line 2007
        }
        else
        {

#line 2007
            _S513 = false;

#line 2007
        }

#line 2007
        bool _S514;

#line 2007
        if(_S513)
        {

#line 2007
            _S514 = ((&surf_3)->coat_0) == 0.0f;

#line 2007
        }
        else
        {

#line 2007
            _S514 = false;

#line 2007
        }

#line 2007
        bool _S515;

#line 2007
        if(_S514)
        {

#line 2007
            _S515 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2007
        }
        else
        {

#line 2007
            _S515 = false;

#line 2007
        }

#line 2007
        bool nrcCut_0;

#line 2007
        if(_S515)
        {

#line 2007
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2007
        }
        else
        {

#line 2007
            nrcCut_0 = false;

#line 2007
        }

#line 2007
        k_6 = 0U;



        for(;;)
        {

#line 2011
            if(k_6 < _S379)
            {
            }
            else
            {

#line 2011
                break;
            }
            uint o_6 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_51->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_51->lights_0[o_6 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_51->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 7U]))));

            bool virt_0 = kernelContext_51->lights_0[o_6] == 3U;
            if(virt_0)
            {

#line 2018
                if(alive_0)
                {

#line 2018
                    _S369 = depth_6 == 0U;

#line 2018
                }
                else
                {

#line 2018
                    _S369 = false;

#line 2018
                }

#line 2018
                _S369 = !_S369;

#line 2018
            }
            else
            {

#line 2018
                _S369 = false;

#line 2018
            }

#line 2018
            if(_S369)
            {

#line 2019
                k_6 = k_6 + 1U;

#line 2011
                continue;
            }

#line 2021
            uint _S516 = kernelContext_51->lights_0[o_6 + 14U];

#line 2021
            uint _S517 = recvMask_0(_S384, kernelContext_51);

#line 2021
            if((_S516 & _S517) == 0U)
            {

#line 2022
                k_6 = k_6 + 1U;

#line 2011
                continue;
            }

#line 2026
            if(kernelContext_51->lights_0[o_6] == 1U)
            {

#line 2026
                _S370 = true;

#line 2026
            }
            else
            {

#line 2026
                _S370 = virt_0;

#line 2026
            }

#line 2026
            if(_S370)
            {

#line 2026
                wi_6 = - normalize(vec_0);

#line 2026
                dist_4 = 1.00000001504746622e+30f;

#line 2026
                li_0 = col_0;

#line 2026
            }
            else
            {

#line 2034
                float3 toL_1 = vec_0 - p_16;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S518 = o_6 + 15U;

#line 2039
                if(kernelContext_51->lights_0[_S518] != 0U)
                {

#line 2039
                    float _S519 = iesFactor_0(kernelContext_51->lights_0[_S518] - 1U, - wi_7, kernelContext_51);

#line 2039
                    wi_6 = li_1 * float3(_S519) ;

#line 2039
                }
                else
                {

#line 2039
                    wi_6 = li_1;

#line 2039
                }

                if(kernelContext_51->lights_0[o_6] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_51->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 10U])))), - wi_7) * (as_type<float>((kernelContext_51->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_51->lights_0[o_6 + 12U]))));

#line 2044
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 2041
                }
                else
                {

#line 2041
                    li_0 = wi_6;

#line 2041
                }

#line 2041
                wi_6 = wi_7;

#line 2041
                dist_4 = dist_5;

#line 2026
            }

#line 2048
            float c_12 = dot(n_15, wi_6);
            if(c_12 > 0.0f)
            {

#line 2049
                bool _S520 = occluded_0(p_16, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_51);


                if(alive_0)
                {

#line 2052
                    track_0 = depth_6 == 0U;

#line 2052
                }
                else
                {

#line 2052
                    track_0 = false;

#line 2052
                }
                bool _S521 = !_S520;

#line 2053
                if(_S521)
                {

#line 2053
                    chooseEnv_0 = true;

#line 2053
                }
                else
                {

#line 2053
                    chooseEnv_0 = track_0;

#line 2053
                }

#line 2053
                if(chooseEnv_0)
                {
                    float3 _S522 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2055
                    thread Surface_0 _S523 = surf_3;

#line 2055
                    Lobes_0 _S524 = evalLobes_0(&_S523, woL_8, _S522, kernelContext_51);

#line 2055
                    thread Lobes_0 l_4 = _S524;
                    float3 _S525 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2056
                    (&l_4)->diffuse_0 = _S525;
                    float3 cd_1 = thr_4 * _S525 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S521)
                    {

#line 2059
                        _S371 = !virt_0;

#line 2059
                    }
                    else
                    {

#line 2059
                        _S371 = false;

#line 2059
                    }

#line 2059
                    if(_S371)
                    {

#line 2059
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_51);

#line 2059
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2063
                            vv_0 = 0.0f;

#line 2063
                        }
                        else
                        {

#line 2063
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2063
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S520)
                        {

#line 2065
                            us_0 = 0.0f;

#line 2065
                        }
                        else
                        {

#line 2065
                            us_0 = vv_0;

#line 2065
                        }

#line 2065
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S526 = kernelContext_51->lights_0[o_6 + 13U];

#line 2066
                        float3 _S527 = float3(c_12) ;

#line 2066
                        float3 _S528 = cd_1 / _S527;

#line 2066
                        float3 _S529 = cs_2 / _S527;

#line 2066
                        if(_S520)
                        {

#line 2066
                            _S373 = 0.0f;

#line 2066
                        }
                        else
                        {

#line 2066
                            _S373 = 1.0f;

#line 2066
                        }

#line 2066
                        if(_S520)
                        {

#line 2066
                            _S374 = 0.0f;

#line 2066
                        }
                        else
                        {

#line 2066
                            _S374 = c_12;

#line 2066
                        }

#line 2066
                        addSlot_0(pixel_9, _S526, _S528, _S529, wi_6, _S373, _S374, kernelContext_51);

#line 2061
                    }

#line 2053
                }

#line 2049
            }
            else
            {

#line 2070
                if(!virt_0)
                {

#line 2070
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2070
                }
                else
                {

#line 2070
                    chooseEnv_0 = false;

#line 2070
                }

#line 2070
                if(chooseEnv_0)
                {

#line 2070
                    _S371 = metallic_2 < 1.0f;

#line 2070
                }
                else
                {

#line 2070
                    _S371 = false;

#line 2070
                }

#line 2070
                if(_S371)
                {

#line 2070
                    _S372 = _S472 >= 0.0020000000949949026f;

#line 2070
                }
                else
                {

#line 2070
                    _S372 = false;

#line 2070
                }

#line 2070
                if(_S372)
                {

#line 2070
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2070
                }
                else
                {

#line 2070
                    suits_0 = false;

#line 2070
                }

#line 2070
                if(suits_0)
                {

#line 2070
                    bool _S530 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S397), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_51);


                    if(!_S530)
                    {
                        float3 _S531 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2075
                        thread Surface_0 _S532 = surf_3;

#line 2075
                        float3 _S533 = evalTransmissive_0(&_S532, woL_8, _S531);
                        float3 ct_0 = thr_4 * _S533 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S463))
                        {

#line 2078
                            if(depth_6 == 0U)
                            {

#line 2078
                                lobeCls_0 = 2U;

#line 2078
                            }
                            else
                            {

#line 2078
                                lobeCls_0 = cls_4;

#line 2078
                            }

#line 2078
                            Parts_add_0(&st_2->parts_0, depth_6, lobeCls_0, ct_0, kernelContext_51);

#line 2077
                        }

#line 2073
                    }

#line 2070
                }

#line 2049
            }

#line 2011
            k_6 = k_6 + 1U;

#line 2011
        }

#line 2086
        uint _S534 = _S384 + 1U;

#line 2086
        uint objMat_4 = packObjMat_0(_S534, kernelContext_51->instances_0[_S432] + 1U);

#line 2086
        float _S535 = pf_0(11U, kernelContext_51);

#line 2086
        float _S536 = pf_0(15U, kernelContext_51);

#line 2086
        float _S537 = pf_0(19U, kernelContext_51);
        float3 camOrg_0 = float3(_S535, _S536, _S537);

#line 2087
        float _S538 = pf_0(10U, kernelContext_51);

#line 2087
        float _S539 = pf_0(14U, kernelContext_51);

#line 2087
        float _S540 = pf_0(18U, kernelContext_51);

        float _S541 = max(dot(p_16 - camOrg_0, - float3(_S538, _S539, _S540)), 0.0f);
        if(restirCompiled_0)
        {

#line 2090
            _S369 = depth_6 == 0U;

#line 2090
        }
        else
        {

#line 2090
            _S369 = false;

#line 2090
        }

#line 2090
        if(_S369)
        {

#line 2090
            _S370 = kernelContext_51->params_0[int(36)] != 0U;

#line 2090
        }
        else
        {

#line 2090
            _S370 = false;

#line 2090
        }

#line 2090
        bool _S542;

#line 2090
        bool reDI_0;

#line 2090
        bool refracted_0;

#line 2090
        if(_S370)
        {

#line 2090
            float _S543 = pf_0(3U, kernelContext_51);

            if(_S543 == 0.0f)
            {

#line 2092
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2092
            }
            else
            {

#line 2092
                chooseEnv_0 = false;

#line 2092
            }

#line 2092
            if(chooseEnv_0)
            {

#line 2092
                _S371 = sssEff_0 <= 0.0099999997764825821f;

#line 2092
            }
            else
            {

#line 2092
                _S371 = false;

#line 2092
            }

#line 2092
            if(_S371)
            {

#line 2092
                _S372 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2092
            }
            else
            {

#line 2092
                _S372 = false;

#line 2092
            }
            if(_S372)
            {

#line 2093
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2093
                    suits_0 = true;

#line 2093
                }
                else
                {

#line 2093
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2093
                }

#line 2093
            }
            else
            {

#line 2093
                suits_0 = false;

#line 2093
            }
            if(suits_0)
            {

#line 2094
                _S542 = (kernelContext_51->params_0[int(36)] & 1U) != 0U;

#line 2094
            }
            else
            {

#line 2094
                _S542 = false;

#line 2094
            }

#line 2094
            if(_S542)
            {

#line 2094
                reDI_0 = emitterCount_0 > 0U;

#line 2094
            }
            else
            {

#line 2094
                reDI_0 = false;

#line 2094
            }

            if(suits_0)
            {

#line 2096
                track_0 = (kernelContext_51->params_0[int(36)] & 2U) != 0U;

#line 2096
            }
            else
            {

#line 2096
                track_0 = false;

#line 2096
            }

#line 2096
            if(track_0)
            {

#line 2096
                refracted_0 = !alive_0;

#line 2096
            }
            else
            {

#line 2096
                refracted_0 = false;

#line 2096
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = refracted_0;
            if(suits_0)
            {

#line 2099
                restirGbuffer_0(pixel_9, p_16, n_15, _S541, (&surf_3)->alpha_1, objMat_4, kernelContext_51);


                if(refracted_0)
                {

#line 2102
                    thread Surface_0 _S544 = surf_3;

#line 2102
                    restirGIPrepare_0(pixel_9, objMat_4, p_16, n_15, _S541, &_S544, T_2, B_2, woL_8, &rng_6, kernelContext_51);

#line 2102
                }

#line 2099
            }
            else
            {

#line 2099
                restirClear_0(pixel_9, kernelContext_51);

#line 2099
            }

#line 2090
        }
        else
        {

#line 2090
            reDI_0 = false;

#line 2090
        }

#line 2108
        if(reDI_0)
        {

#line 2108
            uint _S545 = recvMask_0(_S384, kernelContext_51);

#line 2108
            thread Surface_0 _S546 = surf_3;

#line 2108
            RestirPick_0 _S547 = restirDI_0(pixel_9, _S545, objMat_4, p_16, n_15, _S541, &_S546, T_2, B_2, woL_8, &rng_6, kernelContext_51);


            if(_S547.valid_0)
            {


                uint _S548 = _S547.e_1 - 1U;

#line 2115
                uint _S549 = recvMask_0(_S384, kernelContext_51);

#line 2113
                thread float3 wi_8;

#line 2113
                thread float3 g_4;
                thread float dist_6;

#line 2114
                thread float cosi_5;

#line 2114
                thread float plsa_5;

#line 2114
                bool _S550 = restirLight_0(_S548, _S549, _S547.x_6, p_16, n_15, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_51);


                bool _S551 = !_S547.occ_0;

#line 2117
                if(_S551)
                {

#line 2117
                    chooseEnv_0 = true;

#line 2117
                }
                else
                {

#line 2117
                    chooseEnv_0 = alive_0;

#line 2117
                }

#line 2117
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2119
                    thread Surface_0 _S552 = surf_3;

#line 2119
                    float _S553 = restirMis_0(&_S552, woL_8, wiL_7, plsa_5);

#line 2119
                    thread Surface_0 _S554 = surf_3;

#line 2119
                    Lobes_0 _S555 = evalLobes_0(&_S554, woL_8, wiL_7, kernelContext_51);

#line 2119
                    float3 _S556 = float3((_S553 * _S547.W_0)) ;


                    float3 cd_2 = thr_4 * _S555.diffuse_0 * g_4 * _S556;
                    float3 cs_3 = thr_4 * _S555.specular_1 * g_4 * _S556;
                    if(_S551)
                    {

#line 2124
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_3, cd_2, cs_3, kernelContext_51);

#line 2124
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S547.occ_0)
                        {

#line 2130
                            dist_4 = 0.0f;

#line 2130
                        }
                        else
                        {

#line 2130
                            dist_4 = vv_1;

#line 2130
                        }

#line 2130
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S557 = cd_2 / float3(cosi_5) ;

#line 2131
                        float3 _S558 = cs_3 / float3(cosi_5) ;

#line 2131
                        float3 _S559 = wi_8;

#line 2131
                        if(_S547.occ_0)
                        {

#line 2131
                            vv_0 = 0.0f;

#line 2131
                        }
                        else
                        {

#line 2131
                            vv_0 = 1.0f;

#line 2131
                        }

#line 2131
                        if(_S547.occ_0)
                        {

#line 2131
                            us_0 = 0.0f;

#line 2131
                        }
                        else
                        {

#line 2131
                            us_0 = cosi_5;

#line 2131
                        }

#line 2131
                        addSlot_0(pixel_9, 3U, _S557, _S558, _S559, vv_0, us_0, kernelContext_51);

#line 2126
                    }

#line 2117
                }

#line 2111
            }

#line 2108
        }

#line 2138
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2139
            if(hasEnv_0)
            {

#line 2139
                dist_4 = 1.0f;

#line 2139
            }
            else
            {

#line 2139
                dist_4 = 0.0f;

#line 2139
            }

#line 2139
        }
        else
        {

#line 2139
            dist_4 = wDist_0;

#line 2139
        }
        if(hasEnv_0)
        {

#line 2140
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2140
        }
        else
        {

#line 2140
            chooseEnv_0 = false;

#line 2140
        }
        uint qmcPixelSeed_0 = pixel_9 ^ (kernelContext_51->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2142
            _S371 = !chooseEnv_0;

#line 2142
        }
        else
        {

#line 2142
            _S371 = false;

#line 2142
        }

#line 2142
        if(_S371)
        {

#line 2142
            _S372 = !reDI_0;

#line 2142
        }
        else
        {

#line 2142
            _S372 = false;

#line 2142
        }

#line 2142
        if(_S372)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_6 < 2U)
            {

#line 2146
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2146
            }
            else
            {

#line 2147
                float _S560 = Rng_next_0(&rng_6);

#line 2147
                float _S561 = Rng_next_0(&rng_6);

#line 2147
                qLobe_0 = float2(_S560, _S561);

#line 2146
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

#line 2163
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2163
            }
            else
            {

#line 2163
                suits_0 = false;

#line 2163
            }

#line 2163
            if(suits_0)
            {

#line 2163
                uint _S562 = (as_type<uint>((kernelContext_51->emitters_0[e_3 + 14U])));

#line 2163
                uint _S563 = recvMask_0(_S384, kernelContext_51);

#line 2163
                _S542 = (_S562 & _S563) != 0U;

#line 2163
            }
            else
            {

#line 2163
                _S542 = false;

#line 2163
            }

#line 2163
            if(_S542)
            {

#line 2163
                bool _S564 = occluded_0(p_16, wi_9, dist_7 * 0.99900001287460327f, kernelContext_51);


                if(alive_0)
                {

#line 2166
                    track_0 = depth_6 == 0U;

#line 2166
                }
                else
                {

#line 2166
                    track_0 = false;

#line 2166
                }
                bool _S565 = !_S564;

#line 2167
                if(_S565)
                {

#line 2167
                    refracted_0 = true;

#line 2167
                }
                else
                {

#line 2167
                    refracted_0 = track_0;

#line 2167
                }

#line 2167
                if(refracted_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_51->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_51->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 2170
                    thread Surface_0 _S566 = surf_3;

#line 2170
                    float _S567 = reflectivePdf_0(&_S566, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2172
                        vv_0 = 1.0f;

#line 2172
                    }
                    else
                    {

#line 2172
                        float _S568 = pl_2 * pl_2;

#line 2172
                        vv_0 = _S568 / (_S568 + _S567 * _S567);

#line 2172
                    }
                    float3 le_2 = float3(kernelContext_51->emitters_0[e_3 + 9U], kernelContext_51->emitters_0[e_3 + 10U], kernelContext_51->emitters_0[e_3 + 11U]);

#line 2173
                    thread Surface_0 _S569 = surf_3;

#line 2173
                    Lobes_0 _S570 = evalLobes_0(&_S569, woL_8, wiL_8, kernelContext_51);
                    thread Lobes_0 l_5 = _S570;
                    float3 _S571 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2175
                    (&l_5)->diffuse_0 = _S571;

#line 2175
                    float3 _S572 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S571 * le_2 / _S572 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S572 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S565)
                    {

#line 2178
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_51);

#line 2178
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S564)
                        {

#line 2184
                            us_0 = 0.0f;

#line 2184
                        }
                        else
                        {

#line 2184
                            us_0 = vv_2;

#line 2184
                        }

#line 2184
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2184
                        float3 _S573 = float3(cosi_6) ;
                        float3 _S574 = cd_3 / _S573;

#line 2185
                        float3 _S575 = cs_4 / _S573;

#line 2185
                        if(_S564)
                        {

#line 2185
                            _S373 = 0.0f;

#line 2185
                        }
                        else
                        {

#line 2185
                            _S373 = 1.0f;

#line 2185
                        }

#line 2185
                        if(_S564)
                        {

#line 2185
                            _S374 = 0.0f;

#line 2185
                        }
                        else
                        {

#line 2185
                            _S374 = cosi_6;

#line 2185
                        }

#line 2185
                        addSlot_0(pixel_9, 3U, _S574, _S575, wi_9, _S373, _S374, kernelContext_51);

#line 2180
                    }

#line 2167
                }

#line 2163
            }

#line 2142
        }

#line 2191
        if(chooseEnv_0)
        {

            if(depth_6 < 2U)
            {

#line 2194
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2194
            }
            else
            {

#line 2195
                float _S576 = Rng_next_0(&rng_6);

#line 2195
                float _S577 = Rng_next_0(&rng_6);

#line 2195
                qLobe_0 = float2(_S576, _S577);

#line 2194
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2201
            float3 _S578 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_51);

            float cosi_7 = dot(n_15, _S578);
            if(pdfE_0 > 0.0f)
            {

#line 2204
                suits_0 = cosi_7 > 0.0f;

#line 2204
            }
            else
            {

#line 2204
                suits_0 = false;

#line 2204
            }

#line 2204
            if(suits_0)
            {

#line 2204
                bool _S579 = occluded_0(p_16, _S578, 1.00000001504746622e+30f, kernelContext_51);


                if(alive_0)
                {

#line 2207
                    track_0 = depth_6 == 0U;

#line 2207
                }
                else
                {

#line 2207
                    track_0 = false;

#line 2207
                }
                bool _S580 = !_S579;

#line 2208
                if(_S580)
                {

#line 2208
                    _S542 = true;

#line 2208
                }
                else
                {

#line 2208
                    _S542 = track_0;

#line 2208
                }

#line 2208
                if(_S542)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S578, T_2), dot(_S578, B_2), cosi_7);

#line 2211
                    thread Surface_0 _S581 = surf_3;

#line 2211
                    float _S582 = reflectivePdf_0(&_S581, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2213
                        vv_0 = 1.0f;

#line 2213
                    }
                    else
                    {

#line 2213
                        float _S583 = pl_3 * pl_3;

#line 2213
                        vv_0 = _S583 / (_S583 + _S582 * _S582);

#line 2213
                    }

#line 2213
                    thread Surface_0 _S584 = surf_3;

#line 2213
                    Lobes_0 _S585 = evalLobes_0(&_S584, woL_8, wiL_9, kernelContext_51);
                    thread Lobes_0 l_6 = _S585;
                    float3 _S586 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2215
                    (&l_6)->diffuse_0 = _S586;

#line 2215
                    float3 _S587 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S586 * leE_0 / _S587 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S587 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S580)
                    {

#line 2218
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_51);

#line 2218
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_5);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S579)
                        {

#line 2224
                            us_0 = 0.0f;

#line 2224
                        }
                        else
                        {

#line 2224
                            us_0 = vv_3;

#line 2224
                        }

#line 2224
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_51->params_0[int(41)] == 0U)
                        {

#line 2225
                            float3 _S588 = float3(cosi_7) ;
                            float3 _S589 = cd_4 / _S588;

#line 2226
                            float3 _S590 = cs_5 / _S588;

#line 2226
                            if(_S579)
                            {

#line 2226
                                _S373 = 0.0f;

#line 2226
                            }
                            else
                            {

#line 2226
                                _S373 = 1.0f;

#line 2226
                            }

#line 2226
                            if(_S579)
                            {

#line 2226
                                _S374 = 0.0f;

#line 2226
                            }
                            else
                            {

#line 2226
                                _S374 = cosi_7;

#line 2226
                            }

#line 2226
                            addSlot_0(pixel_9, 3U, _S589, _S590, _S578, _S373, _S374, kernelContext_51);

#line 2225
                        }

#line 2220
                    }

#line 2208
                }

#line 2204
            }

#line 2191
        }

#line 2232
        if(nrcCut_0)
        {

            float3 _S591 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 2235
            float3 _S592 = nrcQuery_0(p_16, n_15, kernelContext_51);

#line 2235
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S591 * _S592, kernelContext_51);

#line 2235
            alive_0 = false;

#line 2235
            thr_1 = thr_4;

            break;
        }



        bool _S593 = depth_6 < 2U;
        if(_S593)
        {

#line 2243
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 2243
        }
        else
        {

#line 2244
            float _S594 = Rng_next_0(&rng_6);

#line 2244
            float _S595 = Rng_next_0(&rng_6);

#line 2244
            qLobe_0 = float2(_S594, _S595);

#line 2243
        }

        float lobe_0 = qLobe_0.x;

#line 2245
        float2 qBsdf_0;

        if(_S593)
        {

#line 2247
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 2247
        }
        else
        {

#line 2248
            float _S596 = Rng_next_0(&rng_6);

#line 2248
            float _S597 = Rng_next_0(&rng_6);

#line 2248
            qBsdf_0 = float2(_S596, _S597);

#line 2247
        }

        float u1_4 = qBsdf_0.x;
        float u2_4 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2259
        if(sssCompiled_0)
        {

#line 2259
            suits_0 = pSssBranch_0 > 0.0f;

#line 2259
        }
        else
        {

#line 2259
            suits_0 = false;

#line 2259
        }

#line 2259
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S598 = pBase_0 * (1.0f - metallic_2);

#line 2267
            float pTrans_0 = _S598 * transmission_3;
            float pSpec_0 = _S598 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_8 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_0 = dot(woL_8, h_8);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_8 - woL_8;
                float _S599 = wiL_10.z;
                float3 _S600 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S599, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2276
                track_0 = _S599 > 0.0f;

#line 2276
                lobeCls_0 = 1U;

#line 2276
                refracted_0 = false;

#line 2276
                wi_6 = wiL_10;

#line 2276
                li_0 = _S600;

#line 2270
            }
            else
            {

#line 2278
                float _S601 = pCoat_0 + pSheen_0;

#line 2278
                if(uLobe_0 < _S601)
                {
                    float3 wiL_11 = cosineLocal_0(u1_4, u2_4);

                    float _S602 = wiL_11.z;

#line 2282
                    float3 _S603 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S602, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S602 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2282
                    track_0 = true;

#line 2282
                    lobeCls_0 = 1U;

#line 2282
                    refracted_0 = false;

#line 2282
                    wi_6 = wiL_11;

#line 2282
                    li_0 = _S603;

#line 2278
                }
                else
                {



                    float _S604 = _S601 + pMetal_0;

#line 2284
                    if(uLobe_0 < _S604)
                    {
                        float3 h_9 = sampleVndfAniso_0(woL_8, alphaX_1, _S472, u1_4, u2_4);
                        float woh_1 = dot(woL_8, h_9);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_9 - woL_8;
                        bool _S605 = (wiL_12.z) > 0.0f;
                        float3 _S606 = schlick_0(albedo_4, woh_1);

#line 2290
                        float _S607 = woL_8.z;

#line 2290
                        thread Surface_0 _S608 = surf_3;

#line 2290
                        float3 _S609 = multiscatterFactor_0(&_S608, _S607, kernelContext_51);

#line 2290
                        float3 _S610 = _S606 * _S609 * float3(G1Aniso_0(wiL_12, alphaX_1, _S472))  * float3(coatBaseScale_0) ;

#line 2290
                        track_0 = _S605;

#line 2290
                        lobeCls_0 = 1U;

#line 2290
                        refracted_0 = false;

#line 2290
                        wi_6 = wiL_12;

#line 2290
                        li_0 = _S610;

#line 2284
                    }
                    else
                    {

#line 2292
                        float _S611 = _S604 + pTrans_0;

#line 2292
                        if(uLobe_0 < _S611)
                        {
                            float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S472, u1_4, u2_4);
                            float woh_2 = dot(woL_8, h_10);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_10 - woL_8;

                                float3 _S612 = float3((G1Aniso_0(wiL_13, alphaX_1, _S472) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2300
                                track_0 = (wiL_13.z) > 0.0f;

#line 2300
                                lobeCls_0 = 1U;

#line 2300
                                refracted_0 = false;

#line 2300
                                wi_6 = wiL_13;

#line 2300
                                li_0 = _S612;

#line 2296
                            }
                            else
                            {

#line 2304
                                float r_8 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 2305
                                float3 _S613 = float3(r_8) ;
                                float3 wiL_14 = - woL_8 * _S613 + float3((r_8 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_10;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2307
                                    _S542 = k_7 > 0.0f;

#line 2307
                                }
                                else
                                {

#line 2307
                                    _S542 = false;

#line 2307
                                }


                                float3 _S614 = albedo_4 * float3(G1Aniso_0(wiL_14, alphaX_1, _S472))  * _S613 * _S613 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2310
                                track_0 = _S542;

#line 2310
                                lobeCls_0 = 2U;

#line 2310
                                refracted_0 = true;

#line 2310
                                wi_6 = wiL_14;

#line 2310
                                li_0 = _S614;

#line 2296
                            }

#line 2292
                        }
                        else
                        {

#line 2313
                            if(uLobe_0 < (_S611 + pSpec_0))
                            {
                                float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S472, u1_4, u2_4);
                                float woh_3 = dot(woL_8, h_11);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_11 - woL_8;

                                float3 _S615 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S472) * coatBaseScale_0)) ;

#line 2319
                                track_0 = (wiL_15.z) > 0.0f;

#line 2319
                                lobeCls_0 = 1U;

#line 2319
                                wi_6 = wiL_15;

#line 2319
                                li_0 = _S615;

#line 2313
                            }
                            else
                            {

#line 2323
                                float3 _S616 = cosineLocal_0(u1_4, u2_4);
                                float3 _S617 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2324
                                track_0 = true;

#line 2324
                                lobeCls_0 = 0U;

#line 2324
                                wi_6 = _S616;

#line 2324
                                li_0 = _S617;

#line 2313
                            }

#line 2313
                            refracted_0 = false;

#line 2292
                        }

#line 2284
                    }

#line 2278
                }

#line 2270
            }

#line 2259
        }
        else
        {

#line 2330
            if(_S593)
            {

#line 2330
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2330
                    _S542 = true;

#line 2330
                }
                else
                {

#line 2330
                    _S542 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2330
                }

#line 2330
            }
            else
            {

#line 2330
                _S542 = false;

#line 2330
            }

#line 2330
            float2 qLayer_0;
            if(_S542)
            {

#line 2331
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 2331
            }
            else
            {

#line 2331
                qLayer_0 = float2(1.0f, 1.0f);

#line 2331
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2333
                if(_S593)
                {

#line 2333
                    vv_0 = qLayer_0.x;

#line 2333
                }
                else
                {

#line 2333
                    float _S618 = Rng_next_0(&rng_6);

#line 2333
                    vv_0 = _S618;

#line 2333
                }

#line 2333
            }
            else
            {

#line 2333
                vv_0 = 1.0f;

#line 2333
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2334
                if(_S593)
                {

#line 2334
                    us_0 = qLayer_0.y;

#line 2334
                }
                else
                {

#line 2334
                    float _S619 = Rng_next_0(&rng_6);

#line 2334
                    us_0 = _S619;

#line 2334
                }

#line 2334
            }
            else
            {

#line 2334
                us_0 = 1.0f;

#line 2334
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_12 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_4 = dot(woL_8, h_12);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_12 - woL_8;
                float _S620 = wiL_16.z;
                float3 _S621 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S620, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2341
                track_0 = _S620 > 0.0f;

#line 2341
                lobeCls_0 = 1U;

#line 2341
                refracted_0 = false;

#line 2341
                wi_6 = wiL_16;

#line 2341
                li_0 = _S621;

#line 2335
            }
            else
            {

#line 2343
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_4, u2_4);

                    float _S622 = wiL_17.z;

#line 2348
                    float3 _S623 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S622, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S622 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2348
                    track_0 = true;

#line 2348
                    lobeCls_0 = 1U;

#line 2348
                    refracted_0 = false;

#line 2348
                    wi_6 = wiL_17;

#line 2348
                    li_0 = _S623;

#line 2343
                }
                else
                {

#line 2350
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_13 = sampleVndfAniso_0(woL_8, alphaX_1, _S472, u1_4, u2_4);
                        float woh_5 = dot(woL_8, h_13);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_13 - woL_8;
                        bool _S624 = (wiL_18.z) > 0.0f;
                        float3 _S625 = schlick_0(albedo_4, woh_5);

#line 2356
                        float _S626 = woL_8.z;

#line 2356
                        thread Surface_0 _S627 = surf_3;

#line 2356
                        float3 _S628 = multiscatterFactor_0(&_S627, _S626, kernelContext_51);

#line 2356
                        float3 _S629 = _S625 * _S628 * float3(G1Aniso_0(wiL_18, alphaX_1, _S472))  * float3(coatBaseScale_0) ;

#line 2356
                        track_0 = _S624;

#line 2356
                        lobeCls_0 = 1U;

#line 2356
                        refracted_0 = false;

#line 2356
                        wi_6 = wiL_18;

#line 2356
                        li_0 = _S629;

#line 2350
                    }
                    else
                    {

#line 2358
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S472, u1_4, u2_4);
                            float woh_6 = dot(woL_8, h_14);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_14 - woL_8;

                                float3 _S630 = float3((G1Aniso_0(wiL_19, alphaX_1, _S472) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2366
                                track_0 = (wiL_19.z) > 0.0f;

#line 2366
                                lobeCls_0 = 1U;

#line 2366
                                refracted_0 = false;

#line 2366
                                wi_6 = wiL_19;

#line 2366
                                li_0 = _S630;

#line 2362
                            }
                            else
                            {

#line 2370
                                float r_9 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2371
                                float3 _S631 = float3(r_9) ;
                                float3 wiL_20 = - woL_8 * _S631 + float3((r_9 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_14;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2373
                                    track_0 = k_8 > 0.0f;

#line 2373
                                }
                                else
                                {

#line 2373
                                    track_0 = false;

#line 2373
                                }



                                float3 _S632 = albedo_4 * float3(G1Aniso_0(wiL_20, alphaX_1, _S472))  * _S631 * _S631 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2377
                                lobeCls_0 = 2U;

#line 2377
                                refracted_0 = true;

#line 2377
                                wi_6 = wiL_20;

#line 2377
                                li_0 = _S632;

#line 2362
                            }

#line 2358
                        }
                        else
                        {

#line 2380
                            if(u3_1 < fSel_2)
                            {
                                float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S472, u1_4, u2_4);
                                float woh_7 = dot(woL_8, h_15);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_15 - woL_8;

                                float3 _S633 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S472) * coatBaseScale_0)) ;

#line 2386
                                track_0 = (wiL_21.z) > 0.0f;

#line 2386
                                lobeCls_0 = 1U;

#line 2386
                                wi_6 = wiL_21;

#line 2386
                                li_0 = _S633;

#line 2380
                            }
                            else
                            {

#line 2390
                                float3 _S634 = cosineLocal_0(u1_4, u2_4);
                                float3 _S635 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2391
                                track_0 = true;

#line 2391
                                lobeCls_0 = 0U;

#line 2391
                                wi_6 = _S634;

#line 2391
                                li_0 = _S635;

#line 2380
                            }

#line 2380
                            refracted_0 = false;

#line 2358
                        }

#line 2350
                    }

#line 2343
                }

#line 2335
            }

#line 2259
        }

#line 2395
        if(!track_0)
        {

#line 2395
            alive_0 = false;

#line 2395
            thr_1 = thr_4;
            break;
        }

#line 2396
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 2397
            cls_5 = lobeCls_0;

#line 2397
        }
        else
        {

#line 2397
            cls_5 = cls_4;

#line 2397
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 2400
            vv_0 = 0.0f;

#line 2400
        }
        else
        {

#line 2400
            thread Surface_0 _S636 = surf_3;

#line 2400
            float _S637 = reflectivePdf_0(&_S636, woL_8, wi_6);

#line 2400
            vv_0 = _S637;

#line 2400
        }

#line 2400
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S534;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_15);

        float side_0 = dot(dir_2, ng_2);
        if(refracted_0)
        {

#line 2406
            _S542 = side_0 >= 0.0f;

#line 2406
        }
        else
        {

#line 2406
            _S542 = side_0 <= 0.0f;

#line 2406
        }

#line 2406
        if(_S542)
        {

#line 2406
            dir_1 = dir_2;

#line 2406
            cls_4 = cls_5;

#line 2406
            alive_0 = false;

#line 2406
            thr_1 = thr_4;
            break;
        }

#line 2407
        float3 _S638;
        if(side_0 > 0.0f)
        {

#line 2408
            _S638 = p_16;

#line 2408
        }
        else
        {

#line 2408
            _S638 = offsetRayT_0(hit_2, - ng_2, _S397);

#line 2408
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_51->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S639 = Rng_next_0(&rng_6);

#line 2414
            if(_S639 > pr_1)
            {

#line 2414
                org_1 = _S638;

#line 2414
                dir_1 = dir_2;

#line 2414
                cls_4 = cls_5;

#line 2414
                alive_0 = false;

#line 2414
                thr_1 = thr_6;
                break;
            }

#line 2415
            thr_1 = thr_6 / float3(pr_1) ;

#line 2411
        }
        else
        {

#line 2411
            thr_1 = thr_6;

#line 2411
        }

#line 1588
        uint _S640 = once_0 + 1U;

#line 1588
        cls_4 = cls_5;

#line 1588
        dir_1 = dir_2;

#line 1588
        org_1 = _S638;

#line 1588
        chan_2 = chan_1;

#line 1588
        once_0 = _S640;

#line 1588
    }

#line 2419
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 2425
        _S368 = st_2->gi_0;

#line 2425
    }
    else
    {

#line 2425
        _S368 = false;

#line 2425
    }

#line 2425
    if(_S368)
    {

        uint so_2 = restirScratch_0(pixel_9);

#line 2428
        k_6 = 0U;
        for(;;)
        {

#line 2429
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2429
                break;
            }
            *(kernelContext_51->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_51->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2429
            k_6 = k_6 + 1U;

#line 2429
        }

#line 2434
        *(kernelContext_51->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2425
    }

#line 2436
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_17, float v_6, KernelContext_0 thread* kernelContext_52)
{

#line 27
    uint _S641 = pathCount_0(kernelContext_52);

#line 27
    *(kernelContext_52->state_0+(f_3 * _S641 + p_17)) = (as_type<uint>((v_6)));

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
    uint _S642 = pathCount_0(kernelContext_54);

#line 35
    put3_0(0U, p_19, s_16->org_0, kernelContext_54);

#line 35
    put3_0(3U, p_19, s_16->dir_0, kernelContext_54);

#line 35
    put3_0(6U, p_19, s_16->thr_0, kernelContext_54);

#line 41
    *(kernelContext_54->state_0+(9U * _S642 + p_19)) = s_16->rng_0;
    uint device* _S643 = kernelContext_54->state_0+(10U * _S642 + p_19);

#line 42
    uint _S644 = (s_16->cls_0) | (uint(s_16->chan_0 + int(1)) << 2U);

#line 42
    uint _S645;

#line 42
    if(s_16->misPrev_0)
    {

#line 42
        _S645 = 16U;

#line 42
    }
    else
    {

#line 42
        _S645 = 0U;

#line 42
    }

#line 42
    uint _S646 = _S644 | _S645;

#line 42
    if(s_16->restir_1)
    {

#line 42
        _S645 = 32U;

#line 42
    }
    else
    {

#line 42
        _S645 = 0U;

#line 42
    }

#line 42
    uint _S647 = _S646 | _S645;

#line 42
    if(s_16->gi_0)
    {

#line 42
        _S645 = 64U;

#line 42
    }
    else
    {

#line 42
        _S645 = 0U;

#line 42
    }

#line 42
    *_S643 = (_S647 | _S645) | ((s_16->prevInst_0) << 8U);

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


#line 2462 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_10, KernelContext_0 thread* kernelContext_55)
{
    uint co_3 = restirBase_0(pixel_10, kernelContext_55->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_10);
    float wsum_5 = *(kernelContext_55->restir_0+so_3);
    float m_1 = *(kernelContext_55->restir_0+(so_3 + 1U)) + 1.0f;
    float _S648 = *(kernelContext_55->restir_0+(so_3 + 2U));
    float3 _S649 = float3(*(kernelContext_55->restir_0+(so_3 + 3U)), *(kernelContext_55->restir_0+(so_3 + 4U)), *(kernelContext_55->restir_0+(so_3 + 5U)));
    float3 _S650 = float3(*(kernelContext_55->restir_0+(so_3 + 6U)), *(kernelContext_55->restir_0+(so_3 + 7U)), *(kernelContext_55->restir_0+(so_3 + 8U)));
    float3 _S651 = float3(*(kernelContext_55->restir_0+(so_3 + 9U)), *(kernelContext_55->restir_0+(so_3 + 10U)), *(kernelContext_55->restir_0+(so_3 + 11U)));
    float3 _S652 = float3(*(kernelContext_55->restir_0+(so_3 + 12U)), *(kernelContext_55->restir_0+(so_3 + 13U)), *(kernelContext_55->restir_0+(so_3 + 14U)));
    float _S653 = *(kernelContext_55->restir_0+(so_3 + 15U));

#line 2473
    float _S654 = *(kernelContext_55->restir_0+(so_3 + 16U));

#line 2473
    float _S655 = *(kernelContext_55->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_55->restir_0+(so_3 + 18U)), *(kernelContext_55->restir_0+(so_3 + 19U)), *(kernelContext_55->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_55->restir_0+(so_3 + 21U));

#line 2475
    bool own_0;
    if((as_type<uint>((*(kernelContext_55->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2476
        own_0 = qPrev_1 > 0.0f;

#line 2476
    }
    else
    {

#line 2476
        own_0 = false;

#line 2476
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2477
    float pSel_2;

#line 2477
    float wsum_6;

#line 2477
    float W_1;

#line 2477
    float3 lSel_2;

#line 2477
    float3 cSel_2;

#line 2477
    float3 xSel_2;

#line 2477
    float3 nSel_2;

#line 2477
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
            float _S656 = Rng_next_0(&r_10);

#line 2489
            if((_S656 * wsum_7) < wOwn_0)
            {


                float3 _S657 = float3(*(kernelContext_55->restir_0+(co_3 + 16U)), *(kernelContext_55->restir_0+(co_3 + 17U)), *(kernelContext_55->restir_0+(co_3 + 18U)));
                float3 _S658 = float3(*(kernelContext_55->restir_0+(co_3 + 19U)), *(kernelContext_55->restir_0+(co_3 + 20U)), *(kernelContext_55->restir_0+(co_3 + 21U)));
                if(_S653 > 9.9999997473787516e-05f)
                {

#line 2495
                    pSel_2 = giTotal_0.x / _S653;

#line 2495
                }
                else
                {

#line 2495
                    pSel_2 = 0.0f;

#line 2495
                }

#line 2495
                if(_S654 > 9.9999997473787516e-05f)
                {

#line 2495
                    wsum_6 = giTotal_0.y / _S654;

#line 2495
                }
                else
                {

#line 2495
                    wsum_6 = 0.0f;

#line 2495
                }

#line 2495
                if(_S655 > 9.9999997473787516e-05f)
                {

#line 2495
                    W_1 = giTotal_0.z / _S655;

#line 2495
                }
                else
                {

#line 2495
                    W_1 = 0.0f;

#line 2495
                }

#line 2495
                float3 _S659 = float3(pSel_2, wsum_6, W_1);

#line 2495
                pSel_2 = pOwn_0;

#line 2495
                lSel_2 = _S659;

#line 2495
                cSel_2 = cOwn_0;

#line 2495
                xSel_2 = _S657;

#line 2495
                nSel_2 = _S658;

#line 2489
            }
            else
            {

#line 2489
                pSel_2 = _S648;

#line 2489
                lSel_2 = _S652;

#line 2489
                cSel_2 = _S649;

#line 2489
                xSel_2 = _S650;

#line 2489
                nSel_2 = _S651;

#line 2489
            }

#line 2489
            wsum_6 = wsum_7;

#line 2483
        }
        else
        {

#line 2483
            pSel_2 = _S648;

#line 2483
            lSel_2 = _S652;

#line 2483
            cSel_2 = _S649;

#line 2483
            xSel_2 = _S650;

#line 2483
            nSel_2 = _S651;

#line 2483
            wsum_6 = wsum_5;

#line 2483
        }

#line 2483
        result_0 = d0_0;

#line 2479
    }
    else
    {

#line 2500
        float3 result_1 = d0_0 + giTotal_0;

#line 2500
        pSel_2 = _S648;

#line 2500
        lSel_2 = _S652;

#line 2500
        cSel_2 = _S649;

#line 2500
        xSel_2 = _S650;

#line 2500
        nSel_2 = _S651;

#line 2500
        wsum_6 = wsum_5;

#line 2500
        result_0 = result_1;

#line 2479
    }

#line 2505
    if(pSel_2 > 0.0f)
    {

#line 2505
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2505
    }
    else
    {

#line 2505
        W_1 = 0.0f;

#line 2505
    }
    if(!isfinite(W_1))
    {

#line 2506
        own_0 = true;

#line 2506
    }
    else
    {

#line 2506
        own_0 = W_1 < 0.0f;

#line 2506
    }

#line 2506
    if(own_0)
    {

#line 2506
        own_0 = true;

#line 2506
    }
    else
    {

#line 2506
        own_0 = any(isnan(lSel_2));

#line 2506
    }

#line 2506
    if(own_0)
    {

#line 2506
        own_0 = true;

#line 2506
    }
    else
    {

#line 2506
        own_0 = any(isinf(lSel_2));

#line 2506
    }

#line 2506
    if(own_0)
    {


        float3 _S660 = float3(0.0f) ;

#line 2510
        W_1 = 0.0f;

#line 2510
        lSel_2 = _S660;

#line 2510
        pSel_2 = 0.0f;

#line 2506
    }

#line 2512
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2512
    uint k_9 = 0U;
    for(;;)
    {

#line 2513
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2513
            break;
        }
        *(kernelContext_55->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_55->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_55->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2513
        k_9 = k_9 + 1U;

#line 2513
    }

#line 2519
    *(kernelContext_55->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_55->restir_0+(co_3 + 26U)) = m_1;
    float device* _S661 = kernelContext_55->restir_0+(co_3 + 27U);

#line 2521
    if(pSel_2 > 0.0f)
    {

#line 2521
        k_9 = 1U;

#line 2521
    }
    else
    {

#line 2521
        k_9 = 0U;

#line 2521
    }

#line 2521
    *_S661 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_11, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_56)
{

#line 2527
    Parts_0 _S662 = st_3->parts_0;

#line 2527
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2530
        visLit_1 = st_3->visLit_0;

#line 2530
    }
    else
    {

#line 2530
        visLit_1 = 0.0f;

#line 2530
    }

#line 2530
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2531
        visTotal_1 = st_3->visTotal_0;

#line 2531
    }
    else
    {

#line 2531
        visTotal_1 = 0.0f;

#line 2531
    }

#line 2531
    float3 _S663 = (&st_3->parts_0)->total_0;

#line 2531
    bool _S664;

    if(restirCompiled_0)
    {

#line 2533
        _S664 = st_3->gi_0;

#line 2533
    }
    else
    {

#line 2533
        _S664 = false;

#line 2533
    }

#line 2533
    float3 radiance_0;

#line 2533
    if(_S664)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2538
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_11) + 22U)) = (as_type<float>((0U)));

#line 2537
        }

#line 2537
        float3 _S665 = giFinish_0(_S663, pixel_11, kernelContext_56);

#line 2537
        radiance_0 = _S665;

#line 2533
    }
    else
    {

#line 2533
        radiance_0 = _S663;

#line 2533
    }

#line 2541
    if(any(isnan(radiance_0)))
    {

#line 2541
        _S664 = true;

#line 2541
    }
    else
    {

#line 2541
        _S664 = any(isinf(radiance_0));

#line 2541
    }

#line 2541
    Parts_0 parts_1;

#line 2541
    if(_S664)
    {
        float3 _S666 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2544
            (&parts_1)->total_0 = _S666;

#line 2544
            (&parts_1)->directDiffuse_0 = _S666;

#line 2544
            (&parts_1)->indirectDiffuse_0 = _S666;

#line 2544
            (&parts_1)->specular_0 = _S666;

#line 2544
            (&parts_1)->transmission_0 = _S666;

#line 2544
            (&parts_1)->emission_0 = _S666;

#line 2544
            visLit_1 = 0.0f;

#line 2544
            visTotal_1 = 0.0f;

#line 2544
        }
        else
        {

#line 2544
            parts_1 = _S662;

#line 2544
        }

#line 2544
        radiance_0 = _S666;

#line 2541
    }
    else
    {

#line 2541
        parts_1 = _S662;

#line 2541
    }

#line 2552
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_56->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S667 = 3U * pixel_11;

#line 2556
        float device* _S668 = kernelContext_56->pixelStats_0+_S667;

#line 2556
        *_S668 = *_S668 + 1.0f;
        float device* _S669 = kernelContext_56->pixelStats_0+(_S667 + 1U);

#line 2557
        *_S669 = *_S669 + l_7;
        float device* _S670 = kernelContext_56->pixelStats_0+(_S667 + 2U);

#line 2558
        *_S670 = *_S670 + l_7 * l_7;

#line 2553
    }

#line 2561
    if(lightingCompiled_0)
    {

#line 2561
        _S664 = kernelContext_56->params_0[int(28)] != 0U;

#line 2561
    }
    else
    {

#line 2561
        _S664 = false;

#line 2561
    }

#line 2561
    if(_S664)
    {
        uint lo_1 = 65U * pixel_11;

#line 2529
        Parts_0 _S671 = parts_1;

#line 2564
        float3 _S672 = float3(0.0f) ;

#line 2564
        if(any((parts_1.directDiffuse_0) != _S672))
        {
            float device* _S673 = kernelContext_56->lighting_0+lo_1;

#line 2566
            *_S673 = *_S673 + _S671.directDiffuse_0.x;
            float device* _S674 = kernelContext_56->lighting_0+(lo_1 + 1U);

#line 2567
            *_S674 = *_S674 + _S671.directDiffuse_0.y;
            float device* _S675 = kernelContext_56->lighting_0+(lo_1 + 2U);

#line 2568
            *_S675 = *_S675 + _S671.directDiffuse_0.z;

#line 2564
        }

#line 2529
        Parts_0 _S676 = parts_1;

#line 2570
        if(any((parts_1.indirectDiffuse_0) != _S672))
        {
            float device* _S677 = kernelContext_56->lighting_0+(lo_1 + 3U);

#line 2572
            *_S677 = *_S677 + _S676.indirectDiffuse_0.x;
            float device* _S678 = kernelContext_56->lighting_0+(lo_1 + 4U);

#line 2573
            *_S678 = *_S678 + _S676.indirectDiffuse_0.y;
            float device* _S679 = kernelContext_56->lighting_0+(lo_1 + 5U);

#line 2574
            *_S679 = *_S679 + _S676.indirectDiffuse_0.z;

#line 2570
        }

#line 2529
        Parts_0 _S680 = parts_1;

#line 2576
        if(any((parts_1.specular_0) != _S672))
        {
            float device* _S681 = kernelContext_56->lighting_0+(lo_1 + 6U);

#line 2578
            *_S681 = *_S681 + _S680.specular_0.x;
            float device* _S682 = kernelContext_56->lighting_0+(lo_1 + 7U);

#line 2579
            *_S682 = *_S682 + _S680.specular_0.y;
            float device* _S683 = kernelContext_56->lighting_0+(lo_1 + 8U);

#line 2580
            *_S683 = *_S683 + _S680.specular_0.z;

#line 2576
        }

#line 2529
        Parts_0 _S684 = parts_1;

#line 2582
        if(any((parts_1.transmission_0) != _S672))
        {
            float device* _S685 = kernelContext_56->lighting_0+(lo_1 + 9U);

#line 2584
            *_S685 = *_S685 + _S684.transmission_0.x;
            float device* _S686 = kernelContext_56->lighting_0+(lo_1 + 10U);

#line 2585
            *_S686 = *_S686 + _S684.transmission_0.y;
            float device* _S687 = kernelContext_56->lighting_0+(lo_1 + 11U);

#line 2586
            *_S687 = *_S687 + _S684.transmission_0.z;

#line 2582
        }

#line 2529
        Parts_0 _S688 = parts_1;

#line 2588
        if(any((parts_1.emission_0) != _S672))
        {
            float device* _S689 = kernelContext_56->lighting_0+(lo_1 + 12U);

#line 2590
            *_S689 = *_S689 + _S688.emission_0.x;
            float device* _S690 = kernelContext_56->lighting_0+(lo_1 + 13U);

#line 2591
            *_S690 = *_S690 + _S688.emission_0.y;
            float device* _S691 = kernelContext_56->lighting_0+(lo_1 + 14U);

#line 2592
            *_S691 = *_S691 + _S688.emission_0.z;

#line 2588
        }

#line 2594
        if(visLit_1 != 0.0f)
        {

#line 2595
            float device* _S692 = kernelContext_56->lighting_0+(lo_1 + 15U);

#line 2595
            *_S692 = *_S692 + visLit_1;

#line 2594
        }

        if(visTotal_1 != 0.0f)
        {

#line 2597
            float device* _S693 = kernelContext_56->lighting_0+(lo_1 + 16U);

#line 2597
            *_S693 = *_S693 + visTotal_1;

#line 2596
        }

#line 2561
    }

#line 2599
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_12, KernelContext_0 thread* kernelContext_57)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2604
    finishPathInto_0(st_4, pixel_12, &accRad_1, kernelContext_57);

    uint o_7 = 3U * pixel_12;
    float device* _S694 = kernelContext_57->accum_0+o_7;

#line 2607
    *_S694 = *_S694 + accRad_1.x;
    float device* _S695 = kernelContext_57->accum_0+(o_7 + 1U);

#line 2608
    *_S695 = *_S695 + accRad_1.y;
    float device* _S696 = kernelContext_57->accum_0+(o_7 + 2U);

#line 2609
    *_S696 = *_S696 + accRad_1.z;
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
    uint _S697 = queuedPath_0(i_8, d_9, &kernelContext_58);

#line 12
    PathState_0 _S698 = loadPath_0(_S697, d_9, &kernelContext_58);

    thread PathState_0 st_5 = _S698;
    thread Hit_0 h_16;
    uint _S699 = 4U * _S697;

#line 16
    (&h_16)->hit_0 = (*((&kernelContext_58)->hits_0+_S699)) != 0U;
    (&h_16)->inst_4 = *((&kernelContext_58)->hits_0+(_S699 + 1U));
    (&h_16)->prim_2 = *((&kernelContext_58)->hits_0+(_S699 + 2U));
    (&h_16)->t_3 = (as_type<float>((*((&kernelContext_58)->hits_0+(_S699 + 3U)))));
    (&h_16)->bary_2 = float2(0.0f) ;
    (&h_16)->hasBary_0 = false;
    uint _S700 = (&kernelContext_58)->params_0[int(6)];

#line 22
    thread Hit_0 _S701 = h_16;

#line 22
    bool _S702 = shadePath_0(&st_5, &_S701, d_9, _S697, _S700, &kernelContext_58);

#line 22
    bool _S703;

#line 22
    if(_S702)
    {

#line 22
        _S703 = (d_9 + 1U) < ((&kernelContext_58)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S703 = false;

#line 22
    }

#line 22
    if(_S703)
    {

#line 22
        thread PathState_0 _S704 = st_5;

#line 22
        storePath_0(&_S704, _S697, &kernelContext_58);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_58)->counts_0+(d_9 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_58)->queueOut_0+slot_3) = _S697;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S705 = st_5;

#line 22
        finishPath_0(&_S705, _S697, &kernelContext_58);

#line 22
    }

#line 31
    return;
}

