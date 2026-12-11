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


#line 35 "shaders/include/pt_core.slang"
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


#line 83 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 100
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 100
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 90
struct Rng_0
{
    uint state_1;
};


#line 93
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 95
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 522
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 655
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


#line 686
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 692
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 694
    float _S6 = float(h_0);

#line 694
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 695
    float _S8 = Rng_next_0(&rng_1);

#line 695
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 695
    float _S10 = pf_0(39U, kernelContext_2);

#line 695
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 696
    float _S12 = Rng_next_0(&rng_1);

#line 696
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 696
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 697
    float _S16 = pf_0(4U, kernelContext_2);

#line 697
    float3 focal_0 = _S15 * float3(_S16) ;

#line 697
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 698
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 699
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 700
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 702
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 706
        float st_0 = _S23 * _S22;

#line 706
        float _S24 = pf_0(9U, kernelContext_2);

#line 706
        float _S25 = pf_0(13U, kernelContext_2);

#line 706
        float _S26 = pf_0(17U, kernelContext_2);

#line 713
        float3 _S27 = float3(_S24, _S25, _S26);

#line 713
        float _S28 = pf_0(87U, kernelContext_2);

#line 713
        float _S29 = pf_0(91U, kernelContext_2);

#line 713
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 712
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 712
        float _S32 = pf_0(10U, kernelContext_2);

#line 712
        float _S33 = pf_0(14U, kernelContext_2);

#line 712
        float _S34 = pf_0(18U, kernelContext_2);

#line 718
        float3 _S35 = float3(_S32, _S33, _S34);

#line 718
        float _S36 = pf_0(88U, kernelContext_2);

#line 718
        float _S37 = pf_0(92U, kernelContext_2);

#line 718
        float _S38 = pf_0(96U, kernelContext_2);

#line 717
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 717
        float _S39 = pf_0(11U, kernelContext_2);

#line 717
        float _S40 = pf_0(15U, kernelContext_2);

#line 717
        float _S41 = pf_0(19U, kernelContext_2);

#line 723
        float3 _S42 = float3(_S39, _S40, _S41);

#line 723
        float _S43 = pf_0(89U, kernelContext_2);

#line 723
        float _S44 = pf_0(93U, kernelContext_2);

#line 723
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 704
    }
    else
    {

#line 704
        uint r_0 = 0U;

#line 735
        for(;;)
        {

#line 735
            if(r_0 < 3U)
            {
            }
            else
            {

#line 735
                break;
            }
            uint _S46 = 4U * r_0;

#line 737
            uint _S47 = 8U + _S46;

#line 737
            uint _S48 = 9U + _S46;

#line 737
            uint _S49 = 10U + _S46;

#line 737
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 735
            r_0 = r_0 + 1U;

#line 735
        }

#line 740
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 704
    }

#line 742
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

#line 754
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 2168
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2168
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2168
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


#line 66 "shaders/include/pt_core.slang"
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 58
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1001
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 1001
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1388
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_8->params_0[int(6)] & 1U);
    float _S75 = (as_type<float>((0U)));

#line 1391
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S75;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S75;
    return;
}


#line 102
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 104
    bool _S76;
    if(depth_2 > 0U)
    {

#line 105
        _S76 = limit_0 > 0.0f;

#line 105
    }
    else
    {

#line 105
        _S76 = false;

#line 105
    }

#line 105
    float3 _S77;

#line 105
    if(_S76)
    {
        float _S78 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S78 > limit_0)
        {

#line 108
            _S77 = c_0 * float3((limit_0 / _S78)) ;

#line 108
        }
        else
        {

#line 108
            _S77 = c_0;

#line 108
        }

#line 105
    }
    else
    {

#line 105
        _S77 = c_0;

#line 105
    }

#line 111
    return _S77;
}


#line 561
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 564
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 563
    }
    else
    {

#line 565
        if(cls_1 == 0U)
        {

#line 566
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 565
        }
        else
        {

#line 567
            if(cls_1 == 1U)
            {

#line 568
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 567
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 567
            }

#line 565
        }

#line 563
    }

#line 571
    return;
}


#line 532
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 532
    float3 _S79 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S79;
    if(lightingCompiled_0)
    {

#line 537
        Parts_file_0(this_2, depth_4, cls_2, _S79);

#line 536
    }

    return;
}


#line 324
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_1)), h_1 - 1U);
    return;
}


#line 317
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 257
float lum_0(float3 c_3)
{

#line 257
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 343
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 345
    thread uint j_2;

#line 345
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 345
    float3 _S80 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S81 = lum_0(_S80);

#line 347
    float _S82 = pf_0(26U, kernelContext_13);

#line 347
    return _S81 * _S82;
}


#line 334
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_5;

#line 336
    thread uint j_3;

#line 336
    envCoords_0(d_2, &i_5, &j_3, kernelContext_14);

#line 336
    float3 _S83 = envTexel_0(i_5, j_3, kernelContext_14);

    return _S83;
}


#line 130
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 144
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_15)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 128
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_16)
{

#line 128
    uint _S84 = 3U * v_2;

#line 128
    return float3(kernelContext_16->positions_0[_S84], kernelContext_16->positions_0[_S84 + 1U], kernelContext_16->positions_0[_S84 + 2U]);
}


#line 153
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_3)
{
    return float3(dot(xf_1->r0_0.xyz, p_3) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_3) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_3) + xf_1->r2_0.w);
}


#line 374
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 597
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_18)
{
    uint _S85 = instIdx_0 * 16U;

#line 599
    uint mi_0 = kernelContext_18->instances_0[_S85 + 2U] * 32U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 601
    bool _S86;
    if(tex_1 > 0U)
    {

#line 602
        _S86 = op_0 > 0.0f;

#line 602
    }
    else
    {

#line 602
        _S86 = false;

#line 602
    }

#line 602
    float op_1;

#line 602
    if(_S86)
    {
        uint tri_0 = kernelContext_18->instances_0[_S85 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_18->instances_0[_S85];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S87 = tri_0 + 1U;
        uint _S88 = tri_0 + 2U;

#line 608
        float3 _S89 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 608
        op_1 = op_0 * _S89.x;

#line 602
    }
    else
    {

#line 602
        op_1 = op_0;

#line 602
    }

#line 611
    return op_1;
}


#line 63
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


#line 616 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_1, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_19)
{
    bool _S90 = kernelContext_19->params_0[int(81)] == 0U;

#line 618
    uint layer_0 = 0U;

#line 618
    float3 _S91 = o_1;

#line 618
    float _S92 = tmax_0;
    for(;;)
    {

#line 619
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 619
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S91;
        (&ray_0)->Direction_0 = d_3;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S92;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_19->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 628
            bool _S93 = ((&q_0)->next());

#line 628
            if(_S93)
            {
            }
            else
            {

#line 628
                break;
            }

#line 628
        }
        uint _S94 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 629
        if(_S94 != 1U)
        {

#line 630
            return false;
        }

#line 631
        if(_S90)
        {

#line 632
            return true;
        }

#line 633
        uint _S95 = ((&q_0)->get_committed_instance_id());

#line 633
        uint _S96 = ((&q_0)->get_committed_primitive_id());

#line 633
        float2 _S97 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 633
        float _S98 = opacityAt_0(_S95, _S96, _S97, kernelContext_19);
        if(_S98 >= 1.0f)
        {

#line 635
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S91.x))) * 73856093U) ^ ((as_type<uint>((_S91.y))) * 19349663U)) ^ ((as_type<uint>((_S91.z))) * 83492791U)) ^ ((as_type<uint>((d_3.x))) * 2654435761U)) ^ ((as_type<uint>((d_3.y))) * 40503U)) ^ ((as_type<uint>((d_3.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S98)
        {

#line 644
            return true;
        }

#line 645
        float _S99 = ((&q_0)->get_committed_distance());

#line 645
        float adv_0 = _S99 + 9.9999997473787516e-05f;
        float3 _S100 = _S91 + d_3 * float3(adv_0) ;
        float _S101 = _S92 - adv_0;
        if(_S101 <= 0.0f)
        {

#line 649
            return false;
        }

#line 619
        layer_0 = layer_0 + 1U;

#line 619
        _S91 = _S100;

#line 619
        _S92 = _S101;

#line 619
    }

#line 651
    return true;
}


#line 1002
uint restirScratch_0(uint pixel_2)
{

#line 1002
    return pixel_2 * 80U + 56U;
}


#line 189
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_20)
{

#line 189
    uint _S102 = 3U * v_3;

#line 189
    return float3(kernelContext_20->vnormals_0[_S102], kernelContext_20->vnormals_0[_S102 + 1U], kernelContext_20->vnormals_0[_S102 + 2U]);
}


#line 137
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 161
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S103 = xf_2->r1_0.xyz;

#line 163
    float3 _S104 = xf_2->r2_0.xyz;

#line 163
    float3 c0_1 = cross(_S103, _S104);
    float3 _S105 = xf_2->r0_0.xyz;

#line 164
    float s_3;

#line 164
    if((dot(_S105, c0_1)) < 0.0f)
    {

#line 164
        s_3 = -1.0f;

#line 164
    }
    else
    {

#line 164
        s_3 = 1.0f;

#line 164
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_3)  * c0_1;
    (&nx_0)->c1_0 = float3(s_3)  * cross(_S104, _S105);
    (&nx_0)->c2_0 = float3(s_3)  * cross(_S105, _S103);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_0, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_4, float3 n_1)
{
    float l_0 = dot(n_1, n_1);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S106 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_4, _S106), 0.0f))  * _S106;
}

float3 shadingPointOffset_0(float3 p_4, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S107 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S108 = float3(b1_0) ;

#line 20
    float3 _S109 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S107 * n0_0 + _S108 * n1_0 + _S109 * n2_0, ng_0)) < 0.0f)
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
    return p_4 + _S107 * terminatorLift_0(p_4 - p0_0, float3(s_4)  * n0_0) + _S108 * terminatorLift_0(p_4 - p1_0, float3(s_4)  * n1_0) + _S109 * terminatorLift_0(p_4 - p2_0, float3(s_4)  * n2_0);
}


#line 271 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_21)
{

#line 271
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 270
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_22)
{

#line 270
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 231
void basis_0(float3 n_2, float3 thread* t_0, float3 thread* b_0)
{

#line 231
    float3 a_0;

    if((abs(n_2.x)) > 0.89999997615814209f)
    {

#line 233
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 233
    }
    else
    {

#line 233
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 233
    }
    float3 _S110 = normalize(cross(n_2, a_0));

#line 234
    *b_0 = _S110;
    *t_0 = cross(_S110, n_2);
    return;
}


#line 220
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 224
        return 1.0f;
    }

#line 225
    float cost_0 = sqrt(1.0f - s2_0);
    float _S111 = eta_0 * cost_0;

#line 226
    float rs_0 = (cosi_0 - _S111) / (cosi_0 + _S111);
    float _S112 = eta_0 * cosi_0;

#line 227
    float rp_0 = (_S112 - cost_0) / (_S112 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 268
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_23)
{

#line 268
    return (as_type<float>((kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + i_6])));
}


#line 436
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_24)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S113 = min(uint(x_1), 14U);
    uint _S114 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S115 = x_1 - float(_S113);
    float _S116 = y_0 - float(_S114);
    float fz_0 = z_0 - float(z0_0);

#line 446
    uint k_0;
    if(outside_0)
    {

#line 447
        k_0 = 0U;

#line 447
    }
    else
    {

#line 447
        k_0 = 9U;

#line 447
    }

#line 447
    uint _S117 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 448
    k_0 = 0U;
    for(;;)
    {

#line 449
        if(k_0 < 2U)
        {
        }
        else
        {

#line 449
            break;
        }

        uint _S118 = 1280U + (_S117 + ((z0_0 + k_0) * 16U + _S114) * 16U + _S113);

#line 452
        float _S119 = albedoAt_0(_S118, kernelContext_24);

#line 452
        float _S120 = albedoAt_0(_S118 + 1U, kernelContext_24);

#line 452
        float a_1 = mix(_S119, _S120, _S115);
        uint _S121 = _S118 + 16U;

#line 453
        float _S122 = albedoAt_0(_S121, kernelContext_24);

#line 453
        float _S123 = albedoAt_0(_S121 + 1U, kernelContext_24);
        c_4[k_0] = mix(a_1, mix(_S122, _S123, _S115), _S116);

#line 449
        k_0 = k_0 + 1U;

#line 449
    }

#line 456
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_1, KernelContext_0 thread* kernelContext_25)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_1) * 15.0f;
    uint _S124 = min(uint(x_2), 14U);
    uint _S125 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S124);
    float fy_0 = y_1 - float(_S125);
    uint _S126 = 1024U + _S125 * 16U + _S124;

#line 468
    float _S127 = albedoAt_0(_S126, kernelContext_25);

#line 468
    float _S128 = albedoAt_0(_S126 + 1U, kernelContext_25);

#line 468
    float a_2 = mix(_S127, _S128, fx_0);
    uint _S129 = 1024U + (_S125 + 1U) * 16U + _S124;

#line 469
    float _S130 = albedoAt_0(_S129, kernelContext_25);

#line 469
    float _S131 = albedoAt_0(_S129 + 1U, kernelContext_25);
    return mix(a_2, mix(_S130, _S131, fx_0), fy_0);
}


#line 191
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_2 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_2 * cos(phi_0), r_2 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 177
float3 transformPoint_0(uint base_1, float3 p_5, KernelContext_0 thread* kernelContext_26)
{

#line 177
    InstXform_0 _S132 = loadInstXform_0(base_1, kernelContext_26);

#line 177
    thread InstXform_0 _S133 = _S132;

#line 177
    float3 _S134 = xformPoint_0(&_S133, p_5);

    return _S134;
}


#line 778
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_27)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_27->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_27->instances_0[inst_2];
    uint _S135 = inst_2 + 4U;

#line 783
    float3 _S136 = vertexPos_0(kernelContext_27->indices_0[tri_1] + vo_1, kernelContext_27);

#line 783
    float3 _S137 = transformPoint_0(_S135, _S136, kernelContext_27);

#line 783
    float3 _S138 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 1U] + vo_1, kernelContext_27);

#line 783
    float3 _S139 = transformPoint_0(_S135, _S138, kernelContext_27);

#line 783
    float3 _S140 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 2U] + vo_1, kernelContext_27);

#line 783
    float3 _S141 = transformPoint_0(_S135, _S140, kernelContext_27);


    float3 c_5 = cross(_S139 - _S137, _S141 - _S137);
    float l2_0 = dot(c_5, c_5);

#line 787
    float3 _S142;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 788
        _S142 = c_5 * float3(rsqrt(l2_0)) ;

#line 788
    }
    else
    {

#line 788
        _S142 = float3(0.0f, 1.0f, 0.0f);

#line 788
    }

#line 788
    return _S142;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_28)
{

#line 806
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 809
    uint hop_0 = 0U;

#line 809
    float walked_0 = 0.0f;
    for(;;)
    {

#line 810
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 810
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 814
            return false;
        }

#line 815
        thread RayDesc_0 r_3;
        (&r_3)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_3)->Direction_0 = rd_0;
        (&r_3)->TMin_0 = 0.0f;
        (&r_3)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (r_3.Origin_0), (r_3.Direction_0), (r_3.TMin_0), (r_3.TMax_0) }, (kernelContext_28->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 822
            bool _S143 = ((&q_1)->next());

#line 822
            if(_S143)
            {
            }
            else
            {

#line 822
                break;
            }

#line 822
        }
        uint _S144 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 823
        if(_S144 != 1U)
        {

#line 824
            return false;
        }

#line 825
        float dt_0 = ((&q_1)->get_committed_distance());
        uint _S145 = ((&q_1)->get_committed_instance_id());

#line 826
        if(_S145 == targetInst_0)
        {
            uint prim_1 = ((&q_1)->get_committed_primitive_id());

#line 828
            float3 _S146 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_28);

            if((dot(rd_0, _S146)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S146;
                *exitPrim_0 = prim_1;
                float2 _S147 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 835
                *exitBary_0 = _S147;
                return true;
            }

#line 826
        }

#line 839
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 810
        hop_0 = hop_0 + 1U;

#line 810
        walked_0 = walked_1;

#line 810
    }

#line 841
    return false;
}


#line 184
float3 transformNormal_0(uint base_2, float3 n_3, KernelContext_0 thread* kernelContext_29)
{

#line 184
    InstXform_0 _S148 = loadInstXform_0(base_2, kernelContext_29);

#line 184
    thread InstXform_0 _S149 = _S148;

#line 184
    NormalXform_0 _S150 = makeNormalXform_0(&_S149);

#line 184
    thread NormalXform_0 _S151 = _S150;

#line 184
    float3 _S152 = xformNormal_0(&_S151, n_3);

    return _S152;
}


#line 846
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_30)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_30->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_30->instances_0[inst_3];
    uint i0_0 = kernelContext_30->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_30->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_30->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 856
    float3 _S153 = vertexNormal_0(i0_0, kernelContext_30);
    float3 _S154 = float3(b0_0)  * _S153;

#line 857
    float3 _S155 = vertexNormal_0(i1_0, kernelContext_30);

#line 857
    float3 _S156 = _S154 + float3(b1_1)  * _S155;

#line 857
    float3 _S157 = vertexNormal_0(i2_0, kernelContext_30);

#line 857
    float3 nsObj_0 = _S156 + float3(b2_1)  * _S157;

#line 857
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 859
        float3 _S158 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_30);

        float3 ns_1 = normalize(_S158);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 862
            ns_0 = - ns_1;

#line 862
        }
        else
        {

#line 862
            ns_0 = ns_1;

#line 862
        }

#line 859
    }
    else
    {

#line 859
        ns_0 = ngOut_0;

#line 859
    }

#line 865
    uint mi_1 = kernelContext_30->instances_0[inst_3 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_30->materials_0[mi_1 + 13U]);

#line 866
    bool _S159;
    if(texNm_0 > 0U)
    {

#line 867
        _S159 = bumpWeight_0 > 0.0099999997764825821f;

#line 867
    }
    else
    {

#line 867
        _S159 = false;

#line 867
    }

#line 867
    if(_S159)
    {
        uint _S160 = inst_3 + 4U;

#line 869
        float3 _S161 = vertexPos_0(i0_0, kernelContext_30);

#line 869
        float3 _S162 = transformPoint_0(_S160, _S161, kernelContext_30);

#line 869
        float3 _S163 = vertexPos_0(i1_0, kernelContext_30);

#line 869
        float3 _S164 = transformPoint_0(_S160, _S163, kernelContext_30);

#line 869
        float3 _S165 = vertexPos_0(i2_0, kernelContext_30);

#line 869
        float3 _S166 = transformPoint_0(_S160, _S165, kernelContext_30);


        float3 e1_0 = _S164 - _S162;
        float3 e2_0 = _S166 - _S162;
        uint _S167 = 2U * i0_0;

#line 874
        float2 uv0_1 = float2(kernelContext_30->uvs_0[_S167], kernelContext_30->uvs_0[_S167 + 1U]);
        uint _S168 = 2U * i1_0;
        uint _S169 = 2U * i2_0;
        float2 _S170 = float2(kernelContext_30->uvs_0[_S168], kernelContext_30->uvs_0[_S168 + 1U]) - uv0_1;

#line 877
        float2 _S171 = float2(kernelContext_30->uvs_0[_S169], kernelContext_30->uvs_0[_S169 + 1U]) - uv0_1;

#line 877
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S170 + float2(b2_1)  * _S171;


        float _S172 = _S170.x;

#line 880
        float _S173 = _S171.y;

#line 880
        float _S174 = _S171.x;

#line 880
        float _S175 = _S170.y;

#line 880
        float det_0 = _S172 * _S173 - _S174 * _S175;

#line 880
        float3 _S176 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S173)  - e2_0 * float3(_S175) ) / _S176;
        float3 dPdv_0 = (e2_0 * float3(_S172)  - e1_0 * float3(_S174) ) / _S176;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 884
            _S159 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 884
        }
        else
        {

#line 884
            _S159 = false;

#line 884
        }

#line 884
        if(_S159)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 887
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 888
                bt_1 = - bt_0;

#line 888
            }
            else
            {

#line 888
                bt_1 = bt_0;

#line 888
            }

#line 888
            float3 _S177 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_30);

            float3 nt_0 = _S177 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_30->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 891
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 884
        }

#line 867
    }

#line 895
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 895
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 895
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_31)
{

#line 915
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S178 = float3(1.0f) ;

#line 918
    *rwThr_0 = _S178;
    float3 a_3 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 919
    float3 _S179 = float3(1.0f) ;

    float3 sssAlpha_0 = _S179 - exp(a_3 * (float3(-5.094059944152832f)  + a_3 * (float3(2.6118800640106201f)  - a_3 * float3(4.3180499076843262f) )));


    float3 _S180 = float3(9.9999997473787516e-05f) ;
    float3 _S181 = _S179 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S178 - sssAlpha_0), _S180)), float3(0.18000000715255737f) , _S178), _S180);


    float _S182 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S183 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S184 = - ngIn_0;

#line 932
    thread float3 tIn_0;

#line 932
    thread float3 bIn_0;
    basis_0(_S184, &tIn_0, &bIn_0);
    float _S185 = Rng_next_0(rng_2);

#line 934
    float _S186 = Rng_next_0(rng_2);

#line 934
    float3 dLoc_0 = cosineLocal_0(_S185, _S186);

#line 934
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S184);

#line 934
    uint step_0 = 0U;

#line 934
    float3 pos_0 = _S183;


    for(;;)
    {

#line 937
        if(step_0 < 48U)
        {
        }
        else
        {

#line 937
            break;
        }
        float3 _S187 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S187.x + _S187.y + _S187.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 942
            return false;
        }

#line 943
        float3 cpdf_0 = _S187 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S188 = cpdf_0.x;

#line 945
        uint ch_0;

#line 945
        if(uc_0 < _S188)
        {

#line 945
            ch_0 = 0U;

#line 945
        }
        else
        {

#line 945
            if(uc_0 < (_S188 + cpdf_0.y))
            {

#line 945
                ch_0 = 1U;

#line 945
            }
            else
            {

#line 945
                ch_0 = 2U;

#line 945
            }

#line 945
        }

        float _S189 = Rng_next_0(rng_2);

#line 947
        float tStep_0 = - log(max(1.0f - _S189, 9.99999997475242708e-07f)) / _S181[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 952
        bool _S190 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_31);
        if(_S190)
        {
            float3 tr_0 = exp(- _S181 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 958
                return false;
            }

#line 959
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 961
            float3 _S191 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S182, kernelContext_31);
            *nExitShade_0 = _S191;
            return true;
        }

#line 963
        float3 _S192 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S192;
        float3 tr_1 = exp(- _S181 * _S192);
        float pdfScat_0 = dot(cpdf_0, _S181 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 970
            return false;
        }

#line 971
        *rwThr_0 = *rwThr_0 * (_S181 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S193 = Rng_next_0(rng_2);

#line 974
        float cosT_0 = 1.0f - 2.0f * _S193;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S194 = Rng_next_0(rng_2);

#line 976
        float phi_1 = 6.2831854820251465f * _S194;
        float3 _S195 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S196 = Rng_next_0(rng_2);

#line 983
            if(_S196 > pr_0)
            {

#line 984
                return false;
            }

#line 985
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 980
        }

#line 937
        uint _S197 = step_0 + 1U;

#line 937
        rd_1 = _S195;

#line 937
        step_0 = _S197;

#line 937
        pos_0 = pos_1;

#line 937
    }

#line 988
    return false;
}


#line 60
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 120
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_32)
{
    uint w_3 = kernelContext_32->params_0[int(0)];
    uint _S198 = pixel_3 / w_3;

#line 123
    uint _S199 = _S198 * 32U / kernelContext_32->params_0[int(1)];

#line 123
    uint _S200 = _S199 * 32U;

#line 123
    uint _S201 = pixel_3 % w_3;

#line 123
    uint _S202 = _S201 * 32U / w_3;

#line 123
    uint tile_0 = _S200 + _S202;
    return ((kernelContext_32->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 275
float iesFactor_0(uint po_0, float3 d_5, KernelContext_0 thread* kernelContext_33)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_5, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_5, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 5U]))))), dot(d_5, float3((as_type<float>((kernelContext_33->lights_0[po_0]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 2U])))))));

#line 281
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 282
        ph_1 = ph_0 + 360.0f;

#line 282
    }
    else
    {

#line 282
        ph_1 = ph_0;

#line 282
    }

    uint _S203 = min(uint(th_0), 179U);
    uint _S204 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S203);

    uint t_1 = po_0 + 9U;
    uint _S205 = t_1 + _S204 * 181U + _S203;
    uint _S206 = t_1 + (_S204 + 1U) * 181U + _S203;
    return mix(mix((as_type<float>((kernelContext_33->lights_0[_S205]))), (as_type<float>((kernelContext_33->lights_0[_S205 + 1U]))), ft_0), mix((as_type<float>((kernelContext_33->lights_0[_S206]))), (as_type<float>((kernelContext_33->lights_0[_S206 + 1U]))), ft_0), ph_1 - float(_S204));
}


#line 205
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_6 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_6 * d_6);
}


#line 198
float G1_0(float cosT_1, float alpha_1)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 212
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 410
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_34)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S207 = min(uint(x_3), 30U);
    uint _S208 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S207);
    float fy_1 = y_2 - float(_S208);
    uint _S209 = _S208 * 32U + _S207;

#line 418
    float _S210 = albedoAt_0(_S209, kernelContext_34);

#line 418
    float _S211 = albedoAt_0(_S209 + 1U, kernelContext_34);

#line 418
    float a_4 = mix(_S210, _S211, fx_1);
    uint _S212 = (_S208 + 1U) * 32U + _S207;

#line 419
    float _S213 = albedoAt_0(_S212, kernelContext_34);

#line 419
    float _S214 = albedoAt_0(_S212 + 1U, kernelContext_34);
    return mix(a_4, mix(_S213, _S214, fx_1), fy_1);
}


#line 384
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


#line 427
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_35)
{
    if(kernelContext_35->params_0[int(29)] == 0U)
    {

#line 430
        return float3(1.0f) ;
    }

#line 430
    float3 _S215 = s_5->albedo_1;

#line 430
    float _S216 = ggxAlbedo_0(cosO_3, s_5->alpha_3, kernelContext_35);
    return float3(1.0f)  + _S215 * float3((1.0f / max(_S216, 0.05000000074505806f) - 1.0f)) ;
}


#line 475
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 402
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 485
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_36)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S217 = max(dot(woL_0, hh_0), 0.0f);

    float _S218 = hh_0.z;

#line 490
    float _S219 = woL_0.z;

#line 490
    float _S220 = wiL_0.z;

#line 490
    float _S221 = 4.0f * _S219;

#line 490
    float core_0 = D_0(_S218, s_6->alpha_3) * G1_0(_S219, s_6->alpha_3) * G1_0(_S220, s_6->alpha_3) / _S221;

#line 490
    float _S222 = s_6->transmission_1;

    thread Lobes_0 l_1;

#line 492
    float _S223 = s_6->metallic_0;

#line 492
    float3 _S224 = s_6->albedo_1;
    float3 _S225 = float3(s_6->metallic_0)  * schlick_0(s_6->albedo_1, _S217);

#line 493
    float3 _S226 = multiscatterFactor_0(s_6, _S219, kernelContext_36);
    float _S227 = 1.0f - _S223;

#line 494
    float _S228 = 1.0f - _S222;

#line 493
    (&l_1)->specular_1 = _S225 * _S226 * float3(core_0)  + float3((_S227 * (_S222 * fresnelDielectric_0(_S217, s_6->eta_1) * s_6->tComp_0 + _S228 * fresnelDielectric_0(_S217, s_6->ior_1)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S227 * _S228 * (1.0f - s_6->fSel_0)))  * _S224 * float3((_S220 / 3.1415927410125732f)) ;

#line 495
    float _S229 = s_6->sheenP_0;

    if((s_6->sheenP_0) > 0.0f)
    {

#line 497
        float3 _S230 = float3((1.0f - _S229)) ;

        (&l_1)->specular_1 = _S230 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S219, _S220, _S218, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S230;

#line 497
    }

#line 497
    float _S231 = s_6->coat_0;

#line 502
    if((s_6->coat_0) > 0.0f)
    {

#line 502
        float3 _S232 = float3((1.0f - s_6->coatP_0)) ;

#line 508
        (&l_1)->specular_1 = _S232 * (&l_1)->specular_1 + float3((_S231 * fresnelDielectric_0(_S217, 1.5f) * (D_0(_S218, s_6->coatAlpha_0) * G1_0(_S219, s_6->coatAlpha_0) * G1_0(_S220, s_6->coatAlpha_0) / _S221))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S232;

#line 502
    }

#line 511
    return l_1;
}


#line 541
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_37)
{
    if(depth_5 > 0U)
    {

#line 543
        float3 _S233 = clampIndirect_0(depth_5, c_7, kernelContext_37);


        this_3->total_0 = this_3->total_0 + _S233;
        if(lightingCompiled_0)
        {

#line 548
            Parts_file_0(this_3, depth_5, cls_3, _S233);

#line 547
        }

#line 543
    }
    else
    {

#line 552
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 553
        }

#line 543
    }

#line 559
    return;
}


#line 296
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_7, float3 wi_0, float lit_0, float r_4, KernelContext_0 thread* kernelContext_38)
{

#line 296
    bool _S234;

    if(any(isnan(u_1)))
    {

#line 298
        _S234 = true;

#line 298
    }
    else
    {

#line 298
        _S234 = any(isinf(u_1));

#line 298
    }

#line 298
    if(_S234)
    {

#line 298
        _S234 = true;

#line 298
    }
    else
    {

#line 298
        _S234 = any(isnan(s_7));

#line 298
    }

#line 298
    if(_S234)
    {

#line 298
        _S234 = true;

#line 298
    }
    else
    {

#line 298
        _S234 = any(isinf(s_7));

#line 298
    }

#line 298
    if(_S234)
    {

#line 299
        return;
    }

#line 300
    uint o_2 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_7);
    float device* _S235 = kernelContext_38->lighting_0+o_2;

#line 303
    *_S235 = *_S235 + u_1.x;
    float device* _S236 = kernelContext_38->lighting_0+(o_2 + 1U);

#line 304
    *_S236 = *_S236 + u_1.y;
    float device* _S237 = kernelContext_38->lighting_0+(o_2 + 2U);

#line 305
    *_S237 = *_S237 + u_1.z;
    float device* _S238 = kernelContext_38->lighting_0+(o_2 + 3U);

#line 306
    *_S238 = *_S238 + w_4;
    float device* _S239 = kernelContext_38->lighting_0+(o_2 + 4U);

#line 307
    *_S239 = *_S239 + w_4 * r_4;
    float device* _S240 = kernelContext_38->lighting_0+(o_2 + 5U);

#line 308
    *_S240 = *_S240 + s_7.x;
    float device* _S241 = kernelContext_38->lighting_0+(o_2 + 6U);

#line 309
    *_S241 = *_S241 + s_7.y;
    float device* _S242 = kernelContext_38->lighting_0+(o_2 + 7U);

#line 310
    *_S242 = *_S242 + s_7.z;
    float device* _S243 = kernelContext_38->lighting_0+(o_2 + 8U);

#line 311
    *_S243 = *_S243 + wd_0 * wi_0.x;
    float device* _S244 = kernelContext_38->lighting_0+(o_2 + 9U);

#line 312
    *_S244 = *_S244 + wd_0 * wi_0.y;
    float device* _S245 = kernelContext_38->lighting_0+(o_2 + 10U);

#line 313
    *_S245 = *_S245 + wd_0 * wi_0.z;
    float device* _S246 = kernelContext_38->lighting_0+(o_2 + 11U);

#line 314
    *_S246 = *_S246 + wd_0 * lit_0;
    return;
}


#line 1004
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1004
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1273
void restirGbuffer_0(uint pixel_5, float3 p_6, float3 n_4, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_39)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_39->params_0[int(6)] & 1U);
    *(kernelContext_39->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_39->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_39->restir_0+(co_1 + 8U)) = p_6.x;
    *(kernelContext_39->restir_0+(co_1 + 9U)) = p_6.y;
    *(kernelContext_39->restir_0+(co_1 + 10U)) = p_6.z;
    *(kernelContext_39->restir_0+(co_1 + 11U)) = n_4.x;
    *(kernelContext_39->restir_0+(co_1 + 12U)) = n_4.y;
    *(kernelContext_39->restir_0+(co_1 + 13U)) = n_4.z;
    *(kernelContext_39->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_39->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1027
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S247 = Rng_next_0(rng_3);

#line 1035
    float angle_0 = _S247 * 6.2831854820251465f;
    float _S248 = Rng_next_0(rng_3);

#line 1036
    float rad_0 = sqrt(_S248) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1038
    bool _S249;
    if((*dx_0) != int(0))
    {

#line 1039
        _S249 = true;

#line 1039
    }
    else
    {

#line 1039
        _S249 = (*dy_0) != int(0);

#line 1039
    }

#line 1039
    return _S249;
}


#line 1007
bool restirCompatible_0(uint ro_1, float3 p_7, float3 n_5, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_40)
{
    if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1010
        return false;
    }
    if((dot(float3(*(kernelContext_40->restir_0+(ro_1 + 11U)), *(kernelContext_40->restir_0+(ro_1 + 12U)), *(kernelContext_40->restir_0+(ro_1 + 13U))), n_5)) < 0.89999997615814209f)
    {

#line 1013
        return false;
    }

#line 1014
    if((abs(*(kernelContext_40->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1015
        return false;
    }

#line 1016
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_40->restir_0+(ro_1 + 15U));

#line 1018
        bool _S250;

        if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1020
            _S250 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1020
        }
        else
        {

#line 1020
            _S250 = false;

#line 1020
        }

#line 1019
        return _S250;
    }


    return (length(float3(*(kernelContext_40->restir_0+(ro_1 + 8U)), *(kernelContext_40->restir_0+(ro_1 + 9U)), *(kernelContext_40->restir_0+(ro_1 + 10U))) - p_7)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 514
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_41)
{

#line 514
    Lobes_0 _S251 = evalLobes_0(s_8, woL_1, wiL_1, kernelContext_41);


    return _S251.specular_1 + _S251.diffuse_0;
}


#line 1292
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_8, float3 n_6, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_42)
{
    uint w_5 = kernelContext_42->params_0[int(0)];
    uint _S252 = kernelContext_42->params_0[int(6)] & 1U;
    float _S253 = float(max(kernelContext_42->params_0[int(38)], 1U));



    float3 _S254 = float3(0.0f) ;

#line 1300
    bool hasHistory_0;



    if(kernelContext_42->params_0[int(6)] > 0U)
    {

#line 1304
        hasHistory_0 = true;

#line 1304
    }
    else
    {

#line 1304
        hasHistory_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1304
    }

#line 1304
    uint k_1;

#line 1304
    float pSel_0;

#line 1304
    float mTotal_0;

#line 1304
    float wsum_0;

#line 1304
    float3 cSel_0;

#line 1304
    float3 xSel_0;

#line 1304
    float3 nSel_0;

#line 1304
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1305
        bool crossFrame_0;

        if(kernelContext_42->params_0[int(6)] == 0U)
        {

#line 1307
            crossFrame_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1307
        }
        else
        {

#line 1307
            crossFrame_0 = false;

#line 1307
        }
        uint _S255 = pixel_6 % w_5;

#line 1308
        int nx_2 = int(_S255);
        uint _S256 = pixel_6 / w_5;

#line 1309
        int ny_0 = int(_S256);

#line 1309
        uint _S257;

        if(crossFrame_0)
        {

#line 1311
            _S257 = 0U;

#line 1311
        }
        else
        {

#line 1311
            _S257 = kernelContext_42->params_0[int(85)];

#line 1311
        }
        int _S258 = int(kernelContext_42->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_42->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_42->params_0[int(43)] * 1759714724U)));

#line 1315
        pSel_0 = 0.0f;

#line 1315
        cSel_0 = _S254;

#line 1315
        xSel_0 = _S254;

#line 1315
        nSel_0 = _S254;

#line 1315
        lSel_0 = _S254;

#line 1315
        k_1 = 0U;

#line 1315
        mTotal_0 = 0.0f;

#line 1315
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1316
            if(k_1 < (1U + _S257))
            {
            }
            else
            {

#line 1316
                break;
            }

#line 1316
            bool _S259;

#line 1316
            bool _S260;

#line 1316
            int ny_1;

#line 1316
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1322
                thread int dy_1;
                bool _S261 = sampleDiskOffset_0(_S258, &nrng_0, &dx_1, &dy_1);

#line 1323
                if(!_S261)
                {

#line 1324
                    k_1 = k_1 + 1U;

#line 1316
                    continue;
                }

#line 1325
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1327
                    hasHistory_0 = true;

#line 1327
                }
                else
                {

#line 1327
                    hasHistory_0 = ny_2 < int(0);

#line 1327
                }

#line 1327
                if(hasHistory_0)
                {

#line 1327
                    _S259 = true;

#line 1327
                }
                else
                {

#line 1327
                    _S259 = nx_4 >= int(w_5);

#line 1327
                }

#line 1327
                if(_S259)
                {

#line 1327
                    _S260 = true;

#line 1327
                }
                else
                {

#line 1327
                    _S260 = ny_2 >= int(kernelContext_42->params_0[int(1)]);

#line 1327
                }

#line 1327
                if(_S260)
                {

#line 1328
                    k_1 = k_1 + 1U;

#line 1316
                    continue;
                }

#line 1316
                ny_1 = ny_2;

#line 1316
                nx_3 = nx_4;



            }
            else
            {

#line 1320
                ny_1 = ny_0;

#line 1320
                nx_3 = nx_2;

#line 1320
            }

#line 1330
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_3), _S252 ^ 1U);

#line 1330
            float _S262 = surf_0->alpha_3;
            if(crossFrame_0)
            {

#line 1331
                hasHistory_0 = k_1 == 0U;

#line 1331
            }
            else
            {

#line 1331
                hasHistory_0 = false;

#line 1331
            }

#line 1331
            bool _S263 = restirCompatible_0(ro_2, p_8, n_6, pHitT_2, _S262, objMat_2, hasHistory_0, kernelContext_42);

#line 1331
            if(!_S263)
            {

#line 1332
                k_1 = k_1 + 1U;

#line 1316
                continue;
            }

#line 1333
            float _S264 = min(*(kernelContext_42->restir_0+(ro_2 + 26U)), _S253);
            if(_S264 <= 0.0f)
            {

#line 1335
                k_1 = k_1 + 1U;

#line 1316
                continue;
            }

#line 1336
            float mTotal_1 = mTotal_0 + _S264;
            if((as_type<uint>((*(kernelContext_42->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1337
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1316
                continue;
            }

#line 1339
            float3 pq_0 = float3(*(kernelContext_42->restir_0+(ro_2 + 8U)), *(kernelContext_42->restir_0+(ro_2 + 9U)), *(kernelContext_42->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_42->restir_0+(ro_2 + 16U)), *(kernelContext_42->restir_0+(ro_2 + 17U)), *(kernelContext_42->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_42->restir_0+(ro_2 + 19U)), *(kernelContext_42->restir_0+(ro_2 + 20U)), *(kernelContext_42->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_42->restir_0+(ro_2 + 22U)), *(kernelContext_42->restir_0+(ro_2 + 23U)), *(kernelContext_42->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_8;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_6, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1350
                _S259 = true;

#line 1350
            }
            else
            {

#line 1350
                _S259 = dR_0 < 0.0010000000474974513f;

#line 1350
            }

#line 1350
            if(_S259)
            {

#line 1350
                _S260 = true;

#line 1350
            }
            else
            {

#line 1350
                _S260 = dQ_0 < 0.0010000000474974513f;

#line 1350
            }

#line 1350
            bool _S265;

#line 1350
            if(_S260)
            {

#line 1350
                _S265 = true;

#line 1350
            }
            else
            {

#line 1350
                _S265 = cosR_0 < 0.05000000074505806f;

#line 1350
            }

#line 1350
            bool _S266;

#line 1350
            if(_S265)
            {

#line 1350
                _S266 = true;

#line 1350
            }
            else
            {

#line 1350
                _S266 = cosQ_0 < 0.05000000074505806f;

#line 1350
            }

#line 1350
            if(_S266)
            {

#line 1350
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1316
                continue;
            }

#line 1352
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1352
            bool _S267;
            if(jac_0 > 5.0f)
            {

#line 1353
                _S267 = true;

#line 1353
            }
            else
            {

#line 1353
                _S267 = jac_0 < 0.20000000298023224f;

#line 1353
            }

#line 1353
            if(_S267)
            {

#line 1353
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1316
                continue;
            }

#line 1316
            float3 _S268 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_42);

#line 1355
            float3 c_8 = _S268 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1356
            bool _S269;
            if(phat_0 <= 0.0f)
            {

#line 1357
                _S269 = true;

#line 1357
            }
            else
            {

#line 1357
                _S269 = !isfinite(phat_0);

#line 1357
            }

#line 1357
            bool _S270;

#line 1357
            if(_S269)
            {

#line 1357
                _S270 = true;

#line 1357
            }
            else
            {

#line 1357
                bool _S271 = occluded_0(p_8, wi_1, dR_0 * 0.99900001287460327f, kernelContext_42);

#line 1357
                _S270 = _S271;

#line 1357
            }

#line 1357
            if(_S270)
            {

#line 1357
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1316
                continue;
            }

#line 1359
            float wgt_0 = phat_0 * *(kernelContext_42->restir_0+(ro_2 + 25U)) * _S264 * jac_0;

#line 1359
            bool _S272;
            if(!isfinite(wgt_0))
            {

#line 1360
                _S272 = true;

#line 1360
            }
            else
            {

#line 1360
                _S272 = wgt_0 <= 0.0f;

#line 1360
            }

#line 1360
            if(_S272)
            {

#line 1360
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1316
                continue;
            }

#line 1362
            float wsum_1 = wsum_0 + wgt_0;
            float _S273 = Rng_next_0(rng_4);

#line 1363
            float pSel_1;

#line 1363
            float3 cSel_1;

#line 1363
            float3 xSel_1;

#line 1363
            float3 nSel_1;

#line 1363
            float3 lSel_1;

#line 1363
            if((_S273 * wsum_1) < wgt_0)
            {

#line 1363
                pSel_1 = phat_0;

#line 1363
                cSel_1 = c_8;

#line 1363
                xSel_1 = x2_0;

#line 1363
                nSel_1 = n2_1;

#line 1363
                lSel_1 = l2_1;

#line 1363
            }
            else
            {

#line 1363
                pSel_1 = pSel_0;

#line 1363
                cSel_1 = cSel_0;

#line 1363
                xSel_1 = xSel_0;

#line 1363
                nSel_1 = nSel_0;

#line 1363
                lSel_1 = lSel_0;

#line 1363
            }

#line 1363
            pSel_0 = pSel_1;

#line 1363
            cSel_0 = cSel_1;

#line 1363
            xSel_0 = xSel_1;

#line 1363
            nSel_0 = nSel_1;

#line 1363
            lSel_0 = lSel_1;

#line 1363
            mTotal_0 = mTotal_1;

#line 1363
            wsum_0 = wsum_1;

#line 1316
            k_1 = k_1 + 1U;

#line 1316
        }

#line 1305
    }
    else
    {

#line 1305
        pSel_0 = 0.0f;

#line 1305
        cSel_0 = _S254;

#line 1305
        xSel_0 = _S254;

#line 1305
        nSel_0 = _S254;

#line 1305
        lSel_0 = _S254;

#line 1305
        wsum_0 = 0.0f;

#line 1305
        mTotal_0 = 0.0f;

#line 1305
    }

#line 1373
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_42->restir_0+so_0) = wsum_0;
    *(kernelContext_42->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_42->restir_0+(so_0 + 2U)) = pSel_0;

#line 1376
    k_1 = 0U;
    for(;;)
    {

#line 1377
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1377
            break;
        }
        *(kernelContext_42->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1377
        k_1 = k_1 + 1U;

#line 1377
    }

#line 1384
    *(kernelContext_42->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 350
uint sampleAlias_0(float device* table_0, uint base_3, uint n_7, float u_2)
{
    float x_4 = u_2 * float(n_7);
    uint _S274 = min(uint(x_4), n_7 - 1U);

    uint _S275 = base_3 + 2U * _S274;

#line 355
    uint _S276;

#line 355
    if((x_4 - float(_S274)) < table_0[_S275])
    {

#line 355
        _S276 = _S274;

#line 355
    }
    else
    {

#line 355
        _S276 = (as_type<uint>((table_0[_S275 + 1U])));

#line 355
    }

#line 355
    return _S276;
}


#line 1045
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_9, float3 n_8, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_43)
{
    uint o_3 = e_0 * 16U;
    float3 a_5 = float3(kernelContext_43->emitters_0[o_3], kernelContext_43->emitters_0[o_3 + 1U], kernelContext_43->emitters_0[o_3 + 2U]);
    float3 b_1 = float3(kernelContext_43->emitters_0[o_3 + 3U], kernelContext_43->emitters_0[o_3 + 4U], kernelContext_43->emitters_0[o_3 + 5U]);
    float3 c_9 = float3(kernelContext_43->emitters_0[o_3 + 6U], kernelContext_43->emitters_0[o_3 + 7U], kernelContext_43->emitters_0[o_3 + 8U]);
    float3 toL_0 = x_5 - p_9;
    float d2_0 = dot(toL_0, toL_0);
    float _S277 = sqrt(d2_0);

#line 1053
    *dist_0 = _S277;
    float3 _S278 = toL_0 / float3(max(_S277, 9.99999997475242708e-07f)) ;

#line 1054
    *wi_2 = _S278;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_5, c_9 - a_5)), _S278));
    *cosi_1 = dot(n_8, _S278);
    *g_0 = float3(kernelContext_43->emitters_0[o_3 + 9U], kernelContext_43->emitters_0[o_3 + 10U], kernelContext_43->emitters_0[o_3 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_43->emitters_0[o_3 + 13U] * d2_0 / (max(kernelContext_43->emitters_0[o_3 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1060
    bool _S279;

    if((*cosi_1) > 0.0f)
    {

#line 1062
        _S279 = cosl_0 > 9.9999997473787516e-06f;

#line 1062
    }
    else
    {

#line 1062
        _S279 = false;

#line 1062
    }

#line 1062
    if(_S279)
    {

#line 1062
        _S279 = d2_0 > 9.999999960041972e-13f;

#line 1062
    }
    else
    {

#line 1062
        _S279 = false;

#line 1062
    }

#line 1062
    if(_S279)
    {

#line 1062
        _S279 = ((as_type<uint>((kernelContext_43->emitters_0[o_3 + 14U]))) & recv_0) != 0U;

#line 1062
    }
    else
    {

#line 1062
        _S279 = false;

#line 1062
    }

#line 1062
    return _S279;
}


#line 576
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S280 = woL_3.z;

#line 580
    float _S281 = hh_1.z;

#line 580
    float _S282 = 4.0f * _S280;

    float _S283 = 1.0f - s_9->metallic_0;

#line 582
    float _S284 = 1.0f - s_9->transmission_1;
    float _S285 = wiL_2.z;
    float q_2 = (s_9->metallic_0 + _S283 * (s_9->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_9->eta_1) + _S284 * s_9->fSel_0)) * (G1_0(_S280, s_9->alpha_3) * D_0(_S281, s_9->alpha_3) / _S282) + _S283 * _S284 * (1.0f - s_9->fSel_0) * _S285 / 3.1415927410125732f;

#line 584
    float _S286 = s_9->sheenP_0;

#line 584
    float q_3;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 585
        q_3 = (1.0f - _S286) * q_2 + _S286 * _S285 / 3.1415927410125732f;

#line 585
    }
    else
    {

#line 585
        q_3 = q_2;

#line 585
    }

    if((s_9->coat_0) > 0.0f)
    {

#line 587
        q_3 = (1.0f - s_9->coatP_0) * q_3 + s_9->coatP_0 * (G1_0(_S280, s_9->coatAlpha_0) * D_0(_S281, s_9->coatAlpha_0) / _S282);

#line 587
    }

#line 592
    return q_3;
}


#line 1066
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 1066
    float _S287 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S288 = plsa_1 * plsa_1;

#line 1069
    return _S288 / max(_S288 + _S287 * _S287, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1086
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_10, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_44)
{

#line 1086
    uint selE_0;

#line 1086
    float q_4;

#line 1086
    float phat_1;

#line 1086
    float selPhat_0;

#line 1086
    float3 selX_0;

#line 1086
    bool hasHistory_1;

    uint w_6 = kernelContext_44->params_0[int(0)];
    uint cur_0 = kernelContext_44->params_0[int(6)] & 1U;
    uint _S289 = kernelContext_44->params_0[int(23)];
    float _S290 = float(max(kernelContext_44->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_44->params_0[int(37)], 1U));



    float3 _S291 = float3(0.0f) ;

#line 1096
    uint selE_1 = 0U;

#line 1096
    float selPhat_1 = 0.0f;

#line 1096
    float3 selX_1 = _S291;

#line 1096
    uint k_2 = 0U;

#line 1096
    float mTotal_2 = 0.0f;

#line 1096
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1098
        if(k_2 < (max(kernelContext_44->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1098
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_44->emitCdf_0, 0U, _S289, ue_0);
        uint o_4 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_44->emitters_0[o_4], kernelContext_44->emitters_0[o_4 + 1U], kernelContext_44->emitters_0[o_4 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_44->emitters_0[o_4 + 3U], kernelContext_44->emitters_0[o_4 + 4U], kernelContext_44->emitters_0[o_4 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_44->emitters_0[o_4 + 6U], kernelContext_44->emitters_0[o_4 + 7U], kernelContext_44->emitters_0[o_4 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_44->emitters_0[o_4 + 12U];
        if(area_0 > 0.0f)
        {

#line 1111
            q_4 = kernelContext_44->emitters_0[o_4 + 13U] / area_0;

#line 1111
        }
        else
        {

#line 1111
            q_4 = 0.0f;

#line 1111
        }
        thread float3 wi_3;

#line 1112
        thread float3 g_1;
        thread float dist_1;

#line 1113
        thread float cosi_2;

#line 1113
        thread float plsa_2;

        if(q_4 > 0.0f)
        {

#line 1115
            bool _S292 = restirLight_0(lo_0, recv_1, x_7, p_10, n_9, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_44);

#line 1115
            hasHistory_1 = _S292;

#line 1115
        }
        else
        {

#line 1115
            hasHistory_1 = false;

#line 1115
        }

#line 1115
        if(hasHistory_1)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1117
            float3 _S293 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_44);
            float _S294 = lum_0(_S293 * g_1);

#line 1118
            float _S295 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 1118
            phat_1 = _S294 * _S295;

#line 1115
        }
        else
        {

#line 1115
            phat_1 = 0.0f;

#line 1115
        }

#line 1120
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S296 = Rng_next_0(rng_5);

#line 1125
            if((_S296 * wsum_3) < wgt_1)
            {

#line 1125
                selE_0 = lo_0 + 1U;

#line 1125
                selPhat_0 = phat_1;

#line 1125
                selX_0 = x_7;

#line 1125
            }
            else
            {

#line 1125
                selE_0 = selE_1;

#line 1125
                selPhat_0 = selPhat_1;

#line 1125
                selX_0 = selX_1;

#line 1125
            }

#line 1125
            selE_1 = selE_0;

#line 1125
            selPhat_1 = selPhat_0;

#line 1125
            selX_1 = selX_0;

#line 1125
            wsum_2 = wsum_3;

#line 1122
        }

#line 1098
        k_2 = k_2 + 1U;

#line 1098
        mTotal_2 = mTotal_3;

#line 1098
    }

#line 1134
    if(kernelContext_44->params_0[int(6)] > 0U)
    {

#line 1134
        hasHistory_1 = true;

#line 1134
    }
    else
    {

#line 1134
        hasHistory_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1134
    }

#line 1134
    uint k_3;

#line 1134
    bool crossFrame_1;

#line 1134
    bool _S297;

#line 1134
    bool _S298;

#line 1134
    bool _S299;

#line 1134
    int ny_3;

#line 1134
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_44->params_0[int(6)] == 0U)
        {

#line 1137
            crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1137
        }
        else
        {

#line 1137
            crossFrame_1 = false;

#line 1137
        }
        uint _S300 = pixel_7 % w_6;

#line 1138
        int nx_6 = int(_S300);
        uint _S301 = pixel_7 / w_6;

#line 1139
        int ny_4 = int(_S301);



        if(crossFrame_1)
        {

#line 1143
            k_2 = 0U;

#line 1143
        }
        else
        {

#line 1143
            k_2 = kernelContext_44->params_0[int(85)];

#line 1143
        }
        int _S302 = int(kernelContext_44->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1148
        k_3 = 0U;
        for(;;)
        {

#line 1149
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1149
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1155
                thread int dy_2;
                bool _S303 = sampleDiskOffset_0(_S302, &nrng_1, &dx_2, &dy_2);

#line 1156
                if(!_S303)
                {

#line 1157
                    k_3 = k_3 + 1U;

#line 1149
                    continue;
                }

#line 1158
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1160
                    _S297 = true;

#line 1160
                }
                else
                {

#line 1160
                    _S297 = ny_5 < int(0);

#line 1160
                }

#line 1160
                if(_S297)
                {

#line 1160
                    _S298 = true;

#line 1160
                }
                else
                {

#line 1160
                    _S298 = nx_7 >= int(w_6);

#line 1160
                }

#line 1160
                if(_S298)
                {

#line 1160
                    _S299 = true;

#line 1160
                }
                else
                {

#line 1160
                    _S299 = ny_5 >= int(kernelContext_44->params_0[int(1)]);

#line 1160
                }

#line 1160
                if(_S299)
                {

#line 1161
                    k_3 = k_3 + 1U;

#line 1149
                    continue;
                }

#line 1149
                ny_3 = ny_5;

#line 1149
                nx_5 = nx_7;



            }
            else
            {

#line 1153
                ny_3 = ny_4;

#line 1153
                nx_5 = nx_6;

#line 1153
            }

#line 1163
            uint ro_3 = restirBase_0(uint(ny_3) * w_6 + uint(nx_5), cur_0 ^ 1U);

#line 1163
            float _S304 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1164
                _S297 = k_3 == 0U;

#line 1164
            }
            else
            {

#line 1164
                _S297 = false;

#line 1164
            }

#line 1164
            bool _S305 = restirCompatible_0(ro_3, p_10, n_9, pHitT_3, _S304, objMat_3, _S297, kernelContext_44);

#line 1164
            if(!_S305)
            {

#line 1165
                k_3 = k_3 + 1U;

#line 1149
                continue;
            }

#line 1166
            float _S306 = min(*(kernelContext_44->restir_0+(ro_3 + 5U)), _S290);
            if(_S306 <= 0.0f)
            {

#line 1168
                k_3 = k_3 + 1U;

#line 1149
                continue;
            }

#line 1169
            uint ei_0 = (as_type<uint>((*(kernelContext_44->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S306;
            if(ei_0 == 0U)
            {

#line 1171
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1149
                continue;
            }

#line 1173
            float3 xc_0 = float3(*(kernelContext_44->restir_0+(ro_3 + 1U)), *(kernelContext_44->restir_0+(ro_3 + 2U)), *(kernelContext_44->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1174
            thread float3 g_2;
            thread float dist_2;

#line 1175
            thread float cosi_3;

#line 1175
            thread float plsa_3;

#line 1175
            bool _S307 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_10, n_9, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_44);

            if(_S307)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1179
                float3 _S308 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_44);
                float _S309 = lum_0(_S308 * g_2);

#line 1180
                float _S310 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 1180
                q_4 = _S309 * _S310;

#line 1177
            }
            else
            {

#line 1177
                q_4 = 0.0f;

#line 1177
            }

#line 1182
            float wgt_2 = q_4 * *(kernelContext_44->restir_0+(ro_3 + 4U)) * _S306;
            if(wgt_2 > 0.0f)
            {

#line 1183
                _S298 = isfinite(wgt_2);

#line 1183
            }
            else
            {

#line 1183
                _S298 = false;

#line 1183
            }

#line 1183
            if(_S298)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S311 = Rng_next_0(rng_5);

#line 1186
                if((_S311 * wsum_4) < wgt_2)
                {

#line 1186
                    selE_0 = ei_0;

#line 1186
                    phat_1 = q_4;

#line 1186
                    selX_0 = xc_0;

#line 1186
                }
                else
                {

#line 1186
                    selE_0 = selE_1;

#line 1186
                    phat_1 = selPhat_1;

#line 1186
                    selX_0 = selX_1;

#line 1186
                }

#line 1186
                selPhat_0 = wsum_4;

#line 1183
            }
            else
            {

#line 1183
                selE_0 = selE_1;

#line 1183
                phat_1 = selPhat_1;

#line 1183
                selX_0 = selX_1;

#line 1183
                selPhat_0 = wsum_2;

#line 1183
            }

#line 1183
            selE_1 = selE_0;

#line 1183
            selPhat_1 = phat_1;

#line 1183
            selX_1 = selX_0;

#line 1183
            mTotal_2 = mTotal_4;

#line 1183
            wsum_2 = selPhat_0;

#line 1149
            k_3 = k_3 + 1U;

#line 1149
        }

#line 1135
    }

#line 1195
    thread RestirPick_0 r_5;
    if(selE_1 != 0U)
    {

#line 1196
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1196
    }
    else
    {

#line 1196
        crossFrame_1 = false;

#line 1196
    }

#line 1196
    (&r_5)->valid_0 = crossFrame_1;
    (&r_5)->e_1 = selE_1;
    (&r_5)->x_6 = selX_1;
    (&r_5)->W_0 = 0.0f;
    (&r_5)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S312 = selE_1 - 1U;

#line 1203
        thread float3 wi_5;

#line 1203
        thread float3 g_3;
        thread float dist_3;

#line 1204
        thread float cosi_4;

#line 1204
        thread float plsa_4;

#line 1204
        bool _S313 = restirLight_0(_S312, recv_1, selX_1, p_10, n_9, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_44);

#line 1204
        bool _S314 = occluded_0(p_10, wi_5, dist_3 * 0.99900001287460327f, kernelContext_44);

        (&r_5)->occ_0 = _S314;
        if(!_S314)
        {

#line 1213
            if(hasHistory_1)
            {
                if(kernelContext_44->params_0[int(6)] == 0U)
                {

#line 1215
                    crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1215
                }
                else
                {

#line 1215
                    crossFrame_1 = false;

#line 1215
                }
                uint _S315 = pixel_7 % w_6;

#line 1216
                int nx_8 = int(_S315);
                uint _S316 = pixel_7 / w_6;

#line 1217
                int ny_6 = int(_S316);
                if(crossFrame_1)
                {

#line 1218
                    k_2 = 0U;

#line 1218
                }
                else
                {

#line 1218
                    k_2 = kernelContext_44->params_0[int(85)];

#line 1218
                }
                int _S317 = int(kernelContext_44->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1221
                k_3 = 0U;

#line 1221
                q_4 = mInit_0;
                for(;;)
                {

#line 1222
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1222
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1228
                        thread int dy_3;
                        bool _S318 = sampleDiskOffset_0(_S317, &nrng_2, &dx_3, &dy_3);

#line 1229
                        if(!_S318)
                        {

#line 1230
                            k_3 = k_3 + 1U;

#line 1222
                            continue;
                        }

#line 1231
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1233
                            hasHistory_1 = true;

#line 1233
                        }
                        else
                        {

#line 1233
                            hasHistory_1 = ny_7 < int(0);

#line 1233
                        }

#line 1233
                        if(hasHistory_1)
                        {

#line 1233
                            _S297 = true;

#line 1233
                        }
                        else
                        {

#line 1233
                            _S297 = nx_9 >= int(w_6);

#line 1233
                        }

#line 1233
                        if(_S297)
                        {

#line 1233
                            _S298 = true;

#line 1233
                        }
                        else
                        {

#line 1233
                            _S298 = ny_7 >= int(kernelContext_44->params_0[int(1)]);

#line 1233
                        }

#line 1233
                        if(_S298)
                        {

#line 1234
                            k_3 = k_3 + 1U;

#line 1222
                            continue;
                        }

#line 1222
                        ny_3 = ny_7;

#line 1222
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1226
                        ny_3 = ny_6;

#line 1226
                        nx_5 = nx_8;

#line 1226
                    }

#line 1236
                    uint ro_4 = restirBase_0(uint(ny_3) * w_6 + uint(nx_5), cur_0 ^ 1U);

#line 1236
                    float _S319 = surf_2->alpha_3;
                    if(crossFrame_1)
                    {

#line 1237
                        hasHistory_1 = k_3 == 0U;

#line 1237
                    }
                    else
                    {

#line 1237
                        hasHistory_1 = false;

#line 1237
                    }

#line 1237
                    bool _S320 = restirCompatible_0(ro_4, p_10, n_9, pHitT_3, _S319, objMat_3, hasHistory_1, kernelContext_44);

#line 1237
                    if(!_S320)
                    {

#line 1238
                        k_3 = k_3 + 1U;

#line 1222
                        continue;
                    }

#line 1239
                    float _S321 = min(*(kernelContext_44->restir_0+(ro_4 + 5U)), _S290);
                    if(_S321 <= 0.0f)
                    {

#line 1241
                        k_3 = k_3 + 1U;

#line 1222
                        continue;
                    }

#line 1242
                    if(crossFrame_1)
                    {

#line 1242
                        _S297 = k_3 == 0U;

#line 1242
                    }
                    else
                    {

#line 1242
                        _S297 = false;

#line 1242
                    }

#line 1242
                    if(_S297)
                    {

#line 1242
                        selX_0 = p_10;

#line 1242
                    }
                    else
                    {

#line 1242
                        selX_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 8U)), *(kernelContext_44->restir_0+(ro_4 + 9U)), *(kernelContext_44->restir_0+(ro_4 + 10U)));

#line 1242
                    }
                    if(crossFrame_1)
                    {

#line 1243
                        _S298 = k_3 == 0U;

#line 1243
                    }
                    else
                    {

#line 1243
                        _S298 = false;

#line 1243
                    }

#line 1243
                    float3 qn_0;

#line 1243
                    if(_S298)
                    {

#line 1243
                        qn_0 = n_9;

#line 1243
                    }
                    else
                    {

#line 1243
                        qn_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 11U)), *(kernelContext_44->restir_0+(ro_4 + 12U)), *(kernelContext_44->restir_0+(ro_4 + 13U)));

#line 1243
                    }
                    if((length(selX_0 - p_10)) < 9.9999997473787516e-05f)
                    {

#line 1244
                        q_4 = q_4 + _S321;


                        k_3 = k_3 + 1U;

#line 1222
                        continue;
                    }

#line 1249
                    thread float3 qwi_0;

#line 1249
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1250
                    thread float qcosi_0;

#line 1250
                    thread float qplsa_0;

#line 1250
                    bool _S322 = restirLight_0(_S312, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_44);

                    if(_S322)
                    {

#line 1252
                        bool _S323 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_44);

#line 1252
                        _S299 = !_S323;

#line 1252
                    }
                    else
                    {

#line 1252
                        _S299 = false;

#line 1252
                    }

#line 1251
                    if(_S299)
                    {

#line 1251
                        phat_1 = q_4 + _S321;

#line 1251
                    }
                    else
                    {

#line 1251
                        phat_1 = q_4;

#line 1251
                    }

#line 1251
                    q_4 = phat_1;

#line 1222
                    k_3 = k_3 + 1U;

#line 1222
                }

#line 1213
            }
            else
            {

#line 1213
                q_4 = mInit_0;

#line 1213
            }

#line 1258
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1259
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1259
            }
            else
            {

#line 1259
                hasHistory_1 = false;

#line 1259
            }

#line 1259
            if(hasHistory_1)
            {

#line 1259
                selPhat_1 = wOut_0;

#line 1259
            }
            else
            {

#line 1259
                selPhat_1 = 0.0f;

#line 1259
            }

#line 1259
            (&r_5)->W_0 = selPhat_1;

#line 1207
        }

#line 1201
    }

#line 1262
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_44->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_44->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_44->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_44->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S324 = kernelContext_44->restir_0+(co_2 + 4U);

#line 1267
    if((&r_5)->occ_0)
    {

#line 1267
        selPhat_1 = 0.0f;

#line 1267
    }
    else
    {

#line 1267
        selPhat_1 = (&r_5)->W_0;

#line 1267
    }

#line 1267
    *_S324 = selPhat_1;
    *(kernelContext_44->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_5;
}


#line 358
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_45)
{
    uint w_7 = kernelContext_45->params_0[int(24)];
    uint h_5 = kernelContext_45->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_45->envMarginal_0, 0U, h_5, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_45->envCond_0, j_4 * w_7 * 2U, w_7, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 366
    float3 _S325 = envTexel_0(i_7, j_4, kernelContext_45);
    *le_0 = _S325;
    float _S326 = lum_0(_S325);

#line 368
    float _S327 = pf_0(26U, kernelContext_45);

#line 368
    *pdf_0 = _S326 * _S327;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 117
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_46)
{

#line 117
    float _S328 = pf_0(45U, kernelContext_46);

#line 117
    float _S329 = pf_0(46U, kernelContext_46);

#line 117
    float _S330 = pf_0(47U, kernelContext_46);

#line 117
    float _S331 = pf_0(48U, kernelContext_46);

#line 117
    return float4(_S328, _S329, _S330, _S331);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_11, KernelContext_0 thread* kernelContext_47)
{

#line 53
    float4 _S332 = nrcBounds_0(kernelContext_47);

#line 53
    return saturate((p_11 - _S332.xyz) * float3(_S332.w) );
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
void nrcCorner_0(float3 u_3, uint level_1, uint k_4, uint thread* slot_1, float thread* w_8)
{

    float3 s_10 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_10);
    float3 t_2 = s_10 - f_2;
    uint _S333 = k_4 & 1U;

#line 47
    uint _S334 = (k_4 >> 1U) & 1U;

#line 47
    uint _S335 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S333, _S334, _S335);

#line 48
    float _S336;
    if(_S333 != 0U)
    {

#line 49
        _S336 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S336 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S337;

#line 49
    if(_S334 != 0U)
    {

#line 49
        _S337 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S337 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S338 = _S336 * _S337;

#line 49
    if(_S335 != 0U)
    {

#line 49
        _S336 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S336 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_8 = _S338 * _S336;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S339;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S339 = x_8;

#line 55
    }
    else
    {

#line 55
        _S339 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S339;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_9;
    array<float, int(32)> a1_0;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_3;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_12, float3 n_10, KernelContext_0 thread* kernelContext_48)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_6;

#line 59
    float3 _S340 = nrcUnit_0(p_12, kernelContext_48);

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
            thread float w_9;
            nrcCorner_0(_S340, l_3, k_5, &slot_2, &w_9);
            float f0_2 = f0_1 + w_9 * *(kernelContext_48->restir_0+slot_2);
            float f1_1 = f1_0 + w_9 * *(kernelContext_48->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S341 = 2U * l_3;

#line 72
        (&a_6)->x_9[_S341] = f0_1;
        (&a_6)->x_9[_S341 + 1U] = f1_0;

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
        (&a_6)->x_9[16U + k_5] = n_10[k_5];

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
        float device* _S342 = kernelContext_48->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S342;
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
            float s_11 = f0_1 + *(kernelContext_48->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_6)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

#line 80
            f0_1 = s_11;

#line 80
        }

        (&a_6)->a1_0[j_5] = max(f0_1, 0.0f);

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
        float device* _S343 = kernelContext_48->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S343;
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
            float s_12 = f0_1 + *(kernelContext_48->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_6)->a1_0[k_5];

#line 87
            k_5 = k_5 + 1U;

#line 87
            f0_1 = s_12;

#line 87
        }

        (&a_6)->a2_1[j_5] = max(f0_1, 0.0f);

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
        float device* _S344 = kernelContext_48->restir_0+(526080U + o_5);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S344;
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
            float s_13 = f0_1 + *(kernelContext_48->restir_0+(525984U + o_5 * 32U + k_5)) * (&a_6)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_13;

#line 94
        }

        (&a_6)->pre3_0[o_5] = f0_1;
        (&a_6)->y_3[o_5] = nrcSoftplus_0(f0_1);

#line 91
        o_5 = o_5 + 1U;

#line 91
    }

#line 99
    return a_6;
}

float3 nrcQuery_0(float3 p_13, float3 n_11, KernelContext_0 thread* kernelContext_49)
{

#line 102
    NrcAct_0 _S345 = nrcForward_0(p_13, n_11, kernelContext_49);

#line 102
    return _S345.y_3;
}


#line 239 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_2, float u2_2)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S346 = vh_0.x;

#line 242
    float _S347 = vh_0.y;

#line 242
    float lensq_0 = _S346 * _S346 + _S347 * _S347;

#line 242
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 243
        t1_0 = float3(- _S347, _S346, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 243
    }
    else
    {

#line 243
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 243
    }

    float r_6 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_7 = r_6 * cos(phi_3);

    float s_14 = 0.5f * (1.0f + vh_0.z);
    float _S348 = 1.0f - a_7 * a_7;

#line 250
    float b_2 = (1.0f - s_14) * sqrt(_S348) + s_14 * (r_6 * sin(phi_3));
    float3 nh_0 = float3(a_7)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S348 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 675
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_3;
    float2 bary_2;
    bool hasBary_0;
};


#line 1397
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_8, KernelContext_0 thread* kernelContext_50)
{

#line 1397
    bool _S349;

#line 1397
    uint k_6;

#line 1397
    int chan_1;

#line 1397
    bool _S350;

#line 1397
    bool _S351;

#line 1397
    bool chooseEnv_0;

#line 1397
    bool _S352;

#line 1397
    bool track_0;

#line 1397
    float dist_4;

#line 1397
    float vv_0;

#line 1397
    float us_0;

#line 1397
    float _S353;

#line 1397
    float _S354;

#line 1397
    float3 wi_6;

#line 1397
    float3 li_0;

#line 1397
    float _S355 = pf_0(20U, kernelContext_50);

#line 1397
    float _S356 = pf_0(21U, kernelContext_50);

#line 1397
    float _S357 = pf_0(22U, kernelContext_50);

    float3 _S358 = float3(_S355, _S356, _S357);

#line 1399
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1400
        alive_0 = kernelContext_50->params_0[int(28)] != 0U;

#line 1400
    }
    else
    {

#line 1400
        alive_0 = false;

#line 1400
    }
    uint _S359 = kernelContext_50->params_0[int(5)];
    uint emitterCount_0 = kernelContext_50->params_0[int(23)];
    bool hasEnv_0 = kernelContext_50->params_0[int(24)] > 0U;

#line 1403
    float wDist_0;

    if(hasEnv_0)
    {

#line 1405
        if(emitterCount_0 > 0U)
        {

#line 1405
            wDist_0 = 0.5f;

#line 1405
        }
        else
        {

#line 1405
            wDist_0 = 1.0f;

#line 1405
        }

#line 1405
    }
    else
    {

#line 1405
        wDist_0 = 0.0f;

#line 1405
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1407
    uint cls_4 = st_2->cls_0;

#line 1407
    float3 dir_1 = st_2->dir_0;

#line 1407
    float3 org_1 = st_2->org_0;

#line 1407
    int chan_2 = st_2->chan_0;

#line 1407
    uint once_0 = 0U;

#line 1407
    float3 thr_1 = st_2->thr_0;

#line 1414
    for(;;)
    {

#line 1414
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1414
            chan_1 = chan_2;

#line 1414
            alive_0 = true;

#line 1414
            break;
        }

#line 1414
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1418
                alive_0 = depth_6 == 0U;

#line 1418
            }
            else
            {

#line 1418
                alive_0 = false;

#line 1418
            }

#line 1418
            if(alive_0)
            {

#line 1418
                alive_0 = kernelContext_50->params_0[int(36)] != 0U;

#line 1418
            }
            else
            {

#line 1418
                alive_0 = false;

#line 1418
            }

#line 1418
            if(alive_0)
            {

#line 1418
                restirClear_0(pixel_8, kernelContext_50);

#line 1418
            }


            if(depth_6 == 0U)
            {

#line 1421
                alive_0 = kernelContext_50->params_0[int(42)] != 0U;

#line 1421
            }
            else
            {

#line 1421
                alive_0 = false;

#line 1421
            }

#line 1421
            if(alive_0)
            {

#line 1421
                chan_1 = chan_2;

#line 1421
                alive_0 = false;


                break;
            }

#line 1424
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S358, kernelContext_50);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1433
                        alive_0 = depth_6 == 1U;

#line 1433
                    }
                    else
                    {

#line 1433
                        alive_0 = false;

#line 1433
                    }

#line 1433
                    if(alive_0)
                    {

#line 1433
                        wDist_0 = 1.0f;

#line 1433
                    }

#line 1433
                    float _S360 = envPdf_0(dir_1, kernelContext_50);

#line 1433
                    float pl_0 = wDist_0 * _S360;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1435
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1435
                    }
                    else
                    {

#line 1435
                        wDist_0 = 1.0f;

#line 1435
                    }

#line 1435
                    wB_0 = wDist_0;

#line 1431
                }
                else
                {

#line 1431
                    wB_0 = 1.0f;

#line 1431
                }

#line 1431
                float3 _S361 = envRadiance_0(dir_1, kernelContext_50);

#line 1431
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S361 * float3(wB_0) , kernelContext_50);

#line 1428
            }

#line 1428
            chan_1 = chan_2;

#line 1428
            alive_0 = false;

#line 1439
            break;
        }

#line 1439
        uint _S362 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;

#line 1442
        uint _S363 = hq_0->prim_2;
        uint tri_3 = kernelContext_50->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_50->instances_0[inst_5];
        uint i0_1 = kernelContext_50->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_50->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_50->indices_0[tri_3 + 2U] + vo_3;

#line 1447
        InstXform_0 _S364 = loadInstXform_0(inst_5 + 4U, kernelContext_50);

#line 1447
        float3 _S365 = vertexPos_0(i0_1, kernelContext_50);

#line 1447
        thread InstXform_0 _S366 = _S364;

#line 1447
        float3 _S367 = xformPoint_0(&_S366, _S365);

#line 1447
        float3 _S368 = vertexPos_0(i1_1, kernelContext_50);

#line 1447
        thread InstXform_0 _S369 = _S364;

#line 1447
        float3 _S370 = xformPoint_0(&_S369, _S368);

#line 1447
        float3 _S371 = vertexPos_0(i2_1, kernelContext_50);

#line 1447
        thread InstXform_0 _S372 = _S364;

#line 1447
        float3 _S373 = xformPoint_0(&_S372, _S371);

#line 1453
        float3 e1_1 = _S370 - _S367;
        float3 e2_1 = _S373 - _S367;
        float3 _S374 = cross(e1_1, e2_1);

#line 1455
        float3 nOut_0 = normalize(_S374);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1457
        float3 ng_1;
        if(outside_1)
        {

#line 1458
            ng_1 = nOut_0;

#line 1458
        }
        else
        {

#line 1458
            ng_1 = - nOut_0;

#line 1458
        }

#line 1458
        float _S375 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S375) ;

#line 1461
        float b1_2;

#line 1461
        float b2_2;

#line 1467
        if(hq_0->hasBary_0)
        {

            float _S376 = hq_0->bary_2.y;

#line 1470
            b1_2 = hq_0->bary_2.x;

#line 1470
            b2_2 = _S376;

#line 1467
        }
        else
        {

#line 1474
            float3 e3_0 = hit_1 - _S367;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S377 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S378 = dot(e3_0, e1_1);

#line 1479
            float _S379 = dot(e3_0, e2_1);
            float _S380 = (d11_0 * _S379 - d12_0 * _S378) / _S377;

#line 1480
            b1_2 = (d22_0 * _S378 - d12_0 * _S379) / _S377;

#line 1480
            b2_2 = _S380;

#line 1467
        }

#line 1467
        uint lobeCls_0;

#line 1467
        float3 ns_2;

#line 1467
        float3 p_14;

#line 1467
        float3 n_12;

#line 1467
        float3 albedo_2;

#line 1483
        if(kernelContext_50->params_0[int(81)] != 0U)
        {

#line 1483
            float _S381 = opacityAt_0(_S362, _S363, float2(b1_2, b2_2), kernelContext_50);


            if(_S381 < 1.0f)
            {

#line 1486
                float _S382 = Rng_next_0(&rng_6);

#line 1486
                _S349 = _S382 >= _S381;

#line 1486
            }
            else
            {

#line 1486
                _S349 = false;

#line 1486
            }

#line 1486
            if(_S349)
            {
                uint miPass_0 = kernelContext_50->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_50->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1490
                    alive_0 = volDens_0 > 0.0f;

#line 1490
                }
                else
                {

#line 1490
                    alive_0 = false;

#line 1490
                }

#line 1490
                if(alive_0)
                {

#line 1490
                    alive_0 = outside_1;

#line 1490
                }
                else
                {

#line 1490
                    alive_0 = false;

#line 1490
                }

#line 1490
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_50->materials_0[miPass_0 + 28U], kernelContext_50->materials_0[miPass_0 + 29U], kernelContext_50->materials_0[miPass_0 + 30U]);
                    float3 _S383 = float3(1.0f) ;

#line 1493
                    float3 sigmaA_0 = ((_S383 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S384 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1494
                    k_6 = 0U;

#line 1494
                    ns_2 = _S384;

#line 1494
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1497
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1497
                            alive_0 = false;

#line 1497
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_1;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_50->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1506
                            bool _S385 = ((&wq_0)->next());

#line 1506
                            if(_S385)
                            {
                            }
                            else
                            {

#line 1506
                                break;
                            }

#line 1506
                        }
                        uint _S386 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1507
                        if(_S386 != 1U)
                        {

#line 1507
                            alive_0 = false;
                            break;
                        }

#line 1509
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S387 = ((&wq_0)->get_committed_instance_id());

#line 1511
                        uint _S388 = ((&wq_0)->get_committed_primitive_id());

#line 1511
                        float2 _S389 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1511
                        float _S390 = opacityAt_0(_S387, _S388, _S389, kernelContext_50);
                        if(_S390 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1515
                            ns_2 = wOrg_0;

#line 1515
                            wDist_0 = wDist_1;

#line 1497
                            continue;
                        }

#line 1497
                        alive_0 = true;

#line 1497
                        wDist_0 = wDist_1;

#line 1518
                        break;
                    }
                    if(alive_0)
                    {

#line 1520
                        p_14 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1520
                    }
                    else
                    {

#line 1520
                        p_14 = float3(0.0f) ;

#line 1520
                    }
                    if(hasEnv_0)
                    {

#line 1521
                        float3 _S391 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_50);

#line 1521
                        n_12 = _S391;

#line 1521
                    }
                    else
                    {

#line 1521
                        n_12 = _S358;

#line 1521
                    }

                    float3 _S392 = float3(0.0f) ;

#line 1523
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1524
                        if(lobeCls_0 < _S359)
                        {
                        }
                        else
                        {

#line 1524
                            albedo_2 = _S392;

#line 1524
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_50->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 7U])))));
                            float _S393 = sWi_0.y;

#line 1530
                            if(_S393 > 0.0f)
                            {

#line 1530
                                bool _S394 = occluded_0(hit_1 + ng_1 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_50);

#line 1530
                                _S349 = !_S394;

#line 1530
                            }
                            else
                            {

#line 1530
                                _S349 = false;

#line 1530
                            }

#line 1530
                            if(_S349)
                            {

#line 1530
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S393)) , _S392, float3(0.2800000011920929f) );

#line 1530
                            }
                            else
                            {

#line 1530
                                albedo_2 = _S392;

#line 1530
                            }

#line 1535
                            break;
                        }

#line 1524
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1524
                    }

#line 1524
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S383 - p_14) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2)), kernelContext_50);

#line 1540
                    if(!alive_0)
                    {

#line 1540
                        chan_1 = chan_2;

#line 1540
                        alive_0 = false;


                        break;
                    }

#line 1543
                    thr_1 = thr_1 * p_14;

#line 1490
                }

#line 1490
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1490
                chan_1 = chan_2;

#line 1490
                alive_0 = true;

#line 1548
                break;
            }

#line 1483
        }

#line 1483
        float3 _S395 = float3(9.9999997473787516e-05f) ;

#line 1552
        float3 _S396 = ng_1 * _S395;

#line 1552
        float3 _S397 = hit_1 + _S396;
        bool _S398 = depth_6 == 1U;

#line 1553
        if(_S398)
        {

#line 1553
            _S349 = st_2->gi_0;

#line 1553
        }
        else
        {

#line 1553
            _S349 = false;

#line 1553
        }

#line 1553
        if(_S349)
        {

            uint _S399 = restirBase_0(pixel_8, kernelContext_50->params_0[int(6)] & 1U);

#line 1556
            k_6 = 0U;
            for(;;)
            {

#line 1557
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1557
                    break;
                }
                *(kernelContext_50->restir_0+(_S399 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_50->restir_0+(_S399 + 19U + k_6)) = ng_1[k_6];

#line 1557
                k_6 = k_6 + 1U;

#line 1557
            }

#line 1562
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1553
        }

#line 1567
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1567
        float3 _S400 = vertexNormal_0(i0_1, kernelContext_50);

#line 1567
        float3 _S401 = vertexNormal_0(i1_1, kernelContext_50);

#line 1567
        float3 _S402 = vertexNormal_0(i2_1, kernelContext_50);

#line 1567
        float3 _S403 = float3(b0_1) ;



        float3 nsObj_1 = _S403 * _S400 + float3(b1_2)  * _S401 + float3(b2_2)  * _S402;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1573
            thread InstXform_0 _S404 = _S364;

#line 1573
            NormalXform_0 _S405 = makeNormalXform_0(&_S404);

#line 1573
            thread NormalXform_0 _S406 = _S405;

#line 1573
            float3 _S407 = xformNormal_0(&_S406, _S400);

#line 1573
            thread NormalXform_0 _S408 = _S405;

#line 1573
            float3 _S409 = xformNormal_0(&_S408, _S401);

#line 1573
            thread NormalXform_0 _S410 = _S405;

#line 1573
            float3 _S411 = xformNormal_0(&_S410, _S402);

#line 1579
            float3 ns_3 = normalize(_S403 * _S407 + float3(b1_2)  * _S409 + float3(b2_2)  * _S411);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1580
                ns_2 = - ns_3;

#line 1580
            }
            else
            {

#line 1580
                ns_2 = ns_3;

#line 1580
            }

#line 1580
            p_14 = shadingPointOffset_0(hit_1, _S367, _S370, _S373, _S407, _S409, _S411, b1_2, b2_2, ng_1) + _S396;

#line 1573
        }
        else
        {

#line 1573
            ns_2 = nOut_0;

#line 1573
            p_14 = _S397;

#line 1573
        }

#line 1585
        if(outside_1)
        {

#line 1585
            n_12 = ns_2;

#line 1585
        }
        else
        {

#line 1585
            n_12 = - ns_2;

#line 1585
        }


        uint _S412 = inst_5 + 2U;

#line 1588
        uint mi_2 = kernelContext_50->instances_0[_S412] * 32U;
        float3 albedo_3 = float3(kernelContext_50->materials_0[mi_2], kernelContext_50->materials_0[mi_2 + 1U], kernelContext_50->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_50->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_50->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_50->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_50->materials_0[mi_2 + 13U]);
        float2 _S413 = float2(1.0f) ;
        float3 _S414 = float3(1.0f) ;

#line 1596
        bool _S415;

#line 1596
        float3 texEmission_0;

#line 1596
        float3 n_13;

#line 1596
        float3 n_14;

#line 1596
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            uint _S416 = 2U * i0_1;

#line 1599
            float2 uv0_2 = float2(kernelContext_50->uvs_0[_S416], kernelContext_50->uvs_0[_S416 + 1U]);
            uint _S417 = 2U * i1_1;
            uint _S418 = 2U * i2_1;
            float2 _S419 = float2(kernelContext_50->uvs_0[_S417], kernelContext_50->uvs_0[_S417 + 1U]) - uv0_2;

#line 1602
            float2 _S420 = float2(kernelContext_50->uvs_0[_S418], kernelContext_50->uvs_0[_S418 + 1U]) - uv0_2;

#line 1602
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S419 + float2(b2_2)  * _S420;


            float _S421 = _S419.x;

#line 1605
            float _S422 = _S420.y;

#line 1605
            float _S423 = _S421 * _S422;

#line 1605
            float _S424 = _S419.y;

#line 1605
            float _S425 = _S420.x;

#line 1605
            float uvPerWorld_0 = sqrt(abs(_S423 - _S424 * _S425) / max(length(_S374), 9.99999968265522539e-21f));
            float _S426 = st_2->pathLen_0;

#line 1606
            float _S427 = pf_0(27U, kernelContext_50);

#line 1606
            float footprint_1 = _S426 * _S427 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1607
                float3 _S428 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1607
                albedo_2 = albedo_3 * _S428;

#line 1607
            }
            else
            {

#line 1607
                albedo_2 = albedo_3;

#line 1607
            }

            if(texMR_0 > 0U)
            {

#line 1609
                float3 _S429 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1609
                texRM_0 = _S429.yz;

#line 1609
            }
            else
            {

#line 1609
                texRM_0 = _S413;

#line 1609
            }

            if(texEm_0 > 0U)
            {

#line 1611
                float3 _S430 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1611
                texEmission_0 = _S430;

#line 1611
            }
            else
            {

#line 1611
                texEmission_0 = _S414;

#line 1611
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S423 - _S425 * _S424;

#line 1616
                float3 _S431 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S422)  - e2_1 * float3(_S424) ) / _S431;
                float3 dPdv_1 = (e2_1 * float3(_S421)  - e1_1 * float3(_S425) ) / _S431;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1620
                    _S415 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1620
                }
                else
                {

#line 1620
                    _S415 = false;

#line 1620
                }

#line 1620
                if(_S415)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1624
                        n_13 = - bt_2;

#line 1624
                    }
                    else
                    {

#line 1624
                        n_13 = bt_2;

#line 1624
                    }

#line 1624
                    float3 _S432 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_50);

                    float3 nt_1 = _S432 * float3(2.0f)  - float3(1.0f) ;
                    uint _S433 = mi_2 + 14U;

#line 1627
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_50->materials_0[_S433]))  * tg_3 + float3((nt_1.y * kernelContext_50->materials_0[_S433]))  * n_13 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1628
                        n_14 = ns_4;

#line 1628
                    }
                    else
                    {

#line 1628
                        n_14 = - ns_4;

#line 1628
                    }

#line 1628
                    n_13 = n_14;

#line 1620
                }
                else
                {

#line 1620
                    n_13 = n_12;

#line 1620
                }

#line 1613
            }
            else
            {

#line 1613
                n_13 = n_12;

#line 1613
            }

#line 1597
        }
        else
        {

#line 1597
            n_13 = n_12;

#line 1597
            texEmission_0 = _S414;

#line 1597
            texRM_0 = _S413;

#line 1597
            albedo_2 = albedo_3;

#line 1597
        }

#line 1634
        float woN_0 = dot(n_13, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1635
            n_14 = normalize(n_13 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1635
        }
        else
        {

#line 1635
            n_14 = n_13;

#line 1635
        }


        float3 _S434 = float3(kernelContext_50->materials_0[mi_2 + 3U], kernelContext_50->materials_0[mi_2 + 4U], kernelContext_50->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1640
            uint _S435 = emitMask_0(_S362, kernelContext_50);

#line 1640
            uint _S436 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_50);

#line 1640
            _S415 = (_S435 & _S436) == 0U;

#line 1640
        }
        else
        {

#line 1640
            _S415 = false;

#line 1640
        }

#line 1640
        float3 le_1;

#line 1640
        if(_S415)
        {

#line 1640
            le_1 = float3(0.0f) ;

#line 1640
        }
        else
        {

#line 1640
            le_1 = _S434;

#line 1640
        }

#line 1640
        bool _S437;

#line 1640
        bool _S438;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_50->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1646
                _S437 = eb_0 != 0U;

#line 1646
            }
            else
            {

#line 1646
                _S437 = false;

#line 1646
            }

#line 1646
            if(_S437)
            {
                uint e_2 = (eb_0 - 1U + _S363) * 16U;
                float _S439 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1650
                    _S438 = _S398;

#line 1650
                }
                else
                {

#line 1650
                    _S438 = false;

#line 1650
                }

#line 1650
                if(_S438)
                {

#line 1650
                    wB_0 = 1.0f;

#line 1650
                }
                else
                {

#line 1650
                    wB_0 = 1.0f - wDist_0;

#line 1650
                }

#line 1650
                float pl_1 = wB_0 * kernelContext_50->emitters_0[e_2 + 13U] * _S375 * _S375 / (kernelContext_50->emitters_0[e_2 + 12U] * _S439);

#line 1650
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1646
            }
            else
            {

#line 1646
                wB_0 = 1.0f;

#line 1646
            }

#line 1653
            float3 _S440 = thr_1 * le_1 * float3(wB_0) ;

#line 1653
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S440, kernelContext_50);
            if(_S398)
            {

#line 1654
                _S438 = st_2->gi_0;

#line 1654
            }
            else
            {

#line 1654
                _S438 = false;

#line 1654
            }

#line 1654
            if(_S438)
            {


                uint _S441 = restirScratch_0(pixel_8) + 18U;

#line 1658
                k_6 = 0U;
                for(;;)
                {

#line 1659
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1659
                        break;
                    }

#line 1660
                    float device* _S442 = kernelContext_50->restir_0+(_S441 + k_6);

#line 1660
                    *_S442 = *_S442 + _S440[k_6];

#line 1659
                    k_6 = k_6 + 1U;

#line 1659
                }

#line 1654
            }

#line 1642
        }

#line 1663
        float metallic_1 = kernelContext_50->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_50->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_50->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_50->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_50->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1668
            _S437 = transmission_2 > 0.0f;

#line 1668
        }
        else
        {

#line 1668
            _S437 = false;

#line 1668
        }

#line 1668
        float eta_2;

#line 1668
        float sss_0;

#line 1668
        float3 thr_2;

#line 1668
        if(_S437)
        {


            if(chan_2 < int(0))
            {
                float _S443 = Rng_next_0(&rng_6);

#line 1674
                int _S444 = min(int(_S443 * 3.0f), int(2));
                if(_S444 == int(0))
                {

#line 1675
                    wB_0 = 1.0f;

#line 1675
                }
                else
                {

#line 1675
                    wB_0 = 0.0f;

#line 1675
                }

#line 1675
                if(_S444 == int(1))
                {

#line 1675
                    eta_2 = 1.0f;

#line 1675
                }
                else
                {

#line 1675
                    eta_2 = 0.0f;

#line 1675
                }

#line 1675
                if(_S444 == int(2))
                {

#line 1675
                    sss_0 = 1.0f;

#line 1675
                }
                else
                {

#line 1675
                    sss_0 = 0.0f;

#line 1675
                }

#line 1675
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1675
                chan_1 = _S444;

#line 1675
                thr_2 = thr_3;

#line 1672
            }
            else
            {

#line 1672
                chan_1 = chan_2;

#line 1672
                thr_2 = thr_1;

#line 1672
            }

#line 1672
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1668
        }
        else
        {

#line 1668
            wB_0 = ior_2;

#line 1668
            chan_1 = chan_2;

#line 1668
            thr_2 = thr_1;

#line 1668
        }

#line 1681
        if(_S398)
        {

#line 1681
            _S438 = st_2->gi_0;

#line 1681
        }
        else
        {

#line 1681
            _S438 = false;

#line 1681
        }

#line 1681
        bool _S445;

#line 1681
        if(_S438)
        {

#line 1681
            _S445 = transmission_2 > 0.0f;

#line 1681
        }
        else
        {

#line 1681
            _S445 = false;

#line 1681
        }

#line 1681
        if(_S445)
        {

#line 1682
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1681
        }

        float _S446 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1684
            eta_2 = wB_0;

#line 1684
        }
        else
        {

#line 1684
            eta_2 = 1.0f / wB_0;

#line 1684
        }

        if(sssCompiled_0)
        {

#line 1686
            sss_0 = kernelContext_50->materials_0[mi_2 + 24U];

#line 1686
        }
        else
        {

#line 1686
            sss_0 = 0.0f;

#line 1686
        }

#line 1686
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1687
            sssRad_1 = float3(kernelContext_50->materials_0[mi_2 + 25U], kernelContext_50->materials_0[mi_2 + 26U], kernelContext_50->materials_0[mi_2 + 27U]);

#line 1687
        }
        else
        {

#line 1687
            sssRad_1 = float3(0.0f) ;

#line 1687
        }
        float _S447 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1688
        bool _S448;
        if(sssCompiled_0)
        {

#line 1689
            _S448 = outside_1;

#line 1689
        }
        else
        {

#line 1689
            _S448 = false;

#line 1689
        }

#line 1689
        bool _S449;

#line 1689
        if(_S448)
        {

#line 1689
            _S449 = sss_0 > 0.0010000000474974513f;

#line 1689
        }
        else
        {

#line 1689
            _S449 = false;

#line 1689
        }

#line 1689
        bool _S450;

#line 1689
        if(_S449)
        {

#line 1689
            _S450 = _S447 > 9.9999997473787516e-06f;

#line 1689
        }
        else
        {

#line 1689
            _S450 = false;

#line 1689
        }

#line 1689
        bool _S451;

#line 1689
        if(_S450)
        {

#line 1689
            _S451 = metallic_1 < 0.99900001287460327f;

#line 1689
        }
        else
        {

#line 1689
            _S451 = false;

#line 1689
        }

#line 1689
        bool useRwSss_0;

#line 1689
        if(_S451)
        {

#line 1689
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1689
        }
        else
        {

#line 1689
            useRwSss_0 = false;

#line 1689
        }

#line 1689
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1690
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1690
        }
        else
        {

#line 1690
            sssEff_0 = 0.0f;

#line 1690
        }

        thread float3 T_2;

#line 1692
        thread float3 B_2;
        basis_0(n_14, &T_2, &B_2);
        float _S452 = max(dot(wo_1, n_14), 9.9999997473787516e-05f);

#line 1694
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S452);
        float fSel_1 = fresnelDielectric_0(_S452, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S446;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1706
        bool _S453;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 1707
            _S453 = transmission_2 > 0.0f;

#line 1707
        }
        else
        {

#line 1707
            _S453 = false;

#line 1707
        }

#line 1707
        bool _S454;

#line 1707
        if(_S453)
        {

#line 1707
            _S454 = rough_1 > 0.0f;

#line 1707
        }
        else
        {

#line 1707
            _S454 = false;

#line 1707
        }

#line 1707
        if(_S454)
        {

#line 1707
            float _S455 = dielectricAlbedo_0(_S452, rough_1, wB_0, outside_1, kernelContext_50);
            (&surf_3)->tComp_0 = 1.0f / max(_S455, 0.10000000149011612f);

#line 1707
        }

#line 1707
        float _S456;


        if(outside_1)
        {

#line 1710
            _S456 = kernelContext_50->materials_0[mi_2 + 15U];

#line 1710
        }
        else
        {

#line 1710
            _S456 = 0.0f;

#line 1710
        }

#line 1710
        (&surf_3)->coat_0 = _S456;
        uint _S457 = mi_2 + 16U;

#line 1711
        (&surf_3)->coatAlpha_0 = max(kernelContext_50->materials_0[_S457] * kernelContext_50->materials_0[_S457], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S452, 1.5f);
        (&surf_3)->coatP_0 = _S456 * coatF_0;

#line 1713
        float3 _S458;
        if(outside_1)
        {

#line 1714
            _S458 = float3(kernelContext_50->materials_0[mi_2 + 18U], kernelContext_50->materials_0[mi_2 + 19U], kernelContext_50->materials_0[mi_2 + 20U]);

#line 1714
        }
        else
        {

#line 1714
            _S458 = float3(0.0f) ;

#line 1714
        }

#line 1714
        (&surf_3)->sheenColor_0 = _S458;
        float _S459 = max(_S458.x, max(_S458.y, _S458.z));
        float _S460 = max(kernelContext_50->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S460 * _S460;

#line 1717
        float _S461;
        if(_S459 > 0.0f)
        {

#line 1718
            float _S462 = sheenAlbedo_0(_S452, _S460, kernelContext_50);

#line 1718
            _S461 = _S459 * _S462;

#line 1718
        }
        else
        {

#line 1718
            _S461 = 0.0f;

#line 1718
        }

#line 1718
        (&surf_3)->sheenP_0 = _S461;

#line 1718
        bool _S463;

#line 1725
        if(sssCompiled_0)
        {

#line 1725
            _S463 = sssEff_0 > 0.0f;

#line 1725
        }
        else
        {

#line 1725
            _S463 = false;

#line 1725
        }

#line 1725
        float metallic_2;

#line 1725
        float transmission_3;

#line 1725
        float diffSurfaceShare_0;

#line 1725
        float neeSurfaceScale_0;

#line 1725
        float fSel_2;

#line 1725
        float pSssBranch_0;

#line 1725
        float3 p_15;

#line 1725
        float3 n_15;

#line 1725
        float3 woL_7;

#line 1725
        float3 ng_2;

#line 1725
        float3 hit_2;

#line 1725
        float3 thr_4;

#line 1725
        float3 albedo_4;

#line 1725
        if(_S463)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S464 = Rng_next_0(&rng_6);

#line 1729
            if(_S464 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1731
                thread float3 ngExit_1;

#line 1731
                thread float3 nExit_1;

#line 1731
                thread float3 rwThr_1;

#line 1731
                bool _S465 = randomWalkSss_0(_S362, hit_1, ng_1, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_50);
                if(!_S465)
                {

#line 1732
                    alive_0 = false;

#line 1732
                    thr_1 = thr_2;
                    break;
                }


                float3 _S466 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S467 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1745
                (&surf_3)->albedo_1 = _S414;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = float3(0.0f) ;

#line 1752
                metallic_2 = 0.0f;

#line 1752
                transmission_3 = 0.0f;

#line 1752
                p_15 = _S466;

#line 1752
                n_15 = nExit_1;

#line 1752
                woL_7 = _S467;

#line 1752
                diffSurfaceShare_0 = 1.0f;

#line 1752
                neeSurfaceScale_0 = 1.0f;

#line 1752
                fSel_2 = 0.0f;

#line 1752
                pSssBranch_0 = 0.0f;

#line 1752
                ng_2 = ngExit_1;

#line 1752
                hit_2 = pExit_1;

#line 1752
                thr_4 = thr_5;

#line 1752
                albedo_4 = _S414;

#line 1729
            }
            else
            {

#line 1757
                float _S468 = 1.0f - sssEff_0;
                float _S469 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1758
                metallic_2 = metallic_1;

#line 1758
                transmission_3 = transmission_2;

#line 1758
                p_15 = p_14;

#line 1758
                n_15 = n_14;

#line 1758
                woL_7 = woL_6;

#line 1758
                diffSurfaceShare_0 = _S468;

#line 1758
                neeSurfaceScale_0 = _S469;

#line 1758
                fSel_2 = fSel_1;

#line 1758
                pSssBranch_0 = pSssBranch_1;

#line 1758
                ng_2 = ng_1;

#line 1758
                hit_2 = hit_1;

#line 1758
                thr_4 = thr_2;

#line 1758
                albedo_4 = albedo_2;

#line 1729
            }

#line 1725
        }
        else
        {

#line 1725
            metallic_2 = metallic_1;

#line 1725
            transmission_3 = transmission_2;

#line 1725
            p_15 = p_14;

#line 1725
            n_15 = n_14;

#line 1725
            woL_7 = woL_6;

#line 1725
            diffSurfaceShare_0 = 1.0f;

#line 1725
            neeSurfaceScale_0 = 1.0f;

#line 1725
            fSel_2 = fSel_1;

#line 1725
            pSssBranch_0 = 0.0f;

#line 1725
            ng_2 = ng_1;

#line 1725
            hit_2 = hit_1;

#line 1725
            thr_4 = thr_2;

#line 1725
            albedo_4 = albedo_2;

#line 1725
        }

#line 1725
        bool _S470;

#line 1764
        if(nrcCompiled_0)
        {

#line 1764
            _S470 = kernelContext_50->params_0[int(44)] != 0U;

#line 1764
        }
        else
        {

#line 1764
            _S470 = false;

#line 1764
        }

#line 1764
        bool _S471;

#line 1764
        if(_S470)
        {

#line 1764
            _S471 = _S398;

#line 1764
        }
        else
        {

#line 1764
            _S471 = false;

#line 1764
        }

#line 1764
        bool _S472;

#line 1764
        if(_S471)
        {

#line 1764
            _S472 = cls_4 == 0U;

#line 1764
        }
        else
        {

#line 1764
            _S472 = false;

#line 1764
        }

#line 1764
        bool _S473;

#line 1764
        if(_S472)
        {

#line 1764
            _S473 = !st_2->gi_0;

#line 1764
        }
        else
        {

#line 1764
            _S473 = false;

#line 1764
        }

#line 1764
        bool _S474;

#line 1764
        if(_S473)
        {

#line 1764
            bool _S475 = nrcFallback_0(pixel_8, kernelContext_50);

#line 1764
            _S474 = !_S475;

#line 1764
        }
        else
        {

#line 1764
            _S474 = false;

#line 1764
        }

#line 1764
        bool _S476;
        if(_S474)
        {

#line 1765
            _S476 = metallic_2 == 0.0f;

#line 1765
        }
        else
        {

#line 1765
            _S476 = false;

#line 1765
        }

#line 1765
        bool _S477;

#line 1765
        if(_S476)
        {

#line 1765
            _S477 = transmission_3 == 0.0f;

#line 1765
        }
        else
        {

#line 1765
            _S477 = false;

#line 1765
        }

#line 1765
        bool _S478;

#line 1765
        if(_S477)
        {

#line 1765
            _S478 = ((&surf_3)->coat_0) == 0.0f;

#line 1765
        }
        else
        {

#line 1765
            _S478 = false;

#line 1765
        }

#line 1765
        bool _S479;

#line 1765
        if(_S478)
        {

#line 1765
            _S479 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1765
        }
        else
        {

#line 1765
            _S479 = false;

#line 1765
        }

#line 1765
        bool nrcCut_0;

#line 1765
        if(_S479)
        {

#line 1765
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 1765
        }
        else
        {

#line 1765
            nrcCut_0 = false;

#line 1765
        }

#line 1765
        k_6 = 0U;



        for(;;)
        {

#line 1769
            if(k_6 < _S359)
            {
            }
            else
            {

#line 1769
                break;
            }
            uint o_6 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_50->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_50->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_50->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[o_6 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_50->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_50->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_50->lights_0[o_6 + 7U]))));

            bool virt_0 = kernelContext_50->lights_0[o_6] == 3U;
            if(virt_0)
            {

#line 1776
                if(alive_0)
                {

#line 1776
                    _S350 = depth_6 == 0U;

#line 1776
                }
                else
                {

#line 1776
                    _S350 = false;

#line 1776
                }

#line 1776
                _S350 = !_S350;

#line 1776
            }
            else
            {

#line 1776
                _S350 = false;

#line 1776
            }

#line 1776
            if(_S350)
            {

#line 1777
                k_6 = k_6 + 1U;

#line 1769
                continue;
            }

#line 1779
            uint _S480 = kernelContext_50->lights_0[o_6 + 14U];

#line 1779
            uint _S481 = recvMask_0(_S362, kernelContext_50);

#line 1779
            if((_S480 & _S481) == 0U)
            {

#line 1780
                k_6 = k_6 + 1U;

#line 1769
                continue;
            }

#line 1784
            if(kernelContext_50->lights_0[o_6] == 1U)
            {

#line 1784
                _S351 = true;

#line 1784
            }
            else
            {

#line 1784
                _S351 = virt_0;

#line 1784
            }

#line 1784
            if(_S351)
            {

#line 1784
                wi_6 = - normalize(vec_0);

#line 1784
                dist_4 = 1.00000001504746622e+30f;

#line 1784
                li_0 = col_0;

#line 1784
            }
            else
            {

#line 1792
                float3 toL_1 = vec_0 - p_15;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S482 = o_6 + 15U;

#line 1797
                if(kernelContext_50->lights_0[_S482] != 0U)
                {

#line 1797
                    float _S483 = iesFactor_0(kernelContext_50->lights_0[_S482] - 1U, - wi_7, kernelContext_50);

#line 1797
                    wi_6 = li_1 * float3(_S483) ;

#line 1797
                }
                else
                {

#line 1797
                    wi_6 = li_1;

#line 1797
                }

                if(kernelContext_50->lights_0[o_6] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_50->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_50->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_50->lights_0[o_6 + 10U])))), - wi_7) * (as_type<float>((kernelContext_50->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_50->lights_0[o_6 + 12U]))));

#line 1802
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1799
                }
                else
                {

#line 1799
                    li_0 = wi_6;

#line 1799
                }

#line 1799
                wi_6 = wi_7;

#line 1799
                dist_4 = dist_5;

#line 1784
            }

#line 1806
            float c_12 = dot(n_15, wi_6);
            if(c_12 > 0.0f)
            {

#line 1807
                bool _S484 = occluded_0(p_15, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_50);


                if(alive_0)
                {

#line 1810
                    track_0 = depth_6 == 0U;

#line 1810
                }
                else
                {

#line 1810
                    track_0 = false;

#line 1810
                }
                bool _S485 = !_S484;

#line 1811
                if(_S485)
                {

#line 1811
                    chooseEnv_0 = true;

#line 1811
                }
                else
                {

#line 1811
                    chooseEnv_0 = track_0;

#line 1811
                }

#line 1811
                if(chooseEnv_0)
                {
                    float3 _S486 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1813
                    thread Surface_0 _S487 = surf_3;

#line 1813
                    Lobes_0 _S488 = evalLobes_0(&_S487, woL_7, _S486, kernelContext_50);

#line 1813
                    thread Lobes_0 l_4 = _S488;
                    float3 _S489 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1814
                    (&l_4)->diffuse_0 = _S489;
                    float3 cd_1 = thr_4 * _S489 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S485)
                    {

#line 1817
                        _S352 = !virt_0;

#line 1817
                    }
                    else
                    {

#line 1817
                        _S352 = false;

#line 1817
                    }

#line 1817
                    if(_S352)
                    {

#line 1817
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_1, cd_1, cs_1, kernelContext_50);

#line 1817
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1821
                            vv_0 = 0.0f;

#line 1821
                        }
                        else
                        {

#line 1821
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1821
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S484)
                        {

#line 1823
                            us_0 = 0.0f;

#line 1823
                        }
                        else
                        {

#line 1823
                            us_0 = vv_0;

#line 1823
                        }

#line 1823
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S490 = kernelContext_50->lights_0[o_6 + 13U];

#line 1824
                        float3 _S491 = float3(c_12) ;

#line 1824
                        float3 _S492 = cd_1 / _S491;

#line 1824
                        float3 _S493 = cs_1 / _S491;

#line 1824
                        if(_S484)
                        {

#line 1824
                            _S353 = 0.0f;

#line 1824
                        }
                        else
                        {

#line 1824
                            _S353 = 1.0f;

#line 1824
                        }

#line 1824
                        if(_S484)
                        {

#line 1824
                            _S354 = 0.0f;

#line 1824
                        }
                        else
                        {

#line 1824
                            _S354 = c_12;

#line 1824
                        }

#line 1824
                        addSlot_0(pixel_8, _S490, _S492, _S493, wi_6, _S353, _S354, kernelContext_50);

#line 1819
                    }

#line 1811
                }

#line 1807
            }

#line 1769
            k_6 = k_6 + 1U;

#line 1769
        }

#line 1833
        uint _S494 = _S362 + 1U;

#line 1833
        uint objMat_4 = packObjMat_0(_S494, kernelContext_50->instances_0[_S412] + 1U);

#line 1833
        float _S495 = pf_0(11U, kernelContext_50);

#line 1833
        float _S496 = pf_0(15U, kernelContext_50);

#line 1833
        float _S497 = pf_0(19U, kernelContext_50);
        float3 camOrg_0 = float3(_S495, _S496, _S497);

#line 1834
        float _S498 = pf_0(10U, kernelContext_50);

#line 1834
        float _S499 = pf_0(14U, kernelContext_50);

#line 1834
        float _S500 = pf_0(18U, kernelContext_50);

        float _S501 = max(dot(p_15 - camOrg_0, - float3(_S498, _S499, _S500)), 0.0f);
        if(restirCompiled_0)
        {

#line 1837
            _S350 = depth_6 == 0U;

#line 1837
        }
        else
        {

#line 1837
            _S350 = false;

#line 1837
        }

#line 1837
        if(_S350)
        {

#line 1837
            _S351 = kernelContext_50->params_0[int(36)] != 0U;

#line 1837
        }
        else
        {

#line 1837
            _S351 = false;

#line 1837
        }

#line 1837
        bool _S502;

#line 1837
        bool suits_0;

#line 1837
        bool ok_0;

#line 1837
        bool reDI_0;

#line 1837
        bool reGI_0;

#line 1837
        if(_S351)
        {

#line 1837
            float _S503 = pf_0(3U, kernelContext_50);

            if(_S503 == 0.0f)
            {

#line 1839
                chooseEnv_0 = transmission_3 == 0.0f;

#line 1839
            }
            else
            {

#line 1839
                chooseEnv_0 = false;

#line 1839
            }

#line 1839
            if(chooseEnv_0)
            {

#line 1839
                _S352 = sssEff_0 <= 0.0099999997764825821f;

#line 1839
            }
            else
            {

#line 1839
                _S352 = false;

#line 1839
            }

#line 1839
            if(_S352)
            {

#line 1839
                _S502 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1839
            }
            else
            {

#line 1839
                _S502 = false;

#line 1839
            }
            if(_S502)
            {

#line 1840
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1840
                    suits_0 = true;

#line 1840
                }
                else
                {

#line 1840
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1840
                }

#line 1840
            }
            else
            {

#line 1840
                suits_0 = false;

#line 1840
            }
            if(suits_0)
            {

#line 1841
                ok_0 = (kernelContext_50->params_0[int(36)] & 1U) != 0U;

#line 1841
            }
            else
            {

#line 1841
                ok_0 = false;

#line 1841
            }

#line 1841
            if(ok_0)
            {

#line 1841
                reDI_0 = emitterCount_0 > 0U;

#line 1841
            }
            else
            {

#line 1841
                reDI_0 = false;

#line 1841
            }

            if(suits_0)
            {

#line 1843
                track_0 = (kernelContext_50->params_0[int(36)] & 2U) != 0U;

#line 1843
            }
            else
            {

#line 1843
                track_0 = false;

#line 1843
            }

#line 1843
            if(track_0)
            {

#line 1843
                reGI_0 = !alive_0;

#line 1843
            }
            else
            {

#line 1843
                reGI_0 = false;

#line 1843
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = reGI_0;
            if(suits_0)
            {

#line 1846
                restirGbuffer_0(pixel_8, p_15, n_15, _S501, (&surf_3)->alpha_3, objMat_4, kernelContext_50);


                if(reGI_0)
                {

#line 1849
                    thread Surface_0 _S504 = surf_3;

#line 1849
                    restirGIPrepare_0(pixel_8, objMat_4, p_15, n_15, _S501, &_S504, T_2, B_2, woL_7, &rng_6, kernelContext_50);

#line 1849
                }

#line 1846
            }
            else
            {

#line 1846
                restirClear_0(pixel_8, kernelContext_50);

#line 1846
            }

#line 1837
        }
        else
        {

#line 1837
            reDI_0 = false;

#line 1837
        }

#line 1855
        if(reDI_0)
        {

#line 1855
            uint _S505 = recvMask_0(_S362, kernelContext_50);

#line 1855
            thread Surface_0 _S506 = surf_3;

#line 1855
            RestirPick_0 _S507 = restirDI_0(pixel_8, _S505, objMat_4, p_15, n_15, _S501, &_S506, T_2, B_2, woL_7, &rng_6, kernelContext_50);


            if(_S507.valid_0)
            {


                uint _S508 = _S507.e_1 - 1U;

#line 1862
                uint _S509 = recvMask_0(_S362, kernelContext_50);

#line 1860
                thread float3 wi_8;

#line 1860
                thread float3 g_4;
                thread float dist_6;

#line 1861
                thread float cosi_5;

#line 1861
                thread float plsa_5;

#line 1861
                bool _S510 = restirLight_0(_S508, _S509, _S507.x_6, p_15, n_15, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_50);


                bool _S511 = !_S507.occ_0;

#line 1864
                if(_S511)
                {

#line 1864
                    chooseEnv_0 = true;

#line 1864
                }
                else
                {

#line 1864
                    chooseEnv_0 = alive_0;

#line 1864
                }

#line 1864
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1866
                    thread Surface_0 _S512 = surf_3;

#line 1866
                    float _S513 = restirMis_0(&_S512, woL_7, wiL_6, plsa_5);

#line 1866
                    thread Surface_0 _S514 = surf_3;

#line 1866
                    Lobes_0 _S515 = evalLobes_0(&_S514, woL_7, wiL_6, kernelContext_50);

#line 1866
                    float3 _S516 = float3((_S513 * _S507.W_0)) ;


                    float3 cd_2 = thr_4 * _S515.diffuse_0 * g_4 * _S516;
                    float3 cs_2 = thr_4 * _S515.specular_1 * g_4 * _S516;
                    if(_S511)
                    {

#line 1871
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_50);

#line 1871
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S507.occ_0)
                        {

#line 1877
                            dist_4 = 0.0f;

#line 1877
                        }
                        else
                        {

#line 1877
                            dist_4 = vv_1;

#line 1877
                        }

#line 1877
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S517 = cd_2 / float3(cosi_5) ;

#line 1878
                        float3 _S518 = cs_2 / float3(cosi_5) ;

#line 1878
                        float3 _S519 = wi_8;

#line 1878
                        if(_S507.occ_0)
                        {

#line 1878
                            vv_0 = 0.0f;

#line 1878
                        }
                        else
                        {

#line 1878
                            vv_0 = 1.0f;

#line 1878
                        }

#line 1878
                        if(_S507.occ_0)
                        {

#line 1878
                            us_0 = 0.0f;

#line 1878
                        }
                        else
                        {

#line 1878
                            us_0 = cosi_5;

#line 1878
                        }

#line 1878
                        addSlot_0(pixel_8, 3U, _S517, _S518, _S519, vv_0, us_0, kernelContext_50);

#line 1873
                    }

#line 1864
                }

#line 1858
            }

#line 1855
        }

#line 1885
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 1886
            if(hasEnv_0)
            {

#line 1886
                dist_4 = 1.0f;

#line 1886
            }
            else
            {

#line 1886
                dist_4 = 0.0f;

#line 1886
            }

#line 1886
        }
        else
        {

#line 1886
            dist_4 = wDist_0;

#line 1886
        }
        if(hasEnv_0)
        {

#line 1887
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1887
        }
        else
        {

#line 1887
            chooseEnv_0 = false;

#line 1887
        }
        if(emitterCount_0 > 0U)
        {

#line 1888
            _S352 = !chooseEnv_0;

#line 1888
        }
        else
        {

#line 1888
            _S352 = false;

#line 1888
        }

#line 1888
        if(_S352)
        {

#line 1888
            _S502 = !reDI_0;

#line 1888
        }
        else
        {

#line 1888
            _S502 = false;

#line 1888
        }

#line 1888
        if(_S502)
        {
            float ue_1 = Rng_next_0(&rng_6);
            float ua_1 = Rng_next_0(&rng_6);
            float ub_1 = Rng_next_0(&rng_6);

            uint e_3 = sampleAlias_0(kernelContext_50->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_8 = float3(kernelContext_50->emitters_0[e_3], kernelContext_50->emitters_0[e_3 + 1U], kernelContext_50->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_50->emitters_0[e_3 + 3U], kernelContext_50->emitters_0[e_3 + 4U], kernelContext_50->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_50->emitters_0[e_3 + 6U], kernelContext_50->emitters_0[e_3 + 7U], kernelContext_50->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_8 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_15;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_8, c_13 - a_8)), wi_9));
            float cosi_6 = dot(n_15, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1906
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1906
            }
            else
            {

#line 1906
                suits_0 = false;

#line 1906
            }

#line 1906
            if(suits_0)
            {

#line 1906
                uint _S520 = (as_type<uint>((kernelContext_50->emitters_0[e_3 + 14U])));

#line 1906
                uint _S521 = recvMask_0(_S362, kernelContext_50);

#line 1906
                ok_0 = (_S520 & _S521) != 0U;

#line 1906
            }
            else
            {

#line 1906
                ok_0 = false;

#line 1906
            }

#line 1906
            if(ok_0)
            {

#line 1906
                bool _S522 = occluded_0(p_15, wi_9, dist_7 * 0.99900001287460327f, kernelContext_50);


                if(alive_0)
                {

#line 1909
                    track_0 = depth_6 == 0U;

#line 1909
                }
                else
                {

#line 1909
                    track_0 = false;

#line 1909
                }
                bool _S523 = !_S522;

#line 1910
                if(_S523)
                {

#line 1910
                    reGI_0 = true;

#line 1910
                }
                else
                {

#line 1910
                    reGI_0 = track_0;

#line 1910
                }

#line 1910
                if(reGI_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_50->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_50->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1913
                    thread Surface_0 _S524 = surf_3;

#line 1913
                    float _S525 = reflectivePdf_0(&_S524, woL_7, wiL_7);

                    if(nrcCut_0)
                    {

#line 1915
                        vv_0 = 1.0f;

#line 1915
                    }
                    else
                    {

#line 1915
                        float _S526 = pl_2 * pl_2;

#line 1915
                        vv_0 = _S526 / (_S526 + _S525 * _S525);

#line 1915
                    }
                    float3 le_2 = float3(kernelContext_50->emitters_0[e_3 + 9U], kernelContext_50->emitters_0[e_3 + 10U], kernelContext_50->emitters_0[e_3 + 11U]);

#line 1916
                    thread Surface_0 _S527 = surf_3;

#line 1916
                    Lobes_0 _S528 = evalLobes_0(&_S527, woL_7, wiL_7, kernelContext_50);
                    thread Lobes_0 l_5 = _S528;
                    float3 _S529 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1918
                    (&l_5)->diffuse_0 = _S529;

#line 1918
                    float3 _S530 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S529 * le_2 / _S530 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_4 * (&l_5)->specular_1 * le_2 / _S530 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S523)
                    {

#line 1921
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_3, cd_3, cs_3, kernelContext_50);

#line 1921
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S522)
                        {

#line 1927
                            us_0 = 0.0f;

#line 1927
                        }
                        else
                        {

#line 1927
                            us_0 = vv_2;

#line 1927
                        }

#line 1927
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 1927
                        float3 _S531 = float3(cosi_6) ;
                        float3 _S532 = cd_3 / _S531;

#line 1928
                        float3 _S533 = cs_3 / _S531;

#line 1928
                        if(_S522)
                        {

#line 1928
                            _S353 = 0.0f;

#line 1928
                        }
                        else
                        {

#line 1928
                            _S353 = 1.0f;

#line 1928
                        }

#line 1928
                        if(_S522)
                        {

#line 1928
                            _S354 = 0.0f;

#line 1928
                        }
                        else
                        {

#line 1928
                            _S354 = cosi_6;

#line 1928
                        }

#line 1928
                        addSlot_0(pixel_8, 3U, _S532, _S533, wi_9, _S353, _S354, kernelContext_50);

#line 1923
                    }

#line 1910
                }

#line 1906
            }

#line 1888
        }

#line 1934
        if(chooseEnv_0)
        {
            float e1_2 = Rng_next_0(&rng_6);
            float e2_2 = Rng_next_0(&rng_6);
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1941
            float3 _S534 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_50);

            float cosi_7 = dot(n_15, _S534);
            if(pdfE_0 > 0.0f)
            {

#line 1944
                suits_0 = cosi_7 > 0.0f;

#line 1944
            }
            else
            {

#line 1944
                suits_0 = false;

#line 1944
            }

#line 1944
            if(suits_0)
            {

#line 1944
                bool _S535 = occluded_0(p_15, _S534, 1.00000001504746622e+30f, kernelContext_50);


                if(alive_0)
                {

#line 1947
                    track_0 = depth_6 == 0U;

#line 1947
                }
                else
                {

#line 1947
                    track_0 = false;

#line 1947
                }
                bool _S536 = !_S535;

#line 1948
                if(_S536)
                {

#line 1948
                    ok_0 = true;

#line 1948
                }
                else
                {

#line 1948
                    ok_0 = track_0;

#line 1948
                }

#line 1948
                if(ok_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S534, T_2), dot(_S534, B_2), cosi_7);

#line 1951
                    thread Surface_0 _S537 = surf_3;

#line 1951
                    float _S538 = reflectivePdf_0(&_S537, woL_7, wiL_8);

                    if(nrcCut_0)
                    {

#line 1953
                        vv_0 = 1.0f;

#line 1953
                    }
                    else
                    {

#line 1953
                        float _S539 = pl_3 * pl_3;

#line 1953
                        vv_0 = _S539 / (_S539 + _S538 * _S538);

#line 1953
                    }

#line 1953
                    thread Surface_0 _S540 = surf_3;

#line 1953
                    Lobes_0 _S541 = evalLobes_0(&_S540, woL_7, wiL_8, kernelContext_50);
                    thread Lobes_0 l_6 = _S541;
                    float3 _S542 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1955
                    (&l_6)->diffuse_0 = _S542;

#line 1955
                    float3 _S543 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S542 * leE_0 / _S543 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_6)->specular_1 * leE_0 / _S543 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S536)
                    {

#line 1958
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_4, cd_4, cs_4, kernelContext_50);

#line 1958
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S535)
                        {

#line 1964
                            us_0 = 0.0f;

#line 1964
                        }
                        else
                        {

#line 1964
                            us_0 = vv_3;

#line 1964
                        }

#line 1964
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_50->params_0[int(41)] == 0U)
                        {

#line 1965
                            float3 _S544 = float3(cosi_7) ;
                            float3 _S545 = cd_4 / _S544;

#line 1966
                            float3 _S546 = cs_4 / _S544;

#line 1966
                            if(_S535)
                            {

#line 1966
                                _S353 = 0.0f;

#line 1966
                            }
                            else
                            {

#line 1966
                                _S353 = 1.0f;

#line 1966
                            }

#line 1966
                            if(_S535)
                            {

#line 1966
                                _S354 = 0.0f;

#line 1966
                            }
                            else
                            {

#line 1966
                                _S354 = cosi_7;

#line 1966
                            }

#line 1966
                            addSlot_0(pixel_8, 3U, _S545, _S546, _S534, _S353, _S354, kernelContext_50);

#line 1965
                        }

#line 1960
                    }

#line 1948
                }

#line 1944
            }

#line 1934
        }

#line 1972
        if(nrcCut_0)
        {

            float3 _S547 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 1975
            float3 _S548 = nrcQuery_0(p_15, n_15, kernelContext_50);

#line 1975
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S547 * _S548, kernelContext_50);

#line 1975
            alive_0 = false;

#line 1975
            thr_1 = thr_4;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_6);
        float u1_3 = Rng_next_0(&rng_6);
        float u2_3 = Rng_next_0(&rng_6);
        float u3_1 = Rng_next_0(&rng_6);

#line 1991
        if(sssCompiled_0)
        {

#line 1991
            suits_0 = pSssBranch_0 > 0.0f;

#line 1991
        }
        else
        {

#line 1991
            suits_0 = false;

#line 1991
        }

#line 1991
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S549 = pBase_0 * (1.0f - metallic_2);

#line 1999
            float pTrans_0 = _S549 * transmission_3;
            float pSpec_0 = _S549 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_6 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_0 = dot(woL_7, h_6);
                float3 wiL_9 = float3((2.0f * woh_0))  * h_6 - woL_7;
                float _S550 = wiL_9.z;
                float3 _S551 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S550, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2008
                ok_0 = _S550 > 0.0f;

#line 2008
                lobeCls_0 = 1U;

#line 2008
                track_0 = false;

#line 2008
                wi_6 = wiL_9;

#line 2008
                li_0 = _S551;

#line 2002
            }
            else
            {

#line 2010
                float _S552 = pCoat_0 + pSheen_0;

#line 2010
                if(uLobe_0 < _S552)
                {
                    float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                    float _S553 = wiL_10.z;

#line 2014
                    float3 _S554 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S553, normalize(woL_7 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S553 * (&surf_3)->sheenP_0)) ;

#line 2014
                    ok_0 = true;

#line 2014
                    lobeCls_0 = 1U;

#line 2014
                    track_0 = false;

#line 2014
                    wi_6 = wiL_10;

#line 2014
                    li_0 = _S554;

#line 2010
                }
                else
                {



                    float _S555 = _S552 + pMetal_0;

#line 2016
                    if(uLobe_0 < _S555)
                    {
                        float3 h_7 = sampleVndf_0(woL_7, _S446, u1_3, u2_3);
                        float woh_1 = dot(woL_7, h_7);
                        float3 wiL_11 = float3((2.0f * woh_1))  * h_7 - woL_7;
                        float _S556 = wiL_11.z;

#line 2021
                        bool _S557 = _S556 > 0.0f;
                        float3 _S558 = schlick_0(albedo_4, woh_1);

#line 2022
                        float _S559 = woL_7.z;

#line 2022
                        thread Surface_0 _S560 = surf_3;

#line 2022
                        float3 _S561 = multiscatterFactor_0(&_S560, _S559, kernelContext_50);

#line 2022
                        float3 _S562 = _S558 * _S561 * float3(G1_0(max(_S556, 0.0f), _S446)) ;

#line 2022
                        ok_0 = _S557;

#line 2022
                        lobeCls_0 = 1U;

#line 2022
                        track_0 = false;

#line 2022
                        wi_6 = wiL_11;

#line 2022
                        li_0 = _S562;

#line 2016
                    }
                    else
                    {

#line 2024
                        float _S563 = _S555 + pTrans_0;

#line 2024
                        if(uLobe_0 < _S563)
                        {
                            float3 h_8 = sampleVndf_0(woL_7, _S446, u1_3, u2_3);
                            float woh_2 = dot(woL_7, h_8);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_12 = float3((2.0f * woh_2))  * h_8 - woL_7;
                                float _S564 = wiL_12.z;
                                float3 _S565 = float3((G1_0(max(_S564, 0.0f), _S446) * (&surf_3)->tComp_0)) ;

#line 2032
                                ok_0 = _S564 > 0.0f;

#line 2032
                                lobeCls_0 = 1U;

#line 2032
                                track_0 = false;

#line 2032
                                wi_6 = wiL_12;

#line 2032
                                li_0 = _S565;

#line 2028
                            }
                            else
                            {

#line 2036
                                float r_7 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 2037
                                float3 _S566 = float3(r_7) ;
                                float3 wiL_13 = - woL_7 * _S566 + float3((r_7 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_8;
                                float _S567 = wiL_13.z;

#line 2039
                                if(_S567 < 0.0f)
                                {

#line 2039
                                    ok_0 = k_7 > 0.0f;

#line 2039
                                }
                                else
                                {

#line 2039
                                    ok_0 = false;

#line 2039
                                }


                                float3 _S568 = albedo_4 * float3(G1_0(max(- _S567, 0.0f), _S446))  * _S566 * _S566 * float3((&surf_3)->tComp_0) ;

#line 2042
                                lobeCls_0 = 2U;

#line 2042
                                track_0 = true;

#line 2042
                                wi_6 = wiL_13;

#line 2042
                                li_0 = _S568;

#line 2028
                            }

#line 2024
                        }
                        else
                        {

#line 2045
                            if(uLobe_0 < (_S563 + pSpec_0))
                            {
                                float3 h_9 = sampleVndf_0(woL_7, _S446, u1_3, u2_3);
                                float woh_3 = dot(woL_7, h_9);
                                float3 wiL_14 = float3((2.0f * woh_3))  * h_9 - woL_7;
                                float _S569 = wiL_14.z;
                                float3 _S570 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S569, 0.0f), _S446))) ;

#line 2051
                                ok_0 = _S569 > 0.0f;

#line 2051
                                lobeCls_0 = 1U;

#line 2051
                                wi_6 = wiL_14;

#line 2051
                                li_0 = _S570;

#line 2045
                            }
                            else
                            {

#line 2055
                                float3 _S571 = cosineLocal_0(u1_3, u2_3);

#line 2055
                                ok_0 = true;

#line 2055
                                lobeCls_0 = 0U;

#line 2055
                                wi_6 = _S571;

#line 2055
                                li_0 = albedo_4;

#line 2045
                            }

#line 2045
                            track_0 = false;

#line 2024
                        }

#line 2016
                    }

#line 2010
                }

#line 2002
            }

#line 1991
        }
        else
        {

#line 2062
            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2062
                float _S572 = Rng_next_0(&rng_6);

#line 2062
                vv_0 = _S572;

#line 2062
            }
            else
            {

#line 2062
                vv_0 = 1.0f;

#line 2062
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2063
                float _S573 = Rng_next_0(&rng_6);

#line 2063
                us_0 = _S573;

#line 2063
            }
            else
            {

#line 2063
                us_0 = 1.0f;

#line 2063
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_10 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_4 = dot(woL_7, h_10);
                float3 wiL_15 = float3((2.0f * woh_4))  * h_10 - woL_7;
                float _S574 = wiL_15.z;
                float3 _S575 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S574, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2070
                ok_0 = _S574 > 0.0f;

#line 2070
                lobeCls_0 = 1U;

#line 2070
                track_0 = false;

#line 2070
                wi_6 = wiL_15;

#line 2070
                li_0 = _S575;

#line 2064
            }
            else
            {

#line 2072
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_16 = cosineLocal_0(u1_3, u2_3);

                    float _S576 = wiL_16.z;

#line 2077
                    float3 _S577 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S576, normalize(woL_7 + wiL_16).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S576 * (&surf_3)->sheenP_0)) ;

#line 2077
                    ok_0 = true;

#line 2077
                    lobeCls_0 = 1U;

#line 2077
                    track_0 = false;

#line 2077
                    wi_6 = wiL_16;

#line 2077
                    li_0 = _S577;

#line 2072
                }
                else
                {

#line 2079
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_11 = sampleVndf_0(woL_7, _S446, u1_3, u2_3);
                        float woh_5 = dot(woL_7, h_11);
                        float3 wiL_17 = float3((2.0f * woh_5))  * h_11 - woL_7;
                        float _S578 = wiL_17.z;

#line 2084
                        bool _S579 = _S578 > 0.0f;
                        float3 _S580 = schlick_0(albedo_4, woh_5);

#line 2085
                        float _S581 = woL_7.z;

#line 2085
                        thread Surface_0 _S582 = surf_3;

#line 2085
                        float3 _S583 = multiscatterFactor_0(&_S582, _S581, kernelContext_50);

#line 2085
                        float3 _S584 = _S580 * _S583 * float3(G1_0(max(_S578, 0.0f), _S446)) ;

#line 2085
                        ok_0 = _S579;

#line 2085
                        lobeCls_0 = 1U;

#line 2085
                        track_0 = false;

#line 2085
                        wi_6 = wiL_17;

#line 2085
                        li_0 = _S584;

#line 2079
                    }
                    else
                    {

#line 2087
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_12 = sampleVndf_0(woL_7, _S446, u1_3, u2_3);
                            float woh_6 = dot(woL_7, h_12);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_18 = float3((2.0f * woh_6))  * h_12 - woL_7;
                                float _S585 = wiL_18.z;
                                float3 _S586 = float3((G1_0(max(_S585, 0.0f), _S446) * (&surf_3)->tComp_0)) ;

#line 2095
                                ok_0 = _S585 > 0.0f;

#line 2095
                                lobeCls_0 = 1U;

#line 2095
                                track_0 = false;

#line 2095
                                wi_6 = wiL_18;

#line 2095
                                li_0 = _S586;

#line 2091
                            }
                            else
                            {

#line 2099
                                float r_8 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_8 * r_8 * (1.0f - woh_6 * woh_6);

#line 2100
                                float3 _S587 = float3(r_8) ;
                                float3 wiL_19 = - woL_7 * _S587 + float3((r_8 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_12;
                                float _S588 = wiL_19.z;

#line 2102
                                if(_S588 < 0.0f)
                                {

#line 2102
                                    ok_0 = k_8 > 0.0f;

#line 2102
                                }
                                else
                                {

#line 2102
                                    ok_0 = false;

#line 2102
                                }



                                float3 _S589 = albedo_4 * float3(G1_0(max(- _S588, 0.0f), _S446))  * _S587 * _S587 * float3((&surf_3)->tComp_0) ;

#line 2106
                                lobeCls_0 = 2U;

#line 2106
                                track_0 = true;

#line 2106
                                wi_6 = wiL_19;

#line 2106
                                li_0 = _S589;

#line 2091
                            }

#line 2087
                        }
                        else
                        {

#line 2109
                            if(u3_1 < fSel_2)
                            {
                                float3 h_13 = sampleVndf_0(woL_7, _S446, u1_3, u2_3);
                                float woh_7 = dot(woL_7, h_13);
                                float3 wiL_20 = float3((2.0f * woh_7))  * h_13 - woL_7;
                                float _S590 = wiL_20.z;
                                float3 _S591 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S590, 0.0f), _S446))) ;

#line 2115
                                ok_0 = _S590 > 0.0f;

#line 2115
                                lobeCls_0 = 1U;

#line 2115
                                wi_6 = wiL_20;

#line 2115
                                li_0 = _S591;

#line 2109
                            }
                            else
                            {

#line 2119
                                float3 _S592 = cosineLocal_0(u1_3, u2_3);

#line 2119
                                ok_0 = true;

#line 2119
                                lobeCls_0 = 0U;

#line 2119
                                wi_6 = _S592;

#line 2119
                                li_0 = albedo_4;

#line 2109
                            }

#line 2109
                            track_0 = false;

#line 2087
                        }

#line 2079
                    }

#line 2072
                }

#line 2064
            }

#line 1991
        }

#line 2124
        if(!ok_0)
        {

#line 2124
            alive_0 = false;

#line 2124
            thr_1 = thr_4;
            break;
        }

#line 2125
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 2126
            cls_5 = lobeCls_0;

#line 2126
        }
        else
        {

#line 2126
            cls_5 = cls_4;

#line 2126
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2129
            vv_0 = 0.0f;

#line 2129
        }
        else
        {

#line 2129
            thread Surface_0 _S593 = surf_3;

#line 2129
            float _S594 = reflectivePdf_0(&_S593, woL_7, wi_6);

#line 2129
            vv_0 = _S594;

#line 2129
        }

#line 2129
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S494;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_15);

        float side_0 = dot(dir_2, ng_2);
        if(track_0)
        {

#line 2135
            reGI_0 = side_0 >= 0.0f;

#line 2135
        }
        else
        {

#line 2135
            reGI_0 = side_0 <= 0.0f;

#line 2135
        }

#line 2135
        if(reGI_0)
        {

#line 2135
            dir_1 = dir_2;

#line 2135
            cls_4 = cls_5;

#line 2135
            alive_0 = false;

#line 2135
            thr_1 = thr_4;
            break;
        }

#line 2136
        float3 _S595;
        if(side_0 > 0.0f)
        {

#line 2137
            _S595 = p_15;

#line 2137
        }
        else
        {

#line 2137
            _S595 = hit_2 - ng_2 * _S395;

#line 2137
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_50->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S596 = Rng_next_0(&rng_6);

#line 2143
            if(_S596 > pr_1)
            {

#line 2143
                org_1 = _S595;

#line 2143
                dir_1 = dir_2;

#line 2143
                cls_4 = cls_5;

#line 2143
                alive_0 = false;

#line 2143
                thr_1 = thr_6;
                break;
            }

#line 2144
            thr_1 = thr_6 / float3(pr_1) ;

#line 2140
        }
        else
        {

#line 2140
            thr_1 = thr_6;

#line 2140
        }

#line 1414
        uint _S597 = once_0 + 1U;

#line 1414
        cls_4 = cls_5;

#line 1414
        dir_1 = dir_2;

#line 1414
        org_1 = _S595;

#line 1414
        chan_2 = chan_1;

#line 1414
        once_0 = _S597;

#line 1414
    }

#line 2148
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 2154
        _S349 = st_2->gi_0;

#line 2154
    }
    else
    {

#line 2154
        _S349 = false;

#line 2154
    }

#line 2154
    if(_S349)
    {

        uint so_2 = restirScratch_0(pixel_8);

#line 2157
        k_6 = 0U;
        for(;;)
        {

#line 2158
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2158
                break;
            }
            *(kernelContext_50->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_50->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2158
            k_6 = k_6 + 1U;

#line 2158
        }

#line 2163
        *(kernelContext_50->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2154
    }

#line 2165
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_16, float v_4, KernelContext_0 thread* kernelContext_51)
{

#line 27
    uint _S598 = pathCount_0(kernelContext_51);

#line 27
    *(kernelContext_51->state_0+(f_3 * _S598 + p_16)) = (as_type<uint>((v_4)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_17, float3 v_5, KernelContext_0 thread* kernelContext_52)
{

#line 29
    putF_0(f_4, p_17, v_5.x, kernelContext_52);

#line 29
    putF_0(f_4 + 1U, p_17, v_5.y, kernelContext_52);

#line 29
    putF_0(f_4 + 2U, p_17, v_5.z, kernelContext_52);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_15, uint p_18, KernelContext_0 thread* kernelContext_53)
{

#line 35
    uint _S599 = pathCount_0(kernelContext_53);

#line 35
    put3_0(0U, p_18, s_15->org_0, kernelContext_53);

#line 35
    put3_0(3U, p_18, s_15->dir_0, kernelContext_53);

#line 35
    put3_0(6U, p_18, s_15->thr_0, kernelContext_53);

#line 41
    *(kernelContext_53->state_0+(9U * _S599 + p_18)) = s_15->rng_0;
    uint device* _S600 = kernelContext_53->state_0+(10U * _S599 + p_18);

#line 42
    uint _S601 = (s_15->cls_0) | (uint(s_15->chan_0 + int(1)) << 2U);

#line 42
    uint _S602;

#line 42
    if(s_15->misPrev_0)
    {

#line 42
        _S602 = 16U;

#line 42
    }
    else
    {

#line 42
        _S602 = 0U;

#line 42
    }

#line 42
    uint _S603 = _S601 | _S602;

#line 42
    if(s_15->restir_1)
    {

#line 42
        _S602 = 32U;

#line 42
    }
    else
    {

#line 42
        _S602 = 0U;

#line 42
    }

#line 42
    uint _S604 = _S603 | _S602;

#line 42
    if(s_15->gi_0)
    {

#line 42
        _S602 = 64U;

#line 42
    }
    else
    {

#line 42
        _S602 = 0U;

#line 42
    }

#line 42
    *_S600 = (_S604 | _S602) | ((s_15->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_18, s_15->pathLen_0, kernelContext_53);

#line 42
    putF_0(12U, p_18, s_15->qPrev_0, kernelContext_53);

#line 42
    put3_0(13U, p_18, (&s_15->parts_0)->total_0, kernelContext_53);



    if(kernelContext_53->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_18, (&s_15->parts_0)->directDiffuse_0, kernelContext_53);

#line 46
        put3_0(19U, p_18, (&s_15->parts_0)->indirectDiffuse_0, kernelContext_53);

#line 46
        put3_0(22U, p_18, (&s_15->parts_0)->specular_0, kernelContext_53);

#line 46
        put3_0(25U, p_18, (&s_15->parts_0)->transmission_0, kernelContext_53);

#line 46
        put3_0(28U, p_18, (&s_15->parts_0)->emission_0, kernelContext_53);

#line 46
        putF_0(31U, p_18, s_15->visLit_0, kernelContext_53);

#line 46
        putF_0(32U, p_18, s_15->visTotal_0, kernelContext_53);

#line 46
    }

#line 56
    return;
}


#line 2189 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_54)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_54->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_54->restir_0+so_3);
    float m_1 = *(kernelContext_54->restir_0+(so_3 + 1U)) + 1.0f;
    float _S605 = *(kernelContext_54->restir_0+(so_3 + 2U));
    float3 _S606 = float3(*(kernelContext_54->restir_0+(so_3 + 3U)), *(kernelContext_54->restir_0+(so_3 + 4U)), *(kernelContext_54->restir_0+(so_3 + 5U)));
    float3 _S607 = float3(*(kernelContext_54->restir_0+(so_3 + 6U)), *(kernelContext_54->restir_0+(so_3 + 7U)), *(kernelContext_54->restir_0+(so_3 + 8U)));
    float3 _S608 = float3(*(kernelContext_54->restir_0+(so_3 + 9U)), *(kernelContext_54->restir_0+(so_3 + 10U)), *(kernelContext_54->restir_0+(so_3 + 11U)));
    float3 _S609 = float3(*(kernelContext_54->restir_0+(so_3 + 12U)), *(kernelContext_54->restir_0+(so_3 + 13U)), *(kernelContext_54->restir_0+(so_3 + 14U)));
    float _S610 = *(kernelContext_54->restir_0+(so_3 + 15U));

#line 2200
    float _S611 = *(kernelContext_54->restir_0+(so_3 + 16U));

#line 2200
    float _S612 = *(kernelContext_54->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_54->restir_0+(so_3 + 18U)), *(kernelContext_54->restir_0+(so_3 + 19U)), *(kernelContext_54->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_54->restir_0+(so_3 + 21U));

#line 2202
    bool own_0;
    if((as_type<uint>((*(kernelContext_54->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2203
        own_0 = qPrev_1 > 0.0f;

#line 2203
    }
    else
    {

#line 2203
        own_0 = false;

#line 2203
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2204
    float pSel_2;

#line 2204
    float wsum_6;

#line 2204
    float W_1;

#line 2204
    float3 lSel_2;

#line 2204
    float3 cSel_2;

#line 2204
    float3 xSel_2;

#line 2204
    float3 nSel_2;

#line 2204
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_9;
            (&r_9)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_54->params_0[int(6)] * 2246822507U + 4660U + kernelContext_54->params_0[int(43)] * 1759714724U)));
            float _S613 = Rng_next_0(&r_9);

#line 2216
            if((_S613 * wsum_7) < wOwn_0)
            {


                float3 _S614 = float3(*(kernelContext_54->restir_0+(co_3 + 16U)), *(kernelContext_54->restir_0+(co_3 + 17U)), *(kernelContext_54->restir_0+(co_3 + 18U)));
                float3 _S615 = float3(*(kernelContext_54->restir_0+(co_3 + 19U)), *(kernelContext_54->restir_0+(co_3 + 20U)), *(kernelContext_54->restir_0+(co_3 + 21U)));
                if(_S610 > 9.9999997473787516e-05f)
                {

#line 2222
                    pSel_2 = giTotal_0.x / _S610;

#line 2222
                }
                else
                {

#line 2222
                    pSel_2 = 0.0f;

#line 2222
                }

#line 2222
                if(_S611 > 9.9999997473787516e-05f)
                {

#line 2222
                    wsum_6 = giTotal_0.y / _S611;

#line 2222
                }
                else
                {

#line 2222
                    wsum_6 = 0.0f;

#line 2222
                }

#line 2222
                if(_S612 > 9.9999997473787516e-05f)
                {

#line 2222
                    W_1 = giTotal_0.z / _S612;

#line 2222
                }
                else
                {

#line 2222
                    W_1 = 0.0f;

#line 2222
                }

#line 2222
                float3 _S616 = float3(pSel_2, wsum_6, W_1);

#line 2222
                pSel_2 = pOwn_0;

#line 2222
                lSel_2 = _S616;

#line 2222
                cSel_2 = cOwn_0;

#line 2222
                xSel_2 = _S614;

#line 2222
                nSel_2 = _S615;

#line 2216
            }
            else
            {

#line 2216
                pSel_2 = _S605;

#line 2216
                lSel_2 = _S609;

#line 2216
                cSel_2 = _S606;

#line 2216
                xSel_2 = _S607;

#line 2216
                nSel_2 = _S608;

#line 2216
            }

#line 2216
            wsum_6 = wsum_7;

#line 2210
        }
        else
        {

#line 2210
            pSel_2 = _S605;

#line 2210
            lSel_2 = _S609;

#line 2210
            cSel_2 = _S606;

#line 2210
            xSel_2 = _S607;

#line 2210
            nSel_2 = _S608;

#line 2210
            wsum_6 = wsum_5;

#line 2210
        }

#line 2210
        result_0 = d0_0;

#line 2206
    }
    else
    {

#line 2227
        float3 result_1 = d0_0 + giTotal_0;

#line 2227
        pSel_2 = _S605;

#line 2227
        lSel_2 = _S609;

#line 2227
        cSel_2 = _S606;

#line 2227
        xSel_2 = _S607;

#line 2227
        nSel_2 = _S608;

#line 2227
        wsum_6 = wsum_5;

#line 2227
        result_0 = result_1;

#line 2206
    }

#line 2232
    if(pSel_2 > 0.0f)
    {

#line 2232
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2232
    }
    else
    {

#line 2232
        W_1 = 0.0f;

#line 2232
    }
    if(!isfinite(W_1))
    {

#line 2233
        own_0 = true;

#line 2233
    }
    else
    {

#line 2233
        own_0 = W_1 < 0.0f;

#line 2233
    }

#line 2233
    if(own_0)
    {

#line 2233
        own_0 = true;

#line 2233
    }
    else
    {

#line 2233
        own_0 = any(isnan(lSel_2));

#line 2233
    }

#line 2233
    if(own_0)
    {

#line 2233
        own_0 = true;

#line 2233
    }
    else
    {

#line 2233
        own_0 = any(isinf(lSel_2));

#line 2233
    }

#line 2233
    if(own_0)
    {


        float3 _S617 = float3(0.0f) ;

#line 2237
        W_1 = 0.0f;

#line 2237
        lSel_2 = _S617;

#line 2237
        pSel_2 = 0.0f;

#line 2233
    }

#line 2239
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2239
    uint k_9 = 0U;
    for(;;)
    {

#line 2240
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2240
            break;
        }
        *(kernelContext_54->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_54->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_54->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2240
        k_9 = k_9 + 1U;

#line 2240
    }

#line 2246
    *(kernelContext_54->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_54->restir_0+(co_3 + 26U)) = m_1;
    float device* _S618 = kernelContext_54->restir_0+(co_3 + 27U);

#line 2248
    if(pSel_2 > 0.0f)
    {

#line 2248
        k_9 = 1U;

#line 2248
    }
    else
    {

#line 2248
        k_9 = 0U;

#line 2248
    }

#line 2248
    *_S618 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_10, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_55)
{

#line 2254
    Parts_0 _S619 = st_3->parts_0;

#line 2254
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2257
        visLit_1 = st_3->visLit_0;

#line 2257
    }
    else
    {

#line 2257
        visLit_1 = 0.0f;

#line 2257
    }

#line 2257
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2258
        visTotal_1 = st_3->visTotal_0;

#line 2258
    }
    else
    {

#line 2258
        visTotal_1 = 0.0f;

#line 2258
    }

#line 2258
    float3 _S620 = (&st_3->parts_0)->total_0;

#line 2258
    bool _S621;

    if(restirCompiled_0)
    {

#line 2260
        _S621 = st_3->gi_0;

#line 2260
    }
    else
    {

#line 2260
        _S621 = false;

#line 2260
    }

#line 2260
    float3 radiance_0;

#line 2260
    if(_S621)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2265
            *(kernelContext_55->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2264
        }

#line 2264
        float3 _S622 = giFinish_0(_S620, pixel_10, kernelContext_55);

#line 2264
        radiance_0 = _S622;

#line 2260
    }
    else
    {

#line 2260
        radiance_0 = _S620;

#line 2260
    }

#line 2268
    if(any(isnan(radiance_0)))
    {

#line 2268
        _S621 = true;

#line 2268
    }
    else
    {

#line 2268
        _S621 = any(isinf(radiance_0));

#line 2268
    }

#line 2268
    Parts_0 parts_1;

#line 2268
    if(_S621)
    {
        float3 _S623 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2271
            (&parts_1)->total_0 = _S623;

#line 2271
            (&parts_1)->directDiffuse_0 = _S623;

#line 2271
            (&parts_1)->indirectDiffuse_0 = _S623;

#line 2271
            (&parts_1)->specular_0 = _S623;

#line 2271
            (&parts_1)->transmission_0 = _S623;

#line 2271
            (&parts_1)->emission_0 = _S623;

#line 2271
            visLit_1 = 0.0f;

#line 2271
            visTotal_1 = 0.0f;

#line 2271
        }
        else
        {

#line 2271
            parts_1 = _S619;

#line 2271
        }

#line 2271
        radiance_0 = _S623;

#line 2268
    }
    else
    {

#line 2268
        parts_1 = _S619;

#line 2268
    }

#line 2279
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_55->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S624 = 3U * pixel_10;

#line 2283
        float device* _S625 = kernelContext_55->pixelStats_0+_S624;

#line 2283
        *_S625 = *_S625 + 1.0f;
        float device* _S626 = kernelContext_55->pixelStats_0+(_S624 + 1U);

#line 2284
        *_S626 = *_S626 + l_7;
        float device* _S627 = kernelContext_55->pixelStats_0+(_S624 + 2U);

#line 2285
        *_S627 = *_S627 + l_7 * l_7;

#line 2280
    }

#line 2288
    if(lightingCompiled_0)
    {

#line 2288
        _S621 = kernelContext_55->params_0[int(28)] != 0U;

#line 2288
    }
    else
    {

#line 2288
        _S621 = false;

#line 2288
    }

#line 2288
    if(_S621)
    {
        uint lo_1 = 65U * pixel_10;

#line 2256
        Parts_0 _S628 = parts_1;

#line 2291
        float3 _S629 = float3(0.0f) ;

#line 2291
        if(any((parts_1.directDiffuse_0) != _S629))
        {
            float device* _S630 = kernelContext_55->lighting_0+lo_1;

#line 2293
            *_S630 = *_S630 + _S628.directDiffuse_0.x;
            float device* _S631 = kernelContext_55->lighting_0+(lo_1 + 1U);

#line 2294
            *_S631 = *_S631 + _S628.directDiffuse_0.y;
            float device* _S632 = kernelContext_55->lighting_0+(lo_1 + 2U);

#line 2295
            *_S632 = *_S632 + _S628.directDiffuse_0.z;

#line 2291
        }

#line 2256
        Parts_0 _S633 = parts_1;

#line 2297
        if(any((parts_1.indirectDiffuse_0) != _S629))
        {
            float device* _S634 = kernelContext_55->lighting_0+(lo_1 + 3U);

#line 2299
            *_S634 = *_S634 + _S633.indirectDiffuse_0.x;
            float device* _S635 = kernelContext_55->lighting_0+(lo_1 + 4U);

#line 2300
            *_S635 = *_S635 + _S633.indirectDiffuse_0.y;
            float device* _S636 = kernelContext_55->lighting_0+(lo_1 + 5U);

#line 2301
            *_S636 = *_S636 + _S633.indirectDiffuse_0.z;

#line 2297
        }

#line 2256
        Parts_0 _S637 = parts_1;

#line 2303
        if(any((parts_1.specular_0) != _S629))
        {
            float device* _S638 = kernelContext_55->lighting_0+(lo_1 + 6U);

#line 2305
            *_S638 = *_S638 + _S637.specular_0.x;
            float device* _S639 = kernelContext_55->lighting_0+(lo_1 + 7U);

#line 2306
            *_S639 = *_S639 + _S637.specular_0.y;
            float device* _S640 = kernelContext_55->lighting_0+(lo_1 + 8U);

#line 2307
            *_S640 = *_S640 + _S637.specular_0.z;

#line 2303
        }

#line 2256
        Parts_0 _S641 = parts_1;

#line 2309
        if(any((parts_1.transmission_0) != _S629))
        {
            float device* _S642 = kernelContext_55->lighting_0+(lo_1 + 9U);

#line 2311
            *_S642 = *_S642 + _S641.transmission_0.x;
            float device* _S643 = kernelContext_55->lighting_0+(lo_1 + 10U);

#line 2312
            *_S643 = *_S643 + _S641.transmission_0.y;
            float device* _S644 = kernelContext_55->lighting_0+(lo_1 + 11U);

#line 2313
            *_S644 = *_S644 + _S641.transmission_0.z;

#line 2309
        }

#line 2256
        Parts_0 _S645 = parts_1;

#line 2315
        if(any((parts_1.emission_0) != _S629))
        {
            float device* _S646 = kernelContext_55->lighting_0+(lo_1 + 12U);

#line 2317
            *_S646 = *_S646 + _S645.emission_0.x;
            float device* _S647 = kernelContext_55->lighting_0+(lo_1 + 13U);

#line 2318
            *_S647 = *_S647 + _S645.emission_0.y;
            float device* _S648 = kernelContext_55->lighting_0+(lo_1 + 14U);

#line 2319
            *_S648 = *_S648 + _S645.emission_0.z;

#line 2315
        }

#line 2321
        if(visLit_1 != 0.0f)
        {

#line 2322
            float device* _S649 = kernelContext_55->lighting_0+(lo_1 + 15U);

#line 2322
            *_S649 = *_S649 + visLit_1;

#line 2321
        }

        if(visTotal_1 != 0.0f)
        {

#line 2324
            float device* _S650 = kernelContext_55->lighting_0+(lo_1 + 16U);

#line 2324
            *_S650 = *_S650 + visTotal_1;

#line 2323
        }

#line 2288
    }

#line 2326
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_11, KernelContext_0 thread* kernelContext_56)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2331
    finishPathInto_0(st_4, pixel_11, &accRad_1, kernelContext_56);

    uint o_7 = 3U * pixel_11;
    float device* _S651 = kernelContext_56->accum_0+o_7;

#line 2334
    *_S651 = *_S651 + accRad_1.x;
    float device* _S652 = kernelContext_56->accum_0+(o_7 + 1U);

#line 2335
    *_S652 = *_S652 + accRad_1.y;
    float device* _S653 = kernelContext_56->accum_0+(o_7 + 2U);

#line 2336
    *_S653 = *_S653 + accRad_1.z;
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 7
    thread KernelContext_0 kernelContext_57;

#line 7
    (&kernelContext_57)->params_0 = params_1;

#line 7
    (&kernelContext_57)->counts_0 = counts_1;

#line 7
    (&kernelContext_57)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_57)->state_0 = state_2;

#line 7
    (&kernelContext_57)->hits_0 = hits_1;

#line 7
    (&kernelContext_57)->restir_0 = restir_2;

#line 7
    (&kernelContext_57)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_57)->instances_0 = instances_1;

#line 7
    (&kernelContext_57)->indices_0 = indices_1;

#line 7
    (&kernelContext_57)->positions_0 = positions_1;

#line 7
    (&kernelContext_57)->materials_0 = materials_1;

#line 7
    (&kernelContext_57)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_57)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_57)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_57)->scene_0 = scene_1;

#line 7
    (&kernelContext_57)->lights_0 = lights_1;

#line 7
    (&kernelContext_57)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_57)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_57)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_57)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_57)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_57)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_57)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_57)->pixelStats_0 = pixelStats_1;

#line 7
    (&kernelContext_57)->accum_0 = accum_1;

    uint d_7 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_7)))
    {

#line 12
        return;
    }

#line 12
    uint _S654 = queuedPath_0(i_8, d_7, &kernelContext_57);

#line 12
    PathState_0 _S655 = loadPath_0(_S654, d_7, &kernelContext_57);

    thread PathState_0 st_5 = _S655;
    thread Hit_0 h_14;
    uint _S656 = 4U * _S654;

#line 16
    (&h_14)->hit_0 = (*((&kernelContext_57)->hits_0+_S656)) != 0U;
    (&h_14)->inst_4 = *((&kernelContext_57)->hits_0+(_S656 + 1U));
    (&h_14)->prim_2 = *((&kernelContext_57)->hits_0+(_S656 + 2U));
    (&h_14)->t_3 = (as_type<float>((*((&kernelContext_57)->hits_0+(_S656 + 3U)))));
    (&h_14)->bary_2 = float2(0.0f) ;
    (&h_14)->hasBary_0 = false;

#line 21
    thread Hit_0 _S657 = h_14;

#line 21
    bool _S658 = shadePath_0(&st_5, &_S657, d_7, _S654, &kernelContext_57);

#line 21
    bool _S659;
    if(_S658)
    {

#line 22
        _S659 = (d_7 + 1U) < ((&kernelContext_57)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S659 = false;

#line 22
    }

#line 22
    if(_S659)
    {

#line 22
        thread PathState_0 _S660 = st_5;

#line 22
        storePath_0(&_S660, _S654, &kernelContext_57);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_57)->counts_0+(d_7 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_57)->queueOut_0+slot_3) = _S654;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S661 = st_5;

#line 22
        finishPath_0(&_S661, _S654, &kernelContext_57);

#line 22
    }

#line 31
    return;
}

