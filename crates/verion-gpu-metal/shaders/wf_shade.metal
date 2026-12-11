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


#line 36 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* counts_0;
    uint device* queueIn_0;
    uint device* state_0;
    uint device* hits_0;
    uint device* lights_0;
    float device* restir_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* envPixels_0;
    float device* emitCdf_0;
    float device* emitters_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* lighting_0;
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


#line 85 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 102
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 102
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 92
struct Rng_0
{
    uint state_1;
};


#line 95
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 97
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 524
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 778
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


#line 809
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 815
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 817
    float _S6 = float(h_0);

#line 817
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 818
    float _S8 = Rng_next_0(&rng_1);

#line 818
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 818
    float _S10 = pf_0(39U, kernelContext_2);

#line 818
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 819
    float _S12 = Rng_next_0(&rng_1);

#line 819
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 819
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 820
    float _S16 = pf_0(4U, kernelContext_2);

#line 820
    float3 focal_0 = _S15 * float3(_S16) ;

#line 820
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 821
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 822
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 823
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 825
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 829
        float st_0 = _S23 * _S22;

#line 829
        float _S24 = pf_0(9U, kernelContext_2);

#line 829
        float _S25 = pf_0(13U, kernelContext_2);

#line 829
        float _S26 = pf_0(17U, kernelContext_2);

#line 836
        float3 _S27 = float3(_S24, _S25, _S26);

#line 836
        float _S28 = pf_0(87U, kernelContext_2);

#line 836
        float _S29 = pf_0(91U, kernelContext_2);

#line 836
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 835
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 835
        float _S32 = pf_0(10U, kernelContext_2);

#line 835
        float _S33 = pf_0(14U, kernelContext_2);

#line 835
        float _S34 = pf_0(18U, kernelContext_2);

#line 841
        float3 _S35 = float3(_S32, _S33, _S34);

#line 841
        float _S36 = pf_0(88U, kernelContext_2);

#line 841
        float _S37 = pf_0(92U, kernelContext_2);

#line 841
        float _S38 = pf_0(96U, kernelContext_2);

#line 840
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 840
        float _S39 = pf_0(11U, kernelContext_2);

#line 840
        float _S40 = pf_0(15U, kernelContext_2);

#line 840
        float _S41 = pf_0(19U, kernelContext_2);

#line 846
        float3 _S42 = float3(_S39, _S40, _S41);

#line 846
        float _S43 = pf_0(89U, kernelContext_2);

#line 846
        float _S44 = pf_0(93U, kernelContext_2);

#line 846
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 827
    }
    else
    {

#line 827
        uint r_0 = 0U;

#line 858
        for(;;)
        {

#line 858
            if(r_0 < 3U)
            {
            }
            else
            {

#line 858
                break;
            }
            uint _S46 = 4U * r_0;

#line 860
            uint _S47 = 8U + _S46;

#line 860
            uint _S48 = 9U + _S46;

#line 860
            uint _S49 = 10U + _S46;

#line 860
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 858
            r_0 = r_0 + 1U;

#line 858
        }

#line 863
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 827
    }

#line 865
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
    float3 _S50 = float3(0.0f) ;

#line 877
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 877
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 877
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 877
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 877
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 877
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 2369
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2369
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2369
    return _S51;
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
    uint _S52 = pathCount_0(kernelContext_5);

#line 28
    return (as_type<float>((*(kernelContext_5->state_0+(f_0 * _S52 + p_0)))));
}


#line 30
float3 get3_0(uint f_1, uint p_1, KernelContext_0 thread* kernelContext_6)
{

#line 30
    float _S53 = getF_0(f_1, p_1, kernelContext_6);

#line 30
    float _S54 = getF_0(f_1 + 1U, p_1, kernelContext_6);

#line 30
    float _S55 = getF_0(f_1 + 2U, p_1, kernelContext_6);

#line 30
    return float3(_S53, _S54, _S55);
}


#line 58
PathState_0 loadPath_0(uint p_2, uint depth_1, KernelContext_0 thread* kernelContext_7)
{
    if(depth_1 == 0U)
    {

#line 61
        uint _S56 = p_2 % kernelContext_7->params_0[int(0)];

#line 61
        uint _S57 = p_2 / kernelContext_7->params_0[int(0)];

#line 61
        PathState_0 _S58 = generatePath_0(_S56, _S57, kernelContext_7);

#line 61
        return _S58;
    }

#line 61
    uint _S59 = pathCount_0(kernelContext_7);

    thread PathState_0 s_2;

#line 63
    float3 _S60 = get3_0(0U, p_2, kernelContext_7);
    (&s_2)->org_0 = _S60;

#line 64
    float3 _S61 = get3_0(3U, p_2, kernelContext_7);
    (&s_2)->dir_0 = _S61;

#line 65
    float3 _S62 = get3_0(6U, p_2, kernelContext_7);
    (&s_2)->thr_0 = _S62;
    (&s_2)->rng_0 = *(kernelContext_7->state_0+(9U * _S59 + p_2));
    uint device* _S63 = kernelContext_7->state_0+(10U * _S59 + p_2);
    (&s_2)->cls_0 = (*_S63) & 3U;
    (&s_2)->chan_0 = int(((*_S63) >> 2U) & 3U) - int(1);
    (&s_2)->misPrev_0 = ((*_S63) & 16U) != 0U;
    (&s_2)->restir_1 = ((*_S63) & 32U) != 0U;
    (&s_2)->gi_0 = ((*_S63) & 64U) != 0U;
    (&s_2)->prevInst_0 = (*_S63) >> 8U;

#line 74
    float _S64 = getF_0(11U, p_2, kernelContext_7);
    (&s_2)->pathLen_0 = _S64;

#line 75
    float _S65 = getF_0(12U, p_2, kernelContext_7);
    (&s_2)->qPrev_0 = _S65;
    float3 _S66 = float3(0.0f) ;

#line 77
    (&(&s_2)->parts_0)->total_0 = _S66;

#line 77
    (&(&s_2)->parts_0)->directDiffuse_0 = _S66;

#line 77
    (&(&s_2)->parts_0)->indirectDiffuse_0 = _S66;

#line 77
    (&(&s_2)->parts_0)->specular_0 = _S66;

#line 77
    (&(&s_2)->parts_0)->transmission_0 = _S66;

#line 77
    (&(&s_2)->parts_0)->emission_0 = _S66;

#line 77
    float3 _S67 = get3_0(13U, p_2, kernelContext_7);
    (&(&s_2)->parts_0)->total_0 = _S67;
    (&s_2)->visLit_0 = 0.0f;
    (&s_2)->visTotal_0 = 0.0f;
    if(kernelContext_7->params_0[int(28)] != 0U)
    {

#line 81
        float3 _S68 = get3_0(16U, p_2, kernelContext_7);

        (&(&s_2)->parts_0)->directDiffuse_0 = _S68;

#line 83
        float3 _S69 = get3_0(19U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->indirectDiffuse_0 = _S69;

#line 84
        float3 _S70 = get3_0(22U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->specular_0 = _S70;

#line 85
        float3 _S71 = get3_0(25U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->transmission_0 = _S71;

#line 86
        float3 _S72 = get3_0(28U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->emission_0 = _S72;

#line 87
        float _S73 = getF_0(31U, p_2, kernelContext_7);
        (&s_2)->visLit_0 = _S73;

#line 88
        float _S74 = getF_0(32U, p_2, kernelContext_7);
        (&s_2)->visTotal_0 = _S74;

#line 81
    }

#line 91
    return s_2;
}


#line 67 "shaders/include/pt_core.slang"
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 7 "shaders/include/volume.slang"
float volF_0(uint i_2, KernelContext_0 thread* kernelContext_8)
{

#line 7
    return (as_type<float>((kernelContext_8->lights_0[i_2])));
}


#line 9
float3 volToGrid_0(uint h_1, float3 p_3, float w_2, KernelContext_0 thread* kernelContext_9)
{
    thread float3 g_0;

#line 11
    uint r_1 = 0U;
    for(;;)
    {

#line 12
        if(r_1 < 3U)
        {
        }
        else
        {

#line 12
            break;
        }

#line 12
        uint _S75 = r_1;
        uint _S76 = h_1 + 4U * r_1;

#line 13
        float _S77 = volF_0(_S76, kernelContext_9);

#line 13
        float _S78 = _S77 * p_3.x;

#line 13
        float _S79 = volF_0(_S76 + 1U, kernelContext_9);

#line 13
        float _S80 = _S78 + _S79 * p_3.y;

#line 13
        float _S81 = volF_0(_S76 + 2U, kernelContext_9);

#line 13
        float _S82 = _S80 + _S81 * p_3.z;

#line 13
        float _S83 = volF_0(_S76 + 3U, kernelContext_9);

#line 13
        g_0[_S75] = _S82 + _S83 * w_2;

#line 12
        r_1 = r_1 + 1U;

#line 12
    }

    return g_0;
}

uint3 volRes_0(uint h_2, KernelContext_0 thread* kernelContext_10)
{

#line 17
    return uint3(kernelContext_10->lights_0[h_2 + 12U], kernelContext_10->lights_0[h_2 + 13U], kernelContext_10->lights_0[h_2 + 14U]);
}


bool volInterval_0(uint h_3, float3 o_0, float3 d_0, float tMin_0, float tMax_0, float thread* t0_0, float thread* t1_0, KernelContext_0 thread* kernelContext_11)
{

#line 21
    float3 _S84 = volToGrid_0(h_3, o_0, 1.0f, kernelContext_11);

#line 21
    float3 _S85 = volToGrid_0(h_3, d_0, 0.0f, kernelContext_11);

#line 26
    float3 inv_0 = float3(1.0f)  / select(_S85, float3(9.999999960041972e-13f) , (abs(_S85)) < (float3(9.999999960041972e-13f) ));
    float3 ta_0 = (float3(-0.5f)  - _S84) * inv_0;

#line 27
    uint3 _S86 = volRes_0(h_3, kernelContext_11);
    float3 tb_0 = (float3(_S86) - float3(0.5f)  - _S84) * inv_0;
    float3 _S87 = min(ta_0, tb_0);
    float3 _S88 = max(ta_0, tb_0);
    *t0_0 = max(tMin_0, max(_S87.x, max(_S87.y, _S87.z)));
    float _S89 = min(tMax_0, min(_S88.x, min(_S88.y, _S88.z)));

#line 32
    *t1_0 = _S89;
    return (*t0_0) < _S89;
}


#line 41
float volMajorantAt_0(uint base_0, uint count_0, float3 o_1, float3 d_1, float t_0, float tEnd_0, float thread* tNext_0, KernelContext_0 thread* kernelContext_12)
{

    *tNext_0 = tEnd_0;

#line 44
    uint i_3 = 0U;

#line 44
    float mu_0 = 0.0f;
    for(;;)
    {

#line 45
        if(i_3 < count_0)
        {
        }
        else
        {

#line 45
            break;
        }
        uint h_4 = base_0 + 32U * i_3;
        thread float t0_1;

#line 48
        thread float t1_1;

#line 48
        bool _S90 = volInterval_0(h_4, o_1, d_1, t_0, tEnd_0, &t0_1, &t1_1, kernelContext_12);
        if(!_S90)
        {

#line 50
            i_3 = i_3 + 1U;

#line 45
            continue;
        }

#line 51
        if(t0_1 > t_0)
        {
            *tNext_0 = min(*tNext_0, t0_1);
            i_3 = i_3 + 1U;

#line 45
            continue;
        }

#line 45
        float3 _S91 = volToGrid_0(h_4, o_1, 1.0f, kernelContext_12);

#line 45
        float3 _S92 = volToGrid_0(h_4, d_1, 0.0f, kernelContext_12);

#line 58
        float3 gd_0 = select(_S92, float3(9.999999960041972e-13f) , (abs(_S92)) < (float3(9.999999960041972e-13f) ));

        float3 g_1 = _S91 + gd_0 * float3(t_0)  + gd_0 * float3((0.0010000000474974513f / length(gd_0))) ;

#line 60
        uint3 _S93 = volRes_0(h_4, kernelContext_12);

#line 60
        uint3 _S94 = uint3(8U) ;

#line 60
        uint3 _S95 = uint3(1U) ;

        uint3 nb_0 = (_S93 + _S94 - _S95) / _S94;

#line 62
        float3 _S96 = float3(0.5f) ;
        uint3 _S97 = min(uint3(max((g_1 + _S96) / float3(8.0f) , float3(0.0f) )), nb_0 - _S95);


        float3 inv_1 = float3(1.0f)  / gd_0;
        float3 _S98 = max((float3(_S97 * _S94) - _S96 - _S91) * inv_1, (float3(min((_S97 + _S95) * _S94, _S93)) - _S96 - _S91) * inv_1);
        *tNext_0 = min(*tNext_0, max(min(_S98.x, min(_S98.y, _S98.z)), t_0));

#line 68
        float _S99 = volF_0(kernelContext_12->lights_0[h_4 + 29U] + _S97.x + nb_0.x * (_S97.y + nb_0.y * _S97.z), kernelContext_12);

#line 68
        mu_0 = mu_0 + _S99;

#line 45
        i_3 = i_3 + 1U;

#line 45
    }

#line 71
    return mu_0;
}


float volGrid_0(uint off_0, uint3 res_0, float3 g_2, uint stride_0, uint c_0, KernelContext_0 thread* kernelContext_13)
{

#line 75
    uint3 _S100 = uint3(1U) ;

    uint3 _S101 = res_0 - _S100;

#line 77
    float3 _S102 = clamp(g_2, float3(0.0f) , float3(_S101));
    uint3 _S103 = min(uint3(_S102), _S101);
    uint3 _S104 = min(_S103 + _S100, _S101);
    float3 f_2 = _S102 - float3(_S103);
    uint sy_0 = res_0.x;
    uint sz_0 = sy_0 * res_0.y;
    uint _S105 = _S103.x;

#line 83
    uint _S106 = _S103.y * sy_0;

#line 83
    uint _S107 = _S105 + _S106;

#line 83
    uint _S108 = _S103.z * sz_0;

#line 83
    float _S109 = volF_0(off_0 + stride_0 * (_S107 + _S108) + c_0, kernelContext_13);

#line 83
    uint _S110 = _S104.x;

#line 83
    uint _S111 = _S110 + _S106;

#line 83
    float _S112 = volF_0(off_0 + stride_0 * (_S111 + _S108) + c_0, kernelContext_13);

#line 83
    float _S113 = f_2.x;

#line 83
    float c00_0 = mix(_S109, _S112, _S113);
    uint _S114 = _S104.y * sy_0;

#line 84
    uint _S115 = _S105 + _S114;

#line 84
    float _S116 = volF_0(off_0 + stride_0 * (_S115 + _S108) + c_0, kernelContext_13);

#line 84
    uint _S117 = _S110 + _S114;

#line 84
    float _S118 = volF_0(off_0 + stride_0 * (_S117 + _S108) + c_0, kernelContext_13);

#line 84
    float c10_0 = mix(_S116, _S118, _S113);
    uint _S119 = _S104.z * sz_0;

#line 85
    float _S120 = volF_0(off_0 + stride_0 * (_S107 + _S119) + c_0, kernelContext_13);

#line 85
    float _S121 = volF_0(off_0 + stride_0 * (_S111 + _S119) + c_0, kernelContext_13);

#line 85
    float c01_0 = mix(_S120, _S121, _S113);

#line 85
    float _S122 = volF_0(off_0 + stride_0 * (_S115 + _S119) + c_0, kernelContext_13);

#line 85
    float _S123 = volF_0(off_0 + stride_0 * (_S117 + _S119) + c_0, kernelContext_13);

    float _S124 = f_2.y;

#line 87
    return mix(mix(c00_0, c10_0, _S124), mix(c01_0, mix(_S122, _S123, _S113), _S124), f_2.z);
}


#line 100
float avg3_0(float3 v_1)
{

#line 100
    return (v_1.x + v_1.y + v_1.z) * 0.3333333432674408f;
}


#line 91
struct VolPoint_0
{
    float3 sigS_0;
    float3 sigA_0;
    float3 emit_0;
    float gW_0;
    float sW_0;
};



VolPoint_0 volAt_0(uint base_1, uint count_1, float3 p_4, bool withEmission_0, KernelContext_0 thread* kernelContext_14)
{
    float3 _S125 = float3(0.0f) ;

#line 104
    thread VolPoint_0 v_2;

#line 104
    (&v_2)->sigS_0 = _S125;

#line 104
    (&v_2)->sigA_0 = _S125;

#line 104
    (&v_2)->emit_0 = _S125;

#line 104
    (&v_2)->gW_0 = 0.0f;

#line 104
    (&v_2)->sW_0 = 0.0f;

#line 104
    uint i_4 = 0U;
    for(;;)
    {

#line 105
        if(i_4 < count_1)
        {
        }
        else
        {

#line 105
            break;
        }
        uint h_5 = base_1 + 32U * i_4;

#line 107
        float3 _S126 = volToGrid_0(h_5, p_4, 1.0f, kernelContext_14);

#line 107
        uint3 _S127 = volRes_0(h_5, kernelContext_14);

#line 107
        bool _S128;


        if(any(_S126 < (float3(-0.5f) )))
        {

#line 110
            _S128 = true;

#line 110
        }
        else
        {

#line 110
            _S128 = any(_S126 > (float3(_S127) - float3(0.5f) ));

#line 110
        }

#line 110
        if(_S128)
        {

#line 111
            i_4 = i_4 + 1U;

#line 105
            continue;
        }

#line 105
        float _S129 = volGrid_0(kernelContext_14->lights_0[h_5 + 15U], _S127, _S126, 1U, 0U, kernelContext_14);

#line 105
        float _S130 = volF_0(h_5 + 18U, kernelContext_14);

#line 105
        float _S131 = volF_0(h_5 + 19U, kernelContext_14);

#line 105
        float _S132 = volF_0(h_5 + 20U, kernelContext_14);

#line 105
        float3 _S133 = float3(_S129) ;

#line 113
        float3 sS_0 = _S133 * float3(_S130, _S131, _S132);
        (&v_2)->sigS_0 = (&v_2)->sigS_0 + sS_0;

#line 114
        float _S134 = volF_0(h_5 + 21U, kernelContext_14);

#line 114
        float _S135 = volF_0(h_5 + 22U, kernelContext_14);

#line 114
        float _S136 = volF_0(h_5 + 23U, kernelContext_14);
        (&v_2)->sigA_0 = (&v_2)->sigA_0 + _S133 * float3(_S134, _S135, _S136);
        float _S137 = avg3_0(sS_0);

#line 116
        float _S138 = volF_0(h_5 + 24U, kernelContext_14);

#line 116
        (&v_2)->gW_0 = (&v_2)->gW_0 + _S137 * _S138;
        (&v_2)->sW_0 = (&v_2)->sW_0 + _S137;
        if(!withEmission_0)
        {

#line 119
            i_4 = i_4 + 1U;

#line 105
            continue;
        }

#line 120
        uint _S139 = h_5 + 16U;

#line 120
        if(kernelContext_14->lights_0[_S139] != 0U)
        {

#line 120
            float _S140 = volF_0(h_5 + 27U, kernelContext_14);

#line 120
            float _S141 = volGrid_0(kernelContext_14->lights_0[_S139] - 1U, _S127, _S126, 1U, 0U, kernelContext_14);


            float x_1 = clamp(_S141 / max(_S140, 9.99999968265522539e-21f), 0.0f, 1.0f) * 63.0f;
            uint _S142 = min(uint(x_1), 62U);
            uint tb_1 = kernelContext_14->lights_0[h_5 + 26U] - 1U + 3U * _S142;

#line 125
            float _S143 = volF_0(tb_1, kernelContext_14);

#line 125
            float _S144 = volF_0(tb_1 + 1U, kernelContext_14);

#line 125
            float _S145 = volF_0(tb_1 + 2U, kernelContext_14);
            float3 a_0 = float3(_S143, _S144, _S145);

#line 126
            float _S146 = volF_0(tb_1 + 3U, kernelContext_14);

#line 126
            float _S147 = volF_0(tb_1 + 4U, kernelContext_14);

#line 126
            float _S148 = volF_0(tb_1 + 5U, kernelContext_14);

            (&v_2)->emit_0 = (&v_2)->emit_0 + mix(a_0, float3(_S146, _S147, _S148), float3((x_1 - float(_S142))) );

#line 120
        }

#line 130
        uint _S149 = h_5 + 17U;

#line 130
        if(kernelContext_14->lights_0[_S149] != 0U)
        {
            uint eo_0 = kernelContext_14->lights_0[_S149] - 1U;

#line 132
            float _S150 = volF_0(h_5 + 28U, kernelContext_14);

#line 132
            float _S151 = volGrid_0(eo_0, _S127, _S126, 3U, 0U, kernelContext_14);

#line 132
            float _S152 = volGrid_0(eo_0, _S127, _S126, 3U, 1U, kernelContext_14);

#line 132
            float _S153 = volGrid_0(eo_0, _S127, _S126, 3U, 2U, kernelContext_14);
            (&v_2)->emit_0 = (&v_2)->emit_0 + float3(_S150)  * float3(_S151, _S152, _S153);

#line 130
        }

#line 105
        i_4 = i_4 + 1U;

#line 105
    }

#line 136
    return v_2;
}


#line 104 "shaders/include/pt_core.slang"
float3 clampIndirect_0(uint depth_2, float3 c_1, KernelContext_0 thread* kernelContext_15)
{
    float limit_0 = (as_type<float>((kernelContext_15->params_0[int(83)])));

#line 106
    bool _S154;
    if(depth_2 > 0U)
    {

#line 107
        _S154 = limit_0 > 0.0f;

#line 107
    }
    else
    {

#line 107
        _S154 = false;

#line 107
    }

#line 107
    float3 _S155;

#line 107
    if(_S154)
    {
        float _S156 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S156 > limit_0)
        {

#line 110
            _S155 = c_1 * float3((limit_0 / _S156)) ;

#line 110
        }
        else
        {

#line 110
            _S155 = c_1;

#line 110
        }

#line 107
    }
    else
    {

#line 107
        _S155 = c_1;

#line 107
    }

#line 113
    return _S155;
}


#line 563
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_2)
{
    if(depth_3 == 0U)
    {

#line 566
        this_1->emission_0 = this_1->emission_0 + c_2;

#line 565
    }
    else
    {

#line 567
        if(cls_1 == 0U)
        {

#line 568
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_2;

#line 567
        }
        else
        {

#line 569
            if(cls_1 == 1U)
            {

#line 570
                this_1->specular_0 = this_1->specular_0 + c_2;

#line 569
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_2;

#line 569
            }

#line 567
        }

#line 565
    }

#line 573
    return;
}


#line 534
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_3, KernelContext_0 thread* kernelContext_16)
{

#line 534
    float3 _S157 = clampIndirect_0(depth_4, c_3, kernelContext_16);


    this_2->total_0 = this_2->total_0 + _S157;
    if(lightingCompiled_0)
    {

#line 539
        Parts_file_0(this_2, depth_4, cls_2, _S157);

#line 538
    }

    return;
}


#line 662
uint volFreeFlight_0(float3 o_2, float3 d_2, float tEnd_1, uint depth_5, uint cls_3, Rng_0 thread* rng_2, float3 thread* thr_1, Parts_0 thread* parts_1, float thread* tS_0, float thread* g_3, KernelContext_0 thread* kernelContext_17)
{
    *tS_0 = 0.0f;
    *g_3 = 0.0f;

#line 665
    uint k_0 = 0U;

#line 665
    float t_1 = 0.0f;

    for(;;)
    {

#line 667
        if(k_0 < 4096U)
        {
        }
        else
        {

#line 667
            break;
        }
        thread float tNext_1;

#line 669
        float _S158 = volMajorantAt_0(kernelContext_17->params_0[int(100)], kernelContext_17->params_0[int(101)], o_2, d_2, t_1, tEnd_1, &tNext_1, kernelContext_17);

#line 669
        float step_0;

        if(_S158 > 0.0f)
        {

#line 671
            float _S159 = Rng_next_0(rng_2);

#line 671
            step_0 = - log(1.0f - _S159) / _S158;

#line 671
        }
        else
        {

#line 671
            step_0 = 1.00000001504746622e+30f;

#line 671
        }
        float _S160 = t_1 + step_0;

#line 672
        if(_S160 >= tNext_1)
        {
            float t_2 = tNext_1;
            if(tNext_1 >= tEnd_1)
            {

#line 676
                return 0U;
            }

#line 676
            t_1 = t_2;
            k_0 = k_0 + 1U;

#line 667
            continue;
        }

#line 667
        VolPoint_0 _S161 = volAt_0(kernelContext_17->params_0[int(100)], kernelContext_17->params_0[int(101)], o_2 + d_2 * float3(_S160) , true, kernelContext_17);

#line 681
        if(any((_S161.emit_0) > (float3(0.0f) )))
        {

#line 681
            Parts_add_0(parts_1, depth_5, cls_3, *thr_1 * _S161.emit_0 / float3(_S158) , kernelContext_17);

#line 681
        }

        float pA_0 = avg3_0(_S161.sigA_0) / _S158;
        float pS_0 = avg3_0(_S161.sigS_0) / _S158;
        float u_1 = Rng_next_0(rng_2);
        if(u_1 < pA_0)
        {

#line 687
            return 2U;
        }

#line 688
        if(u_1 < (pA_0 + pS_0))
        {
            *thr_1 = *thr_1 * (_S161.sigS_0 / float3((pS_0 * _S158)) );
            *tS_0 = _S160;
            if((_S161.sW_0) > 0.0f)
            {

#line 692
                t_1 = _S161.gW_0 / _S161.sW_0;

#line 692
            }
            else
            {

#line 692
                t_1 = 0.0f;

#line 692
            }

#line 692
            *g_3 = t_1;
            return 1U;
        }
        *thr_1 = *thr_1 * (max(float3(_S158)  - _S161.sigS_0 - _S161.sigA_0, float3(0.0f) ) / float3((_S158 * max(1.0f - pA_0 - pS_0, 9.99999997475242708e-07f))) );

#line 695
        t_1 = _S160;

#line 667
        k_0 = k_0 + 1U;

#line 667
    }

#line 697
    return 0U;
}


#line 59
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1124
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 1124
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1511
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_18)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_18->params_0[int(6)] & 1U);
    float _S162 = (as_type<float>((0U)));

#line 1514
    *(kernelContext_18->restir_0+(co_0 + 14U)) = _S162;
    *(kernelContext_18->restir_0+(co_0 + 27U)) = _S162;
    return;
}


#line 277
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_19)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_19->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_19->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_19->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_19->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_19->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_19->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_19->lights_0[po_0]))), (as_type<float>((kernelContext_19->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_19->lights_0[po_0 + 2U])))))));

#line 283
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 284
        ph_1 = ph_0 + 360.0f;

#line 284
    }
    else
    {

#line 284
        ph_1 = ph_0;

#line 284
    }

    uint _S163 = min(uint(th_0), 179U);
    uint _S164 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S163);

    uint t_3 = po_0 + 9U;
    uint _S165 = t_3 + _S164 * 181U + _S163;
    uint _S166 = t_3 + (_S164 + 1U) * 181U + _S163;
    return mix(mix((as_type<float>((kernelContext_19->lights_0[_S165]))), (as_type<float>((kernelContext_19->lights_0[_S165 + 1U]))), ft_0), mix((as_type<float>((kernelContext_19->lights_0[_S166]))), (as_type<float>((kernelContext_19->lights_0[_S166 + 1U]))), ft_0), ph_1 - float(_S164));
}


#line 751
float3 deltaLight_0(uint o_3, float3 p_5, float3 thread* wi_0, float thread* dist_0, KernelContext_0 thread* kernelContext_20)
{
    float3 col_0 = float3((as_type<float>((kernelContext_20->lights_0[o_3 + 1U]))), (as_type<float>((kernelContext_20->lights_0[o_3 + 2U]))), (as_type<float>((kernelContext_20->lights_0[o_3 + 3U])))) * float3((as_type<float>((kernelContext_20->lights_0[o_3 + 4U])))) ;
    float3 vec_0 = float3((as_type<float>((kernelContext_20->lights_0[o_3 + 5U]))), (as_type<float>((kernelContext_20->lights_0[o_3 + 6U]))), (as_type<float>((kernelContext_20->lights_0[o_3 + 7U]))));

#line 754
    bool _S167;
    if(kernelContext_20->lights_0[o_3] == 1U)
    {

#line 755
        _S167 = true;

#line 755
    }
    else
    {

#line 755
        _S167 = kernelContext_20->lights_0[o_3] == 3U;

#line 755
    }

#line 755
    if(_S167)
    {
        *wi_0 = - normalize(vec_0);
        *dist_0 = 1.00000001504746622e+30f;
        return col_0;
    }
    float3 toL_0 = vec_0 - p_5;
    float d2_0 = dot(toL_0, toL_0);
    float _S168 = sqrt(d2_0);

#line 763
    *dist_0 = _S168;
    *wi_0 = toL_0 / float3(_S168) ;
    float3 li_0 = col_0 / float3(d2_0) ;
    uint _S169 = o_3 + 15U;

#line 766
    float3 li_1;

#line 766
    if(kernelContext_20->lights_0[_S169] != 0U)
    {

#line 766
        float _S170 = iesFactor_0(kernelContext_20->lights_0[_S169] - 1U, - *wi_0, kernelContext_20);

#line 766
        li_1 = li_0 * float3(_S170) ;

#line 766
    }
    else
    {

#line 766
        li_1 = li_0;

#line 766
    }

    if(kernelContext_20->lights_0[o_3] == 2U)
    {

        float att_0 = saturate(dot(float3((as_type<float>((kernelContext_20->lights_0[o_3 + 8U]))), (as_type<float>((kernelContext_20->lights_0[o_3 + 9U]))), (as_type<float>((kernelContext_20->lights_0[o_3 + 10U])))), - *wi_0) * (as_type<float>((kernelContext_20->lights_0[o_3 + 11U]))) + (as_type<float>((kernelContext_20->lights_0[o_3 + 12U]))));

#line 771
        li_1 = li_1 * float3((att_0 * att_0)) ;

#line 768
    }

#line 774
    return li_1;
}


#line 376
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_21)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_21->texInfo_0[ti_0 + 1U], kernelContext_21->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_21->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_21->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 599
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_22)
{
    uint _S171 = instIdx_0 * 16U;

#line 601
    uint mi_0 = kernelContext_22->instances_0[_S171 + 2U] * 32U;
    float op_0 = kernelContext_22->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_22->materials_0[mi_0 + 23U]);

#line 603
    bool _S172;
    if(tex_1 > 0U)
    {

#line 604
        _S172 = op_0 > 0.0f;

#line 604
    }
    else
    {

#line 604
        _S172 = false;

#line 604
    }

#line 604
    float op_1;

#line 604
    if(_S172)
    {
        uint tri_0 = kernelContext_22->instances_0[_S171 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_22->instances_0[_S171];
        float2 uv0_0 = float2(kernelContext_22->uvs_0[2U * (kernelContext_22->indices_0[tri_0] + vo_0)], kernelContext_22->uvs_0[2U * (kernelContext_22->indices_0[tri_0] + vo_0) + 1U]);
        uint _S173 = tri_0 + 1U;
        uint _S174 = tri_0 + 2U;

#line 610
        float3 _S175 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_22->uvs_0[2U * (kernelContext_22->indices_0[_S173] + vo_0)], kernelContext_22->uvs_0[2U * (kernelContext_22->indices_0[_S173] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_22->uvs_0[2U * (kernelContext_22->indices_0[_S174] + vo_0)], kernelContext_22->uvs_0[2U * (kernelContext_22->indices_0[_S174] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_22);

#line 610
        op_1 = op_0 * _S175.x;

#line 604
    }
    else
    {

#line 604
        op_1 = op_0;

#line 604
    }

#line 613
    return op_1;
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 618 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_4, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_23)
{
    bool _S176 = kernelContext_23->params_0[int(81)] == 0U;

#line 620
    uint layer_0 = 0U;

#line 620
    float3 _S177 = o_4;

#line 620
    float _S178 = tmax_0;
    for(;;)
    {

#line 621
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 621
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S177;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S178;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_23->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 630
            bool _S179 = ((&q_0)->next());

#line 630
            if(_S179)
            {
            }
            else
            {

#line 630
                break;
            }

#line 630
        }
        uint _S180 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 631
        if(_S180 != 1U)
        {

#line 632
            return false;
        }

#line 633
        if(_S176)
        {

#line 634
            return true;
        }

#line 635
        uint _S181 = ((&q_0)->get_committed_instance_id());

#line 635
        uint _S182 = ((&q_0)->get_committed_primitive_id());

#line 635
        float2 _S183 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 635
        float _S184 = opacityAt_0(_S181, _S182, _S183, kernelContext_23);
        if(_S184 >= 1.0f)
        {

#line 637
            return true;
        }
        uint h_6 = (((((((as_type<uint>((_S177.x))) * 73856093U) ^ ((as_type<uint>((_S177.y))) * 19349663U)) ^ ((as_type<uint>((_S177.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_7 = (h_6 ^ (h_6 >> 16U)) * 2146121005U;

        uint h_8 = (h_7 ^ (h_7 >> 15U)) * 2221713035U;

        if((float((h_8 ^ (h_8 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S184)
        {

#line 646
            return true;
        }

#line 647
        float _S185 = ((&q_0)->get_committed_distance());

#line 647
        float adv_0 = _S185 + 9.9999997473787516e-05f;
        float3 _S186 = _S177 + d_4 * float3(adv_0) ;
        float _S187 = _S178 - adv_0;
        if(_S187 <= 0.0f)
        {

#line 651
            return false;
        }

#line 621
        layer_0 = layer_0 + 1U;

#line 621
        _S177 = _S186;

#line 621
        _S178 = _S187;

#line 621
    }

#line 653
    return true;
}


#line 141 "shaders/include/volume.slang"
float hgPhase_0(float g_4, float c_4)
{
    float _S188 = g_4 * g_4;

#line 143
    float den_0 = 1.0f + _S188 - 2.0f * g_4 * c_4;
    return (1.0f - _S188) / (12.566370964050293f * den_0 * sqrt(max(den_0, 9.999999960041972e-13f)));
}


#line 702 "shaders/include/pt_core.slang"
float3 volTr_0(float3 o_5, float3 d_5, float tEnd_2, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_24)
{
    if(kernelContext_24->params_0[int(101)] == 0U)
    {

#line 705
        return float3(1.0f) ;
    }

#line 706
    float3 _S189 = float3(1.0f) ;

#line 706
    uint k_1 = 0U;

#line 706
    float t_4 = 0.0f;

#line 706
    float3 tr_0 = _S189;

    for(;;)
    {

#line 708
        if(k_1 < 4096U)
        {
        }
        else
        {

#line 708
            break;
        }
        thread float tNext_2;

#line 710
        float _S190 = volMajorantAt_0(kernelContext_24->params_0[int(100)], kernelContext_24->params_0[int(101)], o_5, d_5, t_4, tEnd_2, &tNext_2, kernelContext_24);

#line 710
        float step_1;

        if(_S190 > 0.0f)
        {

#line 712
            float _S191 = Rng_next_0(rng_3);

#line 712
            step_1 = - log(1.0f - _S191) / _S190;

#line 712
        }
        else
        {

#line 712
            step_1 = 1.00000001504746622e+30f;

#line 712
        }
        float _S192 = t_4 + step_1;

#line 713
        if(_S192 >= tNext_2)
        {
            float t_5 = tNext_2;
            if(tNext_2 >= tEnd_2)
            {

#line 717
                break;
            }

#line 717
            t_4 = t_5;
            k_1 = k_1 + 1U;

#line 708
            continue;
        }

#line 708
        VolPoint_0 _S193 = volAt_0(kernelContext_24->params_0[int(100)], kernelContext_24->params_0[int(101)], o_5 + d_5 * float3(_S192) , false, kernelContext_24);

#line 722
        float3 _S194 = float3(0.0f) ;

#line 722
        float3 tr_1 = tr_0 * max(_S189 - (_S193.sigS_0 + _S193.sigA_0) / float3(_S190) , _S194);
        float _S195 = max(tr_1.x, max(tr_1.y, tr_1.z));

#line 723
        float3 tr_2;
        if(_S195 < 0.20000000298023224f)
        {
            float _S196 = Rng_next_0(rng_3);

#line 726
            if(_S196 >= _S195)
            {

#line 727
                return _S194;
            }

#line 727
            tr_2 = tr_1 / float3(_S195) ;

#line 724
        }
        else
        {

#line 724
            tr_2 = tr_1;

#line 724
        }

#line 724
        t_4 = _S192;

#line 724
        tr_0 = tr_2;

#line 708
        k_1 = k_1 + 1U;

#line 708
    }

#line 731
    return tr_0;
}


#line 543
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_6, uint cls_4, float3 c_5, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_25)
{
    if(depth_6 > 0U)
    {

#line 545
        float3 _S197 = clampIndirect_0(depth_6, c_5, kernelContext_25);


        this_3->total_0 = this_3->total_0 + _S197;
        if(lightingCompiled_0)
        {

#line 550
            Parts_file_0(this_3, depth_6, cls_4, _S197);

#line 549
        }

#line 545
    }
    else
    {

#line 554
        this_3->total_0 = this_3->total_0 + c_5;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 555
        }

#line 545
    }

#line 561
    return;
}


#line 352
uint sampleAlias_0(float device* table_0, uint base_2, uint n_0, float u_2)
{
    float x_2 = u_2 * float(n_0);
    uint _S198 = min(uint(x_2), n_0 - 1U);

    uint _S199 = base_2 + 2U * _S198;

#line 357
    uint _S200;

#line 357
    if((x_2 - float(_S198)) < table_0[_S199])
    {

#line 357
        _S200 = _S198;

#line 357
    }
    else
    {

#line 357
        _S200 = (as_type<uint>((table_0[_S199 + 1U])));

#line 357
    }

#line 357
    return _S200;
}


#line 319
float3 envTexel_0(uint i_5, uint j_0, KernelContext_0 thread* kernelContext_26)
{
    uint o_6 = 3U * (j_0 * kernelContext_26->params_0[int(24)] + i_5);
    return float3(kernelContext_26->envPixels_0[o_6], kernelContext_26->envPixels_0[o_6 + 1U], kernelContext_26->envPixels_0[o_6 + 2U]);
}


#line 259
float lum_0(float3 c_6)
{

#line 259
    return dot(c_6, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 360
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_27)
{
    uint w_3 = kernelContext_27->params_0[int(24)];
    uint h_9 = kernelContext_27->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_27->envMarginal_0, 0U, h_9, u1_0);
    uint i_6 = sampleAlias_0(kernelContext_27->envCond_0, j_1 * w_3 * 2U, w_3, u2_0);
    float phi_0 = ((float(i_6) + u3_0) / float(w_3) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_9) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 368
    float3 _S201 = envTexel_0(i_6, j_1, kernelContext_27);
    *le_0 = _S201;
    float _S202 = lum_0(_S201);

#line 370
    float _S203 = pf_0(26U, kernelContext_27);

#line 370
    *pdf_0 = _S202 * _S203;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 1521
void volumeNee_0(Parts_0 thread* parts_2, uint depth_7, uint cls_5, float3 x_3, float3 dir_1, float g_5, float3 thr_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_28)
{
    uint emitterCount_0 = kernelContext_28->params_0[int(23)];
    bool hasEnv_0 = kernelContext_28->params_0[int(24)] > 0U;

#line 1524
    float pEnv_0;
    if(hasEnv_0)
    {

#line 1525
        if(emitterCount_0 > 0U)
        {

#line 1525
            pEnv_0 = 0.5f;

#line 1525
        }
        else
        {

#line 1525
            pEnv_0 = 1.0f;

#line 1525
        }

#line 1525
    }
    else
    {

#line 1525
        pEnv_0 = 0.0f;

#line 1525
    }

#line 1525
    uint li_2 = 0U;
    for(;;)
    {

#line 1526
        if(li_2 < (kernelContext_28->params_0)[int(5)])
        {
        }
        else
        {

#line 1526
            break;
        }
        uint o_7 = li_2 * 16U;
        if(kernelContext_28->lights_0[o_7] == 3U)
        {

#line 1530
            li_2 = li_2 + 1U;

#line 1526
            continue;
        }



        thread float3 wi_1;
        thread float dist_1;

#line 1532
        float3 _S204 = deltaLight_0(o_7, x_3, &wi_1, &dist_1, kernelContext_28);

#line 1532
        bool _S205 = occluded_0(x_3, wi_1, dist_1 - 0.0010000000474974513f, kernelContext_28);

        if(!_S205)
        {
            float3 _S206 = thr_2 * float3(hgPhase_0(g_5, dot(dir_1, wi_1)))  * _S204;

#line 1536
            float3 _S207 = volTr_0(x_3, wi_1, dist_1 - 0.0010000000474974513f, rng_4, kernelContext_28);

#line 1536
            float3 c_7 = _S206 * _S207;

#line 1536
            Parts_addLight_0(parts_2, depth_7, cls_5, c_7, c_7, float3(0.0f) , kernelContext_28);

#line 1534
        }

#line 1526
        li_2 = li_2 + 1U;

#line 1526
    }

#line 1540
    float chooseLight_0 = Rng_next_0(rng_4);

#line 1540
    bool _S208;
    if(hasEnv_0)
    {

#line 1541
        _S208 = chooseLight_0 < pEnv_0;

#line 1541
    }
    else
    {

#line 1541
        _S208 = false;

#line 1541
    }

#line 1541
    if(_S208)
    {


        float _S209 = Rng_next_0(rng_4);

#line 1545
        float _S210 = Rng_next_0(rng_4);

#line 1545
        float _S211 = Rng_next_0(rng_4);

#line 1545
        float _S212 = Rng_next_0(rng_4);

#line 1543
        thread float pdfE_0;
        thread float3 leE_0;

#line 1544
        float3 _S213 = envSample_0(_S209, _S210, _S211, _S212, &pdfE_0, &leE_0, kernelContext_28);

        if(pdfE_0 > 0.0f)
        {

#line 1546
            bool _S214 = occluded_0(x_3, _S213, 1.00000001504746622e+30f, kernelContext_28);

#line 1546
            _S208 = !_S214;

#line 1546
        }
        else
        {

#line 1546
            _S208 = false;

#line 1546
        }

#line 1546
        if(_S208)
        {
            float pl_0 = pEnv_0 * pdfE_0;
            float ph_2 = hgPhase_0(g_5, dot(dir_1, _S213));
            float _S215 = pl_0 * pl_0;

#line 1550
            float3 _S216 = thr_2 * float3(ph_2)  * leE_0 / float3(pl_0)  * float3((_S215 / (_S215 + ph_2 * ph_2))) ;

#line 1550
            float3 _S217 = volTr_0(x_3, _S213, 1.00000001504746622e+30f, rng_4, kernelContext_28);

#line 1550
            float3 c_8 = _S216 * _S217;

#line 1550
            Parts_addLight_0(parts_2, depth_7, cls_5, c_8, c_8, float3(0.0f) , kernelContext_28);

#line 1546
        }

#line 1541
    }
    else
    {

#line 1554
        if(emitterCount_0 > 0U)
        {
            float ue_0 = Rng_next_0(rng_4);
            float ua_0 = Rng_next_0(rng_4);
            float ub_0 = Rng_next_0(rng_4);
            uint e_0 = sampleAlias_0(kernelContext_28->emitCdf_0, 0U, emitterCount_0, ue_0) * 16U;
            float3 a_1 = float3(kernelContext_28->emitters_0[e_0], kernelContext_28->emitters_0[e_0 + 1U], kernelContext_28->emitters_0[e_0 + 2U]);
            float3 b_0 = float3(kernelContext_28->emitters_0[e_0 + 3U], kernelContext_28->emitters_0[e_0 + 4U], kernelContext_28->emitters_0[e_0 + 5U]);
            float3 c3_0 = float3(kernelContext_28->emitters_0[e_0 + 6U], kernelContext_28->emitters_0[e_0 + 7U], kernelContext_28->emitters_0[e_0 + 8U]);
            float su_0 = sqrt(ua_0);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_0 * float3((su_0 * (1.0f - ub_0)))  + c3_0 * float3((su_0 * ub_0))  - x_3;
            float d2_1 = dot(toL_1, toL_1);
            float dist_2 = sqrt(d2_1);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosl_0 = abs(dot(normalize(cross(b_0 - a_1, c3_0 - a_1)), wi_2));
            if(cosl_0 > 9.9999997473787516e-06f)
            {

#line 1570
                bool _S218 = occluded_0(x_3, wi_2, dist_2 * 0.99900001287460327f, kernelContext_28);

#line 1570
                _S208 = !_S218;

#line 1570
            }
            else
            {

#line 1570
                _S208 = false;

#line 1570
            }

#line 1570
            if(_S208)
            {
                float pl_1 = (1.0f - pEnv_0) * kernelContext_28->emitters_0[e_0 + 13U] * d2_1 / (kernelContext_28->emitters_0[e_0 + 12U] * cosl_0);
                float ph_3 = hgPhase_0(g_5, dot(dir_1, wi_2));

                float _S219 = pl_1 * pl_1;

#line 1575
                float3 _S220 = thr_2 * float3(ph_3)  * float3(kernelContext_28->emitters_0[e_0 + 9U], kernelContext_28->emitters_0[e_0 + 10U], kernelContext_28->emitters_0[e_0 + 11U]) / float3(pl_1)  * float3((_S219 / (_S219 + ph_3 * ph_3))) ;

#line 1575
                float3 _S221 = volTr_0(x_3, wi_2, dist_2 * 0.99900001287460327f, rng_4, kernelContext_28);

#line 1575
                float3 c_9 = _S220 * _S221;

#line 1575
                Parts_addLight_0(parts_2, depth_7, cls_5, c_9, c_9, float3(0.0f) , kernelContext_28);

#line 1570
            }

#line 1554
        }

#line 1541
    }

#line 1579
    return;
}


#line 233
void basis_0(float3 n_1, float3 thread* t_6, float3 thread* b_1)
{

#line 233
    float3 a_2;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 235
        a_2 = float3(0.0f, 1.0f, 0.0f);

#line 235
    }
    else
    {

#line 235
        a_2 = float3(1.0f, 0.0f, 0.0f);

#line 235
    }
    float3 _S222 = normalize(cross(n_1, a_2));

#line 236
    *b_1 = _S222;
    *t_6 = cross(_S222, n_1);
    return;
}


#line 735
float3 sampleHg_0(float3 d_6, float g_6, float u1_1, float u2_1)
{
    float _S223 = 1.0f - 2.0f * u1_1;

#line 737
    float c_10;
    if((abs(g_6)) >= 0.0010000000474974513f)
    {
        float _S224 = g_6 * g_6;

#line 740
        float _S225 = 2.0f * g_6;

#line 740
        float s_3 = (1.0f - _S224) / (1.0f - g_6 + _S225 * u1_1);

#line 740
        c_10 = clamp((1.0f + _S224 - s_3 * s_3) / _S225, -1.0f, 1.0f);

#line 738
    }
    else
    {

#line 738
        c_10 = _S223;

#line 738
    }

#line 743
    float sn_0 = sqrt(max(0.0f, 1.0f - c_10 * c_10));
    float phi_1 = 6.2831854820251465f * u2_1;
    thread float3 t_7;

#line 745
    thread float3 b_2;
    basis_0(d_6, &t_7, &b_2);
    return normalize(float3((sn_0 * cos(phi_1)))  * t_7 + float3((sn_0 * sin(phi_1)))  * b_2 + float3(c_10)  * d_6);
}


#line 326
void envCoords_0(float3 d_7, uint thread* i_7, uint thread* j_2, KernelContext_0 thread* kernelContext_29)
{
    uint w_4 = kernelContext_29->params_0[int(24)];
    uint h_10 = kernelContext_29->params_0[int(25)];

    float v_3 = acos(clamp(d_7.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_7 = min(uint((atan2(d_7.x, - d_7.z) * 0.15915493667125702f + 0.5f) * float(w_4)), w_4 - 1U);
    *j_2 = min(uint(v_3 * float(h_10)), h_10 - 1U);
    return;
}


#line 345
float envPdf_0(float3 d_8, KernelContext_0 thread* kernelContext_30)
{
    thread uint i_8;

#line 347
    thread uint j_3;

#line 347
    envCoords_0(d_8, &i_8, &j_3, kernelContext_30);

#line 347
    float3 _S226 = envTexel_0(i_8, j_3, kernelContext_30);

    float _S227 = lum_0(_S226);

#line 349
    float _S228 = pf_0(26U, kernelContext_30);

#line 349
    return _S227 * _S228;
}


#line 336
float3 envRadiance_0(float3 d_9, KernelContext_0 thread* kernelContext_31)
{
    thread uint i_9;

#line 338
    thread uint j_4;

#line 338
    envCoords_0(d_9, &i_9, &j_4, kernelContext_31);

#line 338
    float3 _S229 = envTexel_0(i_9, j_4, kernelContext_31);

    return _S229;
}


#line 132
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 146
InstXform_0 loadInstXform_0(uint base_3, KernelContext_0 thread* kernelContext_32)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_32->instances_0[base_3]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 1U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 2U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_32->instances_0[base_3 + 4U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 5U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 6U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_32->instances_0[base_3 + 8U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 9U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 10U]))), (as_type<float>((kernelContext_32->instances_0[base_3 + 11U]))));
    return xf_0;
}


#line 130
float3 vertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_33)
{

#line 130
    uint _S230 = 3U * v_4;

#line 130
    return float3(kernelContext_33->positions_0[_S230], kernelContext_33->positions_0[_S230 + 1U], kernelContext_33->positions_0[_S230 + 2U]);
}


#line 155
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_6)
{
    return float3(dot(xf_1->r0_0.xyz, p_6) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_6) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_6) + xf_1->r2_0.w);
}


#line 64
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 1125
uint restirScratch_0(uint pixel_2)
{

#line 1125
    return pixel_2 * 80U + 56U;
}


#line 191
float3 vertexNormal_0(uint v_5, KernelContext_0 thread* kernelContext_34)
{

#line 191
    uint _S231 = 3U * v_5;

#line 191
    return float3(kernelContext_34->vnormals_0[_S231], kernelContext_34->vnormals_0[_S231 + 1U], kernelContext_34->vnormals_0[_S231 + 2U]);
}


#line 139
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 163
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S232 = xf_2->r1_0.xyz;

#line 165
    float3 _S233 = xf_2->r2_0.xyz;

#line 165
    float3 c0_1 = cross(_S232, _S233);
    float3 _S234 = xf_2->r0_0.xyz;

#line 166
    float s_4;

#line 166
    if((dot(_S234, c0_1)) < 0.0f)
    {

#line 166
        s_4 = -1.0f;

#line 166
    }
    else
    {

#line 166
        s_4 = 1.0f;

#line 166
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_4)  * c0_1;
    (&nx_0)->c1_0 = float3(s_4)  * cross(_S233, _S234);
    (&nx_0)->c2_0 = float3(s_4)  * cross(_S234, _S232);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_2)
{
    return float3(dot(nx_1->c0_0, n_2), dot(nx_1->c1_0, n_2), dot(nx_1->c2_0, n_2));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_10, float3 n_3)
{
    float l_0 = dot(n_3, n_3);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S235 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_10, _S235), 0.0f))  * _S235;
}

float3 shadingPointOffset_0(float3 p_7, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S236 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S237 = float3(b1_0) ;

#line 20
    float3 _S238 = float3(b2_0) ;

#line 20
    float s_5;



    if((dot(_S236 * n0_0 + _S237 * n1_0 + _S238 * n2_0, ng_0)) < 0.0f)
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
    return p_7 + _S236 * terminatorLift_0(p_7 - p0_0, float3(s_5)  * n0_0) + _S237 * terminatorLift_0(p_7 - p1_0, float3(s_5)  * n1_0) + _S238 * terminatorLift_0(p_7 - p2_0, float3(s_5)  * n2_0);
}


#line 273 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_35)
{

#line 273
    return kernelContext_35->lights_0[kernelContext_35->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 272
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_36)
{

#line 272
    return kernelContext_36->lights_0[kernelContext_36->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 222
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 226
        return 1.0f;
    }

#line 227
    float cost_0 = sqrt(1.0f - s2_0);
    float _S239 = eta_0 * cost_0;

#line 228
    float rs_0 = (cosi_0 - _S239) / (cosi_0 + _S239);
    float _S240 = eta_0 * cosi_0;

#line 229
    float rp_0 = (_S240 - cost_0) / (_S240 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 270
float albedoAt_0(uint i_10, KernelContext_0 thread* kernelContext_37)
{

#line 270
    return (as_type<float>((kernelContext_37->lights_0[kernelContext_37->params_0[int(5)] * 16U + i_10])));
}


#line 438
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_38)
{
    float x_4 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S241 = min(uint(x_4), 14U);
    uint _S242 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S243 = x_4 - float(_S241);
    float _S244 = y_0 - float(_S242);
    float fz_0 = z_0 - float(z0_0);

#line 448
    uint k_2;
    if(outside_0)
    {

#line 449
        k_2 = 0U;

#line 449
    }
    else
    {

#line 449
        k_2 = 9U;

#line 449
    }

#line 449
    uint _S245 = k_2 * 16U * 16U;
    thread array<float, int(2)> c_11;

#line 450
    k_2 = 0U;
    for(;;)
    {

#line 451
        if(k_2 < 2U)
        {
        }
        else
        {

#line 451
            break;
        }

        uint _S246 = 1280U + (_S245 + ((z0_0 + k_2) * 16U + _S242) * 16U + _S241);

#line 454
        float _S247 = albedoAt_0(_S246, kernelContext_38);

#line 454
        float _S248 = albedoAt_0(_S246 + 1U, kernelContext_38);

#line 454
        float a_3 = mix(_S247, _S248, _S243);
        uint _S249 = _S246 + 16U;

#line 455
        float _S250 = albedoAt_0(_S249, kernelContext_38);

#line 455
        float _S251 = albedoAt_0(_S249 + 1U, kernelContext_38);
        c_11[k_2] = mix(a_3, mix(_S250, _S251, _S243), _S244);

#line 451
        k_2 = k_2 + 1U;

#line 451
    }

#line 458
    return mix(c_11[int(0)], c_11[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_39)
{
    float x_5 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S252 = min(uint(x_5), 14U);
    uint _S253 = min(uint(y_1), 14U);
    float fx_0 = x_5 - float(_S252);
    float fy_0 = y_1 - float(_S253);
    uint _S254 = 1024U + _S253 * 16U + _S252;

#line 470
    float _S255 = albedoAt_0(_S254, kernelContext_39);

#line 470
    float _S256 = albedoAt_0(_S254 + 1U, kernelContext_39);

#line 470
    float a_4 = mix(_S255, _S256, fx_0);
    uint _S257 = 1024U + (_S253 + 1U) * 16U + _S252;

#line 471
    float _S258 = albedoAt_0(_S257, kernelContext_39);

#line 471
    float _S259 = albedoAt_0(_S257 + 1U, kernelContext_39);
    return mix(a_4, mix(_S258, _S259, fx_0), fy_0);
}


#line 193
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_3 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_3 * cos(phi_2), r_3 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 179
float3 transformPoint_0(uint base_4, float3 p_8, KernelContext_0 thread* kernelContext_40)
{

#line 179
    InstXform_0 _S260 = loadInstXform_0(base_4, kernelContext_40);

#line 179
    thread InstXform_0 _S261 = _S260;

#line 179
    float3 _S262 = xformPoint_0(&_S261, p_8);

    return _S262;
}


#line 901
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_41)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_41->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_41->instances_0[inst_2];
    uint _S263 = inst_2 + 4U;

#line 906
    float3 _S264 = vertexPos_0(kernelContext_41->indices_0[tri_1] + vo_1, kernelContext_41);

#line 906
    float3 _S265 = transformPoint_0(_S263, _S264, kernelContext_41);

#line 906
    float3 _S266 = vertexPos_0(kernelContext_41->indices_0[tri_1 + 1U] + vo_1, kernelContext_41);

#line 906
    float3 _S267 = transformPoint_0(_S263, _S266, kernelContext_41);

#line 906
    float3 _S268 = vertexPos_0(kernelContext_41->indices_0[tri_1 + 2U] + vo_1, kernelContext_41);

#line 906
    float3 _S269 = transformPoint_0(_S263, _S268, kernelContext_41);


    float3 c_12 = cross(_S267 - _S265, _S269 - _S265);
    float l2_0 = dot(c_12, c_12);

#line 910
    float3 _S270;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 911
        _S270 = c_12 * float3(rsqrt(l2_0)) ;

#line 911
    }
    else
    {

#line 911
        _S270 = float3(0.0f, 1.0f, 0.0f);

#line 911
    }

#line 911
    return _S270;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_1, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_42)
{

#line 929
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 932
    uint hop_0 = 0U;

#line 932
    float walked_0 = 0.0f;
    for(;;)
    {

#line 933
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 933
            break;
        }
        float rem_0 = tMax_1 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 937
            return false;
        }

#line 938
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_42->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 945
            bool _S271 = ((&q_1)->next());

#line 945
            if(_S271)
            {
            }
            else
            {

#line 945
                break;
            }

#line 945
        }
        uint _S272 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 946
        if(_S272 != 1U)
        {

#line 947
            return false;
        }

#line 948
        float dt_0 = ((&q_1)->get_committed_distance());
        uint _S273 = ((&q_1)->get_committed_instance_id());

#line 949
        if(_S273 == targetInst_0)
        {
            uint prim_1 = ((&q_1)->get_committed_primitive_id());

#line 951
            float3 _S274 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_42);

            if((dot(rd_0, _S274)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S274;
                *exitPrim_0 = prim_1;
                float2 _S275 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 958
                *exitBary_0 = _S275;
                return true;
            }

#line 949
        }

#line 962
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 933
        hop_0 = hop_0 + 1U;

#line 933
        walked_0 = walked_1;

#line 933
    }

#line 964
    return false;
}


#line 186
float3 transformNormal_0(uint base_5, float3 n_4, KernelContext_0 thread* kernelContext_43)
{

#line 186
    InstXform_0 _S276 = loadInstXform_0(base_5, kernelContext_43);

#line 186
    thread InstXform_0 _S277 = _S276;

#line 186
    NormalXform_0 _S278 = makeNormalXform_0(&_S277);

#line 186
    thread NormalXform_0 _S279 = _S278;

#line 186
    float3 _S280 = xformNormal_0(&_S279, n_4);

    return _S280;
}


#line 969
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_44)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_44->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_44->instances_0[inst_3];
    uint i0_0 = kernelContext_44->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_44->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_44->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 979
    float3 _S281 = vertexNormal_0(i0_0, kernelContext_44);
    float3 _S282 = float3(b0_0)  * _S281;

#line 980
    float3 _S283 = vertexNormal_0(i1_0, kernelContext_44);

#line 980
    float3 _S284 = _S282 + float3(b1_1)  * _S283;

#line 980
    float3 _S285 = vertexNormal_0(i2_0, kernelContext_44);

#line 980
    float3 nsObj_0 = _S284 + float3(b2_1)  * _S285;

#line 980
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 982
        float3 _S286 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_44);

        float3 ns_1 = normalize(_S286);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 985
            ns_0 = - ns_1;

#line 985
        }
        else
        {

#line 985
            ns_0 = ns_1;

#line 985
        }

#line 982
    }
    else
    {

#line 982
        ns_0 = ngOut_0;

#line 982
    }

#line 988
    uint mi_1 = kernelContext_44->instances_0[inst_3 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_44->materials_0[mi_1 + 13U]);

#line 989
    bool _S287;
    if(texNm_0 > 0U)
    {

#line 990
        _S287 = bumpWeight_0 > 0.0099999997764825821f;

#line 990
    }
    else
    {

#line 990
        _S287 = false;

#line 990
    }

#line 990
    if(_S287)
    {
        uint _S288 = inst_3 + 4U;

#line 992
        float3 _S289 = vertexPos_0(i0_0, kernelContext_44);

#line 992
        float3 _S290 = transformPoint_0(_S288, _S289, kernelContext_44);

#line 992
        float3 _S291 = vertexPos_0(i1_0, kernelContext_44);

#line 992
        float3 _S292 = transformPoint_0(_S288, _S291, kernelContext_44);

#line 992
        float3 _S293 = vertexPos_0(i2_0, kernelContext_44);

#line 992
        float3 _S294 = transformPoint_0(_S288, _S293, kernelContext_44);


        float3 e1_0 = _S292 - _S290;
        float3 e2_0 = _S294 - _S290;
        uint _S295 = 2U * i0_0;

#line 997
        float2 uv0_1 = float2(kernelContext_44->uvs_0[_S295], kernelContext_44->uvs_0[_S295 + 1U]);
        uint _S296 = 2U * i1_0;
        uint _S297 = 2U * i2_0;
        float2 _S298 = float2(kernelContext_44->uvs_0[_S296], kernelContext_44->uvs_0[_S296 + 1U]) - uv0_1;

#line 1000
        float2 _S299 = float2(kernelContext_44->uvs_0[_S297], kernelContext_44->uvs_0[_S297 + 1U]) - uv0_1;

#line 1000
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S298 + float2(b2_1)  * _S299;


        float _S300 = _S298.x;

#line 1003
        float _S301 = _S299.y;

#line 1003
        float _S302 = _S299.x;

#line 1003
        float _S303 = _S298.y;

#line 1003
        float det_0 = _S300 * _S301 - _S302 * _S303;

#line 1003
        float3 _S304 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S301)  - e2_0 * float3(_S303) ) / _S304;
        float3 dPdv_0 = (e2_0 * float3(_S300)  - e1_0 * float3(_S302) ) / _S304;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1007
            _S287 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1007
        }
        else
        {

#line 1007
            _S287 = false;

#line 1007
        }

#line 1007
        if(_S287)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1010
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1011
                bt_1 = - bt_0;

#line 1011
            }
            else
            {

#line 1011
                bt_1 = bt_0;

#line 1011
            }

#line 1011
            float3 _S305 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_44);

            float3 nt_0 = _S305 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_44->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1014
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1007
        }

#line 990
    }

#line 1018
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1018
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1018
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_5, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_45)
{

#line 1038
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S306 = float3(1.0f) ;

#line 1041
    *rwThr_0 = _S306;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1042
    float3 _S307 = float3(1.0f) ;

    float3 sssAlpha_0 = _S307 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S308 = float3(9.9999997473787516e-05f) ;
    float3 _S309 = _S307 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S306 - sssAlpha_0), _S308)), float3(0.18000000715255737f) , _S306), _S308);


    float _S310 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S311 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S312 = - ngIn_0;

#line 1055
    thread float3 tIn_0;

#line 1055
    thread float3 bIn_0;
    basis_0(_S312, &tIn_0, &bIn_0);
    float _S313 = Rng_next_0(rng_5);

#line 1057
    float _S314 = Rng_next_0(rng_5);

#line 1057
    float3 dLoc_0 = cosineLocal_0(_S313, _S314);

#line 1057
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S312);

#line 1057
    uint step_2 = 0U;

#line 1057
    float3 pos_0 = _S311;


    for(;;)
    {

#line 1060
        if(step_2 < 48U)
        {
        }
        else
        {

#line 1060
            break;
        }
        float3 _S315 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S315.x + _S315.y + _S315.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1065
            return false;
        }

#line 1066
        float3 cpdf_0 = _S315 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_5);
        float _S316 = cpdf_0.x;

#line 1068
        uint ch_0;

#line 1068
        if(uc_0 < _S316)
        {

#line 1068
            ch_0 = 0U;

#line 1068
        }
        else
        {

#line 1068
            if(uc_0 < (_S316 + cpdf_0.y))
            {

#line 1068
                ch_0 = 1U;

#line 1068
            }
            else
            {

#line 1068
                ch_0 = 2U;

#line 1068
            }

#line 1068
        }

        float _S317 = Rng_next_0(rng_5);

#line 1070
        float tStep_0 = - log(max(1.0f - _S317, 9.99999997475242708e-07f)) / _S309[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1075
        bool _S318 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_45);
        if(_S318)
        {
            float3 tr_3 = exp(- _S309 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_3);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1081
                return false;
            }

#line 1082
            *rwThr_0 = *rwThr_0 * (tr_3 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1084
            float3 _S319 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S310, kernelContext_45);
            *nExitShade_0 = _S319;
            return true;
        }

#line 1086
        float3 _S320 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S320;
        float3 tr_4 = exp(- _S309 * _S320);
        float pdfScat_0 = dot(cpdf_0, _S309 * tr_4);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1093
            return false;
        }

#line 1094
        *rwThr_0 = *rwThr_0 * (_S309 * sssAlpha_0 * tr_4 / float3(pdfScat_0) );


        float _S321 = Rng_next_0(rng_5);

#line 1097
        float cosT_0 = 1.0f - 2.0f * _S321;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S322 = Rng_next_0(rng_5);

#line 1099
        float phi_3 = 6.2831854820251465f * _S322;
        float3 _S323 = float3(sinT_0 * cos(phi_3), sinT_0 * sin(phi_3), cosT_0);


        if(step_2 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S324 = Rng_next_0(rng_5);

#line 1106
            if(_S324 > pr_0)
            {

#line 1107
                return false;
            }

#line 1108
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1103
        }

#line 1060
        uint _S325 = step_2 + 1U;

#line 1060
        rd_1 = _S323;

#line 1060
        step_2 = _S325;

#line 1060
        pos_0 = pos_1;

#line 1060
    }

#line 1111
    return false;
}


#line 61
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 122
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_46)
{
    uint w_5 = kernelContext_46->params_0[int(0)];
    uint _S326 = pixel_3 / w_5;

#line 125
    uint _S327 = _S326 * 32U / kernelContext_46->params_0[int(1)];

#line 125
    uint _S328 = _S327 * 32U;

#line 125
    uint _S329 = pixel_3 % w_5;

#line 125
    uint _S330 = _S329 * 32U / w_5;

#line 125
    uint tile_0 = _S328 + _S330;
    return ((kernelContext_46->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 207
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_11 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_11 * d_11);
}


#line 200
float G1_0(float cosT_1, float alpha_1)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 214
float3 schlick_0(float3 f0_0, float c_13)
{
    float m_0 = 1.0f - saturate(c_13);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 412
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_47)
{
    float x_6 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S331 = min(uint(x_6), 30U);
    uint _S332 = min(uint(y_2), 30U);
    float fx_1 = x_6 - float(_S331);
    float fy_1 = y_2 - float(_S332);
    uint _S333 = _S332 * 32U + _S331;

#line 420
    float _S334 = albedoAt_0(_S333, kernelContext_47);

#line 420
    float _S335 = albedoAt_0(_S333 + 1U, kernelContext_47);

#line 420
    float a_6 = mix(_S334, _S335, fx_1);
    uint _S336 = (_S332 + 1U) * 32U + _S331;

#line 421
    float _S337 = albedoAt_0(_S336, kernelContext_47);

#line 421
    float _S338 = albedoAt_0(_S336 + 1U, kernelContext_47);
    return mix(a_6, mix(_S337, _S338, fx_1), fy_1);
}


#line 386
struct Surface_0
{
    float3 albedo_1;
    float metallic_0;
    float alpha_3;
    float transmission_1;
    float ior_1;
    float eta_1;
    float fSel_0;
    float tComp_0;
    float coat_0;
    float coatAlpha_0;
    float3 sheenColor_0;
    float sheenAlpha_0;
    float sheenP_0;
    float coatP_0;
};


#line 429
float3 multiscatterFactor_0(const Surface_0 thread* s_6, float cosO_3, KernelContext_0 thread* kernelContext_48)
{
    if(kernelContext_48->params_0[int(29)] == 0U)
    {

#line 432
        return float3(1.0f) ;
    }

#line 432
    float3 _S339 = s_6->albedo_1;

#line 432
    float _S340 = ggxAlbedo_0(cosO_3, s_6->alpha_3, kernelContext_48);
    return float3(1.0f)  + _S339 * float3((1.0f / max(_S340, 0.05000000074505806f) - 1.0f)) ;
}


#line 477
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 404
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 487
Lobes_0 evalLobes_0(const Surface_0 thread* s_7, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_49)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S341 = max(dot(woL_0, hh_0), 0.0f);

    float _S342 = hh_0.z;

#line 492
    float _S343 = woL_0.z;

#line 492
    float _S344 = wiL_0.z;

#line 492
    float _S345 = 4.0f * _S343;

#line 492
    float core_0 = D_0(_S342, s_7->alpha_3) * G1_0(_S343, s_7->alpha_3) * G1_0(_S344, s_7->alpha_3) / _S345;

#line 492
    float _S346 = s_7->transmission_1;

    thread Lobes_0 l_1;

#line 494
    float _S347 = s_7->metallic_0;

#line 494
    float3 _S348 = s_7->albedo_1;
    float3 _S349 = float3(s_7->metallic_0)  * schlick_0(s_7->albedo_1, _S341);

#line 495
    float3 _S350 = multiscatterFactor_0(s_7, _S343, kernelContext_49);
    float _S351 = 1.0f - _S347;

#line 496
    float _S352 = 1.0f - _S346;

#line 495
    (&l_1)->specular_1 = _S349 * _S350 * float3(core_0)  + float3((_S351 * (_S346 * fresnelDielectric_0(_S341, s_7->eta_1) * s_7->tComp_0 + _S352 * fresnelDielectric_0(_S341, s_7->ior_1)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S351 * _S352 * (1.0f - s_7->fSel_0)))  * _S348 * float3((_S344 / 3.1415927410125732f)) ;

#line 497
    float _S353 = s_7->sheenP_0;

    if((s_7->sheenP_0) > 0.0f)
    {

#line 499
        float3 _S354 = float3((1.0f - _S353)) ;

        (&l_1)->specular_1 = _S354 * (&l_1)->specular_1 + s_7->sheenColor_0 * float3(sheenCore_0(_S343, _S344, _S342, s_7->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S354;

#line 499
    }

#line 499
    float _S355 = s_7->coat_0;

#line 504
    if((s_7->coat_0) > 0.0f)
    {

#line 504
        float3 _S356 = float3((1.0f - s_7->coatP_0)) ;

#line 510
        (&l_1)->specular_1 = _S356 * (&l_1)->specular_1 + float3((_S355 * fresnelDielectric_0(_S341, 1.5f) * (D_0(_S342, s_7->coatAlpha_0) * G1_0(_S343, s_7->coatAlpha_0) * G1_0(_S344, s_7->coatAlpha_0) / _S345))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S356;

#line 504
    }

#line 513
    return l_1;
}


#line 298
void addSlot_0(uint pixel_4, uint slot_0, float3 u_3, float3 s_8, float3 wi_3, float lit_0, float r_5, KernelContext_0 thread* kernelContext_50)
{

#line 298
    bool _S357;

    if(any(isnan(u_3)))
    {

#line 300
        _S357 = true;

#line 300
    }
    else
    {

#line 300
        _S357 = any(isinf(u_3));

#line 300
    }

#line 300
    if(_S357)
    {

#line 300
        _S357 = true;

#line 300
    }
    else
    {

#line 300
        _S357 = any(isnan(s_8));

#line 300
    }

#line 300
    if(_S357)
    {

#line 300
        _S357 = true;

#line 300
    }
    else
    {

#line 300
        _S357 = any(isinf(s_8));

#line 300
    }

#line 300
    if(_S357)
    {

#line 301
        return;
    }

#line 302
    uint o_8 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_6 = lum_0(u_3);
    float wd_0 = w_6 + lum_0(s_8);
    float device* _S358 = kernelContext_50->lighting_0+o_8;

#line 305
    *_S358 = *_S358 + u_3.x;
    float device* _S359 = kernelContext_50->lighting_0+(o_8 + 1U);

#line 306
    *_S359 = *_S359 + u_3.y;
    float device* _S360 = kernelContext_50->lighting_0+(o_8 + 2U);

#line 307
    *_S360 = *_S360 + u_3.z;
    float device* _S361 = kernelContext_50->lighting_0+(o_8 + 3U);

#line 308
    *_S361 = *_S361 + w_6;
    float device* _S362 = kernelContext_50->lighting_0+(o_8 + 4U);

#line 309
    *_S362 = *_S362 + w_6 * r_5;
    float device* _S363 = kernelContext_50->lighting_0+(o_8 + 5U);

#line 310
    *_S363 = *_S363 + s_8.x;
    float device* _S364 = kernelContext_50->lighting_0+(o_8 + 6U);

#line 311
    *_S364 = *_S364 + s_8.y;
    float device* _S365 = kernelContext_50->lighting_0+(o_8 + 7U);

#line 312
    *_S365 = *_S365 + s_8.z;
    float device* _S366 = kernelContext_50->lighting_0+(o_8 + 8U);

#line 313
    *_S366 = *_S366 + wd_0 * wi_3.x;
    float device* _S367 = kernelContext_50->lighting_0+(o_8 + 9U);

#line 314
    *_S367 = *_S367 + wd_0 * wi_3.y;
    float device* _S368 = kernelContext_50->lighting_0+(o_8 + 10U);

#line 315
    *_S368 = *_S368 + wd_0 * wi_3.z;
    float device* _S369 = kernelContext_50->lighting_0+(o_8 + 11U);

#line 316
    *_S369 = *_S369 + wd_0 * lit_0;
    return;
}


#line 1127
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1127
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1396
void restirGbuffer_0(uint pixel_5, float3 p_9, float3 n_5, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_51)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_51->params_0[int(6)] & 1U);
    *(kernelContext_51->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_51->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_51->restir_0+(co_1 + 8U)) = p_9.x;
    *(kernelContext_51->restir_0+(co_1 + 9U)) = p_9.y;
    *(kernelContext_51->restir_0+(co_1 + 10U)) = p_9.z;
    *(kernelContext_51->restir_0+(co_1 + 11U)) = n_5.x;
    *(kernelContext_51->restir_0+(co_1 + 12U)) = n_5.y;
    *(kernelContext_51->restir_0+(co_1 + 13U)) = n_5.z;
    *(kernelContext_51->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_51->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1150
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_6, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S370 = Rng_next_0(rng_6);

#line 1158
    float angle_0 = _S370 * 6.2831854820251465f;
    float _S371 = Rng_next_0(rng_6);

#line 1159
    float rad_0 = sqrt(_S371) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1161
    bool _S372;
    if((*dx_0) != int(0))
    {

#line 1162
        _S372 = true;

#line 1162
    }
    else
    {

#line 1162
        _S372 = (*dy_0) != int(0);

#line 1162
    }

#line 1162
    return _S372;
}


#line 1130
bool restirCompatible_0(uint ro_1, float3 p_10, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_52)
{
    if((as_type<uint>((*(kernelContext_52->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1133
        return false;
    }
    if((dot(float3(*(kernelContext_52->restir_0+(ro_1 + 11U)), *(kernelContext_52->restir_0+(ro_1 + 12U)), *(kernelContext_52->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1136
        return false;
    }

#line 1137
    if((abs(*(kernelContext_52->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1138
        return false;
    }

#line 1139
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_52->restir_0+(ro_1 + 15U));

#line 1141
        bool _S373;

        if((as_type<uint>((*(kernelContext_52->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1143
            _S373 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1143
        }
        else
        {

#line 1143
            _S373 = false;

#line 1143
        }

#line 1142
        return _S373;
    }


    return (length(float3(*(kernelContext_52->restir_0+(ro_1 + 8U)), *(kernelContext_52->restir_0+(ro_1 + 9U)), *(kernelContext_52->restir_0+(ro_1 + 10U))) - p_10)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 516
float3 evalReflective_0(const Surface_0 thread* s_9, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_53)
{

#line 516
    Lobes_0 _S374 = evalLobes_0(s_9, woL_1, wiL_1, kernelContext_53);


    return _S374.specular_1 + _S374.diffuse_0;
}


#line 1415
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_11, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_7, KernelContext_0 thread* kernelContext_54)
{
    uint w_7 = kernelContext_54->params_0[int(0)];
    uint _S375 = kernelContext_54->params_0[int(6)] & 1U;
    float _S376 = float(max(kernelContext_54->params_0[int(38)], 1U));



    float3 _S377 = float3(0.0f) ;

#line 1423
    bool hasHistory_0;



    if(kernelContext_54->params_0[int(6)] > 0U)
    {

#line 1427
        hasHistory_0 = true;

#line 1427
    }
    else
    {

#line 1427
        hasHistory_0 = kernelContext_54->params_0[int(99)] != 0U;

#line 1427
    }

#line 1427
    uint k_3;

#line 1427
    float pSel_0;

#line 1427
    float mTotal_0;

#line 1427
    float wsum_0;

#line 1427
    float3 cSel_0;

#line 1427
    float3 xSel_0;

#line 1427
    float3 nSel_0;

#line 1427
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1428
        bool crossFrame_0;

        if(kernelContext_54->params_0[int(6)] == 0U)
        {

#line 1430
            crossFrame_0 = kernelContext_54->params_0[int(99)] != 0U;

#line 1430
        }
        else
        {

#line 1430
            crossFrame_0 = false;

#line 1430
        }
        uint _S378 = pixel_6 % w_7;

#line 1431
        int nx_2 = int(_S378);
        uint _S379 = pixel_6 / w_7;

#line 1432
        int ny_0 = int(_S379);

#line 1432
        uint _S380;

        if(crossFrame_0)
        {

#line 1434
            _S380 = 0U;

#line 1434
        }
        else
        {

#line 1434
            _S380 = kernelContext_54->params_0[int(85)];

#line 1434
        }
        int _S381 = int(kernelContext_54->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_54->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_54->params_0[int(43)] * 1759714724U)));

#line 1438
        pSel_0 = 0.0f;

#line 1438
        cSel_0 = _S377;

#line 1438
        xSel_0 = _S377;

#line 1438
        nSel_0 = _S377;

#line 1438
        lSel_0 = _S377;

#line 1438
        k_3 = 0U;

#line 1438
        mTotal_0 = 0.0f;

#line 1438
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1439
            if(k_3 < (1U + _S380))
            {
            }
            else
            {

#line 1439
                break;
            }

#line 1439
            bool _S382;

#line 1439
            bool _S383;

#line 1439
            int ny_1;

#line 1439
            int nx_3;



            if(k_3 > 0U)
            {
                thread int dx_1;

#line 1445
                thread int dy_1;
                bool _S384 = sampleDiskOffset_0(_S381, &nrng_0, &dx_1, &dy_1);

#line 1446
                if(!_S384)
                {

#line 1447
                    k_3 = k_3 + 1U;

#line 1439
                    continue;
                }

#line 1448
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1450
                    hasHistory_0 = true;

#line 1450
                }
                else
                {

#line 1450
                    hasHistory_0 = ny_2 < int(0);

#line 1450
                }

#line 1450
                if(hasHistory_0)
                {

#line 1450
                    _S382 = true;

#line 1450
                }
                else
                {

#line 1450
                    _S382 = nx_4 >= int(w_7);

#line 1450
                }

#line 1450
                if(_S382)
                {

#line 1450
                    _S383 = true;

#line 1450
                }
                else
                {

#line 1450
                    _S383 = ny_2 >= int(kernelContext_54->params_0[int(1)]);

#line 1450
                }

#line 1450
                if(_S383)
                {

#line 1451
                    k_3 = k_3 + 1U;

#line 1439
                    continue;
                }

#line 1439
                ny_1 = ny_2;

#line 1439
                nx_3 = nx_4;



            }
            else
            {

#line 1443
                ny_1 = ny_0;

#line 1443
                nx_3 = nx_2;

#line 1443
            }

#line 1453
            uint ro_2 = restirBase_0(uint(ny_1) * w_7 + uint(nx_3), _S375 ^ 1U);

#line 1453
            float _S385 = surf_0->alpha_3;
            if(crossFrame_0)
            {

#line 1454
                hasHistory_0 = k_3 == 0U;

#line 1454
            }
            else
            {

#line 1454
                hasHistory_0 = false;

#line 1454
            }

#line 1454
            bool _S386 = restirCompatible_0(ro_2, p_11, n_7, pHitT_2, _S385, objMat_2, hasHistory_0, kernelContext_54);

#line 1454
            if(!_S386)
            {

#line 1455
                k_3 = k_3 + 1U;

#line 1439
                continue;
            }

#line 1456
            float _S387 = min(*(kernelContext_54->restir_0+(ro_2 + 26U)), _S376);
            if(_S387 <= 0.0f)
            {

#line 1458
                k_3 = k_3 + 1U;

#line 1439
                continue;
            }

#line 1459
            float mTotal_1 = mTotal_0 + _S387;
            if((as_type<uint>((*(kernelContext_54->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1460
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1439
                continue;
            }

#line 1462
            float3 pq_0 = float3(*(kernelContext_54->restir_0+(ro_2 + 8U)), *(kernelContext_54->restir_0+(ro_2 + 9U)), *(kernelContext_54->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_54->restir_0+(ro_2 + 16U)), *(kernelContext_54->restir_0+(ro_2 + 17U)), *(kernelContext_54->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_54->restir_0+(ro_2 + 19U)), *(kernelContext_54->restir_0+(ro_2 + 20U)), *(kernelContext_54->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_54->restir_0+(ro_2 + 22U)), *(kernelContext_54->restir_0+(ro_2 + 23U)), *(kernelContext_54->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_11;
            float dR_0 = length(toX_0);
            float3 wi_4 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_7, wi_4);
            float cosR_0 = abs(dot(n2_1, wi_4));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1473
                _S382 = true;

#line 1473
            }
            else
            {

#line 1473
                _S382 = dR_0 < 0.0010000000474974513f;

#line 1473
            }

#line 1473
            if(_S382)
            {

#line 1473
                _S383 = true;

#line 1473
            }
            else
            {

#line 1473
                _S383 = dQ_0 < 0.0010000000474974513f;

#line 1473
            }

#line 1473
            bool _S388;

#line 1473
            if(_S383)
            {

#line 1473
                _S388 = true;

#line 1473
            }
            else
            {

#line 1473
                _S388 = cosR_0 < 0.05000000074505806f;

#line 1473
            }

#line 1473
            bool _S389;

#line 1473
            if(_S388)
            {

#line 1473
                _S389 = true;

#line 1473
            }
            else
            {

#line 1473
                _S389 = cosQ_0 < 0.05000000074505806f;

#line 1473
            }

#line 1473
            if(_S389)
            {

#line 1473
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1439
                continue;
            }

#line 1475
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1475
            bool _S390;
            if(jac_0 > 5.0f)
            {

#line 1476
                _S390 = true;

#line 1476
            }
            else
            {

#line 1476
                _S390 = jac_0 < 0.20000000298023224f;

#line 1476
            }

#line 1476
            if(_S390)
            {

#line 1476
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1439
                continue;
            }

#line 1439
            float3 _S391 = evalReflective_0(surf_0, woL_2, float3(dot(wi_4, T_0), dot(wi_4, B_0), cosT_2), kernelContext_54);

#line 1478
            float3 c_14 = _S391 * l2_1;
            float phat_0 = lum_0(c_14);

#line 1479
            bool _S392;
            if(phat_0 <= 0.0f)
            {

#line 1480
                _S392 = true;

#line 1480
            }
            else
            {

#line 1480
                _S392 = !isfinite(phat_0);

#line 1480
            }

#line 1480
            bool _S393;

#line 1480
            if(_S392)
            {

#line 1480
                _S393 = true;

#line 1480
            }
            else
            {

#line 1480
                bool _S394 = occluded_0(p_11, wi_4, dR_0 * 0.99900001287460327f, kernelContext_54);

#line 1480
                _S393 = _S394;

#line 1480
            }

#line 1480
            if(_S393)
            {

#line 1480
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1439
                continue;
            }

#line 1482
            float wgt_0 = phat_0 * *(kernelContext_54->restir_0+(ro_2 + 25U)) * _S387 * jac_0;

#line 1482
            bool _S395;
            if(!isfinite(wgt_0))
            {

#line 1483
                _S395 = true;

#line 1483
            }
            else
            {

#line 1483
                _S395 = wgt_0 <= 0.0f;

#line 1483
            }

#line 1483
            if(_S395)
            {

#line 1483
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1439
                continue;
            }

#line 1485
            float wsum_1 = wsum_0 + wgt_0;
            float _S396 = Rng_next_0(rng_7);

#line 1486
            float pSel_1;

#line 1486
            float3 cSel_1;

#line 1486
            float3 xSel_1;

#line 1486
            float3 nSel_1;

#line 1486
            float3 lSel_1;

#line 1486
            if((_S396 * wsum_1) < wgt_0)
            {

#line 1486
                pSel_1 = phat_0;

#line 1486
                cSel_1 = c_14;

#line 1486
                xSel_1 = x2_0;

#line 1486
                nSel_1 = n2_1;

#line 1486
                lSel_1 = l2_1;

#line 1486
            }
            else
            {

#line 1486
                pSel_1 = pSel_0;

#line 1486
                cSel_1 = cSel_0;

#line 1486
                xSel_1 = xSel_0;

#line 1486
                nSel_1 = nSel_0;

#line 1486
                lSel_1 = lSel_0;

#line 1486
            }

#line 1486
            pSel_0 = pSel_1;

#line 1486
            cSel_0 = cSel_1;

#line 1486
            xSel_0 = xSel_1;

#line 1486
            nSel_0 = nSel_1;

#line 1486
            lSel_0 = lSel_1;

#line 1486
            mTotal_0 = mTotal_1;

#line 1486
            wsum_0 = wsum_1;

#line 1439
            k_3 = k_3 + 1U;

#line 1439
        }

#line 1428
    }
    else
    {

#line 1428
        pSel_0 = 0.0f;

#line 1428
        cSel_0 = _S377;

#line 1428
        xSel_0 = _S377;

#line 1428
        nSel_0 = _S377;

#line 1428
        lSel_0 = _S377;

#line 1428
        wsum_0 = 0.0f;

#line 1428
        mTotal_0 = 0.0f;

#line 1428
    }

#line 1496
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_54->restir_0+so_0) = wsum_0;
    *(kernelContext_54->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_54->restir_0+(so_0 + 2U)) = pSel_0;

#line 1499
    k_3 = 0U;
    for(;;)
    {

#line 1500
        if(k_3 < 3U)
        {
        }
        else
        {

#line 1500
            break;
        }
        *(kernelContext_54->restir_0+(so_0 + 3U + k_3)) = cSel_0[k_3];
        *(kernelContext_54->restir_0+(so_0 + 6U + k_3)) = xSel_0[k_3];
        *(kernelContext_54->restir_0+(so_0 + 9U + k_3)) = nSel_0[k_3];
        *(kernelContext_54->restir_0+(so_0 + 12U + k_3)) = lSel_0[k_3];

#line 1500
        k_3 = k_3 + 1U;

#line 1500
    }

#line 1507
    *(kernelContext_54->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 1168
bool restirLight_0(uint e_1, uint recv_0, float3 x_7, float3 p_12, float3 n_8, float3 thread* wi_5, float thread* dist_3, float thread* cosi_1, float3 thread* g_7, float thread* plsa_0, KernelContext_0 thread* kernelContext_55)
{
    uint o_9 = e_1 * 16U;
    float3 a_7 = float3(kernelContext_55->emitters_0[o_9], kernelContext_55->emitters_0[o_9 + 1U], kernelContext_55->emitters_0[o_9 + 2U]);
    float3 b_3 = float3(kernelContext_55->emitters_0[o_9 + 3U], kernelContext_55->emitters_0[o_9 + 4U], kernelContext_55->emitters_0[o_9 + 5U]);
    float3 c_15 = float3(kernelContext_55->emitters_0[o_9 + 6U], kernelContext_55->emitters_0[o_9 + 7U], kernelContext_55->emitters_0[o_9 + 8U]);
    float3 toL_2 = x_7 - p_12;
    float d2_2 = dot(toL_2, toL_2);
    float _S397 = sqrt(d2_2);

#line 1176
    *dist_3 = _S397;
    float3 _S398 = toL_2 / float3(max(_S397, 9.99999997475242708e-07f)) ;

#line 1177
    *wi_5 = _S398;
    float cosl_1 = abs(dot(normalize(cross(b_3 - a_7, c_15 - a_7)), _S398));
    *cosi_1 = dot(n_8, _S398);
    *g_7 = float3(kernelContext_55->emitters_0[o_9 + 9U], kernelContext_55->emitters_0[o_9 + 10U], kernelContext_55->emitters_0[o_9 + 11U]) * float3((cosl_1 / max(d2_2, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_55->emitters_0[o_9 + 13U] * d2_2 / (max(kernelContext_55->emitters_0[o_9 + 12U], 1.00000000317107685e-30f) * max(cosl_1, 9.9999997473787516e-06f));

#line 1183
    bool _S399;

    if((*cosi_1) > 0.0f)
    {

#line 1185
        _S399 = cosl_1 > 9.9999997473787516e-06f;

#line 1185
    }
    else
    {

#line 1185
        _S399 = false;

#line 1185
    }

#line 1185
    if(_S399)
    {

#line 1185
        _S399 = d2_2 > 9.999999960041972e-13f;

#line 1185
    }
    else
    {

#line 1185
        _S399 = false;

#line 1185
    }

#line 1185
    if(_S399)
    {

#line 1185
        _S399 = ((as_type<uint>((kernelContext_55->emitters_0[o_9 + 14U]))) & recv_0) != 0U;

#line 1185
    }
    else
    {

#line 1185
        _S399 = false;

#line 1185
    }

#line 1185
    return _S399;
}


#line 578
float reflectivePdf_0(const Surface_0 thread* s_10, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S400 = woL_3.z;

#line 582
    float _S401 = hh_1.z;

#line 582
    float _S402 = 4.0f * _S400;

    float _S403 = 1.0f - s_10->metallic_0;

#line 584
    float _S404 = 1.0f - s_10->transmission_1;
    float _S405 = wiL_2.z;
    float q_2 = (s_10->metallic_0 + _S403 * (s_10->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_10->eta_1) + _S404 * s_10->fSel_0)) * (G1_0(_S400, s_10->alpha_3) * D_0(_S401, s_10->alpha_3) / _S402) + _S403 * _S404 * (1.0f - s_10->fSel_0) * _S405 / 3.1415927410125732f;

#line 586
    float _S406 = s_10->sheenP_0;

#line 586
    float q_3;
    if((s_10->sheenP_0) > 0.0f)
    {

#line 587
        q_3 = (1.0f - _S406) * q_2 + _S406 * _S405 / 3.1415927410125732f;

#line 587
    }
    else
    {

#line 587
        q_3 = q_2;

#line 587
    }

    if((s_10->coat_0) > 0.0f)
    {

#line 589
        q_3 = (1.0f - s_10->coatP_0) * q_3 + s_10->coatP_0 * (G1_0(_S400, s_10->coatAlpha_0) * D_0(_S401, s_10->coatAlpha_0) / _S402);

#line 589
    }

#line 594
    return q_3;
}


#line 1189
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 1189
    float _S407 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S408 = plsa_1 * plsa_1;

#line 1192
    return _S408 / max(_S408 + _S407 * _S407, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_2;
    float3 x_8;
    float W_0;
    bool occ_0;
};


#line 1209
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_13, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_8, KernelContext_0 thread* kernelContext_56)
{

#line 1209
    uint selE_0;

#line 1209
    float q_4;

#line 1209
    float phat_1;

#line 1209
    float selPhat_0;

#line 1209
    float3 selX_0;

#line 1209
    bool hasHistory_1;

    uint w_8 = kernelContext_56->params_0[int(0)];
    uint cur_0 = kernelContext_56->params_0[int(6)] & 1U;
    uint _S409 = kernelContext_56->params_0[int(23)];
    float _S410 = float(max(kernelContext_56->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_56->params_0[int(37)], 1U));



    float3 _S411 = float3(0.0f) ;

#line 1219
    uint selE_1 = 0U;

#line 1219
    float selPhat_1 = 0.0f;

#line 1219
    float3 selX_1 = _S411;

#line 1219
    uint k_4 = 0U;

#line 1219
    float mTotal_2 = 0.0f;

#line 1219
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1221
        if(k_4 < (max(kernelContext_56->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1221
            break;
        }
        float ue_1 = Rng_next_0(rng_8);
        float ua_1 = Rng_next_0(rng_8);
        float ub_1 = Rng_next_0(rng_8);
        uint lo_0 = sampleAlias_0(kernelContext_56->emitCdf_0, 0U, _S409, ue_1);
        uint o_10 = lo_0 * 16U;



        float su_1 = sqrt(ua_1);
        float3 x_9 = float3(kernelContext_56->emitters_0[o_10], kernelContext_56->emitters_0[o_10 + 1U], kernelContext_56->emitters_0[o_10 + 2U]) * float3((1.0f - su_1))  + float3(kernelContext_56->emitters_0[o_10 + 3U], kernelContext_56->emitters_0[o_10 + 4U], kernelContext_56->emitters_0[o_10 + 5U]) * float3((su_1 * (1.0f - ub_1)))  + float3(kernelContext_56->emitters_0[o_10 + 6U], kernelContext_56->emitters_0[o_10 + 7U], kernelContext_56->emitters_0[o_10 + 8U]) * float3((su_1 * ub_1)) ;
        float area_0 = kernelContext_56->emitters_0[o_10 + 12U];
        if(area_0 > 0.0f)
        {

#line 1234
            q_4 = kernelContext_56->emitters_0[o_10 + 13U] / area_0;

#line 1234
        }
        else
        {

#line 1234
            q_4 = 0.0f;

#line 1234
        }
        thread float3 wi_6;

#line 1235
        thread float3 g_8;
        thread float dist_4;

#line 1236
        thread float cosi_2;

#line 1236
        thread float plsa_2;

        if(q_4 > 0.0f)
        {

#line 1238
            bool _S412 = restirLight_0(lo_0, recv_1, x_9, p_13, n_9, &wi_6, &dist_4, &cosi_2, &g_8, &plsa_2, kernelContext_56);

#line 1238
            hasHistory_1 = _S412;

#line 1238
        }
        else
        {

#line 1238
            hasHistory_1 = false;

#line 1238
        }

#line 1238
        if(hasHistory_1)
        {
            float3 wiL_4 = float3(dot(wi_6, T_1), dot(wi_6, B_1), cosi_2);

#line 1240
            float3 _S413 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_56);
            float _S414 = lum_0(_S413 * g_8);

#line 1241
            float _S415 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 1241
            phat_1 = _S414 * _S415;

#line 1238
        }
        else
        {

#line 1238
            phat_1 = 0.0f;

#line 1238
        }

#line 1243
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S416 = Rng_next_0(rng_8);

#line 1248
            if((_S416 * wsum_3) < wgt_1)
            {

#line 1248
                selE_0 = lo_0 + 1U;

#line 1248
                selPhat_0 = phat_1;

#line 1248
                selX_0 = x_9;

#line 1248
            }
            else
            {

#line 1248
                selE_0 = selE_1;

#line 1248
                selPhat_0 = selPhat_1;

#line 1248
                selX_0 = selX_1;

#line 1248
            }

#line 1248
            selE_1 = selE_0;

#line 1248
            selPhat_1 = selPhat_0;

#line 1248
            selX_1 = selX_0;

#line 1248
            wsum_2 = wsum_3;

#line 1245
        }

#line 1221
        k_4 = k_4 + 1U;

#line 1221
        mTotal_2 = mTotal_3;

#line 1221
    }

#line 1257
    if(kernelContext_56->params_0[int(6)] > 0U)
    {

#line 1257
        hasHistory_1 = true;

#line 1257
    }
    else
    {

#line 1257
        hasHistory_1 = kernelContext_56->params_0[int(99)] != 0U;

#line 1257
    }

#line 1257
    uint k_5;

#line 1257
    bool crossFrame_1;

#line 1257
    bool _S417;

#line 1257
    bool _S418;

#line 1257
    bool _S419;

#line 1257
    int ny_3;

#line 1257
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_56->params_0[int(6)] == 0U)
        {

#line 1260
            crossFrame_1 = kernelContext_56->params_0[int(99)] != 0U;

#line 1260
        }
        else
        {

#line 1260
            crossFrame_1 = false;

#line 1260
        }
        uint _S420 = pixel_7 % w_8;

#line 1261
        int nx_6 = int(_S420);
        uint _S421 = pixel_7 / w_8;

#line 1262
        int ny_4 = int(_S421);



        if(crossFrame_1)
        {

#line 1266
            k_4 = 0U;

#line 1266
        }
        else
        {

#line 1266
            k_4 = kernelContext_56->params_0[int(85)];

#line 1266
        }
        int _S422 = int(kernelContext_56->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_56->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_56->params_0[int(43)] * 1759714724U)));

#line 1271
        k_5 = 0U;
        for(;;)
        {

#line 1272
            if(k_5 < (1U + k_4))
            {
            }
            else
            {

#line 1272
                break;
            }


            if(k_5 > 0U)
            {
                thread int dx_2;

#line 1278
                thread int dy_2;
                bool _S423 = sampleDiskOffset_0(_S422, &nrng_1, &dx_2, &dy_2);

#line 1279
                if(!_S423)
                {

#line 1280
                    k_5 = k_5 + 1U;

#line 1272
                    continue;
                }

#line 1281
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1283
                    _S417 = true;

#line 1283
                }
                else
                {

#line 1283
                    _S417 = ny_5 < int(0);

#line 1283
                }

#line 1283
                if(_S417)
                {

#line 1283
                    _S418 = true;

#line 1283
                }
                else
                {

#line 1283
                    _S418 = nx_7 >= int(w_8);

#line 1283
                }

#line 1283
                if(_S418)
                {

#line 1283
                    _S419 = true;

#line 1283
                }
                else
                {

#line 1283
                    _S419 = ny_5 >= int(kernelContext_56->params_0[int(1)]);

#line 1283
                }

#line 1283
                if(_S419)
                {

#line 1284
                    k_5 = k_5 + 1U;

#line 1272
                    continue;
                }

#line 1272
                ny_3 = ny_5;

#line 1272
                nx_5 = nx_7;



            }
            else
            {

#line 1276
                ny_3 = ny_4;

#line 1276
                nx_5 = nx_6;

#line 1276
            }

#line 1286
            uint ro_3 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1286
            float _S424 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1287
                _S417 = k_5 == 0U;

#line 1287
            }
            else
            {

#line 1287
                _S417 = false;

#line 1287
            }

#line 1287
            bool _S425 = restirCompatible_0(ro_3, p_13, n_9, pHitT_3, _S424, objMat_3, _S417, kernelContext_56);

#line 1287
            if(!_S425)
            {

#line 1288
                k_5 = k_5 + 1U;

#line 1272
                continue;
            }

#line 1289
            float _S426 = min(*(kernelContext_56->restir_0+(ro_3 + 5U)), _S410);
            if(_S426 <= 0.0f)
            {

#line 1291
                k_5 = k_5 + 1U;

#line 1272
                continue;
            }

#line 1292
            uint ei_0 = (as_type<uint>((*(kernelContext_56->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S426;
            if(ei_0 == 0U)
            {

#line 1294
                mTotal_2 = mTotal_4;
                k_5 = k_5 + 1U;

#line 1272
                continue;
            }

#line 1296
            float3 xc_0 = float3(*(kernelContext_56->restir_0+(ro_3 + 1U)), *(kernelContext_56->restir_0+(ro_3 + 2U)), *(kernelContext_56->restir_0+(ro_3 + 3U)));
            thread float3 wi_7;

#line 1297
            thread float3 g_9;
            thread float dist_5;

#line 1298
            thread float cosi_3;

#line 1298
            thread float plsa_3;

#line 1298
            bool _S427 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_13, n_9, &wi_7, &dist_5, &cosi_3, &g_9, &plsa_3, kernelContext_56);

            if(_S427)
            {
                float3 wiL_5 = float3(dot(wi_7, T_1), dot(wi_7, B_1), cosi_3);

#line 1302
                float3 _S428 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_56);
                float _S429 = lum_0(_S428 * g_9);

#line 1303
                float _S430 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 1303
                q_4 = _S429 * _S430;

#line 1300
            }
            else
            {

#line 1300
                q_4 = 0.0f;

#line 1300
            }

#line 1305
            float wgt_2 = q_4 * *(kernelContext_56->restir_0+(ro_3 + 4U)) * _S426;
            if(wgt_2 > 0.0f)
            {

#line 1306
                _S418 = isfinite(wgt_2);

#line 1306
            }
            else
            {

#line 1306
                _S418 = false;

#line 1306
            }

#line 1306
            if(_S418)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S431 = Rng_next_0(rng_8);

#line 1309
                if((_S431 * wsum_4) < wgt_2)
                {

#line 1309
                    selE_0 = ei_0;

#line 1309
                    phat_1 = q_4;

#line 1309
                    selX_0 = xc_0;

#line 1309
                }
                else
                {

#line 1309
                    selE_0 = selE_1;

#line 1309
                    phat_1 = selPhat_1;

#line 1309
                    selX_0 = selX_1;

#line 1309
                }

#line 1309
                selPhat_0 = wsum_4;

#line 1306
            }
            else
            {

#line 1306
                selE_0 = selE_1;

#line 1306
                phat_1 = selPhat_1;

#line 1306
                selX_0 = selX_1;

#line 1306
                selPhat_0 = wsum_2;

#line 1306
            }

#line 1306
            selE_1 = selE_0;

#line 1306
            selPhat_1 = phat_1;

#line 1306
            selX_1 = selX_0;

#line 1306
            mTotal_2 = mTotal_4;

#line 1306
            wsum_2 = selPhat_0;

#line 1272
            k_5 = k_5 + 1U;

#line 1272
        }

#line 1258
    }

#line 1318
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1319
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1319
    }
    else
    {

#line 1319
        crossFrame_1 = false;

#line 1319
    }

#line 1319
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_2 = selE_1;
    (&r_6)->x_8 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S432 = selE_1 - 1U;

#line 1326
        thread float3 wi_8;

#line 1326
        thread float3 g_10;
        thread float dist_6;

#line 1327
        thread float cosi_4;

#line 1327
        thread float plsa_4;

#line 1327
        bool _S433 = restirLight_0(_S432, recv_1, selX_1, p_13, n_9, &wi_8, &dist_6, &cosi_4, &g_10, &plsa_4, kernelContext_56);

#line 1327
        bool _S434 = occluded_0(p_13, wi_8, dist_6 * 0.99900001287460327f, kernelContext_56);

        (&r_6)->occ_0 = _S434;
        if(!_S434)
        {

#line 1336
            if(hasHistory_1)
            {
                if(kernelContext_56->params_0[int(6)] == 0U)
                {

#line 1338
                    crossFrame_1 = kernelContext_56->params_0[int(99)] != 0U;

#line 1338
                }
                else
                {

#line 1338
                    crossFrame_1 = false;

#line 1338
                }
                uint _S435 = pixel_7 % w_8;

#line 1339
                int nx_8 = int(_S435);
                uint _S436 = pixel_7 / w_8;

#line 1340
                int ny_6 = int(_S436);
                if(crossFrame_1)
                {

#line 1341
                    k_4 = 0U;

#line 1341
                }
                else
                {

#line 1341
                    k_4 = kernelContext_56->params_0[int(85)];

#line 1341
                }
                int _S437 = int(kernelContext_56->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_56->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_56->params_0[int(43)] * 1759714724U)));

#line 1344
                k_5 = 0U;

#line 1344
                q_4 = mInit_0;
                for(;;)
                {

#line 1345
                    if(k_5 < (1U + k_4))
                    {
                    }
                    else
                    {

#line 1345
                        break;
                    }


                    if(k_5 > 0U)
                    {
                        thread int dx_3;

#line 1351
                        thread int dy_3;
                        bool _S438 = sampleDiskOffset_0(_S437, &nrng_2, &dx_3, &dy_3);

#line 1352
                        if(!_S438)
                        {

#line 1353
                            k_5 = k_5 + 1U;

#line 1345
                            continue;
                        }

#line 1354
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1356
                            hasHistory_1 = true;

#line 1356
                        }
                        else
                        {

#line 1356
                            hasHistory_1 = ny_7 < int(0);

#line 1356
                        }

#line 1356
                        if(hasHistory_1)
                        {

#line 1356
                            _S417 = true;

#line 1356
                        }
                        else
                        {

#line 1356
                            _S417 = nx_9 >= int(w_8);

#line 1356
                        }

#line 1356
                        if(_S417)
                        {

#line 1356
                            _S418 = true;

#line 1356
                        }
                        else
                        {

#line 1356
                            _S418 = ny_7 >= int(kernelContext_56->params_0[int(1)]);

#line 1356
                        }

#line 1356
                        if(_S418)
                        {

#line 1357
                            k_5 = k_5 + 1U;

#line 1345
                            continue;
                        }

#line 1345
                        ny_3 = ny_7;

#line 1345
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1349
                        ny_3 = ny_6;

#line 1349
                        nx_5 = nx_8;

#line 1349
                    }

#line 1359
                    uint ro_4 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1359
                    float _S439 = surf_2->alpha_3;
                    if(crossFrame_1)
                    {

#line 1360
                        hasHistory_1 = k_5 == 0U;

#line 1360
                    }
                    else
                    {

#line 1360
                        hasHistory_1 = false;

#line 1360
                    }

#line 1360
                    bool _S440 = restirCompatible_0(ro_4, p_13, n_9, pHitT_3, _S439, objMat_3, hasHistory_1, kernelContext_56);

#line 1360
                    if(!_S440)
                    {

#line 1361
                        k_5 = k_5 + 1U;

#line 1345
                        continue;
                    }

#line 1362
                    float _S441 = min(*(kernelContext_56->restir_0+(ro_4 + 5U)), _S410);
                    if(_S441 <= 0.0f)
                    {

#line 1364
                        k_5 = k_5 + 1U;

#line 1345
                        continue;
                    }

#line 1365
                    if(crossFrame_1)
                    {

#line 1365
                        _S417 = k_5 == 0U;

#line 1365
                    }
                    else
                    {

#line 1365
                        _S417 = false;

#line 1365
                    }

#line 1365
                    if(_S417)
                    {

#line 1365
                        selX_0 = p_13;

#line 1365
                    }
                    else
                    {

#line 1365
                        selX_0 = float3(*(kernelContext_56->restir_0+(ro_4 + 8U)), *(kernelContext_56->restir_0+(ro_4 + 9U)), *(kernelContext_56->restir_0+(ro_4 + 10U)));

#line 1365
                    }
                    if(crossFrame_1)
                    {

#line 1366
                        _S418 = k_5 == 0U;

#line 1366
                    }
                    else
                    {

#line 1366
                        _S418 = false;

#line 1366
                    }

#line 1366
                    float3 qn_0;

#line 1366
                    if(_S418)
                    {

#line 1366
                        qn_0 = n_9;

#line 1366
                    }
                    else
                    {

#line 1366
                        qn_0 = float3(*(kernelContext_56->restir_0+(ro_4 + 11U)), *(kernelContext_56->restir_0+(ro_4 + 12U)), *(kernelContext_56->restir_0+(ro_4 + 13U)));

#line 1366
                    }
                    if((length(selX_0 - p_13)) < 9.9999997473787516e-05f)
                    {

#line 1367
                        q_4 = q_4 + _S441;


                        k_5 = k_5 + 1U;

#line 1345
                        continue;
                    }

#line 1372
                    thread float3 qwi_0;

#line 1372
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1373
                    thread float qcosi_0;

#line 1373
                    thread float qplsa_0;

#line 1373
                    bool _S442 = restirLight_0(_S432, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_56);

                    if(_S442)
                    {

#line 1375
                        bool _S443 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_56);

#line 1375
                        _S419 = !_S443;

#line 1375
                    }
                    else
                    {

#line 1375
                        _S419 = false;

#line 1375
                    }

#line 1374
                    if(_S419)
                    {

#line 1374
                        phat_1 = q_4 + _S441;

#line 1374
                    }
                    else
                    {

#line 1374
                        phat_1 = q_4;

#line 1374
                    }

#line 1374
                    q_4 = phat_1;

#line 1345
                    k_5 = k_5 + 1U;

#line 1345
                }

#line 1336
            }
            else
            {

#line 1336
                q_4 = mInit_0;

#line 1336
            }

#line 1381
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1382
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1382
            }
            else
            {

#line 1382
                hasHistory_1 = false;

#line 1382
            }

#line 1382
            if(hasHistory_1)
            {

#line 1382
                selPhat_1 = wOut_0;

#line 1382
            }
            else
            {

#line 1382
                selPhat_1 = 0.0f;

#line 1382
            }

#line 1382
            (&r_6)->W_0 = selPhat_1;

#line 1330
        }

#line 1324
    }

#line 1385
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_56->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_56->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_56->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_56->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S444 = kernelContext_56->restir_0+(co_2 + 4U);

#line 1390
    if((&r_6)->occ_0)
    {

#line 1390
        selPhat_1 = 0.0f;

#line 1390
    }
    else
    {

#line 1390
        selPhat_1 = (&r_6)->W_0;

#line 1390
    }

#line 1390
    *_S444 = selPhat_1;
    *(kernelContext_56->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 119
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_57)
{

#line 119
    float _S445 = pf_0(45U, kernelContext_57);

#line 119
    float _S446 = pf_0(46U, kernelContext_57);

#line 119
    float _S447 = pf_0(47U, kernelContext_57);

#line 119
    float _S448 = pf_0(48U, kernelContext_57);

#line 119
    return float4(_S445, _S446, _S447, _S448);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_14, KernelContext_0 thread* kernelContext_58)
{

#line 53
    float4 _S449 = nrcBounds_0(kernelContext_58);

#line 53
    return saturate((p_14 - _S449.xyz) * float3(_S449.w) );
}


#line 29
float nrcLevelRes_0(uint l_2)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_2)));
}


#line 24
uint nrcHash_0(uint3 c_16, uint level_0)
{
    return ((((c_16.x) ^ (c_16.y * 2654435761U)) ^ (c_16.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_4, uint level_1, uint k_6, uint thread* slot_1, float thread* w_9)
{

    float3 s_11 = u_4 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_3 = floor(s_11);
    float3 t_8 = s_11 - f_3;
    uint _S450 = k_6 & 1U;

#line 47
    uint _S451 = (k_6 >> 1U) & 1U;

#line 47
    uint _S452 = (k_6 >> 2U) & 1U;
    uint3 c_17 = uint3(f_3) + uint3(_S450, _S451, _S452);

#line 48
    float _S453;
    if(_S450 != 0U)
    {

#line 49
        _S453 = t_8.x;

#line 49
    }
    else
    {

#line 49
        _S453 = 1.0f - t_8.x;

#line 49
    }

#line 49
    float _S454;

#line 49
    if(_S451 != 0U)
    {

#line 49
        _S454 = t_8.y;

#line 49
    }
    else
    {

#line 49
        _S454 = 1.0f - t_8.y;

#line 49
    }

#line 49
    float _S455 = _S453 * _S454;

#line 49
    if(_S452 != 0U)
    {

#line 49
        _S453 = t_8.z;

#line 49
    }
    else
    {

#line 49
        _S453 = 1.0f - t_8.z;

#line 49
    }

#line 49
    *w_9 = _S455 * _S453;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_17, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_10)
{

#line 55
    float _S456;

#line 55
    if(x_10 > 20.0f)
    {

#line 55
        _S456 = x_10;

#line 55
    }
    else
    {

#line 55
        _S456 = log(1.0f + exp(x_10));

#line 55
    }

#line 55
    return _S456;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_11;
    array<float, int(32)> a1_0;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_3;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_15, float3 n_10, KernelContext_0 thread* kernelContext_59)
{

#line 57
    uint k_7;

#line 57
    float f0_1;

    thread NrcAct_0 a_8;

#line 59
    float3 _S457 = nrcUnit_0(p_15, kernelContext_59);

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
            thread float w_10;
            nrcCorner_0(_S457, l_3, k_7, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_59->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_59->restir_0+(slot_2 + 1U));

#line 64
            k_7 = k_7 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S458 = 2U * l_3;

#line 72
        (&a_8)->x_11[_S458] = f0_1;
        (&a_8)->x_11[_S458 + 1U] = f1_0;

#line 61
        l_3 = l_3 + 1U;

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
        (&a_8)->x_11[16U + k_7] = n_10[k_7];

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
        float device* _S459 = kernelContext_59->restir_0+(524896U + j_5);

#line 79
        k_7 = 0U;

#line 79
        f0_1 = *_S459;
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
            float s_12 = f0_1 + *(kernelContext_59->restir_0+(524288U + j_5 * 19U + k_7)) * (&a_8)->x_11[k_7];

#line 80
            k_7 = k_7 + 1U;

#line 80
            f0_1 = s_12;

#line 80
        }

        (&a_8)->a1_0[j_5] = max(f0_1, 0.0f);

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
        float device* _S460 = kernelContext_59->restir_0+(525952U + j_5);

#line 86
        k_7 = 0U;

#line 86
        f0_1 = *_S460;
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
            float s_13 = f0_1 + *(kernelContext_59->restir_0+(524928U + j_5 * 32U + k_7)) * (&a_8)->a1_0[k_7];

#line 87
            k_7 = k_7 + 1U;

#line 87
            f0_1 = s_13;

#line 87
        }

        (&a_8)->a2_1[j_5] = max(f0_1, 0.0f);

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
        float device* _S461 = kernelContext_59->restir_0+(526080U + o_11);

#line 93
        k_7 = 0U;

#line 93
        f0_1 = *_S461;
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
            float s_14 = f0_1 + *(kernelContext_59->restir_0+(525984U + o_11 * 32U + k_7)) * (&a_8)->a2_1[k_7];

#line 94
            k_7 = k_7 + 1U;

#line 94
            f0_1 = s_14;

#line 94
        }

        (&a_8)->pre3_0[o_11] = f0_1;
        (&a_8)->y_3[o_11] = nrcSoftplus_0(f0_1);

#line 91
        o_11 = o_11 + 1U;

#line 91
    }

#line 99
    return a_8;
}

float3 nrcQuery_0(float3 p_16, float3 n_11, KernelContext_0 thread* kernelContext_60)
{

#line 102
    NrcAct_0 _S462 = nrcForward_0(p_16, n_11, kernelContext_60);

#line 102
    return _S462.y_3;
}


#line 241 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_3, float u2_3)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S463 = vh_0.x;

#line 244
    float _S464 = vh_0.y;

#line 244
    float lensq_0 = _S463 * _S463 + _S464 * _S464;

#line 244
    float3 t1_2;
    if(lensq_0 > 0.0f)
    {

#line 245
        t1_2 = float3(- _S464, _S463, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 245
    }
    else
    {

#line 245
        t1_2 = float3(1.0f, 0.0f, 0.0f);

#line 245
    }

    float r_7 = sqrt(u1_3);
    float phi_4 = 6.2831854820251465f * u2_3;
    float a_9 = r_7 * cos(phi_4);

    float s_15 = 0.5f * (1.0f + vh_0.z);
    float _S465 = 1.0f - a_9 * a_9;

#line 252
    float b_4 = (1.0f - s_15) * sqrt(_S465) + s_15 * (r_7 * sin(phi_4));
    float3 nh_0 = float3(a_9)  * t1_2 + float3(b_4)  * cross(vh_0, t1_2) + float3(sqrt(max(0.0f, _S465 - b_4 * b_4)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 798
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_9;
    float2 bary_2;
    bool hasBary_0;
};


#line 1583
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_8, uint pixel_8, KernelContext_0 thread* kernelContext_61)
{

#line 1583
    bool _S466;

#line 1583
    uint k_8;

#line 1583
    int chan_1;

#line 1583
    bool _S467;

#line 1583
    bool _S468;

#line 1583
    bool chooseEnv_0;

#line 1583
    bool track_0;

#line 1583
    float vv_0;

#line 1583
    float uc_1;

#line 1583
    float us_0;

#line 1583
    float _S469;

#line 1583
    float _S470 = pf_0(20U, kernelContext_61);

#line 1583
    float _S471 = pf_0(21U, kernelContext_61);

#line 1583
    float _S472 = pf_0(22U, kernelContext_61);

    float3 _S473 = float3(_S470, _S471, _S472);

#line 1585
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1586
        alive_0 = kernelContext_61->params_0[int(28)] != 0U;

#line 1586
    }
    else
    {

#line 1586
        alive_0 = false;

#line 1586
    }
    uint _S474 = kernelContext_61->params_0[int(5)];
    uint emitterCount_1 = kernelContext_61->params_0[int(23)];
    bool hasEnv_1 = kernelContext_61->params_0[int(24)] > 0U;

#line 1589
    float wDist_0;

    if(hasEnv_1)
    {

#line 1591
        if(emitterCount_1 > 0U)
        {

#line 1591
            wDist_0 = 0.5f;

#line 1591
        }
        else
        {

#line 1591
            wDist_0 = 1.0f;

#line 1591
        }

#line 1591
    }
    else
    {

#line 1591
        wDist_0 = 0.0f;

#line 1591
    }
    thread Rng_0 rng_9;
    (&rng_9)->state_1 = st_2->rng_0;


    thread float3 thr_3 = st_2->thr_0;

#line 1596
    float3 dir_2 = st_2->dir_0;

#line 1596
    uint cls_6 = st_2->cls_0;

#line 1596
    int chan_2 = st_2->chan_0;

#line 1596
    uint once_0 = 0U;

#line 1596
    float3 org_1 = st_2->org_0;



    for(;;)
    {

#line 1600
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1600
            chan_1 = chan_2;

#line 1600
            alive_0 = true;

#line 1600
            break;
        }

#line 1600
        float b1_2;

        if(kernelContext_61->params_0[int(101)] != 0U)
        {
            thread float tS_1;

#line 1604
            thread float gS_0;
            if(hq_0->hit_0)
            {

#line 1605
                b1_2 = hq_0->t_9;

#line 1605
            }
            else
            {

#line 1605
                b1_2 = 1.00000001504746622e+30f;

#line 1605
            }

#line 1605
            uint _S475 = volFreeFlight_0(org_1, dir_2, b1_2, depth_8, cls_6, &rng_9, &thr_3, &st_2->parts_0, &tS_1, &gS_0, kernelContext_61);
            if(_S475 == 2U)
            {

#line 1606
                chan_1 = chan_2;

#line 1606
                alive_0 = false;
                break;
            }

#line 1608
            if(_S475 == 1U)
            {
                if(restirCompiled_0)
                {

#line 1610
                    alive_0 = depth_8 == 0U;

#line 1610
                }
                else
                {

#line 1610
                    alive_0 = false;

#line 1610
                }

#line 1610
                if(alive_0)
                {

#line 1610
                    alive_0 = kernelContext_61->params_0[int(36)] != 0U;

#line 1610
                }
                else
                {

#line 1610
                    alive_0 = false;

#line 1610
                }

#line 1610
                if(alive_0)
                {

#line 1610
                    restirClear_0(pixel_8, kernelContext_61);

#line 1610
                }

                st_2->pathLen_0 = st_2->pathLen_0 + tS_1;
                float3 org_2 = org_1 + dir_2 * float3(tS_1) ;

#line 1613
                volumeNee_0(&st_2->parts_0, depth_8, cls_6, org_2, dir_2, gS_0, thr_3, &rng_9, kernelContext_61);

                float _S476 = Rng_next_0(&rng_9);

#line 1615
                float _S477 = Rng_next_0(&rng_9);

#line 1615
                float3 wi_9 = sampleHg_0(dir_2, gS_0, _S476, _S477);
                st_2->misPrev_0 = true;
                st_2->qPrev_0 = hgPhase_0(gS_0, dot(dir_2, wi_9));
                st_2->prevInst_0 = 0U;

                if(depth_8 >= (kernelContext_61->params_0)[int(82)])
                {
                    float pr_1 = clamp(max(thr_3.x, max(thr_3.y, thr_3.z)), 0.05000000074505806f, 0.94999998807907104f);
                    float _S478 = Rng_next_0(&rng_9);

#line 1623
                    if(_S478 > pr_1)
                    {

#line 1623
                        dir_2 = wi_9;

#line 1623
                        chan_1 = chan_2;

#line 1623
                        alive_0 = false;

#line 1623
                        org_1 = org_2;
                        break;
                    }

#line 1625
                    thr_3 = thr_3 / float3(pr_1) ;

#line 1620
                }

#line 1620
                dir_2 = wi_9;

#line 1620
                chan_1 = chan_2;

#line 1620
                alive_0 = true;

#line 1620
                org_1 = org_2;

#line 1627
                break;
            }

#line 1602
        }

#line 1602
        float wB_0;

#line 1630
        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1632
                alive_0 = depth_8 == 0U;

#line 1632
            }
            else
            {

#line 1632
                alive_0 = false;

#line 1632
            }

#line 1632
            if(alive_0)
            {

#line 1632
                alive_0 = kernelContext_61->params_0[int(36)] != 0U;

#line 1632
            }
            else
            {

#line 1632
                alive_0 = false;

#line 1632
            }

#line 1632
            if(alive_0)
            {

#line 1632
                restirClear_0(pixel_8, kernelContext_61);

#line 1632
            }


            if(depth_8 == 0U)
            {

#line 1635
                alive_0 = kernelContext_61->params_0[int(42)] != 0U;

#line 1635
            }
            else
            {

#line 1635
                alive_0 = false;

#line 1635
            }

#line 1635
            if(alive_0)
            {

#line 1635
                chan_1 = chan_2;

#line 1635
                alive_0 = false;


                break;
            }

#line 1638
            Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * _S473, kernelContext_61);



            if(hasEnv_1)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1647
                        alive_0 = depth_8 == 1U;

#line 1647
                    }
                    else
                    {

#line 1647
                        alive_0 = false;

#line 1647
                    }

#line 1647
                    if(alive_0)
                    {

#line 1647
                        wDist_0 = 1.0f;

#line 1647
                    }

#line 1647
                    float _S479 = envPdf_0(dir_2, kernelContext_61);

#line 1647
                    float pl_2 = wDist_0 * _S479;
                    float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_2 * pl_2;
                    if(den_1 > 0.0f)
                    {

#line 1649
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 1649
                    }
                    else
                    {

#line 1649
                        wDist_0 = 1.0f;

#line 1649
                    }

#line 1649
                    wB_0 = wDist_0;

#line 1645
                }
                else
                {

#line 1645
                    wB_0 = 1.0f;

#line 1645
                }

#line 1645
                float3 _S480 = envRadiance_0(dir_2, kernelContext_61);

#line 1645
                Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * _S480 * float3(wB_0) , kernelContext_61);

#line 1642
            }

#line 1642
            chan_1 = chan_2;

#line 1642
            alive_0 = false;

#line 1653
            break;
        }

#line 1653
        uint _S481 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;

#line 1656
        uint _S482 = hq_0->prim_2;
        uint tri_3 = kernelContext_61->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_61->instances_0[inst_5];
        uint i0_1 = kernelContext_61->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_61->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_61->indices_0[tri_3 + 2U] + vo_3;

#line 1661
        InstXform_0 _S483 = loadInstXform_0(inst_5 + 4U, kernelContext_61);

#line 1661
        float3 _S484 = vertexPos_0(i0_1, kernelContext_61);

#line 1661
        thread InstXform_0 _S485 = _S483;

#line 1661
        float3 _S486 = xformPoint_0(&_S485, _S484);

#line 1661
        float3 _S487 = vertexPos_0(i1_1, kernelContext_61);

#line 1661
        thread InstXform_0 _S488 = _S483;

#line 1661
        float3 _S489 = xformPoint_0(&_S488, _S487);

#line 1661
        float3 _S490 = vertexPos_0(i2_1, kernelContext_61);

#line 1661
        thread InstXform_0 _S491 = _S483;

#line 1661
        float3 _S492 = xformPoint_0(&_S491, _S490);

#line 1667
        float3 e1_1 = _S489 - _S486;
        float3 e2_1 = _S492 - _S486;
        float3 _S493 = cross(e1_1, e2_1);

#line 1669
        float3 nOut_0 = normalize(_S493);
        float3 wo_1 = - dir_2;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1671
        float3 ng_1;
        if(outside_1)
        {

#line 1672
            ng_1 = nOut_0;

#line 1672
        }
        else
        {

#line 1672
            ng_1 = - nOut_0;

#line 1672
        }

#line 1672
        float _S494 = hq_0->t_9;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_9;
        float3 hit_1 = org_1 + dir_2 * float3(_S494) ;

#line 1675
        float b2_2;

#line 1681
        if(hq_0->hasBary_0)
        {

            float _S495 = hq_0->bary_2.y;

#line 1684
            b1_2 = hq_0->bary_2.x;

#line 1684
            b2_2 = _S495;

#line 1681
        }
        else
        {

#line 1688
            float3 e3_0 = hit_1 - _S486;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S496 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S497 = dot(e3_0, e1_1);

#line 1693
            float _S498 = dot(e3_0, e2_1);
            float _S499 = (d11_0 * _S498 - d12_0 * _S497) / _S496;

#line 1694
            b1_2 = (d22_0 * _S497 - d12_0 * _S498) / _S496;

#line 1694
            b2_2 = _S499;

#line 1681
        }

#line 1681
        float3 ns_2;

#line 1681
        float3 p_17;

#line 1681
        float3 n_12;

#line 1681
        float3 albedo_2;

#line 1681
        uint lobeCls_0;

#line 1697
        if(kernelContext_61->params_0[int(81)] != 0U)
        {

#line 1697
            float _S500 = opacityAt_0(_S481, _S482, float2(b1_2, b2_2), kernelContext_61);


            if(_S500 < 1.0f)
            {

#line 1700
                float _S501 = Rng_next_0(&rng_9);

#line 1700
                _S466 = _S501 >= _S500;

#line 1700
            }
            else
            {

#line 1700
                _S466 = false;

#line 1700
            }

#line 1700
            if(_S466)
            {
                uint miPass_0 = kernelContext_61->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_61->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1704
                    alive_0 = volDens_0 > 0.0f;

#line 1704
                }
                else
                {

#line 1704
                    alive_0 = false;

#line 1704
                }

#line 1704
                if(alive_0)
                {

#line 1704
                    alive_0 = outside_1;

#line 1704
                }
                else
                {

#line 1704
                    alive_0 = false;

#line 1704
                }

#line 1704
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_61->materials_0[miPass_0 + 28U], kernelContext_61->materials_0[miPass_0 + 29U], kernelContext_61->materials_0[miPass_0 + 30U]);
                    float3 _S502 = float3(1.0f) ;

#line 1707
                    float3 sigmaA_0 = ((_S502 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S503 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1708
                    k_8 = 0U;

#line 1708
                    ns_2 = _S503;

#line 1708
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1711
                        if(k_8 < 6U)
                        {
                        }
                        else
                        {

#line 1711
                            alive_0 = false;

#line 1711
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_2;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_61->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1720
                            bool _S504 = ((&wq_0)->next());

#line 1720
                            if(_S504)
                            {
                            }
                            else
                            {

#line 1720
                                break;
                            }

#line 1720
                        }
                        uint _S505 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1721
                        if(_S505 != 1U)
                        {

#line 1721
                            alive_0 = false;
                            break;
                        }

#line 1723
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S506 = ((&wq_0)->get_committed_instance_id());

#line 1725
                        uint _S507 = ((&wq_0)->get_committed_primitive_id());

#line 1725
                        float2 _S508 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1725
                        float _S509 = opacityAt_0(_S506, _S507, _S508, kernelContext_61);
                        if(_S509 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_2 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_8 = k_8 + 1U;

#line 1729
                            ns_2 = wOrg_0;

#line 1729
                            wDist_0 = wDist_1;

#line 1711
                            continue;
                        }

#line 1711
                        alive_0 = true;

#line 1711
                        wDist_0 = wDist_1;

#line 1732
                        break;
                    }
                    if(alive_0)
                    {

#line 1734
                        p_17 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1734
                    }
                    else
                    {

#line 1734
                        p_17 = float3(0.0f) ;

#line 1734
                    }
                    if(hasEnv_1)
                    {

#line 1735
                        float3 _S510 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_61);

#line 1735
                        n_12 = _S510;

#line 1735
                    }
                    else
                    {

#line 1735
                        n_12 = _S473;

#line 1735
                    }

                    float3 _S511 = float3(0.0f) ;

#line 1737
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1738
                        if(lobeCls_0 < _S474)
                        {
                        }
                        else
                        {

#line 1738
                            albedo_2 = _S511;

#line 1738
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_61->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_61->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_61->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_61->lights_0[so_1 + 7U])))));
                            float _S512 = sWi_0.y;

#line 1744
                            if(_S512 > 0.0f)
                            {

#line 1744
                                bool _S513 = occluded_0(hit_1 + ng_1 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_61);

#line 1744
                                _S466 = !_S513;

#line 1744
                            }
                            else
                            {

#line 1744
                                _S466 = false;

#line 1744
                            }

#line 1744
                            if(_S466)
                            {

#line 1744
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_61->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_61->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_61->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_61->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S512)) , _S511, float3(0.2800000011920929f) );

#line 1744
                            }
                            else
                            {

#line 1744
                                albedo_2 = _S511;

#line 1744
                            }

#line 1749
                            break;
                        }

#line 1738
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1738
                    }

#line 1738
                    Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * (_S502 - p_17) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2)), kernelContext_61);

#line 1754
                    if(!alive_0)
                    {

#line 1754
                        chan_1 = chan_2;

#line 1754
                        alive_0 = false;


                        break;
                    }
                    thr_3 = thr_3 * p_17;

#line 1704
                }

#line 1761
                float3 _S514 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1761
                chan_1 = chan_2;

#line 1761
                alive_0 = true;

#line 1761
                org_1 = _S514;
                break;
            }

#line 1697
        }

#line 1697
        float3 _S515 = float3(9.9999997473787516e-05f) ;

#line 1766
        float3 _S516 = ng_1 * _S515;

#line 1766
        float3 _S517 = hit_1 + _S516;
        bool _S518 = depth_8 == 1U;

#line 1767
        if(_S518)
        {

#line 1767
            _S466 = st_2->gi_0;

#line 1767
        }
        else
        {

#line 1767
            _S466 = false;

#line 1767
        }

#line 1767
        if(_S466)
        {

            uint _S519 = restirBase_0(pixel_8, kernelContext_61->params_0[int(6)] & 1U);

#line 1770
            k_8 = 0U;
            for(;;)
            {

#line 1771
                if(k_8 < 3U)
                {
                }
                else
                {

#line 1771
                    break;
                }
                *(kernelContext_61->restir_0+(_S519 + 16U + k_8)) = hit_1[k_8];
                *(kernelContext_61->restir_0+(_S519 + 19U + k_8)) = ng_1[k_8];

#line 1771
                k_8 = k_8 + 1U;

#line 1771
            }

#line 1776
            *(kernelContext_61->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1767
        }

#line 1781
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1781
        float3 _S520 = vertexNormal_0(i0_1, kernelContext_61);

#line 1781
        float3 _S521 = vertexNormal_0(i1_1, kernelContext_61);

#line 1781
        float3 _S522 = vertexNormal_0(i2_1, kernelContext_61);

#line 1781
        float3 _S523 = float3(b0_1) ;



        float3 nsObj_1 = _S523 * _S520 + float3(b1_2)  * _S521 + float3(b2_2)  * _S522;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1787
            thread InstXform_0 _S524 = _S483;

#line 1787
            NormalXform_0 _S525 = makeNormalXform_0(&_S524);

#line 1787
            thread NormalXform_0 _S526 = _S525;

#line 1787
            float3 _S527 = xformNormal_0(&_S526, _S520);

#line 1787
            thread NormalXform_0 _S528 = _S525;

#line 1787
            float3 _S529 = xformNormal_0(&_S528, _S521);

#line 1787
            thread NormalXform_0 _S530 = _S525;

#line 1787
            float3 _S531 = xformNormal_0(&_S530, _S522);

#line 1793
            float3 ns_3 = normalize(_S523 * _S527 + float3(b1_2)  * _S529 + float3(b2_2)  * _S531);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1794
                ns_2 = - ns_3;

#line 1794
            }
            else
            {

#line 1794
                ns_2 = ns_3;

#line 1794
            }

#line 1794
            p_17 = shadingPointOffset_0(hit_1, _S486, _S489, _S492, _S527, _S529, _S531, b1_2, b2_2, ng_1) + _S516;

#line 1787
        }
        else
        {

#line 1787
            ns_2 = nOut_0;

#line 1787
            p_17 = _S517;

#line 1787
        }

#line 1799
        if(outside_1)
        {

#line 1799
            n_12 = ns_2;

#line 1799
        }
        else
        {

#line 1799
            n_12 = - ns_2;

#line 1799
        }


        uint _S532 = inst_5 + 2U;

#line 1802
        uint mi_2 = kernelContext_61->instances_0[_S532] * 32U;
        float3 albedo_3 = float3(kernelContext_61->materials_0[mi_2], kernelContext_61->materials_0[mi_2 + 1U], kernelContext_61->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_61->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_61->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_61->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_61->materials_0[mi_2 + 13U]);
        float2 _S533 = float2(1.0f) ;
        float3 _S534 = float3(1.0f) ;

#line 1810
        bool _S535;

#line 1810
        float3 texEmission_0;

#line 1810
        float3 n_13;

#line 1810
        float3 n_14;

#line 1810
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            uint _S536 = 2U * i0_1;

#line 1813
            float2 uv0_2 = float2(kernelContext_61->uvs_0[_S536], kernelContext_61->uvs_0[_S536 + 1U]);
            uint _S537 = 2U * i1_1;
            uint _S538 = 2U * i2_1;
            float2 _S539 = float2(kernelContext_61->uvs_0[_S537], kernelContext_61->uvs_0[_S537 + 1U]) - uv0_2;

#line 1816
            float2 _S540 = float2(kernelContext_61->uvs_0[_S538], kernelContext_61->uvs_0[_S538 + 1U]) - uv0_2;

#line 1816
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S539 + float2(b2_2)  * _S540;


            float _S541 = _S539.x;

#line 1819
            float _S542 = _S540.y;

#line 1819
            float _S543 = _S541 * _S542;

#line 1819
            float _S544 = _S539.y;

#line 1819
            float _S545 = _S540.x;

#line 1819
            float uvPerWorld_0 = sqrt(abs(_S543 - _S544 * _S545) / max(length(_S493), 9.99999968265522539e-21f));
            float _S546 = st_2->pathLen_0;

#line 1820
            float _S547 = pf_0(27U, kernelContext_61);

#line 1820
            float footprint_1 = _S546 * _S547 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1821
                float3 _S548 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_61);

#line 1821
                albedo_2 = albedo_3 * _S548;

#line 1821
            }
            else
            {

#line 1821
                albedo_2 = albedo_3;

#line 1821
            }

            if(texMR_0 > 0U)
            {

#line 1823
                float3 _S549 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_61);

#line 1823
                texRM_0 = _S549.yz;

#line 1823
            }
            else
            {

#line 1823
                texRM_0 = _S533;

#line 1823
            }

            if(texEm_0 > 0U)
            {

#line 1825
                float3 _S550 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_61);

#line 1825
                texEmission_0 = _S550;

#line 1825
            }
            else
            {

#line 1825
                texEmission_0 = _S534;

#line 1825
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S543 - _S545 * _S544;

#line 1830
                float3 _S551 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S542)  - e2_1 * float3(_S544) ) / _S551;
                float3 dPdv_1 = (e2_1 * float3(_S541)  - e1_1 * float3(_S545) ) / _S551;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1834
                    _S535 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1834
                }
                else
                {

#line 1834
                    _S535 = false;

#line 1834
                }

#line 1834
                if(_S535)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1838
                        n_13 = - bt_2;

#line 1838
                    }
                    else
                    {

#line 1838
                        n_13 = bt_2;

#line 1838
                    }

#line 1838
                    float3 _S552 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_61);

                    float3 nt_1 = _S552 * float3(2.0f)  - float3(1.0f) ;
                    uint _S553 = mi_2 + 14U;

#line 1841
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_61->materials_0[_S553]))  * tg_3 + float3((nt_1.y * kernelContext_61->materials_0[_S553]))  * n_13 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1842
                        n_14 = ns_4;

#line 1842
                    }
                    else
                    {

#line 1842
                        n_14 = - ns_4;

#line 1842
                    }

#line 1842
                    n_13 = n_14;

#line 1834
                }
                else
                {

#line 1834
                    n_13 = n_12;

#line 1834
                }

#line 1827
            }
            else
            {

#line 1827
                n_13 = n_12;

#line 1827
            }

#line 1811
        }
        else
        {

#line 1811
            n_13 = n_12;

#line 1811
            texEmission_0 = _S534;

#line 1811
            texRM_0 = _S533;

#line 1811
            albedo_2 = albedo_3;

#line 1811
        }

#line 1848
        float woN_0 = dot(n_13, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1849
            n_14 = normalize(n_13 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1849
        }
        else
        {

#line 1849
            n_14 = n_13;

#line 1849
        }


        float3 _S554 = float3(kernelContext_61->materials_0[mi_2 + 3U], kernelContext_61->materials_0[mi_2 + 4U], kernelContext_61->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1854
            uint _S555 = emitMask_0(_S481, kernelContext_61);

#line 1854
            uint _S556 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_61);

#line 1854
            _S535 = (_S555 & _S556) == 0U;

#line 1854
        }
        else
        {

#line 1854
            _S535 = false;

#line 1854
        }

#line 1854
        float3 le_1;

#line 1854
        if(_S535)
        {

#line 1854
            le_1 = float3(0.0f) ;

#line 1854
        }
        else
        {

#line 1854
            le_1 = _S554;

#line 1854
        }

#line 1854
        bool _S557;

#line 1854
        bool _S558;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_61->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1860
                _S557 = eb_0 != 0U;

#line 1860
            }
            else
            {

#line 1860
                _S557 = false;

#line 1860
            }

#line 1860
            if(_S557)
            {
                uint e_3 = (eb_0 - 1U + _S482) * 16U;
                float _S559 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1864
                    _S558 = _S518;

#line 1864
                }
                else
                {

#line 1864
                    _S558 = false;

#line 1864
                }

#line 1864
                if(_S558)
                {

#line 1864
                    wB_0 = 1.0f;

#line 1864
                }
                else
                {

#line 1864
                    wB_0 = 1.0f - wDist_0;

#line 1864
                }

#line 1864
                float pl_3 = wB_0 * kernelContext_61->emitters_0[e_3 + 13U] * _S494 * _S494 / (kernelContext_61->emitters_0[e_3 + 12U] * _S559);

#line 1864
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3);

#line 1860
            }
            else
            {

#line 1860
                wB_0 = 1.0f;

#line 1860
            }

#line 1860
            Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * le_1 * float3(wB_0) , kernelContext_61);

#line 1868
            if(_S518)
            {

#line 1868
                _S558 = st_2->gi_0;

#line 1868
            }
            else
            {

#line 1868
                _S558 = false;

#line 1868
            }

#line 1868
            if(_S558)
            {


                uint _S560 = restirScratch_0(pixel_8) + 18U;

#line 1872
                k_8 = 0U;
                for(;;)
                {

#line 1873
                    if(k_8 < 3U)
                    {
                    }
                    else
                    {

#line 1873
                        break;
                    }

#line 1874
                    float device* _S561 = kernelContext_61->restir_0+(_S560 + k_8);

#line 1874
                    *_S561 = *_S561 + (thr_3 * le_1 * float3(wB_0) )[k_8];

#line 1873
                    k_8 = k_8 + 1U;

#line 1873
                }

#line 1868
            }

#line 1856
        }

#line 1877
        float metallic_1 = kernelContext_61->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_61->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_61->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_61->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_61->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1882
            _S557 = transmission_2 > 0.0f;

#line 1882
        }
        else
        {

#line 1882
            _S557 = false;

#line 1882
        }

#line 1882
        float eta_2;

#line 1882
        float sss_0;

#line 1882
        if(_S557)
        {


            if(chan_2 < int(0))
            {
                float _S562 = Rng_next_0(&rng_9);

#line 1888
                int _S563 = min(int(_S562 * 3.0f), int(2));
                if(_S563 == int(0))
                {

#line 1889
                    wB_0 = 1.0f;

#line 1889
                }
                else
                {

#line 1889
                    wB_0 = 0.0f;

#line 1889
                }

#line 1889
                if(_S563 == int(1))
                {

#line 1889
                    eta_2 = 1.0f;

#line 1889
                }
                else
                {

#line 1889
                    eta_2 = 0.0f;

#line 1889
                }

#line 1889
                if(_S563 == int(2))
                {

#line 1889
                    sss_0 = 1.0f;

#line 1889
                }
                else
                {

#line 1889
                    sss_0 = 0.0f;

#line 1889
                }

#line 1889
                thr_3 = thr_3 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1889
                chan_1 = _S563;

#line 1886
            }
            else
            {

#line 1886
                chan_1 = chan_2;

#line 1886
            }

#line 1886
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1882
        }
        else
        {

#line 1882
            wB_0 = ior_2;

#line 1882
            chan_1 = chan_2;

#line 1882
        }

#line 1895
        if(_S518)
        {

#line 1895
            _S558 = st_2->gi_0;

#line 1895
        }
        else
        {

#line 1895
            _S558 = false;

#line 1895
        }

#line 1895
        bool _S564;

#line 1895
        if(_S558)
        {

#line 1895
            _S564 = transmission_2 > 0.0f;

#line 1895
        }
        else
        {

#line 1895
            _S564 = false;

#line 1895
        }

#line 1895
        if(_S564)
        {

#line 1896
            *(kernelContext_61->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1895
        }

        float _S565 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1898
            eta_2 = wB_0;

#line 1898
        }
        else
        {

#line 1898
            eta_2 = 1.0f / wB_0;

#line 1898
        }

        if(sssCompiled_0)
        {

#line 1900
            sss_0 = kernelContext_61->materials_0[mi_2 + 24U];

#line 1900
        }
        else
        {

#line 1900
            sss_0 = 0.0f;

#line 1900
        }

#line 1900
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1901
            sssRad_1 = float3(kernelContext_61->materials_0[mi_2 + 25U], kernelContext_61->materials_0[mi_2 + 26U], kernelContext_61->materials_0[mi_2 + 27U]);

#line 1901
        }
        else
        {

#line 1901
            sssRad_1 = float3(0.0f) ;

#line 1901
        }
        float _S566 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1902
        bool _S567;
        if(sssCompiled_0)
        {

#line 1903
            _S567 = outside_1;

#line 1903
        }
        else
        {

#line 1903
            _S567 = false;

#line 1903
        }

#line 1903
        bool _S568;

#line 1903
        if(_S567)
        {

#line 1903
            _S568 = sss_0 > 0.0010000000474974513f;

#line 1903
        }
        else
        {

#line 1903
            _S568 = false;

#line 1903
        }

#line 1903
        bool _S569;

#line 1903
        if(_S568)
        {

#line 1903
            _S569 = _S566 > 9.9999997473787516e-06f;

#line 1903
        }
        else
        {

#line 1903
            _S569 = false;

#line 1903
        }

#line 1903
        bool _S570;

#line 1903
        if(_S569)
        {

#line 1903
            _S570 = metallic_1 < 0.99900001287460327f;

#line 1903
        }
        else
        {

#line 1903
            _S570 = false;

#line 1903
        }

#line 1903
        bool useRwSss_0;

#line 1903
        if(_S570)
        {

#line 1903
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1903
        }
        else
        {

#line 1903
            useRwSss_0 = false;

#line 1903
        }

#line 1903
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1904
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1904
        }
        else
        {

#line 1904
            sssEff_0 = 0.0f;

#line 1904
        }

        thread float3 T_2;

#line 1906
        thread float3 B_2;
        basis_0(n_14, &T_2, &B_2);
        float _S571 = max(dot(wo_1, n_14), 9.9999997473787516e-05f);

#line 1908
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S571);
        float fSel_1 = fresnelDielectric_0(_S571, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S565;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1920
        bool _S572;
        if(kernelContext_61->params_0[int(29)] != 0U)
        {

#line 1921
            _S572 = transmission_2 > 0.0f;

#line 1921
        }
        else
        {

#line 1921
            _S572 = false;

#line 1921
        }

#line 1921
        bool _S573;

#line 1921
        if(_S572)
        {

#line 1921
            _S573 = rough_1 > 0.0f;

#line 1921
        }
        else
        {

#line 1921
            _S573 = false;

#line 1921
        }

#line 1921
        if(_S573)
        {

#line 1921
            float _S574 = dielectricAlbedo_0(_S571, rough_1, wB_0, outside_1, kernelContext_61);
            (&surf_3)->tComp_0 = 1.0f / max(_S574, 0.10000000149011612f);

#line 1921
        }

#line 1921
        float _S575;


        if(outside_1)
        {

#line 1924
            _S575 = kernelContext_61->materials_0[mi_2 + 15U];

#line 1924
        }
        else
        {

#line 1924
            _S575 = 0.0f;

#line 1924
        }

#line 1924
        (&surf_3)->coat_0 = _S575;
        uint _S576 = mi_2 + 16U;

#line 1925
        (&surf_3)->coatAlpha_0 = max(kernelContext_61->materials_0[_S576] * kernelContext_61->materials_0[_S576], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S571, 1.5f);
        (&surf_3)->coatP_0 = _S575 * coatF_0;

#line 1927
        float3 _S577;
        if(outside_1)
        {

#line 1928
            _S577 = float3(kernelContext_61->materials_0[mi_2 + 18U], kernelContext_61->materials_0[mi_2 + 19U], kernelContext_61->materials_0[mi_2 + 20U]);

#line 1928
        }
        else
        {

#line 1928
            _S577 = float3(0.0f) ;

#line 1928
        }

#line 1928
        (&surf_3)->sheenColor_0 = _S577;
        float _S578 = max(_S577.x, max(_S577.y, _S577.z));
        float _S579 = max(kernelContext_61->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S579 * _S579;

#line 1931
        float _S580;
        if(_S578 > 0.0f)
        {

#line 1932
            float _S581 = sheenAlbedo_0(_S571, _S579, kernelContext_61);

#line 1932
            _S580 = _S578 * _S581;

#line 1932
        }
        else
        {

#line 1932
            _S580 = 0.0f;

#line 1932
        }

#line 1932
        (&surf_3)->sheenP_0 = _S580;

#line 1932
        bool _S582;

#line 1939
        if(sssCompiled_0)
        {

#line 1939
            _S582 = sssEff_0 > 0.0f;

#line 1939
        }
        else
        {

#line 1939
            _S582 = false;

#line 1939
        }

#line 1939
        float metallic_2;

#line 1939
        float transmission_3;

#line 1939
        float diffSurfaceShare_0;

#line 1939
        float neeSurfaceScale_0;

#line 1939
        float fSel_2;

#line 1939
        float pSssBranch_0;

#line 1939
        float3 p_18;

#line 1939
        float3 n_15;

#line 1939
        float3 woL_7;

#line 1939
        float3 ng_2;

#line 1939
        float3 hit_2;

#line 1939
        float3 albedo_4;

#line 1939
        if(_S582)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S583 = Rng_next_0(&rng_9);

#line 1943
            if(_S583 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1945
                thread float3 ngExit_1;

#line 1945
                thread float3 nExit_1;

#line 1945
                thread float3 rwThr_1;

#line 1945
                bool _S584 = randomWalkSss_0(_S481, hit_1, ng_1, albedo_2, sssRad_1, &rng_9, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_61);
                if(!_S584)
                {

#line 1946
                    alive_0 = false;
                    break;
                }


                float3 _S585 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S586 = float3(0.0f, 0.0f, 1.0f);
                thr_3 = thr_3 * rwThr_1;

#line 1959
                (&surf_3)->albedo_1 = _S534;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = float3(0.0f) ;

#line 1966
                metallic_2 = 0.0f;

#line 1966
                transmission_3 = 0.0f;

#line 1966
                p_18 = _S585;

#line 1966
                n_15 = nExit_1;

#line 1966
                woL_7 = _S586;

#line 1966
                diffSurfaceShare_0 = 1.0f;

#line 1966
                neeSurfaceScale_0 = 1.0f;

#line 1966
                fSel_2 = 0.0f;

#line 1966
                pSssBranch_0 = 0.0f;

#line 1966
                ng_2 = ngExit_1;

#line 1966
                hit_2 = pExit_1;

#line 1966
                albedo_4 = _S534;

#line 1943
            }
            else
            {

#line 1971
                float _S587 = 1.0f - sssEff_0;
                float _S588 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1972
                metallic_2 = metallic_1;

#line 1972
                transmission_3 = transmission_2;

#line 1972
                p_18 = p_17;

#line 1972
                n_15 = n_14;

#line 1972
                woL_7 = woL_6;

#line 1972
                diffSurfaceShare_0 = _S587;

#line 1972
                neeSurfaceScale_0 = _S588;

#line 1972
                fSel_2 = fSel_1;

#line 1972
                pSssBranch_0 = pSssBranch_1;

#line 1972
                ng_2 = ng_1;

#line 1972
                hit_2 = hit_1;

#line 1972
                albedo_4 = albedo_2;

#line 1943
            }

#line 1939
        }
        else
        {

#line 1939
            metallic_2 = metallic_1;

#line 1939
            transmission_3 = transmission_2;

#line 1939
            p_18 = p_17;

#line 1939
            n_15 = n_14;

#line 1939
            woL_7 = woL_6;

#line 1939
            diffSurfaceShare_0 = 1.0f;

#line 1939
            neeSurfaceScale_0 = 1.0f;

#line 1939
            fSel_2 = fSel_1;

#line 1939
            pSssBranch_0 = 0.0f;

#line 1939
            ng_2 = ng_1;

#line 1939
            hit_2 = hit_1;

#line 1939
            albedo_4 = albedo_2;

#line 1939
        }

#line 1939
        bool _S589;

#line 1978
        if(nrcCompiled_0)
        {

#line 1978
            _S589 = kernelContext_61->params_0[int(44)] != 0U;

#line 1978
        }
        else
        {

#line 1978
            _S589 = false;

#line 1978
        }

#line 1978
        bool _S590;

#line 1978
        if(_S589)
        {

#line 1978
            _S590 = _S518;

#line 1978
        }
        else
        {

#line 1978
            _S590 = false;

#line 1978
        }

#line 1978
        bool _S591;

#line 1978
        if(_S590)
        {

#line 1978
            _S591 = cls_6 == 0U;

#line 1978
        }
        else
        {

#line 1978
            _S591 = false;

#line 1978
        }

#line 1978
        bool _S592;

#line 1978
        if(_S591)
        {

#line 1978
            _S592 = !st_2->gi_0;

#line 1978
        }
        else
        {

#line 1978
            _S592 = false;

#line 1978
        }

#line 1978
        bool _S593;

#line 1978
        if(_S592)
        {

#line 1978
            bool _S594 = nrcFallback_0(pixel_8, kernelContext_61);

#line 1978
            _S593 = !_S594;

#line 1978
        }
        else
        {

#line 1978
            _S593 = false;

#line 1978
        }

#line 1978
        bool _S595;
        if(_S593)
        {

#line 1979
            _S595 = metallic_2 == 0.0f;

#line 1979
        }
        else
        {

#line 1979
            _S595 = false;

#line 1979
        }

#line 1979
        bool _S596;

#line 1979
        if(_S595)
        {

#line 1979
            _S596 = transmission_3 == 0.0f;

#line 1979
        }
        else
        {

#line 1979
            _S596 = false;

#line 1979
        }

#line 1979
        bool _S597;

#line 1979
        if(_S596)
        {

#line 1979
            _S597 = ((&surf_3)->coat_0) == 0.0f;

#line 1979
        }
        else
        {

#line 1979
            _S597 = false;

#line 1979
        }

#line 1979
        bool _S598;

#line 1979
        if(_S597)
        {

#line 1979
            _S598 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1979
        }
        else
        {

#line 1979
            _S598 = false;

#line 1979
        }

#line 1979
        bool _S599;

#line 1979
        if(_S598)
        {

#line 1979
            _S599 = sssEff_0 <= 0.0099999997764825821f;

#line 1979
        }
        else
        {

#line 1979
            _S599 = false;

#line 1979
        }

#line 1979
        bool nrcCut_0;
        if(_S599)
        {

#line 1980
            nrcCut_0 = kernelContext_61->params_0[int(101)] == 0U;

#line 1980
        }
        else
        {

#line 1980
            nrcCut_0 = false;

#line 1980
        }

#line 1980
        k_8 = 0U;



        for(;;)
        {

#line 1984
            if(k_8 < _S474)
            {
            }
            else
            {

#line 1984
                break;
            }
            uint o_12 = k_8 * 16U;

            bool virt_0 = kernelContext_61->lights_0[o_12] == 3U;
            if(virt_0)
            {

#line 1989
                if(alive_0)
                {

#line 1989
                    _S467 = depth_8 == 0U;

#line 1989
                }
                else
                {

#line 1989
                    _S467 = false;

#line 1989
                }

#line 1989
                _S467 = !_S467;

#line 1989
            }
            else
            {

#line 1989
                _S467 = false;

#line 1989
            }

#line 1989
            if(_S467)
            {

#line 1990
                k_8 = k_8 + 1U;

#line 1984
                continue;
            }

#line 1992
            uint _S600 = kernelContext_61->lights_0[o_12 + 14U];

#line 1992
            uint _S601 = recvMask_0(_S481, kernelContext_61);

#line 1992
            if((_S600 & _S601) == 0U)
            {

#line 1993
                k_8 = k_8 + 1U;

#line 1984
                continue;
            }

#line 1994
            thread float3 wi_10;
            thread float dist_7;

#line 1995
            float3 _S602 = deltaLight_0(o_12, p_18, &wi_10, &dist_7, kernelContext_61);

            float c_18 = dot(n_15, wi_10);
            if(c_18 > 0.0f)
            {

#line 1998
                bool _S603 = occluded_0(p_18, wi_10, dist_7 - 0.0010000000474974513f, kernelContext_61);


                if(alive_0)
                {

#line 2001
                    track_0 = depth_8 == 0U;

#line 2001
                }
                else
                {

#line 2001
                    track_0 = false;

#line 2001
                }
                bool _S604 = !_S603;

#line 2002
                if(_S604)
                {

#line 2002
                    _S468 = true;

#line 2002
                }
                else
                {

#line 2002
                    _S468 = track_0;

#line 2002
                }

#line 2002
                if(_S468)
                {
                    float3 _S605 = float3(dot(wi_10, T_2), dot(wi_10, B_2), c_18);

#line 2004
                    thread Surface_0 _S606 = surf_3;

#line 2004
                    Lobes_0 _S607 = evalLobes_0(&_S606, woL_7, _S605, kernelContext_61);

#line 2004
                    thread Lobes_0 l_4 = _S607;
                    float3 _S608 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2005
                    (&l_4)->diffuse_0 = _S608;
                    float3 cd_1 = thr_3 * _S608 * _S602 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_3 * (&l_4)->specular_1 * _S602 * float3(neeSurfaceScale_0) ;
                    if(_S604)
                    {

#line 2008
                        chooseEnv_0 = !virt_0;

#line 2008
                    }
                    else
                    {

#line 2008
                        chooseEnv_0 = false;

#line 2008
                    }

#line 2008
                    if(chooseEnv_0)
                    {

#line 2008
                        float3 _S609 = volTr_0(p_18, wi_10, dist_7 - 0.0010000000474974513f, &rng_9, kernelContext_61);

#line 2008
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, (cd_1 + cs_1) * _S609, cd_1 * _S609, cs_1 * _S609, kernelContext_61);

#line 2008
                    }

#line 2013
                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2015
                            vv_0 = 0.0f;

#line 2015
                        }
                        else
                        {

#line 2015
                            vv_0 = lum_0(cd_1 + cs_1);

#line 2015
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S603)
                        {

#line 2017
                            uc_1 = 0.0f;

#line 2017
                        }
                        else
                        {

#line 2017
                            uc_1 = vv_0;

#line 2017
                        }

#line 2017
                        st_2->visLit_0 = st_2->visLit_0 + uc_1;
                        uint _S610 = kernelContext_61->lights_0[o_12 + 13U];

#line 2018
                        float3 _S611 = float3(c_18) ;

#line 2018
                        float3 _S612 = cd_1 / _S611;

#line 2018
                        float3 _S613 = cs_1 / _S611;

#line 2018
                        float3 _S614 = wi_10;

#line 2018
                        if(_S603)
                        {

#line 2018
                            us_0 = 0.0f;

#line 2018
                        }
                        else
                        {

#line 2018
                            us_0 = 1.0f;

#line 2018
                        }

#line 2018
                        if(_S603)
                        {

#line 2018
                            _S469 = 0.0f;

#line 2018
                        }
                        else
                        {

#line 2018
                            _S469 = c_18;

#line 2018
                        }

#line 2018
                        addSlot_0(pixel_8, _S610, _S612, _S613, _S614, us_0, _S469, kernelContext_61);

#line 2013
                    }

#line 2002
                }

#line 1998
            }

#line 1984
            k_8 = k_8 + 1U;

#line 1984
        }

#line 2027
        uint _S615 = _S481 + 1U;

#line 2027
        uint objMat_4 = packObjMat_0(_S615, kernelContext_61->instances_0[_S532] + 1U);

#line 2027
        float _S616 = pf_0(11U, kernelContext_61);

#line 2027
        float _S617 = pf_0(15U, kernelContext_61);

#line 2027
        float _S618 = pf_0(19U, kernelContext_61);
        float3 camOrg_0 = float3(_S616, _S617, _S618);

#line 2028
        float _S619 = pf_0(10U, kernelContext_61);

#line 2028
        float _S620 = pf_0(14U, kernelContext_61);

#line 2028
        float _S621 = pf_0(18U, kernelContext_61);

        float _S622 = max(dot(p_18 - camOrg_0, - float3(_S619, _S620, _S621)), 0.0f);
        if(restirCompiled_0)
        {

#line 2031
            _S467 = depth_8 == 0U;

#line 2031
        }
        else
        {

#line 2031
            _S467 = false;

#line 2031
        }

#line 2031
        if(_S467)
        {

#line 2031
            _S468 = kernelContext_61->params_0[int(36)] != 0U;

#line 2031
        }
        else
        {

#line 2031
            _S468 = false;

#line 2031
        }

#line 2031
        bool _S623;

#line 2031
        bool _S624;

#line 2031
        bool _S625;

#line 2031
        bool ok_0;

#line 2031
        bool reDI_0;

#line 2031
        bool _S626;

#line 2031
        if(_S468)
        {

            if(kernelContext_61->params_0[int(101)] == 0U)
            {

#line 2034
                float _S627 = pf_0(3U, kernelContext_61);

#line 2034
                chooseEnv_0 = _S627 == 0.0f;

#line 2034
            }
            else
            {

#line 2034
                chooseEnv_0 = false;

#line 2034
            }

#line 2034
            if(chooseEnv_0)
            {

#line 2034
                _S623 = transmission_3 == 0.0f;

#line 2034
            }
            else
            {

#line 2034
                _S623 = false;

#line 2034
            }

#line 2034
            if(_S623)
            {

#line 2034
                _S624 = sssEff_0 <= 0.0099999997764825821f;

#line 2034
            }
            else
            {

#line 2034
                _S624 = false;

#line 2034
            }

#line 2034
            if(_S624)
            {

#line 2034
                _S625 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 2034
            }
            else
            {

#line 2034
                _S625 = false;

#line 2034
            }
            if(_S625)
            {

#line 2035
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2035
                    ok_0 = true;

#line 2035
                }
                else
                {

#line 2035
                    ok_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2035
                }

#line 2035
            }
            else
            {

#line 2035
                ok_0 = false;

#line 2035
            }
            if(ok_0)
            {

#line 2036
                track_0 = (kernelContext_61->params_0[int(36)] & 1U) != 0U;

#line 2036
            }
            else
            {

#line 2036
                track_0 = false;

#line 2036
            }

#line 2036
            if(track_0)
            {

#line 2036
                reDI_0 = emitterCount_1 > 0U;

#line 2036
            }
            else
            {

#line 2036
                reDI_0 = false;

#line 2036
            }

            if(ok_0)
            {

#line 2038
                _S626 = (kernelContext_61->params_0[int(36)] & 2U) != 0U;

#line 2038
            }
            else
            {

#line 2038
                _S626 = false;

#line 2038
            }

#line 2038
            bool reGI_0;

#line 2038
            if(_S626)
            {

#line 2038
                reGI_0 = !alive_0;

#line 2038
            }
            else
            {

#line 2038
                reGI_0 = false;

#line 2038
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = reGI_0;
            if(ok_0)
            {

#line 2041
                restirGbuffer_0(pixel_8, p_18, n_15, _S622, (&surf_3)->alpha_3, objMat_4, kernelContext_61);


                if(reGI_0)
                {

#line 2044
                    thread Surface_0 _S628 = surf_3;

#line 2044
                    restirGIPrepare_0(pixel_8, objMat_4, p_18, n_15, _S622, &_S628, T_2, B_2, woL_7, &rng_9, kernelContext_61);

#line 2044
                }

#line 2041
            }
            else
            {

#line 2041
                restirClear_0(pixel_8, kernelContext_61);

#line 2041
            }

#line 2031
        }
        else
        {

#line 2031
            reDI_0 = false;

#line 2031
        }

#line 2050
        if(reDI_0)
        {

#line 2050
            uint _S629 = recvMask_0(_S481, kernelContext_61);

#line 2050
            thread Surface_0 _S630 = surf_3;

#line 2050
            RestirPick_0 _S631 = restirDI_0(pixel_8, _S629, objMat_4, p_18, n_15, _S622, &_S630, T_2, B_2, woL_7, &rng_9, kernelContext_61);


            if(_S631.valid_0)
            {


                uint _S632 = _S631.e_2 - 1U;

#line 2057
                uint _S633 = recvMask_0(_S481, kernelContext_61);

#line 2055
                thread float3 wi_11;

#line 2055
                thread float3 g_11;
                thread float dist_8;

#line 2056
                thread float cosi_5;

#line 2056
                thread float plsa_5;

#line 2056
                bool _S634 = restirLight_0(_S632, _S633, _S631.x_8, p_18, n_15, &wi_11, &dist_8, &cosi_5, &g_11, &plsa_5, kernelContext_61);


                bool _S635 = !_S631.occ_0;

#line 2059
                if(_S635)
                {

#line 2059
                    chooseEnv_0 = true;

#line 2059
                }
                else
                {

#line 2059
                    chooseEnv_0 = alive_0;

#line 2059
                }

#line 2059
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_11, T_2), dot(wi_11, B_2), cosi_5);

#line 2061
                    thread Surface_0 _S636 = surf_3;

#line 2061
                    float _S637 = restirMis_0(&_S636, woL_7, wiL_6, plsa_5);

#line 2061
                    thread Surface_0 _S638 = surf_3;

#line 2061
                    Lobes_0 _S639 = evalLobes_0(&_S638, woL_7, wiL_6, kernelContext_61);

#line 2061
                    float3 _S640 = float3((_S637 * _S631.W_0)) ;


                    float3 cd_2 = thr_3 * _S639.diffuse_0 * g_11 * _S640;
                    float3 cs_2 = thr_3 * _S639.specular_1 * g_11 * _S640;
                    if(_S635)
                    {

#line 2066
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, cd_2 + cs_2, cd_2, cs_2, kernelContext_61);

#line 2066
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S631.occ_0)
                        {

#line 2072
                            vv_0 = 0.0f;

#line 2072
                        }
                        else
                        {

#line 2072
                            vv_0 = vv_1;

#line 2072
                        }

#line 2072
                        st_2->visLit_0 = st_2->visLit_0 + vv_0;
                        float3 _S641 = cd_2 / float3(cosi_5) ;

#line 2073
                        float3 _S642 = cs_2 / float3(cosi_5) ;

#line 2073
                        float3 _S643 = wi_11;

#line 2073
                        if(_S631.occ_0)
                        {

#line 2073
                            uc_1 = 0.0f;

#line 2073
                        }
                        else
                        {

#line 2073
                            uc_1 = 1.0f;

#line 2073
                        }

#line 2073
                        if(_S631.occ_0)
                        {

#line 2073
                            us_0 = 0.0f;

#line 2073
                        }
                        else
                        {

#line 2073
                            us_0 = cosi_5;

#line 2073
                        }

#line 2073
                        addSlot_0(pixel_8, 3U, _S641, _S642, _S643, uc_1, us_0, kernelContext_61);

#line 2068
                    }

#line 2059
                }

#line 2053
            }

#line 2050
        }

#line 2080
        float chooseLight_1 = Rng_next_0(&rng_9);
        if(reDI_0)
        {

#line 2081
            if(hasEnv_1)
            {

#line 2081
                vv_0 = 1.0f;

#line 2081
            }
            else
            {

#line 2081
                vv_0 = 0.0f;

#line 2081
            }

#line 2081
        }
        else
        {

#line 2081
            vv_0 = wDist_0;

#line 2081
        }
        if(hasEnv_1)
        {

#line 2082
            chooseEnv_0 = chooseLight_1 < vv_0;

#line 2082
        }
        else
        {

#line 2082
            chooseEnv_0 = false;

#line 2082
        }
        if(emitterCount_1 > 0U)
        {

#line 2083
            _S623 = !chooseEnv_0;

#line 2083
        }
        else
        {

#line 2083
            _S623 = false;

#line 2083
        }

#line 2083
        if(_S623)
        {

#line 2083
            _S624 = !reDI_0;

#line 2083
        }
        else
        {

#line 2083
            _S624 = false;

#line 2083
        }

#line 2083
        float _S644;

#line 2083
        if(_S624)
        {
            float ue_2 = Rng_next_0(&rng_9);
            float ua_2 = Rng_next_0(&rng_9);
            float ub_2 = Rng_next_0(&rng_9);

            uint e_4 = sampleAlias_0(kernelContext_61->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
            float3 a_10 = float3(kernelContext_61->emitters_0[e_4], kernelContext_61->emitters_0[e_4 + 1U], kernelContext_61->emitters_0[e_4 + 2U]);
            float3 b_5 = float3(kernelContext_61->emitters_0[e_4 + 3U], kernelContext_61->emitters_0[e_4 + 4U], kernelContext_61->emitters_0[e_4 + 5U]);
            float3 c_19 = float3(kernelContext_61->emitters_0[e_4 + 6U], kernelContext_61->emitters_0[e_4 + 7U], kernelContext_61->emitters_0[e_4 + 8U]);
            float su_2 = sqrt(ua_2);

            float3 toL_3 = a_10 * float3((1.0f - su_2))  + b_5 * float3((su_2 * (1.0f - ub_2)))  + c_19 * float3((su_2 * ub_2))  - p_18;
            float d2_3 = dot(toL_3, toL_3);
            float dist_9 = sqrt(d2_3);
            float3 wi_12 = toL_3 / float3(dist_9) ;
            float cosl_2 = abs(dot(normalize(cross(b_5 - a_10, c_19 - a_10)), wi_12));
            float cosi_6 = dot(n_15, wi_12);
            if(cosi_6 > 0.0f)
            {

#line 2101
                _S625 = cosl_2 > 9.9999997473787516e-06f;

#line 2101
            }
            else
            {

#line 2101
                _S625 = false;

#line 2101
            }

#line 2101
            if(_S625)
            {

#line 2101
                uint _S645 = (as_type<uint>((kernelContext_61->emitters_0[e_4 + 14U])));

#line 2101
                uint _S646 = recvMask_0(_S481, kernelContext_61);

#line 2101
                ok_0 = (_S645 & _S646) != 0U;

#line 2101
            }
            else
            {

#line 2101
                ok_0 = false;

#line 2101
            }

#line 2101
            if(ok_0)
            {
                float _S647 = dist_9 * 0.99900001287460327f;

#line 2103
                bool _S648 = occluded_0(p_18, wi_12, _S647, kernelContext_61);
                if(alive_0)
                {

#line 2104
                    track_0 = depth_8 == 0U;

#line 2104
                }
                else
                {

#line 2104
                    track_0 = false;

#line 2104
                }
                bool _S649 = !_S648;

#line 2105
                if(_S649)
                {

#line 2105
                    _S626 = true;

#line 2105
                }
                else
                {

#line 2105
                    _S626 = track_0;

#line 2105
                }

#line 2105
                if(_S626)
                {
                    float pl_4 = (1.0f - wDist_0) * kernelContext_61->emitters_0[e_4 + 13U] * d2_3 / (kernelContext_61->emitters_0[e_4 + 12U] * cosl_2);
                    float3 wiL_7 = float3(dot(wi_12, T_2), dot(wi_12, B_2), cosi_6);

#line 2108
                    thread Surface_0 _S650 = surf_3;

#line 2108
                    float _S651 = reflectivePdf_0(&_S650, woL_7, wiL_7);

                    if(nrcCut_0)
                    {

#line 2110
                        uc_1 = 1.0f;

#line 2110
                    }
                    else
                    {

#line 2110
                        float _S652 = pl_4 * pl_4;

#line 2110
                        uc_1 = _S652 / (_S652 + _S651 * _S651);

#line 2110
                    }
                    float3 le_2 = float3(kernelContext_61->emitters_0[e_4 + 9U], kernelContext_61->emitters_0[e_4 + 10U], kernelContext_61->emitters_0[e_4 + 11U]);

#line 2111
                    thread Surface_0 _S653 = surf_3;

#line 2111
                    Lobes_0 _S654 = evalLobes_0(&_S653, woL_7, wiL_7, kernelContext_61);
                    thread Lobes_0 l_5 = _S654;
                    float3 _S655 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2113
                    (&l_5)->diffuse_0 = _S655;

#line 2113
                    float3 _S656 = float3(pl_4) ;
                    float3 cd_3 = thr_3 * _S655 * le_2 / _S656 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_3 * (&l_5)->specular_1 * le_2 / _S656 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    if(_S649)
                    {

#line 2116
                        float3 _S657 = volTr_0(p_18, wi_12, _S647, &rng_9, kernelContext_61);

#line 2116
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, (cd_3 + cs_3) * _S657, cd_3 * _S657, cs_3 * _S657, kernelContext_61);

#line 2116
                    }

#line 2121
                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S648)
                        {

#line 2125
                            us_0 = 0.0f;

#line 2125
                        }
                        else
                        {

#line 2125
                            us_0 = vv_2;

#line 2125
                        }

#line 2125
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2125
                        float3 _S658 = float3(cosi_6) ;
                        float3 _S659 = cd_3 / _S658;

#line 2126
                        float3 _S660 = cs_3 / _S658;

#line 2126
                        if(_S648)
                        {

#line 2126
                            _S469 = 0.0f;

#line 2126
                        }
                        else
                        {

#line 2126
                            _S469 = 1.0f;

#line 2126
                        }

#line 2126
                        if(_S648)
                        {

#line 2126
                            _S644 = 0.0f;

#line 2126
                        }
                        else
                        {

#line 2126
                            _S644 = cosi_6;

#line 2126
                        }

#line 2126
                        addSlot_0(pixel_8, 3U, _S659, _S660, wi_12, _S469, _S644, kernelContext_61);

#line 2121
                    }

#line 2105
                }

#line 2101
            }

#line 2083
        }

#line 2132
        if(chooseEnv_0)
        {
            float e1_2 = Rng_next_0(&rng_9);
            float e2_2 = Rng_next_0(&rng_9);
            float e3_1 = Rng_next_0(&rng_9);
            float e4_0 = Rng_next_0(&rng_9);
            thread float pdfE_1;
            thread float3 leE_1;

#line 2139
            float3 _S661 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_1, &leE_1, kernelContext_61);

            float cosi_7 = dot(n_15, _S661);
            if(pdfE_1 > 0.0f)
            {

#line 2142
                _S625 = cosi_7 > 0.0f;

#line 2142
            }
            else
            {

#line 2142
                _S625 = false;

#line 2142
            }

#line 2142
            if(_S625)
            {

#line 2142
                bool _S662 = occluded_0(p_18, _S661, 1.00000001504746622e+30f, kernelContext_61);


                if(alive_0)
                {

#line 2145
                    track_0 = depth_8 == 0U;

#line 2145
                }
                else
                {

#line 2145
                    track_0 = false;

#line 2145
                }
                bool _S663 = !_S662;

#line 2146
                if(_S663)
                {

#line 2146
                    ok_0 = true;

#line 2146
                }
                else
                {

#line 2146
                    ok_0 = track_0;

#line 2146
                }

#line 2146
                if(ok_0)
                {
                    float pl_5 = vv_0 * pdfE_1;
                    float3 wiL_8 = float3(dot(_S661, T_2), dot(_S661, B_2), cosi_7);

#line 2149
                    thread Surface_0 _S664 = surf_3;

#line 2149
                    float _S665 = reflectivePdf_0(&_S664, woL_7, wiL_8);

                    if(nrcCut_0)
                    {

#line 2151
                        uc_1 = 1.0f;

#line 2151
                    }
                    else
                    {

#line 2151
                        float _S666 = pl_5 * pl_5;

#line 2151
                        uc_1 = _S666 / (_S666 + _S665 * _S665);

#line 2151
                    }

#line 2151
                    thread Surface_0 _S667 = surf_3;

#line 2151
                    Lobes_0 _S668 = evalLobes_0(&_S667, woL_7, wiL_8, kernelContext_61);
                    thread Lobes_0 l_6 = _S668;
                    float3 _S669 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2153
                    (&l_6)->diffuse_0 = _S669;

#line 2153
                    float3 _S670 = float3(pl_5) ;
                    float3 cd_4 = thr_3 * _S669 * leE_1 / _S670 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_3 * (&l_6)->specular_1 * leE_1 / _S670 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    if(_S663)
                    {

#line 2156
                        float3 _S671 = volTr_0(p_18, _S661, 1.00000001504746622e+30f, &rng_9, kernelContext_61);

#line 2156
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, (cd_4 + cs_4) * _S671, cd_4 * _S671, cs_4 * _S671, kernelContext_61);

#line 2156
                    }

#line 2161
                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S662)
                        {

#line 2165
                            us_0 = 0.0f;

#line 2165
                        }
                        else
                        {

#line 2165
                            us_0 = vv_3;

#line 2165
                        }

#line 2165
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_61->params_0[int(41)] == 0U)
                        {

#line 2166
                            float3 _S672 = float3(cosi_7) ;
                            float3 _S673 = cd_4 / _S672;

#line 2167
                            float3 _S674 = cs_4 / _S672;

#line 2167
                            if(_S662)
                            {

#line 2167
                                _S469 = 0.0f;

#line 2167
                            }
                            else
                            {

#line 2167
                                _S469 = 1.0f;

#line 2167
                            }

#line 2167
                            if(_S662)
                            {

#line 2167
                                _S644 = 0.0f;

#line 2167
                            }
                            else
                            {

#line 2167
                                _S644 = cosi_7;

#line 2167
                            }

#line 2167
                            addSlot_0(pixel_8, 3U, _S673, _S674, _S661, _S469, _S644, kernelContext_61);

#line 2166
                        }

#line 2161
                    }

#line 2146
                }

#line 2142
            }

#line 2132
        }

#line 2173
        if(nrcCut_0)
        {

            float3 _S675 = thr_3 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 2176
            float3 _S676 = nrcQuery_0(p_18, n_15, kernelContext_61);

#line 2176
            Parts_add_0(&st_2->parts_0, depth_8, cls_6, _S675 * _S676, kernelContext_61);

#line 2176
            alive_0 = false;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_9);
        float u1_4 = Rng_next_0(&rng_9);
        float u2_4 = Rng_next_0(&rng_9);
        float u3_1 = Rng_next_0(&rng_9);

#line 2192
        if(sssCompiled_0)
        {

#line 2192
            _S625 = pSssBranch_0 > 0.0f;

#line 2192
        }
        else
        {

#line 2192
            _S625 = false;

#line 2192
        }

#line 2192
        float3 wiL_9;

#line 2192
        float3 w_11;

#line 2192
        if(_S625)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S677 = pBase_0 * (1.0f - metallic_2);

#line 2200
            float pTrans_0 = _S677 * transmission_3;
            float pSpec_0 = _S677 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_11 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_0 = dot(woL_7, h_11);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_11 - woL_7;
                float _S678 = wiL_10.z;
                float3 _S679 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S678, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2209
                ok_0 = _S678 > 0.0f;

#line 2209
                lobeCls_0 = 1U;

#line 2209
                track_0 = false;

#line 2209
                wiL_9 = wiL_10;

#line 2209
                w_11 = _S679;

#line 2203
            }
            else
            {

#line 2211
                float _S680 = pCoat_0 + pSheen_0;

#line 2211
                if(uLobe_0 < _S680)
                {
                    float3 wiL_11 = cosineLocal_0(u1_4, u2_4);

                    float _S681 = wiL_11.z;

#line 2215
                    float3 _S682 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S681, normalize(woL_7 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S681 * (&surf_3)->sheenP_0)) ;

#line 2215
                    ok_0 = true;

#line 2215
                    lobeCls_0 = 1U;

#line 2215
                    track_0 = false;

#line 2215
                    wiL_9 = wiL_11;

#line 2215
                    w_11 = _S682;

#line 2211
                }
                else
                {



                    float _S683 = _S680 + pMetal_0;

#line 2217
                    if(uLobe_0 < _S683)
                    {
                        float3 h_12 = sampleVndf_0(woL_7, _S565, u1_4, u2_4);
                        float woh_1 = dot(woL_7, h_12);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_12 - woL_7;
                        float _S684 = wiL_12.z;

#line 2222
                        bool _S685 = _S684 > 0.0f;
                        float3 _S686 = schlick_0(albedo_4, woh_1);

#line 2223
                        float _S687 = woL_7.z;

#line 2223
                        thread Surface_0 _S688 = surf_3;

#line 2223
                        float3 _S689 = multiscatterFactor_0(&_S688, _S687, kernelContext_61);

#line 2223
                        float3 _S690 = _S686 * _S689 * float3(G1_0(max(_S684, 0.0f), _S565)) ;

#line 2223
                        ok_0 = _S685;

#line 2223
                        lobeCls_0 = 1U;

#line 2223
                        track_0 = false;

#line 2223
                        wiL_9 = wiL_12;

#line 2223
                        w_11 = _S690;

#line 2217
                    }
                    else
                    {

#line 2225
                        float _S691 = _S683 + pTrans_0;

#line 2225
                        if(uLobe_0 < _S691)
                        {
                            float3 h_13 = sampleVndf_0(woL_7, _S565, u1_4, u2_4);
                            float woh_2 = dot(woL_7, h_13);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_13 - woL_7;
                                float _S692 = wiL_13.z;
                                float3 _S693 = float3((G1_0(max(_S692, 0.0f), _S565) * (&surf_3)->tComp_0)) ;

#line 2233
                                ok_0 = _S692 > 0.0f;

#line 2233
                                lobeCls_0 = 1U;

#line 2233
                                track_0 = false;

#line 2233
                                wiL_9 = wiL_13;

#line 2233
                                w_11 = _S693;

#line 2229
                            }
                            else
                            {

#line 2237
                                float r_8 = 1.0f / eta_2;
                                float k_9 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 2238
                                float3 _S694 = float3(r_8) ;
                                float3 wiL_14 = - woL_7 * _S694 + float3((r_8 * woh_2 - sqrt(max(k_9, 0.0f))))  * h_13;
                                float _S695 = wiL_14.z;

#line 2240
                                if(_S695 < 0.0f)
                                {

#line 2240
                                    ok_0 = k_9 > 0.0f;

#line 2240
                                }
                                else
                                {

#line 2240
                                    ok_0 = false;

#line 2240
                                }


                                float3 _S696 = albedo_4 * float3(G1_0(max(- _S695, 0.0f), _S565))  * _S694 * _S694 * float3((&surf_3)->tComp_0) ;

#line 2243
                                lobeCls_0 = 2U;

#line 2243
                                track_0 = true;

#line 2243
                                wiL_9 = wiL_14;

#line 2243
                                w_11 = _S696;

#line 2229
                            }

#line 2225
                        }
                        else
                        {

#line 2246
                            if(uLobe_0 < (_S691 + pSpec_0))
                            {
                                float3 h_14 = sampleVndf_0(woL_7, _S565, u1_4, u2_4);
                                float woh_3 = dot(woL_7, h_14);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_14 - woL_7;
                                float _S697 = wiL_15.z;
                                float3 _S698 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S697, 0.0f), _S565))) ;

#line 2252
                                ok_0 = _S697 > 0.0f;

#line 2252
                                lobeCls_0 = 1U;

#line 2252
                                wiL_9 = wiL_15;

#line 2252
                                w_11 = _S698;

#line 2246
                            }
                            else
                            {

#line 2256
                                float3 _S699 = cosineLocal_0(u1_4, u2_4);

#line 2256
                                ok_0 = true;

#line 2256
                                lobeCls_0 = 0U;

#line 2256
                                wiL_9 = _S699;

#line 2256
                                w_11 = albedo_4;

#line 2246
                            }

#line 2246
                            track_0 = false;

#line 2225
                        }

#line 2217
                    }

#line 2211
                }

#line 2203
            }

#line 2192
        }
        else
        {

#line 2263
            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2263
                float _S700 = Rng_next_0(&rng_9);

#line 2263
                uc_1 = _S700;

#line 2263
            }
            else
            {

#line 2263
                uc_1 = 1.0f;

#line 2263
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2264
                float _S701 = Rng_next_0(&rng_9);

#line 2264
                us_0 = _S701;

#line 2264
            }
            else
            {

#line 2264
                us_0 = 1.0f;

#line 2264
            }
            if(uc_1 < ((&surf_3)->coatP_0))
            {
                float3 h_15 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_4 = dot(woL_7, h_15);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_15 - woL_7;
                float _S702 = wiL_16.z;
                float3 _S703 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S702, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2271
                ok_0 = _S702 > 0.0f;

#line 2271
                lobeCls_0 = 1U;

#line 2271
                track_0 = false;

#line 2271
                wiL_9 = wiL_16;

#line 2271
                w_11 = _S703;

#line 2265
            }
            else
            {

#line 2273
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_4, u2_4);

                    float _S704 = wiL_17.z;

#line 2278
                    float3 _S705 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S704, normalize(woL_7 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S704 * (&surf_3)->sheenP_0)) ;

#line 2278
                    ok_0 = true;

#line 2278
                    lobeCls_0 = 1U;

#line 2278
                    track_0 = false;

#line 2278
                    wiL_9 = wiL_17;

#line 2278
                    w_11 = _S705;

#line 2273
                }
                else
                {

#line 2280
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_16 = sampleVndf_0(woL_7, _S565, u1_4, u2_4);
                        float woh_5 = dot(woL_7, h_16);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_16 - woL_7;
                        float _S706 = wiL_18.z;

#line 2285
                        bool _S707 = _S706 > 0.0f;
                        float3 _S708 = schlick_0(albedo_4, woh_5);

#line 2286
                        float _S709 = woL_7.z;

#line 2286
                        thread Surface_0 _S710 = surf_3;

#line 2286
                        float3 _S711 = multiscatterFactor_0(&_S710, _S709, kernelContext_61);

#line 2286
                        float3 _S712 = _S708 * _S711 * float3(G1_0(max(_S706, 0.0f), _S565)) ;

#line 2286
                        ok_0 = _S707;

#line 2286
                        lobeCls_0 = 1U;

#line 2286
                        track_0 = false;

#line 2286
                        wiL_9 = wiL_18;

#line 2286
                        w_11 = _S712;

#line 2280
                    }
                    else
                    {

#line 2288
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_17 = sampleVndf_0(woL_7, _S565, u1_4, u2_4);
                            float woh_6 = dot(woL_7, h_17);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_17 - woL_7;
                                float _S713 = wiL_19.z;
                                float3 _S714 = float3((G1_0(max(_S713, 0.0f), _S565) * (&surf_3)->tComp_0)) ;

#line 2296
                                ok_0 = _S713 > 0.0f;

#line 2296
                                lobeCls_0 = 1U;

#line 2296
                                track_0 = false;

#line 2296
                                wiL_9 = wiL_19;

#line 2296
                                w_11 = _S714;

#line 2292
                            }
                            else
                            {

#line 2300
                                float r_9 = 1.0f / eta_2;
                                float k_10 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2301
                                float3 _S715 = float3(r_9) ;
                                float3 wiL_20 = - woL_7 * _S715 + float3((r_9 * woh_6 - sqrt(max(k_10, 0.0f))))  * h_17;
                                float _S716 = wiL_20.z;

#line 2303
                                if(_S716 < 0.0f)
                                {

#line 2303
                                    ok_0 = k_10 > 0.0f;

#line 2303
                                }
                                else
                                {

#line 2303
                                    ok_0 = false;

#line 2303
                                }



                                float3 _S717 = albedo_4 * float3(G1_0(max(- _S716, 0.0f), _S565))  * _S715 * _S715 * float3((&surf_3)->tComp_0) ;

#line 2307
                                lobeCls_0 = 2U;

#line 2307
                                track_0 = true;

#line 2307
                                wiL_9 = wiL_20;

#line 2307
                                w_11 = _S717;

#line 2292
                            }

#line 2288
                        }
                        else
                        {

#line 2310
                            if(u3_1 < fSel_2)
                            {
                                float3 h_18 = sampleVndf_0(woL_7, _S565, u1_4, u2_4);
                                float woh_7 = dot(woL_7, h_18);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_18 - woL_7;
                                float _S718 = wiL_21.z;
                                float3 _S719 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S718, 0.0f), _S565))) ;

#line 2316
                                ok_0 = _S718 > 0.0f;

#line 2316
                                lobeCls_0 = 1U;

#line 2316
                                wiL_9 = wiL_21;

#line 2316
                                w_11 = _S719;

#line 2310
                            }
                            else
                            {

#line 2320
                                float3 _S720 = cosineLocal_0(u1_4, u2_4);

#line 2320
                                ok_0 = true;

#line 2320
                                lobeCls_0 = 0U;

#line 2320
                                wiL_9 = _S720;

#line 2320
                                w_11 = albedo_4;

#line 2310
                            }

#line 2310
                            track_0 = false;

#line 2288
                        }

#line 2280
                    }

#line 2273
                }

#line 2265
            }

#line 2192
        }

#line 2325
        if(!ok_0)
        {

#line 2325
            alive_0 = false;
            break;
        }

#line 2326
        uint cls_7;
        if(depth_8 == 0U)
        {

#line 2327
            cls_7 = lobeCls_0;

#line 2327
        }
        else
        {

#line 2327
            cls_7 = cls_6;

#line 2327
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2330
            uc_1 = 0.0f;

#line 2330
        }
        else
        {

#line 2330
            thread Surface_0 _S721 = surf_3;

#line 2330
            float _S722 = reflectivePdf_0(&_S721, woL_7, wiL_9);

#line 2330
            uc_1 = _S722;

#line 2330
        }

#line 2330
        st_2->qPrev_0 = uc_1;
        st_2->prevInst_0 = _S615;

        float3 dir_3 = normalize(float3(wiL_9.x)  * T_2 + float3(wiL_9.y)  * B_2 + float3(wiL_9.z)  * n_15);

        float side_0 = dot(dir_3, ng_2);
        if(track_0)
        {

#line 2336
            _S626 = side_0 >= 0.0f;

#line 2336
        }
        else
        {

#line 2336
            _S626 = side_0 <= 0.0f;

#line 2336
        }

#line 2336
        if(_S626)
        {

#line 2336
            dir_2 = dir_3;

#line 2336
            cls_6 = cls_7;

#line 2336
            alive_0 = false;
            break;
        }

#line 2337
        float3 _S723;
        if(side_0 > 0.0f)
        {

#line 2338
            _S723 = p_18;

#line 2338
        }
        else
        {

#line 2338
            _S723 = hit_2 - ng_2 * _S515;

#line 2338
        }
        thr_3 = thr_3 * w_11;

        if(depth_8 >= (kernelContext_61->params_0)[int(82)])
        {
            float pr_2 = clamp(max(thr_3.x, max(thr_3.y, thr_3.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S724 = Rng_next_0(&rng_9);

#line 2344
            if(_S724 > pr_2)
            {

#line 2344
                dir_2 = dir_3;

#line 2344
                cls_6 = cls_7;

#line 2344
                alive_0 = false;

#line 2344
                org_1 = _S723;
                break;
            }

#line 2346
            thr_3 = thr_3 / float3(pr_2) ;

#line 2341
        }

#line 1600
        uint _S725 = once_0 + 1U;

#line 1600
        dir_2 = dir_3;

#line 1600
        cls_6 = cls_7;

#line 1600
        chan_2 = chan_1;

#line 1600
        once_0 = _S725;

#line 1600
        org_1 = _S723;

#line 1600
    }

#line 2349
    st_2->rng_0 = (&rng_9)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_3;
    st_2->cls_0 = cls_6;
    st_2->chan_0 = chan_1;
    if(depth_8 == 0U)
    {

#line 2355
        _S466 = st_2->gi_0;

#line 2355
    }
    else
    {

#line 2355
        _S466 = false;

#line 2355
    }

#line 2355
    if(_S466)
    {

        uint so_2 = restirScratch_0(pixel_8);

#line 2358
        k_8 = 0U;
        for(;;)
        {

#line 2359
            if(k_8 < 3U)
            {
            }
            else
            {

#line 2359
                break;
            }
            *(kernelContext_61->restir_0+(so_2 + 15U + k_8)) = thr_3[k_8];
            *(kernelContext_61->restir_0+(so_2 + 18U + k_8)) = (&st_2->parts_0)->total_0[k_8];

#line 2359
            k_8 = k_8 + 1U;

#line 2359
        }

#line 2364
        *(kernelContext_61->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2355
    }

#line 2366
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_4, uint p_19, float v_6, KernelContext_0 thread* kernelContext_62)
{

#line 27
    uint _S726 = pathCount_0(kernelContext_62);

#line 27
    *(kernelContext_62->state_0+(f_4 * _S726 + p_19)) = (as_type<uint>((v_6)));

#line 27
    return;
}


#line 29
void put3_0(uint f_5, uint p_20, float3 v_7, KernelContext_0 thread* kernelContext_63)
{

#line 29
    putF_0(f_5, p_20, v_7.x, kernelContext_63);

#line 29
    putF_0(f_5 + 1U, p_20, v_7.y, kernelContext_63);

#line 29
    putF_0(f_5 + 2U, p_20, v_7.z, kernelContext_63);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_16, uint p_21, KernelContext_0 thread* kernelContext_64)
{

#line 35
    uint _S727 = pathCount_0(kernelContext_64);

#line 35
    put3_0(0U, p_21, s_16->org_0, kernelContext_64);

#line 35
    put3_0(3U, p_21, s_16->dir_0, kernelContext_64);

#line 35
    put3_0(6U, p_21, s_16->thr_0, kernelContext_64);

#line 41
    *(kernelContext_64->state_0+(9U * _S727 + p_21)) = s_16->rng_0;
    uint device* _S728 = kernelContext_64->state_0+(10U * _S727 + p_21);

#line 42
    uint _S729 = (s_16->cls_0) | (uint(s_16->chan_0 + int(1)) << 2U);

#line 42
    uint _S730;

#line 42
    if(s_16->misPrev_0)
    {

#line 42
        _S730 = 16U;

#line 42
    }
    else
    {

#line 42
        _S730 = 0U;

#line 42
    }

#line 42
    uint _S731 = _S729 | _S730;

#line 42
    if(s_16->restir_1)
    {

#line 42
        _S730 = 32U;

#line 42
    }
    else
    {

#line 42
        _S730 = 0U;

#line 42
    }

#line 42
    uint _S732 = _S731 | _S730;

#line 42
    if(s_16->gi_0)
    {

#line 42
        _S730 = 64U;

#line 42
    }
    else
    {

#line 42
        _S730 = 0U;

#line 42
    }

#line 42
    *_S728 = (_S732 | _S730) | ((s_16->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_21, s_16->pathLen_0, kernelContext_64);

#line 42
    putF_0(12U, p_21, s_16->qPrev_0, kernelContext_64);

#line 42
    put3_0(13U, p_21, (&s_16->parts_0)->total_0, kernelContext_64);



    if(kernelContext_64->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_21, (&s_16->parts_0)->directDiffuse_0, kernelContext_64);

#line 46
        put3_0(19U, p_21, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_64);

#line 46
        put3_0(22U, p_21, (&s_16->parts_0)->specular_0, kernelContext_64);

#line 46
        put3_0(25U, p_21, (&s_16->parts_0)->transmission_0, kernelContext_64);

#line 46
        put3_0(28U, p_21, (&s_16->parts_0)->emission_0, kernelContext_64);

#line 46
        putF_0(31U, p_21, s_16->visLit_0, kernelContext_64);

#line 46
        putF_0(32U, p_21, s_16->visTotal_0, kernelContext_64);

#line 46
    }

#line 56
    return;
}


#line 2390 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_65)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_65->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_65->restir_0+so_3);
    float m_1 = *(kernelContext_65->restir_0+(so_3 + 1U)) + 1.0f;
    float _S733 = *(kernelContext_65->restir_0+(so_3 + 2U));
    float3 _S734 = float3(*(kernelContext_65->restir_0+(so_3 + 3U)), *(kernelContext_65->restir_0+(so_3 + 4U)), *(kernelContext_65->restir_0+(so_3 + 5U)));
    float3 _S735 = float3(*(kernelContext_65->restir_0+(so_3 + 6U)), *(kernelContext_65->restir_0+(so_3 + 7U)), *(kernelContext_65->restir_0+(so_3 + 8U)));
    float3 _S736 = float3(*(kernelContext_65->restir_0+(so_3 + 9U)), *(kernelContext_65->restir_0+(so_3 + 10U)), *(kernelContext_65->restir_0+(so_3 + 11U)));
    float3 _S737 = float3(*(kernelContext_65->restir_0+(so_3 + 12U)), *(kernelContext_65->restir_0+(so_3 + 13U)), *(kernelContext_65->restir_0+(so_3 + 14U)));
    float _S738 = *(kernelContext_65->restir_0+(so_3 + 15U));

#line 2401
    float _S739 = *(kernelContext_65->restir_0+(so_3 + 16U));

#line 2401
    float _S740 = *(kernelContext_65->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_65->restir_0+(so_3 + 18U)), *(kernelContext_65->restir_0+(so_3 + 19U)), *(kernelContext_65->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_65->restir_0+(so_3 + 21U));

#line 2403
    bool own_0;
    if((as_type<uint>((*(kernelContext_65->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2404
        own_0 = qPrev_1 > 0.0f;

#line 2404
    }
    else
    {

#line 2404
        own_0 = false;

#line 2404
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2405
    float pSel_2;

#line 2405
    float wsum_6;

#line 2405
    float W_1;

#line 2405
    float3 lSel_2;

#line 2405
    float3 cSel_2;

#line 2405
    float3 xSel_2;

#line 2405
    float3 nSel_2;

#line 2405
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
            (&r_10)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_65->params_0[int(6)] * 2246822507U + 4660U + kernelContext_65->params_0[int(43)] * 1759714724U)));
            float _S741 = Rng_next_0(&r_10);

#line 2417
            if((_S741 * wsum_7) < wOwn_0)
            {


                float3 _S742 = float3(*(kernelContext_65->restir_0+(co_3 + 16U)), *(kernelContext_65->restir_0+(co_3 + 17U)), *(kernelContext_65->restir_0+(co_3 + 18U)));
                float3 _S743 = float3(*(kernelContext_65->restir_0+(co_3 + 19U)), *(kernelContext_65->restir_0+(co_3 + 20U)), *(kernelContext_65->restir_0+(co_3 + 21U)));
                if(_S738 > 9.9999997473787516e-05f)
                {

#line 2423
                    pSel_2 = giTotal_0.x / _S738;

#line 2423
                }
                else
                {

#line 2423
                    pSel_2 = 0.0f;

#line 2423
                }

#line 2423
                if(_S739 > 9.9999997473787516e-05f)
                {

#line 2423
                    wsum_6 = giTotal_0.y / _S739;

#line 2423
                }
                else
                {

#line 2423
                    wsum_6 = 0.0f;

#line 2423
                }

#line 2423
                if(_S740 > 9.9999997473787516e-05f)
                {

#line 2423
                    W_1 = giTotal_0.z / _S740;

#line 2423
                }
                else
                {

#line 2423
                    W_1 = 0.0f;

#line 2423
                }

#line 2423
                float3 _S744 = float3(pSel_2, wsum_6, W_1);

#line 2423
                pSel_2 = pOwn_0;

#line 2423
                lSel_2 = _S744;

#line 2423
                cSel_2 = cOwn_0;

#line 2423
                xSel_2 = _S742;

#line 2423
                nSel_2 = _S743;

#line 2417
            }
            else
            {

#line 2417
                pSel_2 = _S733;

#line 2417
                lSel_2 = _S737;

#line 2417
                cSel_2 = _S734;

#line 2417
                xSel_2 = _S735;

#line 2417
                nSel_2 = _S736;

#line 2417
            }

#line 2417
            wsum_6 = wsum_7;

#line 2411
        }
        else
        {

#line 2411
            pSel_2 = _S733;

#line 2411
            lSel_2 = _S737;

#line 2411
            cSel_2 = _S734;

#line 2411
            xSel_2 = _S735;

#line 2411
            nSel_2 = _S736;

#line 2411
            wsum_6 = wsum_5;

#line 2411
        }

#line 2411
        result_0 = d0_0;

#line 2407
    }
    else
    {

#line 2428
        float3 result_1 = d0_0 + giTotal_0;

#line 2428
        pSel_2 = _S733;

#line 2428
        lSel_2 = _S737;

#line 2428
        cSel_2 = _S734;

#line 2428
        xSel_2 = _S735;

#line 2428
        nSel_2 = _S736;

#line 2428
        wsum_6 = wsum_5;

#line 2428
        result_0 = result_1;

#line 2407
    }

#line 2433
    if(pSel_2 > 0.0f)
    {

#line 2433
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2433
    }
    else
    {

#line 2433
        W_1 = 0.0f;

#line 2433
    }
    if(!isfinite(W_1))
    {

#line 2434
        own_0 = true;

#line 2434
    }
    else
    {

#line 2434
        own_0 = W_1 < 0.0f;

#line 2434
    }

#line 2434
    if(own_0)
    {

#line 2434
        own_0 = true;

#line 2434
    }
    else
    {

#line 2434
        own_0 = any(isnan(lSel_2));

#line 2434
    }

#line 2434
    if(own_0)
    {

#line 2434
        own_0 = true;

#line 2434
    }
    else
    {

#line 2434
        own_0 = any(isinf(lSel_2));

#line 2434
    }

#line 2434
    if(own_0)
    {


        float3 _S745 = float3(0.0f) ;

#line 2438
        W_1 = 0.0f;

#line 2438
        lSel_2 = _S745;

#line 2438
        pSel_2 = 0.0f;

#line 2434
    }

#line 2440
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2440
    uint k_11 = 0U;
    for(;;)
    {

#line 2441
        if(k_11 < 3U)
        {
        }
        else
        {

#line 2441
            break;
        }
        *(kernelContext_65->restir_0+(co_3 + 16U + k_11)) = xSel_2[k_11];
        *(kernelContext_65->restir_0+(co_3 + 19U + k_11)) = nSel_2[k_11];
        *(kernelContext_65->restir_0+(co_3 + 22U + k_11)) = lSel_2[k_11];

#line 2441
        k_11 = k_11 + 1U;

#line 2441
    }

#line 2447
    *(kernelContext_65->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_65->restir_0+(co_3 + 26U)) = m_1;
    float device* _S746 = kernelContext_65->restir_0+(co_3 + 27U);

#line 2449
    if(pSel_2 > 0.0f)
    {

#line 2449
        k_11 = 1U;

#line 2449
    }
    else
    {

#line 2449
        k_11 = 0U;

#line 2449
    }

#line 2449
    *_S746 = (as_type<float>((k_11)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_10, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_66)
{

#line 2455
    Parts_0 _S747 = st_3->parts_0;

#line 2455
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2458
        visLit_1 = st_3->visLit_0;

#line 2458
    }
    else
    {

#line 2458
        visLit_1 = 0.0f;

#line 2458
    }

#line 2458
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2459
        visTotal_1 = st_3->visTotal_0;

#line 2459
    }
    else
    {

#line 2459
        visTotal_1 = 0.0f;

#line 2459
    }

#line 2459
    float3 _S748 = (&st_3->parts_0)->total_0;

#line 2459
    bool _S749;

    if(restirCompiled_0)
    {

#line 2461
        _S749 = st_3->gi_0;

#line 2461
    }
    else
    {

#line 2461
        _S749 = false;

#line 2461
    }

#line 2461
    float3 radiance_0;

#line 2461
    if(_S749)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2466
            *(kernelContext_66->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2465
        }

#line 2465
        float3 _S750 = giFinish_0(_S748, pixel_10, kernelContext_66);

#line 2465
        radiance_0 = _S750;

#line 2461
    }
    else
    {

#line 2461
        radiance_0 = _S748;

#line 2461
    }

#line 2469
    if(any(isnan(radiance_0)))
    {

#line 2469
        _S749 = true;

#line 2469
    }
    else
    {

#line 2469
        _S749 = any(isinf(radiance_0));

#line 2469
    }

#line 2469
    Parts_0 parts_3;

#line 2469
    if(_S749)
    {
        float3 _S751 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2472
            (&parts_3)->total_0 = _S751;

#line 2472
            (&parts_3)->directDiffuse_0 = _S751;

#line 2472
            (&parts_3)->indirectDiffuse_0 = _S751;

#line 2472
            (&parts_3)->specular_0 = _S751;

#line 2472
            (&parts_3)->transmission_0 = _S751;

#line 2472
            (&parts_3)->emission_0 = _S751;

#line 2472
            visLit_1 = 0.0f;

#line 2472
            visTotal_1 = 0.0f;

#line 2472
        }
        else
        {

#line 2472
            parts_3 = _S747;

#line 2472
        }

#line 2472
        radiance_0 = _S751;

#line 2469
    }
    else
    {

#line 2469
        parts_3 = _S747;

#line 2469
    }

#line 2480
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_66->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S752 = 3U * pixel_10;

#line 2484
        float device* _S753 = kernelContext_66->pixelStats_0+_S752;

#line 2484
        *_S753 = *_S753 + 1.0f;
        float device* _S754 = kernelContext_66->pixelStats_0+(_S752 + 1U);

#line 2485
        *_S754 = *_S754 + l_7;
        float device* _S755 = kernelContext_66->pixelStats_0+(_S752 + 2U);

#line 2486
        *_S755 = *_S755 + l_7 * l_7;

#line 2481
    }

#line 2489
    if(lightingCompiled_0)
    {

#line 2489
        _S749 = kernelContext_66->params_0[int(28)] != 0U;

#line 2489
    }
    else
    {

#line 2489
        _S749 = false;

#line 2489
    }

#line 2489
    if(_S749)
    {
        uint lo_1 = 65U * pixel_10;

#line 2457
        Parts_0 _S756 = parts_3;

#line 2492
        float3 _S757 = float3(0.0f) ;

#line 2492
        if(any((parts_3.directDiffuse_0) != _S757))
        {
            float device* _S758 = kernelContext_66->lighting_0+lo_1;

#line 2494
            *_S758 = *_S758 + _S756.directDiffuse_0.x;
            float device* _S759 = kernelContext_66->lighting_0+(lo_1 + 1U);

#line 2495
            *_S759 = *_S759 + _S756.directDiffuse_0.y;
            float device* _S760 = kernelContext_66->lighting_0+(lo_1 + 2U);

#line 2496
            *_S760 = *_S760 + _S756.directDiffuse_0.z;

#line 2492
        }

#line 2457
        Parts_0 _S761 = parts_3;

#line 2498
        if(any((parts_3.indirectDiffuse_0) != _S757))
        {
            float device* _S762 = kernelContext_66->lighting_0+(lo_1 + 3U);

#line 2500
            *_S762 = *_S762 + _S761.indirectDiffuse_0.x;
            float device* _S763 = kernelContext_66->lighting_0+(lo_1 + 4U);

#line 2501
            *_S763 = *_S763 + _S761.indirectDiffuse_0.y;
            float device* _S764 = kernelContext_66->lighting_0+(lo_1 + 5U);

#line 2502
            *_S764 = *_S764 + _S761.indirectDiffuse_0.z;

#line 2498
        }

#line 2457
        Parts_0 _S765 = parts_3;

#line 2504
        if(any((parts_3.specular_0) != _S757))
        {
            float device* _S766 = kernelContext_66->lighting_0+(lo_1 + 6U);

#line 2506
            *_S766 = *_S766 + _S765.specular_0.x;
            float device* _S767 = kernelContext_66->lighting_0+(lo_1 + 7U);

#line 2507
            *_S767 = *_S767 + _S765.specular_0.y;
            float device* _S768 = kernelContext_66->lighting_0+(lo_1 + 8U);

#line 2508
            *_S768 = *_S768 + _S765.specular_0.z;

#line 2504
        }

#line 2457
        Parts_0 _S769 = parts_3;

#line 2510
        if(any((parts_3.transmission_0) != _S757))
        {
            float device* _S770 = kernelContext_66->lighting_0+(lo_1 + 9U);

#line 2512
            *_S770 = *_S770 + _S769.transmission_0.x;
            float device* _S771 = kernelContext_66->lighting_0+(lo_1 + 10U);

#line 2513
            *_S771 = *_S771 + _S769.transmission_0.y;
            float device* _S772 = kernelContext_66->lighting_0+(lo_1 + 11U);

#line 2514
            *_S772 = *_S772 + _S769.transmission_0.z;

#line 2510
        }

#line 2457
        Parts_0 _S773 = parts_3;

#line 2516
        if(any((parts_3.emission_0) != _S757))
        {
            float device* _S774 = kernelContext_66->lighting_0+(lo_1 + 12U);

#line 2518
            *_S774 = *_S774 + _S773.emission_0.x;
            float device* _S775 = kernelContext_66->lighting_0+(lo_1 + 13U);

#line 2519
            *_S775 = *_S775 + _S773.emission_0.y;
            float device* _S776 = kernelContext_66->lighting_0+(lo_1 + 14U);

#line 2520
            *_S776 = *_S776 + _S773.emission_0.z;

#line 2516
        }

#line 2522
        if(visLit_1 != 0.0f)
        {

#line 2523
            float device* _S777 = kernelContext_66->lighting_0+(lo_1 + 15U);

#line 2523
            *_S777 = *_S777 + visLit_1;

#line 2522
        }

        if(visTotal_1 != 0.0f)
        {

#line 2525
            float device* _S778 = kernelContext_66->lighting_0+(lo_1 + 16U);

#line 2525
            *_S778 = *_S778 + visTotal_1;

#line 2524
        }

#line 2489
    }

#line 2527
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_11, KernelContext_0 thread* kernelContext_67)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2532
    finishPathInto_0(st_4, pixel_11, &accRad_1, kernelContext_67);

    uint o_13 = 3U * pixel_11;
    float device* _S779 = kernelContext_67->accum_0+o_13;

#line 2535
    *_S779 = *_S779 + accRad_1.x;
    float device* _S780 = kernelContext_67->accum_0+(o_13 + 1U);

#line 2536
    *_S780 = *_S780 + accRad_1.y;
    float device* _S781 = kernelContext_67->accum_0+(o_13 + 2U);

#line 2537
    *_S781 = *_S781 + accRad_1.z;
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], uint device* lights_1 [[buffer(6)]], float device* restir_2 [[buffer(19)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], float device* emitCdf_1 [[buffer(10)]], float device* emitters_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], float device* lighting_1 [[buffer(17)]], uint device* queueOut_1 [[buffer(23)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 7
    thread KernelContext_0 kernelContext_68;

#line 7
    (&kernelContext_68)->params_0 = params_1;

#line 7
    (&kernelContext_68)->counts_0 = counts_1;

#line 7
    (&kernelContext_68)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_68)->state_0 = state_2;

#line 7
    (&kernelContext_68)->hits_0 = hits_1;

#line 7
    (&kernelContext_68)->lights_0 = lights_1;

#line 7
    (&kernelContext_68)->restir_0 = restir_2;

#line 7
    (&kernelContext_68)->scene_0 = scene_1;

#line 7
    (&kernelContext_68)->instances_0 = instances_1;

#line 7
    (&kernelContext_68)->materials_0 = materials_1;

#line 7
    (&kernelContext_68)->indices_0 = indices_1;

#line 7
    (&kernelContext_68)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_68)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_68)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_68)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_68)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_68)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_68)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_68)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_68)->positions_0 = positions_1;

#line 7
    (&kernelContext_68)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_68)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_68)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_68)->pixelStats_0 = pixelStats_1;

#line 7
    (&kernelContext_68)->accum_0 = accum_1;

    uint d_12 = params_1[int(30)];
    uint i_11 = tid_0.x;
    if(i_11 >= (*(counts_1+d_12)))
    {

#line 12
        return;
    }

#line 12
    uint _S782 = queuedPath_0(i_11, d_12, &kernelContext_68);

#line 12
    PathState_0 _S783 = loadPath_0(_S782, d_12, &kernelContext_68);

    thread PathState_0 st_5 = _S783;
    thread Hit_0 h_19;
    uint _S784 = 4U * _S782;

#line 16
    (&h_19)->hit_0 = (*((&kernelContext_68)->hits_0+_S784)) != 0U;
    (&h_19)->inst_4 = *((&kernelContext_68)->hits_0+(_S784 + 1U));
    (&h_19)->prim_2 = *((&kernelContext_68)->hits_0+(_S784 + 2U));
    (&h_19)->t_9 = (as_type<float>((*((&kernelContext_68)->hits_0+(_S784 + 3U)))));
    (&h_19)->bary_2 = float2(0.0f) ;
    (&h_19)->hasBary_0 = false;

#line 21
    thread Hit_0 _S785 = h_19;

#line 21
    bool _S786 = shadePath_0(&st_5, &_S785, d_12, _S782, &kernelContext_68);

#line 21
    bool _S787;
    if(_S786)
    {

#line 22
        _S787 = (d_12 + 1U) < ((&kernelContext_68)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S787 = false;

#line 22
    }

#line 22
    if(_S787)
    {

#line 22
        thread PathState_0 _S788 = st_5;

#line 22
        storePath_0(&_S788, _S782, &kernelContext_68);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_68)->counts_0+(d_12 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_68)->queueOut_0+slot_3) = _S782;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S789 = st_5;

#line 22
        finishPath_0(&_S789, _S782, &kernelContext_68);

#line 22
    }

#line 31
    return;
}

