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


#line 800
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


#line 831
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 837
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 839
    float _S6 = float(h_0);

#line 839
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 840
    float _S8 = Rng_next_0(&rng_1);

#line 840
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 840
    float _S10 = pf_0(39U, kernelContext_2);

#line 840
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 841
    float _S12 = Rng_next_0(&rng_1);

#line 841
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 841
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 842
    float _S16 = pf_0(4U, kernelContext_2);

#line 842
    float3 focal_0 = _S15 * float3(_S16) ;

#line 842
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 843
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 844
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 845
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 847
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 851
        float st_0 = _S23 * _S22;

#line 851
        float _S24 = pf_0(9U, kernelContext_2);

#line 851
        float _S25 = pf_0(13U, kernelContext_2);

#line 851
        float _S26 = pf_0(17U, kernelContext_2);

#line 858
        float3 _S27 = float3(_S24, _S25, _S26);

#line 858
        float _S28 = pf_0(87U, kernelContext_2);

#line 858
        float _S29 = pf_0(91U, kernelContext_2);

#line 858
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 857
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 857
        float _S32 = pf_0(10U, kernelContext_2);

#line 857
        float _S33 = pf_0(14U, kernelContext_2);

#line 857
        float _S34 = pf_0(18U, kernelContext_2);

#line 863
        float3 _S35 = float3(_S32, _S33, _S34);

#line 863
        float _S36 = pf_0(88U, kernelContext_2);

#line 863
        float _S37 = pf_0(92U, kernelContext_2);

#line 863
        float _S38 = pf_0(96U, kernelContext_2);

#line 862
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 862
        float _S39 = pf_0(11U, kernelContext_2);

#line 862
        float _S40 = pf_0(15U, kernelContext_2);

#line 862
        float _S41 = pf_0(19U, kernelContext_2);

#line 868
        float3 _S42 = float3(_S39, _S40, _S41);

#line 868
        float _S43 = pf_0(89U, kernelContext_2);

#line 868
        float _S44 = pf_0(93U, kernelContext_2);

#line 868
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 849
    }
    else
    {

#line 849
        uint r_0 = 0U;

#line 880
        for(;;)
        {

#line 880
            if(r_0 < 3U)
            {
            }
            else
            {

#line 880
                break;
            }
            uint _S46 = 4U * r_0;

#line 882
            uint _S47 = 8U + _S46;

#line 882
            uint _S48 = 9U + _S46;

#line 882
            uint _S49 = 10U + _S46;

#line 882
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 880
            r_0 = r_0 + 1U;

#line 880
        }

#line 885
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 849
    }

#line 887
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

#line 899
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 899
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 899
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 899
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 899
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 899
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 2405
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2405
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2405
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


#line 18
float3 volToGrid_0(uint h_1, float3 p_3, float w_2, KernelContext_0 thread* kernelContext_9)
{
    thread float3 g_0;

#line 20
    uint r_1 = 0U;
    for(;;)
    {

#line 21
        if(r_1 < 3U)
        {
        }
        else
        {

#line 21
            break;
        }

#line 21
        uint _S75 = r_1;
        uint _S76 = h_1 + 4U * r_1;

#line 22
        float _S77 = volF_0(_S76, kernelContext_9);

#line 22
        float _S78 = _S77 * p_3.x;

#line 22
        float _S79 = volF_0(_S76 + 1U, kernelContext_9);

#line 22
        float _S80 = _S78 + _S79 * p_3.y;

#line 22
        float _S81 = volF_0(_S76 + 2U, kernelContext_9);

#line 22
        float _S82 = _S80 + _S81 * p_3.z;

#line 22
        float _S83 = volF_0(_S76 + 3U, kernelContext_9);

#line 22
        g_0[_S75] = _S82 + _S83 * w_2;

#line 21
        r_1 = r_1 + 1U;

#line 21
    }

    return g_0;
}

uint3 volRes_0(uint h_2, KernelContext_0 thread* kernelContext_10)
{

#line 26
    return uint3(kernelContext_10->lights_0[h_2 + 12U], kernelContext_10->lights_0[h_2 + 13U], kernelContext_10->lights_0[h_2 + 14U]);
}


bool volInterval_0(uint h_3, float3 o_0, float3 d_0, float tMin_0, float tMax_0, float thread* t0_0, float thread* t1_0, KernelContext_0 thread* kernelContext_11)
{

#line 30
    float3 _S84 = volToGrid_0(h_3, o_0, 1.0f, kernelContext_11);

#line 30
    float3 _S85 = volToGrid_0(h_3, d_0, 0.0f, kernelContext_11);

#line 35
    float3 inv_0 = float3(1.0f)  / select(_S85, float3(9.999999960041972e-13f) , (abs(_S85)) < (float3(9.999999960041972e-13f) ));
    float3 ta_0 = (float3(-0.5f)  - _S84) * inv_0;

#line 36
    uint3 _S86 = volRes_0(h_3, kernelContext_11);
    float3 tb_0 = (float3(_S86) - float3(0.5f)  - _S84) * inv_0;
    float3 _S87 = min(ta_0, tb_0);
    float3 _S88 = max(ta_0, tb_0);
    *t0_0 = max(tMin_0, max(_S87.x, max(_S87.y, _S87.z)));
    float _S89 = min(tMax_0, min(_S88.x, min(_S88.y, _S88.z)));

#line 41
    *t1_0 = _S89;
    return (*t0_0) < _S89;
}


#line 50
float volMajorantAt_0(uint base_0, uint count_0, float3 o_1, float3 d_1, float t_0, float tEnd_0, float thread* tNext_0, KernelContext_0 thread* kernelContext_12)
{

    *tNext_0 = tEnd_0;

#line 53
    uint i_3 = 0U;

#line 53
    float mu_0 = 0.0f;
    for(;;)
    {

#line 54
        if(i_3 < count_0)
        {
        }
        else
        {

#line 54
            break;
        }
        uint h_4 = base_0 + 48U * i_3;
        thread float t0_1;

#line 57
        thread float t1_1;

#line 57
        bool _S90 = volInterval_0(h_4, o_1, d_1, t_0, tEnd_0, &t0_1, &t1_1, kernelContext_12);
        if(!_S90)
        {

#line 59
            i_3 = i_3 + 1U;

#line 54
            continue;
        }

#line 60
        if(t0_1 > t_0)
        {
            *tNext_0 = min(*tNext_0, t0_1);
            i_3 = i_3 + 1U;

#line 54
            continue;
        }

#line 54
        float3 _S91 = volToGrid_0(h_4, o_1, 1.0f, kernelContext_12);

#line 54
        float3 _S92 = volToGrid_0(h_4, d_1, 0.0f, kernelContext_12);

#line 67
        float3 gd_0 = select(_S92, float3(9.999999960041972e-13f) , (abs(_S92)) < (float3(9.999999960041972e-13f) ));

        float3 g_1 = _S91 + gd_0 * float3(t_0)  + gd_0 * float3((0.0010000000474974513f / length(gd_0))) ;

#line 69
        uint3 _S93 = volRes_0(h_4, kernelContext_12);

#line 69
        uint3 _S94 = uint3(8U) ;

#line 69
        uint3 _S95 = uint3(1U) ;

        uint3 nb_0 = (_S93 + _S94 - _S95) / _S94;

#line 71
        float3 _S96 = float3(0.5f) ;
        uint3 _S97 = min(uint3(max((g_1 + _S96) / float3(8.0f) , float3(0.0f) )), nb_0 - _S95);


        float3 inv_1 = float3(1.0f)  / gd_0;
        float3 _S98 = max((float3(_S97 * _S94) - _S96 - _S91) * inv_1, (float3(min((_S97 + _S95) * _S94, _S93)) - _S96 - _S91) * inv_1);
        *tNext_0 = min(*tNext_0, max(min(_S98.x, min(_S98.y, _S98.z)), t_0));

#line 77
        float _S99 = volF_0(kernelContext_12->lights_0[h_4 + 29U] + _S97.x + nb_0.x * (_S97.y + nb_0.y * _S97.z), kernelContext_12);

#line 77
        mu_0 = mu_0 + _S99;

#line 54
        i_3 = i_3 + 1U;

#line 54
    }

#line 80
    return mu_0;
}

float volVoxel_0(uint off_0, uint brickOff_0, uint3 res_0, uint3 nb_1, uint3 p_4, uint stride_0, uint c_0, float emptyVal_0, KernelContext_0 thread* kernelContext_13)
{
    if(brickOff_0 == 0U)
    {

#line 85
        float _S100 = volF_0(off_0 + stride_0 * (p_4.x + res_0.x * (p_4.y + res_0.y * p_4.z)) + c_0, kernelContext_13);

        return _S100;
    }
    uint3 b_0 = p_4 >> (uint3(3U) );
    uint slot_0 = kernelContext_13->lights_0[brickOff_0 - 1U + b_0.x + nb_1.x * (b_0.y + nb_1.y * b_0.z)];
    if(slot_0 == 4294967295U)
    {
        return emptyVal_0;
    }

#line 93
    float _S101 = volF_0(off_0 + stride_0 * ((slot_0 << 9U) + ((((p_4.x) & 7U) | (((p_4.y) & 7U) << 3U)) | (((p_4.z) & 7U) << 6U))) + c_0, kernelContext_13);


    return _S101;
}


float volGrid_0(uint off_1, uint brickOff_1, uint3 res_1, float3 g_2, uint stride_1, uint c_1, float emptyVal_1, KernelContext_0 thread* kernelContext_14)
{

#line 100
    uint3 _S102 = uint3(1U) ;

    uint3 _S103 = res_1 - _S102;

#line 102
    float3 _S104 = clamp(g_2, float3(0.0f) , float3(_S103));
    uint3 _S105 = min(uint3(_S104), _S103);
    uint3 _S106 = min(_S105 + _S102, _S103);
    float3 f_2 = _S104 - float3(_S105);

#line 105
    uint3 _S107 = uint3(8U) ;
    uint3 nb_2 = (res_1 + _S107 - _S102) / _S107;
    uint _S108 = _S105.x;

#line 107
    uint _S109 = _S105.y;

#line 107
    uint _S110 = _S105.z;

#line 107
    float _S111 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S108, _S109, _S110), stride_1, c_1, emptyVal_1, kernelContext_14);

#line 107
    uint _S112 = _S106.x;

#line 107
    float _S113 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S112, _S109, _S110), stride_1, c_1, emptyVal_1, kernelContext_14);

#line 107
    float _S114 = f_2.x;

#line 107
    float c00_0 = mix(_S111, _S113, _S114);
    uint _S115 = _S106.y;

#line 108
    float _S116 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S108, _S115, _S110), stride_1, c_1, emptyVal_1, kernelContext_14);

#line 108
    float _S117 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S112, _S115, _S110), stride_1, c_1, emptyVal_1, kernelContext_14);

#line 108
    float c10_0 = mix(_S116, _S117, _S114);
    uint _S118 = _S106.z;

#line 109
    float _S119 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S108, _S109, _S118), stride_1, c_1, emptyVal_1, kernelContext_14);

#line 109
    float _S120 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S112, _S109, _S118), stride_1, c_1, emptyVal_1, kernelContext_14);

#line 109
    float c01_0 = mix(_S119, _S120, _S114);

#line 109
    float _S121 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S108, _S115, _S118), stride_1, c_1, emptyVal_1, kernelContext_14);

#line 109
    float _S122 = volVoxel_0(off_1, brickOff_1, res_1, nb_2, uint3(_S112, _S115, _S118), stride_1, c_1, emptyVal_1, kernelContext_14);

    float _S123 = f_2.y;

#line 111
    return mix(mix(c00_0, c10_0, _S123), mix(c01_0, mix(_S121, _S122, _S114), _S123), f_2.z);
}


#line 9
float volRemap_0(float x_1, float4 r_2)
{
    float _S124 = r_2.x;

#line 11
    bool _S125;

#line 11
    if(_S124 == 0.0f)
    {

#line 11
        _S125 = (r_2.y) == 1.0f;

#line 11
    }
    else
    {

#line 11
        _S125 = false;

#line 11
    }

#line 11
    if(_S125)
    {

#line 11
        _S125 = (r_2.z) == 1.0f;

#line 11
    }
    else
    {

#line 11
        _S125 = false;

#line 11
    }

#line 11
    if(_S125)
    {

#line 11
        _S125 = (r_2.w) == 0.0f;

#line 11
    }
    else
    {

#line 11
        _S125 = false;

#line 11
    }

#line 11
    if(_S125)
    {

#line 12
        return x_1;
    }

    return pow(max(x_1 - _S124, 0.0f) / max(r_2.y - _S124, 9.99999997475242708e-07f), max(r_2.z, 0.0010000000474974513f)) + r_2.w;
}


#line 136
float avg3_0(float3 v_1)
{

#line 136
    return (v_1.x + v_1.y + v_1.z) * 0.3333333432674408f;
}


#line 124
struct VolPoint_0
{
    float3 sigS_0;
    float3 sigA_0;
    float3 emit_0;
    float gW_0;
    float gBackW_0;
    float blendW_0;
    float msW_0;
    float sW_0;
};


#line 152
VolPoint_0 volAt_0(uint base_1, uint count_1, float3 p_5, bool withEmission_0, KernelContext_0 thread* kernelContext_15)
{
    float3 _S126 = float3(0.0f) ;

#line 154
    thread VolPoint_0 v_2;

#line 154
    (&v_2)->sigS_0 = _S126;

#line 154
    (&v_2)->sigA_0 = _S126;

#line 154
    (&v_2)->emit_0 = _S126;

#line 154
    (&v_2)->gW_0 = 0.0f;

#line 154
    (&v_2)->gBackW_0 = 0.0f;

#line 154
    (&v_2)->blendW_0 = 0.0f;

#line 154
    (&v_2)->msW_0 = 0.0f;

#line 154
    (&v_2)->sW_0 = 0.0f;

#line 154
    uint i_4 = 0U;
    for(;;)
    {

#line 155
        if(i_4 < count_1)
        {
        }
        else
        {

#line 155
            break;
        }
        uint h_5 = base_1 + 48U * i_4;

#line 157
        float3 _S127 = volToGrid_0(h_5, p_5, 1.0f, kernelContext_15);

#line 157
        uint3 _S128 = volRes_0(h_5, kernelContext_15);

#line 157
        bool _S129;


        if(any(_S127 < (float3(-0.5f) )))
        {

#line 160
            _S129 = true;

#line 160
        }
        else
        {

#line 160
            _S129 = any(_S127 > (float3(_S128) - float3(0.5f) ));

#line 160
        }

#line 160
        if(_S129)
        {

#line 161
            i_4 = i_4 + 1U;

#line 155
            continue;
        }

#line 162
        uint brickOff_2 = kernelContext_15->lights_0[h_5 + 42U];

#line 162
        float _S130 = volF_0(h_5 + 31U, kernelContext_15);

#line 162
        float _S131 = volF_0(h_5 + 32U, kernelContext_15);

#line 162
        float _S132 = volF_0(h_5 + 33U, kernelContext_15);

#line 162
        float _S133 = volF_0(h_5 + 34U, kernelContext_15);
        float4 dRemap_0 = float4(_S130, _S131, _S132, _S133);

#line 163
        float _S134 = volGrid_0(kernelContext_15->lights_0[h_5 + 15U], brickOff_2, _S128, _S127, 1U, 0U, 0.0f, kernelContext_15);
        float d_2 = volRemap_0(_S134, dRemap_0);
        float3 _S135 = float3(1.0f) ;
        uint _S136 = h_5 + 30U;

#line 166
        float3 scCol_0;

#line 166
        if(kernelContext_15->lights_0[_S136] != 0U)
        {
            uint sco_0 = kernelContext_15->lights_0[_S136] - 1U;

#line 168
            float _S137 = volGrid_0(sco_0, brickOff_2, _S128, _S127, 3U, 0U, 1.0f, kernelContext_15);

#line 168
            float _S138 = volGrid_0(sco_0, brickOff_2, _S128, _S127, 3U, 1U, 1.0f, kernelContext_15);

#line 168
            float _S139 = volGrid_0(sco_0, brickOff_2, _S128, _S127, 3U, 2U, 1.0f, kernelContext_15);

#line 168
            scCol_0 = float3(_S137, _S138, _S139);

#line 166
        }
        else
        {

#line 166
            scCol_0 = _S135;

#line 166
        }

#line 166
        float _S140 = volF_0(h_5 + 18U, kernelContext_15);

#line 166
        float _S141 = volF_0(h_5 + 19U, kernelContext_15);

#line 166
        float _S142 = volF_0(h_5 + 20U, kernelContext_15);

#line 166
        float3 _S143 = float3(d_2) ;

#line 174
        float3 sS_0 = _S143 * float3(_S140, _S141, _S142) * scCol_0;
        float w_3 = avg3_0(sS_0);
        (&v_2)->sigS_0 = (&v_2)->sigS_0 + sS_0;

#line 176
        float _S144 = volF_0(h_5 + 21U, kernelContext_15);

#line 176
        float _S145 = volF_0(h_5 + 22U, kernelContext_15);

#line 176
        float _S146 = volF_0(h_5 + 23U, kernelContext_15);
        (&v_2)->sigA_0 = (&v_2)->sigA_0 + _S143 * float3(_S144, _S145, _S146);

#line 177
        float _S147 = volF_0(h_5 + 24U, kernelContext_15);
        (&v_2)->gW_0 = (&v_2)->gW_0 + w_3 * _S147;

#line 178
        float _S148 = volF_0(h_5 + 39U, kernelContext_15);
        (&v_2)->gBackW_0 = (&v_2)->gBackW_0 + w_3 * _S148;

#line 179
        float _S149 = volF_0(h_5 + 40U, kernelContext_15);
        (&v_2)->blendW_0 = (&v_2)->blendW_0 + w_3 * _S149;

#line 180
        float _S150 = volF_0(h_5 + 41U, kernelContext_15);
        (&v_2)->msW_0 = (&v_2)->msW_0 + w_3 * _S150;
        (&v_2)->sW_0 = (&v_2)->sW_0 + w_3;
        if(!withEmission_0)
        {

#line 184
            i_4 = i_4 + 1U;

#line 155
            continue;
        }

#line 185
        uint _S151 = h_5 + 16U;

#line 185
        if(kernelContext_15->lights_0[_S151] != 0U)
        {

#line 185
            float _S152 = volF_0(h_5 + 27U, kernelContext_15);

#line 185
            float _S153 = volGrid_0(kernelContext_15->lights_0[_S151] - 1U, brickOff_2, _S128, _S127, 1U, 0U, 0.0f, kernelContext_15);


            float x_2 = clamp(_S153 / max(_S152, 9.99999968265522539e-21f), 0.0f, 1.0f) * 63.0f;
            uint _S154 = min(uint(x_2), 62U);
            uint tb_1 = kernelContext_15->lights_0[h_5 + 26U] - 1U + 3U * _S154;

#line 190
            float _S155 = volF_0(tb_1, kernelContext_15);

#line 190
            float _S156 = volF_0(tb_1 + 1U, kernelContext_15);

#line 190
            float _S157 = volF_0(tb_1 + 2U, kernelContext_15);
            float3 a_0 = float3(_S155, _S156, _S157);

#line 191
            float _S158 = volF_0(tb_1 + 3U, kernelContext_15);

#line 191
            float _S159 = volF_0(tb_1 + 4U, kernelContext_15);

#line 191
            float _S160 = volF_0(tb_1 + 5U, kernelContext_15);

            (&v_2)->emit_0 = (&v_2)->emit_0 + mix(a_0, float3(_S158, _S159, _S160), float3((x_2 - float(_S154))) );

#line 185
        }

#line 195
        uint _S161 = h_5 + 17U;

#line 195
        if(kernelContext_15->lights_0[_S161] != 0U)
        {
            uint eo_0 = kernelContext_15->lights_0[_S161] - 1U;

#line 197
            float _S162 = volF_0(h_5 + 35U, kernelContext_15);

#line 197
            float _S163 = volF_0(h_5 + 36U, kernelContext_15);

#line 197
            float _S164 = volF_0(h_5 + 37U, kernelContext_15);

#line 197
            float _S165 = volF_0(h_5 + 38U, kernelContext_15);
            float4 eRemap_0 = float4(_S162, _S163, _S164, _S165);

#line 198
            float _S166 = volGrid_0(eo_0, brickOff_2, _S128, _S127, 3U, 0U, 0.0f, kernelContext_15);

            float _S167 = volRemap_0(_S166, eRemap_0);

#line 200
            float _S168 = volGrid_0(eo_0, brickOff_2, _S128, _S127, 3U, 1U, 0.0f, kernelContext_15);
            float _S169 = volRemap_0(_S168, eRemap_0);

#line 201
            float _S170 = volGrid_0(eo_0, brickOff_2, _S128, _S127, 3U, 2U, 0.0f, kernelContext_15);

#line 199
            float3 er_0 = float3(_S167, _S169, volRemap_0(_S170, eRemap_0));

#line 199
            float _S171 = volF_0(h_5 + 28U, kernelContext_15);



            (&v_2)->emit_0 = (&v_2)->emit_0 + float3(_S171)  * er_0;

#line 195
        }

#line 155
        i_4 = i_4 + 1U;

#line 155
    }

#line 206
    return v_2;
}


#line 104 "shaders/include/pt_core.slang"
float3 clampIndirect_0(uint depth_2, float3 c_2, KernelContext_0 thread* kernelContext_16)
{
    float limit_0 = (as_type<float>((kernelContext_16->params_0[int(83)])));

#line 106
    bool _S172;
    if(depth_2 > 0U)
    {

#line 107
        _S172 = limit_0 > 0.0f;

#line 107
    }
    else
    {

#line 107
        _S172 = false;

#line 107
    }

#line 107
    float3 _S173;

#line 107
    if(_S172)
    {
        float _S174 = max(c_2.x, max(c_2.y, c_2.z));
        if(_S174 > limit_0)
        {

#line 110
            _S173 = c_2 * float3((limit_0 / _S174)) ;

#line 110
        }
        else
        {

#line 110
            _S173 = c_2;

#line 110
        }

#line 107
    }
    else
    {

#line 107
        _S173 = c_2;

#line 107
    }

#line 113
    return _S173;
}


#line 563
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_3)
{
    if(depth_3 == 0U)
    {

#line 566
        this_1->emission_0 = this_1->emission_0 + c_3;

#line 565
    }
    else
    {

#line 567
        if(cls_1 == 0U)
        {

#line 568
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_3;

#line 567
        }
        else
        {

#line 569
            if(cls_1 == 1U)
            {

#line 570
                this_1->specular_0 = this_1->specular_0 + c_3;

#line 569
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_3;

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
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_4, KernelContext_0 thread* kernelContext_17)
{

#line 534
    float3 _S175 = clampIndirect_0(depth_4, c_4, kernelContext_17);


    this_2->total_0 = this_2->total_0 + _S175;
    if(lightingCompiled_0)
    {

#line 539
        Parts_file_0(this_2, depth_4, cls_2, _S175);

#line 538
    }

    return;
}


#line 115 "shaders/include/volume.slang"
struct VolPhase_0
{
    float g_3;
    float gBack_0;
    float blend_0;
    float msBoost_0;
};


#line 138
VolPhase_0 volPhaseOf_0(const VolPoint_0 thread* v_3)
{
    thread VolPhase_0 p_6;

#line 140
    (&p_6)->g_3 = 0.0f;

#line 140
    (&p_6)->gBack_0 = 0.0f;

#line 140
    (&p_6)->blend_0 = 0.0f;

#line 140
    (&p_6)->msBoost_0 = 0.0f;

#line 140
    float _S176 = v_3->sW_0;
    if((v_3->sW_0) > 0.0f)
    {
        float inv_2 = 1.0f / _S176;
        (&p_6)->g_3 = v_3->gW_0 * inv_2;
        (&p_6)->gBack_0 = v_3->gBackW_0 * inv_2;
        (&p_6)->blend_0 = clamp(v_3->blendW_0 * inv_2, 0.0f, 1.0f);
        (&p_6)->msBoost_0 = clamp(v_3->msW_0 * inv_2, 0.0f, 2.0f);

#line 141
    }

#line 149
    return p_6;
}


#line 668 "shaders/include/pt_core.slang"
uint volFreeFlight_0(float3 o_2, float3 d_3, float tEnd_1, uint depth_5, uint cls_3, Rng_0 thread* rng_2, float3 thread* thr_1, Parts_0 thread* parts_1, float thread* tS_0, VolPhase_0 thread* ph_0, KernelContext_0 thread* kernelContext_18)
{
    *tS_0 = 0.0f;

#line 670
    ph_0->g_3 = 0.0f;

#line 670
    ph_0->gBack_0 = 0.0f;

#line 670
    ph_0->blend_0 = 0.0f;

#line 670
    ph_0->msBoost_0 = 0.0f;

#line 670
    uint k_0 = 0U;

#line 670
    float t_1 = 0.0f;


    for(;;)
    {

#line 673
        if(k_0 < 4096U)
        {
        }
        else
        {

#line 673
            break;
        }
        thread float tNext_1;

#line 675
        float _S177 = volMajorantAt_0(kernelContext_18->params_0[int(100)], kernelContext_18->params_0[int(101)], o_2, d_3, t_1, tEnd_1, &tNext_1, kernelContext_18);

#line 675
        float step_0;

        if(_S177 > 0.0f)
        {

#line 677
            float _S178 = Rng_next_0(rng_2);

#line 677
            step_0 = - log(1.0f - _S178) / _S177;

#line 677
        }
        else
        {

#line 677
            step_0 = 1.00000001504746622e+30f;

#line 677
        }
        float _S179 = t_1 + step_0;

#line 678
        if(_S179 >= tNext_1)
        {
            float t_2 = tNext_1;
            if(tNext_1 >= tEnd_1)
            {

#line 682
                return 0U;
            }

#line 682
            t_1 = t_2;
            k_0 = k_0 + 1U;

#line 673
            continue;
        }

#line 673
        VolPoint_0 _S180 = volAt_0(kernelContext_18->params_0[int(100)], kernelContext_18->params_0[int(101)], o_2 + d_3 * float3(_S179) , true, kernelContext_18);

#line 687
        if(any((_S180.emit_0) > (float3(0.0f) )))
        {

#line 687
            Parts_add_0(parts_1, depth_5, cls_3, *thr_1 * _S180.emit_0 / float3(_S177) , kernelContext_18);

#line 687
        }

        float pA_0 = avg3_0(_S180.sigA_0) / _S177;
        float pS_0 = avg3_0(_S180.sigS_0) / _S177;
        float u_1 = Rng_next_0(rng_2);
        if(u_1 < pA_0)
        {

#line 693
            return 2U;
        }

#line 694
        if(u_1 < (pA_0 + pS_0))
        {
            *thr_1 = *thr_1 * (_S180.sigS_0 / float3((pS_0 * _S177)) );
            *tS_0 = _S179;

#line 697
            thread VolPoint_0 _S181 = _S180;

#line 697
            VolPhase_0 _S182 = volPhaseOf_0(&_S181);
            *ph_0 = _S182;
            return 1U;
        }
        *thr_1 = *thr_1 * (max(float3(_S177)  - _S180.sigS_0 - _S180.sigA_0, float3(0.0f) ) / float3((_S177 * max(1.0f - pA_0 - pS_0, 9.99999997475242708e-07f))) );

#line 701
        t_1 = _S179;

#line 673
        k_0 = k_0 + 1U;

#line 673
    }

#line 703
    return 0U;
}


#line 59
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1146
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 1146
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1533
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_19)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_19->params_0[int(6)] & 1U);
    float _S183 = (as_type<float>((0U)));

#line 1536
    *(kernelContext_19->restir_0+(co_0 + 14U)) = _S183;
    *(kernelContext_19->restir_0+(co_0 + 27U)) = _S183;
    return;
}


#line 277
float iesFactor_0(uint po_0, float3 d_4, KernelContext_0 thread* kernelContext_20)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_4, float3((as_type<float>((kernelContext_20->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_20->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_20->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_1 = degrees_0(atan2(dot(d_4, float3((as_type<float>((kernelContext_20->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_20->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_20->lights_0[po_0 + 5U]))))), dot(d_4, float3((as_type<float>((kernelContext_20->lights_0[po_0]))), (as_type<float>((kernelContext_20->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_20->lights_0[po_0 + 2U])))))));

#line 283
    float ph_2;
    if(ph_1 < 0.0f)
    {

#line 284
        ph_2 = ph_1 + 360.0f;

#line 284
    }
    else
    {

#line 284
        ph_2 = ph_1;

#line 284
    }

    uint _S184 = min(uint(th_0), 179U);
    uint _S185 = min(uint(ph_2), 359U);
    float ft_0 = th_0 - float(_S184);

    uint t_3 = po_0 + 9U;
    uint _S186 = t_3 + _S185 * 181U + _S184;
    uint _S187 = t_3 + (_S185 + 1U) * 181U + _S184;
    return mix(mix((as_type<float>((kernelContext_20->lights_0[_S186]))), (as_type<float>((kernelContext_20->lights_0[_S186 + 1U]))), ft_0), mix((as_type<float>((kernelContext_20->lights_0[_S187]))), (as_type<float>((kernelContext_20->lights_0[_S187 + 1U]))), ft_0), ph_2 - float(_S185));
}


#line 773
float3 deltaLight_0(uint o_3, float3 p_7, float3 thread* wi_0, float thread* dist_0, KernelContext_0 thread* kernelContext_21)
{
    float3 col_0 = float3((as_type<float>((kernelContext_21->lights_0[o_3 + 1U]))), (as_type<float>((kernelContext_21->lights_0[o_3 + 2U]))), (as_type<float>((kernelContext_21->lights_0[o_3 + 3U])))) * float3((as_type<float>((kernelContext_21->lights_0[o_3 + 4U])))) ;
    float3 vec_0 = float3((as_type<float>((kernelContext_21->lights_0[o_3 + 5U]))), (as_type<float>((kernelContext_21->lights_0[o_3 + 6U]))), (as_type<float>((kernelContext_21->lights_0[o_3 + 7U]))));

#line 776
    bool _S188;
    if(kernelContext_21->lights_0[o_3] == 1U)
    {

#line 777
        _S188 = true;

#line 777
    }
    else
    {

#line 777
        _S188 = kernelContext_21->lights_0[o_3] == 3U;

#line 777
    }

#line 777
    if(_S188)
    {
        *wi_0 = - normalize(vec_0);
        *dist_0 = 1.00000001504746622e+30f;
        return col_0;
    }
    float3 toL_0 = vec_0 - p_7;
    float d2_0 = dot(toL_0, toL_0);
    float _S189 = sqrt(d2_0);

#line 785
    *dist_0 = _S189;
    *wi_0 = toL_0 / float3(_S189) ;
    float3 li_0 = col_0 / float3(d2_0) ;
    uint _S190 = o_3 + 15U;

#line 788
    float3 li_1;

#line 788
    if(kernelContext_21->lights_0[_S190] != 0U)
    {

#line 788
        float _S191 = iesFactor_0(kernelContext_21->lights_0[_S190] - 1U, - *wi_0, kernelContext_21);

#line 788
        li_1 = li_0 * float3(_S191) ;

#line 788
    }
    else
    {

#line 788
        li_1 = li_0;

#line 788
    }

    if(kernelContext_21->lights_0[o_3] == 2U)
    {

        float att_0 = saturate(dot(float3((as_type<float>((kernelContext_21->lights_0[o_3 + 8U]))), (as_type<float>((kernelContext_21->lights_0[o_3 + 9U]))), (as_type<float>((kernelContext_21->lights_0[o_3 + 10U])))), - *wi_0) * (as_type<float>((kernelContext_21->lights_0[o_3 + 11U]))) + (as_type<float>((kernelContext_21->lights_0[o_3 + 12U]))));

#line 793
        li_1 = li_1 * float3((att_0 * att_0)) ;

#line 790
    }

#line 796
    return li_1;
}


#line 376
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_22)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_22->texInfo_0[ti_0 + 1U], kernelContext_22->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_22->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_22->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_22->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 599
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_23)
{
    uint _S192 = instIdx_0 * 16U;

#line 601
    uint mi_0 = kernelContext_23->instances_0[_S192 + 2U] * 32U;
    float op_0 = kernelContext_23->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_23->materials_0[mi_0 + 23U]);

#line 603
    bool _S193;
    if(tex_1 > 0U)
    {

#line 604
        _S193 = op_0 > 0.0f;

#line 604
    }
    else
    {

#line 604
        _S193 = false;

#line 604
    }

#line 604
    float op_1;

#line 604
    if(_S193)
    {
        uint tri_0 = kernelContext_23->instances_0[_S192 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_23->instances_0[_S192];
        float2 uv0_0 = float2(kernelContext_23->uvs_0[2U * (kernelContext_23->indices_0[tri_0] + vo_0)], kernelContext_23->uvs_0[2U * (kernelContext_23->indices_0[tri_0] + vo_0) + 1U]);
        uint _S194 = tri_0 + 1U;
        uint _S195 = tri_0 + 2U;

#line 610
        float3 _S196 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_23->uvs_0[2U * (kernelContext_23->indices_0[_S194] + vo_0)], kernelContext_23->uvs_0[2U * (kernelContext_23->indices_0[_S194] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_23->uvs_0[2U * (kernelContext_23->indices_0[_S195] + vo_0)], kernelContext_23->uvs_0[2U * (kernelContext_23->indices_0[_S195] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_23);

#line 610
        op_1 = op_0 * _S196.x;

#line 604
    }
    else
    {

#line 604
        op_1 = op_0;

#line 604
    }

#line 613
    if(kernelContext_23->params_0[int(102)] != 0U)
    {
        uint po_1 = kernelContext_23->lights_0[kernelContext_23->params_0[int(102)] - 1U + instIdx_0];
        if(po_1 != 0U)
        {

#line 616
            op_1 = op_1 * (as_type<float>((kernelContext_23->lights_0[po_1 + 3U])));

#line 616
        }

#line 613
    }

#line 619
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


#line 624 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_4, float3 d_5, float tmax_0, KernelContext_0 thread* kernelContext_24)
{
    bool _S197 = kernelContext_24->params_0[int(81)] == 0U;

#line 626
    uint layer_0 = 0U;

#line 626
    float3 _S198 = o_4;

#line 626
    float _S199 = tmax_0;
    for(;;)
    {

#line 627
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 627
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S198;
        (&ray_0)->Direction_0 = d_5;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S199;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_24->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 636
            bool _S200 = ((&q_0)->next());

#line 636
            if(_S200)
            {
            }
            else
            {

#line 636
                break;
            }

#line 636
        }
        uint _S201 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 637
        if(_S201 != 1U)
        {

#line 638
            return false;
        }

#line 639
        if(_S197)
        {

#line 640
            return true;
        }

#line 641
        uint _S202 = ((&q_0)->get_committed_instance_id());

#line 641
        uint _S203 = ((&q_0)->get_committed_primitive_id());

#line 641
        float2 _S204 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 641
        float _S205 = opacityAt_0(_S202, _S203, _S204, kernelContext_24);
        if(_S205 >= 1.0f)
        {

#line 643
            return true;
        }
        uint h_6 = (((((((as_type<uint>((_S198.x))) * 73856093U) ^ ((as_type<uint>((_S198.y))) * 19349663U)) ^ ((as_type<uint>((_S198.z))) * 83492791U)) ^ ((as_type<uint>((d_5.x))) * 2654435761U)) ^ ((as_type<uint>((d_5.y))) * 40503U)) ^ ((as_type<uint>((d_5.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_7 = (h_6 ^ (h_6 >> 16U)) * 2146121005U;

        uint h_8 = (h_7 ^ (h_7 >> 15U)) * 2221713035U;

        if((float((h_8 ^ (h_8 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S205)
        {

#line 652
            return true;
        }

#line 653
        float _S206 = ((&q_0)->get_committed_distance());

#line 653
        float adv_0 = _S206 + 9.9999997473787516e-05f;
        float3 _S207 = _S198 + d_5 * float3(adv_0) ;
        float _S208 = _S199 - adv_0;
        if(_S208 <= 0.0f)
        {

#line 657
            return false;
        }

#line 627
        layer_0 = layer_0 + 1U;

#line 627
        _S198 = _S207;

#line 627
        _S199 = _S208;

#line 627
    }

#line 659
    return true;
}


#line 708
float3 volTr_0(float3 o_5, float3 d_6, float tEnd_2, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_25)
{
    if(kernelContext_25->params_0[int(101)] == 0U)
    {

#line 711
        return float3(1.0f) ;
    }

#line 712
    float3 _S209 = float3(1.0f) ;

#line 712
    uint k_1 = 0U;

#line 712
    float t_4 = 0.0f;

#line 712
    float3 tr_0 = _S209;

    for(;;)
    {

#line 714
        if(k_1 < 4096U)
        {
        }
        else
        {

#line 714
            break;
        }
        thread float tNext_2;

#line 716
        float _S210 = volMajorantAt_0(kernelContext_25->params_0[int(100)], kernelContext_25->params_0[int(101)], o_5, d_6, t_4, tEnd_2, &tNext_2, kernelContext_25);

#line 716
        float step_1;

        if(_S210 > 0.0f)
        {

#line 718
            float _S211 = Rng_next_0(rng_3);

#line 718
            step_1 = - log(1.0f - _S211) / _S210;

#line 718
        }
        else
        {

#line 718
            step_1 = 1.00000001504746622e+30f;

#line 718
        }
        float _S212 = t_4 + step_1;

#line 719
        if(_S212 >= tNext_2)
        {
            float t_5 = tNext_2;
            if(tNext_2 >= tEnd_2)
            {

#line 723
                break;
            }

#line 723
            t_4 = t_5;
            k_1 = k_1 + 1U;

#line 714
            continue;
        }

#line 714
        VolPoint_0 _S213 = volAt_0(kernelContext_25->params_0[int(100)], kernelContext_25->params_0[int(101)], o_5 + d_6 * float3(_S212) , false, kernelContext_25);

#line 728
        float3 _S214 = float3(0.0f) ;

#line 728
        float3 tr_1 = tr_0 * max(_S209 - (_S213.sigS_0 + _S213.sigA_0) / float3(_S210) , _S214);
        float _S215 = max(tr_1.x, max(tr_1.y, tr_1.z));

#line 729
        float3 tr_2;
        if(_S215 < 0.20000000298023224f)
        {
            float _S216 = Rng_next_0(rng_3);

#line 732
            if(_S216 >= _S215)
            {

#line 733
                return _S214;
            }

#line 733
            tr_2 = tr_1 / float3(_S215) ;

#line 730
        }
        else
        {

#line 730
            tr_2 = tr_1;

#line 730
        }

#line 730
        t_4 = _S212;

#line 730
        tr_0 = tr_2;

#line 714
        k_1 = k_1 + 1U;

#line 714
    }

#line 737
    return tr_0;
}


#line 764
float3 volCloudTr_0(float3 tr_3, float msBoost_1)
{
    if(msBoost_1 <= 0.0f)
    {

#line 767
        return tr_3;
    }
    return mix(tr_3, pow(max(tr_3, float3(0.0f) ), float3(0.44999998807907104f) ), float3(saturate(msBoost_1 * 0.34999999403953552f)) );
}


#line 211 "shaders/include/volume.slang"
float hgPhase_0(float g_4, float c_5)
{
    float _S217 = g_4 * g_4;

#line 213
    float den_0 = 1.0f + _S217 - 2.0f * g_4 * c_5;
    return (1.0f - _S217) / (12.566370964050293f * den_0 * sqrt(max(den_0, 9.999999960041972e-13f)));
}


float dualHgPhase_0(const VolPhase_0 thread* ph_3, float c_6)
{

#line 218
    float _S218 = ph_3->blend_0;

    if((ph_3->blend_0) <= 0.0f)
    {

#line 221
        return hgPhase_0(ph_3->g_3, c_6);
    }

#line 222
    return mix(hgPhase_0(ph_3->g_3, c_6), hgPhase_0(ph_3->gBack_0, c_6), _S218);
}


#line 543 "shaders/include/pt_core.slang"
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_6, uint cls_4, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_26)
{
    if(depth_6 > 0U)
    {

#line 545
        float3 _S219 = clampIndirect_0(depth_6, c_7, kernelContext_26);


        this_3->total_0 = this_3->total_0 + _S219;
        if(lightingCompiled_0)
        {

#line 550
            Parts_file_0(this_3, depth_6, cls_4, _S219);

#line 549
        }

#line 545
    }
    else
    {

#line 554
        this_3->total_0 = this_3->total_0 + c_7;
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
    float x_3 = u_2 * float(n_0);
    uint _S220 = min(uint(x_3), n_0 - 1U);

    uint _S221 = base_2 + 2U * _S220;

#line 357
    uint _S222;

#line 357
    if((x_3 - float(_S220)) < table_0[_S221])
    {

#line 357
        _S222 = _S220;

#line 357
    }
    else
    {

#line 357
        _S222 = (as_type<uint>((table_0[_S221 + 1U])));

#line 357
    }

#line 357
    return _S222;
}


#line 319
float3 envTexel_0(uint i_5, uint j_0, KernelContext_0 thread* kernelContext_27)
{
    uint o_6 = 3U * (j_0 * kernelContext_27->params_0[int(24)] + i_5);
    return float3(kernelContext_27->envPixels_0[o_6], kernelContext_27->envPixels_0[o_6 + 1U], kernelContext_27->envPixels_0[o_6 + 2U]);
}


#line 259
float lum_0(float3 c_8)
{

#line 259
    return dot(c_8, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 360
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_28)
{
    uint w_4 = kernelContext_28->params_0[int(24)];
    uint h_9 = kernelContext_28->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_28->envMarginal_0, 0U, h_9, u1_0);
    uint i_6 = sampleAlias_0(kernelContext_28->envCond_0, j_1 * w_4 * 2U, w_4, u2_0);
    float phi_0 = ((float(i_6) + u3_0) / float(w_4) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_9) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 368
    float3 _S223 = envTexel_0(i_6, j_1, kernelContext_28);
    *le_0 = _S223;
    float _S224 = lum_0(_S223);

#line 370
    float _S225 = pf_0(26U, kernelContext_28);

#line 370
    *pdf_0 = _S224 * _S225;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 1543
void volumeNee_0(Parts_0 thread* parts_2, uint depth_7, uint cls_5, float3 x_4, float3 dir_1, const VolPhase_0 thread* phP_0, float3 thr_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_29)
{
    uint emitterCount_0 = kernelContext_29->params_0[int(23)];
    bool hasEnv_0 = kernelContext_29->params_0[int(24)] > 0U;

#line 1546
    float pEnv_0;
    if(hasEnv_0)
    {

#line 1547
        if(emitterCount_0 > 0U)
        {

#line 1547
            pEnv_0 = 0.5f;

#line 1547
        }
        else
        {

#line 1547
            pEnv_0 = 1.0f;

#line 1547
        }

#line 1547
    }
    else
    {

#line 1547
        pEnv_0 = 0.0f;

#line 1547
    }

#line 1547
    uint li_2 = 0U;
    for(;;)
    {

#line 1548
        if(li_2 < (kernelContext_29->params_0)[int(5)])
        {
        }
        else
        {

#line 1548
            break;
        }
        uint o_7 = li_2 * 16U;
        if(kernelContext_29->lights_0[o_7] == 3U)
        {

#line 1552
            li_2 = li_2 + 1U;

#line 1548
            continue;
        }



        thread float3 wi_1;
        thread float dist_1;

#line 1554
        float3 _S226 = deltaLight_0(o_7, x_4, &wi_1, &dist_1, kernelContext_29);

#line 1554
        bool _S227 = occluded_0(x_4, wi_1, dist_1 - 0.0010000000474974513f, kernelContext_29);

        if(!_S227)
        {

#line 1556
            float3 _S228 = volTr_0(x_4, wi_1, dist_1 - 0.0010000000474974513f, rng_4, kernelContext_29);

            float3 trL_0 = volCloudTr_0(_S228, phP_0->msBoost_0);

#line 1558
            float _S229 = dualHgPhase_0(phP_0, dot(dir_1, wi_1));
            float3 c_9 = thr_2 * float3(_S229)  * _S226 * trL_0;

#line 1559
            Parts_addLight_0(parts_2, depth_7, cls_5, c_9, c_9, float3(0.0f) , kernelContext_29);

#line 1556
        }

#line 1548
        li_2 = li_2 + 1U;

#line 1548
    }

#line 1563
    float chooseLight_0 = Rng_next_0(rng_4);

#line 1563
    bool _S230;
    if(hasEnv_0)
    {

#line 1564
        _S230 = chooseLight_0 < pEnv_0;

#line 1564
    }
    else
    {

#line 1564
        _S230 = false;

#line 1564
    }

#line 1564
    if(_S230)
    {


        float _S231 = Rng_next_0(rng_4);

#line 1568
        float _S232 = Rng_next_0(rng_4);

#line 1568
        float _S233 = Rng_next_0(rng_4);

#line 1568
        float _S234 = Rng_next_0(rng_4);

#line 1566
        thread float pdfE_0;
        thread float3 leE_0;

#line 1567
        float3 _S235 = envSample_0(_S231, _S232, _S233, _S234, &pdfE_0, &leE_0, kernelContext_29);

        if(pdfE_0 > 0.0f)
        {

#line 1569
            bool _S236 = occluded_0(x_4, _S235, 1.00000001504746622e+30f, kernelContext_29);

#line 1569
            _S230 = !_S236;

#line 1569
        }
        else
        {

#line 1569
            _S230 = false;

#line 1569
        }

#line 1569
        if(_S230)
        {
            float pl_0 = pEnv_0 * pdfE_0;

#line 1571
            float _S237 = dualHgPhase_0(phP_0, dot(dir_1, _S235));

#line 1571
            float3 _S238 = volTr_0(x_4, _S235, 1.00000001504746622e+30f, rng_4, kernelContext_29);


            float _S239 = pl_0 * pl_0;

#line 1574
            float3 c_10 = thr_2 * float3(_S237)  * leE_0 / float3(pl_0)  * float3((_S239 / (_S239 + _S237 * _S237)))  * volCloudTr_0(_S238, phP_0->msBoost_0);

#line 1574
            Parts_addLight_0(parts_2, depth_7, cls_5, c_10, c_10, float3(0.0f) , kernelContext_29);

#line 1569
        }

#line 1564
    }
    else
    {

#line 1578
        if(emitterCount_0 > 0U)
        {
            float ue_0 = Rng_next_0(rng_4);
            float ua_0 = Rng_next_0(rng_4);
            float ub_0 = Rng_next_0(rng_4);
            uint e_0 = sampleAlias_0(kernelContext_29->emitCdf_0, 0U, emitterCount_0, ue_0) * 16U;
            float3 a_1 = float3(kernelContext_29->emitters_0[e_0], kernelContext_29->emitters_0[e_0 + 1U], kernelContext_29->emitters_0[e_0 + 2U]);
            float3 b_1 = float3(kernelContext_29->emitters_0[e_0 + 3U], kernelContext_29->emitters_0[e_0 + 4U], kernelContext_29->emitters_0[e_0 + 5U]);
            float3 c3_0 = float3(kernelContext_29->emitters_0[e_0 + 6U], kernelContext_29->emitters_0[e_0 + 7U], kernelContext_29->emitters_0[e_0 + 8U]);
            float su_0 = sqrt(ua_0);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_1 * float3((su_0 * (1.0f - ub_0)))  + c3_0 * float3((su_0 * ub_0))  - x_4;
            float d2_1 = dot(toL_1, toL_1);
            float dist_2 = sqrt(d2_1);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosl_0 = abs(dot(normalize(cross(b_1 - a_1, c3_0 - a_1)), wi_2));
            if(cosl_0 > 9.9999997473787516e-06f)
            {

#line 1594
                bool _S240 = occluded_0(x_4, wi_2, dist_2 * 0.99900001287460327f, kernelContext_29);

#line 1594
                _S230 = !_S240;

#line 1594
            }
            else
            {

#line 1594
                _S230 = false;

#line 1594
            }

#line 1594
            if(_S230)
            {
                float pl_1 = (1.0f - pEnv_0) * kernelContext_29->emitters_0[e_0 + 13U] * d2_1 / (kernelContext_29->emitters_0[e_0 + 12U] * cosl_0);

#line 1596
                float _S241 = dualHgPhase_0(phP_0, dot(dir_1, wi_2));

                float3 le_1 = float3(kernelContext_29->emitters_0[e_0 + 9U], kernelContext_29->emitters_0[e_0 + 10U], kernelContext_29->emitters_0[e_0 + 11U]);

#line 1598
                float3 _S242 = volTr_0(x_4, wi_2, dist_2 * 0.99900001287460327f, rng_4, kernelContext_29);

                float _S243 = pl_1 * pl_1;

#line 1600
                float3 c_11 = thr_2 * float3(_S241)  * le_1 / float3(pl_1)  * float3((_S243 / (_S243 + _S241 * _S241)))  * volCloudTr_0(_S242, phP_0->msBoost_0);

#line 1600
                Parts_addLight_0(parts_2, depth_7, cls_5, c_11, c_11, float3(0.0f) , kernelContext_29);

#line 1594
            }

#line 1578
        }

#line 1564
    }

#line 1604
    return;
}


#line 233
void basis_0(float3 n_1, float3 thread* t_6, float3 thread* b_2)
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
    float3 _S244 = normalize(cross(n_1, a_2));

#line 236
    *b_2 = _S244;
    *t_6 = cross(_S244, n_1);
    return;
}


#line 741
float3 sampleHg_0(float3 d_7, float g_5, float u1_1, float u2_1)
{
    float _S245 = 1.0f - 2.0f * u1_1;

#line 743
    float c_12;
    if((abs(g_5)) >= 0.0010000000474974513f)
    {
        float _S246 = g_5 * g_5;

#line 746
        float _S247 = 2.0f * g_5;

#line 746
        float s_3 = (1.0f - _S246) / (1.0f - g_5 + _S247 * u1_1);

#line 746
        c_12 = clamp((1.0f + _S246 - s_3 * s_3) / _S247, -1.0f, 1.0f);

#line 744
    }
    else
    {

#line 744
        c_12 = _S245;

#line 744
    }

#line 749
    float sn_0 = sqrt(max(0.0f, 1.0f - c_12 * c_12));
    float phi_1 = 6.2831854820251465f * u2_1;
    thread float3 t_7;

#line 751
    thread float3 b_3;
    basis_0(d_7, &t_7, &b_3);
    return normalize(float3((sn_0 * cos(phi_1)))  * t_7 + float3((sn_0 * sin(phi_1)))  * b_3 + float3(c_12)  * d_7);
}


float3 sampleDualHg_0(float3 d_8, const VolPhase_0 thread* ph_4, float uPick_0, float u1_2, float u2_2)
{

#line 757
    float _S248 = ph_4->blend_0;

#line 757
    bool _S249;

    if((ph_4->blend_0) > 0.0f)
    {

#line 759
        _S249 = uPick_0 < _S248;

#line 759
    }
    else
    {

#line 759
        _S249 = false;

#line 759
    }

#line 759
    float g_6;

#line 759
    if(_S249)
    {

#line 759
        g_6 = ph_4->gBack_0;

#line 759
    }
    else
    {

#line 759
        g_6 = ph_4->g_3;

#line 759
    }
    return sampleHg_0(d_8, g_6, u1_2, u2_2);
}


#line 326
void envCoords_0(float3 d_9, uint thread* i_7, uint thread* j_2, KernelContext_0 thread* kernelContext_30)
{
    uint w_5 = kernelContext_30->params_0[int(24)];
    uint h_10 = kernelContext_30->params_0[int(25)];

    float v_4 = acos(clamp(d_9.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_7 = min(uint((atan2(d_9.x, - d_9.z) * 0.15915493667125702f + 0.5f) * float(w_5)), w_5 - 1U);
    *j_2 = min(uint(v_4 * float(h_10)), h_10 - 1U);
    return;
}


#line 345
float envPdf_0(float3 d_10, KernelContext_0 thread* kernelContext_31)
{
    thread uint i_8;

#line 347
    thread uint j_3;

#line 347
    envCoords_0(d_10, &i_8, &j_3, kernelContext_31);

#line 347
    float3 _S250 = envTexel_0(i_8, j_3, kernelContext_31);

    float _S251 = lum_0(_S250);

#line 349
    float _S252 = pf_0(26U, kernelContext_31);

#line 349
    return _S251 * _S252;
}


#line 336
float3 envRadiance_0(float3 d_11, KernelContext_0 thread* kernelContext_32)
{
    thread uint i_9;

#line 338
    thread uint j_4;

#line 338
    envCoords_0(d_11, &i_9, &j_4, kernelContext_32);

#line 338
    float3 _S253 = envTexel_0(i_9, j_4, kernelContext_32);

    return _S253;
}


#line 132
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 146
InstXform_0 loadInstXform_0(uint base_3, KernelContext_0 thread* kernelContext_33)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_33->instances_0[base_3]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 1U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 2U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_33->instances_0[base_3 + 4U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 5U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 6U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_33->instances_0[base_3 + 8U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 9U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 10U]))), (as_type<float>((kernelContext_33->instances_0[base_3 + 11U]))));
    return xf_0;
}


#line 130
float3 vertexPos_0(uint v_5, KernelContext_0 thread* kernelContext_34)
{

#line 130
    uint _S254 = 3U * v_5;

#line 130
    return float3(kernelContext_34->positions_0[_S254], kernelContext_34->positions_0[_S254 + 1U], kernelContext_34->positions_0[_S254 + 2U]);
}


#line 155
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_8)
{
    return float3(dot(xf_1->r0_0.xyz, p_8) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_8) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_8) + xf_1->r2_0.w);
}


#line 64
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 1147
uint restirScratch_0(uint pixel_2)
{

#line 1147
    return pixel_2 * 80U + 56U;
}


#line 191
float3 vertexNormal_0(uint v_6, KernelContext_0 thread* kernelContext_35)
{

#line 191
    uint _S255 = 3U * v_6;

#line 191
    return float3(kernelContext_35->vnormals_0[_S255], kernelContext_35->vnormals_0[_S255 + 1U], kernelContext_35->vnormals_0[_S255 + 2U]);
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
    float3 _S256 = xf_2->r1_0.xyz;

#line 165
    float3 _S257 = xf_2->r2_0.xyz;

#line 165
    float3 c0_1 = cross(_S256, _S257);
    float3 _S258 = xf_2->r0_0.xyz;

#line 166
    float s_4;

#line 166
    if((dot(_S258, c0_1)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_4)  * cross(_S257, _S258);
    (&nx_0)->c2_0 = float3(s_4)  * cross(_S258, _S256);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_2)
{
    return float3(dot(nx_1->c0_0, n_2), dot(nx_1->c1_0, n_2), dot(nx_1->c2_0, n_2));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_12, float3 n_3)
{
    float l_0 = dot(n_3, n_3);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S259 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_12, _S259), 0.0f))  * _S259;
}

float3 shadingPointOffset_0(float3 p_9, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S260 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S261 = float3(b1_0) ;

#line 20
    float3 _S262 = float3(b2_0) ;

#line 20
    float s_5;



    if((dot(_S260 * n0_0 + _S261 * n1_0 + _S262 * n2_0, ng_0)) < 0.0f)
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
    return p_9 + _S260 * terminatorLift_0(p_9 - p0_0, float3(s_5)  * n0_0) + _S261 * terminatorLift_0(p_9 - p1_0, float3(s_5)  * n1_0) + _S262 * terminatorLift_0(p_9 - p2_0, float3(s_5)  * n2_0);
}


#line 273 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_36)
{

#line 273
    return kernelContext_36->lights_0[kernelContext_36->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 272
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_37)
{

#line 272
    return kernelContext_37->lights_0[kernelContext_37->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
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
    float _S263 = eta_0 * cost_0;

#line 228
    float rs_0 = (cosi_0 - _S263) / (cosi_0 + _S263);
    float _S264 = eta_0 * cosi_0;

#line 229
    float rp_0 = (_S264 - cost_0) / (_S264 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 270
float albedoAt_0(uint i_10, KernelContext_0 thread* kernelContext_38)
{

#line 270
    return (as_type<float>((kernelContext_38->lights_0[kernelContext_38->params_0[int(5)] * 16U + i_10])));
}


#line 438
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_39)
{
    float x_5 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S265 = min(uint(x_5), 14U);
    uint _S266 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S267 = x_5 - float(_S265);
    float _S268 = y_0 - float(_S266);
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
    uint _S269 = k_2 * 16U * 16U;
    thread array<float, int(2)> c_13;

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

        uint _S270 = 1280U + (_S269 + ((z0_0 + k_2) * 16U + _S266) * 16U + _S265);

#line 454
        float _S271 = albedoAt_0(_S270, kernelContext_39);

#line 454
        float _S272 = albedoAt_0(_S270 + 1U, kernelContext_39);

#line 454
        float a_3 = mix(_S271, _S272, _S267);
        uint _S273 = _S270 + 16U;

#line 455
        float _S274 = albedoAt_0(_S273, kernelContext_39);

#line 455
        float _S275 = albedoAt_0(_S273 + 1U, kernelContext_39);
        c_13[k_2] = mix(a_3, mix(_S274, _S275, _S267), _S268);

#line 451
        k_2 = k_2 + 1U;

#line 451
    }

#line 458
    return mix(c_13[int(0)], c_13[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_3, KernelContext_0 thread* kernelContext_40)
{
    float x_6 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_3) * 15.0f;
    uint _S276 = min(uint(x_6), 14U);
    uint _S277 = min(uint(y_1), 14U);
    float fx_0 = x_6 - float(_S276);
    float fy_0 = y_1 - float(_S277);
    uint _S278 = 1024U + _S277 * 16U + _S276;

#line 470
    float _S279 = albedoAt_0(_S278, kernelContext_40);

#line 470
    float _S280 = albedoAt_0(_S278 + 1U, kernelContext_40);

#line 470
    float a_4 = mix(_S279, _S280, fx_0);
    uint _S281 = 1024U + (_S277 + 1U) * 16U + _S276;

#line 471
    float _S282 = albedoAt_0(_S281, kernelContext_40);

#line 471
    float _S283 = albedoAt_0(_S281 + 1U, kernelContext_40);
    return mix(a_4, mix(_S282, _S283, fx_0), fy_0);
}


#line 193
float3 cosineLocal_0(float u1_3, float u2_3)
{
    float r_4 = sqrt(u1_3);
    float phi_2 = 6.2831854820251465f * u2_3;
    return float3(r_4 * cos(phi_2), r_4 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_3)));
}


#line 179
float3 transformPoint_0(uint base_4, float3 p_10, KernelContext_0 thread* kernelContext_41)
{

#line 179
    InstXform_0 _S284 = loadInstXform_0(base_4, kernelContext_41);

#line 179
    thread InstXform_0 _S285 = _S284;

#line 179
    float3 _S286 = xformPoint_0(&_S285, p_10);

    return _S286;
}


#line 923
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_42)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_42->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_42->instances_0[inst_2];
    uint _S287 = inst_2 + 4U;

#line 928
    float3 _S288 = vertexPos_0(kernelContext_42->indices_0[tri_1] + vo_1, kernelContext_42);

#line 928
    float3 _S289 = transformPoint_0(_S287, _S288, kernelContext_42);

#line 928
    float3 _S290 = vertexPos_0(kernelContext_42->indices_0[tri_1 + 1U] + vo_1, kernelContext_42);

#line 928
    float3 _S291 = transformPoint_0(_S287, _S290, kernelContext_42);

#line 928
    float3 _S292 = vertexPos_0(kernelContext_42->indices_0[tri_1 + 2U] + vo_1, kernelContext_42);

#line 928
    float3 _S293 = transformPoint_0(_S287, _S292, kernelContext_42);


    float3 c_14 = cross(_S291 - _S289, _S293 - _S289);
    float l2_0 = dot(c_14, c_14);

#line 932
    float3 _S294;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 933
        _S294 = c_14 * float3(rsqrt(l2_0)) ;

#line 933
    }
    else
    {

#line 933
        _S294 = float3(0.0f, 1.0f, 0.0f);

#line 933
    }

#line 933
    return _S294;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_1, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_43)
{

#line 951
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 954
    uint hop_0 = 0U;

#line 954
    float walked_0 = 0.0f;
    for(;;)
    {

#line 955
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 955
            break;
        }
        float rem_0 = tMax_1 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 959
            return false;
        }

#line 960
        thread RayDesc_0 r_5;
        (&r_5)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_5)->Direction_0 = rd_0;
        (&r_5)->TMin_0 = 0.0f;
        (&r_5)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (r_5.Origin_0), (r_5.Direction_0), (r_5.TMin_0), (r_5.TMax_0) }, (kernelContext_43->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 967
            bool _S295 = ((&q_1)->next());

#line 967
            if(_S295)
            {
            }
            else
            {

#line 967
                break;
            }

#line 967
        }
        uint _S296 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 968
        if(_S296 != 1U)
        {

#line 969
            return false;
        }

#line 970
        float dt_0 = ((&q_1)->get_committed_distance());
        uint _S297 = ((&q_1)->get_committed_instance_id());

#line 971
        if(_S297 == targetInst_0)
        {
            uint prim_1 = ((&q_1)->get_committed_primitive_id());

#line 973
            float3 _S298 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_43);

            if((dot(rd_0, _S298)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S298;
                *exitPrim_0 = prim_1;
                float2 _S299 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 980
                *exitBary_0 = _S299;
                return true;
            }

#line 971
        }

#line 984
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 955
        hop_0 = hop_0 + 1U;

#line 955
        walked_0 = walked_1;

#line 955
    }

#line 986
    return false;
}


#line 186
float3 transformNormal_0(uint base_5, float3 n_4, KernelContext_0 thread* kernelContext_44)
{

#line 186
    InstXform_0 _S300 = loadInstXform_0(base_5, kernelContext_44);

#line 186
    thread InstXform_0 _S301 = _S300;

#line 186
    NormalXform_0 _S302 = makeNormalXform_0(&_S301);

#line 186
    thread NormalXform_0 _S303 = _S302;

#line 186
    float3 _S304 = xformNormal_0(&_S303, n_4);

    return _S304;
}


#line 991
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_45)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_45->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_45->instances_0[inst_3];
    uint i0_0 = kernelContext_45->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_45->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_45->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1001
    float3 _S305 = vertexNormal_0(i0_0, kernelContext_45);
    float3 _S306 = float3(b0_0)  * _S305;

#line 1002
    float3 _S307 = vertexNormal_0(i1_0, kernelContext_45);

#line 1002
    float3 _S308 = _S306 + float3(b1_1)  * _S307;

#line 1002
    float3 _S309 = vertexNormal_0(i2_0, kernelContext_45);

#line 1002
    float3 nsObj_0 = _S308 + float3(b2_1)  * _S309;

#line 1002
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1004
        float3 _S310 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_45);

        float3 ns_1 = normalize(_S310);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1007
            ns_0 = - ns_1;

#line 1007
        }
        else
        {

#line 1007
            ns_0 = ns_1;

#line 1007
        }

#line 1004
    }
    else
    {

#line 1004
        ns_0 = ngOut_0;

#line 1004
    }

#line 1010
    uint mi_1 = kernelContext_45->instances_0[inst_3 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_45->materials_0[mi_1 + 13U]);

#line 1011
    bool _S311;
    if(texNm_0 > 0U)
    {

#line 1012
        _S311 = bumpWeight_0 > 0.0099999997764825821f;

#line 1012
    }
    else
    {

#line 1012
        _S311 = false;

#line 1012
    }

#line 1012
    if(_S311)
    {
        uint _S312 = inst_3 + 4U;

#line 1014
        float3 _S313 = vertexPos_0(i0_0, kernelContext_45);

#line 1014
        float3 _S314 = transformPoint_0(_S312, _S313, kernelContext_45);

#line 1014
        float3 _S315 = vertexPos_0(i1_0, kernelContext_45);

#line 1014
        float3 _S316 = transformPoint_0(_S312, _S315, kernelContext_45);

#line 1014
        float3 _S317 = vertexPos_0(i2_0, kernelContext_45);

#line 1014
        float3 _S318 = transformPoint_0(_S312, _S317, kernelContext_45);


        float3 e1_0 = _S316 - _S314;
        float3 e2_0 = _S318 - _S314;
        uint _S319 = 2U * i0_0;

#line 1019
        float2 uv0_1 = float2(kernelContext_45->uvs_0[_S319], kernelContext_45->uvs_0[_S319 + 1U]);
        uint _S320 = 2U * i1_0;
        uint _S321 = 2U * i2_0;
        float2 _S322 = float2(kernelContext_45->uvs_0[_S320], kernelContext_45->uvs_0[_S320 + 1U]) - uv0_1;

#line 1022
        float2 _S323 = float2(kernelContext_45->uvs_0[_S321], kernelContext_45->uvs_0[_S321 + 1U]) - uv0_1;

#line 1022
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S322 + float2(b2_1)  * _S323;


        float _S324 = _S322.x;

#line 1025
        float _S325 = _S323.y;

#line 1025
        float _S326 = _S323.x;

#line 1025
        float _S327 = _S322.y;

#line 1025
        float det_0 = _S324 * _S325 - _S326 * _S327;

#line 1025
        float3 _S328 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S325)  - e2_0 * float3(_S327) ) / _S328;
        float3 dPdv_0 = (e2_0 * float3(_S324)  - e1_0 * float3(_S326) ) / _S328;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1029
            _S311 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1029
        }
        else
        {

#line 1029
            _S311 = false;

#line 1029
        }

#line 1029
        if(_S311)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1032
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1033
                bt_1 = - bt_0;

#line 1033
            }
            else
            {

#line 1033
                bt_1 = bt_0;

#line 1033
            }

#line 1033
            float3 _S329 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_45);

            float3 nt_0 = _S329 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_45->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1036
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1029
        }

#line 1012
    }

#line 1040
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1040
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1040
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_5, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_46)
{

#line 1060
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S330 = float3(1.0f) ;

#line 1063
    *rwThr_0 = _S330;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1064
    float3 _S331 = float3(1.0f) ;

    float3 sssAlpha_0 = _S331 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S332 = float3(9.9999997473787516e-05f) ;
    float3 _S333 = _S331 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S330 - sssAlpha_0), _S332)), float3(0.18000000715255737f) , _S330), _S332);


    float _S334 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S335 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S336 = - ngIn_0;

#line 1077
    thread float3 tIn_0;

#line 1077
    thread float3 bIn_0;
    basis_0(_S336, &tIn_0, &bIn_0);
    float _S337 = Rng_next_0(rng_5);

#line 1079
    float _S338 = Rng_next_0(rng_5);

#line 1079
    float3 dLoc_0 = cosineLocal_0(_S337, _S338);

#line 1079
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S336);

#line 1079
    uint step_2 = 0U;

#line 1079
    float3 pos_0 = _S335;


    for(;;)
    {

#line 1082
        if(step_2 < 48U)
        {
        }
        else
        {

#line 1082
            break;
        }
        float3 _S339 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S339.x + _S339.y + _S339.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1087
            return false;
        }

#line 1088
        float3 cpdf_0 = _S339 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_5);
        float _S340 = cpdf_0.x;

#line 1090
        uint ch_0;

#line 1090
        if(uc_0 < _S340)
        {

#line 1090
            ch_0 = 0U;

#line 1090
        }
        else
        {

#line 1090
            if(uc_0 < (_S340 + cpdf_0.y))
            {

#line 1090
                ch_0 = 1U;

#line 1090
            }
            else
            {

#line 1090
                ch_0 = 2U;

#line 1090
            }

#line 1090
        }

        float _S341 = Rng_next_0(rng_5);

#line 1092
        float tStep_0 = - log(max(1.0f - _S341, 9.99999997475242708e-07f)) / _S333[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1097
        bool _S342 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_46);
        if(_S342)
        {
            float3 tr_4 = exp(- _S333 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_4);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1103
                return false;
            }

#line 1104
            *rwThr_0 = *rwThr_0 * (tr_4 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1106
            float3 _S343 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S334, kernelContext_46);
            *nExitShade_0 = _S343;
            return true;
        }

#line 1108
        float3 _S344 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S344;
        float3 tr_5 = exp(- _S333 * _S344);
        float pdfScat_0 = dot(cpdf_0, _S333 * tr_5);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1115
            return false;
        }

#line 1116
        *rwThr_0 = *rwThr_0 * (_S333 * sssAlpha_0 * tr_5 / float3(pdfScat_0) );


        float _S345 = Rng_next_0(rng_5);

#line 1119
        float cosT_0 = 1.0f - 2.0f * _S345;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S346 = Rng_next_0(rng_5);

#line 1121
        float phi_3 = 6.2831854820251465f * _S346;
        float3 _S347 = float3(sinT_0 * cos(phi_3), sinT_0 * sin(phi_3), cosT_0);


        if(step_2 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S348 = Rng_next_0(rng_5);

#line 1128
            if(_S348 > pr_0)
            {

#line 1129
                return false;
            }

#line 1130
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1125
        }

#line 1082
        uint _S349 = step_2 + 1U;

#line 1082
        rd_1 = _S347;

#line 1082
        step_2 = _S349;

#line 1082
        pos_0 = pos_1;

#line 1082
    }

#line 1133
    return false;
}


#line 61
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 122
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_47)
{
    uint w_6 = kernelContext_47->params_0[int(0)];
    uint _S350 = pixel_3 / w_6;

#line 125
    uint _S351 = _S350 * 32U / kernelContext_47->params_0[int(1)];

#line 125
    uint _S352 = _S351 * 32U;

#line 125
    uint _S353 = pixel_3 % w_6;

#line 125
    uint _S354 = _S353 * 32U / w_6;

#line 125
    uint tile_0 = _S352 + _S354;
    return ((kernelContext_47->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 207
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_13 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_13 * d_13);
}


#line 200
float G1_0(float cosT_1, float alpha_1)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 214
float3 schlick_0(float3 f0_0, float c_15)
{
    float m_0 = 1.0f - saturate(c_15);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 412
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_48)
{
    float x_7 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S355 = min(uint(x_7), 30U);
    uint _S356 = min(uint(y_2), 30U);
    float fx_1 = x_7 - float(_S355);
    float fy_1 = y_2 - float(_S356);
    uint _S357 = _S356 * 32U + _S355;

#line 420
    float _S358 = albedoAt_0(_S357, kernelContext_48);

#line 420
    float _S359 = albedoAt_0(_S357 + 1U, kernelContext_48);

#line 420
    float a_6 = mix(_S358, _S359, fx_1);
    uint _S360 = (_S356 + 1U) * 32U + _S355;

#line 421
    float _S361 = albedoAt_0(_S360, kernelContext_48);

#line 421
    float _S362 = albedoAt_0(_S360 + 1U, kernelContext_48);
    return mix(a_6, mix(_S361, _S362, fx_1), fy_1);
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
float3 multiscatterFactor_0(const Surface_0 thread* s_6, float cosO_3, KernelContext_0 thread* kernelContext_49)
{
    if(kernelContext_49->params_0[int(29)] == 0U)
    {

#line 432
        return float3(1.0f) ;
    }

#line 432
    float3 _S363 = s_6->albedo_1;

#line 432
    float _S364 = ggxAlbedo_0(cosO_3, s_6->alpha_3, kernelContext_49);
    return float3(1.0f)  + _S363 * float3((1.0f / max(_S364, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_7, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_50)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S365 = max(dot(woL_0, hh_0), 0.0f);

    float _S366 = hh_0.z;

#line 492
    float _S367 = woL_0.z;

#line 492
    float _S368 = wiL_0.z;

#line 492
    float _S369 = 4.0f * _S367;

#line 492
    float core_0 = D_0(_S366, s_7->alpha_3) * G1_0(_S367, s_7->alpha_3) * G1_0(_S368, s_7->alpha_3) / _S369;

#line 492
    float _S370 = s_7->transmission_1;

    thread Lobes_0 l_1;

#line 494
    float _S371 = s_7->metallic_0;

#line 494
    float3 _S372 = s_7->albedo_1;
    float3 _S373 = float3(s_7->metallic_0)  * schlick_0(s_7->albedo_1, _S365);

#line 495
    float3 _S374 = multiscatterFactor_0(s_7, _S367, kernelContext_50);
    float _S375 = 1.0f - _S371;

#line 496
    float _S376 = 1.0f - _S370;

#line 495
    (&l_1)->specular_1 = _S373 * _S374 * float3(core_0)  + float3((_S375 * (_S370 * fresnelDielectric_0(_S365, s_7->eta_1) * s_7->tComp_0 + _S376 * fresnelDielectric_0(_S365, s_7->ior_1)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S375 * _S376 * (1.0f - s_7->fSel_0)))  * _S372 * float3((_S368 / 3.1415927410125732f)) ;

#line 497
    float _S377 = s_7->sheenP_0;

    if((s_7->sheenP_0) > 0.0f)
    {

#line 499
        float3 _S378 = float3((1.0f - _S377)) ;

        (&l_1)->specular_1 = _S378 * (&l_1)->specular_1 + s_7->sheenColor_0 * float3(sheenCore_0(_S367, _S368, _S366, s_7->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S378;

#line 499
    }

#line 499
    float _S379 = s_7->coat_0;

#line 504
    if((s_7->coat_0) > 0.0f)
    {

#line 504
        float3 _S380 = float3((1.0f - s_7->coatP_0)) ;

#line 510
        (&l_1)->specular_1 = _S380 * (&l_1)->specular_1 + float3((_S379 * fresnelDielectric_0(_S365, 1.5f) * (D_0(_S366, s_7->coatAlpha_0) * G1_0(_S367, s_7->coatAlpha_0) * G1_0(_S368, s_7->coatAlpha_0) / _S369))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S380;

#line 504
    }

#line 513
    return l_1;
}


#line 298
void addSlot_0(uint pixel_4, uint slot_1, float3 u_3, float3 s_8, float3 wi_3, float lit_0, float r_6, KernelContext_0 thread* kernelContext_51)
{

#line 298
    bool _S381;

    if(any(isnan(u_3)))
    {

#line 300
        _S381 = true;

#line 300
    }
    else
    {

#line 300
        _S381 = any(isinf(u_3));

#line 300
    }

#line 300
    if(_S381)
    {

#line 300
        _S381 = true;

#line 300
    }
    else
    {

#line 300
        _S381 = any(isnan(s_8));

#line 300
    }

#line 300
    if(_S381)
    {

#line 300
        _S381 = true;

#line 300
    }
    else
    {

#line 300
        _S381 = any(isinf(s_8));

#line 300
    }

#line 300
    if(_S381)
    {

#line 301
        return;
    }

#line 302
    uint o_8 = 65U * pixel_4 + 17U + 12U * slot_1;
    float w_7 = lum_0(u_3);
    float wd_0 = w_7 + lum_0(s_8);
    float device* _S382 = kernelContext_51->lighting_0+o_8;

#line 305
    *_S382 = *_S382 + u_3.x;
    float device* _S383 = kernelContext_51->lighting_0+(o_8 + 1U);

#line 306
    *_S383 = *_S383 + u_3.y;
    float device* _S384 = kernelContext_51->lighting_0+(o_8 + 2U);

#line 307
    *_S384 = *_S384 + u_3.z;
    float device* _S385 = kernelContext_51->lighting_0+(o_8 + 3U);

#line 308
    *_S385 = *_S385 + w_7;
    float device* _S386 = kernelContext_51->lighting_0+(o_8 + 4U);

#line 309
    *_S386 = *_S386 + w_7 * r_6;
    float device* _S387 = kernelContext_51->lighting_0+(o_8 + 5U);

#line 310
    *_S387 = *_S387 + s_8.x;
    float device* _S388 = kernelContext_51->lighting_0+(o_8 + 6U);

#line 311
    *_S388 = *_S388 + s_8.y;
    float device* _S389 = kernelContext_51->lighting_0+(o_8 + 7U);

#line 312
    *_S389 = *_S389 + s_8.z;
    float device* _S390 = kernelContext_51->lighting_0+(o_8 + 8U);

#line 313
    *_S390 = *_S390 + wd_0 * wi_3.x;
    float device* _S391 = kernelContext_51->lighting_0+(o_8 + 9U);

#line 314
    *_S391 = *_S391 + wd_0 * wi_3.y;
    float device* _S392 = kernelContext_51->lighting_0+(o_8 + 10U);

#line 315
    *_S392 = *_S392 + wd_0 * wi_3.z;
    float device* _S393 = kernelContext_51->lighting_0+(o_8 + 11U);

#line 316
    *_S393 = *_S393 + wd_0 * lit_0;
    return;
}


#line 1149
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1149
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1418
void restirGbuffer_0(uint pixel_5, float3 p_11, float3 n_5, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_52)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_52->params_0[int(6)] & 1U);
    *(kernelContext_52->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_52->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_52->restir_0+(co_1 + 8U)) = p_11.x;
    *(kernelContext_52->restir_0+(co_1 + 9U)) = p_11.y;
    *(kernelContext_52->restir_0+(co_1 + 10U)) = p_11.z;
    *(kernelContext_52->restir_0+(co_1 + 11U)) = n_5.x;
    *(kernelContext_52->restir_0+(co_1 + 12U)) = n_5.y;
    *(kernelContext_52->restir_0+(co_1 + 13U)) = n_5.z;
    *(kernelContext_52->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_52->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1172
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_6, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S394 = Rng_next_0(rng_6);

#line 1180
    float angle_0 = _S394 * 6.2831854820251465f;
    float _S395 = Rng_next_0(rng_6);

#line 1181
    float rad_0 = sqrt(_S395) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1183
    bool _S396;
    if((*dx_0) != int(0))
    {

#line 1184
        _S396 = true;

#line 1184
    }
    else
    {

#line 1184
        _S396 = (*dy_0) != int(0);

#line 1184
    }

#line 1184
    return _S396;
}


#line 1152
bool restirCompatible_0(uint ro_1, float3 p_12, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_53)
{
    if((as_type<uint>((*(kernelContext_53->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1155
        return false;
    }
    if((dot(float3(*(kernelContext_53->restir_0+(ro_1 + 11U)), *(kernelContext_53->restir_0+(ro_1 + 12U)), *(kernelContext_53->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1158
        return false;
    }

#line 1159
    if((abs(*(kernelContext_53->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1160
        return false;
    }

#line 1161
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_53->restir_0+(ro_1 + 15U));

#line 1163
        bool _S397;

        if((as_type<uint>((*(kernelContext_53->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1165
            _S397 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1165
        }
        else
        {

#line 1165
            _S397 = false;

#line 1165
        }

#line 1164
        return _S397;
    }


    return (length(float3(*(kernelContext_53->restir_0+(ro_1 + 8U)), *(kernelContext_53->restir_0+(ro_1 + 9U)), *(kernelContext_53->restir_0+(ro_1 + 10U))) - p_12)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 516
float3 evalReflective_0(const Surface_0 thread* s_9, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_54)
{

#line 516
    Lobes_0 _S398 = evalLobes_0(s_9, woL_1, wiL_1, kernelContext_54);


    return _S398.specular_1 + _S398.diffuse_0;
}


#line 1437
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_13, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_7, KernelContext_0 thread* kernelContext_55)
{
    uint w_8 = kernelContext_55->params_0[int(0)];
    uint _S399 = kernelContext_55->params_0[int(6)] & 1U;
    float _S400 = float(max(kernelContext_55->params_0[int(38)], 1U));



    float3 _S401 = float3(0.0f) ;

#line 1445
    bool hasHistory_0;



    if(kernelContext_55->params_0[int(6)] > 0U)
    {

#line 1449
        hasHistory_0 = true;

#line 1449
    }
    else
    {

#line 1449
        hasHistory_0 = kernelContext_55->params_0[int(99)] != 0U;

#line 1449
    }

#line 1449
    uint k_3;

#line 1449
    float pSel_0;

#line 1449
    float mTotal_0;

#line 1449
    float wsum_0;

#line 1449
    float3 cSel_0;

#line 1449
    float3 xSel_0;

#line 1449
    float3 nSel_0;

#line 1449
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1450
        bool crossFrame_0;

        if(kernelContext_55->params_0[int(6)] == 0U)
        {

#line 1452
            crossFrame_0 = kernelContext_55->params_0[int(99)] != 0U;

#line 1452
        }
        else
        {

#line 1452
            crossFrame_0 = false;

#line 1452
        }
        uint _S402 = pixel_6 % w_8;

#line 1453
        int nx_2 = int(_S402);
        uint _S403 = pixel_6 / w_8;

#line 1454
        int ny_0 = int(_S403);

#line 1454
        uint _S404;

        if(crossFrame_0)
        {

#line 1456
            _S404 = 0U;

#line 1456
        }
        else
        {

#line 1456
            _S404 = kernelContext_55->params_0[int(85)];

#line 1456
        }
        int _S405 = int(kernelContext_55->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_55->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_55->params_0[int(43)] * 1759714724U)));

#line 1460
        pSel_0 = 0.0f;

#line 1460
        cSel_0 = _S401;

#line 1460
        xSel_0 = _S401;

#line 1460
        nSel_0 = _S401;

#line 1460
        lSel_0 = _S401;

#line 1460
        k_3 = 0U;

#line 1460
        mTotal_0 = 0.0f;

#line 1460
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1461
            if(k_3 < (1U + _S404))
            {
            }
            else
            {

#line 1461
                break;
            }

#line 1461
            bool _S406;

#line 1461
            bool _S407;

#line 1461
            int ny_1;

#line 1461
            int nx_3;



            if(k_3 > 0U)
            {
                thread int dx_1;

#line 1467
                thread int dy_1;
                bool _S408 = sampleDiskOffset_0(_S405, &nrng_0, &dx_1, &dy_1);

#line 1468
                if(!_S408)
                {

#line 1469
                    k_3 = k_3 + 1U;

#line 1461
                    continue;
                }

#line 1470
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1472
                    hasHistory_0 = true;

#line 1472
                }
                else
                {

#line 1472
                    hasHistory_0 = ny_2 < int(0);

#line 1472
                }

#line 1472
                if(hasHistory_0)
                {

#line 1472
                    _S406 = true;

#line 1472
                }
                else
                {

#line 1472
                    _S406 = nx_4 >= int(w_8);

#line 1472
                }

#line 1472
                if(_S406)
                {

#line 1472
                    _S407 = true;

#line 1472
                }
                else
                {

#line 1472
                    _S407 = ny_2 >= int(kernelContext_55->params_0[int(1)]);

#line 1472
                }

#line 1472
                if(_S407)
                {

#line 1473
                    k_3 = k_3 + 1U;

#line 1461
                    continue;
                }

#line 1461
                ny_1 = ny_2;

#line 1461
                nx_3 = nx_4;



            }
            else
            {

#line 1465
                ny_1 = ny_0;

#line 1465
                nx_3 = nx_2;

#line 1465
            }

#line 1475
            uint ro_2 = restirBase_0(uint(ny_1) * w_8 + uint(nx_3), _S399 ^ 1U);

#line 1475
            float _S409 = surf_0->alpha_3;
            if(crossFrame_0)
            {

#line 1476
                hasHistory_0 = k_3 == 0U;

#line 1476
            }
            else
            {

#line 1476
                hasHistory_0 = false;

#line 1476
            }

#line 1476
            bool _S410 = restirCompatible_0(ro_2, p_13, n_7, pHitT_2, _S409, objMat_2, hasHistory_0, kernelContext_55);

#line 1476
            if(!_S410)
            {

#line 1477
                k_3 = k_3 + 1U;

#line 1461
                continue;
            }

#line 1478
            float _S411 = min(*(kernelContext_55->restir_0+(ro_2 + 26U)), _S400);
            if(_S411 <= 0.0f)
            {

#line 1480
                k_3 = k_3 + 1U;

#line 1461
                continue;
            }

#line 1481
            float mTotal_1 = mTotal_0 + _S411;
            if((as_type<uint>((*(kernelContext_55->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1482
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1461
                continue;
            }

#line 1484
            float3 pq_0 = float3(*(kernelContext_55->restir_0+(ro_2 + 8U)), *(kernelContext_55->restir_0+(ro_2 + 9U)), *(kernelContext_55->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_55->restir_0+(ro_2 + 16U)), *(kernelContext_55->restir_0+(ro_2 + 17U)), *(kernelContext_55->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_55->restir_0+(ro_2 + 19U)), *(kernelContext_55->restir_0+(ro_2 + 20U)), *(kernelContext_55->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_55->restir_0+(ro_2 + 22U)), *(kernelContext_55->restir_0+(ro_2 + 23U)), *(kernelContext_55->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_13;
            float dR_0 = length(toX_0);
            float3 wi_4 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_7, wi_4);
            float cosR_0 = abs(dot(n2_1, wi_4));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1495
                _S406 = true;

#line 1495
            }
            else
            {

#line 1495
                _S406 = dR_0 < 0.0010000000474974513f;

#line 1495
            }

#line 1495
            if(_S406)
            {

#line 1495
                _S407 = true;

#line 1495
            }
            else
            {

#line 1495
                _S407 = dQ_0 < 0.0010000000474974513f;

#line 1495
            }

#line 1495
            bool _S412;

#line 1495
            if(_S407)
            {

#line 1495
                _S412 = true;

#line 1495
            }
            else
            {

#line 1495
                _S412 = cosR_0 < 0.05000000074505806f;

#line 1495
            }

#line 1495
            bool _S413;

#line 1495
            if(_S412)
            {

#line 1495
                _S413 = true;

#line 1495
            }
            else
            {

#line 1495
                _S413 = cosQ_0 < 0.05000000074505806f;

#line 1495
            }

#line 1495
            if(_S413)
            {

#line 1495
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1461
                continue;
            }

#line 1497
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1497
            bool _S414;
            if(jac_0 > 5.0f)
            {

#line 1498
                _S414 = true;

#line 1498
            }
            else
            {

#line 1498
                _S414 = jac_0 < 0.20000000298023224f;

#line 1498
            }

#line 1498
            if(_S414)
            {

#line 1498
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1461
                continue;
            }

#line 1461
            float3 _S415 = evalReflective_0(surf_0, woL_2, float3(dot(wi_4, T_0), dot(wi_4, B_0), cosT_2), kernelContext_55);

#line 1500
            float3 c_16 = _S415 * l2_1;
            float phat_0 = lum_0(c_16);

#line 1501
            bool _S416;
            if(phat_0 <= 0.0f)
            {

#line 1502
                _S416 = true;

#line 1502
            }
            else
            {

#line 1502
                _S416 = !isfinite(phat_0);

#line 1502
            }

#line 1502
            bool _S417;

#line 1502
            if(_S416)
            {

#line 1502
                _S417 = true;

#line 1502
            }
            else
            {

#line 1502
                bool _S418 = occluded_0(p_13, wi_4, dR_0 * 0.99900001287460327f, kernelContext_55);

#line 1502
                _S417 = _S418;

#line 1502
            }

#line 1502
            if(_S417)
            {

#line 1502
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1461
                continue;
            }

#line 1504
            float wgt_0 = phat_0 * *(kernelContext_55->restir_0+(ro_2 + 25U)) * _S411 * jac_0;

#line 1504
            bool _S419;
            if(!isfinite(wgt_0))
            {

#line 1505
                _S419 = true;

#line 1505
            }
            else
            {

#line 1505
                _S419 = wgt_0 <= 0.0f;

#line 1505
            }

#line 1505
            if(_S419)
            {

#line 1505
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1461
                continue;
            }

#line 1507
            float wsum_1 = wsum_0 + wgt_0;
            float _S420 = Rng_next_0(rng_7);

#line 1508
            float pSel_1;

#line 1508
            float3 cSel_1;

#line 1508
            float3 xSel_1;

#line 1508
            float3 nSel_1;

#line 1508
            float3 lSel_1;

#line 1508
            if((_S420 * wsum_1) < wgt_0)
            {

#line 1508
                pSel_1 = phat_0;

#line 1508
                cSel_1 = c_16;

#line 1508
                xSel_1 = x2_0;

#line 1508
                nSel_1 = n2_1;

#line 1508
                lSel_1 = l2_1;

#line 1508
            }
            else
            {

#line 1508
                pSel_1 = pSel_0;

#line 1508
                cSel_1 = cSel_0;

#line 1508
                xSel_1 = xSel_0;

#line 1508
                nSel_1 = nSel_0;

#line 1508
                lSel_1 = lSel_0;

#line 1508
            }

#line 1508
            pSel_0 = pSel_1;

#line 1508
            cSel_0 = cSel_1;

#line 1508
            xSel_0 = xSel_1;

#line 1508
            nSel_0 = nSel_1;

#line 1508
            lSel_0 = lSel_1;

#line 1508
            mTotal_0 = mTotal_1;

#line 1508
            wsum_0 = wsum_1;

#line 1461
            k_3 = k_3 + 1U;

#line 1461
        }

#line 1450
    }
    else
    {

#line 1450
        pSel_0 = 0.0f;

#line 1450
        cSel_0 = _S401;

#line 1450
        xSel_0 = _S401;

#line 1450
        nSel_0 = _S401;

#line 1450
        lSel_0 = _S401;

#line 1450
        wsum_0 = 0.0f;

#line 1450
        mTotal_0 = 0.0f;

#line 1450
    }

#line 1518
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_55->restir_0+so_0) = wsum_0;
    *(kernelContext_55->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_55->restir_0+(so_0 + 2U)) = pSel_0;

#line 1521
    k_3 = 0U;
    for(;;)
    {

#line 1522
        if(k_3 < 3U)
        {
        }
        else
        {

#line 1522
            break;
        }
        *(kernelContext_55->restir_0+(so_0 + 3U + k_3)) = cSel_0[k_3];
        *(kernelContext_55->restir_0+(so_0 + 6U + k_3)) = xSel_0[k_3];
        *(kernelContext_55->restir_0+(so_0 + 9U + k_3)) = nSel_0[k_3];
        *(kernelContext_55->restir_0+(so_0 + 12U + k_3)) = lSel_0[k_3];

#line 1522
        k_3 = k_3 + 1U;

#line 1522
    }

#line 1529
    *(kernelContext_55->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 1190
bool restirLight_0(uint e_1, uint recv_0, float3 x_8, float3 p_14, float3 n_8, float3 thread* wi_5, float thread* dist_3, float thread* cosi_1, float3 thread* g_7, float thread* plsa_0, KernelContext_0 thread* kernelContext_56)
{
    uint o_9 = e_1 * 16U;
    float3 a_7 = float3(kernelContext_56->emitters_0[o_9], kernelContext_56->emitters_0[o_9 + 1U], kernelContext_56->emitters_0[o_9 + 2U]);
    float3 b_4 = float3(kernelContext_56->emitters_0[o_9 + 3U], kernelContext_56->emitters_0[o_9 + 4U], kernelContext_56->emitters_0[o_9 + 5U]);
    float3 c_17 = float3(kernelContext_56->emitters_0[o_9 + 6U], kernelContext_56->emitters_0[o_9 + 7U], kernelContext_56->emitters_0[o_9 + 8U]);
    float3 toL_2 = x_8 - p_14;
    float d2_2 = dot(toL_2, toL_2);
    float _S421 = sqrt(d2_2);

#line 1198
    *dist_3 = _S421;
    float3 _S422 = toL_2 / float3(max(_S421, 9.99999997475242708e-07f)) ;

#line 1199
    *wi_5 = _S422;
    float cosl_1 = abs(dot(normalize(cross(b_4 - a_7, c_17 - a_7)), _S422));
    *cosi_1 = dot(n_8, _S422);
    *g_7 = float3(kernelContext_56->emitters_0[o_9 + 9U], kernelContext_56->emitters_0[o_9 + 10U], kernelContext_56->emitters_0[o_9 + 11U]) * float3((cosl_1 / max(d2_2, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_56->emitters_0[o_9 + 13U] * d2_2 / (max(kernelContext_56->emitters_0[o_9 + 12U], 1.00000000317107685e-30f) * max(cosl_1, 9.9999997473787516e-06f));

#line 1205
    bool _S423;

    if((*cosi_1) > 0.0f)
    {

#line 1207
        _S423 = cosl_1 > 9.9999997473787516e-06f;

#line 1207
    }
    else
    {

#line 1207
        _S423 = false;

#line 1207
    }

#line 1207
    if(_S423)
    {

#line 1207
        _S423 = d2_2 > 9.999999960041972e-13f;

#line 1207
    }
    else
    {

#line 1207
        _S423 = false;

#line 1207
    }

#line 1207
    if(_S423)
    {

#line 1207
        _S423 = ((as_type<uint>((kernelContext_56->emitters_0[o_9 + 14U]))) & recv_0) != 0U;

#line 1207
    }
    else
    {

#line 1207
        _S423 = false;

#line 1207
    }

#line 1207
    return _S423;
}


#line 578
float reflectivePdf_0(const Surface_0 thread* s_10, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S424 = woL_3.z;

#line 582
    float _S425 = hh_1.z;

#line 582
    float _S426 = 4.0f * _S424;

    float _S427 = 1.0f - s_10->metallic_0;

#line 584
    float _S428 = 1.0f - s_10->transmission_1;
    float _S429 = wiL_2.z;
    float q_2 = (s_10->metallic_0 + _S427 * (s_10->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_10->eta_1) + _S428 * s_10->fSel_0)) * (G1_0(_S424, s_10->alpha_3) * D_0(_S425, s_10->alpha_3) / _S426) + _S427 * _S428 * (1.0f - s_10->fSel_0) * _S429 / 3.1415927410125732f;

#line 586
    float _S430 = s_10->sheenP_0;

#line 586
    float q_3;
    if((s_10->sheenP_0) > 0.0f)
    {

#line 587
        q_3 = (1.0f - _S430) * q_2 + _S430 * _S429 / 3.1415927410125732f;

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
        q_3 = (1.0f - s_10->coatP_0) * q_3 + s_10->coatP_0 * (G1_0(_S424, s_10->coatAlpha_0) * D_0(_S425, s_10->coatAlpha_0) / _S426);

#line 589
    }

#line 594
    return q_3;
}


#line 1211
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 1211
    float _S431 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S432 = plsa_1 * plsa_1;

#line 1214
    return _S432 / max(_S432 + _S431 * _S431, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_2;
    float3 x_9;
    float W_0;
    bool occ_0;
};


#line 1231
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_15, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_8, KernelContext_0 thread* kernelContext_57)
{

#line 1231
    uint selE_0;

#line 1231
    float q_4;

#line 1231
    float phat_1;

#line 1231
    float selPhat_0;

#line 1231
    float3 selX_0;

#line 1231
    bool hasHistory_1;

    uint w_9 = kernelContext_57->params_0[int(0)];
    uint cur_0 = kernelContext_57->params_0[int(6)] & 1U;
    uint _S433 = kernelContext_57->params_0[int(23)];
    float _S434 = float(max(kernelContext_57->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_57->params_0[int(37)], 1U));



    float3 _S435 = float3(0.0f) ;

#line 1241
    uint selE_1 = 0U;

#line 1241
    float selPhat_1 = 0.0f;

#line 1241
    float3 selX_1 = _S435;

#line 1241
    uint k_4 = 0U;

#line 1241
    float mTotal_2 = 0.0f;

#line 1241
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1243
        if(k_4 < (max(kernelContext_57->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1243
            break;
        }
        float ue_1 = Rng_next_0(rng_8);
        float ua_1 = Rng_next_0(rng_8);
        float ub_1 = Rng_next_0(rng_8);
        uint lo_0 = sampleAlias_0(kernelContext_57->emitCdf_0, 0U, _S433, ue_1);
        uint o_10 = lo_0 * 16U;



        float su_1 = sqrt(ua_1);
        float3 x_10 = float3(kernelContext_57->emitters_0[o_10], kernelContext_57->emitters_0[o_10 + 1U], kernelContext_57->emitters_0[o_10 + 2U]) * float3((1.0f - su_1))  + float3(kernelContext_57->emitters_0[o_10 + 3U], kernelContext_57->emitters_0[o_10 + 4U], kernelContext_57->emitters_0[o_10 + 5U]) * float3((su_1 * (1.0f - ub_1)))  + float3(kernelContext_57->emitters_0[o_10 + 6U], kernelContext_57->emitters_0[o_10 + 7U], kernelContext_57->emitters_0[o_10 + 8U]) * float3((su_1 * ub_1)) ;
        float area_0 = kernelContext_57->emitters_0[o_10 + 12U];
        if(area_0 > 0.0f)
        {

#line 1256
            q_4 = kernelContext_57->emitters_0[o_10 + 13U] / area_0;

#line 1256
        }
        else
        {

#line 1256
            q_4 = 0.0f;

#line 1256
        }
        thread float3 wi_6;

#line 1257
        thread float3 g_8;
        thread float dist_4;

#line 1258
        thread float cosi_2;

#line 1258
        thread float plsa_2;

        if(q_4 > 0.0f)
        {

#line 1260
            bool _S436 = restirLight_0(lo_0, recv_1, x_10, p_15, n_9, &wi_6, &dist_4, &cosi_2, &g_8, &plsa_2, kernelContext_57);

#line 1260
            hasHistory_1 = _S436;

#line 1260
        }
        else
        {

#line 1260
            hasHistory_1 = false;

#line 1260
        }

#line 1260
        if(hasHistory_1)
        {
            float3 wiL_4 = float3(dot(wi_6, T_1), dot(wi_6, B_1), cosi_2);

#line 1262
            float3 _S437 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_57);
            float _S438 = lum_0(_S437 * g_8);

#line 1263
            float _S439 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 1263
            phat_1 = _S438 * _S439;

#line 1260
        }
        else
        {

#line 1260
            phat_1 = 0.0f;

#line 1260
        }

#line 1265
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S440 = Rng_next_0(rng_8);

#line 1270
            if((_S440 * wsum_3) < wgt_1)
            {

#line 1270
                selE_0 = lo_0 + 1U;

#line 1270
                selPhat_0 = phat_1;

#line 1270
                selX_0 = x_10;

#line 1270
            }
            else
            {

#line 1270
                selE_0 = selE_1;

#line 1270
                selPhat_0 = selPhat_1;

#line 1270
                selX_0 = selX_1;

#line 1270
            }

#line 1270
            selE_1 = selE_0;

#line 1270
            selPhat_1 = selPhat_0;

#line 1270
            selX_1 = selX_0;

#line 1270
            wsum_2 = wsum_3;

#line 1267
        }

#line 1243
        k_4 = k_4 + 1U;

#line 1243
        mTotal_2 = mTotal_3;

#line 1243
    }

#line 1279
    if(kernelContext_57->params_0[int(6)] > 0U)
    {

#line 1279
        hasHistory_1 = true;

#line 1279
    }
    else
    {

#line 1279
        hasHistory_1 = kernelContext_57->params_0[int(99)] != 0U;

#line 1279
    }

#line 1279
    uint k_5;

#line 1279
    bool crossFrame_1;

#line 1279
    bool _S441;

#line 1279
    bool _S442;

#line 1279
    bool _S443;

#line 1279
    int ny_3;

#line 1279
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_57->params_0[int(6)] == 0U)
        {

#line 1282
            crossFrame_1 = kernelContext_57->params_0[int(99)] != 0U;

#line 1282
        }
        else
        {

#line 1282
            crossFrame_1 = false;

#line 1282
        }
        uint _S444 = pixel_7 % w_9;

#line 1283
        int nx_6 = int(_S444);
        uint _S445 = pixel_7 / w_9;

#line 1284
        int ny_4 = int(_S445);



        if(crossFrame_1)
        {

#line 1288
            k_4 = 0U;

#line 1288
        }
        else
        {

#line 1288
            k_4 = kernelContext_57->params_0[int(85)];

#line 1288
        }
        int _S446 = int(kernelContext_57->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_57->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_57->params_0[int(43)] * 1759714724U)));

#line 1293
        k_5 = 0U;
        for(;;)
        {

#line 1294
            if(k_5 < (1U + k_4))
            {
            }
            else
            {

#line 1294
                break;
            }


            if(k_5 > 0U)
            {
                thread int dx_2;

#line 1300
                thread int dy_2;
                bool _S447 = sampleDiskOffset_0(_S446, &nrng_1, &dx_2, &dy_2);

#line 1301
                if(!_S447)
                {

#line 1302
                    k_5 = k_5 + 1U;

#line 1294
                    continue;
                }

#line 1303
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1305
                    _S441 = true;

#line 1305
                }
                else
                {

#line 1305
                    _S441 = ny_5 < int(0);

#line 1305
                }

#line 1305
                if(_S441)
                {

#line 1305
                    _S442 = true;

#line 1305
                }
                else
                {

#line 1305
                    _S442 = nx_7 >= int(w_9);

#line 1305
                }

#line 1305
                if(_S442)
                {

#line 1305
                    _S443 = true;

#line 1305
                }
                else
                {

#line 1305
                    _S443 = ny_5 >= int(kernelContext_57->params_0[int(1)]);

#line 1305
                }

#line 1305
                if(_S443)
                {

#line 1306
                    k_5 = k_5 + 1U;

#line 1294
                    continue;
                }

#line 1294
                ny_3 = ny_5;

#line 1294
                nx_5 = nx_7;



            }
            else
            {

#line 1298
                ny_3 = ny_4;

#line 1298
                nx_5 = nx_6;

#line 1298
            }

#line 1308
            uint ro_3 = restirBase_0(uint(ny_3) * w_9 + uint(nx_5), cur_0 ^ 1U);

#line 1308
            float _S448 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1309
                _S441 = k_5 == 0U;

#line 1309
            }
            else
            {

#line 1309
                _S441 = false;

#line 1309
            }

#line 1309
            bool _S449 = restirCompatible_0(ro_3, p_15, n_9, pHitT_3, _S448, objMat_3, _S441, kernelContext_57);

#line 1309
            if(!_S449)
            {

#line 1310
                k_5 = k_5 + 1U;

#line 1294
                continue;
            }

#line 1311
            float _S450 = min(*(kernelContext_57->restir_0+(ro_3 + 5U)), _S434);
            if(_S450 <= 0.0f)
            {

#line 1313
                k_5 = k_5 + 1U;

#line 1294
                continue;
            }

#line 1314
            uint ei_0 = (as_type<uint>((*(kernelContext_57->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S450;
            if(ei_0 == 0U)
            {

#line 1316
                mTotal_2 = mTotal_4;
                k_5 = k_5 + 1U;

#line 1294
                continue;
            }

#line 1318
            float3 xc_0 = float3(*(kernelContext_57->restir_0+(ro_3 + 1U)), *(kernelContext_57->restir_0+(ro_3 + 2U)), *(kernelContext_57->restir_0+(ro_3 + 3U)));
            thread float3 wi_7;

#line 1319
            thread float3 g_9;
            thread float dist_5;

#line 1320
            thread float cosi_3;

#line 1320
            thread float plsa_3;

#line 1320
            bool _S451 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_15, n_9, &wi_7, &dist_5, &cosi_3, &g_9, &plsa_3, kernelContext_57);

            if(_S451)
            {
                float3 wiL_5 = float3(dot(wi_7, T_1), dot(wi_7, B_1), cosi_3);

#line 1324
                float3 _S452 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_57);
                float _S453 = lum_0(_S452 * g_9);

#line 1325
                float _S454 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 1325
                q_4 = _S453 * _S454;

#line 1322
            }
            else
            {

#line 1322
                q_4 = 0.0f;

#line 1322
            }

#line 1327
            float wgt_2 = q_4 * *(kernelContext_57->restir_0+(ro_3 + 4U)) * _S450;
            if(wgt_2 > 0.0f)
            {

#line 1328
                _S442 = isfinite(wgt_2);

#line 1328
            }
            else
            {

#line 1328
                _S442 = false;

#line 1328
            }

#line 1328
            if(_S442)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S455 = Rng_next_0(rng_8);

#line 1331
                if((_S455 * wsum_4) < wgt_2)
                {

#line 1331
                    selE_0 = ei_0;

#line 1331
                    phat_1 = q_4;

#line 1331
                    selX_0 = xc_0;

#line 1331
                }
                else
                {

#line 1331
                    selE_0 = selE_1;

#line 1331
                    phat_1 = selPhat_1;

#line 1331
                    selX_0 = selX_1;

#line 1331
                }

#line 1331
                selPhat_0 = wsum_4;

#line 1328
            }
            else
            {

#line 1328
                selE_0 = selE_1;

#line 1328
                phat_1 = selPhat_1;

#line 1328
                selX_0 = selX_1;

#line 1328
                selPhat_0 = wsum_2;

#line 1328
            }

#line 1328
            selE_1 = selE_0;

#line 1328
            selPhat_1 = phat_1;

#line 1328
            selX_1 = selX_0;

#line 1328
            mTotal_2 = mTotal_4;

#line 1328
            wsum_2 = selPhat_0;

#line 1294
            k_5 = k_5 + 1U;

#line 1294
        }

#line 1280
    }

#line 1340
    thread RestirPick_0 r_7;
    if(selE_1 != 0U)
    {

#line 1341
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1341
    }
    else
    {

#line 1341
        crossFrame_1 = false;

#line 1341
    }

#line 1341
    (&r_7)->valid_0 = crossFrame_1;
    (&r_7)->e_2 = selE_1;
    (&r_7)->x_9 = selX_1;
    (&r_7)->W_0 = 0.0f;
    (&r_7)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S456 = selE_1 - 1U;

#line 1348
        thread float3 wi_8;

#line 1348
        thread float3 g_10;
        thread float dist_6;

#line 1349
        thread float cosi_4;

#line 1349
        thread float plsa_4;

#line 1349
        bool _S457 = restirLight_0(_S456, recv_1, selX_1, p_15, n_9, &wi_8, &dist_6, &cosi_4, &g_10, &plsa_4, kernelContext_57);

#line 1349
        bool _S458 = occluded_0(p_15, wi_8, dist_6 * 0.99900001287460327f, kernelContext_57);

        (&r_7)->occ_0 = _S458;
        if(!_S458)
        {

#line 1358
            if(hasHistory_1)
            {
                if(kernelContext_57->params_0[int(6)] == 0U)
                {

#line 1360
                    crossFrame_1 = kernelContext_57->params_0[int(99)] != 0U;

#line 1360
                }
                else
                {

#line 1360
                    crossFrame_1 = false;

#line 1360
                }
                uint _S459 = pixel_7 % w_9;

#line 1361
                int nx_8 = int(_S459);
                uint _S460 = pixel_7 / w_9;

#line 1362
                int ny_6 = int(_S460);
                if(crossFrame_1)
                {

#line 1363
                    k_4 = 0U;

#line 1363
                }
                else
                {

#line 1363
                    k_4 = kernelContext_57->params_0[int(85)];

#line 1363
                }
                int _S461 = int(kernelContext_57->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_57->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_57->params_0[int(43)] * 1759714724U)));

#line 1366
                k_5 = 0U;

#line 1366
                q_4 = mInit_0;
                for(;;)
                {

#line 1367
                    if(k_5 < (1U + k_4))
                    {
                    }
                    else
                    {

#line 1367
                        break;
                    }


                    if(k_5 > 0U)
                    {
                        thread int dx_3;

#line 1373
                        thread int dy_3;
                        bool _S462 = sampleDiskOffset_0(_S461, &nrng_2, &dx_3, &dy_3);

#line 1374
                        if(!_S462)
                        {

#line 1375
                            k_5 = k_5 + 1U;

#line 1367
                            continue;
                        }

#line 1376
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1378
                            hasHistory_1 = true;

#line 1378
                        }
                        else
                        {

#line 1378
                            hasHistory_1 = ny_7 < int(0);

#line 1378
                        }

#line 1378
                        if(hasHistory_1)
                        {

#line 1378
                            _S441 = true;

#line 1378
                        }
                        else
                        {

#line 1378
                            _S441 = nx_9 >= int(w_9);

#line 1378
                        }

#line 1378
                        if(_S441)
                        {

#line 1378
                            _S442 = true;

#line 1378
                        }
                        else
                        {

#line 1378
                            _S442 = ny_7 >= int(kernelContext_57->params_0[int(1)]);

#line 1378
                        }

#line 1378
                        if(_S442)
                        {

#line 1379
                            k_5 = k_5 + 1U;

#line 1367
                            continue;
                        }

#line 1367
                        ny_3 = ny_7;

#line 1367
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1371
                        ny_3 = ny_6;

#line 1371
                        nx_5 = nx_8;

#line 1371
                    }

#line 1381
                    uint ro_4 = restirBase_0(uint(ny_3) * w_9 + uint(nx_5), cur_0 ^ 1U);

#line 1381
                    float _S463 = surf_2->alpha_3;
                    if(crossFrame_1)
                    {

#line 1382
                        hasHistory_1 = k_5 == 0U;

#line 1382
                    }
                    else
                    {

#line 1382
                        hasHistory_1 = false;

#line 1382
                    }

#line 1382
                    bool _S464 = restirCompatible_0(ro_4, p_15, n_9, pHitT_3, _S463, objMat_3, hasHistory_1, kernelContext_57);

#line 1382
                    if(!_S464)
                    {

#line 1383
                        k_5 = k_5 + 1U;

#line 1367
                        continue;
                    }

#line 1384
                    float _S465 = min(*(kernelContext_57->restir_0+(ro_4 + 5U)), _S434);
                    if(_S465 <= 0.0f)
                    {

#line 1386
                        k_5 = k_5 + 1U;

#line 1367
                        continue;
                    }

#line 1387
                    if(crossFrame_1)
                    {

#line 1387
                        _S441 = k_5 == 0U;

#line 1387
                    }
                    else
                    {

#line 1387
                        _S441 = false;

#line 1387
                    }

#line 1387
                    if(_S441)
                    {

#line 1387
                        selX_0 = p_15;

#line 1387
                    }
                    else
                    {

#line 1387
                        selX_0 = float3(*(kernelContext_57->restir_0+(ro_4 + 8U)), *(kernelContext_57->restir_0+(ro_4 + 9U)), *(kernelContext_57->restir_0+(ro_4 + 10U)));

#line 1387
                    }
                    if(crossFrame_1)
                    {

#line 1388
                        _S442 = k_5 == 0U;

#line 1388
                    }
                    else
                    {

#line 1388
                        _S442 = false;

#line 1388
                    }

#line 1388
                    float3 qn_0;

#line 1388
                    if(_S442)
                    {

#line 1388
                        qn_0 = n_9;

#line 1388
                    }
                    else
                    {

#line 1388
                        qn_0 = float3(*(kernelContext_57->restir_0+(ro_4 + 11U)), *(kernelContext_57->restir_0+(ro_4 + 12U)), *(kernelContext_57->restir_0+(ro_4 + 13U)));

#line 1388
                    }
                    if((length(selX_0 - p_15)) < 9.9999997473787516e-05f)
                    {

#line 1389
                        q_4 = q_4 + _S465;


                        k_5 = k_5 + 1U;

#line 1367
                        continue;
                    }

#line 1394
                    thread float3 qwi_0;

#line 1394
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1395
                    thread float qcosi_0;

#line 1395
                    thread float qplsa_0;

#line 1395
                    bool _S466 = restirLight_0(_S456, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_57);

                    if(_S466)
                    {

#line 1397
                        bool _S467 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_57);

#line 1397
                        _S443 = !_S467;

#line 1397
                    }
                    else
                    {

#line 1397
                        _S443 = false;

#line 1397
                    }

#line 1396
                    if(_S443)
                    {

#line 1396
                        phat_1 = q_4 + _S465;

#line 1396
                    }
                    else
                    {

#line 1396
                        phat_1 = q_4;

#line 1396
                    }

#line 1396
                    q_4 = phat_1;

#line 1367
                    k_5 = k_5 + 1U;

#line 1367
                }

#line 1358
            }
            else
            {

#line 1358
                q_4 = mInit_0;

#line 1358
            }

#line 1403
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1404
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1404
            }
            else
            {

#line 1404
                hasHistory_1 = false;

#line 1404
            }

#line 1404
            if(hasHistory_1)
            {

#line 1404
                selPhat_1 = wOut_0;

#line 1404
            }
            else
            {

#line 1404
                selPhat_1 = 0.0f;

#line 1404
            }

#line 1404
            (&r_7)->W_0 = selPhat_1;

#line 1352
        }

#line 1346
    }

#line 1407
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_57->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_57->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_57->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_57->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S468 = kernelContext_57->restir_0+(co_2 + 4U);

#line 1412
    if((&r_7)->occ_0)
    {

#line 1412
        selPhat_1 = 0.0f;

#line 1412
    }
    else
    {

#line 1412
        selPhat_1 = (&r_7)->W_0;

#line 1412
    }

#line 1412
    *_S468 = selPhat_1;
    *(kernelContext_57->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_7;
}


#line 119
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_58)
{

#line 119
    float _S469 = pf_0(45U, kernelContext_58);

#line 119
    float _S470 = pf_0(46U, kernelContext_58);

#line 119
    float _S471 = pf_0(47U, kernelContext_58);

#line 119
    float _S472 = pf_0(48U, kernelContext_58);

#line 119
    return float4(_S469, _S470, _S471, _S472);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_16, KernelContext_0 thread* kernelContext_59)
{

#line 53
    float4 _S473 = nrcBounds_0(kernelContext_59);

#line 53
    return saturate((p_16 - _S473.xyz) * float3(_S473.w) );
}


#line 29
float nrcLevelRes_0(uint l_2)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_2)));
}


#line 24
uint nrcHash_0(uint3 c_18, uint level_0)
{
    return ((((c_18.x) ^ (c_18.y * 2654435761U)) ^ (c_18.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_4, uint level_1, uint k_6, uint thread* slot_2, float thread* w_10)
{

    float3 s_11 = u_4 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_3 = floor(s_11);
    float3 t_8 = s_11 - f_3;
    uint _S474 = k_6 & 1U;

#line 47
    uint _S475 = (k_6 >> 1U) & 1U;

#line 47
    uint _S476 = (k_6 >> 2U) & 1U;
    uint3 c_19 = uint3(f_3) + uint3(_S474, _S475, _S476);

#line 48
    float _S477;
    if(_S474 != 0U)
    {

#line 49
        _S477 = t_8.x;

#line 49
    }
    else
    {

#line 49
        _S477 = 1.0f - t_8.x;

#line 49
    }

#line 49
    float _S478;

#line 49
    if(_S475 != 0U)
    {

#line 49
        _S478 = t_8.y;

#line 49
    }
    else
    {

#line 49
        _S478 = 1.0f - t_8.y;

#line 49
    }

#line 49
    float _S479 = _S477 * _S478;

#line 49
    if(_S476 != 0U)
    {

#line 49
        _S477 = t_8.z;

#line 49
    }
    else
    {

#line 49
        _S477 = 1.0f - t_8.z;

#line 49
    }

#line 49
    *w_10 = _S479 * _S477;
    *slot_2 = (level_1 * 32768U + nrcHash_0(c_19, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_11)
{

#line 55
    float _S480;

#line 55
    if(x_11 > 20.0f)
    {

#line 55
        _S480 = x_11;

#line 55
    }
    else
    {

#line 55
        _S480 = log(1.0f + exp(x_11));

#line 55
    }

#line 55
    return _S480;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_12;
    array<float, int(32)> a1_0;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_3;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_17, float3 n_10, KernelContext_0 thread* kernelContext_60)
{

#line 57
    uint k_7;

#line 57
    float f0_1;

    thread NrcAct_0 a_8;

#line 59
    float3 _S481 = nrcUnit_0(p_17, kernelContext_60);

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
            thread uint slot_3;
            thread float w_11;
            nrcCorner_0(_S481, l_3, k_7, &slot_3, &w_11);
            float f0_2 = f0_1 + w_11 * *(kernelContext_60->restir_0+slot_3);
            float f1_1 = f1_0 + w_11 * *(kernelContext_60->restir_0+(slot_3 + 1U));

#line 64
            k_7 = k_7 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S482 = 2U * l_3;

#line 72
        (&a_8)->x_12[_S482] = f0_1;
        (&a_8)->x_12[_S482 + 1U] = f1_0;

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
        (&a_8)->x_12[16U + k_7] = n_10[k_7];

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
        float device* _S483 = kernelContext_60->restir_0+(524896U + j_5);

#line 79
        k_7 = 0U;

#line 79
        f0_1 = *_S483;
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
            float s_12 = f0_1 + *(kernelContext_60->restir_0+(524288U + j_5 * 19U + k_7)) * (&a_8)->x_12[k_7];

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
        float device* _S484 = kernelContext_60->restir_0+(525952U + j_5);

#line 86
        k_7 = 0U;

#line 86
        f0_1 = *_S484;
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
            float s_13 = f0_1 + *(kernelContext_60->restir_0+(524928U + j_5 * 32U + k_7)) * (&a_8)->a1_0[k_7];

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
        float device* _S485 = kernelContext_60->restir_0+(526080U + o_11);

#line 93
        k_7 = 0U;

#line 93
        f0_1 = *_S485;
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
            float s_14 = f0_1 + *(kernelContext_60->restir_0+(525984U + o_11 * 32U + k_7)) * (&a_8)->a2_1[k_7];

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

float3 nrcQuery_0(float3 p_18, float3 n_11, KernelContext_0 thread* kernelContext_61)
{

#line 102
    NrcAct_0 _S486 = nrcForward_0(p_18, n_11, kernelContext_61);

#line 102
    return _S486.y_3;
}


#line 241 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_4, float u2_4)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S487 = vh_0.x;

#line 244
    float _S488 = vh_0.y;

#line 244
    float lensq_0 = _S487 * _S487 + _S488 * _S488;

#line 244
    float3 t1_2;
    if(lensq_0 > 0.0f)
    {

#line 245
        t1_2 = float3(- _S488, _S487, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 245
    }
    else
    {

#line 245
        t1_2 = float3(1.0f, 0.0f, 0.0f);

#line 245
    }

    float r_8 = sqrt(u1_4);
    float phi_4 = 6.2831854820251465f * u2_4;
    float a_9 = r_8 * cos(phi_4);

    float s_15 = 0.5f * (1.0f + vh_0.z);
    float _S489 = 1.0f - a_9 * a_9;

#line 252
    float b_5 = (1.0f - s_15) * sqrt(_S489) + s_15 * (r_8 * sin(phi_4));
    float3 nh_0 = float3(a_9)  * t1_2 + float3(b_5)  * cross(vh_0, t1_2) + float3(sqrt(max(0.0f, _S489 - b_5 * b_5)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 820
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_9;
    float2 bary_2;
    bool hasBary_0;
};


#line 1608
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_8, uint pixel_8, KernelContext_0 thread* kernelContext_62)
{

#line 1608
    bool _S490;

#line 1608
    uint k_8;

#line 1608
    int chan_1;

#line 1608
    bool _S491;

#line 1608
    bool _S492;

#line 1608
    bool chooseEnv_0;

#line 1608
    bool track_0;

#line 1608
    float vv_0;

#line 1608
    float uc_1;

#line 1608
    float us_0;

#line 1608
    float _S493;

#line 1608
    float _S494 = pf_0(20U, kernelContext_62);

#line 1608
    float _S495 = pf_0(21U, kernelContext_62);

#line 1608
    float _S496 = pf_0(22U, kernelContext_62);

    float3 _S497 = float3(_S494, _S495, _S496);

#line 1610
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1611
        alive_0 = kernelContext_62->params_0[int(28)] != 0U;

#line 1611
    }
    else
    {

#line 1611
        alive_0 = false;

#line 1611
    }
    uint _S498 = kernelContext_62->params_0[int(5)];
    uint emitterCount_1 = kernelContext_62->params_0[int(23)];
    bool hasEnv_1 = kernelContext_62->params_0[int(24)] > 0U;

#line 1614
    float wDist_0;

    if(hasEnv_1)
    {

#line 1616
        if(emitterCount_1 > 0U)
        {

#line 1616
            wDist_0 = 0.5f;

#line 1616
        }
        else
        {

#line 1616
            wDist_0 = 1.0f;

#line 1616
        }

#line 1616
    }
    else
    {

#line 1616
        wDist_0 = 0.0f;

#line 1616
    }
    thread Rng_0 rng_9;
    (&rng_9)->state_1 = st_2->rng_0;


    thread float3 thr_3 = st_2->thr_0;

#line 1621
    float3 dir_2 = st_2->dir_0;

#line 1621
    uint cls_6 = st_2->cls_0;

#line 1621
    int chan_2 = st_2->chan_0;

#line 1621
    uint once_0 = 0U;

#line 1621
    float3 org_1 = st_2->org_0;



    for(;;)
    {

#line 1625
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1625
            chan_1 = chan_2;

#line 1625
            alive_0 = true;

#line 1625
            break;
        }

#line 1625
        float b1_2;

        if(kernelContext_62->params_0[int(101)] != 0U)
        {
            thread float tS_1;
            thread VolPhase_0 phS_0;
            if(hq_0->hit_0)
            {

#line 1631
                b1_2 = hq_0->t_9;

#line 1631
            }
            else
            {

#line 1631
                b1_2 = 1.00000001504746622e+30f;

#line 1631
            }

#line 1631
            uint _S499 = volFreeFlight_0(org_1, dir_2, b1_2, depth_8, cls_6, &rng_9, &thr_3, &st_2->parts_0, &tS_1, &phS_0, kernelContext_62);
            if(_S499 == 2U)
            {

#line 1632
                chan_1 = chan_2;

#line 1632
                alive_0 = false;
                break;
            }

#line 1634
            if(_S499 == 1U)
            {
                if(restirCompiled_0)
                {

#line 1636
                    alive_0 = depth_8 == 0U;

#line 1636
                }
                else
                {

#line 1636
                    alive_0 = false;

#line 1636
                }

#line 1636
                if(alive_0)
                {

#line 1636
                    alive_0 = kernelContext_62->params_0[int(36)] != 0U;

#line 1636
                }
                else
                {

#line 1636
                    alive_0 = false;

#line 1636
                }

#line 1636
                if(alive_0)
                {

#line 1636
                    restirClear_0(pixel_8, kernelContext_62);

#line 1636
                }

                st_2->pathLen_0 = st_2->pathLen_0 + tS_1;
                float3 org_2 = org_1 + dir_2 * float3(tS_1) ;

#line 1639
                thread VolPhase_0 _S500 = phS_0;

#line 1639
                volumeNee_0(&st_2->parts_0, depth_8, cls_6, org_2, dir_2, &_S500, thr_3, &rng_9, kernelContext_62);

                if(((&phS_0)->blend_0) > 0.0f)
                {

#line 1641
                    float _S501 = Rng_next_0(&rng_9);

#line 1641
                    wDist_0 = _S501;

#line 1641
                }
                else
                {

#line 1641
                    wDist_0 = 0.0f;

#line 1641
                }
                float _S502 = Rng_next_0(&rng_9);

#line 1642
                float _S503 = Rng_next_0(&rng_9);

#line 1642
                thread VolPhase_0 _S504 = phS_0;

#line 1642
                float3 _S505 = sampleDualHg_0(dir_2, &_S504, wDist_0, _S502, _S503);
                st_2->misPrev_0 = true;
                float _S506 = dot(dir_2, _S505);

#line 1644
                thread VolPhase_0 _S507 = phS_0;

#line 1644
                float _S508 = dualHgPhase_0(&_S507, _S506);

#line 1644
                st_2->qPrev_0 = _S508;
                st_2->prevInst_0 = 0U;

                if(depth_8 >= (kernelContext_62->params_0)[int(82)])
                {
                    float pr_1 = clamp(max(thr_3.x, max(thr_3.y, thr_3.z)), 0.05000000074505806f, 0.94999998807907104f);
                    float _S509 = Rng_next_0(&rng_9);

#line 1650
                    if(_S509 > pr_1)
                    {

#line 1650
                        dir_2 = _S505;

#line 1650
                        chan_1 = chan_2;

#line 1650
                        alive_0 = false;

#line 1650
                        org_1 = org_2;
                        break;
                    }

#line 1652
                    thr_3 = thr_3 / float3(pr_1) ;

#line 1647
                }

#line 1647
                dir_2 = _S505;

#line 1647
                chan_1 = chan_2;

#line 1647
                alive_0 = true;

#line 1647
                org_1 = org_2;

#line 1654
                break;
            }

#line 1627
        }

#line 1627
        float wB_0;

#line 1657
        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1659
                alive_0 = depth_8 == 0U;

#line 1659
            }
            else
            {

#line 1659
                alive_0 = false;

#line 1659
            }

#line 1659
            if(alive_0)
            {

#line 1659
                alive_0 = kernelContext_62->params_0[int(36)] != 0U;

#line 1659
            }
            else
            {

#line 1659
                alive_0 = false;

#line 1659
            }

#line 1659
            if(alive_0)
            {

#line 1659
                restirClear_0(pixel_8, kernelContext_62);

#line 1659
            }


            if(depth_8 == 0U)
            {

#line 1662
                alive_0 = kernelContext_62->params_0[int(42)] != 0U;

#line 1662
            }
            else
            {

#line 1662
                alive_0 = false;

#line 1662
            }

#line 1662
            if(alive_0)
            {

#line 1662
                chan_1 = chan_2;

#line 1662
                alive_0 = false;


                break;
            }

#line 1665
            Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * _S497, kernelContext_62);



            if(hasEnv_1)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1674
                        alive_0 = depth_8 == 1U;

#line 1674
                    }
                    else
                    {

#line 1674
                        alive_0 = false;

#line 1674
                    }

#line 1674
                    if(alive_0)
                    {

#line 1674
                        wDist_0 = 1.0f;

#line 1674
                    }

#line 1674
                    float _S510 = envPdf_0(dir_2, kernelContext_62);

#line 1674
                    float pl_2 = wDist_0 * _S510;
                    float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_2 * pl_2;
                    if(den_1 > 0.0f)
                    {

#line 1676
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 1676
                    }
                    else
                    {

#line 1676
                        wDist_0 = 1.0f;

#line 1676
                    }

#line 1676
                    wB_0 = wDist_0;

#line 1672
                }
                else
                {

#line 1672
                    wB_0 = 1.0f;

#line 1672
                }

#line 1672
                float3 _S511 = envRadiance_0(dir_2, kernelContext_62);

#line 1672
                Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * _S511 * float3(wB_0) , kernelContext_62);

#line 1669
            }

#line 1669
            chan_1 = chan_2;

#line 1669
            alive_0 = false;

#line 1680
            break;
        }

#line 1680
        uint _S512 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;

#line 1683
        uint _S513 = hq_0->prim_2;
        uint tri_3 = kernelContext_62->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_62->instances_0[inst_5];
        uint i0_1 = kernelContext_62->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_62->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_62->indices_0[tri_3 + 2U] + vo_3;

#line 1688
        InstXform_0 _S514 = loadInstXform_0(inst_5 + 4U, kernelContext_62);

#line 1688
        float3 _S515 = vertexPos_0(i0_1, kernelContext_62);

#line 1688
        thread InstXform_0 _S516 = _S514;

#line 1688
        float3 _S517 = xformPoint_0(&_S516, _S515);

#line 1688
        float3 _S518 = vertexPos_0(i1_1, kernelContext_62);

#line 1688
        thread InstXform_0 _S519 = _S514;

#line 1688
        float3 _S520 = xformPoint_0(&_S519, _S518);

#line 1688
        float3 _S521 = vertexPos_0(i2_1, kernelContext_62);

#line 1688
        thread InstXform_0 _S522 = _S514;

#line 1688
        float3 _S523 = xformPoint_0(&_S522, _S521);

#line 1694
        float3 e1_1 = _S520 - _S517;
        float3 e2_1 = _S523 - _S517;
        float3 _S524 = cross(e1_1, e2_1);

#line 1696
        float3 nOut_0 = normalize(_S524);
        float3 wo_1 = - dir_2;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1698
        float3 ng_1;
        if(outside_1)
        {

#line 1699
            ng_1 = nOut_0;

#line 1699
        }
        else
        {

#line 1699
            ng_1 = - nOut_0;

#line 1699
        }

#line 1699
        float _S525 = hq_0->t_9;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_9;
        float3 hit_1 = org_1 + dir_2 * float3(_S525) ;

#line 1702
        float b2_2;

#line 1708
        if(hq_0->hasBary_0)
        {

            float _S526 = hq_0->bary_2.y;

#line 1711
            b1_2 = hq_0->bary_2.x;

#line 1711
            b2_2 = _S526;

#line 1708
        }
        else
        {

#line 1715
            float3 e3_0 = hit_1 - _S517;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S527 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S528 = dot(e3_0, e1_1);

#line 1720
            float _S529 = dot(e3_0, e2_1);
            float _S530 = (d11_0 * _S529 - d12_0 * _S528) / _S527;

#line 1721
            b1_2 = (d22_0 * _S528 - d12_0 * _S529) / _S527;

#line 1721
            b2_2 = _S530;

#line 1708
        }

#line 1708
        float3 ns_2;

#line 1708
        float3 p_19;

#line 1708
        float3 n_12;

#line 1708
        float3 albedo_2;

#line 1708
        uint lobeCls_0;

#line 1724
        if(kernelContext_62->params_0[int(81)] != 0U)
        {

#line 1724
            float _S531 = opacityAt_0(_S512, _S513, float2(b1_2, b2_2), kernelContext_62);


            if(_S531 < 1.0f)
            {

#line 1727
                float _S532 = Rng_next_0(&rng_9);

#line 1727
                _S490 = _S532 >= _S531;

#line 1727
            }
            else
            {

#line 1727
                _S490 = false;

#line 1727
            }

#line 1727
            if(_S490)
            {
                uint miPass_0 = kernelContext_62->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_62->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1731
                    alive_0 = volDens_0 > 0.0f;

#line 1731
                }
                else
                {

#line 1731
                    alive_0 = false;

#line 1731
                }

#line 1731
                if(alive_0)
                {

#line 1731
                    alive_0 = outside_1;

#line 1731
                }
                else
                {

#line 1731
                    alive_0 = false;

#line 1731
                }

#line 1731
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_62->materials_0[miPass_0 + 28U], kernelContext_62->materials_0[miPass_0 + 29U], kernelContext_62->materials_0[miPass_0 + 30U]);
                    float3 _S533 = float3(1.0f) ;

#line 1734
                    float3 sigmaA_0 = ((_S533 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S534 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1735
                    k_8 = 0U;

#line 1735
                    ns_2 = _S534;

#line 1735
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1738
                        if(k_8 < 6U)
                        {
                        }
                        else
                        {

#line 1738
                            alive_0 = false;

#line 1738
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_2;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_62->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1747
                            bool _S535 = ((&wq_0)->next());

#line 1747
                            if(_S535)
                            {
                            }
                            else
                            {

#line 1747
                                break;
                            }

#line 1747
                        }
                        uint _S536 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1748
                        if(_S536 != 1U)
                        {

#line 1748
                            alive_0 = false;
                            break;
                        }

#line 1750
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S537 = ((&wq_0)->get_committed_instance_id());

#line 1752
                        uint _S538 = ((&wq_0)->get_committed_primitive_id());

#line 1752
                        float2 _S539 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1752
                        float _S540 = opacityAt_0(_S537, _S538, _S539, kernelContext_62);
                        if(_S540 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_2 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_8 = k_8 + 1U;

#line 1756
                            ns_2 = wOrg_0;

#line 1756
                            wDist_0 = wDist_1;

#line 1738
                            continue;
                        }

#line 1738
                        alive_0 = true;

#line 1738
                        wDist_0 = wDist_1;

#line 1759
                        break;
                    }
                    if(alive_0)
                    {

#line 1761
                        p_19 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1761
                    }
                    else
                    {

#line 1761
                        p_19 = float3(0.0f) ;

#line 1761
                    }
                    if(hasEnv_1)
                    {

#line 1762
                        float3 _S541 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_62);

#line 1762
                        n_12 = _S541;

#line 1762
                    }
                    else
                    {

#line 1762
                        n_12 = _S497;

#line 1762
                    }

                    float3 _S542 = float3(0.0f) ;

#line 1764
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1765
                        if(lobeCls_0 < _S498)
                        {
                        }
                        else
                        {

#line 1765
                            albedo_2 = _S542;

#line 1765
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_62->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_62->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_62->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_62->lights_0[so_1 + 7U])))));
                            float _S543 = sWi_0.y;

#line 1771
                            if(_S543 > 0.0f)
                            {

#line 1771
                                bool _S544 = occluded_0(hit_1 + ng_1 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_62);

#line 1771
                                _S490 = !_S544;

#line 1771
                            }
                            else
                            {

#line 1771
                                _S490 = false;

#line 1771
                            }

#line 1771
                            if(_S490)
                            {

#line 1771
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_62->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_62->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_62->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_62->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S543)) , _S542, float3(0.2800000011920929f) );

#line 1771
                            }
                            else
                            {

#line 1771
                                albedo_2 = _S542;

#line 1771
                            }

#line 1776
                            break;
                        }

#line 1765
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1765
                    }

#line 1765
                    Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * (_S533 - p_19) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2)), kernelContext_62);

#line 1781
                    if(!alive_0)
                    {

#line 1781
                        chan_1 = chan_2;

#line 1781
                        alive_0 = false;


                        break;
                    }
                    thr_3 = thr_3 * p_19;

#line 1731
                }

#line 1788
                float3 _S545 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1788
                chan_1 = chan_2;

#line 1788
                alive_0 = true;

#line 1788
                org_1 = _S545;
                break;
            }

#line 1724
        }

#line 1724
        float3 _S546 = float3(9.9999997473787516e-05f) ;

#line 1793
        float3 _S547 = ng_1 * _S546;

#line 1793
        float3 _S548 = hit_1 + _S547;
        bool _S549 = depth_8 == 1U;

#line 1794
        if(_S549)
        {

#line 1794
            _S490 = st_2->gi_0;

#line 1794
        }
        else
        {

#line 1794
            _S490 = false;

#line 1794
        }

#line 1794
        if(_S490)
        {

            uint _S550 = restirBase_0(pixel_8, kernelContext_62->params_0[int(6)] & 1U);

#line 1797
            k_8 = 0U;
            for(;;)
            {

#line 1798
                if(k_8 < 3U)
                {
                }
                else
                {

#line 1798
                    break;
                }
                *(kernelContext_62->restir_0+(_S550 + 16U + k_8)) = hit_1[k_8];
                *(kernelContext_62->restir_0+(_S550 + 19U + k_8)) = ng_1[k_8];

#line 1798
                k_8 = k_8 + 1U;

#line 1798
            }

#line 1803
            *(kernelContext_62->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1794
        }

#line 1808
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1808
        float3 _S551 = vertexNormal_0(i0_1, kernelContext_62);

#line 1808
        float3 _S552 = vertexNormal_0(i1_1, kernelContext_62);

#line 1808
        float3 _S553 = vertexNormal_0(i2_1, kernelContext_62);

#line 1808
        float3 _S554 = float3(b0_1) ;



        float3 nsObj_1 = _S554 * _S551 + float3(b1_2)  * _S552 + float3(b2_2)  * _S553;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1814
            thread InstXform_0 _S555 = _S514;

#line 1814
            NormalXform_0 _S556 = makeNormalXform_0(&_S555);

#line 1814
            thread NormalXform_0 _S557 = _S556;

#line 1814
            float3 _S558 = xformNormal_0(&_S557, _S551);

#line 1814
            thread NormalXform_0 _S559 = _S556;

#line 1814
            float3 _S560 = xformNormal_0(&_S559, _S552);

#line 1814
            thread NormalXform_0 _S561 = _S556;

#line 1814
            float3 _S562 = xformNormal_0(&_S561, _S553);

#line 1820
            float3 ns_3 = normalize(_S554 * _S558 + float3(b1_2)  * _S560 + float3(b2_2)  * _S562);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1821
                ns_2 = - ns_3;

#line 1821
            }
            else
            {

#line 1821
                ns_2 = ns_3;

#line 1821
            }

#line 1821
            p_19 = shadingPointOffset_0(hit_1, _S517, _S520, _S523, _S558, _S560, _S562, b1_2, b2_2, ng_1) + _S547;

#line 1814
        }
        else
        {

#line 1814
            ns_2 = nOut_0;

#line 1814
            p_19 = _S548;

#line 1814
        }

#line 1826
        if(outside_1)
        {

#line 1826
            n_12 = ns_2;

#line 1826
        }
        else
        {

#line 1826
            n_12 = - ns_2;

#line 1826
        }


        uint _S563 = inst_5 + 2U;

#line 1829
        uint mi_2 = kernelContext_62->instances_0[_S563] * 32U;
        float3 albedo_3 = float3(kernelContext_62->materials_0[mi_2], kernelContext_62->materials_0[mi_2 + 1U], kernelContext_62->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_62->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_62->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_62->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_62->materials_0[mi_2 + 13U]);
        float2 _S564 = float2(1.0f) ;
        float3 _S565 = float3(1.0f) ;

#line 1837
        bool _S566;

#line 1837
        float3 texEmission_0;

#line 1837
        float3 n_13;

#line 1837
        float3 n_14;

#line 1837
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            uint _S567 = 2U * i0_1;

#line 1840
            float2 uv0_2 = float2(kernelContext_62->uvs_0[_S567], kernelContext_62->uvs_0[_S567 + 1U]);
            uint _S568 = 2U * i1_1;
            uint _S569 = 2U * i2_1;
            float2 _S570 = float2(kernelContext_62->uvs_0[_S568], kernelContext_62->uvs_0[_S568 + 1U]) - uv0_2;

#line 1843
            float2 _S571 = float2(kernelContext_62->uvs_0[_S569], kernelContext_62->uvs_0[_S569 + 1U]) - uv0_2;

#line 1843
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S570 + float2(b2_2)  * _S571;


            float _S572 = _S570.x;

#line 1846
            float _S573 = _S571.y;

#line 1846
            float _S574 = _S572 * _S573;

#line 1846
            float _S575 = _S570.y;

#line 1846
            float _S576 = _S571.x;

#line 1846
            float uvPerWorld_0 = sqrt(abs(_S574 - _S575 * _S576) / max(length(_S524), 9.99999968265522539e-21f));
            float _S577 = st_2->pathLen_0;

#line 1847
            float _S578 = pf_0(27U, kernelContext_62);

#line 1847
            float footprint_1 = _S577 * _S578 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1848
                float3 _S579 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_62);

#line 1848
                albedo_2 = albedo_3 * _S579;

#line 1848
            }
            else
            {

#line 1848
                albedo_2 = albedo_3;

#line 1848
            }

            if(texMR_0 > 0U)
            {

#line 1850
                float3 _S580 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_62);

#line 1850
                texRM_0 = _S580.yz;

#line 1850
            }
            else
            {

#line 1850
                texRM_0 = _S564;

#line 1850
            }

            if(texEm_0 > 0U)
            {

#line 1852
                float3 _S581 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_62);

#line 1852
                texEmission_0 = _S581;

#line 1852
            }
            else
            {

#line 1852
                texEmission_0 = _S565;

#line 1852
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S574 - _S576 * _S575;

#line 1857
                float3 _S582 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S573)  - e2_1 * float3(_S575) ) / _S582;
                float3 dPdv_1 = (e2_1 * float3(_S572)  - e1_1 * float3(_S576) ) / _S582;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1861
                    _S566 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1861
                }
                else
                {

#line 1861
                    _S566 = false;

#line 1861
                }

#line 1861
                if(_S566)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1865
                        n_13 = - bt_2;

#line 1865
                    }
                    else
                    {

#line 1865
                        n_13 = bt_2;

#line 1865
                    }

#line 1865
                    float3 _S583 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_62);

                    float3 nt_1 = _S583 * float3(2.0f)  - float3(1.0f) ;
                    uint _S584 = mi_2 + 14U;

#line 1868
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_62->materials_0[_S584]))  * tg_3 + float3((nt_1.y * kernelContext_62->materials_0[_S584]))  * n_13 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1869
                        n_14 = ns_4;

#line 1869
                    }
                    else
                    {

#line 1869
                        n_14 = - ns_4;

#line 1869
                    }

#line 1869
                    n_13 = n_14;

#line 1861
                }
                else
                {

#line 1861
                    n_13 = n_12;

#line 1861
                }

#line 1854
            }
            else
            {

#line 1854
                n_13 = n_12;

#line 1854
            }

#line 1838
        }
        else
        {

#line 1838
            n_13 = n_12;

#line 1838
            texEmission_0 = _S565;

#line 1838
            texRM_0 = _S564;

#line 1838
            albedo_2 = albedo_3;

#line 1838
        }

#line 1875
        float woN_0 = dot(n_13, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1876
            n_14 = normalize(n_13 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1876
        }
        else
        {

#line 1876
            n_14 = n_13;

#line 1876
        }


        float3 le_2 = float3(kernelContext_62->materials_0[mi_2 + 3U], kernelContext_62->materials_0[mi_2 + 4U], kernelContext_62->materials_0[mi_2 + 5U]) * texEmission_0;

#line 1879
        float3 le_3;

#line 1879
        float3 albedo_4;
        if(kernelContext_62->params_0[int(102)] != 0U)
        {
            uint po_2 = kernelContext_62->lights_0[kernelContext_62->params_0[int(102)] - 1U + _S512];
            if(po_2 != 0U)
            {
                float3 albedo_5 = albedo_2 * float3((as_type<float>((kernelContext_62->lights_0[po_2]))), (as_type<float>((kernelContext_62->lights_0[po_2 + 1U]))), (as_type<float>((kernelContext_62->lights_0[po_2 + 2U]))));

#line 1885
                le_3 = le_2 + float3((as_type<float>((kernelContext_62->lights_0[po_2 + 4U]))), (as_type<float>((kernelContext_62->lights_0[po_2 + 5U]))), (as_type<float>((kernelContext_62->lights_0[po_2 + 6U]))));

#line 1885
                albedo_4 = albedo_5;

#line 1883
            }
            else
            {

#line 1883
                le_3 = le_2;

#line 1883
                albedo_4 = albedo_2;

#line 1883
            }

#line 1880
        }
        else
        {

#line 1880
            le_3 = le_2;

#line 1880
            albedo_4 = albedo_2;

#line 1880
        }

#line 1890
        if((st_2->prevInst_0) != 0U)
        {

#line 1890
            uint _S585 = emitMask_0(_S512, kernelContext_62);

#line 1890
            uint _S586 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_62);

#line 1890
            _S566 = (_S585 & _S586) == 0U;

#line 1890
        }
        else
        {

#line 1890
            _S566 = false;

#line 1890
        }

#line 1890
        float3 le_4;

#line 1890
        if(_S566)
        {

#line 1890
            le_4 = float3(0.0f) ;

#line 1890
        }
        else
        {

#line 1890
            le_4 = le_3;

#line 1890
        }

#line 1890
        bool _S587;

#line 1890
        bool _S588;

        if(any(le_4 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_62->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1896
                _S587 = eb_0 != 0U;

#line 1896
            }
            else
            {

#line 1896
                _S587 = false;

#line 1896
            }

#line 1896
            if(_S587)
            {
                uint e_3 = (eb_0 - 1U + _S513) * 16U;
                float _S589 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1900
                    _S588 = _S549;

#line 1900
                }
                else
                {

#line 1900
                    _S588 = false;

#line 1900
                }

#line 1900
                if(_S588)
                {

#line 1900
                    wB_0 = 1.0f;

#line 1900
                }
                else
                {

#line 1900
                    wB_0 = 1.0f - wDist_0;

#line 1900
                }

#line 1900
                float pl_3 = wB_0 * kernelContext_62->emitters_0[e_3 + 13U] * _S525 * _S525 / (kernelContext_62->emitters_0[e_3 + 12U] * _S589);

#line 1900
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3);

#line 1896
            }
            else
            {

#line 1896
                wB_0 = 1.0f;

#line 1896
            }

#line 1896
            Parts_add_0(&st_2->parts_0, depth_8, cls_6, thr_3 * le_4 * float3(wB_0) , kernelContext_62);

#line 1904
            if(_S549)
            {

#line 1904
                _S588 = st_2->gi_0;

#line 1904
            }
            else
            {

#line 1904
                _S588 = false;

#line 1904
            }

#line 1904
            if(_S588)
            {


                uint _S590 = restirScratch_0(pixel_8) + 18U;

#line 1908
                k_8 = 0U;
                for(;;)
                {

#line 1909
                    if(k_8 < 3U)
                    {
                    }
                    else
                    {

#line 1909
                        break;
                    }

#line 1910
                    float device* _S591 = kernelContext_62->restir_0+(_S590 + k_8);

#line 1910
                    *_S591 = *_S591 + (thr_3 * le_4 * float3(wB_0) )[k_8];

#line 1909
                    k_8 = k_8 + 1U;

#line 1909
                }

#line 1904
            }

#line 1892
        }

#line 1913
        float metallic_1 = kernelContext_62->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_62->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_62->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_62->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_62->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1918
            _S587 = transmission_2 > 0.0f;

#line 1918
        }
        else
        {

#line 1918
            _S587 = false;

#line 1918
        }

#line 1918
        float eta_2;

#line 1918
        float sss_0;

#line 1918
        if(_S587)
        {


            if(chan_2 < int(0))
            {
                float _S592 = Rng_next_0(&rng_9);

#line 1924
                int _S593 = min(int(_S592 * 3.0f), int(2));
                if(_S593 == int(0))
                {

#line 1925
                    wB_0 = 1.0f;

#line 1925
                }
                else
                {

#line 1925
                    wB_0 = 0.0f;

#line 1925
                }

#line 1925
                if(_S593 == int(1))
                {

#line 1925
                    eta_2 = 1.0f;

#line 1925
                }
                else
                {

#line 1925
                    eta_2 = 0.0f;

#line 1925
                }

#line 1925
                if(_S593 == int(2))
                {

#line 1925
                    sss_0 = 1.0f;

#line 1925
                }
                else
                {

#line 1925
                    sss_0 = 0.0f;

#line 1925
                }

#line 1925
                thr_3 = thr_3 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1925
                chan_1 = _S593;

#line 1922
            }
            else
            {

#line 1922
                chan_1 = chan_2;

#line 1922
            }

#line 1922
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1918
        }
        else
        {

#line 1918
            wB_0 = ior_2;

#line 1918
            chan_1 = chan_2;

#line 1918
        }

#line 1931
        if(_S549)
        {

#line 1931
            _S588 = st_2->gi_0;

#line 1931
        }
        else
        {

#line 1931
            _S588 = false;

#line 1931
        }

#line 1931
        bool _S594;

#line 1931
        if(_S588)
        {

#line 1931
            _S594 = transmission_2 > 0.0f;

#line 1931
        }
        else
        {

#line 1931
            _S594 = false;

#line 1931
        }

#line 1931
        if(_S594)
        {

#line 1932
            *(kernelContext_62->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1931
        }

        float _S595 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1934
            eta_2 = wB_0;

#line 1934
        }
        else
        {

#line 1934
            eta_2 = 1.0f / wB_0;

#line 1934
        }

        if(sssCompiled_0)
        {

#line 1936
            sss_0 = kernelContext_62->materials_0[mi_2 + 24U];

#line 1936
        }
        else
        {

#line 1936
            sss_0 = 0.0f;

#line 1936
        }

#line 1936
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1937
            sssRad_1 = float3(kernelContext_62->materials_0[mi_2 + 25U], kernelContext_62->materials_0[mi_2 + 26U], kernelContext_62->materials_0[mi_2 + 27U]);

#line 1937
        }
        else
        {

#line 1937
            sssRad_1 = float3(0.0f) ;

#line 1937
        }
        float _S596 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1938
        bool _S597;
        if(sssCompiled_0)
        {

#line 1939
            _S597 = outside_1;

#line 1939
        }
        else
        {

#line 1939
            _S597 = false;

#line 1939
        }

#line 1939
        bool _S598;

#line 1939
        if(_S597)
        {

#line 1939
            _S598 = sss_0 > 0.0010000000474974513f;

#line 1939
        }
        else
        {

#line 1939
            _S598 = false;

#line 1939
        }

#line 1939
        bool _S599;

#line 1939
        if(_S598)
        {

#line 1939
            _S599 = _S596 > 9.9999997473787516e-06f;

#line 1939
        }
        else
        {

#line 1939
            _S599 = false;

#line 1939
        }

#line 1939
        bool _S600;

#line 1939
        if(_S599)
        {

#line 1939
            _S600 = metallic_1 < 0.99900001287460327f;

#line 1939
        }
        else
        {

#line 1939
            _S600 = false;

#line 1939
        }

#line 1939
        bool useRwSss_0;

#line 1939
        if(_S600)
        {

#line 1939
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1939
        }
        else
        {

#line 1939
            useRwSss_0 = false;

#line 1939
        }

#line 1939
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1940
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1940
        }
        else
        {

#line 1940
            sssEff_0 = 0.0f;

#line 1940
        }

        thread float3 T_2;

#line 1942
        thread float3 B_2;
        basis_0(n_14, &T_2, &B_2);
        float _S601 = max(dot(wo_1, n_14), 9.9999997473787516e-05f);

#line 1944
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S601);
        float fSel_1 = fresnelDielectric_0(_S601, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_4;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S595;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1956
        bool _S602;
        if(kernelContext_62->params_0[int(29)] != 0U)
        {

#line 1957
            _S602 = transmission_2 > 0.0f;

#line 1957
        }
        else
        {

#line 1957
            _S602 = false;

#line 1957
        }

#line 1957
        bool _S603;

#line 1957
        if(_S602)
        {

#line 1957
            _S603 = rough_1 > 0.0f;

#line 1957
        }
        else
        {

#line 1957
            _S603 = false;

#line 1957
        }

#line 1957
        if(_S603)
        {

#line 1957
            float _S604 = dielectricAlbedo_0(_S601, rough_1, wB_0, outside_1, kernelContext_62);
            (&surf_3)->tComp_0 = 1.0f / max(_S604, 0.10000000149011612f);

#line 1957
        }

#line 1957
        float _S605;


        if(outside_1)
        {

#line 1960
            _S605 = kernelContext_62->materials_0[mi_2 + 15U];

#line 1960
        }
        else
        {

#line 1960
            _S605 = 0.0f;

#line 1960
        }

#line 1960
        (&surf_3)->coat_0 = _S605;
        uint _S606 = mi_2 + 16U;

#line 1961
        (&surf_3)->coatAlpha_0 = max(kernelContext_62->materials_0[_S606] * kernelContext_62->materials_0[_S606], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S601, 1.5f);
        (&surf_3)->coatP_0 = _S605 * coatF_0;

#line 1963
        float3 _S607;
        if(outside_1)
        {

#line 1964
            _S607 = float3(kernelContext_62->materials_0[mi_2 + 18U], kernelContext_62->materials_0[mi_2 + 19U], kernelContext_62->materials_0[mi_2 + 20U]);

#line 1964
        }
        else
        {

#line 1964
            _S607 = float3(0.0f) ;

#line 1964
        }

#line 1964
        (&surf_3)->sheenColor_0 = _S607;
        float _S608 = max(_S607.x, max(_S607.y, _S607.z));
        float _S609 = max(kernelContext_62->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S609 * _S609;

#line 1967
        float _S610;
        if(_S608 > 0.0f)
        {

#line 1968
            float _S611 = sheenAlbedo_0(_S601, _S609, kernelContext_62);

#line 1968
            _S610 = _S608 * _S611;

#line 1968
        }
        else
        {

#line 1968
            _S610 = 0.0f;

#line 1968
        }

#line 1968
        (&surf_3)->sheenP_0 = _S610;

#line 1968
        bool _S612;

#line 1975
        if(sssCompiled_0)
        {

#line 1975
            _S612 = sssEff_0 > 0.0f;

#line 1975
        }
        else
        {

#line 1975
            _S612 = false;

#line 1975
        }

#line 1975
        float metallic_2;

#line 1975
        float transmission_3;

#line 1975
        float diffSurfaceShare_0;

#line 1975
        float neeSurfaceScale_0;

#line 1975
        float fSel_2;

#line 1975
        float pSssBranch_0;

#line 1975
        float3 p_20;

#line 1975
        float3 n_15;

#line 1975
        float3 woL_7;

#line 1975
        float3 ng_2;

#line 1975
        float3 hit_2;

#line 1975
        float3 albedo_6;

#line 1975
        if(_S612)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S613 = Rng_next_0(&rng_9);

#line 1979
            if(_S613 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1981
                thread float3 ngExit_1;

#line 1981
                thread float3 nExit_1;

#line 1981
                thread float3 rwThr_1;

#line 1981
                bool _S614 = randomWalkSss_0(_S512, hit_1, ng_1, albedo_4, sssRad_1, &rng_9, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_62);
                if(!_S614)
                {

#line 1982
                    alive_0 = false;
                    break;
                }


                float3 _S615 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S616 = float3(0.0f, 0.0f, 1.0f);
                thr_3 = thr_3 * rwThr_1;

#line 1995
                (&surf_3)->albedo_1 = _S565;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = float3(0.0f) ;

#line 2002
                metallic_2 = 0.0f;

#line 2002
                transmission_3 = 0.0f;

#line 2002
                p_20 = _S615;

#line 2002
                n_15 = nExit_1;

#line 2002
                woL_7 = _S616;

#line 2002
                diffSurfaceShare_0 = 1.0f;

#line 2002
                neeSurfaceScale_0 = 1.0f;

#line 2002
                fSel_2 = 0.0f;

#line 2002
                pSssBranch_0 = 0.0f;

#line 2002
                ng_2 = ngExit_1;

#line 2002
                hit_2 = pExit_1;

#line 2002
                albedo_6 = _S565;

#line 1979
            }
            else
            {

#line 2007
                float _S617 = 1.0f - sssEff_0;
                float _S618 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2008
                metallic_2 = metallic_1;

#line 2008
                transmission_3 = transmission_2;

#line 2008
                p_20 = p_19;

#line 2008
                n_15 = n_14;

#line 2008
                woL_7 = woL_6;

#line 2008
                diffSurfaceShare_0 = _S617;

#line 2008
                neeSurfaceScale_0 = _S618;

#line 2008
                fSel_2 = fSel_1;

#line 2008
                pSssBranch_0 = pSssBranch_1;

#line 2008
                ng_2 = ng_1;

#line 2008
                hit_2 = hit_1;

#line 2008
                albedo_6 = albedo_4;

#line 1979
            }

#line 1975
        }
        else
        {

#line 1975
            metallic_2 = metallic_1;

#line 1975
            transmission_3 = transmission_2;

#line 1975
            p_20 = p_19;

#line 1975
            n_15 = n_14;

#line 1975
            woL_7 = woL_6;

#line 1975
            diffSurfaceShare_0 = 1.0f;

#line 1975
            neeSurfaceScale_0 = 1.0f;

#line 1975
            fSel_2 = fSel_1;

#line 1975
            pSssBranch_0 = 0.0f;

#line 1975
            ng_2 = ng_1;

#line 1975
            hit_2 = hit_1;

#line 1975
            albedo_6 = albedo_4;

#line 1975
        }

#line 1975
        bool _S619;

#line 2014
        if(nrcCompiled_0)
        {

#line 2014
            _S619 = kernelContext_62->params_0[int(44)] != 0U;

#line 2014
        }
        else
        {

#line 2014
            _S619 = false;

#line 2014
        }

#line 2014
        bool _S620;

#line 2014
        if(_S619)
        {

#line 2014
            _S620 = _S549;

#line 2014
        }
        else
        {

#line 2014
            _S620 = false;

#line 2014
        }

#line 2014
        bool _S621;

#line 2014
        if(_S620)
        {

#line 2014
            _S621 = cls_6 == 0U;

#line 2014
        }
        else
        {

#line 2014
            _S621 = false;

#line 2014
        }

#line 2014
        bool _S622;

#line 2014
        if(_S621)
        {

#line 2014
            _S622 = !st_2->gi_0;

#line 2014
        }
        else
        {

#line 2014
            _S622 = false;

#line 2014
        }

#line 2014
        bool _S623;

#line 2014
        if(_S622)
        {

#line 2014
            bool _S624 = nrcFallback_0(pixel_8, kernelContext_62);

#line 2014
            _S623 = !_S624;

#line 2014
        }
        else
        {

#line 2014
            _S623 = false;

#line 2014
        }

#line 2014
        bool _S625;
        if(_S623)
        {

#line 2015
            _S625 = metallic_2 == 0.0f;

#line 2015
        }
        else
        {

#line 2015
            _S625 = false;

#line 2015
        }

#line 2015
        bool _S626;

#line 2015
        if(_S625)
        {

#line 2015
            _S626 = transmission_3 == 0.0f;

#line 2015
        }
        else
        {

#line 2015
            _S626 = false;

#line 2015
        }

#line 2015
        bool _S627;

#line 2015
        if(_S626)
        {

#line 2015
            _S627 = ((&surf_3)->coat_0) == 0.0f;

#line 2015
        }
        else
        {

#line 2015
            _S627 = false;

#line 2015
        }

#line 2015
        bool _S628;

#line 2015
        if(_S627)
        {

#line 2015
            _S628 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2015
        }
        else
        {

#line 2015
            _S628 = false;

#line 2015
        }

#line 2015
        bool _S629;

#line 2015
        if(_S628)
        {

#line 2015
            _S629 = sssEff_0 <= 0.0099999997764825821f;

#line 2015
        }
        else
        {

#line 2015
            _S629 = false;

#line 2015
        }

#line 2015
        bool nrcCut_0;
        if(_S629)
        {

#line 2016
            nrcCut_0 = kernelContext_62->params_0[int(101)] == 0U;

#line 2016
        }
        else
        {

#line 2016
            nrcCut_0 = false;

#line 2016
        }

#line 2016
        k_8 = 0U;



        for(;;)
        {

#line 2020
            if(k_8 < _S498)
            {
            }
            else
            {

#line 2020
                break;
            }
            uint o_12 = k_8 * 16U;

            bool virt_0 = kernelContext_62->lights_0[o_12] == 3U;
            if(virt_0)
            {

#line 2025
                if(alive_0)
                {

#line 2025
                    _S491 = depth_8 == 0U;

#line 2025
                }
                else
                {

#line 2025
                    _S491 = false;

#line 2025
                }

#line 2025
                _S491 = !_S491;

#line 2025
            }
            else
            {

#line 2025
                _S491 = false;

#line 2025
            }

#line 2025
            if(_S491)
            {

#line 2026
                k_8 = k_8 + 1U;

#line 2020
                continue;
            }

#line 2028
            uint _S630 = kernelContext_62->lights_0[o_12 + 14U];

#line 2028
            uint _S631 = recvMask_0(_S512, kernelContext_62);

#line 2028
            if((_S630 & _S631) == 0U)
            {

#line 2029
                k_8 = k_8 + 1U;

#line 2020
                continue;
            }

#line 2030
            thread float3 wi_9;
            thread float dist_7;

#line 2031
            float3 _S632 = deltaLight_0(o_12, p_20, &wi_9, &dist_7, kernelContext_62);

            float c_20 = dot(n_15, wi_9);
            if(c_20 > 0.0f)
            {

#line 2034
                bool _S633 = occluded_0(p_20, wi_9, dist_7 - 0.0010000000474974513f, kernelContext_62);


                if(alive_0)
                {

#line 2037
                    track_0 = depth_8 == 0U;

#line 2037
                }
                else
                {

#line 2037
                    track_0 = false;

#line 2037
                }
                bool _S634 = !_S633;

#line 2038
                if(_S634)
                {

#line 2038
                    _S492 = true;

#line 2038
                }
                else
                {

#line 2038
                    _S492 = track_0;

#line 2038
                }

#line 2038
                if(_S492)
                {
                    float3 _S635 = float3(dot(wi_9, T_2), dot(wi_9, B_2), c_20);

#line 2040
                    thread Surface_0 _S636 = surf_3;

#line 2040
                    Lobes_0 _S637 = evalLobes_0(&_S636, woL_7, _S635, kernelContext_62);

#line 2040
                    thread Lobes_0 l_4 = _S637;
                    float3 _S638 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2041
                    (&l_4)->diffuse_0 = _S638;
                    float3 cd_1 = thr_3 * _S638 * _S632 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_3 * (&l_4)->specular_1 * _S632 * float3(neeSurfaceScale_0) ;
                    if(_S634)
                    {

#line 2044
                        chooseEnv_0 = !virt_0;

#line 2044
                    }
                    else
                    {

#line 2044
                        chooseEnv_0 = false;

#line 2044
                    }

#line 2044
                    if(chooseEnv_0)
                    {

#line 2044
                        float3 _S639 = volTr_0(p_20, wi_9, dist_7 - 0.0010000000474974513f, &rng_9, kernelContext_62);

#line 2044
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, (cd_1 + cs_1) * _S639, cd_1 * _S639, cs_1 * _S639, kernelContext_62);

#line 2044
                    }

#line 2049
                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2051
                            vv_0 = 0.0f;

#line 2051
                        }
                        else
                        {

#line 2051
                            vv_0 = lum_0(cd_1 + cs_1);

#line 2051
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S633)
                        {

#line 2053
                            uc_1 = 0.0f;

#line 2053
                        }
                        else
                        {

#line 2053
                            uc_1 = vv_0;

#line 2053
                        }

#line 2053
                        st_2->visLit_0 = st_2->visLit_0 + uc_1;
                        uint _S640 = kernelContext_62->lights_0[o_12 + 13U];

#line 2054
                        float3 _S641 = float3(c_20) ;

#line 2054
                        float3 _S642 = cd_1 / _S641;

#line 2054
                        float3 _S643 = cs_1 / _S641;

#line 2054
                        float3 _S644 = wi_9;

#line 2054
                        if(_S633)
                        {

#line 2054
                            us_0 = 0.0f;

#line 2054
                        }
                        else
                        {

#line 2054
                            us_0 = 1.0f;

#line 2054
                        }

#line 2054
                        if(_S633)
                        {

#line 2054
                            _S493 = 0.0f;

#line 2054
                        }
                        else
                        {

#line 2054
                            _S493 = c_20;

#line 2054
                        }

#line 2054
                        addSlot_0(pixel_8, _S640, _S642, _S643, _S644, us_0, _S493, kernelContext_62);

#line 2049
                    }

#line 2038
                }

#line 2034
            }

#line 2020
            k_8 = k_8 + 1U;

#line 2020
        }

#line 2063
        uint _S645 = _S512 + 1U;

#line 2063
        uint objMat_4 = packObjMat_0(_S645, kernelContext_62->instances_0[_S563] + 1U);

#line 2063
        float _S646 = pf_0(11U, kernelContext_62);

#line 2063
        float _S647 = pf_0(15U, kernelContext_62);

#line 2063
        float _S648 = pf_0(19U, kernelContext_62);
        float3 camOrg_0 = float3(_S646, _S647, _S648);

#line 2064
        float _S649 = pf_0(10U, kernelContext_62);

#line 2064
        float _S650 = pf_0(14U, kernelContext_62);

#line 2064
        float _S651 = pf_0(18U, kernelContext_62);

        float _S652 = max(dot(p_20 - camOrg_0, - float3(_S649, _S650, _S651)), 0.0f);
        if(restirCompiled_0)
        {

#line 2067
            _S491 = depth_8 == 0U;

#line 2067
        }
        else
        {

#line 2067
            _S491 = false;

#line 2067
        }

#line 2067
        if(_S491)
        {

#line 2067
            _S492 = kernelContext_62->params_0[int(36)] != 0U;

#line 2067
        }
        else
        {

#line 2067
            _S492 = false;

#line 2067
        }

#line 2067
        bool _S653;

#line 2067
        bool _S654;

#line 2067
        bool _S655;

#line 2067
        bool ok_0;

#line 2067
        bool reDI_0;

#line 2067
        bool _S656;

#line 2067
        if(_S492)
        {

            if(kernelContext_62->params_0[int(101)] == 0U)
            {

#line 2070
                float _S657 = pf_0(3U, kernelContext_62);

#line 2070
                chooseEnv_0 = _S657 == 0.0f;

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
                _S653 = transmission_3 == 0.0f;

#line 2070
            }
            else
            {

#line 2070
                _S653 = false;

#line 2070
            }

#line 2070
            if(_S653)
            {

#line 2070
                _S654 = sssEff_0 <= 0.0099999997764825821f;

#line 2070
            }
            else
            {

#line 2070
                _S654 = false;

#line 2070
            }

#line 2070
            if(_S654)
            {

#line 2070
                _S655 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 2070
            }
            else
            {

#line 2070
                _S655 = false;

#line 2070
            }
            if(_S655)
            {

#line 2071
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2071
                    ok_0 = true;

#line 2071
                }
                else
                {

#line 2071
                    ok_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2071
                }

#line 2071
            }
            else
            {

#line 2071
                ok_0 = false;

#line 2071
            }
            if(ok_0)
            {

#line 2072
                track_0 = (kernelContext_62->params_0[int(36)] & 1U) != 0U;

#line 2072
            }
            else
            {

#line 2072
                track_0 = false;

#line 2072
            }

#line 2072
            if(track_0)
            {

#line 2072
                reDI_0 = emitterCount_1 > 0U;

#line 2072
            }
            else
            {

#line 2072
                reDI_0 = false;

#line 2072
            }

            if(ok_0)
            {

#line 2074
                _S656 = (kernelContext_62->params_0[int(36)] & 2U) != 0U;

#line 2074
            }
            else
            {

#line 2074
                _S656 = false;

#line 2074
            }

#line 2074
            bool reGI_0;

#line 2074
            if(_S656)
            {

#line 2074
                reGI_0 = !alive_0;

#line 2074
            }
            else
            {

#line 2074
                reGI_0 = false;

#line 2074
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = reGI_0;
            if(ok_0)
            {

#line 2077
                restirGbuffer_0(pixel_8, p_20, n_15, _S652, (&surf_3)->alpha_3, objMat_4, kernelContext_62);


                if(reGI_0)
                {

#line 2080
                    thread Surface_0 _S658 = surf_3;

#line 2080
                    restirGIPrepare_0(pixel_8, objMat_4, p_20, n_15, _S652, &_S658, T_2, B_2, woL_7, &rng_9, kernelContext_62);

#line 2080
                }

#line 2077
            }
            else
            {

#line 2077
                restirClear_0(pixel_8, kernelContext_62);

#line 2077
            }

#line 2067
        }
        else
        {

#line 2067
            reDI_0 = false;

#line 2067
        }

#line 2086
        if(reDI_0)
        {

#line 2086
            uint _S659 = recvMask_0(_S512, kernelContext_62);

#line 2086
            thread Surface_0 _S660 = surf_3;

#line 2086
            RestirPick_0 _S661 = restirDI_0(pixel_8, _S659, objMat_4, p_20, n_15, _S652, &_S660, T_2, B_2, woL_7, &rng_9, kernelContext_62);


            if(_S661.valid_0)
            {


                uint _S662 = _S661.e_2 - 1U;

#line 2093
                uint _S663 = recvMask_0(_S512, kernelContext_62);

#line 2091
                thread float3 wi_10;

#line 2091
                thread float3 g_11;
                thread float dist_8;

#line 2092
                thread float cosi_5;

#line 2092
                thread float plsa_5;

#line 2092
                bool _S664 = restirLight_0(_S662, _S663, _S661.x_9, p_20, n_15, &wi_10, &dist_8, &cosi_5, &g_11, &plsa_5, kernelContext_62);


                bool _S665 = !_S661.occ_0;

#line 2095
                if(_S665)
                {

#line 2095
                    chooseEnv_0 = true;

#line 2095
                }
                else
                {

#line 2095
                    chooseEnv_0 = alive_0;

#line 2095
                }

#line 2095
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_10, T_2), dot(wi_10, B_2), cosi_5);

#line 2097
                    thread Surface_0 _S666 = surf_3;

#line 2097
                    float _S667 = restirMis_0(&_S666, woL_7, wiL_6, plsa_5);

#line 2097
                    thread Surface_0 _S668 = surf_3;

#line 2097
                    Lobes_0 _S669 = evalLobes_0(&_S668, woL_7, wiL_6, kernelContext_62);

#line 2097
                    float3 _S670 = float3((_S667 * _S661.W_0)) ;


                    float3 cd_2 = thr_3 * _S669.diffuse_0 * g_11 * _S670;
                    float3 cs_2 = thr_3 * _S669.specular_1 * g_11 * _S670;
                    if(_S665)
                    {

#line 2102
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, cd_2 + cs_2, cd_2, cs_2, kernelContext_62);

#line 2102
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S661.occ_0)
                        {

#line 2108
                            vv_0 = 0.0f;

#line 2108
                        }
                        else
                        {

#line 2108
                            vv_0 = vv_1;

#line 2108
                        }

#line 2108
                        st_2->visLit_0 = st_2->visLit_0 + vv_0;
                        float3 _S671 = cd_2 / float3(cosi_5) ;

#line 2109
                        float3 _S672 = cs_2 / float3(cosi_5) ;

#line 2109
                        float3 _S673 = wi_10;

#line 2109
                        if(_S661.occ_0)
                        {

#line 2109
                            uc_1 = 0.0f;

#line 2109
                        }
                        else
                        {

#line 2109
                            uc_1 = 1.0f;

#line 2109
                        }

#line 2109
                        if(_S661.occ_0)
                        {

#line 2109
                            us_0 = 0.0f;

#line 2109
                        }
                        else
                        {

#line 2109
                            us_0 = cosi_5;

#line 2109
                        }

#line 2109
                        addSlot_0(pixel_8, 3U, _S671, _S672, _S673, uc_1, us_0, kernelContext_62);

#line 2104
                    }

#line 2095
                }

#line 2089
            }

#line 2086
        }

#line 2116
        float chooseLight_1 = Rng_next_0(&rng_9);
        if(reDI_0)
        {

#line 2117
            if(hasEnv_1)
            {

#line 2117
                vv_0 = 1.0f;

#line 2117
            }
            else
            {

#line 2117
                vv_0 = 0.0f;

#line 2117
            }

#line 2117
        }
        else
        {

#line 2117
            vv_0 = wDist_0;

#line 2117
        }
        if(hasEnv_1)
        {

#line 2118
            chooseEnv_0 = chooseLight_1 < vv_0;

#line 2118
        }
        else
        {

#line 2118
            chooseEnv_0 = false;

#line 2118
        }
        if(emitterCount_1 > 0U)
        {

#line 2119
            _S653 = !chooseEnv_0;

#line 2119
        }
        else
        {

#line 2119
            _S653 = false;

#line 2119
        }

#line 2119
        if(_S653)
        {

#line 2119
            _S654 = !reDI_0;

#line 2119
        }
        else
        {

#line 2119
            _S654 = false;

#line 2119
        }

#line 2119
        float _S674;

#line 2119
        if(_S654)
        {
            float ue_2 = Rng_next_0(&rng_9);
            float ua_2 = Rng_next_0(&rng_9);
            float ub_2 = Rng_next_0(&rng_9);

            uint e_4 = sampleAlias_0(kernelContext_62->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
            float3 a_10 = float3(kernelContext_62->emitters_0[e_4], kernelContext_62->emitters_0[e_4 + 1U], kernelContext_62->emitters_0[e_4 + 2U]);
            float3 b_6 = float3(kernelContext_62->emitters_0[e_4 + 3U], kernelContext_62->emitters_0[e_4 + 4U], kernelContext_62->emitters_0[e_4 + 5U]);
            float3 c_21 = float3(kernelContext_62->emitters_0[e_4 + 6U], kernelContext_62->emitters_0[e_4 + 7U], kernelContext_62->emitters_0[e_4 + 8U]);
            float su_2 = sqrt(ua_2);

            float3 toL_3 = a_10 * float3((1.0f - su_2))  + b_6 * float3((su_2 * (1.0f - ub_2)))  + c_21 * float3((su_2 * ub_2))  - p_20;
            float d2_3 = dot(toL_3, toL_3);
            float dist_9 = sqrt(d2_3);
            float3 wi_11 = toL_3 / float3(dist_9) ;
            float cosl_2 = abs(dot(normalize(cross(b_6 - a_10, c_21 - a_10)), wi_11));
            float cosi_6 = dot(n_15, wi_11);
            if(cosi_6 > 0.0f)
            {

#line 2137
                _S655 = cosl_2 > 9.9999997473787516e-06f;

#line 2137
            }
            else
            {

#line 2137
                _S655 = false;

#line 2137
            }

#line 2137
            if(_S655)
            {

#line 2137
                uint _S675 = (as_type<uint>((kernelContext_62->emitters_0[e_4 + 14U])));

#line 2137
                uint _S676 = recvMask_0(_S512, kernelContext_62);

#line 2137
                ok_0 = (_S675 & _S676) != 0U;

#line 2137
            }
            else
            {

#line 2137
                ok_0 = false;

#line 2137
            }

#line 2137
            if(ok_0)
            {
                float _S677 = dist_9 * 0.99900001287460327f;

#line 2139
                bool _S678 = occluded_0(p_20, wi_11, _S677, kernelContext_62);
                if(alive_0)
                {

#line 2140
                    track_0 = depth_8 == 0U;

#line 2140
                }
                else
                {

#line 2140
                    track_0 = false;

#line 2140
                }
                bool _S679 = !_S678;

#line 2141
                if(_S679)
                {

#line 2141
                    _S656 = true;

#line 2141
                }
                else
                {

#line 2141
                    _S656 = track_0;

#line 2141
                }

#line 2141
                if(_S656)
                {
                    float pl_4 = (1.0f - wDist_0) * kernelContext_62->emitters_0[e_4 + 13U] * d2_3 / (kernelContext_62->emitters_0[e_4 + 12U] * cosl_2);
                    float3 wiL_7 = float3(dot(wi_11, T_2), dot(wi_11, B_2), cosi_6);

#line 2144
                    thread Surface_0 _S680 = surf_3;

#line 2144
                    float _S681 = reflectivePdf_0(&_S680, woL_7, wiL_7);

                    if(nrcCut_0)
                    {

#line 2146
                        uc_1 = 1.0f;

#line 2146
                    }
                    else
                    {

#line 2146
                        float _S682 = pl_4 * pl_4;

#line 2146
                        uc_1 = _S682 / (_S682 + _S681 * _S681);

#line 2146
                    }
                    float3 le_5 = float3(kernelContext_62->emitters_0[e_4 + 9U], kernelContext_62->emitters_0[e_4 + 10U], kernelContext_62->emitters_0[e_4 + 11U]);

#line 2147
                    thread Surface_0 _S683 = surf_3;

#line 2147
                    Lobes_0 _S684 = evalLobes_0(&_S683, woL_7, wiL_7, kernelContext_62);
                    thread Lobes_0 l_5 = _S684;
                    float3 _S685 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2149
                    (&l_5)->diffuse_0 = _S685;

#line 2149
                    float3 _S686 = float3(pl_4) ;
                    float3 cd_3 = thr_3 * _S685 * le_5 / _S686 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_3 * (&l_5)->specular_1 * le_5 / _S686 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    if(_S679)
                    {

#line 2152
                        float3 _S687 = volTr_0(p_20, wi_11, _S677, &rng_9, kernelContext_62);

#line 2152
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, (cd_3 + cs_3) * _S687, cd_3 * _S687, cs_3 * _S687, kernelContext_62);

#line 2152
                    }

#line 2157
                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S678)
                        {

#line 2161
                            us_0 = 0.0f;

#line 2161
                        }
                        else
                        {

#line 2161
                            us_0 = vv_2;

#line 2161
                        }

#line 2161
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2161
                        float3 _S688 = float3(cosi_6) ;
                        float3 _S689 = cd_3 / _S688;

#line 2162
                        float3 _S690 = cs_3 / _S688;

#line 2162
                        if(_S678)
                        {

#line 2162
                            _S493 = 0.0f;

#line 2162
                        }
                        else
                        {

#line 2162
                            _S493 = 1.0f;

#line 2162
                        }

#line 2162
                        if(_S678)
                        {

#line 2162
                            _S674 = 0.0f;

#line 2162
                        }
                        else
                        {

#line 2162
                            _S674 = cosi_6;

#line 2162
                        }

#line 2162
                        addSlot_0(pixel_8, 3U, _S689, _S690, wi_11, _S493, _S674, kernelContext_62);

#line 2157
                    }

#line 2141
                }

#line 2137
            }

#line 2119
        }

#line 2168
        if(chooseEnv_0)
        {
            float e1_2 = Rng_next_0(&rng_9);
            float e2_2 = Rng_next_0(&rng_9);
            float e3_1 = Rng_next_0(&rng_9);
            float e4_0 = Rng_next_0(&rng_9);
            thread float pdfE_1;
            thread float3 leE_1;

#line 2175
            float3 _S691 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_1, &leE_1, kernelContext_62);

            float cosi_7 = dot(n_15, _S691);
            if(pdfE_1 > 0.0f)
            {

#line 2178
                _S655 = cosi_7 > 0.0f;

#line 2178
            }
            else
            {

#line 2178
                _S655 = false;

#line 2178
            }

#line 2178
            if(_S655)
            {

#line 2178
                bool _S692 = occluded_0(p_20, _S691, 1.00000001504746622e+30f, kernelContext_62);


                if(alive_0)
                {

#line 2181
                    track_0 = depth_8 == 0U;

#line 2181
                }
                else
                {

#line 2181
                    track_0 = false;

#line 2181
                }
                bool _S693 = !_S692;

#line 2182
                if(_S693)
                {

#line 2182
                    ok_0 = true;

#line 2182
                }
                else
                {

#line 2182
                    ok_0 = track_0;

#line 2182
                }

#line 2182
                if(ok_0)
                {
                    float pl_5 = vv_0 * pdfE_1;
                    float3 wiL_8 = float3(dot(_S691, T_2), dot(_S691, B_2), cosi_7);

#line 2185
                    thread Surface_0 _S694 = surf_3;

#line 2185
                    float _S695 = reflectivePdf_0(&_S694, woL_7, wiL_8);

                    if(nrcCut_0)
                    {

#line 2187
                        uc_1 = 1.0f;

#line 2187
                    }
                    else
                    {

#line 2187
                        float _S696 = pl_5 * pl_5;

#line 2187
                        uc_1 = _S696 / (_S696 + _S695 * _S695);

#line 2187
                    }

#line 2187
                    thread Surface_0 _S697 = surf_3;

#line 2187
                    Lobes_0 _S698 = evalLobes_0(&_S697, woL_7, wiL_8, kernelContext_62);
                    thread Lobes_0 l_6 = _S698;
                    float3 _S699 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2189
                    (&l_6)->diffuse_0 = _S699;

#line 2189
                    float3 _S700 = float3(pl_5) ;
                    float3 cd_4 = thr_3 * _S699 * leE_1 / _S700 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_3 * (&l_6)->specular_1 * leE_1 / _S700 * float3(uc_1)  * float3(neeSurfaceScale_0) ;
                    if(_S693)
                    {

#line 2192
                        float3 _S701 = volTr_0(p_20, _S691, 1.00000001504746622e+30f, &rng_9, kernelContext_62);

#line 2192
                        Parts_addLight_0(&st_2->parts_0, depth_8, cls_6, (cd_4 + cs_4) * _S701, cd_4 * _S701, cs_4 * _S701, kernelContext_62);

#line 2192
                    }

#line 2197
                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S692)
                        {

#line 2201
                            us_0 = 0.0f;

#line 2201
                        }
                        else
                        {

#line 2201
                            us_0 = vv_3;

#line 2201
                        }

#line 2201
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_62->params_0[int(41)] == 0U)
                        {

#line 2202
                            float3 _S702 = float3(cosi_7) ;
                            float3 _S703 = cd_4 / _S702;

#line 2203
                            float3 _S704 = cs_4 / _S702;

#line 2203
                            if(_S692)
                            {

#line 2203
                                _S493 = 0.0f;

#line 2203
                            }
                            else
                            {

#line 2203
                                _S493 = 1.0f;

#line 2203
                            }

#line 2203
                            if(_S692)
                            {

#line 2203
                                _S674 = 0.0f;

#line 2203
                            }
                            else
                            {

#line 2203
                                _S674 = cosi_7;

#line 2203
                            }

#line 2203
                            addSlot_0(pixel_8, 3U, _S703, _S704, _S691, _S493, _S674, kernelContext_62);

#line 2202
                        }

#line 2197
                    }

#line 2182
                }

#line 2178
            }

#line 2168
        }

#line 2209
        if(nrcCut_0)
        {

            float3 _S705 = thr_3 * albedo_6 * float3((1.0f - fSel_2)) ;

#line 2212
            float3 _S706 = nrcQuery_0(p_20, n_15, kernelContext_62);

#line 2212
            Parts_add_0(&st_2->parts_0, depth_8, cls_6, _S705 * _S706, kernelContext_62);

#line 2212
            alive_0 = false;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_9);
        float u1_5 = Rng_next_0(&rng_9);
        float u2_5 = Rng_next_0(&rng_9);
        float u3_1 = Rng_next_0(&rng_9);

#line 2228
        if(sssCompiled_0)
        {

#line 2228
            _S655 = pSssBranch_0 > 0.0f;

#line 2228
        }
        else
        {

#line 2228
            _S655 = false;

#line 2228
        }

#line 2228
        float3 wiL_9;

#line 2228
        float3 w_12;

#line 2228
        if(_S655)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S707 = pBase_0 * (1.0f - metallic_2);

#line 2236
            float pTrans_0 = _S707 * transmission_3;
            float pSpec_0 = _S707 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_11 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_0 = dot(woL_7, h_11);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_11 - woL_7;
                float _S708 = wiL_10.z;
                float3 _S709 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S708, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2245
                ok_0 = _S708 > 0.0f;

#line 2245
                lobeCls_0 = 1U;

#line 2245
                track_0 = false;

#line 2245
                wiL_9 = wiL_10;

#line 2245
                w_12 = _S709;

#line 2239
            }
            else
            {

#line 2247
                float _S710 = pCoat_0 + pSheen_0;

#line 2247
                if(uLobe_0 < _S710)
                {
                    float3 wiL_11 = cosineLocal_0(u1_5, u2_5);

                    float _S711 = wiL_11.z;

#line 2251
                    float3 _S712 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S711, normalize(woL_7 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S711 * (&surf_3)->sheenP_0)) ;

#line 2251
                    ok_0 = true;

#line 2251
                    lobeCls_0 = 1U;

#line 2251
                    track_0 = false;

#line 2251
                    wiL_9 = wiL_11;

#line 2251
                    w_12 = _S712;

#line 2247
                }
                else
                {



                    float _S713 = _S710 + pMetal_0;

#line 2253
                    if(uLobe_0 < _S713)
                    {
                        float3 h_12 = sampleVndf_0(woL_7, _S595, u1_5, u2_5);
                        float woh_1 = dot(woL_7, h_12);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_12 - woL_7;
                        float _S714 = wiL_12.z;

#line 2258
                        bool _S715 = _S714 > 0.0f;
                        float3 _S716 = schlick_0(albedo_6, woh_1);

#line 2259
                        float _S717 = woL_7.z;

#line 2259
                        thread Surface_0 _S718 = surf_3;

#line 2259
                        float3 _S719 = multiscatterFactor_0(&_S718, _S717, kernelContext_62);

#line 2259
                        float3 _S720 = _S716 * _S719 * float3(G1_0(max(_S714, 0.0f), _S595)) ;

#line 2259
                        ok_0 = _S715;

#line 2259
                        lobeCls_0 = 1U;

#line 2259
                        track_0 = false;

#line 2259
                        wiL_9 = wiL_12;

#line 2259
                        w_12 = _S720;

#line 2253
                    }
                    else
                    {

#line 2261
                        float _S721 = _S713 + pTrans_0;

#line 2261
                        if(uLobe_0 < _S721)
                        {
                            float3 h_13 = sampleVndf_0(woL_7, _S595, u1_5, u2_5);
                            float woh_2 = dot(woL_7, h_13);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_13 - woL_7;
                                float _S722 = wiL_13.z;
                                float3 _S723 = float3((G1_0(max(_S722, 0.0f), _S595) * (&surf_3)->tComp_0)) ;

#line 2269
                                ok_0 = _S722 > 0.0f;

#line 2269
                                lobeCls_0 = 1U;

#line 2269
                                track_0 = false;

#line 2269
                                wiL_9 = wiL_13;

#line 2269
                                w_12 = _S723;

#line 2265
                            }
                            else
                            {

#line 2273
                                float r_9 = 1.0f / eta_2;
                                float k_9 = 1.0f - r_9 * r_9 * (1.0f - woh_2 * woh_2);

#line 2274
                                float3 _S724 = float3(r_9) ;
                                float3 wiL_14 = - woL_7 * _S724 + float3((r_9 * woh_2 - sqrt(max(k_9, 0.0f))))  * h_13;
                                float _S725 = wiL_14.z;

#line 2276
                                if(_S725 < 0.0f)
                                {

#line 2276
                                    ok_0 = k_9 > 0.0f;

#line 2276
                                }
                                else
                                {

#line 2276
                                    ok_0 = false;

#line 2276
                                }


                                float3 _S726 = albedo_6 * float3(G1_0(max(- _S725, 0.0f), _S595))  * _S724 * _S724 * float3((&surf_3)->tComp_0) ;

#line 2279
                                lobeCls_0 = 2U;

#line 2279
                                track_0 = true;

#line 2279
                                wiL_9 = wiL_14;

#line 2279
                                w_12 = _S726;

#line 2265
                            }

#line 2261
                        }
                        else
                        {

#line 2282
                            if(uLobe_0 < (_S721 + pSpec_0))
                            {
                                float3 h_14 = sampleVndf_0(woL_7, _S595, u1_5, u2_5);
                                float woh_3 = dot(woL_7, h_14);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_14 - woL_7;
                                float _S727 = wiL_15.z;
                                float3 _S728 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S727, 0.0f), _S595))) ;

#line 2288
                                ok_0 = _S727 > 0.0f;

#line 2288
                                lobeCls_0 = 1U;

#line 2288
                                wiL_9 = wiL_15;

#line 2288
                                w_12 = _S728;

#line 2282
                            }
                            else
                            {

#line 2292
                                float3 _S729 = cosineLocal_0(u1_5, u2_5);

#line 2292
                                ok_0 = true;

#line 2292
                                lobeCls_0 = 0U;

#line 2292
                                wiL_9 = _S729;

#line 2292
                                w_12 = albedo_6;

#line 2282
                            }

#line 2282
                            track_0 = false;

#line 2261
                        }

#line 2253
                    }

#line 2247
                }

#line 2239
            }

#line 2228
        }
        else
        {

#line 2299
            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2299
                float _S730 = Rng_next_0(&rng_9);

#line 2299
                uc_1 = _S730;

#line 2299
            }
            else
            {

#line 2299
                uc_1 = 1.0f;

#line 2299
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2300
                float _S731 = Rng_next_0(&rng_9);

#line 2300
                us_0 = _S731;

#line 2300
            }
            else
            {

#line 2300
                us_0 = 1.0f;

#line 2300
            }
            if(uc_1 < ((&surf_3)->coatP_0))
            {
                float3 h_15 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_4 = dot(woL_7, h_15);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_15 - woL_7;
                float _S732 = wiL_16.z;
                float3 _S733 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S732, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2307
                ok_0 = _S732 > 0.0f;

#line 2307
                lobeCls_0 = 1U;

#line 2307
                track_0 = false;

#line 2307
                wiL_9 = wiL_16;

#line 2307
                w_12 = _S733;

#line 2301
            }
            else
            {

#line 2309
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_5, u2_5);

                    float _S734 = wiL_17.z;

#line 2314
                    float3 _S735 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S734, normalize(woL_7 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S734 * (&surf_3)->sheenP_0)) ;

#line 2314
                    ok_0 = true;

#line 2314
                    lobeCls_0 = 1U;

#line 2314
                    track_0 = false;

#line 2314
                    wiL_9 = wiL_17;

#line 2314
                    w_12 = _S735;

#line 2309
                }
                else
                {

#line 2316
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_16 = sampleVndf_0(woL_7, _S595, u1_5, u2_5);
                        float woh_5 = dot(woL_7, h_16);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_16 - woL_7;
                        float _S736 = wiL_18.z;

#line 2321
                        bool _S737 = _S736 > 0.0f;
                        float3 _S738 = schlick_0(albedo_6, woh_5);

#line 2322
                        float _S739 = woL_7.z;

#line 2322
                        thread Surface_0 _S740 = surf_3;

#line 2322
                        float3 _S741 = multiscatterFactor_0(&_S740, _S739, kernelContext_62);

#line 2322
                        float3 _S742 = _S738 * _S741 * float3(G1_0(max(_S736, 0.0f), _S595)) ;

#line 2322
                        ok_0 = _S737;

#line 2322
                        lobeCls_0 = 1U;

#line 2322
                        track_0 = false;

#line 2322
                        wiL_9 = wiL_18;

#line 2322
                        w_12 = _S742;

#line 2316
                    }
                    else
                    {

#line 2324
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_17 = sampleVndf_0(woL_7, _S595, u1_5, u2_5);
                            float woh_6 = dot(woL_7, h_17);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_17 - woL_7;
                                float _S743 = wiL_19.z;
                                float3 _S744 = float3((G1_0(max(_S743, 0.0f), _S595) * (&surf_3)->tComp_0)) ;

#line 2332
                                ok_0 = _S743 > 0.0f;

#line 2332
                                lobeCls_0 = 1U;

#line 2332
                                track_0 = false;

#line 2332
                                wiL_9 = wiL_19;

#line 2332
                                w_12 = _S744;

#line 2328
                            }
                            else
                            {

#line 2336
                                float r_10 = 1.0f / eta_2;
                                float k_10 = 1.0f - r_10 * r_10 * (1.0f - woh_6 * woh_6);

#line 2337
                                float3 _S745 = float3(r_10) ;
                                float3 wiL_20 = - woL_7 * _S745 + float3((r_10 * woh_6 - sqrt(max(k_10, 0.0f))))  * h_17;
                                float _S746 = wiL_20.z;

#line 2339
                                if(_S746 < 0.0f)
                                {

#line 2339
                                    ok_0 = k_10 > 0.0f;

#line 2339
                                }
                                else
                                {

#line 2339
                                    ok_0 = false;

#line 2339
                                }



                                float3 _S747 = albedo_6 * float3(G1_0(max(- _S746, 0.0f), _S595))  * _S745 * _S745 * float3((&surf_3)->tComp_0) ;

#line 2343
                                lobeCls_0 = 2U;

#line 2343
                                track_0 = true;

#line 2343
                                wiL_9 = wiL_20;

#line 2343
                                w_12 = _S747;

#line 2328
                            }

#line 2324
                        }
                        else
                        {

#line 2346
                            if(u3_1 < fSel_2)
                            {
                                float3 h_18 = sampleVndf_0(woL_7, _S595, u1_5, u2_5);
                                float woh_7 = dot(woL_7, h_18);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_18 - woL_7;
                                float _S748 = wiL_21.z;
                                float3 _S749 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S748, 0.0f), _S595))) ;

#line 2352
                                ok_0 = _S748 > 0.0f;

#line 2352
                                lobeCls_0 = 1U;

#line 2352
                                wiL_9 = wiL_21;

#line 2352
                                w_12 = _S749;

#line 2346
                            }
                            else
                            {

#line 2356
                                float3 _S750 = cosineLocal_0(u1_5, u2_5);

#line 2356
                                ok_0 = true;

#line 2356
                                lobeCls_0 = 0U;

#line 2356
                                wiL_9 = _S750;

#line 2356
                                w_12 = albedo_6;

#line 2346
                            }

#line 2346
                            track_0 = false;

#line 2324
                        }

#line 2316
                    }

#line 2309
                }

#line 2301
            }

#line 2228
        }

#line 2361
        if(!ok_0)
        {

#line 2361
            alive_0 = false;
            break;
        }

#line 2362
        uint cls_7;
        if(depth_8 == 0U)
        {

#line 2363
            cls_7 = lobeCls_0;

#line 2363
        }
        else
        {

#line 2363
            cls_7 = cls_6;

#line 2363
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2366
            uc_1 = 0.0f;

#line 2366
        }
        else
        {

#line 2366
            thread Surface_0 _S751 = surf_3;

#line 2366
            float _S752 = reflectivePdf_0(&_S751, woL_7, wiL_9);

#line 2366
            uc_1 = _S752;

#line 2366
        }

#line 2366
        st_2->qPrev_0 = uc_1;
        st_2->prevInst_0 = _S645;

        float3 dir_3 = normalize(float3(wiL_9.x)  * T_2 + float3(wiL_9.y)  * B_2 + float3(wiL_9.z)  * n_15);

        float side_0 = dot(dir_3, ng_2);
        if(track_0)
        {

#line 2372
            _S656 = side_0 >= 0.0f;

#line 2372
        }
        else
        {

#line 2372
            _S656 = side_0 <= 0.0f;

#line 2372
        }

#line 2372
        if(_S656)
        {

#line 2372
            dir_2 = dir_3;

#line 2372
            cls_6 = cls_7;

#line 2372
            alive_0 = false;
            break;
        }

#line 2373
        float3 _S753;
        if(side_0 > 0.0f)
        {

#line 2374
            _S753 = p_20;

#line 2374
        }
        else
        {

#line 2374
            _S753 = hit_2 - ng_2 * _S546;

#line 2374
        }
        thr_3 = thr_3 * w_12;

        if(depth_8 >= (kernelContext_62->params_0)[int(82)])
        {
            float pr_2 = clamp(max(thr_3.x, max(thr_3.y, thr_3.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S754 = Rng_next_0(&rng_9);

#line 2380
            if(_S754 > pr_2)
            {

#line 2380
                dir_2 = dir_3;

#line 2380
                cls_6 = cls_7;

#line 2380
                alive_0 = false;

#line 2380
                org_1 = _S753;
                break;
            }

#line 2382
            thr_3 = thr_3 / float3(pr_2) ;

#line 2377
        }

#line 1625
        uint _S755 = once_0 + 1U;

#line 1625
        dir_2 = dir_3;

#line 1625
        cls_6 = cls_7;

#line 1625
        chan_2 = chan_1;

#line 1625
        once_0 = _S755;

#line 1625
        org_1 = _S753;

#line 1625
    }

#line 2385
    st_2->rng_0 = (&rng_9)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_3;
    st_2->cls_0 = cls_6;
    st_2->chan_0 = chan_1;
    if(depth_8 == 0U)
    {

#line 2391
        _S490 = st_2->gi_0;

#line 2391
    }
    else
    {

#line 2391
        _S490 = false;

#line 2391
    }

#line 2391
    if(_S490)
    {

        uint so_2 = restirScratch_0(pixel_8);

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
            *(kernelContext_62->restir_0+(so_2 + 15U + k_8)) = thr_3[k_8];
            *(kernelContext_62->restir_0+(so_2 + 18U + k_8)) = (&st_2->parts_0)->total_0[k_8];

#line 2395
            k_8 = k_8 + 1U;

#line 2395
        }

#line 2400
        *(kernelContext_62->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2391
    }

#line 2402
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_4, uint p_21, float v_7, KernelContext_0 thread* kernelContext_63)
{

#line 27
    uint _S756 = pathCount_0(kernelContext_63);

#line 27
    *(kernelContext_63->state_0+(f_4 * _S756 + p_21)) = (as_type<uint>((v_7)));

#line 27
    return;
}


#line 29
void put3_0(uint f_5, uint p_22, float3 v_8, KernelContext_0 thread* kernelContext_64)
{

#line 29
    putF_0(f_5, p_22, v_8.x, kernelContext_64);

#line 29
    putF_0(f_5 + 1U, p_22, v_8.y, kernelContext_64);

#line 29
    putF_0(f_5 + 2U, p_22, v_8.z, kernelContext_64);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_16, uint p_23, KernelContext_0 thread* kernelContext_65)
{

#line 35
    uint _S757 = pathCount_0(kernelContext_65);

#line 35
    put3_0(0U, p_23, s_16->org_0, kernelContext_65);

#line 35
    put3_0(3U, p_23, s_16->dir_0, kernelContext_65);

#line 35
    put3_0(6U, p_23, s_16->thr_0, kernelContext_65);

#line 41
    *(kernelContext_65->state_0+(9U * _S757 + p_23)) = s_16->rng_0;
    uint device* _S758 = kernelContext_65->state_0+(10U * _S757 + p_23);

#line 42
    uint _S759 = (s_16->cls_0) | (uint(s_16->chan_0 + int(1)) << 2U);

#line 42
    uint _S760;

#line 42
    if(s_16->misPrev_0)
    {

#line 42
        _S760 = 16U;

#line 42
    }
    else
    {

#line 42
        _S760 = 0U;

#line 42
    }

#line 42
    uint _S761 = _S759 | _S760;

#line 42
    if(s_16->restir_1)
    {

#line 42
        _S760 = 32U;

#line 42
    }
    else
    {

#line 42
        _S760 = 0U;

#line 42
    }

#line 42
    uint _S762 = _S761 | _S760;

#line 42
    if(s_16->gi_0)
    {

#line 42
        _S760 = 64U;

#line 42
    }
    else
    {

#line 42
        _S760 = 0U;

#line 42
    }

#line 42
    *_S758 = (_S762 | _S760) | ((s_16->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_23, s_16->pathLen_0, kernelContext_65);

#line 42
    putF_0(12U, p_23, s_16->qPrev_0, kernelContext_65);

#line 42
    put3_0(13U, p_23, (&s_16->parts_0)->total_0, kernelContext_65);



    if(kernelContext_65->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_23, (&s_16->parts_0)->directDiffuse_0, kernelContext_65);

#line 46
        put3_0(19U, p_23, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_65);

#line 46
        put3_0(22U, p_23, (&s_16->parts_0)->specular_0, kernelContext_65);

#line 46
        put3_0(25U, p_23, (&s_16->parts_0)->transmission_0, kernelContext_65);

#line 46
        put3_0(28U, p_23, (&s_16->parts_0)->emission_0, kernelContext_65);

#line 46
        putF_0(31U, p_23, s_16->visLit_0, kernelContext_65);

#line 46
        putF_0(32U, p_23, s_16->visTotal_0, kernelContext_65);

#line 46
    }

#line 56
    return;
}


#line 2426 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_66)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_66->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_66->restir_0+so_3);
    float m_1 = *(kernelContext_66->restir_0+(so_3 + 1U)) + 1.0f;
    float _S763 = *(kernelContext_66->restir_0+(so_3 + 2U));
    float3 _S764 = float3(*(kernelContext_66->restir_0+(so_3 + 3U)), *(kernelContext_66->restir_0+(so_3 + 4U)), *(kernelContext_66->restir_0+(so_3 + 5U)));
    float3 _S765 = float3(*(kernelContext_66->restir_0+(so_3 + 6U)), *(kernelContext_66->restir_0+(so_3 + 7U)), *(kernelContext_66->restir_0+(so_3 + 8U)));
    float3 _S766 = float3(*(kernelContext_66->restir_0+(so_3 + 9U)), *(kernelContext_66->restir_0+(so_3 + 10U)), *(kernelContext_66->restir_0+(so_3 + 11U)));
    float3 _S767 = float3(*(kernelContext_66->restir_0+(so_3 + 12U)), *(kernelContext_66->restir_0+(so_3 + 13U)), *(kernelContext_66->restir_0+(so_3 + 14U)));
    float _S768 = *(kernelContext_66->restir_0+(so_3 + 15U));

#line 2437
    float _S769 = *(kernelContext_66->restir_0+(so_3 + 16U));

#line 2437
    float _S770 = *(kernelContext_66->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_66->restir_0+(so_3 + 18U)), *(kernelContext_66->restir_0+(so_3 + 19U)), *(kernelContext_66->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_66->restir_0+(so_3 + 21U));

#line 2439
    bool own_0;
    if((as_type<uint>((*(kernelContext_66->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2440
        own_0 = qPrev_1 > 0.0f;

#line 2440
    }
    else
    {

#line 2440
        own_0 = false;

#line 2440
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2441
    float pSel_2;

#line 2441
    float wsum_6;

#line 2441
    float W_1;

#line 2441
    float3 lSel_2;

#line 2441
    float3 cSel_2;

#line 2441
    float3 xSel_2;

#line 2441
    float3 nSel_2;

#line 2441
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
            (&r_11)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_66->params_0[int(6)] * 2246822507U + 4660U + kernelContext_66->params_0[int(43)] * 1759714724U)));
            float _S771 = Rng_next_0(&r_11);

#line 2453
            if((_S771 * wsum_7) < wOwn_0)
            {


                float3 _S772 = float3(*(kernelContext_66->restir_0+(co_3 + 16U)), *(kernelContext_66->restir_0+(co_3 + 17U)), *(kernelContext_66->restir_0+(co_3 + 18U)));
                float3 _S773 = float3(*(kernelContext_66->restir_0+(co_3 + 19U)), *(kernelContext_66->restir_0+(co_3 + 20U)), *(kernelContext_66->restir_0+(co_3 + 21U)));
                if(_S768 > 9.9999997473787516e-05f)
                {

#line 2459
                    pSel_2 = giTotal_0.x / _S768;

#line 2459
                }
                else
                {

#line 2459
                    pSel_2 = 0.0f;

#line 2459
                }

#line 2459
                if(_S769 > 9.9999997473787516e-05f)
                {

#line 2459
                    wsum_6 = giTotal_0.y / _S769;

#line 2459
                }
                else
                {

#line 2459
                    wsum_6 = 0.0f;

#line 2459
                }

#line 2459
                if(_S770 > 9.9999997473787516e-05f)
                {

#line 2459
                    W_1 = giTotal_0.z / _S770;

#line 2459
                }
                else
                {

#line 2459
                    W_1 = 0.0f;

#line 2459
                }

#line 2459
                float3 _S774 = float3(pSel_2, wsum_6, W_1);

#line 2459
                pSel_2 = pOwn_0;

#line 2459
                lSel_2 = _S774;

#line 2459
                cSel_2 = cOwn_0;

#line 2459
                xSel_2 = _S772;

#line 2459
                nSel_2 = _S773;

#line 2453
            }
            else
            {

#line 2453
                pSel_2 = _S763;

#line 2453
                lSel_2 = _S767;

#line 2453
                cSel_2 = _S764;

#line 2453
                xSel_2 = _S765;

#line 2453
                nSel_2 = _S766;

#line 2453
            }

#line 2453
            wsum_6 = wsum_7;

#line 2447
        }
        else
        {

#line 2447
            pSel_2 = _S763;

#line 2447
            lSel_2 = _S767;

#line 2447
            cSel_2 = _S764;

#line 2447
            xSel_2 = _S765;

#line 2447
            nSel_2 = _S766;

#line 2447
            wsum_6 = wsum_5;

#line 2447
        }

#line 2447
        result_0 = d0_0;

#line 2443
    }
    else
    {

#line 2464
        float3 result_1 = d0_0 + giTotal_0;

#line 2464
        pSel_2 = _S763;

#line 2464
        lSel_2 = _S767;

#line 2464
        cSel_2 = _S764;

#line 2464
        xSel_2 = _S765;

#line 2464
        nSel_2 = _S766;

#line 2464
        wsum_6 = wsum_5;

#line 2464
        result_0 = result_1;

#line 2443
    }

#line 2469
    if(pSel_2 > 0.0f)
    {

#line 2469
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2469
    }
    else
    {

#line 2469
        W_1 = 0.0f;

#line 2469
    }
    if(!isfinite(W_1))
    {

#line 2470
        own_0 = true;

#line 2470
    }
    else
    {

#line 2470
        own_0 = W_1 < 0.0f;

#line 2470
    }

#line 2470
    if(own_0)
    {

#line 2470
        own_0 = true;

#line 2470
    }
    else
    {

#line 2470
        own_0 = any(isnan(lSel_2));

#line 2470
    }

#line 2470
    if(own_0)
    {

#line 2470
        own_0 = true;

#line 2470
    }
    else
    {

#line 2470
        own_0 = any(isinf(lSel_2));

#line 2470
    }

#line 2470
    if(own_0)
    {


        float3 _S775 = float3(0.0f) ;

#line 2474
        W_1 = 0.0f;

#line 2474
        lSel_2 = _S775;

#line 2474
        pSel_2 = 0.0f;

#line 2470
    }

#line 2476
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2476
    uint k_11 = 0U;
    for(;;)
    {

#line 2477
        if(k_11 < 3U)
        {
        }
        else
        {

#line 2477
            break;
        }
        *(kernelContext_66->restir_0+(co_3 + 16U + k_11)) = xSel_2[k_11];
        *(kernelContext_66->restir_0+(co_3 + 19U + k_11)) = nSel_2[k_11];
        *(kernelContext_66->restir_0+(co_3 + 22U + k_11)) = lSel_2[k_11];

#line 2477
        k_11 = k_11 + 1U;

#line 2477
    }

#line 2483
    *(kernelContext_66->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_66->restir_0+(co_3 + 26U)) = m_1;
    float device* _S776 = kernelContext_66->restir_0+(co_3 + 27U);

#line 2485
    if(pSel_2 > 0.0f)
    {

#line 2485
        k_11 = 1U;

#line 2485
    }
    else
    {

#line 2485
        k_11 = 0U;

#line 2485
    }

#line 2485
    *_S776 = (as_type<float>((k_11)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_10, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_67)
{

#line 2491
    Parts_0 _S777 = st_3->parts_0;

#line 2491
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2494
        visLit_1 = st_3->visLit_0;

#line 2494
    }
    else
    {

#line 2494
        visLit_1 = 0.0f;

#line 2494
    }

#line 2494
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2495
        visTotal_1 = st_3->visTotal_0;

#line 2495
    }
    else
    {

#line 2495
        visTotal_1 = 0.0f;

#line 2495
    }

#line 2495
    float3 _S778 = (&st_3->parts_0)->total_0;

#line 2495
    bool _S779;

    if(restirCompiled_0)
    {

#line 2497
        _S779 = st_3->gi_0;

#line 2497
    }
    else
    {

#line 2497
        _S779 = false;

#line 2497
    }

#line 2497
    float3 radiance_0;

#line 2497
    if(_S779)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2502
            *(kernelContext_67->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2501
        }

#line 2501
        float3 _S780 = giFinish_0(_S778, pixel_10, kernelContext_67);

#line 2501
        radiance_0 = _S780;

#line 2497
    }
    else
    {

#line 2497
        radiance_0 = _S778;

#line 2497
    }

#line 2505
    if(any(isnan(radiance_0)))
    {

#line 2505
        _S779 = true;

#line 2505
    }
    else
    {

#line 2505
        _S779 = any(isinf(radiance_0));

#line 2505
    }

#line 2505
    Parts_0 parts_3;

#line 2505
    if(_S779)
    {
        float3 _S781 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2508
            (&parts_3)->total_0 = _S781;

#line 2508
            (&parts_3)->directDiffuse_0 = _S781;

#line 2508
            (&parts_3)->indirectDiffuse_0 = _S781;

#line 2508
            (&parts_3)->specular_0 = _S781;

#line 2508
            (&parts_3)->transmission_0 = _S781;

#line 2508
            (&parts_3)->emission_0 = _S781;

#line 2508
            visLit_1 = 0.0f;

#line 2508
            visTotal_1 = 0.0f;

#line 2508
        }
        else
        {

#line 2508
            parts_3 = _S777;

#line 2508
        }

#line 2508
        radiance_0 = _S781;

#line 2505
    }
    else
    {

#line 2505
        parts_3 = _S777;

#line 2505
    }

#line 2516
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_67->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S782 = 3U * pixel_10;

#line 2520
        float device* _S783 = kernelContext_67->pixelStats_0+_S782;

#line 2520
        *_S783 = *_S783 + 1.0f;
        float device* _S784 = kernelContext_67->pixelStats_0+(_S782 + 1U);

#line 2521
        *_S784 = *_S784 + l_7;
        float device* _S785 = kernelContext_67->pixelStats_0+(_S782 + 2U);

#line 2522
        *_S785 = *_S785 + l_7 * l_7;

#line 2517
    }

#line 2525
    if(lightingCompiled_0)
    {

#line 2525
        _S779 = kernelContext_67->params_0[int(28)] != 0U;

#line 2525
    }
    else
    {

#line 2525
        _S779 = false;

#line 2525
    }

#line 2525
    if(_S779)
    {
        uint lo_1 = 65U * pixel_10;

#line 2493
        Parts_0 _S786 = parts_3;

#line 2528
        float3 _S787 = float3(0.0f) ;

#line 2528
        if(any((parts_3.directDiffuse_0) != _S787))
        {
            float device* _S788 = kernelContext_67->lighting_0+lo_1;

#line 2530
            *_S788 = *_S788 + _S786.directDiffuse_0.x;
            float device* _S789 = kernelContext_67->lighting_0+(lo_1 + 1U);

#line 2531
            *_S789 = *_S789 + _S786.directDiffuse_0.y;
            float device* _S790 = kernelContext_67->lighting_0+(lo_1 + 2U);

#line 2532
            *_S790 = *_S790 + _S786.directDiffuse_0.z;

#line 2528
        }

#line 2493
        Parts_0 _S791 = parts_3;

#line 2534
        if(any((parts_3.indirectDiffuse_0) != _S787))
        {
            float device* _S792 = kernelContext_67->lighting_0+(lo_1 + 3U);

#line 2536
            *_S792 = *_S792 + _S791.indirectDiffuse_0.x;
            float device* _S793 = kernelContext_67->lighting_0+(lo_1 + 4U);

#line 2537
            *_S793 = *_S793 + _S791.indirectDiffuse_0.y;
            float device* _S794 = kernelContext_67->lighting_0+(lo_1 + 5U);

#line 2538
            *_S794 = *_S794 + _S791.indirectDiffuse_0.z;

#line 2534
        }

#line 2493
        Parts_0 _S795 = parts_3;

#line 2540
        if(any((parts_3.specular_0) != _S787))
        {
            float device* _S796 = kernelContext_67->lighting_0+(lo_1 + 6U);

#line 2542
            *_S796 = *_S796 + _S795.specular_0.x;
            float device* _S797 = kernelContext_67->lighting_0+(lo_1 + 7U);

#line 2543
            *_S797 = *_S797 + _S795.specular_0.y;
            float device* _S798 = kernelContext_67->lighting_0+(lo_1 + 8U);

#line 2544
            *_S798 = *_S798 + _S795.specular_0.z;

#line 2540
        }

#line 2493
        Parts_0 _S799 = parts_3;

#line 2546
        if(any((parts_3.transmission_0) != _S787))
        {
            float device* _S800 = kernelContext_67->lighting_0+(lo_1 + 9U);

#line 2548
            *_S800 = *_S800 + _S799.transmission_0.x;
            float device* _S801 = kernelContext_67->lighting_0+(lo_1 + 10U);

#line 2549
            *_S801 = *_S801 + _S799.transmission_0.y;
            float device* _S802 = kernelContext_67->lighting_0+(lo_1 + 11U);

#line 2550
            *_S802 = *_S802 + _S799.transmission_0.z;

#line 2546
        }

#line 2493
        Parts_0 _S803 = parts_3;

#line 2552
        if(any((parts_3.emission_0) != _S787))
        {
            float device* _S804 = kernelContext_67->lighting_0+(lo_1 + 12U);

#line 2554
            *_S804 = *_S804 + _S803.emission_0.x;
            float device* _S805 = kernelContext_67->lighting_0+(lo_1 + 13U);

#line 2555
            *_S805 = *_S805 + _S803.emission_0.y;
            float device* _S806 = kernelContext_67->lighting_0+(lo_1 + 14U);

#line 2556
            *_S806 = *_S806 + _S803.emission_0.z;

#line 2552
        }

#line 2558
        if(visLit_1 != 0.0f)
        {

#line 2559
            float device* _S807 = kernelContext_67->lighting_0+(lo_1 + 15U);

#line 2559
            *_S807 = *_S807 + visLit_1;

#line 2558
        }

        if(visTotal_1 != 0.0f)
        {

#line 2561
            float device* _S808 = kernelContext_67->lighting_0+(lo_1 + 16U);

#line 2561
            *_S808 = *_S808 + visTotal_1;

#line 2560
        }

#line 2525
    }

#line 2563
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_11, KernelContext_0 thread* kernelContext_68)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2568
    finishPathInto_0(st_4, pixel_11, &accRad_1, kernelContext_68);

    uint o_13 = 3U * pixel_11;
    float device* _S809 = kernelContext_68->accum_0+o_13;

#line 2571
    *_S809 = *_S809 + accRad_1.x;
    float device* _S810 = kernelContext_68->accum_0+(o_13 + 1U);

#line 2572
    *_S810 = *_S810 + accRad_1.y;
    float device* _S811 = kernelContext_68->accum_0+(o_13 + 2U);

#line 2573
    *_S811 = *_S811 + accRad_1.z;
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], uint device* lights_1 [[buffer(6)]], float device* restir_2 [[buffer(19)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], float device* emitCdf_1 [[buffer(10)]], float device* emitters_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], float device* lighting_1 [[buffer(17)]], uint device* queueOut_1 [[buffer(23)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 7
    thread KernelContext_0 kernelContext_69;

#line 7
    (&kernelContext_69)->params_0 = params_1;

#line 7
    (&kernelContext_69)->counts_0 = counts_1;

#line 7
    (&kernelContext_69)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_69)->state_0 = state_2;

#line 7
    (&kernelContext_69)->hits_0 = hits_1;

#line 7
    (&kernelContext_69)->lights_0 = lights_1;

#line 7
    (&kernelContext_69)->restir_0 = restir_2;

#line 7
    (&kernelContext_69)->scene_0 = scene_1;

#line 7
    (&kernelContext_69)->instances_0 = instances_1;

#line 7
    (&kernelContext_69)->materials_0 = materials_1;

#line 7
    (&kernelContext_69)->indices_0 = indices_1;

#line 7
    (&kernelContext_69)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_69)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_69)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_69)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_69)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_69)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_69)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_69)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_69)->positions_0 = positions_1;

#line 7
    (&kernelContext_69)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_69)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_69)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_69)->pixelStats_0 = pixelStats_1;

#line 7
    (&kernelContext_69)->accum_0 = accum_1;

    uint d_14 = params_1[int(30)];
    uint i_11 = tid_0.x;
    if(i_11 >= (*(counts_1+d_14)))
    {

#line 12
        return;
    }

#line 12
    uint _S812 = queuedPath_0(i_11, d_14, &kernelContext_69);

#line 12
    PathState_0 _S813 = loadPath_0(_S812, d_14, &kernelContext_69);

    thread PathState_0 st_5 = _S813;
    thread Hit_0 h_19;
    uint _S814 = 4U * _S812;

#line 16
    (&h_19)->hit_0 = (*((&kernelContext_69)->hits_0+_S814)) != 0U;
    (&h_19)->inst_4 = *((&kernelContext_69)->hits_0+(_S814 + 1U));
    (&h_19)->prim_2 = *((&kernelContext_69)->hits_0+(_S814 + 2U));
    (&h_19)->t_9 = (as_type<float>((*((&kernelContext_69)->hits_0+(_S814 + 3U)))));
    (&h_19)->bary_2 = float2(0.0f) ;
    (&h_19)->hasBary_0 = false;

#line 21
    thread Hit_0 _S815 = h_19;

#line 21
    bool _S816 = shadePath_0(&st_5, &_S815, d_14, _S812, &kernelContext_69);

#line 21
    bool _S817;
    if(_S816)
    {

#line 22
        _S817 = (d_14 + 1U) < ((&kernelContext_69)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S817 = false;

#line 22
    }

#line 22
    if(_S817)
    {

#line 22
        thread PathState_0 _S818 = st_5;

#line 22
        storePath_0(&_S818, _S812, &kernelContext_69);



        uint slot_4 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_69)->counts_0+(d_14 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_69)->queueOut_0+slot_4) = _S812;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S819 = st_5;

#line 22
        finishPath_0(&_S819, _S812, &kernelContext_69);

#line 22
    }

#line 31
    return;
}

