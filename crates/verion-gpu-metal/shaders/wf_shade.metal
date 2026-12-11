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


#line 53 "shaders/include/pt_core.slang"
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
    float device* accum_0;
    float device* pixelStats_0;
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


#line 80 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 97
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 97
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 87
struct Rng_0
{
    uint state_1;
};


#line 90
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 92
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 483
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 611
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


#line 640
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 646
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 648
    float _S6 = float(h_0);

#line 648
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 649
    float _S8 = Rng_next_0(&rng_1);

#line 649
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 649
    float _S10 = pf_0(39U, kernelContext_2);

#line 649
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 650
    float _S12 = Rng_next_0(&rng_1);

#line 650
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 650
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 651
    float _S16 = pf_0(4U, kernelContext_2);

#line 651
    float3 focal_0 = _S15 * float3(_S16) ;

#line 651
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 652
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 653
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 654
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 656
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 660
        float st_0 = _S23 * _S22;

#line 660
        float _S24 = pf_0(9U, kernelContext_2);

#line 660
        float _S25 = pf_0(13U, kernelContext_2);

#line 660
        float _S26 = pf_0(17U, kernelContext_2);

#line 667
        float3 _S27 = float3(_S24, _S25, _S26);

#line 667
        float _S28 = pf_0(87U, kernelContext_2);

#line 667
        float _S29 = pf_0(91U, kernelContext_2);

#line 667
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 666
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 666
        float _S32 = pf_0(10U, kernelContext_2);

#line 666
        float _S33 = pf_0(14U, kernelContext_2);

#line 666
        float _S34 = pf_0(18U, kernelContext_2);

#line 672
        float3 _S35 = float3(_S32, _S33, _S34);

#line 672
        float _S36 = pf_0(88U, kernelContext_2);

#line 672
        float _S37 = pf_0(92U, kernelContext_2);

#line 672
        float _S38 = pf_0(96U, kernelContext_2);

#line 671
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 671
        float _S39 = pf_0(11U, kernelContext_2);

#line 671
        float _S40 = pf_0(15U, kernelContext_2);

#line 671
        float _S41 = pf_0(19U, kernelContext_2);

#line 677
        float3 _S42 = float3(_S39, _S40, _S41);

#line 677
        float _S43 = pf_0(89U, kernelContext_2);

#line 677
        float _S44 = pf_0(93U, kernelContext_2);

#line 677
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 658
    }
    else
    {

#line 658
        uint r_0 = 0U;

#line 689
        for(;;)
        {

#line 689
            if(r_0 < 3U)
            {
            }
            else
            {

#line 689
                break;
            }
            uint _S46 = 4U * r_0;

#line 691
            uint _S47 = 8U + _S46;

#line 691
            uint _S48 = 9U + _S46;

#line 691
            uint _S49 = 10U + _S46;

#line 691
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 689
            r_0 = r_0 + 1U;

#line 689
        }

#line 694
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 658
    }

#line 696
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

#line 708
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 708
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 708
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 708
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 708
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 708
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 2101
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2101
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2101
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


#line 58 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 953
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 953
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1340
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_8->params_0[int(6)] & 1U);
    float _S75 = (as_type<float>((0U)));

#line 1343
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S75;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S75;
    return;
}


#line 99
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 101
    bool _S76;
    if(depth_2 > 0U)
    {

#line 102
        _S76 = limit_0 > 0.0f;

#line 102
    }
    else
    {

#line 102
        _S76 = false;

#line 102
    }

#line 102
    float3 _S77;

#line 102
    if(_S76)
    {
        float _S78 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S78 > limit_0)
        {

#line 105
            _S77 = c_0 * float3((limit_0 / _S78)) ;

#line 105
        }
        else
        {

#line 105
            _S77 = c_0;

#line 105
        }

#line 102
    }
    else
    {

#line 102
        _S77 = c_0;

#line 102
    }

#line 108
    return _S77;
}


#line 517
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 520
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 519
    }
    else
    {

#line 521
        if(cls_1 == 0U)
        {

#line 522
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 521
        }
        else
        {

#line 523
            if(cls_1 == 1U)
            {

#line 524
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 523
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 523
            }

#line 521
        }

#line 519
    }

#line 527
    return;
}


#line 493
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 493
    float3 _S79 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S79;
    Parts_file_0(this_2, depth_4, cls_2, _S79);
    return;
}


#line 285
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_1)), h_1 - 1U);
    return;
}


#line 278
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 218
float lum_0(float3 c_3)
{

#line 218
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 304
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 306
    thread uint j_2;

#line 306
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 306
    float3 _S80 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S81 = lum_0(_S80);

#line 308
    float _S82 = pf_0(26U, kernelContext_13);

#line 308
    return _S81 * _S82;
}


#line 295
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_5;

#line 297
    thread uint j_3;

#line 297
    envCoords_0(d_2, &i_5, &j_3, kernelContext_14);

#line 297
    float3 _S83 = envTexel_0(i_5, j_3, kernelContext_14);

    return _S83;
}


#line 125
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_15)
{

#line 125
    uint _S84 = 3U * v_2;

#line 125
    return float3(kernelContext_15->positions_0[_S84], kernelContext_15->positions_0[_S84 + 1U], kernelContext_15->positions_0[_S84 + 2U]);
}


#line 127
float3 transformPoint_0(uint base_0, float3 p_3, KernelContext_0 thread* kernelContext_16)
{
    thread float3 r_1;

#line 129
    uint row_0 = 0U;
    for(;;)
    {

#line 130
        if(row_0 < 3U)
        {
        }
        else
        {

#line 130
            break;
        }
        uint o_1 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_16->instances_0[o_1]))) * p_3.x + (as_type<float>((kernelContext_16->instances_0[o_1 + 1U]))) * p_3.y + (as_type<float>((kernelContext_16->instances_0[o_1 + 2U]))) * p_3.z + (as_type<float>((kernelContext_16->instances_0[o_1 + 3U])));

#line 130
        row_0 = row_0 + 1U;

#line 130
    }

#line 135
    return r_1;
}


#line 335
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 553
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_18)
{
    uint _S85 = instIdx_0 * 16U;

#line 555
    uint mi_0 = kernelContext_18->instances_0[_S85 + 2U] * 32U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 557
    bool _S86;
    if(tex_1 > 0U)
    {

#line 558
        _S86 = op_0 > 0.0f;

#line 558
    }
    else
    {

#line 558
        _S86 = false;

#line 558
    }

#line 558
    float op_1;

#line 558
    if(_S86)
    {
        uint tri_0 = kernelContext_18->instances_0[_S85 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_18->instances_0[_S85];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S87 = tri_0 + 1U;
        uint _S88 = tri_0 + 2U;

#line 564
        float3 _S89 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 564
        op_1 = op_0 * _S89.x;

#line 558
    }
    else
    {

#line 558
        op_1 = op_0;

#line 558
    }

#line 567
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


#line 572 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_19)
{
    bool _S90 = kernelContext_19->params_0[int(81)] == 0U;

#line 574
    uint layer_0 = 0U;

#line 574
    float3 _S91 = o_2;

#line 574
    float _S92 = tmax_0;
    for(;;)
    {

#line 575
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 575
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

#line 584
            bool _S93 = ((&q_0)->next());

#line 584
            if(_S93)
            {
            }
            else
            {

#line 584
                break;
            }

#line 584
        }
        uint _S94 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 585
        if(_S94 != 1U)
        {

#line 586
            return false;
        }

#line 587
        if(_S90)
        {

#line 588
            return true;
        }

#line 589
        uint _S95 = ((&q_0)->get_committed_instance_id());

#line 589
        uint _S96 = ((&q_0)->get_committed_primitive_id());

#line 589
        float2 _S97 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 589
        float _S98 = opacityAt_0(_S95, _S96, _S97, kernelContext_19);
        if(_S98 >= 1.0f)
        {

#line 591
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S91.x))) * 73856093U) ^ ((as_type<uint>((_S91.y))) * 19349663U)) ^ ((as_type<uint>((_S91.z))) * 83492791U)) ^ ((as_type<uint>((d_3.x))) * 2654435761U)) ^ ((as_type<uint>((d_3.y))) * 40503U)) ^ ((as_type<uint>((d_3.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S98)
        {

#line 600
            return true;
        }

#line 601
        float _S99 = ((&q_0)->get_committed_distance());

#line 601
        float adv_0 = _S99 + 9.9999997473787516e-05f;
        float3 _S100 = _S91 + d_3 * float3(adv_0) ;
        float _S101 = _S92 - adv_0;
        if(_S101 <= 0.0f)
        {

#line 605
            return false;
        }

#line 575
        layer_0 = layer_0 + 1U;

#line 575
        _S91 = _S100;

#line 575
        _S92 = _S101;

#line 575
    }

#line 607
    return true;
}


#line 954
uint restirScratch_0(uint pixel_2)
{

#line 954
    return pixel_2 * 80U + 56U;
}


#line 150
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_20)
{

#line 150
    uint _S102 = 3U * v_3;

#line 150
    return float3(kernelContext_20->vnormals_0[_S102], kernelContext_20->vnormals_0[_S102 + 1U], kernelContext_20->vnormals_0[_S102 + 2U]);
}


#line 140
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_21)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_21->instances_0[base_1]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_21->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_21->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 145
    float s_3;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 146
        s_3 = -1.0f;

#line 146
    }
    else
    {

#line 146
        s_3 = 1.0f;

#line 146
    }
    return float3(s_3)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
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
    float3 _S103 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_4, _S103), 0.0f))  * _S103;
}

float3 shadingPointOffset_0(float3 p_4, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S104 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S105 = float3(b1_0) ;

#line 20
    float3 _S106 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S104 * n0_0 + _S105 * n1_0 + _S106 * n2_0, ng_0)) < 0.0f)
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
    return p_4 + _S104 * terminatorLift_0(p_4 - p0_0, float3(s_4)  * n0_0) + _S105 * terminatorLift_0(p_4 - p1_0, float3(s_4)  * n1_0) + _S106 * terminatorLift_0(p_4 - p2_0, float3(s_4)  * n2_0);
}


#line 232 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_22)
{

#line 232
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 231
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_23)
{

#line 231
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 192
void basis_0(float3 n_2, float3 thread* t_0, float3 thread* b_0)
{

#line 192
    float3 a_0;

    if((abs(n_2.x)) > 0.89999997615814209f)
    {

#line 194
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 194
    }
    else
    {

#line 194
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 194
    }
    float3 _S107 = normalize(cross(n_2, a_0));

#line 195
    *b_0 = _S107;
    *t_0 = cross(_S107, n_2);
    return;
}


#line 181
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 185
        return 1.0f;
    }

#line 186
    float cost_0 = sqrt(1.0f - s2_0);
    float _S108 = eta_0 * cost_0;

#line 187
    float rs_0 = (cosi_0 - _S108) / (cosi_0 + _S108);
    float _S109 = eta_0 * cosi_0;

#line 188
    float rp_0 = (_S109 - cost_0) / (_S109 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 229
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_24)
{

#line 229
    return (as_type<float>((kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 16U + i_6])));
}


#line 397
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_25)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S110 = min(uint(x_1), 14U);
    uint _S111 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S112 = x_1 - float(_S110);
    float _S113 = y_0 - float(_S111);
    float fz_0 = z_0 - float(z0_0);

#line 407
    uint k_0;
    if(outside_0)
    {

#line 408
        k_0 = 0U;

#line 408
    }
    else
    {

#line 408
        k_0 = 9U;

#line 408
    }

#line 408
    uint _S114 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 409
    k_0 = 0U;
    for(;;)
    {

#line 410
        if(k_0 < 2U)
        {
        }
        else
        {

#line 410
            break;
        }

        uint _S115 = 1280U + (_S114 + ((z0_0 + k_0) * 16U + _S111) * 16U + _S110);

#line 413
        float _S116 = albedoAt_0(_S115, kernelContext_25);

#line 413
        float _S117 = albedoAt_0(_S115 + 1U, kernelContext_25);

#line 413
        float a_1 = mix(_S116, _S117, _S112);
        uint _S118 = _S115 + 16U;

#line 414
        float _S119 = albedoAt_0(_S118, kernelContext_25);

#line 414
        float _S120 = albedoAt_0(_S118 + 1U, kernelContext_25);
        c_4[k_0] = mix(a_1, mix(_S119, _S120, _S112), _S113);

#line 410
        k_0 = k_0 + 1U;

#line 410
    }

#line 417
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_26)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S121 = min(uint(x_2), 14U);
    uint _S122 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S121);
    float fy_0 = y_1 - float(_S122);
    uint _S123 = 1024U + _S122 * 16U + _S121;

#line 429
    float _S124 = albedoAt_0(_S123, kernelContext_26);

#line 429
    float _S125 = albedoAt_0(_S123 + 1U, kernelContext_26);

#line 429
    float a_2 = mix(_S124, _S125, fx_0);
    uint _S126 = 1024U + (_S122 + 1U) * 16U + _S121;

#line 430
    float _S127 = albedoAt_0(_S126, kernelContext_26);

#line 430
    float _S128 = albedoAt_0(_S126 + 1U, kernelContext_26);
    return mix(a_2, mix(_S127, _S128, fx_0), fy_0);
}


#line 152
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 730
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_27)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_27->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_27->instances_0[inst_2];
    uint _S129 = inst_2 + 4U;

#line 735
    float3 _S130 = vertexPos_0(kernelContext_27->indices_0[tri_1] + vo_1, kernelContext_27);

#line 735
    float3 _S131 = transformPoint_0(_S129, _S130, kernelContext_27);

#line 735
    float3 _S132 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 1U] + vo_1, kernelContext_27);

#line 735
    float3 _S133 = transformPoint_0(_S129, _S132, kernelContext_27);

#line 735
    float3 _S134 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 2U] + vo_1, kernelContext_27);

#line 735
    float3 _S135 = transformPoint_0(_S129, _S134, kernelContext_27);


    float3 c_5 = cross(_S133 - _S131, _S135 - _S131);
    float l2_0 = dot(c_5, c_5);

#line 739
    float3 _S136;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 740
        _S136 = c_5 * float3(rsqrt(l2_0)) ;

#line 740
    }
    else
    {

#line 740
        _S136 = float3(0.0f, 1.0f, 0.0f);

#line 740
    }

#line 740
    return _S136;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_28)
{

#line 758
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 761
    uint hop_0 = 0U;

#line 761
    float walked_0 = 0.0f;
    for(;;)
    {

#line 762
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 762
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 766
            return false;
        }

#line 767
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_28->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 774
            bool _S137 = ((&q_1)->next());

#line 774
            if(_S137)
            {
            }
            else
            {

#line 774
                break;
            }

#line 774
        }
        uint _S138 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 775
        if(_S138 != 1U)
        {

#line 776
            return false;
        }

#line 777
        float dt_0 = ((&q_1)->get_committed_distance());
        uint _S139 = ((&q_1)->get_committed_instance_id());

#line 778
        if(_S139 == targetInst_0)
        {
            uint prim_1 = ((&q_1)->get_committed_primitive_id());

#line 780
            float3 _S140 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_28);

            if((dot(rd_0, _S140)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S140;
                *exitPrim_0 = prim_1;
                float2 _S141 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 787
                *exitBary_0 = _S141;
                return true;
            }

#line 778
        }

#line 791
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 762
        hop_0 = hop_0 + 1U;

#line 762
        walked_0 = walked_1;

#line 762
    }

#line 793
    return false;
}



float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_29)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_29->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_29->instances_0[inst_3];
    uint i0_0 = kernelContext_29->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_29->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_29->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 808
    float3 _S142 = vertexNormal_0(i0_0, kernelContext_29);
    float3 _S143 = float3(b0_0)  * _S142;

#line 809
    float3 _S144 = vertexNormal_0(i1_0, kernelContext_29);

#line 809
    float3 _S145 = _S143 + float3(b1_1)  * _S144;

#line 809
    float3 _S146 = vertexNormal_0(i2_0, kernelContext_29);

#line 809
    float3 nsObj_0 = _S145 + float3(b2_1)  * _S146;

#line 809
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 811
        float3 _S147 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_29);

        float3 ns_1 = normalize(_S147);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 814
            ns_0 = - ns_1;

#line 814
        }
        else
        {

#line 814
            ns_0 = ns_1;

#line 814
        }

#line 811
    }
    else
    {

#line 811
        ns_0 = ngOut_0;

#line 811
    }

#line 817
    uint mi_1 = kernelContext_29->instances_0[inst_3 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_29->materials_0[mi_1 + 13U]);

#line 818
    bool _S148;
    if(texNm_0 > 0U)
    {

#line 819
        _S148 = bumpWeight_0 > 0.0099999997764825821f;

#line 819
    }
    else
    {

#line 819
        _S148 = false;

#line 819
    }

#line 819
    if(_S148)
    {
        uint _S149 = inst_3 + 4U;

#line 821
        float3 _S150 = vertexPos_0(i0_0, kernelContext_29);

#line 821
        float3 _S151 = transformPoint_0(_S149, _S150, kernelContext_29);

#line 821
        float3 _S152 = vertexPos_0(i1_0, kernelContext_29);

#line 821
        float3 _S153 = transformPoint_0(_S149, _S152, kernelContext_29);

#line 821
        float3 _S154 = vertexPos_0(i2_0, kernelContext_29);

#line 821
        float3 _S155 = transformPoint_0(_S149, _S154, kernelContext_29);


        float3 e1_0 = _S153 - _S151;
        float3 e2_0 = _S155 - _S151;
        uint _S156 = 2U * i0_0;

#line 826
        float2 uv0_1 = float2(kernelContext_29->uvs_0[_S156], kernelContext_29->uvs_0[_S156 + 1U]);
        uint _S157 = 2U * i1_0;
        uint _S158 = 2U * i2_0;
        float2 _S159 = float2(kernelContext_29->uvs_0[_S157], kernelContext_29->uvs_0[_S157 + 1U]) - uv0_1;

#line 829
        float2 _S160 = float2(kernelContext_29->uvs_0[_S158], kernelContext_29->uvs_0[_S158 + 1U]) - uv0_1;

#line 829
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S159 + float2(b2_1)  * _S160;


        float _S161 = _S159.x;

#line 832
        float _S162 = _S160.y;

#line 832
        float _S163 = _S160.x;

#line 832
        float _S164 = _S159.y;

#line 832
        float det_0 = _S161 * _S162 - _S163 * _S164;

#line 832
        float3 _S165 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S162)  - e2_0 * float3(_S164) ) / _S165;
        float3 dPdv_0 = (e2_0 * float3(_S161)  - e1_0 * float3(_S163) ) / _S165;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 836
            _S148 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 836
        }
        else
        {

#line 836
            _S148 = false;

#line 836
        }

#line 836
        if(_S148)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 839
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 840
                bt_1 = - bt_0;

#line 840
            }
            else
            {

#line 840
                bt_1 = bt_0;

#line 840
            }

#line 840
            float3 _S166 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_29);

            float3 nt_0 = _S166 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_29->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 843
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 836
        }

#line 819
    }

#line 847
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 847
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 847
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_30)
{

#line 867
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S167 = float3(1.0f) ;

#line 870
    *rwThr_0 = _S167;
    float3 a_3 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 871
    float3 _S168 = float3(1.0f) ;

    float3 sssAlpha_0 = _S168 - exp(a_3 * (float3(-5.094059944152832f)  + a_3 * (float3(2.6118800640106201f)  - a_3 * float3(4.3180499076843262f) )));


    float3 _S169 = float3(9.9999997473787516e-05f) ;
    float3 _S170 = _S168 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S167 - sssAlpha_0), _S169)), float3(0.18000000715255737f) , _S167), _S169);


    float _S171 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S172 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S173 = - ngIn_0;

#line 884
    thread float3 tIn_0;

#line 884
    thread float3 bIn_0;
    basis_0(_S173, &tIn_0, &bIn_0);
    float _S174 = Rng_next_0(rng_2);

#line 886
    float _S175 = Rng_next_0(rng_2);

#line 886
    float3 dLoc_0 = cosineLocal_0(_S174, _S175);

#line 886
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S173);

#line 886
    uint step_0 = 0U;

#line 886
    float3 pos_0 = _S172;


    for(;;)
    {

#line 889
        if(step_0 < 48U)
        {
        }
        else
        {

#line 889
            break;
        }
        float3 _S176 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S176.x + _S176.y + _S176.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 894
            return false;
        }

#line 895
        float3 cpdf_0 = _S176 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S177 = cpdf_0.x;

#line 897
        uint ch_0;

#line 897
        if(uc_0 < _S177)
        {

#line 897
            ch_0 = 0U;

#line 897
        }
        else
        {

#line 897
            if(uc_0 < (_S177 + cpdf_0.y))
            {

#line 897
                ch_0 = 1U;

#line 897
            }
            else
            {

#line 897
                ch_0 = 2U;

#line 897
            }

#line 897
        }

        float _S178 = Rng_next_0(rng_2);

#line 899
        float tStep_0 = - log(max(1.0f - _S178, 9.99999997475242708e-07f)) / _S170[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 904
        bool _S179 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_30);
        if(_S179)
        {
            float3 tr_0 = exp(- _S170 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 910
                return false;
            }

#line 911
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 913
            float3 _S180 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S171, kernelContext_30);
            *nExitShade_0 = _S180;
            return true;
        }

#line 915
        float3 _S181 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S181;
        float3 tr_1 = exp(- _S170 * _S181);
        float pdfScat_0 = dot(cpdf_0, _S170 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 922
            return false;
        }

#line 923
        *rwThr_0 = *rwThr_0 * (_S170 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S182 = Rng_next_0(rng_2);

#line 926
        float cosT_0 = 1.0f - 2.0f * _S182;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S183 = Rng_next_0(rng_2);

#line 928
        float phi_1 = 6.2831854820251465f * _S183;
        float3 _S184 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S185 = Rng_next_0(rng_2);

#line 935
            if(_S185 > pr_0)
            {

#line 936
                return false;
            }

#line 937
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 932
        }

#line 889
        uint _S186 = step_0 + 1U;

#line 889
        rd_1 = _S184;

#line 889
        step_0 = _S186;

#line 889
        pos_0 = pos_1;

#line 889
    }

#line 940
    return false;
}


#line 60
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 117
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_31)
{
    uint w_3 = kernelContext_31->params_0[int(0)];
    uint _S187 = pixel_3 / w_3;

#line 120
    uint _S188 = _S187 * 32U / kernelContext_31->params_0[int(1)];

#line 120
    uint _S189 = _S188 * 32U;

#line 120
    uint _S190 = pixel_3 % w_3;

#line 120
    uint _S191 = _S190 * 32U / w_3;

#line 120
    uint tile_0 = _S189 + _S191;
    return ((kernelContext_31->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 236
float iesFactor_0(uint po_0, float3 d_5, KernelContext_0 thread* kernelContext_32)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_5, float3((as_type<float>((kernelContext_32->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_5, float3((as_type<float>((kernelContext_32->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 5U]))))), dot(d_5, float3((as_type<float>((kernelContext_32->lights_0[po_0]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 2U])))))));

#line 242
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 243
        ph_1 = ph_0 + 360.0f;

#line 243
    }
    else
    {

#line 243
        ph_1 = ph_0;

#line 243
    }

    uint _S192 = min(uint(th_0), 179U);
    uint _S193 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S192);

    uint t_1 = po_0 + 9U;
    uint _S194 = t_1 + _S193 * 181U + _S192;
    uint _S195 = t_1 + (_S193 + 1U) * 181U + _S192;
    return mix(mix((as_type<float>((kernelContext_32->lights_0[_S194]))), (as_type<float>((kernelContext_32->lights_0[_S194 + 1U]))), ft_0), mix((as_type<float>((kernelContext_32->lights_0[_S195]))), (as_type<float>((kernelContext_32->lights_0[_S195 + 1U]))), ft_0), ph_1 - float(_S193));
}


#line 166
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_6 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_6 * d_6);
}


#line 159
float G1_0(float cosT_1, float alpha_1)
{
    float c2_0 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_0) / max(c2_0, 9.99999993922529029e-09f))));
}


#line 173
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 371
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_33)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S196 = min(uint(x_3), 30U);
    uint _S197 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S196);
    float fy_1 = y_2 - float(_S197);
    uint _S198 = _S197 * 32U + _S196;

#line 379
    float _S199 = albedoAt_0(_S198, kernelContext_33);

#line 379
    float _S200 = albedoAt_0(_S198 + 1U, kernelContext_33);

#line 379
    float a_4 = mix(_S199, _S200, fx_1);
    uint _S201 = (_S197 + 1U) * 32U + _S196;

#line 380
    float _S202 = albedoAt_0(_S201, kernelContext_33);

#line 380
    float _S203 = albedoAt_0(_S201 + 1U, kernelContext_33);
    return mix(a_4, mix(_S202, _S203, fx_1), fy_1);
}


#line 345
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


#line 388
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_34)
{
    if(kernelContext_34->params_0[int(29)] == 0U)
    {

#line 391
        return float3(1.0f) ;
    }

#line 391
    float3 _S204 = s_5->albedo_1;

#line 391
    float _S205 = ggxAlbedo_0(cosO_3, s_5->alpha_3, kernelContext_34);
    return float3(1.0f)  + _S204 * float3((1.0f / max(_S205, 0.05000000074505806f) - 1.0f)) ;
}


#line 436
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 363
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 446
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_35)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S206 = max(dot(woL_0, hh_0), 0.0f);

    float _S207 = hh_0.z;

#line 451
    float _S208 = woL_0.z;

#line 451
    float _S209 = wiL_0.z;

#line 451
    float _S210 = 4.0f * _S208;

#line 451
    float core_0 = D_0(_S207, s_6->alpha_3) * G1_0(_S208, s_6->alpha_3) * G1_0(_S209, s_6->alpha_3) / _S210;

#line 451
    float _S211 = s_6->transmission_1;

    thread Lobes_0 l_1;

#line 453
    float _S212 = s_6->metallic_0;

#line 453
    float3 _S213 = s_6->albedo_1;
    float3 _S214 = float3(s_6->metallic_0)  * schlick_0(s_6->albedo_1, _S206);

#line 454
    float3 _S215 = multiscatterFactor_0(s_6, _S208, kernelContext_35);
    float _S216 = 1.0f - _S212;

#line 455
    float _S217 = 1.0f - _S211;

#line 454
    (&l_1)->specular_1 = _S214 * _S215 * float3(core_0)  + float3((_S216 * (_S211 * fresnelDielectric_0(_S206, s_6->eta_1) * s_6->tComp_0 + _S217 * fresnelDielectric_0(_S206, s_6->ior_1)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S216 * _S217 * (1.0f - s_6->fSel_0)))  * _S213 * float3((_S209 / 3.1415927410125732f)) ;

#line 456
    float _S218 = s_6->sheenP_0;

    if((s_6->sheenP_0) > 0.0f)
    {

#line 458
        float3 _S219 = float3((1.0f - _S218)) ;

        (&l_1)->specular_1 = _S219 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S208, _S209, _S207, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S219;

#line 458
    }

#line 458
    float _S220 = s_6->coat_0;

#line 463
    if((s_6->coat_0) > 0.0f)
    {

#line 463
        float3 _S221 = float3((1.0f - s_6->coatP_0)) ;

#line 469
        (&l_1)->specular_1 = _S221 * (&l_1)->specular_1 + float3((_S220 * fresnelDielectric_0(_S206, 1.5f) * (D_0(_S207, s_6->coatAlpha_0) * G1_0(_S208, s_6->coatAlpha_0) * G1_0(_S209, s_6->coatAlpha_0) / _S210))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S221;

#line 463
    }

#line 472
    return l_1;
}


#line 501
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_36)
{
    if(depth_5 > 0U)
    {

#line 503
        float3 _S222 = clampIndirect_0(depth_5, c_7, kernelContext_36);


        this_3->total_0 = this_3->total_0 + _S222;
        Parts_file_0(this_3, depth_5, cls_3, _S222);

#line 503
    }
    else
    {

#line 511
        this_3->total_0 = this_3->total_0 + c_7;
        this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
        this_3->specular_0 = this_3->specular_0 + cs_0;

#line 503
    }

#line 515
    return;
}


#line 257
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_7, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_37)
{

#line 257
    bool _S223;

    if(any(isnan(u_1)))
    {

#line 259
        _S223 = true;

#line 259
    }
    else
    {

#line 259
        _S223 = any(isinf(u_1));

#line 259
    }

#line 259
    if(_S223)
    {

#line 259
        _S223 = true;

#line 259
    }
    else
    {

#line 259
        _S223 = any(isnan(s_7));

#line 259
    }

#line 259
    if(_S223)
    {

#line 259
        _S223 = true;

#line 259
    }
    else
    {

#line 259
        _S223 = any(isinf(s_7));

#line 259
    }

#line 259
    if(_S223)
    {

#line 260
        return;
    }

#line 261
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_7);
    float device* _S224 = kernelContext_37->lighting_0+o_3;

#line 264
    *_S224 = *_S224 + u_1.x;
    float device* _S225 = kernelContext_37->lighting_0+(o_3 + 1U);

#line 265
    *_S225 = *_S225 + u_1.y;
    float device* _S226 = kernelContext_37->lighting_0+(o_3 + 2U);

#line 266
    *_S226 = *_S226 + u_1.z;
    float device* _S227 = kernelContext_37->lighting_0+(o_3 + 3U);

#line 267
    *_S227 = *_S227 + w_4;
    float device* _S228 = kernelContext_37->lighting_0+(o_3 + 4U);

#line 268
    *_S228 = *_S228 + w_4 * r_5;
    float device* _S229 = kernelContext_37->lighting_0+(o_3 + 5U);

#line 269
    *_S229 = *_S229 + s_7.x;
    float device* _S230 = kernelContext_37->lighting_0+(o_3 + 6U);

#line 270
    *_S230 = *_S230 + s_7.y;
    float device* _S231 = kernelContext_37->lighting_0+(o_3 + 7U);

#line 271
    *_S231 = *_S231 + s_7.z;
    float device* _S232 = kernelContext_37->lighting_0+(o_3 + 8U);

#line 272
    *_S232 = *_S232 + wd_0 * wi_0.x;
    float device* _S233 = kernelContext_37->lighting_0+(o_3 + 9U);

#line 273
    *_S233 = *_S233 + wd_0 * wi_0.y;
    float device* _S234 = kernelContext_37->lighting_0+(o_3 + 10U);

#line 274
    *_S234 = *_S234 + wd_0 * wi_0.z;
    float device* _S235 = kernelContext_37->lighting_0+(o_3 + 11U);

#line 275
    *_S235 = *_S235 + wd_0 * lit_0;
    return;
}


#line 956
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 956
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1225
void restirGbuffer_0(uint pixel_5, float3 p_5, float3 n_3, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_38)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_38->params_0[int(6)] & 1U);
    *(kernelContext_38->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_38->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_38->restir_0+(co_1 + 8U)) = p_5.x;
    *(kernelContext_38->restir_0+(co_1 + 9U)) = p_5.y;
    *(kernelContext_38->restir_0+(co_1 + 10U)) = p_5.z;
    *(kernelContext_38->restir_0+(co_1 + 11U)) = n_3.x;
    *(kernelContext_38->restir_0+(co_1 + 12U)) = n_3.y;
    *(kernelContext_38->restir_0+(co_1 + 13U)) = n_3.z;
    *(kernelContext_38->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_38->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 979
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S236 = Rng_next_0(rng_3);

#line 987
    float angle_0 = _S236 * 6.2831854820251465f;
    float _S237 = Rng_next_0(rng_3);

#line 988
    float rad_0 = sqrt(_S237) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 990
    bool _S238;
    if((*dx_0) != int(0))
    {

#line 991
        _S238 = true;

#line 991
    }
    else
    {

#line 991
        _S238 = (*dy_0) != int(0);

#line 991
    }

#line 991
    return _S238;
}


#line 959
bool restirCompatible_0(uint ro_1, float3 p_6, float3 n_4, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_39)
{
    if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 962
        return false;
    }
    if((dot(float3(*(kernelContext_39->restir_0+(ro_1 + 11U)), *(kernelContext_39->restir_0+(ro_1 + 12U)), *(kernelContext_39->restir_0+(ro_1 + 13U))), n_4)) < 0.89999997615814209f)
    {

#line 965
        return false;
    }

#line 966
    if((abs(*(kernelContext_39->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 967
        return false;
    }

#line 968
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_39->restir_0+(ro_1 + 15U));

#line 970
        bool _S239;

        if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 972
            _S239 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 972
        }
        else
        {

#line 972
            _S239 = false;

#line 972
        }

#line 971
        return _S239;
    }


    return (length(float3(*(kernelContext_39->restir_0+(ro_1 + 8U)), *(kernelContext_39->restir_0+(ro_1 + 9U)), *(kernelContext_39->restir_0+(ro_1 + 10U))) - p_6)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 475
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_40)
{

#line 475
    Lobes_0 _S240 = evalLobes_0(s_8, woL_1, wiL_1, kernelContext_40);


    return _S240.specular_1 + _S240.diffuse_0;
}


#line 1244
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_7, float3 n_5, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_41)
{
    uint w_5 = kernelContext_41->params_0[int(0)];
    uint _S241 = kernelContext_41->params_0[int(6)] & 1U;
    float _S242 = float(max(kernelContext_41->params_0[int(38)], 1U));



    float3 _S243 = float3(0.0f) ;

#line 1252
    bool hasHistory_0;



    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1256
        hasHistory_0 = true;

#line 1256
    }
    else
    {

#line 1256
        hasHistory_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1256
    }

#line 1256
    uint k_1;

#line 1256
    float pSel_0;

#line 1256
    float mTotal_0;

#line 1256
    float wsum_0;

#line 1256
    float3 cSel_0;

#line 1256
    float3 xSel_0;

#line 1256
    float3 nSel_0;

#line 1256
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1257
        bool crossFrame_0;

        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1259
            crossFrame_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1259
        }
        else
        {

#line 1259
            crossFrame_0 = false;

#line 1259
        }
        uint _S244 = pixel_6 % w_5;

#line 1260
        int nx_0 = int(_S244);
        uint _S245 = pixel_6 / w_5;

#line 1261
        int ny_0 = int(_S245);

#line 1261
        uint _S246;

        if(crossFrame_0)
        {

#line 1263
            _S246 = 0U;

#line 1263
        }
        else
        {

#line 1263
            _S246 = kernelContext_41->params_0[int(85)];

#line 1263
        }
        int _S247 = int(kernelContext_41->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1267
        pSel_0 = 0.0f;

#line 1267
        cSel_0 = _S243;

#line 1267
        xSel_0 = _S243;

#line 1267
        nSel_0 = _S243;

#line 1267
        lSel_0 = _S243;

#line 1267
        k_1 = 0U;

#line 1267
        mTotal_0 = 0.0f;

#line 1267
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1268
            if(k_1 < (1U + _S246))
            {
            }
            else
            {

#line 1268
                break;
            }

#line 1268
            bool _S248;

#line 1268
            bool _S249;

#line 1268
            int ny_1;

#line 1268
            int nx_1;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1274
                thread int dy_1;
                bool _S250 = sampleDiskOffset_0(_S247, &nrng_0, &dx_1, &dy_1);

#line 1275
                if(!_S250)
                {

#line 1276
                    k_1 = k_1 + 1U;

#line 1268
                    continue;
                }

#line 1277
                int nx_2 = nx_0 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_2 < int(0))
                {

#line 1279
                    hasHistory_0 = true;

#line 1279
                }
                else
                {

#line 1279
                    hasHistory_0 = ny_2 < int(0);

#line 1279
                }

#line 1279
                if(hasHistory_0)
                {

#line 1279
                    _S248 = true;

#line 1279
                }
                else
                {

#line 1279
                    _S248 = nx_2 >= int(w_5);

#line 1279
                }

#line 1279
                if(_S248)
                {

#line 1279
                    _S249 = true;

#line 1279
                }
                else
                {

#line 1279
                    _S249 = ny_2 >= int(kernelContext_41->params_0[int(1)]);

#line 1279
                }

#line 1279
                if(_S249)
                {

#line 1280
                    k_1 = k_1 + 1U;

#line 1268
                    continue;
                }

#line 1268
                ny_1 = ny_2;

#line 1268
                nx_1 = nx_2;



            }
            else
            {

#line 1272
                ny_1 = ny_0;

#line 1272
                nx_1 = nx_0;

#line 1272
            }

#line 1282
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S241 ^ 1U);

#line 1282
            float _S251 = surf_0->alpha_3;
            if(crossFrame_0)
            {

#line 1283
                hasHistory_0 = k_1 == 0U;

#line 1283
            }
            else
            {

#line 1283
                hasHistory_0 = false;

#line 1283
            }

#line 1283
            bool _S252 = restirCompatible_0(ro_2, p_7, n_5, pHitT_2, _S251, objMat_2, hasHistory_0, kernelContext_41);

#line 1283
            if(!_S252)
            {

#line 1284
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1285
            float _S253 = min(*(kernelContext_41->restir_0+(ro_2 + 26U)), _S242);
            if(_S253 <= 0.0f)
            {

#line 1287
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1288
            float mTotal_1 = mTotal_0 + _S253;
            if((as_type<uint>((*(kernelContext_41->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1289
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1291
            float3 pq_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 8U)), *(kernelContext_41->restir_0+(ro_2 + 9U)), *(kernelContext_41->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 16U)), *(kernelContext_41->restir_0+(ro_2 + 17U)), *(kernelContext_41->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_41->restir_0+(ro_2 + 19U)), *(kernelContext_41->restir_0+(ro_2 + 20U)), *(kernelContext_41->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_41->restir_0+(ro_2 + 22U)), *(kernelContext_41->restir_0+(ro_2 + 23U)), *(kernelContext_41->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_7;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_5, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1302
                _S248 = true;

#line 1302
            }
            else
            {

#line 1302
                _S248 = dR_0 < 0.0010000000474974513f;

#line 1302
            }

#line 1302
            if(_S248)
            {

#line 1302
                _S249 = true;

#line 1302
            }
            else
            {

#line 1302
                _S249 = dQ_0 < 0.0010000000474974513f;

#line 1302
            }

#line 1302
            bool _S254;

#line 1302
            if(_S249)
            {

#line 1302
                _S254 = true;

#line 1302
            }
            else
            {

#line 1302
                _S254 = cosR_0 < 0.05000000074505806f;

#line 1302
            }

#line 1302
            bool _S255;

#line 1302
            if(_S254)
            {

#line 1302
                _S255 = true;

#line 1302
            }
            else
            {

#line 1302
                _S255 = cosQ_0 < 0.05000000074505806f;

#line 1302
            }

#line 1302
            if(_S255)
            {

#line 1302
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1304
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1304
            bool _S256;
            if(jac_0 > 5.0f)
            {

#line 1305
                _S256 = true;

#line 1305
            }
            else
            {

#line 1305
                _S256 = jac_0 < 0.20000000298023224f;

#line 1305
            }

#line 1305
            if(_S256)
            {

#line 1305
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1268
            float3 _S257 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_41);

#line 1307
            float3 c_8 = _S257 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1308
            bool _S258;
            if(phat_0 <= 0.0f)
            {

#line 1309
                _S258 = true;

#line 1309
            }
            else
            {

#line 1309
                _S258 = !isfinite(phat_0);

#line 1309
            }

#line 1309
            bool _S259;

#line 1309
            if(_S258)
            {

#line 1309
                _S259 = true;

#line 1309
            }
            else
            {

#line 1309
                bool _S260 = occluded_0(p_7, wi_1, dR_0 * 0.99900001287460327f, kernelContext_41);

#line 1309
                _S259 = _S260;

#line 1309
            }

#line 1309
            if(_S259)
            {

#line 1309
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1311
            float wgt_0 = phat_0 * *(kernelContext_41->restir_0+(ro_2 + 25U)) * _S253 * jac_0;

#line 1311
            bool _S261;
            if(!isfinite(wgt_0))
            {

#line 1312
                _S261 = true;

#line 1312
            }
            else
            {

#line 1312
                _S261 = wgt_0 <= 0.0f;

#line 1312
            }

#line 1312
            if(_S261)
            {

#line 1312
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1314
            float wsum_1 = wsum_0 + wgt_0;
            float _S262 = Rng_next_0(rng_4);

#line 1315
            float pSel_1;

#line 1315
            float3 cSel_1;

#line 1315
            float3 xSel_1;

#line 1315
            float3 nSel_1;

#line 1315
            float3 lSel_1;

#line 1315
            if((_S262 * wsum_1) < wgt_0)
            {

#line 1315
                pSel_1 = phat_0;

#line 1315
                cSel_1 = c_8;

#line 1315
                xSel_1 = x2_0;

#line 1315
                nSel_1 = n2_1;

#line 1315
                lSel_1 = l2_1;

#line 1315
            }
            else
            {

#line 1315
                pSel_1 = pSel_0;

#line 1315
                cSel_1 = cSel_0;

#line 1315
                xSel_1 = xSel_0;

#line 1315
                nSel_1 = nSel_0;

#line 1315
                lSel_1 = lSel_0;

#line 1315
            }

#line 1315
            pSel_0 = pSel_1;

#line 1315
            cSel_0 = cSel_1;

#line 1315
            xSel_0 = xSel_1;

#line 1315
            nSel_0 = nSel_1;

#line 1315
            lSel_0 = lSel_1;

#line 1315
            mTotal_0 = mTotal_1;

#line 1315
            wsum_0 = wsum_1;

#line 1268
            k_1 = k_1 + 1U;

#line 1268
        }

#line 1257
    }
    else
    {

#line 1257
        pSel_0 = 0.0f;

#line 1257
        cSel_0 = _S243;

#line 1257
        xSel_0 = _S243;

#line 1257
        nSel_0 = _S243;

#line 1257
        lSel_0 = _S243;

#line 1257
        wsum_0 = 0.0f;

#line 1257
        mTotal_0 = 0.0f;

#line 1257
    }

#line 1325
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_41->restir_0+so_0) = wsum_0;
    *(kernelContext_41->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_41->restir_0+(so_0 + 2U)) = pSel_0;

#line 1328
    k_1 = 0U;
    for(;;)
    {

#line 1329
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1329
            break;
        }
        *(kernelContext_41->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1329
        k_1 = k_1 + 1U;

#line 1329
    }

#line 1336
    *(kernelContext_41->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 311
uint sampleAlias_0(float device* table_0, uint base_2, uint n_6, float u_2)
{
    float x_4 = u_2 * float(n_6);
    uint _S263 = min(uint(x_4), n_6 - 1U);

    uint _S264 = base_2 + 2U * _S263;

#line 316
    uint _S265;

#line 316
    if((x_4 - float(_S263)) < table_0[_S264])
    {

#line 316
        _S265 = _S263;

#line 316
    }
    else
    {

#line 316
        _S265 = (as_type<uint>((table_0[_S264 + 1U])));

#line 316
    }

#line 316
    return _S265;
}


#line 997
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_8, float3 n_7, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_42)
{
    uint o_4 = e_0 * 16U;
    float3 a_5 = float3(kernelContext_42->emitters_0[o_4], kernelContext_42->emitters_0[o_4 + 1U], kernelContext_42->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_42->emitters_0[o_4 + 3U], kernelContext_42->emitters_0[o_4 + 4U], kernelContext_42->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_42->emitters_0[o_4 + 6U], kernelContext_42->emitters_0[o_4 + 7U], kernelContext_42->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_8;
    float d2_0 = dot(toL_0, toL_0);
    float _S266 = sqrt(d2_0);

#line 1005
    *dist_0 = _S266;
    float3 _S267 = toL_0 / float3(max(_S266, 9.99999997475242708e-07f)) ;

#line 1006
    *wi_2 = _S267;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_5, c_9 - a_5)), _S267));
    *cosi_1 = dot(n_7, _S267);
    *g_0 = float3(kernelContext_42->emitters_0[o_4 + 9U], kernelContext_42->emitters_0[o_4 + 10U], kernelContext_42->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_42->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_42->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1012
    bool _S268;

    if((*cosi_1) > 0.0f)
    {

#line 1014
        _S268 = cosl_0 > 9.9999997473787516e-06f;

#line 1014
    }
    else
    {

#line 1014
        _S268 = false;

#line 1014
    }

#line 1014
    if(_S268)
    {

#line 1014
        _S268 = d2_0 > 9.999999960041972e-13f;

#line 1014
    }
    else
    {

#line 1014
        _S268 = false;

#line 1014
    }

#line 1014
    if(_S268)
    {

#line 1014
        _S268 = ((as_type<uint>((kernelContext_42->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1014
    }
    else
    {

#line 1014
        _S268 = false;

#line 1014
    }

#line 1014
    return _S268;
}


#line 532
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S269 = woL_3.z;

#line 536
    float _S270 = hh_1.z;

#line 536
    float _S271 = 4.0f * _S269;

    float _S272 = 1.0f - s_9->metallic_0;

#line 538
    float _S273 = 1.0f - s_9->transmission_1;
    float _S274 = wiL_2.z;
    float q_2 = (s_9->metallic_0 + _S272 * (s_9->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_9->eta_1) + _S273 * s_9->fSel_0)) * (G1_0(_S269, s_9->alpha_3) * D_0(_S270, s_9->alpha_3) / _S271) + _S272 * _S273 * (1.0f - s_9->fSel_0) * _S274 / 3.1415927410125732f;

#line 540
    float _S275 = s_9->sheenP_0;

#line 540
    float q_3;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 541
        q_3 = (1.0f - _S275) * q_2 + _S275 * _S274 / 3.1415927410125732f;

#line 541
    }
    else
    {

#line 541
        q_3 = q_2;

#line 541
    }

    if((s_9->coat_0) > 0.0f)
    {

#line 543
        q_3 = (1.0f - s_9->coatP_0) * q_3 + s_9->coatP_0 * (G1_0(_S269, s_9->coatAlpha_0) * D_0(_S270, s_9->coatAlpha_0) / _S271);

#line 543
    }

#line 548
    return q_3;
}


#line 1018
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 1018
    float _S276 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S277 = plsa_1 * plsa_1;

#line 1021
    return _S277 / max(_S277 + _S276 * _S276, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1038
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_9, float3 n_8, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_43)
{

#line 1038
    uint selE_0;

#line 1038
    float q_4;

#line 1038
    float phat_1;

#line 1038
    float selPhat_0;

#line 1038
    float3 selX_0;

#line 1038
    bool hasHistory_1;

    uint w_6 = kernelContext_43->params_0[int(0)];
    uint cur_0 = kernelContext_43->params_0[int(6)] & 1U;
    uint _S278 = kernelContext_43->params_0[int(23)];
    float _S279 = float(max(kernelContext_43->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_43->params_0[int(37)], 1U));



    float3 _S280 = float3(0.0f) ;

#line 1048
    uint selE_1 = 0U;

#line 1048
    float selPhat_1 = 0.0f;

#line 1048
    float3 selX_1 = _S280;

#line 1048
    uint k_2 = 0U;

#line 1048
    float mTotal_2 = 0.0f;

#line 1048
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1050
        if(k_2 < (max(kernelContext_43->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1050
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_43->emitCdf_0, 0U, _S278, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_43->emitters_0[o_5], kernelContext_43->emitters_0[o_5 + 1U], kernelContext_43->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_43->emitters_0[o_5 + 3U], kernelContext_43->emitters_0[o_5 + 4U], kernelContext_43->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_43->emitters_0[o_5 + 6U], kernelContext_43->emitters_0[o_5 + 7U], kernelContext_43->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_43->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1063
            q_4 = kernelContext_43->emitters_0[o_5 + 13U] / area_0;

#line 1063
        }
        else
        {

#line 1063
            q_4 = 0.0f;

#line 1063
        }
        thread float3 wi_3;

#line 1064
        thread float3 g_1;
        thread float dist_1;

#line 1065
        thread float cosi_2;

#line 1065
        thread float plsa_2;

        if(q_4 > 0.0f)
        {

#line 1067
            bool _S281 = restirLight_0(lo_0, recv_1, x_7, p_9, n_8, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_43);

#line 1067
            hasHistory_1 = _S281;

#line 1067
        }
        else
        {

#line 1067
            hasHistory_1 = false;

#line 1067
        }

#line 1067
        if(hasHistory_1)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1069
            float3 _S282 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_43);
            float _S283 = lum_0(_S282 * g_1);

#line 1070
            float _S284 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 1070
            phat_1 = _S283 * _S284;

#line 1067
        }
        else
        {

#line 1067
            phat_1 = 0.0f;

#line 1067
        }

#line 1072
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S285 = Rng_next_0(rng_5);

#line 1077
            if((_S285 * wsum_3) < wgt_1)
            {

#line 1077
                selE_0 = lo_0 + 1U;

#line 1077
                selPhat_0 = phat_1;

#line 1077
                selX_0 = x_7;

#line 1077
            }
            else
            {

#line 1077
                selE_0 = selE_1;

#line 1077
                selPhat_0 = selPhat_1;

#line 1077
                selX_0 = selX_1;

#line 1077
            }

#line 1077
            selE_1 = selE_0;

#line 1077
            selPhat_1 = selPhat_0;

#line 1077
            selX_1 = selX_0;

#line 1077
            wsum_2 = wsum_3;

#line 1074
        }

#line 1050
        k_2 = k_2 + 1U;

#line 1050
        mTotal_2 = mTotal_3;

#line 1050
    }

#line 1086
    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1086
        hasHistory_1 = true;

#line 1086
    }
    else
    {

#line 1086
        hasHistory_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1086
    }

#line 1086
    uint k_3;

#line 1086
    bool crossFrame_1;

#line 1086
    bool _S286;

#line 1086
    bool _S287;

#line 1086
    bool _S288;

#line 1086
    int ny_3;

#line 1086
    int nx_3;
    if(hasHistory_1)
    {
        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1089
            crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1089
        }
        else
        {

#line 1089
            crossFrame_1 = false;

#line 1089
        }
        uint _S289 = pixel_7 % w_6;

#line 1090
        int nx_4 = int(_S289);
        uint _S290 = pixel_7 / w_6;

#line 1091
        int ny_4 = int(_S290);



        if(crossFrame_1)
        {

#line 1095
            k_2 = 0U;

#line 1095
        }
        else
        {

#line 1095
            k_2 = kernelContext_43->params_0[int(85)];

#line 1095
        }
        int _S291 = int(kernelContext_43->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1100
        k_3 = 0U;
        for(;;)
        {

#line 1101
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1101
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1107
                thread int dy_2;
                bool _S292 = sampleDiskOffset_0(_S291, &nrng_1, &dx_2, &dy_2);

#line 1108
                if(!_S292)
                {

#line 1109
                    k_3 = k_3 + 1U;

#line 1101
                    continue;
                }

#line 1110
                int nx_5 = nx_4 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_5 < int(0))
                {

#line 1112
                    _S286 = true;

#line 1112
                }
                else
                {

#line 1112
                    _S286 = ny_5 < int(0);

#line 1112
                }

#line 1112
                if(_S286)
                {

#line 1112
                    _S287 = true;

#line 1112
                }
                else
                {

#line 1112
                    _S287 = nx_5 >= int(w_6);

#line 1112
                }

#line 1112
                if(_S287)
                {

#line 1112
                    _S288 = true;

#line 1112
                }
                else
                {

#line 1112
                    _S288 = ny_5 >= int(kernelContext_43->params_0[int(1)]);

#line 1112
                }

#line 1112
                if(_S288)
                {

#line 1113
                    k_3 = k_3 + 1U;

#line 1101
                    continue;
                }

#line 1101
                ny_3 = ny_5;

#line 1101
                nx_3 = nx_5;



            }
            else
            {

#line 1105
                ny_3 = ny_4;

#line 1105
                nx_3 = nx_4;

#line 1105
            }

#line 1115
            uint ro_3 = restirBase_0(uint(ny_3) * w_6 + uint(nx_3), cur_0 ^ 1U);

#line 1115
            float _S293 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1116
                _S286 = k_3 == 0U;

#line 1116
            }
            else
            {

#line 1116
                _S286 = false;

#line 1116
            }

#line 1116
            bool _S294 = restirCompatible_0(ro_3, p_9, n_8, pHitT_3, _S293, objMat_3, _S286, kernelContext_43);

#line 1116
            if(!_S294)
            {

#line 1117
                k_3 = k_3 + 1U;

#line 1101
                continue;
            }

#line 1118
            float _S295 = min(*(kernelContext_43->restir_0+(ro_3 + 5U)), _S279);
            if(_S295 <= 0.0f)
            {

#line 1120
                k_3 = k_3 + 1U;

#line 1101
                continue;
            }

#line 1121
            uint ei_0 = (as_type<uint>((*(kernelContext_43->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S295;
            if(ei_0 == 0U)
            {

#line 1123
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1101
                continue;
            }

#line 1125
            float3 xc_0 = float3(*(kernelContext_43->restir_0+(ro_3 + 1U)), *(kernelContext_43->restir_0+(ro_3 + 2U)), *(kernelContext_43->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1126
            thread float3 g_2;
            thread float dist_2;

#line 1127
            thread float cosi_3;

#line 1127
            thread float plsa_3;

#line 1127
            bool _S296 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_9, n_8, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_43);

            if(_S296)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1131
                float3 _S297 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_43);
                float _S298 = lum_0(_S297 * g_2);

#line 1132
                float _S299 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 1132
                q_4 = _S298 * _S299;

#line 1129
            }
            else
            {

#line 1129
                q_4 = 0.0f;

#line 1129
            }

#line 1134
            float wgt_2 = q_4 * *(kernelContext_43->restir_0+(ro_3 + 4U)) * _S295;
            if(wgt_2 > 0.0f)
            {

#line 1135
                _S287 = isfinite(wgt_2);

#line 1135
            }
            else
            {

#line 1135
                _S287 = false;

#line 1135
            }

#line 1135
            if(_S287)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S300 = Rng_next_0(rng_5);

#line 1138
                if((_S300 * wsum_4) < wgt_2)
                {

#line 1138
                    selE_0 = ei_0;

#line 1138
                    phat_1 = q_4;

#line 1138
                    selX_0 = xc_0;

#line 1138
                }
                else
                {

#line 1138
                    selE_0 = selE_1;

#line 1138
                    phat_1 = selPhat_1;

#line 1138
                    selX_0 = selX_1;

#line 1138
                }

#line 1138
                selPhat_0 = wsum_4;

#line 1135
            }
            else
            {

#line 1135
                selE_0 = selE_1;

#line 1135
                phat_1 = selPhat_1;

#line 1135
                selX_0 = selX_1;

#line 1135
                selPhat_0 = wsum_2;

#line 1135
            }

#line 1135
            selE_1 = selE_0;

#line 1135
            selPhat_1 = phat_1;

#line 1135
            selX_1 = selX_0;

#line 1135
            mTotal_2 = mTotal_4;

#line 1135
            wsum_2 = selPhat_0;

#line 1101
            k_3 = k_3 + 1U;

#line 1101
        }

#line 1087
    }

#line 1147
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1148
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1148
    }
    else
    {

#line 1148
        crossFrame_1 = false;

#line 1148
    }

#line 1148
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S301 = selE_1 - 1U;

#line 1155
        thread float3 wi_5;

#line 1155
        thread float3 g_3;
        thread float dist_3;

#line 1156
        thread float cosi_4;

#line 1156
        thread float plsa_4;

#line 1156
        bool _S302 = restirLight_0(_S301, recv_1, selX_1, p_9, n_8, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_43);

#line 1156
        bool _S303 = occluded_0(p_9, wi_5, dist_3 * 0.99900001287460327f, kernelContext_43);

        (&r_6)->occ_0 = _S303;
        if(!_S303)
        {

#line 1165
            if(hasHistory_1)
            {
                if(kernelContext_43->params_0[int(6)] == 0U)
                {

#line 1167
                    crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1167
                }
                else
                {

#line 1167
                    crossFrame_1 = false;

#line 1167
                }
                uint _S304 = pixel_7 % w_6;

#line 1168
                int nx_6 = int(_S304);
                uint _S305 = pixel_7 / w_6;

#line 1169
                int ny_6 = int(_S305);
                if(crossFrame_1)
                {

#line 1170
                    k_2 = 0U;

#line 1170
                }
                else
                {

#line 1170
                    k_2 = kernelContext_43->params_0[int(85)];

#line 1170
                }
                int _S306 = int(kernelContext_43->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1173
                k_3 = 0U;

#line 1173
                q_4 = mInit_0;
                for(;;)
                {

#line 1174
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1174
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1180
                        thread int dy_3;
                        bool _S307 = sampleDiskOffset_0(_S306, &nrng_2, &dx_3, &dy_3);

#line 1181
                        if(!_S307)
                        {

#line 1182
                            k_3 = k_3 + 1U;

#line 1174
                            continue;
                        }

#line 1183
                        int nx_7 = nx_6 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_7 < int(0))
                        {

#line 1185
                            hasHistory_1 = true;

#line 1185
                        }
                        else
                        {

#line 1185
                            hasHistory_1 = ny_7 < int(0);

#line 1185
                        }

#line 1185
                        if(hasHistory_1)
                        {

#line 1185
                            _S286 = true;

#line 1185
                        }
                        else
                        {

#line 1185
                            _S286 = nx_7 >= int(w_6);

#line 1185
                        }

#line 1185
                        if(_S286)
                        {

#line 1185
                            _S287 = true;

#line 1185
                        }
                        else
                        {

#line 1185
                            _S287 = ny_7 >= int(kernelContext_43->params_0[int(1)]);

#line 1185
                        }

#line 1185
                        if(_S287)
                        {

#line 1186
                            k_3 = k_3 + 1U;

#line 1174
                            continue;
                        }

#line 1174
                        ny_3 = ny_7;

#line 1174
                        nx_3 = nx_7;



                    }
                    else
                    {

#line 1178
                        ny_3 = ny_6;

#line 1178
                        nx_3 = nx_6;

#line 1178
                    }

#line 1188
                    uint ro_4 = restirBase_0(uint(ny_3) * w_6 + uint(nx_3), cur_0 ^ 1U);

#line 1188
                    float _S308 = surf_2->alpha_3;
                    if(crossFrame_1)
                    {

#line 1189
                        hasHistory_1 = k_3 == 0U;

#line 1189
                    }
                    else
                    {

#line 1189
                        hasHistory_1 = false;

#line 1189
                    }

#line 1189
                    bool _S309 = restirCompatible_0(ro_4, p_9, n_8, pHitT_3, _S308, objMat_3, hasHistory_1, kernelContext_43);

#line 1189
                    if(!_S309)
                    {

#line 1190
                        k_3 = k_3 + 1U;

#line 1174
                        continue;
                    }

#line 1191
                    float _S310 = min(*(kernelContext_43->restir_0+(ro_4 + 5U)), _S279);
                    if(_S310 <= 0.0f)
                    {

#line 1193
                        k_3 = k_3 + 1U;

#line 1174
                        continue;
                    }

#line 1194
                    if(crossFrame_1)
                    {

#line 1194
                        _S286 = k_3 == 0U;

#line 1194
                    }
                    else
                    {

#line 1194
                        _S286 = false;

#line 1194
                    }

#line 1194
                    if(_S286)
                    {

#line 1194
                        selX_0 = p_9;

#line 1194
                    }
                    else
                    {

#line 1194
                        selX_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 8U)), *(kernelContext_43->restir_0+(ro_4 + 9U)), *(kernelContext_43->restir_0+(ro_4 + 10U)));

#line 1194
                    }
                    if(crossFrame_1)
                    {

#line 1195
                        _S287 = k_3 == 0U;

#line 1195
                    }
                    else
                    {

#line 1195
                        _S287 = false;

#line 1195
                    }

#line 1195
                    float3 qn_0;

#line 1195
                    if(_S287)
                    {

#line 1195
                        qn_0 = n_8;

#line 1195
                    }
                    else
                    {

#line 1195
                        qn_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 11U)), *(kernelContext_43->restir_0+(ro_4 + 12U)), *(kernelContext_43->restir_0+(ro_4 + 13U)));

#line 1195
                    }
                    if((length(selX_0 - p_9)) < 9.9999997473787516e-05f)
                    {

#line 1196
                        q_4 = q_4 + _S310;


                        k_3 = k_3 + 1U;

#line 1174
                        continue;
                    }

#line 1201
                    thread float3 qwi_0;

#line 1201
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1202
                    thread float qcosi_0;

#line 1202
                    thread float qplsa_0;

#line 1202
                    bool _S311 = restirLight_0(_S301, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_43);

                    if(_S311)
                    {

#line 1204
                        bool _S312 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_43);

#line 1204
                        _S288 = !_S312;

#line 1204
                    }
                    else
                    {

#line 1204
                        _S288 = false;

#line 1204
                    }

#line 1203
                    if(_S288)
                    {

#line 1203
                        phat_1 = q_4 + _S310;

#line 1203
                    }
                    else
                    {

#line 1203
                        phat_1 = q_4;

#line 1203
                    }

#line 1203
                    q_4 = phat_1;

#line 1174
                    k_3 = k_3 + 1U;

#line 1174
                }

#line 1165
            }
            else
            {

#line 1165
                q_4 = mInit_0;

#line 1165
            }

#line 1210
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1211
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1211
            }
            else
            {

#line 1211
                hasHistory_1 = false;

#line 1211
            }

#line 1211
            if(hasHistory_1)
            {

#line 1211
                selPhat_1 = wOut_0;

#line 1211
            }
            else
            {

#line 1211
                selPhat_1 = 0.0f;

#line 1211
            }

#line 1211
            (&r_6)->W_0 = selPhat_1;

#line 1159
        }

#line 1153
    }

#line 1214
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_43->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_43->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_43->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_43->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S313 = kernelContext_43->restir_0+(co_2 + 4U);

#line 1219
    if((&r_6)->occ_0)
    {

#line 1219
        selPhat_1 = 0.0f;

#line 1219
    }
    else
    {

#line 1219
        selPhat_1 = (&r_6)->W_0;

#line 1219
    }

#line 1219
    *_S313 = selPhat_1;
    *(kernelContext_43->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 319
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_44)
{
    uint w_7 = kernelContext_44->params_0[int(24)];
    uint h_5 = kernelContext_44->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_44->envMarginal_0, 0U, h_5, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_44->envCond_0, j_4 * w_7 * 2U, w_7, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 327
    float3 _S314 = envTexel_0(i_7, j_4, kernelContext_44);
    *le_0 = _S314;
    float _S315 = lum_0(_S314);

#line 329
    float _S316 = pf_0(26U, kernelContext_44);

#line 329
    *pdf_0 = _S315 * _S316;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 114
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_45)
{

#line 114
    float _S317 = pf_0(45U, kernelContext_45);

#line 114
    float _S318 = pf_0(46U, kernelContext_45);

#line 114
    float _S319 = pf_0(47U, kernelContext_45);

#line 114
    float _S320 = pf_0(48U, kernelContext_45);

#line 114
    return float4(_S317, _S318, _S319, _S320);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_10, KernelContext_0 thread* kernelContext_46)
{

#line 53
    float4 _S321 = nrcBounds_0(kernelContext_46);

#line 53
    return saturate((p_10 - _S321.xyz) * float3(_S321.w) );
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
    uint _S322 = k_4 & 1U;

#line 47
    uint _S323 = (k_4 >> 1U) & 1U;

#line 47
    uint _S324 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S322, _S323, _S324);

#line 48
    float _S325;
    if(_S322 != 0U)
    {

#line 49
        _S325 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S325 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S326;

#line 49
    if(_S323 != 0U)
    {

#line 49
        _S326 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S326 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S327 = _S325 * _S326;

#line 49
    if(_S324 != 0U)
    {

#line 49
        _S325 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S325 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_8 = _S327 * _S325;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S328;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S328 = x_8;

#line 55
    }
    else
    {

#line 55
        _S328 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S328;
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
NrcAct_0 nrcForward_0(float3 p_11, float3 n_9, KernelContext_0 thread* kernelContext_47)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_6;

#line 59
    float3 _S329 = nrcUnit_0(p_11, kernelContext_47);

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
            nrcCorner_0(_S329, l_3, k_5, &slot_2, &w_9);
            float f0_2 = f0_1 + w_9 * *(kernelContext_47->restir_0+slot_2);
            float f1_1 = f1_0 + w_9 * *(kernelContext_47->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S330 = 2U * l_3;

#line 72
        (&a_6)->x_9[_S330] = f0_1;
        (&a_6)->x_9[_S330 + 1U] = f1_0;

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
        (&a_6)->x_9[16U + k_5] = n_9[k_5];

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
        float device* _S331 = kernelContext_47->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S331;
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
            float s_11 = f0_1 + *(kernelContext_47->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_6)->x_9[k_5];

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
        float device* _S332 = kernelContext_47->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S332;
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
            float s_12 = f0_1 + *(kernelContext_47->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_6)->a1_0[k_5];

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
        float device* _S333 = kernelContext_47->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S333;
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
            float s_13 = f0_1 + *(kernelContext_47->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_6)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_13;

#line 94
        }

        (&a_6)->pre3_0[o_6] = f0_1;
        (&a_6)->y_3[o_6] = nrcSoftplus_0(f0_1);

#line 91
        o_6 = o_6 + 1U;

#line 91
    }

#line 99
    return a_6;
}

float3 nrcQuery_0(float3 p_12, float3 n_10, KernelContext_0 thread* kernelContext_48)
{

#line 102
    NrcAct_0 _S334 = nrcForward_0(p_12, n_10, kernelContext_48);

#line 102
    return _S334.y_3;
}


#line 200 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_2, float u2_2)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S335 = vh_0.x;

#line 203
    float _S336 = vh_0.y;

#line 203
    float lensq_0 = _S335 * _S335 + _S336 * _S336;

#line 203
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 204
        t1_0 = float3(- _S336, _S335, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 204
    }
    else
    {

#line 204
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 204
    }

    float r_7 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_7 = r_7 * cos(phi_3);

    float s_14 = 0.5f * (1.0f + vh_0.z);
    float _S337 = 1.0f - a_7 * a_7;

#line 211
    float b_2 = (1.0f - s_14) * sqrt(_S337) + s_14 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_7)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S337 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 631
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_3;
};


#line 1349
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_8, KernelContext_0 thread* kernelContext_49)
{

#line 1349
    uint k_6;

#line 1349
    int chan_1;

#line 1349
    bool alive_0;

#line 1349
    bool _S338;

#line 1349
    float dist_4;

#line 1349
    float vv_0;

#line 1349
    float us_0;

#line 1349
    float _S339;

#line 1349
    float _S340;

#line 1349
    float3 wi_6;

#line 1349
    float3 li_0;

#line 1349
    bool _S341;

#line 1349
    bool _S342;

#line 1349
    bool chooseEnv_0;

#line 1349
    bool _S343;

#line 1349
    bool track_0;

#line 1349
    float _S344 = pf_0(20U, kernelContext_49);

#line 1349
    float _S345 = pf_0(21U, kernelContext_49);

#line 1349
    float _S346 = pf_0(22U, kernelContext_49);

    float3 _S347 = float3(_S344, _S345, _S346);
    bool _S348 = kernelContext_49->params_0[int(28)] != 0U;
    uint _S349 = kernelContext_49->params_0[int(5)];
    uint emitterCount_0 = kernelContext_49->params_0[int(23)];
    bool hasEnv_0 = kernelContext_49->params_0[int(24)] > 0U;

#line 1355
    float wDist_0;

    if(hasEnv_0)
    {

#line 1357
        if(emitterCount_0 > 0U)
        {

#line 1357
            wDist_0 = 0.5f;

#line 1357
        }
        else
        {

#line 1357
            wDist_0 = 1.0f;

#line 1357
        }

#line 1357
    }
    else
    {

#line 1357
        wDist_0 = 0.0f;

#line 1357
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1359
    uint cls_4 = st_2->cls_0;

#line 1359
    float3 dir_1 = st_2->dir_0;

#line 1359
    float3 org_1 = st_2->org_0;

#line 1359
    int chan_2 = st_2->chan_0;

#line 1359
    uint once_0 = 0U;

#line 1359
    float3 thr_1 = st_2->thr_0;

#line 1366
    for(;;)
    {

#line 1366
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1366
            chan_1 = chan_2;

#line 1366
            alive_0 = true;

#line 1366
            break;
        }

#line 1366
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1370
                alive_0 = depth_6 == 0U;

#line 1370
            }
            else
            {

#line 1370
                alive_0 = false;

#line 1370
            }

#line 1370
            if(alive_0)
            {

#line 1370
                alive_0 = kernelContext_49->params_0[int(36)] != 0U;

#line 1370
            }
            else
            {

#line 1370
                alive_0 = false;

#line 1370
            }

#line 1370
            if(alive_0)
            {

#line 1370
                restirClear_0(pixel_8, kernelContext_49);

#line 1370
            }


            if(depth_6 == 0U)
            {

#line 1373
                alive_0 = kernelContext_49->params_0[int(42)] != 0U;

#line 1373
            }
            else
            {

#line 1373
                alive_0 = false;

#line 1373
            }

#line 1373
            if(alive_0)
            {

#line 1373
                chan_1 = chan_2;

#line 1373
                alive_0 = false;


                break;
            }

#line 1376
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S347, kernelContext_49);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1385
                        alive_0 = depth_6 == 1U;

#line 1385
                    }
                    else
                    {

#line 1385
                        alive_0 = false;

#line 1385
                    }

#line 1385
                    if(alive_0)
                    {

#line 1385
                        wDist_0 = 1.0f;

#line 1385
                    }

#line 1385
                    float _S350 = envPdf_0(dir_1, kernelContext_49);

#line 1385
                    float pl_0 = wDist_0 * _S350;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1387
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1387
                    }
                    else
                    {

#line 1387
                        wDist_0 = 1.0f;

#line 1387
                    }

#line 1387
                    wB_0 = wDist_0;

#line 1383
                }
                else
                {

#line 1383
                    wB_0 = 1.0f;

#line 1383
                }

#line 1383
                float3 _S351 = envRadiance_0(dir_1, kernelContext_49);

#line 1383
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S351 * float3(wB_0) , kernelContext_49);

#line 1380
            }

#line 1380
            chan_1 = chan_2;

#line 1380
            alive_0 = false;

#line 1391
            break;
        }

#line 1391
        uint _S352 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;

#line 1394
        uint _S353 = hq_0->prim_2;
        uint tri_3 = kernelContext_49->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_49->instances_0[inst_5];
        uint _S354 = inst_5 + 4U;

#line 1397
        float3 _S355 = vertexPos_0(kernelContext_49->indices_0[tri_3] + vo_3, kernelContext_49);

#line 1397
        float3 _S356 = transformPoint_0(_S354, _S355, kernelContext_49);
        uint _S357 = tri_3 + 1U;

#line 1398
        float3 _S358 = vertexPos_0(kernelContext_49->indices_0[_S357] + vo_3, kernelContext_49);

#line 1398
        float3 _S359 = transformPoint_0(_S354, _S358, kernelContext_49);
        uint _S360 = tri_3 + 2U;

#line 1399
        float3 _S361 = vertexPos_0(kernelContext_49->indices_0[_S360] + vo_3, kernelContext_49);

#line 1399
        float3 _S362 = transformPoint_0(_S354, _S361, kernelContext_49);

        float3 _S363 = _S359 - _S356;

#line 1401
        float3 _S364 = _S362 - _S356;

#line 1401
        float3 _S365 = cross(_S363, _S364);

#line 1401
        float3 nOut_0 = normalize(_S365);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1403
        float3 ng_1;
        if(outside_1)
        {

#line 1404
            ng_1 = nOut_0;

#line 1404
        }
        else
        {

#line 1404
            ng_1 = - nOut_0;

#line 1404
        }

#line 1404
        float _S366 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S366) ;

#line 1413
        float3 e3_0 = hit_1 - _S356;
        float d11_0 = dot(_S363, _S363);
        float d12_0 = dot(_S363, _S364);
        float d22_0 = dot(_S364, _S364);
        float _S367 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S368 = dot(e3_0, _S363);

#line 1418
        float _S369 = dot(e3_0, _S364);

#line 1418
        float b1_2 = (d22_0 * _S368 - d12_0 * _S369) / _S367;
        float b2_2 = (d11_0 * _S369 - d12_0 * _S368) / _S367;

#line 1419
        uint lobeCls_0;

#line 1419
        float3 ns_2;

#line 1419
        float3 p_13;

#line 1419
        float3 n_11;

#line 1419
        float3 albedo_2;

        if(kernelContext_49->params_0[int(81)] != 0U)
        {

#line 1421
            float _S370 = opacityAt_0(_S352, _S353, float2(b1_2, b2_2), kernelContext_49);


            if(_S370 < 1.0f)
            {

#line 1424
                float _S371 = Rng_next_0(&rng_6);

#line 1424
                alive_0 = _S371 >= _S370;

#line 1424
            }
            else
            {

#line 1424
                alive_0 = false;

#line 1424
            }

#line 1424
            if(alive_0)
            {
                uint miPass_0 = kernelContext_49->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_49->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1428
                    alive_0 = volDens_0 > 0.0f;

#line 1428
                }
                else
                {

#line 1428
                    alive_0 = false;

#line 1428
                }

#line 1428
                if(alive_0)
                {

#line 1428
                    alive_0 = outside_1;

#line 1428
                }
                else
                {

#line 1428
                    alive_0 = false;

#line 1428
                }

#line 1428
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_49->materials_0[miPass_0 + 28U], kernelContext_49->materials_0[miPass_0 + 29U], kernelContext_49->materials_0[miPass_0 + 30U]);
                    float3 _S372 = float3(1.0f) ;

#line 1431
                    float3 sigmaA_0 = ((_S372 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S373 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1432
                    k_6 = 0U;

#line 1432
                    ns_2 = _S373;

#line 1432
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1435
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1435
                            alive_0 = false;

#line 1435
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_1;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_49->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1444
                            bool _S374 = ((&wq_0)->next());

#line 1444
                            if(_S374)
                            {
                            }
                            else
                            {

#line 1444
                                break;
                            }

#line 1444
                        }
                        uint _S375 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1445
                        if(_S375 != 1U)
                        {

#line 1445
                            alive_0 = false;
                            break;
                        }

#line 1447
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S376 = ((&wq_0)->get_committed_instance_id());

#line 1449
                        uint _S377 = ((&wq_0)->get_committed_primitive_id());

#line 1449
                        float2 _S378 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1449
                        float _S379 = opacityAt_0(_S376, _S377, _S378, kernelContext_49);
                        if(_S379 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1453
                            ns_2 = wOrg_0;

#line 1453
                            wDist_0 = wDist_1;

#line 1435
                            continue;
                        }

#line 1435
                        alive_0 = true;

#line 1435
                        wDist_0 = wDist_1;

#line 1456
                        break;
                    }
                    if(alive_0)
                    {

#line 1458
                        p_13 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1458
                    }
                    else
                    {

#line 1458
                        p_13 = float3(0.0f) ;

#line 1458
                    }
                    if(hasEnv_0)
                    {

#line 1459
                        float3 _S380 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_49);

#line 1459
                        n_11 = _S380;

#line 1459
                    }
                    else
                    {

#line 1459
                        n_11 = _S347;

#line 1459
                    }

                    float3 _S381 = float3(0.0f) ;

#line 1461
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1462
                        if(lobeCls_0 < _S349)
                        {
                        }
                        else
                        {

#line 1462
                            albedo_2 = _S381;

#line 1462
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_49->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 7U])))));
                            float _S382 = sWi_0.y;

#line 1468
                            if(_S382 > 0.0f)
                            {

#line 1468
                                bool _S383 = occluded_0(hit_1 + ng_1 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_49);

#line 1468
                                _S338 = !_S383;

#line 1468
                            }
                            else
                            {

#line 1468
                                _S338 = false;

#line 1468
                            }

#line 1468
                            if(_S338)
                            {

#line 1468
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S382)) , _S381, float3(0.2800000011920929f) );

#line 1468
                            }
                            else
                            {

#line 1468
                                albedo_2 = _S381;

#line 1468
                            }

#line 1473
                            break;
                        }

#line 1462
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1462
                    }

#line 1462
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S372 - p_13) * (volAbs_0 * (float3(0.045000001788139343f)  * n_11 + albedo_2 + float3(0.045000001788139343f) )), kernelContext_49);

#line 1478
                    if(!alive_0)
                    {

#line 1478
                        chan_1 = chan_2;

#line 1478
                        alive_0 = false;


                        break;
                    }

#line 1481
                    thr_1 = thr_1 * p_13;

#line 1428
                }

#line 1428
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1428
                chan_1 = chan_2;

#line 1428
                alive_0 = true;

#line 1486
                break;
            }

#line 1421
        }

#line 1421
        float3 _S384 = float3(9.9999997473787516e-05f) ;

#line 1490
        float3 _S385 = ng_1 * _S384;

#line 1490
        float3 _S386 = hit_1 + _S385;
        bool _S387 = depth_6 == 1U;

#line 1491
        if(_S387)
        {

#line 1491
            alive_0 = st_2->gi_0;

#line 1491
        }
        else
        {

#line 1491
            alive_0 = false;

#line 1491
        }

#line 1491
        if(alive_0)
        {

            uint _S388 = restirBase_0(pixel_8, kernelContext_49->params_0[int(6)] & 1U);

#line 1494
            k_6 = 0U;
            for(;;)
            {

#line 1495
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1495
                    break;
                }
                *(kernelContext_49->restir_0+(_S388 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_49->restir_0+(_S388 + 19U + k_6)) = ng_1[k_6];

#line 1495
                k_6 = k_6 + 1U;

#line 1495
            }

#line 1500
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1491
        }

#line 1505
        float _S389 = 1.0f - b1_2 - b2_2;

#line 1505
        float3 _S390 = vertexNormal_0(kernelContext_49->indices_0[tri_3] + vo_3, kernelContext_49);

#line 1505
        float3 _S391 = float3(_S389)  * _S390;

#line 1505
        float3 _S392 = vertexNormal_0(kernelContext_49->indices_0[_S357] + vo_3, kernelContext_49);

#line 1505
        float3 _S393 = _S391 + float3(b1_2)  * _S392;

#line 1505
        float3 _S394 = vertexNormal_0(kernelContext_49->indices_0[_S360] + vo_3, kernelContext_49);

#line 1505
        float3 nsObj_1 = _S393 + float3(b2_2)  * _S394;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1507
            float3 _S395 = transformNormal_0(_S354, nsObj_1, kernelContext_49);

            float3 ns_3 = normalize(_S395);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1510
                ns_2 = - ns_3;

#line 1510
            }
            else
            {

#line 1510
                ns_2 = ns_3;

#line 1510
            }

#line 1510
            float3 _S396 = vertexNormal_0(kernelContext_49->indices_0[tri_3] + vo_3, kernelContext_49);

#line 1510
            float3 _S397 = transformNormal_0(_S354, _S396, kernelContext_49);

#line 1510
            float3 _S398 = vertexNormal_0(kernelContext_49->indices_0[_S357] + vo_3, kernelContext_49);

#line 1510
            float3 _S399 = transformNormal_0(_S354, _S398, kernelContext_49);

#line 1510
            float3 _S400 = vertexNormal_0(kernelContext_49->indices_0[_S360] + vo_3, kernelContext_49);

#line 1510
            float3 _S401 = transformNormal_0(_S354, _S400, kernelContext_49);

#line 1510
            p_13 = shadingPointOffset_0(hit_1, _S356, _S359, _S362, _S397, _S399, _S401, b1_2, b2_2, ng_1) + _S385;

#line 1507
        }
        else
        {

#line 1507
            ns_2 = nOut_0;

#line 1507
            p_13 = _S386;

#line 1507
        }

#line 1518
        if(outside_1)
        {

#line 1518
            n_11 = ns_2;

#line 1518
        }
        else
        {

#line 1518
            n_11 = - ns_2;

#line 1518
        }


        uint _S402 = inst_5 + 2U;

#line 1521
        uint mi_2 = kernelContext_49->instances_0[_S402] * 32U;
        float3 albedo_3 = float3(kernelContext_49->materials_0[mi_2], kernelContext_49->materials_0[mi_2 + 1U], kernelContext_49->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_49->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_49->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_49->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_49->materials_0[mi_2 + 13U]);
        float2 _S403 = float2(1.0f) ;
        float3 _S404 = float3(1.0f) ;

#line 1529
        float3 texEmission_0;

#line 1529
        float3 n_12;

#line 1529
        float3 n_13;

#line 1529
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            float2 uv0_2 = float2(kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[tri_3] + vo_3)], kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[tri_3] + vo_3) + 1U]);


            float2 _S405 = float2(kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S357] + vo_3)], kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S357] + vo_3) + 1U]) - uv0_2;

#line 1535
            float2 _S406 = float2(kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S360] + vo_3)], kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S360] + vo_3) + 1U]) - uv0_2;

#line 1535
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S405 + float2(b2_2)  * _S406;


            float _S407 = _S405.x;

#line 1538
            float _S408 = _S406.y;

#line 1538
            float _S409 = _S407 * _S408;

#line 1538
            float _S410 = _S405.y;

#line 1538
            float _S411 = _S406.x;

#line 1538
            float uvPerWorld_0 = sqrt(abs(_S409 - _S410 * _S411) / max(length(_S365), 9.99999968265522539e-21f));
            float _S412 = st_2->pathLen_0;

#line 1539
            float _S413 = pf_0(27U, kernelContext_49);

#line 1539
            float footprint_1 = _S412 * _S413 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1540
                float3 _S414 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1540
                albedo_2 = albedo_3 * _S414;

#line 1540
            }
            else
            {

#line 1540
                albedo_2 = albedo_3;

#line 1540
            }

            if(texMR_0 > 0U)
            {

#line 1542
                float3 _S415 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1542
                texRM_0 = _S415.yz;

#line 1542
            }
            else
            {

#line 1542
                texRM_0 = _S403;

#line 1542
            }

            if(texEm_0 > 0U)
            {

#line 1544
                float3 _S416 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1544
                texEmission_0 = _S416;

#line 1544
            }
            else
            {

#line 1544
                texEmission_0 = _S404;

#line 1544
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S409 - _S411 * _S410;

#line 1549
                float3 _S417 = float3(det_1) ;
                float3 dPdu_1 = (_S363 * float3(_S408)  - _S364 * float3(_S410) ) / _S417;
                float3 dPdv_1 = (_S364 * float3(_S407)  - _S363 * float3(_S411) ) / _S417;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1553
                    _S338 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1553
                }
                else
                {

#line 1553
                    _S338 = false;

#line 1553
                }

#line 1553
                if(_S338)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1557
                        n_12 = - bt_2;

#line 1557
                    }
                    else
                    {

#line 1557
                        n_12 = bt_2;

#line 1557
                    }

#line 1557
                    float3 _S418 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_49);

                    float3 nt_1 = _S418 * float3(2.0f)  - float3(1.0f) ;
                    uint _S419 = mi_2 + 14U;

#line 1560
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_49->materials_0[_S419]))  * tg_3 + float3((nt_1.y * kernelContext_49->materials_0[_S419]))  * n_12 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1561
                        n_13 = ns_4;

#line 1561
                    }
                    else
                    {

#line 1561
                        n_13 = - ns_4;

#line 1561
                    }

#line 1561
                    n_12 = n_13;

#line 1553
                }
                else
                {

#line 1553
                    n_12 = n_11;

#line 1553
                }

#line 1546
            }
            else
            {

#line 1546
                n_12 = n_11;

#line 1546
            }

#line 1530
        }
        else
        {

#line 1530
            n_12 = n_11;

#line 1530
            texEmission_0 = _S404;

#line 1530
            texRM_0 = _S403;

#line 1530
            albedo_2 = albedo_3;

#line 1530
        }

#line 1567
        float woN_0 = dot(n_12, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1568
            n_13 = normalize(n_12 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1568
        }
        else
        {

#line 1568
            n_13 = n_12;

#line 1568
        }


        float3 _S420 = float3(kernelContext_49->materials_0[mi_2 + 3U], kernelContext_49->materials_0[mi_2 + 4U], kernelContext_49->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1573
            uint _S421 = emitMask_0(_S352, kernelContext_49);

#line 1573
            uint _S422 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_49);

#line 1573
            _S338 = (_S421 & _S422) == 0U;

#line 1573
        }
        else
        {

#line 1573
            _S338 = false;

#line 1573
        }

#line 1573
        float3 le_1;

#line 1573
        if(_S338)
        {

#line 1573
            le_1 = float3(0.0f) ;

#line 1573
        }
        else
        {

#line 1573
            le_1 = _S420;

#line 1573
        }

#line 1573
        bool _S423;

#line 1573
        bool _S424;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_49->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1579
                _S423 = eb_0 != 0U;

#line 1579
            }
            else
            {

#line 1579
                _S423 = false;

#line 1579
            }

#line 1579
            if(_S423)
            {
                uint e_2 = (eb_0 - 1U + _S353) * 16U;
                float _S425 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1583
                    _S424 = _S387;

#line 1583
                }
                else
                {

#line 1583
                    _S424 = false;

#line 1583
                }

#line 1583
                if(_S424)
                {

#line 1583
                    wB_0 = 1.0f;

#line 1583
                }
                else
                {

#line 1583
                    wB_0 = 1.0f - wDist_0;

#line 1583
                }

#line 1583
                float pl_1 = wB_0 * kernelContext_49->emitters_0[e_2 + 13U] * _S366 * _S366 / (kernelContext_49->emitters_0[e_2 + 12U] * _S425);

#line 1583
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1579
            }
            else
            {

#line 1579
                wB_0 = 1.0f;

#line 1579
            }

#line 1586
            float3 _S426 = thr_1 * le_1 * float3(wB_0) ;

#line 1586
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S426, kernelContext_49);
            if(_S387)
            {

#line 1587
                _S424 = st_2->gi_0;

#line 1587
            }
            else
            {

#line 1587
                _S424 = false;

#line 1587
            }

#line 1587
            if(_S424)
            {


                uint _S427 = restirScratch_0(pixel_8) + 18U;

#line 1591
                k_6 = 0U;
                for(;;)
                {

#line 1592
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1592
                        break;
                    }

#line 1593
                    float device* _S428 = kernelContext_49->restir_0+(_S427 + k_6);

#line 1593
                    *_S428 = *_S428 + _S426[k_6];

#line 1592
                    k_6 = k_6 + 1U;

#line 1592
                }

#line 1587
            }

#line 1575
        }

#line 1596
        float metallic_1 = kernelContext_49->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_49->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_49->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_49->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_49->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1601
            _S423 = transmission_2 > 0.0f;

#line 1601
        }
        else
        {

#line 1601
            _S423 = false;

#line 1601
        }

#line 1601
        float eta_2;

#line 1601
        float sss_0;

#line 1601
        float3 thr_2;

#line 1601
        if(_S423)
        {


            if(chan_2 < int(0))
            {
                float _S429 = Rng_next_0(&rng_6);

#line 1607
                int _S430 = min(int(_S429 * 3.0f), int(2));
                if(_S430 == int(0))
                {

#line 1608
                    wB_0 = 1.0f;

#line 1608
                }
                else
                {

#line 1608
                    wB_0 = 0.0f;

#line 1608
                }

#line 1608
                if(_S430 == int(1))
                {

#line 1608
                    eta_2 = 1.0f;

#line 1608
                }
                else
                {

#line 1608
                    eta_2 = 0.0f;

#line 1608
                }

#line 1608
                if(_S430 == int(2))
                {

#line 1608
                    sss_0 = 1.0f;

#line 1608
                }
                else
                {

#line 1608
                    sss_0 = 0.0f;

#line 1608
                }

#line 1608
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1608
                chan_1 = _S430;

#line 1608
                thr_2 = thr_3;

#line 1605
            }
            else
            {

#line 1605
                chan_1 = chan_2;

#line 1605
                thr_2 = thr_1;

#line 1605
            }

#line 1605
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1601
        }
        else
        {

#line 1601
            wB_0 = ior_2;

#line 1601
            chan_1 = chan_2;

#line 1601
            thr_2 = thr_1;

#line 1601
        }

#line 1614
        if(_S387)
        {

#line 1614
            _S424 = st_2->gi_0;

#line 1614
        }
        else
        {

#line 1614
            _S424 = false;

#line 1614
        }

#line 1614
        bool _S431;

#line 1614
        if(_S424)
        {

#line 1614
            _S431 = transmission_2 > 0.0f;

#line 1614
        }
        else
        {

#line 1614
            _S431 = false;

#line 1614
        }

#line 1614
        if(_S431)
        {

#line 1615
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1614
        }

        float _S432 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1617
            eta_2 = wB_0;

#line 1617
        }
        else
        {

#line 1617
            eta_2 = 1.0f / wB_0;

#line 1617
        }

        if(sssCompiled_0)
        {

#line 1619
            sss_0 = kernelContext_49->materials_0[mi_2 + 24U];

#line 1619
        }
        else
        {

#line 1619
            sss_0 = 0.0f;

#line 1619
        }

#line 1619
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1620
            sssRad_1 = float3(kernelContext_49->materials_0[mi_2 + 25U], kernelContext_49->materials_0[mi_2 + 26U], kernelContext_49->materials_0[mi_2 + 27U]);

#line 1620
        }
        else
        {

#line 1620
            sssRad_1 = float3(0.0f) ;

#line 1620
        }
        float _S433 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1621
        bool _S434;
        if(sssCompiled_0)
        {

#line 1622
            _S434 = outside_1;

#line 1622
        }
        else
        {

#line 1622
            _S434 = false;

#line 1622
        }

#line 1622
        bool _S435;

#line 1622
        if(_S434)
        {

#line 1622
            _S435 = sss_0 > 0.0010000000474974513f;

#line 1622
        }
        else
        {

#line 1622
            _S435 = false;

#line 1622
        }

#line 1622
        bool _S436;

#line 1622
        if(_S435)
        {

#line 1622
            _S436 = _S433 > 9.9999997473787516e-06f;

#line 1622
        }
        else
        {

#line 1622
            _S436 = false;

#line 1622
        }

#line 1622
        bool _S437;

#line 1622
        if(_S436)
        {

#line 1622
            _S437 = metallic_1 < 0.99900001287460327f;

#line 1622
        }
        else
        {

#line 1622
            _S437 = false;

#line 1622
        }

#line 1622
        bool useRwSss_0;

#line 1622
        if(_S437)
        {

#line 1622
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1622
        }
        else
        {

#line 1622
            useRwSss_0 = false;

#line 1622
        }

#line 1622
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1623
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1623
        }
        else
        {

#line 1623
            sssEff_0 = 0.0f;

#line 1623
        }

        thread float3 T_2;

#line 1625
        thread float3 B_2;
        basis_0(n_13, &T_2, &B_2);
        float _S438 = max(dot(wo_1, n_13), 9.9999997473787516e-05f);

#line 1627
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S438);
        float fSel_1 = fresnelDielectric_0(_S438, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S432;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1639
        bool _S439;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1640
            _S439 = transmission_2 > 0.0f;

#line 1640
        }
        else
        {

#line 1640
            _S439 = false;

#line 1640
        }

#line 1640
        bool _S440;

#line 1640
        if(_S439)
        {

#line 1640
            _S440 = rough_1 > 0.0f;

#line 1640
        }
        else
        {

#line 1640
            _S440 = false;

#line 1640
        }

#line 1640
        if(_S440)
        {

#line 1640
            float _S441 = dielectricAlbedo_0(_S438, rough_1, wB_0, outside_1, kernelContext_49);
            (&surf_3)->tComp_0 = 1.0f / max(_S441, 0.10000000149011612f);

#line 1640
        }

#line 1640
        float _S442;


        if(outside_1)
        {

#line 1643
            _S442 = kernelContext_49->materials_0[mi_2 + 15U];

#line 1643
        }
        else
        {

#line 1643
            _S442 = 0.0f;

#line 1643
        }

#line 1643
        (&surf_3)->coat_0 = _S442;
        uint _S443 = mi_2 + 16U;

#line 1644
        (&surf_3)->coatAlpha_0 = max(kernelContext_49->materials_0[_S443] * kernelContext_49->materials_0[_S443], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S438, 1.5f);
        (&surf_3)->coatP_0 = _S442 * coatF_0;

#line 1646
        float3 _S444;
        if(outside_1)
        {

#line 1647
            _S444 = float3(kernelContext_49->materials_0[mi_2 + 18U], kernelContext_49->materials_0[mi_2 + 19U], kernelContext_49->materials_0[mi_2 + 20U]);

#line 1647
        }
        else
        {

#line 1647
            _S444 = float3(0.0f) ;

#line 1647
        }

#line 1647
        (&surf_3)->sheenColor_0 = _S444;
        float _S445 = max(_S444.x, max(_S444.y, _S444.z));
        float _S446 = max(kernelContext_49->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S446 * _S446;

#line 1650
        float _S447;
        if(_S445 > 0.0f)
        {

#line 1651
            float _S448 = sheenAlbedo_0(_S438, _S446, kernelContext_49);

#line 1651
            _S447 = _S445 * _S448;

#line 1651
        }
        else
        {

#line 1651
            _S447 = 0.0f;

#line 1651
        }

#line 1651
        (&surf_3)->sheenP_0 = _S447;

#line 1651
        bool _S449;

#line 1658
        if(sssCompiled_0)
        {

#line 1658
            _S449 = sssEff_0 > 0.0f;

#line 1658
        }
        else
        {

#line 1658
            _S449 = false;

#line 1658
        }

#line 1658
        float metallic_2;

#line 1658
        float transmission_3;

#line 1658
        float diffSurfaceShare_0;

#line 1658
        float neeSurfaceScale_0;

#line 1658
        float fSel_2;

#line 1658
        float pSssBranch_0;

#line 1658
        float3 p_14;

#line 1658
        float3 n_14;

#line 1658
        float3 woL_7;

#line 1658
        float3 ng_2;

#line 1658
        float3 hit_2;

#line 1658
        float3 thr_4;

#line 1658
        float3 albedo_4;

#line 1658
        if(_S449)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S450 = Rng_next_0(&rng_6);

#line 1662
            if(_S450 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1664
                thread float3 ngExit_1;

#line 1664
                thread float3 nExit_1;

#line 1664
                thread float3 rwThr_1;

#line 1664
                bool _S451 = randomWalkSss_0(_S352, hit_1, ng_1, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_49);
                if(!_S451)
                {

#line 1665
                    alive_0 = false;

#line 1665
                    thr_1 = thr_2;
                    break;
                }


                float3 _S452 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S453 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1678
                (&surf_3)->albedo_1 = _S404;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = float3(0.0f) ;

#line 1685
                metallic_2 = 0.0f;

#line 1685
                transmission_3 = 0.0f;

#line 1685
                p_14 = _S452;

#line 1685
                n_14 = nExit_1;

#line 1685
                woL_7 = _S453;

#line 1685
                diffSurfaceShare_0 = 1.0f;

#line 1685
                neeSurfaceScale_0 = 1.0f;

#line 1685
                fSel_2 = 0.0f;

#line 1685
                pSssBranch_0 = 0.0f;

#line 1685
                ng_2 = ngExit_1;

#line 1685
                hit_2 = pExit_1;

#line 1685
                thr_4 = thr_5;

#line 1685
                albedo_4 = _S404;

#line 1662
            }
            else
            {

#line 1690
                float _S454 = 1.0f - sssEff_0;
                float _S455 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1691
                metallic_2 = metallic_1;

#line 1691
                transmission_3 = transmission_2;

#line 1691
                p_14 = p_13;

#line 1691
                n_14 = n_13;

#line 1691
                woL_7 = woL_6;

#line 1691
                diffSurfaceShare_0 = _S454;

#line 1691
                neeSurfaceScale_0 = _S455;

#line 1691
                fSel_2 = fSel_1;

#line 1691
                pSssBranch_0 = pSssBranch_1;

#line 1691
                ng_2 = ng_1;

#line 1691
                hit_2 = hit_1;

#line 1691
                thr_4 = thr_2;

#line 1691
                albedo_4 = albedo_2;

#line 1662
            }

#line 1658
        }
        else
        {

#line 1658
            metallic_2 = metallic_1;

#line 1658
            transmission_3 = transmission_2;

#line 1658
            p_14 = p_13;

#line 1658
            n_14 = n_13;

#line 1658
            woL_7 = woL_6;

#line 1658
            diffSurfaceShare_0 = 1.0f;

#line 1658
            neeSurfaceScale_0 = 1.0f;

#line 1658
            fSel_2 = fSel_1;

#line 1658
            pSssBranch_0 = 0.0f;

#line 1658
            ng_2 = ng_1;

#line 1658
            hit_2 = hit_1;

#line 1658
            thr_4 = thr_2;

#line 1658
            albedo_4 = albedo_2;

#line 1658
        }

#line 1658
        bool _S456;

#line 1697
        if(nrcCompiled_0)
        {

#line 1697
            _S456 = kernelContext_49->params_0[int(44)] != 0U;

#line 1697
        }
        else
        {

#line 1697
            _S456 = false;

#line 1697
        }

#line 1697
        bool _S457;

#line 1697
        if(_S456)
        {

#line 1697
            _S457 = _S387;

#line 1697
        }
        else
        {

#line 1697
            _S457 = false;

#line 1697
        }

#line 1697
        bool _S458;

#line 1697
        if(_S457)
        {

#line 1697
            _S458 = cls_4 == 0U;

#line 1697
        }
        else
        {

#line 1697
            _S458 = false;

#line 1697
        }

#line 1697
        bool _S459;

#line 1697
        if(_S458)
        {

#line 1697
            _S459 = !st_2->gi_0;

#line 1697
        }
        else
        {

#line 1697
            _S459 = false;

#line 1697
        }

#line 1697
        bool _S460;

#line 1697
        if(_S459)
        {

#line 1697
            bool _S461 = nrcFallback_0(pixel_8, kernelContext_49);

#line 1697
            _S460 = !_S461;

#line 1697
        }
        else
        {

#line 1697
            _S460 = false;

#line 1697
        }

#line 1697
        bool _S462;
        if(_S460)
        {

#line 1698
            _S462 = metallic_2 == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S462 = false;

#line 1698
        }

#line 1698
        bool _S463;

#line 1698
        if(_S462)
        {

#line 1698
            _S463 = transmission_3 == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S463 = false;

#line 1698
        }

#line 1698
        bool _S464;

#line 1698
        if(_S463)
        {

#line 1698
            _S464 = ((&surf_3)->coat_0) == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S464 = false;

#line 1698
        }

#line 1698
        bool _S465;

#line 1698
        if(_S464)
        {

#line 1698
            _S465 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S465 = false;

#line 1698
        }

#line 1698
        bool nrcCut_0;

#line 1698
        if(_S465)
        {

#line 1698
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 1698
        }
        else
        {

#line 1698
            nrcCut_0 = false;

#line 1698
        }

#line 1698
        k_6 = 0U;



        for(;;)
        {

#line 1702
            if(k_6 < _S349)
            {
            }
            else
            {

#line 1702
                break;
            }
            uint o_7 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_49->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_49->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_49->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1709
                if(_S348)
                {

#line 1709
                    _S341 = depth_6 == 0U;

#line 1709
                }
                else
                {

#line 1709
                    _S341 = false;

#line 1709
                }

#line 1709
                _S341 = !_S341;

#line 1709
            }
            else
            {

#line 1709
                _S341 = false;

#line 1709
            }

#line 1709
            if(_S341)
            {

#line 1710
                k_6 = k_6 + 1U;

#line 1702
                continue;
            }

#line 1712
            uint _S466 = kernelContext_49->lights_0[o_7 + 14U];

#line 1712
            uint _S467 = recvMask_0(_S352, kernelContext_49);

#line 1712
            if((_S466 & _S467) == 0U)
            {

#line 1713
                k_6 = k_6 + 1U;

#line 1702
                continue;
            }

#line 1717
            if(kernelContext_49->lights_0[o_7] == 1U)
            {

#line 1717
                _S342 = true;

#line 1717
            }
            else
            {

#line 1717
                _S342 = virt_0;

#line 1717
            }

#line 1717
            if(_S342)
            {

#line 1717
                wi_6 = - normalize(vec_0);

#line 1717
                dist_4 = 1.00000001504746622e+30f;

#line 1717
                li_0 = col_0;

#line 1717
            }
            else
            {

#line 1725
                float3 toL_1 = vec_0 - p_14;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S468 = o_7 + 15U;

#line 1730
                if(kernelContext_49->lights_0[_S468] != 0U)
                {

#line 1730
                    float _S469 = iesFactor_0(kernelContext_49->lights_0[_S468] - 1U, - wi_7, kernelContext_49);

#line 1730
                    wi_6 = li_1 * float3(_S469) ;

#line 1730
                }
                else
                {

#line 1730
                    wi_6 = li_1;

#line 1730
                }

                if(kernelContext_49->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_49->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_49->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_49->lights_0[o_7 + 12U]))));

#line 1735
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1732
                }
                else
                {

#line 1732
                    li_0 = wi_6;

#line 1732
                }

#line 1732
                wi_6 = wi_7;

#line 1732
                dist_4 = dist_5;

#line 1717
            }

#line 1739
            float c_12 = dot(n_14, wi_6);
            if(c_12 > 0.0f)
            {

#line 1740
                bool _S470 = occluded_0(p_14, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_49);


                if(_S348)
                {

#line 1743
                    track_0 = depth_6 == 0U;

#line 1743
                }
                else
                {

#line 1743
                    track_0 = false;

#line 1743
                }
                bool _S471 = !_S470;

#line 1744
                if(_S471)
                {

#line 1744
                    chooseEnv_0 = true;

#line 1744
                }
                else
                {

#line 1744
                    chooseEnv_0 = track_0;

#line 1744
                }

#line 1744
                if(chooseEnv_0)
                {
                    float3 _S472 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1746
                    thread Surface_0 _S473 = surf_3;

#line 1746
                    Lobes_0 _S474 = evalLobes_0(&_S473, woL_7, _S472, kernelContext_49);

#line 1746
                    thread Lobes_0 l_4 = _S474;
                    float3 _S475 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1747
                    (&l_4)->diffuse_0 = _S475;
                    float3 cd_1 = thr_4 * _S475 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S471)
                    {

#line 1750
                        _S343 = !virt_0;

#line 1750
                    }
                    else
                    {

#line 1750
                        _S343 = false;

#line 1750
                    }

#line 1750
                    if(_S343)
                    {

#line 1750
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_1, cd_1, cs_1, kernelContext_49);

#line 1750
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1754
                            vv_0 = 0.0f;

#line 1754
                        }
                        else
                        {

#line 1754
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1754
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S470)
                        {

#line 1756
                            us_0 = 0.0f;

#line 1756
                        }
                        else
                        {

#line 1756
                            us_0 = vv_0;

#line 1756
                        }

#line 1756
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S476 = kernelContext_49->lights_0[o_7 + 13U];

#line 1757
                        float3 _S477 = float3(c_12) ;

#line 1757
                        float3 _S478 = cd_1 / _S477;

#line 1757
                        float3 _S479 = cs_1 / _S477;

#line 1757
                        if(_S470)
                        {

#line 1757
                            _S339 = 0.0f;

#line 1757
                        }
                        else
                        {

#line 1757
                            _S339 = 1.0f;

#line 1757
                        }

#line 1757
                        if(_S470)
                        {

#line 1757
                            _S340 = 0.0f;

#line 1757
                        }
                        else
                        {

#line 1757
                            _S340 = c_12;

#line 1757
                        }

#line 1757
                        addSlot_0(pixel_8, _S476, _S478, _S479, wi_6, _S339, _S340, kernelContext_49);

#line 1752
                    }

#line 1744
                }

#line 1740
            }

#line 1702
            k_6 = k_6 + 1U;

#line 1702
        }

#line 1766
        uint _S480 = _S352 + 1U;

#line 1766
        uint objMat_4 = packObjMat_0(_S480, kernelContext_49->instances_0[_S402] + 1U);

#line 1766
        float _S481 = pf_0(11U, kernelContext_49);

#line 1766
        float _S482 = pf_0(15U, kernelContext_49);

#line 1766
        float _S483 = pf_0(19U, kernelContext_49);
        float3 camOrg_0 = float3(_S481, _S482, _S483);

#line 1767
        float _S484 = pf_0(10U, kernelContext_49);

#line 1767
        float _S485 = pf_0(14U, kernelContext_49);

#line 1767
        float _S486 = pf_0(18U, kernelContext_49);

        float _S487 = max(dot(p_14 - camOrg_0, - float3(_S484, _S485, _S486)), 0.0f);
        if(restirCompiled_0)
        {

#line 1770
            _S341 = depth_6 == 0U;

#line 1770
        }
        else
        {

#line 1770
            _S341 = false;

#line 1770
        }

#line 1770
        if(_S341)
        {

#line 1770
            _S342 = kernelContext_49->params_0[int(36)] != 0U;

#line 1770
        }
        else
        {

#line 1770
            _S342 = false;

#line 1770
        }

#line 1770
        bool _S488;

#line 1770
        bool suits_0;

#line 1770
        bool ok_0;

#line 1770
        bool reDI_0;

#line 1770
        bool reGI_0;

#line 1770
        if(_S342)
        {

#line 1770
            float _S489 = pf_0(3U, kernelContext_49);

            if(_S489 == 0.0f)
            {

#line 1772
                chooseEnv_0 = transmission_3 == 0.0f;

#line 1772
            }
            else
            {

#line 1772
                chooseEnv_0 = false;

#line 1772
            }

#line 1772
            if(chooseEnv_0)
            {

#line 1772
                _S343 = sssEff_0 <= 0.0099999997764825821f;

#line 1772
            }
            else
            {

#line 1772
                _S343 = false;

#line 1772
            }

#line 1772
            if(_S343)
            {

#line 1772
                _S488 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1772
            }
            else
            {

#line 1772
                _S488 = false;

#line 1772
            }
            if(_S488)
            {

#line 1773
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1773
                    suits_0 = true;

#line 1773
                }
                else
                {

#line 1773
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1773
                }

#line 1773
            }
            else
            {

#line 1773
                suits_0 = false;

#line 1773
            }
            if(suits_0)
            {

#line 1774
                ok_0 = (kernelContext_49->params_0[int(36)] & 1U) != 0U;

#line 1774
            }
            else
            {

#line 1774
                ok_0 = false;

#line 1774
            }

#line 1774
            if(ok_0)
            {

#line 1774
                reDI_0 = emitterCount_0 > 0U;

#line 1774
            }
            else
            {

#line 1774
                reDI_0 = false;

#line 1774
            }

            if(suits_0)
            {

#line 1776
                track_0 = (kernelContext_49->params_0[int(36)] & 2U) != 0U;

#line 1776
            }
            else
            {

#line 1776
                track_0 = false;

#line 1776
            }

#line 1776
            if(track_0)
            {

#line 1776
                reGI_0 = !_S348;

#line 1776
            }
            else
            {

#line 1776
                reGI_0 = false;

#line 1776
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = reGI_0;
            if(suits_0)
            {

#line 1779
                restirGbuffer_0(pixel_8, p_14, n_14, _S487, (&surf_3)->alpha_3, objMat_4, kernelContext_49);


                if(reGI_0)
                {

#line 1782
                    thread Surface_0 _S490 = surf_3;

#line 1782
                    restirGIPrepare_0(pixel_8, objMat_4, p_14, n_14, _S487, &_S490, T_2, B_2, woL_7, &rng_6, kernelContext_49);

#line 1782
                }

#line 1779
            }
            else
            {

#line 1779
                restirClear_0(pixel_8, kernelContext_49);

#line 1779
            }

#line 1770
        }
        else
        {

#line 1770
            reDI_0 = false;

#line 1770
        }

#line 1788
        if(reDI_0)
        {

#line 1788
            uint _S491 = recvMask_0(_S352, kernelContext_49);

#line 1788
            thread Surface_0 _S492 = surf_3;

#line 1788
            RestirPick_0 _S493 = restirDI_0(pixel_8, _S491, objMat_4, p_14, n_14, _S487, &_S492, T_2, B_2, woL_7, &rng_6, kernelContext_49);


            if(_S493.valid_0)
            {


                uint _S494 = _S493.e_1 - 1U;

#line 1795
                uint _S495 = recvMask_0(_S352, kernelContext_49);

#line 1793
                thread float3 wi_8;

#line 1793
                thread float3 g_4;
                thread float dist_6;

#line 1794
                thread float cosi_5;

#line 1794
                thread float plsa_5;

#line 1794
                bool _S496 = restirLight_0(_S494, _S495, _S493.x_6, p_14, n_14, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_49);


                bool _S497 = !_S493.occ_0;

#line 1797
                if(_S497)
                {

#line 1797
                    chooseEnv_0 = true;

#line 1797
                }
                else
                {

#line 1797
                    chooseEnv_0 = _S348;

#line 1797
                }

#line 1797
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1799
                    thread Surface_0 _S498 = surf_3;

#line 1799
                    float _S499 = restirMis_0(&_S498, woL_7, wiL_6, plsa_5);

#line 1799
                    thread Surface_0 _S500 = surf_3;

#line 1799
                    Lobes_0 _S501 = evalLobes_0(&_S500, woL_7, wiL_6, kernelContext_49);

#line 1799
                    float3 _S502 = float3((_S499 * _S493.W_0)) ;


                    float3 cd_2 = thr_4 * _S501.diffuse_0 * g_4 * _S502;
                    float3 cs_2 = thr_4 * _S501.specular_1 * g_4 * _S502;
                    if(_S497)
                    {

#line 1804
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_49);

#line 1804
                    }

                    if(_S348)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S493.occ_0)
                        {

#line 1810
                            dist_4 = 0.0f;

#line 1810
                        }
                        else
                        {

#line 1810
                            dist_4 = vv_1;

#line 1810
                        }

#line 1810
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S503 = cd_2 / float3(cosi_5) ;

#line 1811
                        float3 _S504 = cs_2 / float3(cosi_5) ;

#line 1811
                        float3 _S505 = wi_8;

#line 1811
                        if(_S493.occ_0)
                        {

#line 1811
                            vv_0 = 0.0f;

#line 1811
                        }
                        else
                        {

#line 1811
                            vv_0 = 1.0f;

#line 1811
                        }

#line 1811
                        if(_S493.occ_0)
                        {

#line 1811
                            us_0 = 0.0f;

#line 1811
                        }
                        else
                        {

#line 1811
                            us_0 = cosi_5;

#line 1811
                        }

#line 1811
                        addSlot_0(pixel_8, 3U, _S503, _S504, _S505, vv_0, us_0, kernelContext_49);

#line 1806
                    }

#line 1797
                }

#line 1791
            }

#line 1788
        }

#line 1818
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 1819
            if(hasEnv_0)
            {

#line 1819
                dist_4 = 1.0f;

#line 1819
            }
            else
            {

#line 1819
                dist_4 = 0.0f;

#line 1819
            }

#line 1819
        }
        else
        {

#line 1819
            dist_4 = wDist_0;

#line 1819
        }
        if(hasEnv_0)
        {

#line 1820
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1820
        }
        else
        {

#line 1820
            chooseEnv_0 = false;

#line 1820
        }
        if(emitterCount_0 > 0U)
        {

#line 1821
            _S343 = !chooseEnv_0;

#line 1821
        }
        else
        {

#line 1821
            _S343 = false;

#line 1821
        }

#line 1821
        if(_S343)
        {

#line 1821
            _S488 = !reDI_0;

#line 1821
        }
        else
        {

#line 1821
            _S488 = false;

#line 1821
        }

#line 1821
        if(_S488)
        {
            float ue_1 = Rng_next_0(&rng_6);
            float ua_1 = Rng_next_0(&rng_6);
            float ub_1 = Rng_next_0(&rng_6);

            uint e_3 = sampleAlias_0(kernelContext_49->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_8 = float3(kernelContext_49->emitters_0[e_3], kernelContext_49->emitters_0[e_3 + 1U], kernelContext_49->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_49->emitters_0[e_3 + 3U], kernelContext_49->emitters_0[e_3 + 4U], kernelContext_49->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_49->emitters_0[e_3 + 6U], kernelContext_49->emitters_0[e_3 + 7U], kernelContext_49->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_8 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_14;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_8, c_13 - a_8)), wi_9));
            float cosi_6 = dot(n_14, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1839
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1839
            }
            else
            {

#line 1839
                suits_0 = false;

#line 1839
            }

#line 1839
            if(suits_0)
            {

#line 1839
                uint _S506 = (as_type<uint>((kernelContext_49->emitters_0[e_3 + 14U])));

#line 1839
                uint _S507 = recvMask_0(_S352, kernelContext_49);

#line 1839
                ok_0 = (_S506 & _S507) != 0U;

#line 1839
            }
            else
            {

#line 1839
                ok_0 = false;

#line 1839
            }

#line 1839
            if(ok_0)
            {

#line 1839
                bool _S508 = occluded_0(p_14, wi_9, dist_7 * 0.99900001287460327f, kernelContext_49);


                if(_S348)
                {

#line 1842
                    track_0 = depth_6 == 0U;

#line 1842
                }
                else
                {

#line 1842
                    track_0 = false;

#line 1842
                }
                bool _S509 = !_S508;

#line 1843
                if(_S509)
                {

#line 1843
                    reGI_0 = true;

#line 1843
                }
                else
                {

#line 1843
                    reGI_0 = track_0;

#line 1843
                }

#line 1843
                if(reGI_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_49->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_49->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1846
                    thread Surface_0 _S510 = surf_3;

#line 1846
                    float _S511 = reflectivePdf_0(&_S510, woL_7, wiL_7);

                    if(nrcCut_0)
                    {

#line 1848
                        vv_0 = 1.0f;

#line 1848
                    }
                    else
                    {

#line 1848
                        float _S512 = pl_2 * pl_2;

#line 1848
                        vv_0 = _S512 / (_S512 + _S511 * _S511);

#line 1848
                    }
                    float3 le_2 = float3(kernelContext_49->emitters_0[e_3 + 9U], kernelContext_49->emitters_0[e_3 + 10U], kernelContext_49->emitters_0[e_3 + 11U]);

#line 1849
                    thread Surface_0 _S513 = surf_3;

#line 1849
                    Lobes_0 _S514 = evalLobes_0(&_S513, woL_7, wiL_7, kernelContext_49);
                    thread Lobes_0 l_5 = _S514;
                    float3 _S515 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1851
                    (&l_5)->diffuse_0 = _S515;

#line 1851
                    float3 _S516 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S515 * le_2 / _S516 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_4 * (&l_5)->specular_1 * le_2 / _S516 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S509)
                    {

#line 1854
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_3, cd_3, cs_3, kernelContext_49);

#line 1854
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S508)
                        {

#line 1860
                            us_0 = 0.0f;

#line 1860
                        }
                        else
                        {

#line 1860
                            us_0 = vv_2;

#line 1860
                        }

#line 1860
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 1860
                        float3 _S517 = float3(cosi_6) ;
                        float3 _S518 = cd_3 / _S517;

#line 1861
                        float3 _S519 = cs_3 / _S517;

#line 1861
                        if(_S508)
                        {

#line 1861
                            _S339 = 0.0f;

#line 1861
                        }
                        else
                        {

#line 1861
                            _S339 = 1.0f;

#line 1861
                        }

#line 1861
                        if(_S508)
                        {

#line 1861
                            _S340 = 0.0f;

#line 1861
                        }
                        else
                        {

#line 1861
                            _S340 = cosi_6;

#line 1861
                        }

#line 1861
                        addSlot_0(pixel_8, 3U, _S518, _S519, wi_9, _S339, _S340, kernelContext_49);

#line 1856
                    }

#line 1843
                }

#line 1839
            }

#line 1821
        }

#line 1867
        if(chooseEnv_0)
        {
            float e1_1 = Rng_next_0(&rng_6);
            float e2_1 = Rng_next_0(&rng_6);
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1874
            float3 _S520 = envSample_0(e1_1, e2_1, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_49);

            float cosi_7 = dot(n_14, _S520);
            if(pdfE_0 > 0.0f)
            {

#line 1877
                suits_0 = cosi_7 > 0.0f;

#line 1877
            }
            else
            {

#line 1877
                suits_0 = false;

#line 1877
            }

#line 1877
            if(suits_0)
            {

#line 1877
                bool _S521 = occluded_0(p_14, _S520, 1.00000001504746622e+30f, kernelContext_49);


                if(_S348)
                {

#line 1880
                    track_0 = depth_6 == 0U;

#line 1880
                }
                else
                {

#line 1880
                    track_0 = false;

#line 1880
                }
                bool _S522 = !_S521;

#line 1881
                if(_S522)
                {

#line 1881
                    ok_0 = true;

#line 1881
                }
                else
                {

#line 1881
                    ok_0 = track_0;

#line 1881
                }

#line 1881
                if(ok_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S520, T_2), dot(_S520, B_2), cosi_7);

#line 1884
                    thread Surface_0 _S523 = surf_3;

#line 1884
                    float _S524 = reflectivePdf_0(&_S523, woL_7, wiL_8);

                    if(nrcCut_0)
                    {

#line 1886
                        vv_0 = 1.0f;

#line 1886
                    }
                    else
                    {

#line 1886
                        float _S525 = pl_3 * pl_3;

#line 1886
                        vv_0 = _S525 / (_S525 + _S524 * _S524);

#line 1886
                    }

#line 1886
                    thread Surface_0 _S526 = surf_3;

#line 1886
                    Lobes_0 _S527 = evalLobes_0(&_S526, woL_7, wiL_8, kernelContext_49);
                    thread Lobes_0 l_6 = _S527;
                    float3 _S528 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1888
                    (&l_6)->diffuse_0 = _S528;

#line 1888
                    float3 _S529 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S528 * leE_0 / _S529 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_6)->specular_1 * leE_0 / _S529 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S522)
                    {

#line 1891
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_4, cd_4, cs_4, kernelContext_49);

#line 1891
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S521)
                        {

#line 1897
                            us_0 = 0.0f;

#line 1897
                        }
                        else
                        {

#line 1897
                            us_0 = vv_3;

#line 1897
                        }

#line 1897
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_49->params_0[int(41)] == 0U)
                        {

#line 1898
                            float3 _S530 = float3(cosi_7) ;
                            float3 _S531 = cd_4 / _S530;

#line 1899
                            float3 _S532 = cs_4 / _S530;

#line 1899
                            if(_S521)
                            {

#line 1899
                                _S339 = 0.0f;

#line 1899
                            }
                            else
                            {

#line 1899
                                _S339 = 1.0f;

#line 1899
                            }

#line 1899
                            if(_S521)
                            {

#line 1899
                                _S340 = 0.0f;

#line 1899
                            }
                            else
                            {

#line 1899
                                _S340 = cosi_7;

#line 1899
                            }

#line 1899
                            addSlot_0(pixel_8, 3U, _S531, _S532, _S520, _S339, _S340, kernelContext_49);

#line 1898
                        }

#line 1893
                    }

#line 1881
                }

#line 1877
            }

#line 1867
        }

#line 1905
        if(nrcCut_0)
        {

            float3 _S533 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 1908
            float3 _S534 = nrcQuery_0(p_14, n_14, kernelContext_49);

#line 1908
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S533 * _S534, kernelContext_49);

#line 1908
            alive_0 = false;

#line 1908
            thr_1 = thr_4;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_6);
        float u1_3 = Rng_next_0(&rng_6);
        float u2_3 = Rng_next_0(&rng_6);
        float u3_1 = Rng_next_0(&rng_6);

#line 1924
        if(sssCompiled_0)
        {

#line 1924
            suits_0 = pSssBranch_0 > 0.0f;

#line 1924
        }
        else
        {

#line 1924
            suits_0 = false;

#line 1924
        }

#line 1924
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S535 = pBase_0 * (1.0f - metallic_2);

#line 1932
            float pTrans_0 = _S535 * transmission_3;
            float pSpec_0 = _S535 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_6 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_0 = dot(woL_7, h_6);
                float3 wiL_9 = float3((2.0f * woh_0))  * h_6 - woL_7;
                float _S536 = wiL_9.z;
                float3 _S537 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S536, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1941
                ok_0 = _S536 > 0.0f;

#line 1941
                lobeCls_0 = 1U;

#line 1941
                track_0 = false;

#line 1941
                wi_6 = wiL_9;

#line 1941
                li_0 = _S537;

#line 1935
            }
            else
            {

#line 1943
                float _S538 = pCoat_0 + pSheen_0;

#line 1943
                if(uLobe_0 < _S538)
                {
                    float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                    float _S539 = wiL_10.z;

#line 1947
                    float3 _S540 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S539, normalize(woL_7 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S539 * (&surf_3)->sheenP_0)) ;

#line 1947
                    ok_0 = true;

#line 1947
                    lobeCls_0 = 1U;

#line 1947
                    track_0 = false;

#line 1947
                    wi_6 = wiL_10;

#line 1947
                    li_0 = _S540;

#line 1943
                }
                else
                {



                    float _S541 = _S538 + pMetal_0;

#line 1949
                    if(uLobe_0 < _S541)
                    {
                        float3 h_7 = sampleVndf_0(woL_7, _S432, u1_3, u2_3);
                        float woh_1 = dot(woL_7, h_7);
                        float3 wiL_11 = float3((2.0f * woh_1))  * h_7 - woL_7;
                        float _S542 = wiL_11.z;

#line 1954
                        bool _S543 = _S542 > 0.0f;
                        float3 _S544 = schlick_0(albedo_4, woh_1);

#line 1955
                        float _S545 = woL_7.z;

#line 1955
                        thread Surface_0 _S546 = surf_3;

#line 1955
                        float3 _S547 = multiscatterFactor_0(&_S546, _S545, kernelContext_49);

#line 1955
                        float3 _S548 = _S544 * _S547 * float3(G1_0(max(_S542, 0.0f), _S432)) ;

#line 1955
                        ok_0 = _S543;

#line 1955
                        lobeCls_0 = 1U;

#line 1955
                        track_0 = false;

#line 1955
                        wi_6 = wiL_11;

#line 1955
                        li_0 = _S548;

#line 1949
                    }
                    else
                    {

#line 1957
                        float _S549 = _S541 + pTrans_0;

#line 1957
                        if(uLobe_0 < _S549)
                        {
                            float3 h_8 = sampleVndf_0(woL_7, _S432, u1_3, u2_3);
                            float woh_2 = dot(woL_7, h_8);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_12 = float3((2.0f * woh_2))  * h_8 - woL_7;
                                float _S550 = wiL_12.z;
                                float3 _S551 = float3((G1_0(max(_S550, 0.0f), _S432) * (&surf_3)->tComp_0)) ;

#line 1965
                                ok_0 = _S550 > 0.0f;

#line 1965
                                lobeCls_0 = 1U;

#line 1965
                                track_0 = false;

#line 1965
                                wi_6 = wiL_12;

#line 1965
                                li_0 = _S551;

#line 1961
                            }
                            else
                            {

#line 1969
                                float r_8 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 1970
                                float3 _S552 = float3(r_8) ;
                                float3 wiL_13 = - woL_7 * _S552 + float3((r_8 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_8;
                                float _S553 = wiL_13.z;

#line 1972
                                if(_S553 < 0.0f)
                                {

#line 1972
                                    ok_0 = k_7 > 0.0f;

#line 1972
                                }
                                else
                                {

#line 1972
                                    ok_0 = false;

#line 1972
                                }


                                float3 _S554 = albedo_4 * float3(G1_0(max(- _S553, 0.0f), _S432))  * _S552 * _S552 * float3((&surf_3)->tComp_0) ;

#line 1975
                                lobeCls_0 = 2U;

#line 1975
                                track_0 = true;

#line 1975
                                wi_6 = wiL_13;

#line 1975
                                li_0 = _S554;

#line 1961
                            }

#line 1957
                        }
                        else
                        {

#line 1978
                            if(uLobe_0 < (_S549 + pSpec_0))
                            {
                                float3 h_9 = sampleVndf_0(woL_7, _S432, u1_3, u2_3);
                                float woh_3 = dot(woL_7, h_9);
                                float3 wiL_14 = float3((2.0f * woh_3))  * h_9 - woL_7;
                                float _S555 = wiL_14.z;
                                float3 _S556 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S555, 0.0f), _S432))) ;

#line 1984
                                ok_0 = _S555 > 0.0f;

#line 1984
                                lobeCls_0 = 1U;

#line 1984
                                wi_6 = wiL_14;

#line 1984
                                li_0 = _S556;

#line 1978
                            }
                            else
                            {

#line 1988
                                float3 _S557 = cosineLocal_0(u1_3, u2_3);

#line 1988
                                ok_0 = true;

#line 1988
                                lobeCls_0 = 0U;

#line 1988
                                wi_6 = _S557;

#line 1988
                                li_0 = albedo_4;

#line 1978
                            }

#line 1978
                            track_0 = false;

#line 1957
                        }

#line 1949
                    }

#line 1943
                }

#line 1935
            }

#line 1924
        }
        else
        {

#line 1995
            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 1995
                float _S558 = Rng_next_0(&rng_6);

#line 1995
                vv_0 = _S558;

#line 1995
            }
            else
            {

#line 1995
                vv_0 = 1.0f;

#line 1995
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 1996
                float _S559 = Rng_next_0(&rng_6);

#line 1996
                us_0 = _S559;

#line 1996
            }
            else
            {

#line 1996
                us_0 = 1.0f;

#line 1996
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_10 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_4 = dot(woL_7, h_10);
                float3 wiL_15 = float3((2.0f * woh_4))  * h_10 - woL_7;
                float _S560 = wiL_15.z;
                float3 _S561 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S560, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2003
                ok_0 = _S560 > 0.0f;

#line 2003
                lobeCls_0 = 1U;

#line 2003
                track_0 = false;

#line 2003
                wi_6 = wiL_15;

#line 2003
                li_0 = _S561;

#line 1997
            }
            else
            {

#line 2005
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_16 = cosineLocal_0(u1_3, u2_3);

                    float _S562 = wiL_16.z;

#line 2010
                    float3 _S563 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S562, normalize(woL_7 + wiL_16).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S562 * (&surf_3)->sheenP_0)) ;

#line 2010
                    ok_0 = true;

#line 2010
                    lobeCls_0 = 1U;

#line 2010
                    track_0 = false;

#line 2010
                    wi_6 = wiL_16;

#line 2010
                    li_0 = _S563;

#line 2005
                }
                else
                {

#line 2012
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_11 = sampleVndf_0(woL_7, _S432, u1_3, u2_3);
                        float woh_5 = dot(woL_7, h_11);
                        float3 wiL_17 = float3((2.0f * woh_5))  * h_11 - woL_7;
                        float _S564 = wiL_17.z;

#line 2017
                        bool _S565 = _S564 > 0.0f;
                        float3 _S566 = schlick_0(albedo_4, woh_5);

#line 2018
                        float _S567 = woL_7.z;

#line 2018
                        thread Surface_0 _S568 = surf_3;

#line 2018
                        float3 _S569 = multiscatterFactor_0(&_S568, _S567, kernelContext_49);

#line 2018
                        float3 _S570 = _S566 * _S569 * float3(G1_0(max(_S564, 0.0f), _S432)) ;

#line 2018
                        ok_0 = _S565;

#line 2018
                        lobeCls_0 = 1U;

#line 2018
                        track_0 = false;

#line 2018
                        wi_6 = wiL_17;

#line 2018
                        li_0 = _S570;

#line 2012
                    }
                    else
                    {

#line 2020
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_12 = sampleVndf_0(woL_7, _S432, u1_3, u2_3);
                            float woh_6 = dot(woL_7, h_12);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_18 = float3((2.0f * woh_6))  * h_12 - woL_7;
                                float _S571 = wiL_18.z;
                                float3 _S572 = float3((G1_0(max(_S571, 0.0f), _S432) * (&surf_3)->tComp_0)) ;

#line 2028
                                ok_0 = _S571 > 0.0f;

#line 2028
                                lobeCls_0 = 1U;

#line 2028
                                track_0 = false;

#line 2028
                                wi_6 = wiL_18;

#line 2028
                                li_0 = _S572;

#line 2024
                            }
                            else
                            {

#line 2032
                                float r_9 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2033
                                float3 _S573 = float3(r_9) ;
                                float3 wiL_19 = - woL_7 * _S573 + float3((r_9 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_12;
                                float _S574 = wiL_19.z;

#line 2035
                                if(_S574 < 0.0f)
                                {

#line 2035
                                    ok_0 = k_8 > 0.0f;

#line 2035
                                }
                                else
                                {

#line 2035
                                    ok_0 = false;

#line 2035
                                }



                                float3 _S575 = albedo_4 * float3(G1_0(max(- _S574, 0.0f), _S432))  * _S573 * _S573 * float3((&surf_3)->tComp_0) ;

#line 2039
                                lobeCls_0 = 2U;

#line 2039
                                track_0 = true;

#line 2039
                                wi_6 = wiL_19;

#line 2039
                                li_0 = _S575;

#line 2024
                            }

#line 2020
                        }
                        else
                        {

#line 2042
                            if(u3_1 < fSel_2)
                            {
                                float3 h_13 = sampleVndf_0(woL_7, _S432, u1_3, u2_3);
                                float woh_7 = dot(woL_7, h_13);
                                float3 wiL_20 = float3((2.0f * woh_7))  * h_13 - woL_7;
                                float _S576 = wiL_20.z;
                                float3 _S577 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S576, 0.0f), _S432))) ;

#line 2048
                                ok_0 = _S576 > 0.0f;

#line 2048
                                lobeCls_0 = 1U;

#line 2048
                                wi_6 = wiL_20;

#line 2048
                                li_0 = _S577;

#line 2042
                            }
                            else
                            {

#line 2052
                                float3 _S578 = cosineLocal_0(u1_3, u2_3);

#line 2052
                                ok_0 = true;

#line 2052
                                lobeCls_0 = 0U;

#line 2052
                                wi_6 = _S578;

#line 2052
                                li_0 = albedo_4;

#line 2042
                            }

#line 2042
                            track_0 = false;

#line 2020
                        }

#line 2012
                    }

#line 2005
                }

#line 1997
            }

#line 1924
        }

#line 2057
        if(!ok_0)
        {

#line 2057
            alive_0 = false;

#line 2057
            thr_1 = thr_4;
            break;
        }

#line 2058
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 2059
            cls_5 = lobeCls_0;

#line 2059
        }
        else
        {

#line 2059
            cls_5 = cls_4;

#line 2059
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2062
            vv_0 = 0.0f;

#line 2062
        }
        else
        {

#line 2062
            thread Surface_0 _S579 = surf_3;

#line 2062
            float _S580 = reflectivePdf_0(&_S579, woL_7, wi_6);

#line 2062
            vv_0 = _S580;

#line 2062
        }

#line 2062
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S480;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_14);

        float side_0 = dot(dir_2, ng_2);
        if(track_0)
        {

#line 2068
            reGI_0 = side_0 >= 0.0f;

#line 2068
        }
        else
        {

#line 2068
            reGI_0 = side_0 <= 0.0f;

#line 2068
        }

#line 2068
        if(reGI_0)
        {

#line 2068
            dir_1 = dir_2;

#line 2068
            cls_4 = cls_5;

#line 2068
            alive_0 = false;

#line 2068
            thr_1 = thr_4;
            break;
        }

#line 2069
        float3 _S581;
        if(side_0 > 0.0f)
        {

#line 2070
            _S581 = p_14;

#line 2070
        }
        else
        {

#line 2070
            _S581 = hit_2 - ng_2 * _S384;

#line 2070
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_49->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S582 = Rng_next_0(&rng_6);

#line 2076
            if(_S582 > pr_1)
            {

#line 2076
                org_1 = _S581;

#line 2076
                dir_1 = dir_2;

#line 2076
                cls_4 = cls_5;

#line 2076
                alive_0 = false;

#line 2076
                thr_1 = thr_6;
                break;
            }

#line 2077
            thr_1 = thr_6 / float3(pr_1) ;

#line 2073
        }
        else
        {

#line 2073
            thr_1 = thr_6;

#line 2073
        }

#line 1366
        uint _S583 = once_0 + 1U;

#line 1366
        cls_4 = cls_5;

#line 1366
        dir_1 = dir_2;

#line 1366
        org_1 = _S581;

#line 1366
        chan_2 = chan_1;

#line 1366
        once_0 = _S583;

#line 1366
    }

#line 2081
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 2087
        _S338 = st_2->gi_0;

#line 2087
    }
    else
    {

#line 2087
        _S338 = false;

#line 2087
    }

#line 2087
    if(_S338)
    {

        uint so_2 = restirScratch_0(pixel_8);

#line 2090
        k_6 = 0U;
        for(;;)
        {

#line 2091
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2091
                break;
            }
            *(kernelContext_49->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_49->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2091
            k_6 = k_6 + 1U;

#line 2091
        }

#line 2096
        *(kernelContext_49->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2087
    }

#line 2098
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_15, float v_4, KernelContext_0 thread* kernelContext_50)
{

#line 27
    uint _S584 = pathCount_0(kernelContext_50);

#line 27
    *(kernelContext_50->state_0+(f_3 * _S584 + p_15)) = (as_type<uint>((v_4)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_16, float3 v_5, KernelContext_0 thread* kernelContext_51)
{

#line 29
    putF_0(f_4, p_16, v_5.x, kernelContext_51);

#line 29
    putF_0(f_4 + 1U, p_16, v_5.y, kernelContext_51);

#line 29
    putF_0(f_4 + 2U, p_16, v_5.z, kernelContext_51);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_15, uint p_17, KernelContext_0 thread* kernelContext_52)
{

#line 35
    uint _S585 = pathCount_0(kernelContext_52);

#line 35
    put3_0(0U, p_17, s_15->org_0, kernelContext_52);

#line 35
    put3_0(3U, p_17, s_15->dir_0, kernelContext_52);

#line 35
    put3_0(6U, p_17, s_15->thr_0, kernelContext_52);

#line 41
    *(kernelContext_52->state_0+(9U * _S585 + p_17)) = s_15->rng_0;
    uint device* _S586 = kernelContext_52->state_0+(10U * _S585 + p_17);

#line 42
    uint _S587 = (s_15->cls_0) | (uint(s_15->chan_0 + int(1)) << 2U);

#line 42
    uint _S588;

#line 42
    if(s_15->misPrev_0)
    {

#line 42
        _S588 = 16U;

#line 42
    }
    else
    {

#line 42
        _S588 = 0U;

#line 42
    }

#line 42
    uint _S589 = _S587 | _S588;

#line 42
    if(s_15->restir_1)
    {

#line 42
        _S588 = 32U;

#line 42
    }
    else
    {

#line 42
        _S588 = 0U;

#line 42
    }

#line 42
    uint _S590 = _S589 | _S588;

#line 42
    if(s_15->gi_0)
    {

#line 42
        _S588 = 64U;

#line 42
    }
    else
    {

#line 42
        _S588 = 0U;

#line 42
    }

#line 42
    *_S586 = (_S590 | _S588) | ((s_15->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_17, s_15->pathLen_0, kernelContext_52);

#line 42
    putF_0(12U, p_17, s_15->qPrev_0, kernelContext_52);

#line 42
    put3_0(13U, p_17, (&s_15->parts_0)->total_0, kernelContext_52);



    if(kernelContext_52->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_17, (&s_15->parts_0)->directDiffuse_0, kernelContext_52);

#line 46
        put3_0(19U, p_17, (&s_15->parts_0)->indirectDiffuse_0, kernelContext_52);

#line 46
        put3_0(22U, p_17, (&s_15->parts_0)->specular_0, kernelContext_52);

#line 46
        put3_0(25U, p_17, (&s_15->parts_0)->transmission_0, kernelContext_52);

#line 46
        put3_0(28U, p_17, (&s_15->parts_0)->emission_0, kernelContext_52);

#line 46
        putF_0(31U, p_17, s_15->visLit_0, kernelContext_52);

#line 46
        putF_0(32U, p_17, s_15->visTotal_0, kernelContext_52);

#line 46
    }

#line 56
    return;
}


#line 2122 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_53)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_53->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_53->restir_0+so_3);
    float m_1 = *(kernelContext_53->restir_0+(so_3 + 1U)) + 1.0f;
    float _S591 = *(kernelContext_53->restir_0+(so_3 + 2U));
    float3 _S592 = float3(*(kernelContext_53->restir_0+(so_3 + 3U)), *(kernelContext_53->restir_0+(so_3 + 4U)), *(kernelContext_53->restir_0+(so_3 + 5U)));
    float3 _S593 = float3(*(kernelContext_53->restir_0+(so_3 + 6U)), *(kernelContext_53->restir_0+(so_3 + 7U)), *(kernelContext_53->restir_0+(so_3 + 8U)));
    float3 _S594 = float3(*(kernelContext_53->restir_0+(so_3 + 9U)), *(kernelContext_53->restir_0+(so_3 + 10U)), *(kernelContext_53->restir_0+(so_3 + 11U)));
    float3 _S595 = float3(*(kernelContext_53->restir_0+(so_3 + 12U)), *(kernelContext_53->restir_0+(so_3 + 13U)), *(kernelContext_53->restir_0+(so_3 + 14U)));
    float _S596 = *(kernelContext_53->restir_0+(so_3 + 15U));

#line 2133
    float _S597 = *(kernelContext_53->restir_0+(so_3 + 16U));

#line 2133
    float _S598 = *(kernelContext_53->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_53->restir_0+(so_3 + 18U)), *(kernelContext_53->restir_0+(so_3 + 19U)), *(kernelContext_53->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_53->restir_0+(so_3 + 21U));

#line 2135
    bool own_0;
    if((as_type<uint>((*(kernelContext_53->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2136
        own_0 = qPrev_1 > 0.0f;

#line 2136
    }
    else
    {

#line 2136
        own_0 = false;

#line 2136
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2137
    float pSel_2;

#line 2137
    float wsum_6;

#line 2137
    float W_1;

#line 2137
    float3 lSel_2;

#line 2137
    float3 cSel_2;

#line 2137
    float3 xSel_2;

#line 2137
    float3 nSel_2;

#line 2137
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
            (&r_10)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_53->params_0[int(6)] * 2246822507U + 4660U + kernelContext_53->params_0[int(43)] * 1759714724U)));
            float _S599 = Rng_next_0(&r_10);

#line 2149
            if((_S599 * wsum_7) < wOwn_0)
            {


                float3 _S600 = float3(*(kernelContext_53->restir_0+(co_3 + 16U)), *(kernelContext_53->restir_0+(co_3 + 17U)), *(kernelContext_53->restir_0+(co_3 + 18U)));
                float3 _S601 = float3(*(kernelContext_53->restir_0+(co_3 + 19U)), *(kernelContext_53->restir_0+(co_3 + 20U)), *(kernelContext_53->restir_0+(co_3 + 21U)));
                if(_S596 > 9.9999997473787516e-05f)
                {

#line 2155
                    pSel_2 = giTotal_0.x / _S596;

#line 2155
                }
                else
                {

#line 2155
                    pSel_2 = 0.0f;

#line 2155
                }

#line 2155
                if(_S597 > 9.9999997473787516e-05f)
                {

#line 2155
                    wsum_6 = giTotal_0.y / _S597;

#line 2155
                }
                else
                {

#line 2155
                    wsum_6 = 0.0f;

#line 2155
                }

#line 2155
                if(_S598 > 9.9999997473787516e-05f)
                {

#line 2155
                    W_1 = giTotal_0.z / _S598;

#line 2155
                }
                else
                {

#line 2155
                    W_1 = 0.0f;

#line 2155
                }

#line 2155
                float3 _S602 = float3(pSel_2, wsum_6, W_1);

#line 2155
                pSel_2 = pOwn_0;

#line 2155
                lSel_2 = _S602;

#line 2155
                cSel_2 = cOwn_0;

#line 2155
                xSel_2 = _S600;

#line 2155
                nSel_2 = _S601;

#line 2149
            }
            else
            {

#line 2149
                pSel_2 = _S591;

#line 2149
                lSel_2 = _S595;

#line 2149
                cSel_2 = _S592;

#line 2149
                xSel_2 = _S593;

#line 2149
                nSel_2 = _S594;

#line 2149
            }

#line 2149
            wsum_6 = wsum_7;

#line 2143
        }
        else
        {

#line 2143
            pSel_2 = _S591;

#line 2143
            lSel_2 = _S595;

#line 2143
            cSel_2 = _S592;

#line 2143
            xSel_2 = _S593;

#line 2143
            nSel_2 = _S594;

#line 2143
            wsum_6 = wsum_5;

#line 2143
        }

#line 2143
        result_0 = d0_0;

#line 2139
    }
    else
    {

#line 2160
        float3 result_1 = d0_0 + giTotal_0;

#line 2160
        pSel_2 = _S591;

#line 2160
        lSel_2 = _S595;

#line 2160
        cSel_2 = _S592;

#line 2160
        xSel_2 = _S593;

#line 2160
        nSel_2 = _S594;

#line 2160
        wsum_6 = wsum_5;

#line 2160
        result_0 = result_1;

#line 2139
    }

#line 2165
    if(pSel_2 > 0.0f)
    {

#line 2165
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2165
    }
    else
    {

#line 2165
        W_1 = 0.0f;

#line 2165
    }
    if(!isfinite(W_1))
    {

#line 2166
        own_0 = true;

#line 2166
    }
    else
    {

#line 2166
        own_0 = W_1 < 0.0f;

#line 2166
    }

#line 2166
    if(own_0)
    {

#line 2166
        own_0 = true;

#line 2166
    }
    else
    {

#line 2166
        own_0 = any(isnan(lSel_2));

#line 2166
    }

#line 2166
    if(own_0)
    {

#line 2166
        own_0 = true;

#line 2166
    }
    else
    {

#line 2166
        own_0 = any(isinf(lSel_2));

#line 2166
    }

#line 2166
    if(own_0)
    {


        float3 _S603 = float3(0.0f) ;

#line 2170
        W_1 = 0.0f;

#line 2170
        lSel_2 = _S603;

#line 2170
        pSel_2 = 0.0f;

#line 2166
    }

#line 2172
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2172
    uint k_9 = 0U;
    for(;;)
    {

#line 2173
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2173
            break;
        }
        *(kernelContext_53->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_53->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_53->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2173
        k_9 = k_9 + 1U;

#line 2173
    }

#line 2179
    *(kernelContext_53->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_53->restir_0+(co_3 + 26U)) = m_1;
    float device* _S604 = kernelContext_53->restir_0+(co_3 + 27U);

#line 2181
    if(pSel_2 > 0.0f)
    {

#line 2181
        k_9 = 1U;

#line 2181
    }
    else
    {

#line 2181
        k_9 = 0U;

#line 2181
    }

#line 2181
    *_S604 = (as_type<float>((k_9)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_54)
{

#line 2186
    Parts_0 _S605 = st_3->parts_0;

#line 2186
    float _S606 = st_3->visLit_0;

#line 2186
    float _S607 = st_3->visTotal_0;

#line 2186
    float3 _S608 = (&st_3->parts_0)->total_0;

#line 2186
    float3 radiance_0;

#line 2192
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2197
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2196
        }

#line 2196
        float3 _S609 = giFinish_0(_S608, pixel_10, kernelContext_54);

#line 2196
        radiance_0 = _S609;

#line 2192
    }
    else
    {

#line 2192
        radiance_0 = _S608;

#line 2192
    }

#line 2192
    bool _S610;

#line 2200
    if(any(isnan(radiance_0)))
    {

#line 2200
        _S610 = true;

#line 2200
    }
    else
    {

#line 2200
        _S610 = any(isinf(radiance_0));

#line 2200
    }

#line 2200
    Parts_0 parts_1;

#line 2200
    float visLit_1;

#line 2200
    float visTotal_1;

#line 2200
    if(_S610)
    {
        float3 _S611 = float3(0.0f) ;

#line 2202
        radiance_0 = _S611;

#line 2202
        (&parts_1)->total_0 = _S611;

#line 2202
        (&parts_1)->directDiffuse_0 = _S611;

#line 2202
        (&parts_1)->indirectDiffuse_0 = _S611;

#line 2202
        (&parts_1)->specular_0 = _S611;

#line 2202
        (&parts_1)->transmission_0 = _S611;

#line 2202
        (&parts_1)->emission_0 = _S611;

#line 2202
        visLit_1 = 0.0f;

#line 2202
        visTotal_1 = 0.0f;

#line 2200
    }
    else
    {

#line 2200
        parts_1 = _S605;

#line 2200
        visLit_1 = _S606;

#line 2200
        visTotal_1 = _S607;

#line 2200
    }

#line 2208
    uint o_8 = 3U * pixel_10;
    float device* _S612 = kernelContext_54->accum_0+o_8;

#line 2209
    *_S612 = *_S612 + radiance_0.x;
    uint _S613 = o_8 + 1U;

#line 2210
    float device* _S614 = kernelContext_54->accum_0+_S613;

#line 2210
    *_S614 = *_S614 + radiance_0.y;
    uint _S615 = o_8 + 2U;

#line 2211
    float device* _S616 = kernelContext_54->accum_0+_S615;

#line 2211
    *_S616 = *_S616 + radiance_0.z;
    if(kernelContext_54->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        float device* _S617 = kernelContext_54->pixelStats_0+o_8;

#line 2215
        *_S617 = *_S617 + 1.0f;
        float device* _S618 = kernelContext_54->pixelStats_0+_S613;

#line 2216
        *_S618 = *_S618 + l_7;
        float device* _S619 = kernelContext_54->pixelStats_0+_S615;

#line 2217
        *_S619 = *_S619 + l_7 * l_7;

#line 2212
    }

#line 2220
    if(kernelContext_54->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S620 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 2223
        uint k_10 = 0U;
        for(;;)
        {

#line 2224
            if(k_10 < 5U)
            {
            }
            else
            {

#line 2224
                break;
            }
            uint _S621 = lo_1 + 3U * k_10;

#line 2226
            float device* _S622 = kernelContext_54->lighting_0+_S621;

#line 2226
            *_S622 = *_S622 + _S620[k_10].x;
            float device* _S623 = kernelContext_54->lighting_0+(_S621 + 1U);

#line 2227
            *_S623 = *_S623 + _S620[k_10].y;
            float device* _S624 = kernelContext_54->lighting_0+(_S621 + 2U);

#line 2228
            *_S624 = *_S624 + _S620[k_10].z;

#line 2224
            k_10 = k_10 + 1U;

#line 2224
        }

#line 2230
        float device* _S625 = kernelContext_54->lighting_0+(lo_1 + 15U);

#line 2230
        *_S625 = *_S625 + visLit_1;
        float device* _S626 = kernelContext_54->lighting_0+(lo_1 + 16U);

#line 2231
        *_S626 = *_S626 + visTotal_1;

#line 2220
    }

#line 2233
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]])
{

#line 7
    thread KernelContext_0 kernelContext_55;

#line 7
    (&kernelContext_55)->params_0 = params_1;

#line 7
    (&kernelContext_55)->counts_0 = counts_1;

#line 7
    (&kernelContext_55)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_55)->state_0 = state_2;

#line 7
    (&kernelContext_55)->hits_0 = hits_1;

#line 7
    (&kernelContext_55)->restir_0 = restir_2;

#line 7
    (&kernelContext_55)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_55)->instances_0 = instances_1;

#line 7
    (&kernelContext_55)->indices_0 = indices_1;

#line 7
    (&kernelContext_55)->positions_0 = positions_1;

#line 7
    (&kernelContext_55)->materials_0 = materials_1;

#line 7
    (&kernelContext_55)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_55)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_55)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_55)->scene_0 = scene_1;

#line 7
    (&kernelContext_55)->lights_0 = lights_1;

#line 7
    (&kernelContext_55)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_55)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_55)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_55)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_55)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_55)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_55)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_55)->accum_0 = accum_1;

#line 7
    (&kernelContext_55)->pixelStats_0 = pixelStats_1;

    uint d_7 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_7)))
    {

#line 12
        return;
    }

#line 12
    uint _S627 = queuedPath_0(i_8, d_7, &kernelContext_55);

#line 12
    PathState_0 _S628 = loadPath_0(_S627, d_7, &kernelContext_55);

    thread PathState_0 st_4 = _S628;
    thread Hit_0 h_14;
    uint _S629 = 4U * _S627;

#line 16
    (&h_14)->hit_0 = (*((&kernelContext_55)->hits_0+_S629)) != 0U;
    (&h_14)->inst_4 = *((&kernelContext_55)->hits_0+(_S629 + 1U));
    (&h_14)->prim_2 = *((&kernelContext_55)->hits_0+(_S629 + 2U));
    (&h_14)->t_3 = (as_type<float>((*((&kernelContext_55)->hits_0+(_S629 + 3U)))));

#line 19
    thread Hit_0 _S630 = h_14;

#line 19
    bool _S631 = shadePath_0(&st_4, &_S630, d_7, _S627, &kernelContext_55);

#line 19
    bool _S632;
    if(_S631)
    {

#line 20
        _S632 = (d_7 + 1U) < ((&kernelContext_55)->params_0)[int(7)];

#line 20
    }
    else
    {

#line 20
        _S632 = false;

#line 20
    }

#line 20
    if(_S632)
    {

#line 20
        thread PathState_0 _S633 = st_4;

#line 20
        storePath_0(&_S633, _S627, &kernelContext_55);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_55)->counts_0+(d_7 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_55)->queueOut_0+slot_3) = _S627;

#line 20
    }
    else
    {

#line 20
        thread PathState_0 _S634 = st_4;

#line 20
        finishPath_0(&_S634, _S627, &kernelContext_55);

#line 20
    }

#line 29
    return;
}

