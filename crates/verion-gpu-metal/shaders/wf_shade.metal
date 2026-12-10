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


#line 51 "shaders/include/pt_core.slang"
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
    float device* vnormals_0;
    uint device* lights_0;
    float device* emitters_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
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


#line 74 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 91
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 91
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 81
struct Rng_0
{
    uint state_1;
};


#line 84
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 86
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 477
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 605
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


#line 634
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 640
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 642
    float _S6 = float(h_0);

#line 642
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 643
    float _S8 = Rng_next_0(&rng_1);

#line 643
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 643
    float _S10 = pf_0(39U, kernelContext_2);

#line 643
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 644
    float _S12 = Rng_next_0(&rng_1);

#line 644
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 644
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 645
    float _S16 = pf_0(4U, kernelContext_2);

#line 645
    float3 focal_0 = _S15 * float3(_S16) ;

#line 645
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 646
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 647
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 648
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 650
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 654
        float st_0 = _S23 * _S22;

#line 654
        float _S24 = pf_0(9U, kernelContext_2);

#line 654
        float _S25 = pf_0(13U, kernelContext_2);

#line 654
        float _S26 = pf_0(17U, kernelContext_2);

#line 661
        float3 _S27 = float3(_S24, _S25, _S26);

#line 661
        float _S28 = pf_0(87U, kernelContext_2);

#line 661
        float _S29 = pf_0(91U, kernelContext_2);

#line 661
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 660
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 660
        float _S32 = pf_0(10U, kernelContext_2);

#line 660
        float _S33 = pf_0(14U, kernelContext_2);

#line 660
        float _S34 = pf_0(18U, kernelContext_2);

#line 666
        float3 _S35 = float3(_S32, _S33, _S34);

#line 666
        float _S36 = pf_0(88U, kernelContext_2);

#line 666
        float _S37 = pf_0(92U, kernelContext_2);

#line 666
        float _S38 = pf_0(96U, kernelContext_2);

#line 665
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 665
        float _S39 = pf_0(11U, kernelContext_2);

#line 665
        float _S40 = pf_0(15U, kernelContext_2);

#line 665
        float _S41 = pf_0(19U, kernelContext_2);

#line 671
        float3 _S42 = float3(_S39, _S40, _S41);

#line 671
        float _S43 = pf_0(89U, kernelContext_2);

#line 671
        float _S44 = pf_0(93U, kernelContext_2);

#line 671
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 652
    }
    else
    {

#line 652
        uint r_0 = 0U;

#line 683
        for(;;)
        {

#line 683
            if(r_0 < 3U)
            {
            }
            else
            {

#line 683
                break;
            }
            uint _S46 = 4U * r_0;

#line 685
            uint _S47 = 8U + _S46;

#line 685
            uint _S48 = 9U + _S46;

#line 685
            uint _S49 = 10U + _S46;

#line 685
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 683
            r_0 = r_0 + 1U;

#line 683
        }

#line 688
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 652
    }

#line 690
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

#line 702
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 702
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 702
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 702
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 702
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 702
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 1569
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 1569
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 1569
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


#line 56 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 734
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 734
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1000
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_8->params_0[int(6)] & 1U);
    float _S75 = (as_type<float>((0U)));

#line 1003
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S75;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S75;
    return;
}


#line 93
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 95
    bool _S76;
    if(depth_2 > 0U)
    {

#line 96
        _S76 = limit_0 > 0.0f;

#line 96
    }
    else
    {

#line 96
        _S76 = false;

#line 96
    }

#line 96
    float3 _S77;

#line 96
    if(_S76)
    {
        float _S78 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S78 > limit_0)
        {

#line 99
            _S77 = c_0 * float3((limit_0 / _S78)) ;

#line 99
        }
        else
        {

#line 99
            _S77 = c_0;

#line 99
        }

#line 96
    }
    else
    {

#line 96
        _S77 = c_0;

#line 96
    }

#line 102
    return _S77;
}


#line 511
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 514
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 513
    }
    else
    {

#line 515
        if(cls_1 == 0U)
        {

#line 516
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 515
        }
        else
        {

#line 517
            if(cls_1 == 1U)
            {

#line 518
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 517
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 517
            }

#line 515
        }

#line 513
    }

#line 521
    return;
}


#line 487
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 487
    float3 _S79 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S79;
    Parts_file_0(this_2, depth_4, cls_2, _S79);
    return;
}


#line 279
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_1)), h_1 - 1U);
    return;
}


#line 272
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 212
float lum_0(float3 c_3)
{

#line 212
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 298
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 300
    thread uint j_2;

#line 300
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 300
    float3 _S80 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S81 = lum_0(_S80);

#line 302
    float _S82 = pf_0(26U, kernelContext_13);

#line 302
    return _S81 * _S82;
}


#line 289
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_5;

#line 291
    thread uint j_3;

#line 291
    envCoords_0(d_2, &i_5, &j_3, kernelContext_14);

#line 291
    float3 _S83 = envTexel_0(i_5, j_3, kernelContext_14);

    return _S83;
}


#line 119
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_15)
{

#line 119
    uint _S84 = 3U * v_2;

#line 119
    return float3(kernelContext_15->positions_0[_S84], kernelContext_15->positions_0[_S84 + 1U], kernelContext_15->positions_0[_S84 + 2U]);
}


#line 121
float3 transformPoint_0(uint base_0, float3 p_3, KernelContext_0 thread* kernelContext_16)
{
    thread float3 r_1;

#line 123
    uint row_0 = 0U;
    for(;;)
    {

#line 124
        if(row_0 < 3U)
        {
        }
        else
        {

#line 124
            break;
        }
        uint o_1 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_16->instances_0[o_1]))) * p_3.x + (as_type<float>((kernelContext_16->instances_0[o_1 + 1U]))) * p_3.y + (as_type<float>((kernelContext_16->instances_0[o_1 + 2U]))) * p_3.z + (as_type<float>((kernelContext_16->instances_0[o_1 + 3U])));

#line 124
        row_0 = row_0 + 1U;

#line 124
    }

#line 129
    return r_1;
}


#line 329
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 547
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_18)
{
    uint _S85 = instIdx_0 * 16U;

#line 549
    uint mi_0 = kernelContext_18->instances_0[_S85 + 2U] * 24U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 551
    bool _S86;
    if(tex_1 > 0U)
    {

#line 552
        _S86 = op_0 > 0.0f;

#line 552
    }
    else
    {

#line 552
        _S86 = false;

#line 552
    }

#line 552
    float op_1;

#line 552
    if(_S86)
    {
        uint tri_0 = kernelContext_18->instances_0[_S85 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_18->instances_0[_S85];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S87 = tri_0 + 1U;
        uint _S88 = tri_0 + 2U;

#line 558
        float3 _S89 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 558
        op_1 = op_0 * _S89.x;

#line 552
    }
    else
    {

#line 552
        op_1 = op_0;

#line 552
    }

#line 561
    return op_1;
}


#line 735
uint restirScratch_0(uint pixel_2)
{

#line 735
    return pixel_2 * 80U + 56U;
}


#line 144
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_19)
{

#line 144
    uint _S90 = 3U * v_3;

#line 144
    return float3(kernelContext_19->vnormals_0[_S90], kernelContext_19->vnormals_0[_S90 + 1U], kernelContext_19->vnormals_0[_S90 + 2U]);
}


#line 134
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_20)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 139
    float s_3;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 140
        s_3 = -1.0f;

#line 140
    }
    else
    {

#line 140
        s_3 = 1.0f;

#line 140
    }
    return float3(s_3)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 226
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_21)
{

#line 226
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 225
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_22)
{

#line 225
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 186
void basis_0(float3 n_1, float3 thread* t_0, float3 thread* b_0)
{

#line 186
    float3 a_0;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 188
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 188
    }
    else
    {

#line 188
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 188
    }
    float3 _S91 = normalize(cross(n_1, a_0));

#line 189
    *b_0 = _S91;
    *t_0 = cross(_S91, n_1);
    return;
}


#line 175
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 179
        return 1.0f;
    }

#line 180
    float cost_0 = sqrt(1.0f - s2_0);
    float _S92 = eta_0 * cost_0;

#line 181
    float rs_0 = (cosi_0 - _S92) / (cosi_0 + _S92);
    float _S93 = eta_0 * cosi_0;

#line 182
    float rp_0 = (_S93 - cost_0) / (_S93 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 223
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_23)
{

#line 223
    return (as_type<float>((kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + i_6])));
}


#line 391
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_24)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S94 = min(uint(x_1), 14U);
    uint _S95 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S96 = x_1 - float(_S94);
    float _S97 = y_0 - float(_S95);
    float fz_0 = z_0 - float(z0_0);

#line 401
    uint k_0;
    if(outside_0)
    {

#line 402
        k_0 = 0U;

#line 402
    }
    else
    {

#line 402
        k_0 = 9U;

#line 402
    }

#line 402
    uint _S98 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 403
    k_0 = 0U;
    for(;;)
    {

#line 404
        if(k_0 < 2U)
        {
        }
        else
        {

#line 404
            break;
        }

        uint _S99 = 1280U + (_S98 + ((z0_0 + k_0) * 16U + _S95) * 16U + _S94);

#line 407
        float _S100 = albedoAt_0(_S99, kernelContext_24);

#line 407
        float _S101 = albedoAt_0(_S99 + 1U, kernelContext_24);

#line 407
        float a_1 = mix(_S100, _S101, _S96);
        uint _S102 = _S99 + 16U;

#line 408
        float _S103 = albedoAt_0(_S102, kernelContext_24);

#line 408
        float _S104 = albedoAt_0(_S102 + 1U, kernelContext_24);
        c_4[k_0] = mix(a_1, mix(_S103, _S104, _S96), _S97);

#line 404
        k_0 = k_0 + 1U;

#line 404
    }

#line 411
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_25)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S105 = min(uint(x_2), 14U);
    uint _S106 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S105);
    float fy_0 = y_1 - float(_S106);
    uint _S107 = 1024U + _S106 * 16U + _S105;

#line 423
    float _S108 = albedoAt_0(_S107, kernelContext_25);

#line 423
    float _S109 = albedoAt_0(_S107 + 1U, kernelContext_25);

#line 423
    float a_2 = mix(_S108, _S109, fx_0);
    uint _S110 = 1024U + (_S106 + 1U) * 16U + _S105;

#line 424
    float _S111 = albedoAt_0(_S110, kernelContext_25);

#line 424
    float _S112 = albedoAt_0(_S110 + 1U, kernelContext_25);
    return mix(a_2, mix(_S111, _S112, fx_0), fy_0);
}


#line 58
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 111
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_26)
{
    uint w_3 = kernelContext_26->params_0[int(0)];
    uint _S113 = pixel_3 / w_3;

#line 114
    uint _S114 = _S113 * 32U / kernelContext_26->params_0[int(1)];

#line 114
    uint _S115 = _S114 * 32U;

#line 114
    uint _S116 = pixel_3 % w_3;

#line 114
    uint _S117 = _S116 * 32U / w_3;

#line 114
    uint tile_0 = _S115 + _S117;
    return ((kernelContext_26->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 230
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_27)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 2U])))))));

#line 236
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 237
        ph_1 = ph_0 + 360.0f;

#line 237
    }
    else
    {

#line 237
        ph_1 = ph_0;

#line 237
    }

    uint _S118 = min(uint(th_0), 179U);
    uint _S119 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S118);

    uint t_1 = po_0 + 9U;
    uint _S120 = t_1 + _S119 * 181U + _S118;
    uint _S121 = t_1 + (_S119 + 1U) * 181U + _S118;
    return mix(mix((as_type<float>((kernelContext_27->lights_0[_S120]))), (as_type<float>((kernelContext_27->lights_0[_S120 + 1U]))), ft_0), mix((as_type<float>((kernelContext_27->lights_0[_S121]))), (as_type<float>((kernelContext_27->lights_0[_S121 + 1U]))), ft_0), ph_1 - float(_S119));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 566 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_28)
{
    bool _S122 = kernelContext_28->params_0[int(81)] == 0U;

#line 568
    uint layer_0 = 0U;

#line 568
    float3 _S123 = o_2;

#line 568
    float _S124 = tmax_0;
    for(;;)
    {

#line 569
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 569
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S123;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S124;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_28->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 578
            bool _S125 = ((&q_0)->next());

#line 578
            if(_S125)
            {
            }
            else
            {

#line 578
                break;
            }

#line 578
        }
        uint _S126 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 579
        if(_S126 != 1U)
        {

#line 580
            return false;
        }

#line 581
        if(_S122)
        {

#line 582
            return true;
        }

#line 583
        uint _S127 = ((&q_0)->get_committed_instance_id());

#line 583
        uint _S128 = ((&q_0)->get_committed_primitive_id());

#line 583
        float2 _S129 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 583
        float _S130 = opacityAt_0(_S127, _S128, _S129, kernelContext_28);
        if(_S130 >= 1.0f)
        {

#line 585
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S123.x))) * 73856093U) ^ ((as_type<uint>((_S123.y))) * 19349663U)) ^ ((as_type<uint>((_S123.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S130)
        {

#line 594
            return true;
        }

#line 595
        float _S131 = ((&q_0)->get_committed_distance());

#line 595
        float adv_0 = _S131 + 9.9999997473787516e-05f;
        float3 _S132 = _S123 + d_4 * float3(adv_0) ;
        float _S133 = _S124 - adv_0;
        if(_S133 <= 0.0f)
        {

#line 599
            return false;
        }

#line 569
        layer_0 = layer_0 + 1U;

#line 569
        _S123 = _S132;

#line 569
        _S124 = _S133;

#line 569
    }

#line 601
    return true;
}


#line 160
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_5 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 153
float G1_0(float cosT_0, float alpha_1)
{
    float c2_0 = cosT_0 * cosT_0;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_0) / max(c2_0, 9.99999993922529029e-09f))));
}


#line 167
float3 schlick_0(float3 f0_0, float c_5)
{
    float m_0 = 1.0f - saturate(c_5);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 365
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_29)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S134 = min(uint(x_3), 30U);
    uint _S135 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S134);
    float fy_1 = y_2 - float(_S135);
    uint _S136 = _S135 * 32U + _S134;

#line 373
    float _S137 = albedoAt_0(_S136, kernelContext_29);

#line 373
    float _S138 = albedoAt_0(_S136 + 1U, kernelContext_29);

#line 373
    float a_3 = mix(_S137, _S138, fx_1);
    uint _S139 = (_S135 + 1U) * 32U + _S134;

#line 374
    float _S140 = albedoAt_0(_S139, kernelContext_29);

#line 374
    float _S141 = albedoAt_0(_S139 + 1U, kernelContext_29);
    return mix(a_3, mix(_S140, _S141, fx_1), fy_1);
}


#line 339
struct Surface_0
{
    float3 albedo_0;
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


#line 382
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_30)
{
    if(kernelContext_30->params_0[int(29)] == 0U)
    {

#line 385
        return float3(1.0f) ;
    }

#line 385
    float3 _S142 = s_4->albedo_0;

#line 385
    float _S143 = ggxAlbedo_0(cosO_3, s_4->alpha_3, kernelContext_30);
    return float3(1.0f)  + _S142 * float3((1.0f / max(_S143, 0.05000000074505806f) - 1.0f)) ;
}


#line 430
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 357
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 440
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_31)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S144 = max(dot(woL_0, hh_0), 0.0f);

    float _S145 = hh_0.z;

#line 445
    float _S146 = woL_0.z;

#line 445
    float _S147 = wiL_0.z;

#line 445
    float _S148 = 4.0f * _S146;

#line 445
    float core_0 = D_0(_S145, s_5->alpha_3) * G1_0(_S146, s_5->alpha_3) * G1_0(_S147, s_5->alpha_3) / _S148;

#line 445
    float _S149 = s_5->transmission_1;

    thread Lobes_0 l_0;

#line 447
    float _S150 = s_5->metallic_0;

#line 447
    float3 _S151 = s_5->albedo_0;
    float3 _S152 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S144);

#line 448
    float3 _S153 = multiscatterFactor_0(s_5, _S146, kernelContext_31);
    float _S154 = 1.0f - _S150;

#line 449
    float _S155 = 1.0f - _S149;

#line 448
    (&l_0)->specular_1 = _S152 * _S153 * float3(core_0)  + float3((_S154 * (_S149 * fresnelDielectric_0(_S144, s_5->eta_1) * s_5->tComp_0 + _S155 * fresnelDielectric_0(_S144, s_5->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S154 * _S155 * (1.0f - s_5->fSel_0)))  * _S151 * float3((_S147 / 3.1415927410125732f)) ;

#line 450
    float _S156 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 452
        float3 _S157 = float3((1.0f - _S156)) ;

        (&l_0)->specular_1 = _S157 * (&l_0)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S146, _S147, _S145, s_5->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S157;

#line 452
    }

#line 452
    float _S158 = s_5->coat_0;

#line 457
    if((s_5->coat_0) > 0.0f)
    {

#line 457
        float3 _S159 = float3((1.0f - s_5->coatP_0)) ;

#line 463
        (&l_0)->specular_1 = _S159 * (&l_0)->specular_1 + float3((_S158 * fresnelDielectric_0(_S144, 1.5f) * (D_0(_S145, s_5->coatAlpha_0) * G1_0(_S146, s_5->coatAlpha_0) * G1_0(_S147, s_5->coatAlpha_0) / _S148))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S159;

#line 457
    }

#line 466
    return l_0;
}


#line 495
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_6, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_32)
{
    if(depth_5 > 0U)
    {

#line 497
        float3 _S160 = clampIndirect_0(depth_5, c_6, kernelContext_32);


        this_3->total_0 = this_3->total_0 + _S160;
        Parts_file_0(this_3, depth_5, cls_3, _S160);

#line 497
    }
    else
    {

#line 505
        this_3->total_0 = this_3->total_0 + c_6;
        this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
        this_3->specular_0 = this_3->specular_0 + cs_0;

#line 497
    }

#line 509
    return;
}


#line 251
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_33)
{

#line 251
    bool _S161;

    if(any(isnan(u_1)))
    {

#line 253
        _S161 = true;

#line 253
    }
    else
    {

#line 253
        _S161 = any(isinf(u_1));

#line 253
    }

#line 253
    if(_S161)
    {

#line 253
        _S161 = true;

#line 253
    }
    else
    {

#line 253
        _S161 = any(isnan(s_6));

#line 253
    }

#line 253
    if(_S161)
    {

#line 253
        _S161 = true;

#line 253
    }
    else
    {

#line 253
        _S161 = any(isinf(s_6));

#line 253
    }

#line 253
    if(_S161)
    {

#line 254
        return;
    }

#line 255
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_6);
    float device* _S162 = kernelContext_33->lighting_0+o_3;

#line 258
    *_S162 = *_S162 + u_1.x;
    float device* _S163 = kernelContext_33->lighting_0+(o_3 + 1U);

#line 259
    *_S163 = *_S163 + u_1.y;
    float device* _S164 = kernelContext_33->lighting_0+(o_3 + 2U);

#line 260
    *_S164 = *_S164 + u_1.z;
    float device* _S165 = kernelContext_33->lighting_0+(o_3 + 3U);

#line 261
    *_S165 = *_S165 + w_4;
    float device* _S166 = kernelContext_33->lighting_0+(o_3 + 4U);

#line 262
    *_S166 = *_S166 + w_4 * r_3;
    float device* _S167 = kernelContext_33->lighting_0+(o_3 + 5U);

#line 263
    *_S167 = *_S167 + s_6.x;
    float device* _S168 = kernelContext_33->lighting_0+(o_3 + 6U);

#line 264
    *_S168 = *_S168 + s_6.y;
    float device* _S169 = kernelContext_33->lighting_0+(o_3 + 7U);

#line 265
    *_S169 = *_S169 + s_6.z;
    float device* _S170 = kernelContext_33->lighting_0+(o_3 + 8U);

#line 266
    *_S170 = *_S170 + wd_0 * wi_0.x;
    float device* _S171 = kernelContext_33->lighting_0+(o_3 + 9U);

#line 267
    *_S171 = *_S171 + wd_0 * wi_0.y;
    float device* _S172 = kernelContext_33->lighting_0+(o_3 + 10U);

#line 268
    *_S172 = *_S172 + wd_0 * wi_0.z;
    float device* _S173 = kernelContext_33->lighting_0+(o_3 + 11U);

#line 269
    *_S173 = *_S173 + wd_0 * lit_0;
    return;
}


#line 900
void restirGbuffer_0(uint pixel_5, float3 p_4, float3 n_2, KernelContext_0 thread* kernelContext_34)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_34->params_0[int(6)] & 1U);
    *(kernelContext_34->restir_0+(co_1 + 8U)) = p_4.x;
    *(kernelContext_34->restir_0+(co_1 + 9U)) = p_4.y;
    *(kernelContext_34->restir_0+(co_1 + 10U)) = p_4.z;
    *(kernelContext_34->restir_0+(co_1 + 11U)) = n_2.x;
    *(kernelContext_34->restir_0+(co_1 + 12U)) = n_2.y;
    *(kernelContext_34->restir_0+(co_1 + 13U)) = n_2.z;
    *(kernelContext_34->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    return;
}


#line 469
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_35)
{

#line 469
    Lobes_0 _S174 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_35);


    return _S174.specular_1 + _S174.diffuse_0;
}


#line 916
void restirGIPrepare_0(uint pixel_6, float3 p_5, float3 n_3, float pHitT_0, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_36)
{
    uint w_5 = kernelContext_36->params_0[int(0)];
    uint _S175 = kernelContext_36->params_0[int(6)] & 1U;
    float _S176 = float(max(kernelContext_36->params_0[int(38)], 1U));



    float3 _S177 = float3(0.0f) ;

#line 924
    float pSel_0;

#line 924
    float mTotal_0;

#line 924
    float wsum_0;

#line 924
    float3 cSel_0;

#line 924
    float3 xSel_0;

#line 924
    float3 nSel_0;

#line 924
    float3 lSel_0;

#line 924
    uint k_1;



    if(kernelContext_36->params_0[int(6)] > 0U)
    {
        uint _S178 = pixel_6 % w_5;

#line 930
        int nx_0 = int(_S178);
        uint _S179 = pixel_6 / w_5;

#line 931
        int ny_0 = int(_S179);
        uint _S180 = kernelContext_36->params_0[int(85)];
        int _S181 = int(kernelContext_36->params_0[int(84)]);

#line 933
        pSel_0 = 0.0f;

#line 933
        cSel_0 = _S177;

#line 933
        xSel_0 = _S177;

#line 933
        nSel_0 = _S177;

#line 933
        lSel_0 = _S177;

#line 933
        k_1 = 0U;

#line 933
        mTotal_0 = 0.0f;

#line 933
        wsum_0 = 0.0f;
        for(;;)
        {

#line 934
            if(k_1 < (1U + _S180))
            {
            }
            else
            {

#line 934
                break;
            }

#line 934
            bool _S182;

#line 934
            bool _S183;

#line 934
            bool _S184;

#line 934
            int ny_1;

#line 934
            int nx_1;



            if(k_1 > 0U)
            {
                float _S185 = Rng_next_0(rng_2);

#line 940
                float _S186 = float(int(2) * _S181 + int(1));

#line 940
                int nx_2 = nx_0 + (int(_S185 * _S186) - _S181);
                float _S187 = Rng_next_0(rng_2);

#line 941
                int ny_2 = ny_0 + (int(_S187 * _S186) - _S181);
                if(nx_2 < int(0))
                {

#line 942
                    _S182 = true;

#line 942
                }
                else
                {

#line 942
                    _S182 = ny_2 < int(0);

#line 942
                }

#line 942
                if(_S182)
                {

#line 942
                    _S183 = true;

#line 942
                }
                else
                {

#line 942
                    _S183 = nx_2 >= int(w_5);

#line 942
                }

#line 942
                if(_S183)
                {

#line 942
                    _S184 = true;

#line 942
                }
                else
                {

#line 942
                    _S184 = ny_2 >= int(kernelContext_36->params_0[int(1)]);

#line 942
                }

#line 942
                if(_S184)
                {

#line 943
                    k_1 = k_1 + 1U;

#line 934
                    continue;
                }

#line 934
                ny_1 = ny_2;

#line 934
                nx_1 = nx_2;



            }
            else
            {

#line 938
                ny_1 = ny_0;

#line 938
                nx_1 = nx_0;

#line 938
            }

#line 945
            uint ro_0 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S175 ^ 1U);
            if((as_type<uint>((*(kernelContext_36->restir_0+(ro_0 + 14U))))) == 0U)
            {

#line 946
                _S182 = true;

#line 946
            }
            else
            {

#line 946
                _S182 = (as_type<uint>((*(kernelContext_36->restir_0+(ro_0 + 27U))))) == 0U;

#line 946
            }

#line 946
            if(_S182)
            {

#line 947
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 948
            float3 pq_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 8U)), *(kernelContext_36->restir_0+(ro_0 + 9U)), *(kernelContext_36->restir_0+(ro_0 + 10U)));

            if((dot(float3(*(kernelContext_36->restir_0+(ro_0 + 11U)), *(kernelContext_36->restir_0+(ro_0 + 12U)), *(kernelContext_36->restir_0+(ro_0 + 13U))), n_3)) < 0.89999997615814209f)
            {

#line 950
                _S183 = true;

#line 950
            }
            else
            {

#line 950
                _S183 = (length(pq_0 - p_5)) > (0.05000000074505806f * max(pHitT_0, 0.0099999997764825821f));

#line 950
            }

#line 950
            if(_S183)
            {

#line 951
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 952
            float3 x2_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 16U)), *(kernelContext_36->restir_0+(ro_0 + 17U)), *(kernelContext_36->restir_0+(ro_0 + 18U)));
            float3 n2_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 19U)), *(kernelContext_36->restir_0+(ro_0 + 20U)), *(kernelContext_36->restir_0+(ro_0 + 21U)));
            float3 l2_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 22U)), *(kernelContext_36->restir_0+(ro_0 + 23U)), *(kernelContext_36->restir_0+(ro_0 + 24U)));
            float _S188 = min(*(kernelContext_36->restir_0+(ro_0 + 26U)), _S176);
            float mTotal_1 = mTotal_0 + _S188;
            float3 toX_0 = x2_0 - p_5;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_3, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 964
                _S184 = true;

#line 964
            }
            else
            {

#line 964
                _S184 = dR_0 < 0.0010000000474974513f;

#line 964
            }

#line 964
            bool _S189;

#line 964
            if(_S184)
            {

#line 964
                _S189 = true;

#line 964
            }
            else
            {

#line 964
                _S189 = cosR_0 < 0.0010000000474974513f;

#line 964
            }

#line 964
            bool _S190;

#line 964
            if(_S189)
            {

#line 964
                _S190 = true;

#line 964
            }
            else
            {

#line 964
                _S190 = cosQ_0 < 0.0010000000474974513f;

#line 964
            }

#line 964
            if(_S190)
            {

#line 964
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 966
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 966
            bool _S191;
            if(jac_0 > 10.0f)
            {

#line 967
                _S191 = true;

#line 967
            }
            else
            {

#line 967
                _S191 = jac_0 < 0.10000000149011612f;

#line 967
            }

#line 967
            if(_S191)
            {

#line 967
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 934
            float3 _S192 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_36);

#line 969
            float3 c_7 = _S192 * l2_0;
            float phat_0 = lum_0(c_7);

#line 970
            bool _S193;
            if(phat_0 <= 0.0f)
            {

#line 971
                _S193 = true;

#line 971
            }
            else
            {

#line 971
                bool _S194 = occluded_0(p_5, wi_1, dR_0 * 0.99900001287460327f, kernelContext_36);

#line 971
                _S193 = _S194;

#line 971
            }

#line 971
            if(_S193)
            {

#line 971
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 973
            float wgt_0 = phat_0 * *(kernelContext_36->restir_0+(ro_0 + 25U)) * _S188 * jac_0;
            float wsum_1 = wsum_0 + wgt_0;
            float _S195 = Rng_next_0(rng_2);

#line 975
            float pSel_1;

#line 975
            float3 cSel_1;

#line 975
            float3 xSel_1;

#line 975
            float3 nSel_1;

#line 975
            float3 lSel_1;

#line 975
            if((_S195 * wsum_1) < wgt_0)
            {

#line 975
                pSel_1 = phat_0;

#line 975
                cSel_1 = c_7;

#line 975
                xSel_1 = x2_0;

#line 975
                nSel_1 = n2_0;

#line 975
                lSel_1 = l2_0;

#line 975
            }
            else
            {

#line 975
                pSel_1 = pSel_0;

#line 975
                cSel_1 = cSel_0;

#line 975
                xSel_1 = xSel_0;

#line 975
                nSel_1 = nSel_0;

#line 975
                lSel_1 = lSel_0;

#line 975
            }

#line 975
            pSel_0 = pSel_1;

#line 975
            cSel_0 = cSel_1;

#line 975
            xSel_0 = xSel_1;

#line 975
            nSel_0 = nSel_1;

#line 975
            lSel_0 = lSel_1;

#line 975
            mTotal_0 = mTotal_1;

#line 975
            wsum_0 = wsum_1;

#line 934
            k_1 = k_1 + 1U;

#line 934
        }

#line 928
    }
    else
    {

#line 928
        pSel_0 = 0.0f;

#line 928
        cSel_0 = _S177;

#line 928
        xSel_0 = _S177;

#line 928
        nSel_0 = _S177;

#line 928
        lSel_0 = _S177;

#line 928
        wsum_0 = 0.0f;

#line 928
        mTotal_0 = 0.0f;

#line 928
    }

#line 985
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_36->restir_0+so_0) = wsum_0;
    *(kernelContext_36->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_36->restir_0+(so_0 + 2U)) = pSel_0;

#line 988
    k_1 = 0U;
    for(;;)
    {

#line 989
        if(k_1 < 3U)
        {
        }
        else
        {

#line 989
            break;
        }
        *(kernelContext_36->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_36->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_36->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_36->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 989
        k_1 = k_1 + 1U;

#line 989
    }

#line 996
    *(kernelContext_36->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 305
uint sampleAlias_0(float device* table_0, uint base_2, uint n_4, float u_2)
{
    float x_4 = u_2 * float(n_4);
    uint _S196 = min(uint(x_4), n_4 - 1U);

    uint _S197 = base_2 + 2U * _S196;

#line 310
    uint _S198;

#line 310
    if((x_4 - float(_S196)) < table_0[_S197])
    {

#line 310
        _S198 = _S196;

#line 310
    }
    else
    {

#line 310
        _S198 = (as_type<uint>((table_0[_S197 + 1U])));

#line 310
    }

#line 310
    return _S198;
}


#line 740
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_6, float3 n_5, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_37)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_37->emitters_0[o_4], kernelContext_37->emitters_0[o_4 + 1U], kernelContext_37->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_37->emitters_0[o_4 + 3U], kernelContext_37->emitters_0[o_4 + 4U], kernelContext_37->emitters_0[o_4 + 5U]);
    float3 c_8 = float3(kernelContext_37->emitters_0[o_4 + 6U], kernelContext_37->emitters_0[o_4 + 7U], kernelContext_37->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_6;
    float d2_0 = dot(toL_0, toL_0);
    float _S199 = sqrt(d2_0);

#line 748
    *dist_0 = _S199;
    float3 _S200 = toL_0 / float3(max(_S199, 9.99999997475242708e-07f)) ;

#line 749
    *wi_2 = _S200;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_8 - a_4)), _S200));
    *cosi_1 = dot(n_5, _S200);
    *g_0 = float3(kernelContext_37->emitters_0[o_4 + 9U], kernelContext_37->emitters_0[o_4 + 10U], kernelContext_37->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_37->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_37->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 755
    bool _S201;

    if((*cosi_1) > 0.0f)
    {

#line 757
        _S201 = cosl_0 > 9.9999997473787516e-06f;

#line 757
    }
    else
    {

#line 757
        _S201 = false;

#line 757
    }

#line 757
    if(_S201)
    {

#line 757
        _S201 = d2_0 > 9.999999960041972e-13f;

#line 757
    }
    else
    {

#line 757
        _S201 = false;

#line 757
    }

#line 757
    if(_S201)
    {

#line 757
        _S201 = ((as_type<uint>((kernelContext_37->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 757
    }
    else
    {

#line 757
        _S201 = false;

#line 757
    }

#line 757
    return _S201;
}


#line 526
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S202 = woL_3.z;

#line 530
    float _S203 = hh_1.z;

#line 530
    float _S204 = 4.0f * _S202;

    float _S205 = 1.0f - s_8->metallic_0;

#line 532
    float _S206 = 1.0f - s_8->transmission_1;
    float _S207 = wiL_2.z;
    float q_1 = (s_8->metallic_0 + _S205 * (s_8->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_8->eta_1) + _S206 * s_8->fSel_0)) * (G1_0(_S202, s_8->alpha_3) * D_0(_S203, s_8->alpha_3) / _S204) + _S205 * _S206 * (1.0f - s_8->fSel_0) * _S207 / 3.1415927410125732f;

#line 534
    float _S208 = s_8->sheenP_0;

#line 534
    float q_2;
    if((s_8->sheenP_0) > 0.0f)
    {

#line 535
        q_2 = (1.0f - _S208) * q_1 + _S208 * _S207 / 3.1415927410125732f;

#line 535
    }
    else
    {

#line 535
        q_2 = q_1;

#line 535
    }

    if((s_8->coat_0) > 0.0f)
    {

#line 537
        q_2 = (1.0f - s_8->coatP_0) * q_2 + s_8->coatP_0 * (G1_0(_S202, s_8->coatAlpha_0) * D_0(_S203, s_8->coatAlpha_0) / _S204);

#line 537
    }

#line 542
    return q_2;
}


#line 761
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 761
    float _S209 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S210 = plsa_1 * plsa_1;

#line 764
    return _S210 / max(_S210 + _S209 * _S209, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 781
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, float3 p_7, float3 n_6, float pHitT_1, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_38)
{

#line 781
    uint selE_0;

#line 781
    float q_3;

#line 781
    float phat_1;

#line 781
    float selPhat_0;

#line 781
    float3 selX_0;

#line 781
    bool _S211;

    uint w_6 = kernelContext_38->params_0[int(0)];
    uint cur_0 = kernelContext_38->params_0[int(6)] & 1U;
    uint _S212 = kernelContext_38->params_0[int(23)];
    float _S213 = float(max(kernelContext_38->params_0[int(38)], 1U));



    float3 _S214 = float3(0.0f) ;

#line 790
    uint selE_1 = 0U;

#line 790
    float selPhat_1 = 0.0f;

#line 790
    float3 selX_1 = _S214;

#line 790
    uint k_2 = 0U;

#line 790
    float mTotal_2 = 0.0f;

#line 790
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 792
        if(k_2 < (max(kernelContext_38->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 792
            break;
        }
        float ue_0 = Rng_next_0(rng_3);
        float ua_0 = Rng_next_0(rng_3);
        float ub_0 = Rng_next_0(rng_3);
        uint lo_0 = sampleAlias_0(kernelContext_38->emitCdf_0, 0U, _S212, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_38->emitters_0[o_5], kernelContext_38->emitters_0[o_5 + 1U], kernelContext_38->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_38->emitters_0[o_5 + 3U], kernelContext_38->emitters_0[o_5 + 4U], kernelContext_38->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_38->emitters_0[o_5 + 6U], kernelContext_38->emitters_0[o_5 + 7U], kernelContext_38->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_38->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 805
            q_3 = kernelContext_38->emitters_0[o_5 + 13U] / area_0;

#line 805
        }
        else
        {

#line 805
            q_3 = 0.0f;

#line 805
        }
        thread float3 wi_3;

#line 806
        thread float3 g_1;
        thread float dist_1;

#line 807
        thread float cosi_2;

#line 807
        thread float plsa_2;

        if(q_3 > 0.0f)
        {

#line 809
            bool _S215 = restirLight_0(lo_0, recv_1, x_7, p_7, n_6, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_38);

#line 809
            _S211 = _S215;

#line 809
        }
        else
        {

#line 809
            _S211 = false;

#line 809
        }

#line 809
        if(_S211)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 811
            float3 _S216 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_38);
            float _S217 = lum_0(_S216 * g_1);

#line 812
            float _S218 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 812
            phat_1 = _S217 * _S218;

#line 809
        }
        else
        {

#line 809
            phat_1 = 0.0f;

#line 809
        }

#line 814
        float wgt_1 = phat_1 / max(q_3, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S219 = Rng_next_0(rng_3);

#line 819
            if((_S219 * wsum_3) < wgt_1)
            {

#line 819
                selE_0 = lo_0 + 1U;

#line 819
                selPhat_0 = phat_1;

#line 819
                selX_0 = x_7;

#line 819
            }
            else
            {

#line 819
                selE_0 = selE_1;

#line 819
                selPhat_0 = selPhat_1;

#line 819
                selX_0 = selX_1;

#line 819
            }

#line 819
            selE_1 = selE_0;

#line 819
            selPhat_1 = selPhat_0;

#line 819
            selX_1 = selX_0;

#line 819
            wsum_2 = wsum_3;

#line 816
        }

#line 792
        k_2 = k_2 + 1U;

#line 792
        mTotal_2 = mTotal_3;

#line 792
    }

#line 827
    if(kernelContext_38->params_0[int(6)] > 0U)
    {
        uint _S220 = pixel_7 % w_6;

#line 829
        int nx_3 = int(_S220);
        uint _S221 = pixel_7 / w_6;

#line 830
        int ny_3 = int(_S221);
        uint _S222 = kernelContext_38->params_0[int(85)];
        int _S223 = int(kernelContext_38->params_0[int(84)]);

#line 832
        k_2 = 0U;
        for(;;)
        {

#line 833
            if(k_2 < (1U + _S222))
            {
            }
            else
            {

#line 833
                break;
            }

#line 833
            bool _S224;

#line 833
            int ny_4;

#line 833
            int nx_4;



            if(k_2 > 0U)
            {
                float _S225 = Rng_next_0(rng_3);

#line 839
                float _S226 = float(int(2) * _S223 + int(1));

#line 839
                int nx_5 = nx_3 + (int(_S225 * _S226) - _S223);
                float _S227 = Rng_next_0(rng_3);

#line 840
                int ny_5 = ny_3 + (int(_S227 * _S226) - _S223);
                if(nx_5 < int(0))
                {

#line 841
                    _S211 = true;

#line 841
                }
                else
                {

#line 841
                    _S211 = ny_5 < int(0);

#line 841
                }

#line 841
                if(_S211)
                {

#line 841
                    _S224 = true;

#line 841
                }
                else
                {

#line 841
                    _S224 = nx_5 >= int(w_6);

#line 841
                }

#line 841
                bool _S228;

#line 841
                if(_S224)
                {

#line 841
                    _S228 = true;

#line 841
                }
                else
                {

#line 841
                    _S228 = ny_5 >= int(kernelContext_38->params_0[int(1)]);

#line 841
                }

#line 841
                if(_S228)
                {

#line 842
                    k_2 = k_2 + 1U;

#line 833
                    continue;
                }

#line 833
                ny_4 = ny_5;

#line 833
                nx_4 = nx_5;



            }
            else
            {

#line 837
                ny_4 = ny_3;

#line 837
                nx_4 = nx_3;

#line 837
            }

#line 844
            uint ro_1 = restirBase_0(uint(ny_4) * w_6 + uint(nx_4), cur_0 ^ 1U);
            uint ei_0 = (as_type<uint>((*(kernelContext_38->restir_0+ro_1))));
            if((as_type<uint>((*(kernelContext_38->restir_0+(ro_1 + 14U))))) == 0U)
            {

#line 846
                _S211 = true;

#line 846
            }
            else
            {

#line 846
                _S211 = ei_0 == 0U;

#line 846
            }

#line 846
            if(_S211)
            {

#line 847
                k_2 = k_2 + 1U;

#line 833
                continue;
            }

#line 849
            float3 pp_0 = float3(*(kernelContext_38->restir_0+(ro_1 + 8U)), *(kernelContext_38->restir_0+(ro_1 + 9U)), *(kernelContext_38->restir_0+(ro_1 + 10U)));
            if((dot(float3(*(kernelContext_38->restir_0+(ro_1 + 11U)), *(kernelContext_38->restir_0+(ro_1 + 12U)), *(kernelContext_38->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
            {

#line 850
                _S224 = true;

#line 850
            }
            else
            {

#line 850
                _S224 = (length(pp_0 - p_7)) > (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 850
            }

#line 850
            if(_S224)
            {

#line 851
                k_2 = k_2 + 1U;

#line 833
                continue;
            }

#line 852
            float3 xc_0 = float3(*(kernelContext_38->restir_0+(ro_1 + 1U)), *(kernelContext_38->restir_0+(ro_1 + 2U)), *(kernelContext_38->restir_0+(ro_1 + 3U)));
            float _S229 = min(*(kernelContext_38->restir_0+(ro_1 + 5U)), _S213);
            thread float3 wi_4;

#line 854
            thread float3 g_2;
            thread float dist_2;

#line 855
            thread float cosi_3;

#line 855
            thread float plsa_3;

#line 855
            bool _S230 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_7, n_6, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_38);

            if(_S230)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 859
                float3 _S231 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_38);
                float _S232 = lum_0(_S231 * g_2);

#line 860
                float _S233 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 860
                q_3 = _S232 * _S233;

#line 857
            }
            else
            {

#line 857
                q_3 = 0.0f;

#line 857
            }

#line 862
            float wgt_2 = q_3 * *(kernelContext_38->restir_0+(ro_1 + 4U)) * _S229;
            float mTotal_4 = mTotal_2 + _S229;
            if(wgt_2 > 0.0f)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S234 = Rng_next_0(rng_3);

#line 867
                if((_S234 * wsum_4) < wgt_2)
                {

#line 867
                    selE_0 = ei_0;

#line 867
                    phat_1 = q_3;

#line 867
                    selX_0 = xc_0;

#line 867
                }
                else
                {

#line 867
                    selE_0 = selE_1;

#line 867
                    phat_1 = selPhat_1;

#line 867
                    selX_0 = selX_1;

#line 867
                }

#line 867
                selPhat_0 = wsum_4;

#line 864
            }
            else
            {

#line 864
                selE_0 = selE_1;

#line 864
                phat_1 = selPhat_1;

#line 864
                selX_0 = selX_1;

#line 864
                selPhat_0 = wsum_2;

#line 864
            }

#line 864
            selE_1 = selE_0;

#line 864
            selPhat_1 = phat_1;

#line 864
            selX_1 = selX_0;

#line 864
            mTotal_2 = mTotal_4;

#line 864
            wsum_2 = selPhat_0;

#line 833
            k_2 = k_2 + 1U;

#line 833
        }

#line 827
    }

#line 876
    thread RestirPick_0 r_4;
    if(selE_1 != 0U)
    {

#line 877
        _S211 = selPhat_1 > 0.0f;

#line 877
    }
    else
    {

#line 877
        _S211 = false;

#line 877
    }

#line 877
    (&r_4)->valid_0 = _S211;
    (&r_4)->e_1 = selE_1;
    (&r_4)->x_6 = selX_1;
    if(_S211)
    {

#line 880
        selPhat_1 = wsum_2 / (mTotal_2 * selPhat_1);

#line 880
    }
    else
    {

#line 880
        selPhat_1 = 0.0f;

#line 880
    }

#line 880
    (&r_4)->W_0 = selPhat_1;
    (&r_4)->occ_0 = false;
    if((&r_4)->valid_0)
    {
        thread float3 wi_5;

#line 884
        thread float3 g_3;
        thread float dist_3;

#line 885
        thread float cosi_4;

#line 885
        thread float plsa_4;

#line 885
        bool _S235 = restirLight_0(selE_1 - 1U, recv_1, selX_1, p_7, n_6, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_38);

#line 885
        bool _S236 = occluded_0(p_7, wi_5, dist_3 * 0.99900001287460327f, kernelContext_38);

        (&r_4)->occ_0 = _S236;

#line 882
    }

#line 889
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_38->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_38->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_38->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_38->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S237 = kernelContext_38->restir_0+(co_2 + 4U);

#line 894
    if((&r_4)->occ_0)
    {

#line 894
        selPhat_1 = 0.0f;

#line 894
    }
    else
    {

#line 894
        selPhat_1 = (&r_4)->W_0;

#line 894
    }

#line 894
    *_S237 = selPhat_1;
    *(kernelContext_38->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 313
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_39)
{
    uint w_7 = kernelContext_39->params_0[int(24)];
    uint h_5 = kernelContext_39->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_39->envMarginal_0, 0U, h_5, u1_0);
    uint i_7 = sampleAlias_0(kernelContext_39->envCond_0, j_4 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_7) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 321
    float3 _S238 = envTexel_0(i_7, j_4, kernelContext_39);
    *le_0 = _S238;
    float _S239 = lum_0(_S238);

#line 323
    float _S240 = pf_0(26U, kernelContext_39);

#line 323
    *pdf_0 = _S239 * _S240;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 108
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_40)
{

#line 108
    float _S241 = pf_0(45U, kernelContext_40);

#line 108
    float _S242 = pf_0(46U, kernelContext_40);

#line 108
    float _S243 = pf_0(47U, kernelContext_40);

#line 108
    float _S244 = pf_0(48U, kernelContext_40);

#line 108
    return float4(_S241, _S242, _S243, _S244);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_8, KernelContext_0 thread* kernelContext_41)
{

#line 53
    float4 _S245 = nrcBounds_0(kernelContext_41);

#line 53
    return saturate((p_8 - _S245.xyz) * float3(_S245.w) );
}


#line 29
float nrcLevelRes_0(uint l_1)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_1)));
}


#line 24
uint nrcHash_0(uint3 c_9, uint level_0)
{
    return ((((c_9.x) ^ (c_9.y * 2654435761U)) ^ (c_9.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_3, uint level_1, uint k_3, uint thread* slot_1, float thread* w_8)
{

    float3 s_9 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_9);
    float3 t_2 = s_9 - f_2;
    uint _S246 = k_3 & 1U;

#line 47
    uint _S247 = (k_3 >> 1U) & 1U;

#line 47
    uint _S248 = (k_3 >> 2U) & 1U;
    uint3 c_10 = uint3(f_2) + uint3(_S246, _S247, _S248);

#line 48
    float _S249;
    if(_S246 != 0U)
    {

#line 49
        _S249 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S249 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S250;

#line 49
    if(_S247 != 0U)
    {

#line 49
        _S250 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S250 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S251 = _S249 * _S250;

#line 49
    if(_S248 != 0U)
    {

#line 49
        _S249 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S249 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_8 = _S251 * _S249;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_10, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S252;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S252 = x_8;

#line 55
    }
    else
    {

#line 55
        _S252 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S252;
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
NrcAct_0 nrcForward_0(float3 p_9, float3 n_7, KernelContext_0 thread* kernelContext_42)
{

#line 57
    uint k_4;

#line 57
    float f0_1;

    thread NrcAct_0 a_5;

#line 59
    float3 _S253 = nrcUnit_0(p_9, kernelContext_42);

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
        k_4 = 0U;

#line 61
        f0_1 = 0.0f;

#line 61
        float f1_0 = 0.0f;


        for(;;)
        {

#line 64
            if(k_4 < 8U)
            {
            }
            else
            {

#line 64
                break;
            }
            thread uint slot_2;
            thread float w_9;
            nrcCorner_0(_S253, l_2, k_4, &slot_2, &w_9);
            float f0_2 = f0_1 + w_9 * *(kernelContext_42->restir_0+slot_2);
            float f1_1 = f1_0 + w_9 * *(kernelContext_42->restir_0+(slot_2 + 1U));

#line 64
            k_4 = k_4 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S254 = 2U * l_2;

#line 72
        (&a_5)->x_9[_S254] = f0_1;
        (&a_5)->x_9[_S254 + 1U] = f1_0;

#line 61
        l_2 = l_2 + 1U;

#line 61
    }

#line 61
    k_4 = 0U;

#line 75
    for(;;)
    {

#line 75
        if(k_4 < 3U)
        {
        }
        else
        {

#line 75
            break;
        }

#line 76
        (&a_5)->x_9[16U + k_4] = n_7[k_4];

#line 75
        k_4 = k_4 + 1U;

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
        float device* _S255 = kernelContext_42->restir_0+(524896U + j_5);

#line 79
        k_4 = 0U;

#line 79
        f0_1 = *_S255;
        for(;;)
        {

#line 80
            if(k_4 < 19U)
            {
            }
            else
            {

#line 80
                break;
            }

#line 81
            float s_10 = f0_1 + *(kernelContext_42->restir_0+(524288U + j_5 * 19U + k_4)) * (&a_5)->x_9[k_4];

#line 80
            k_4 = k_4 + 1U;

#line 80
            f0_1 = s_10;

#line 80
        }

        (&a_5)->a1_0[j_5] = max(f0_1, 0.0f);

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
        float device* _S256 = kernelContext_42->restir_0+(525952U + j_5);

#line 86
        k_4 = 0U;

#line 86
        f0_1 = *_S256;
        for(;;)
        {

#line 87
            if(k_4 < 32U)
            {
            }
            else
            {

#line 87
                break;
            }

#line 88
            float s_11 = f0_1 + *(kernelContext_42->restir_0+(524928U + j_5 * 32U + k_4)) * (&a_5)->a1_0[k_4];

#line 87
            k_4 = k_4 + 1U;

#line 87
            f0_1 = s_11;

#line 87
        }

        (&a_5)->a2_1[j_5] = max(f0_1, 0.0f);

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
        float device* _S257 = kernelContext_42->restir_0+(526080U + o_6);

#line 93
        k_4 = 0U;

#line 93
        f0_1 = *_S257;
        for(;;)
        {

#line 94
            if(k_4 < 32U)
            {
            }
            else
            {

#line 94
                break;
            }

#line 95
            float s_12 = f0_1 + *(kernelContext_42->restir_0+(525984U + o_6 * 32U + k_4)) * (&a_5)->a2_1[k_4];

#line 94
            k_4 = k_4 + 1U;

#line 94
            f0_1 = s_12;

#line 94
        }

        (&a_5)->pre3_0[o_6] = f0_1;
        (&a_5)->y_3[o_6] = nrcSoftplus_0(f0_1);

#line 91
        o_6 = o_6 + 1U;

#line 91
    }

#line 99
    return a_5;
}

float3 nrcQuery_0(float3 p_10, float3 n_8, KernelContext_0 thread* kernelContext_43)
{

#line 102
    NrcAct_0 _S258 = nrcForward_0(p_10, n_8, kernelContext_43);

#line 102
    return _S258.y_3;
}


#line 194 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_5, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_5 * wo_0.x, alpha_5 * wo_0.y, wo_0.z));
    float _S259 = vh_0.x;

#line 197
    float _S260 = vh_0.y;

#line 197
    float lensq_0 = _S259 * _S259 + _S260 * _S260;

#line 197
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 198
        t1_0 = float3(- _S260, _S259, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 198
    }
    else
    {

#line 198
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 198
    }

    float r_5 = sqrt(u1_1);
    float phi_1 = 6.2831854820251465f * u2_1;
    float a_6 = r_5 * cos(phi_1);

    float s_13 = 0.5f * (1.0f + vh_0.z);
    float _S261 = 1.0f - a_6 * a_6;

#line 205
    float b_2 = (1.0f - s_13) * sqrt(_S261) + s_13 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S261 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_5 * nh_0.x, alpha_5 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 146
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 625
struct Hit_0
{
    bool hit_0;
    uint inst_2;
    uint prim_1;
    float t_3;
};


#line 1009
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_8, KernelContext_0 thread* kernelContext_44)
{

#line 1009
    uint k_5;

#line 1009
    int chan_1;

#line 1009
    bool alive_0;

#line 1009
    bool _S262;

#line 1009
    float dist_4;

#line 1009
    float vv_0;

#line 1009
    float us_0;

#line 1009
    float _S263;

#line 1009
    float _S264;

#line 1009
    float3 wi_6;

#line 1009
    float3 li_0;

#line 1009
    bool _S265;

#line 1009
    bool _S266;

#line 1009
    bool chooseEnv_0;

#line 1009
    bool _S267;

#line 1009
    bool track_0;

#line 1009
    float _S268 = pf_0(20U, kernelContext_44);

#line 1009
    float _S269 = pf_0(21U, kernelContext_44);

#line 1009
    float _S270 = pf_0(22U, kernelContext_44);

    float3 _S271 = float3(_S268, _S269, _S270);
    bool _S272 = kernelContext_44->params_0[int(28)] != 0U;
    uint _S273 = kernelContext_44->params_0[int(5)];
    uint emitterCount_0 = kernelContext_44->params_0[int(23)];
    bool hasEnv_0 = kernelContext_44->params_0[int(24)] > 0U;

#line 1015
    float _S274;

    if(hasEnv_0)
    {

#line 1017
        if(emitterCount_0 > 0U)
        {

#line 1017
            _S274 = 0.5f;

#line 1017
        }
        else
        {

#line 1017
            _S274 = 1.0f;

#line 1017
        }

#line 1017
    }
    else
    {

#line 1017
        _S274 = 0.0f;

#line 1017
    }
    thread Rng_0 rng_4;
    (&rng_4)->state_1 = st_2->rng_0;

#line 1019
    uint cls_4 = st_2->cls_0;

#line 1019
    float3 dir_1 = st_2->dir_0;

#line 1019
    float3 org_1 = st_2->org_0;

#line 1019
    int chan_2 = st_2->chan_0;

#line 1019
    uint once_0 = 0U;

#line 1019
    float3 thr_1 = st_2->thr_0;

#line 1026
    for(;;)
    {

#line 1026
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1026
            chan_1 = chan_2;

#line 1026
            alive_0 = true;

#line 1026
            break;
        }

#line 1026
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1030
                alive_0 = depth_6 == 0U;

#line 1030
            }
            else
            {

#line 1030
                alive_0 = false;

#line 1030
            }

#line 1030
            if(alive_0)
            {

#line 1030
                alive_0 = kernelContext_44->params_0[int(36)] != 0U;

#line 1030
            }
            else
            {

#line 1030
                alive_0 = false;

#line 1030
            }

#line 1030
            if(alive_0)
            {

#line 1030
                restirClear_0(pixel_8, kernelContext_44);

#line 1030
            }


            if(depth_6 == 0U)
            {

#line 1033
                alive_0 = kernelContext_44->params_0[int(42)] != 0U;

#line 1033
            }
            else
            {

#line 1033
                alive_0 = false;

#line 1033
            }

#line 1033
            if(alive_0)
            {

#line 1033
                chan_1 = chan_2;

#line 1033
                alive_0 = false;


                break;
            }

#line 1036
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S271, kernelContext_44);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1045
                        alive_0 = depth_6 == 1U;

#line 1045
                    }
                    else
                    {

#line 1045
                        alive_0 = false;

#line 1045
                    }

#line 1045
                    if(alive_0)
                    {

#line 1045
                        _S274 = 1.0f;

#line 1045
                    }

#line 1045
                    float _S275 = envPdf_0(dir_1, kernelContext_44);

#line 1045
                    float pl_0 = _S274 * _S275;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1047
                        _S274 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1047
                    }
                    else
                    {

#line 1047
                        _S274 = 1.0f;

#line 1047
                    }

#line 1047
                    wB_0 = _S274;

#line 1043
                }
                else
                {

#line 1043
                    wB_0 = 1.0f;

#line 1043
                }

#line 1043
                float3 _S276 = envRadiance_0(dir_1, kernelContext_44);

#line 1043
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S276 * float3(wB_0) , kernelContext_44);

#line 1040
            }

#line 1040
            chan_1 = chan_2;

#line 1040
            alive_0 = false;

#line 1051
            break;
        }

#line 1051
        uint _S277 = hq_0->inst_2;


        uint inst_3 = hq_0->inst_2 * 16U;

#line 1054
        uint _S278 = hq_0->prim_1;
        uint tri_1 = kernelContext_44->instances_0[inst_3 + 1U] + 3U * hq_0->prim_1;
        uint vo_1 = kernelContext_44->instances_0[inst_3];
        uint _S279 = inst_3 + 4U;

#line 1057
        float3 _S280 = vertexPos_0(kernelContext_44->indices_0[tri_1] + vo_1, kernelContext_44);

#line 1057
        float3 _S281 = transformPoint_0(_S279, _S280, kernelContext_44);
        uint _S282 = tri_1 + 1U;

#line 1058
        float3 _S283 = vertexPos_0(kernelContext_44->indices_0[_S282] + vo_1, kernelContext_44);

#line 1058
        float3 _S284 = transformPoint_0(_S279, _S283, kernelContext_44);
        uint _S285 = tri_1 + 2U;

#line 1059
        float3 _S286 = vertexPos_0(kernelContext_44->indices_0[_S285] + vo_1, kernelContext_44);

#line 1059
        float3 _S287 = transformPoint_0(_S279, _S286, kernelContext_44);

        float3 _S288 = _S284 - _S281;

#line 1061
        float3 _S289 = _S287 - _S281;

#line 1061
        float3 _S290 = cross(_S288, _S289);

#line 1061
        float3 nOut_0 = normalize(_S290);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1063
        float3 ng_0;
        if(outside_1)
        {

#line 1064
            ng_0 = nOut_0;

#line 1064
        }
        else
        {

#line 1064
            ng_0 = - nOut_0;

#line 1064
        }

#line 1064
        float _S291 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S291) ;

#line 1073
        float3 e3_0 = hit_1 - _S281;
        float d11_0 = dot(_S288, _S288);
        float d12_0 = dot(_S288, _S289);
        float d22_0 = dot(_S289, _S289);
        float _S292 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S293 = dot(e3_0, _S288);

#line 1078
        float _S294 = dot(e3_0, _S289);

#line 1078
        float b1_0 = (d22_0 * _S293 - d12_0 * _S294) / _S292;
        float b2_0 = (d11_0 * _S294 - d12_0 * _S293) / _S292;

        if(kernelContext_44->params_0[int(81)] != 0U)
        {

#line 1081
            float _S295 = opacityAt_0(_S277, _S278, float2(b1_0, b2_0), kernelContext_44);


            if(_S295 < 1.0f)
            {

#line 1084
                float _S296 = Rng_next_0(&rng_4);

#line 1084
                alive_0 = _S296 >= _S295;

#line 1084
            }
            else
            {

#line 1084
                alive_0 = false;

#line 1084
            }

#line 1084
            if(alive_0)
            {

#line 1084
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1084
                chan_1 = chan_2;

#line 1084
                alive_0 = true;


                break;
            }

#line 1081
        }

#line 1091
        float3 p_11 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S297 = depth_6 == 1U;

#line 1092
        if(_S297)
        {

#line 1092
            alive_0 = st_2->gi_0;

#line 1092
        }
        else
        {

#line 1092
            alive_0 = false;

#line 1092
        }

#line 1092
        if(alive_0)
        {

            uint _S298 = restirBase_0(pixel_8, kernelContext_44->params_0[int(6)] & 1U);

#line 1095
            k_5 = 0U;
            for(;;)
            {

#line 1096
                if(k_5 < 3U)
                {
                }
                else
                {

#line 1096
                    break;
                }
                *(kernelContext_44->restir_0+(_S298 + 16U + k_5)) = hit_1[k_5];
                *(kernelContext_44->restir_0+(_S298 + 19U + k_5)) = ng_0[k_5];

#line 1096
                k_5 = k_5 + 1U;

#line 1096
            }

#line 1101
            *(kernelContext_44->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1092
        }

#line 1106
        float _S299 = 1.0f - b1_0 - b2_0;

#line 1106
        float3 _S300 = vertexNormal_0(kernelContext_44->indices_0[tri_1] + vo_1, kernelContext_44);

#line 1106
        float3 _S301 = float3(_S299)  * _S300;

#line 1106
        float3 _S302 = vertexNormal_0(kernelContext_44->indices_0[_S282] + vo_1, kernelContext_44);

#line 1106
        float3 _S303 = _S301 + float3(b1_0)  * _S302;

#line 1106
        float3 _S304 = vertexNormal_0(kernelContext_44->indices_0[_S285] + vo_1, kernelContext_44);

#line 1106
        float3 nsObj_0 = _S303 + float3(b2_0)  * _S304;

#line 1106
        float3 ns_0;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1108
            float3 _S305 = transformNormal_0(_S279, nsObj_0, kernelContext_44);

            float3 ns_1 = normalize(_S305);
            if((dot(ns_1, nOut_0)) < 0.0f)
            {

#line 1111
                ns_0 = - ns_1;

#line 1111
            }
            else
            {

#line 1111
                ns_0 = ns_1;

#line 1111
            }

#line 1108
        }
        else
        {

#line 1108
            ns_0 = nOut_0;

#line 1108
        }

#line 1108
        float3 _S306;

#line 1114
        if(outside_1)
        {

#line 1114
            _S306 = ns_0;

#line 1114
        }
        else
        {

#line 1114
            _S306 = - ns_0;

#line 1114
        }

        uint mi_1 = kernelContext_44->instances_0[inst_3 + 2U] * 24U;
        float3 albedo_1 = float3(kernelContext_44->materials_0[mi_1], kernelContext_44->materials_0[mi_1 + 1U], kernelContext_44->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_44->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_44->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_44->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_44->materials_0[mi_1 + 13U]);
        float2 _S307 = float2(1.0f) ;
        float3 _S308 = float3(1.0f) ;

#line 1124
        float3 albedo_2;

#line 1124
        float3 texEmission_0;

#line 1124
        float3 n_9;

#line 1124
        float3 n_10;

#line 1124
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[tri_1] + vo_1)], kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S309 = float2(kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S282] + vo_1)], kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S282] + vo_1) + 1U]) - uv0_1;

#line 1130
            float2 _S310 = float2(kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S285] + vo_1)], kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S285] + vo_1) + 1U]) - uv0_1;

#line 1130
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S309 + float2(b2_0)  * _S310;


            float _S311 = _S309.x;

#line 1133
            float _S312 = _S310.y;

#line 1133
            float _S313 = _S311 * _S312;

#line 1133
            float _S314 = _S309.y;

#line 1133
            float _S315 = _S310.x;

#line 1133
            float uvPerWorld_0 = sqrt(abs(_S313 - _S314 * _S315) / max(length(_S290), 9.99999968265522539e-21f));
            float _S316 = st_2->pathLen_0;

#line 1134
            float _S317 = pf_0(27U, kernelContext_44);

#line 1134
            float footprint_1 = _S316 * _S317 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1135
                float3 _S318 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_44);

#line 1135
                albedo_2 = albedo_1 * _S318;

#line 1135
            }
            else
            {

#line 1135
                albedo_2 = albedo_1;

#line 1135
            }

            if(texMR_0 > 0U)
            {

#line 1137
                float3 _S319 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_44);

#line 1137
                texRM_0 = _S319.yz;

#line 1137
            }
            else
            {

#line 1137
                texRM_0 = _S307;

#line 1137
            }

            if(texEm_0 > 0U)
            {

#line 1139
                float3 _S320 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_44);

#line 1139
                texEmission_0 = _S320;

#line 1139
            }
            else
            {

#line 1139
                texEmission_0 = _S308;

#line 1139
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S313 - _S315 * _S314;

#line 1144
                float3 _S321 = float3(det_0) ;
                float3 dPdu_0 = (_S288 * float3(_S312)  - _S289 * float3(_S314) ) / _S321;
                float3 dPdv_0 = (_S289 * float3(_S311)  - _S288 * float3(_S315) ) / _S321;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1148
                    _S262 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1148
                }
                else
                {

#line 1148
                    _S262 = false;

#line 1148
                }

#line 1148
                if(_S262)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1152
                        n_9 = - bt_0;

#line 1152
                    }
                    else
                    {

#line 1152
                        n_9 = bt_0;

#line 1152
                    }

#line 1152
                    float3 _S322 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_44);

                    float3 nt_0 = _S322 * float3(2.0f)  - float3(1.0f) ;
                    uint _S323 = mi_1 + 14U;

#line 1155
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_44->materials_0[_S323]))  * tg_1 + float3((nt_0.y * kernelContext_44->materials_0[_S323]))  * n_9 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1156
                        n_10 = ns_2;

#line 1156
                    }
                    else
                    {

#line 1156
                        n_10 = - ns_2;

#line 1156
                    }

#line 1156
                    n_9 = n_10;

#line 1148
                }
                else
                {

#line 1148
                    n_9 = _S306;

#line 1148
                }

#line 1141
            }
            else
            {

#line 1141
                n_9 = _S306;

#line 1141
            }

#line 1125
        }
        else
        {

#line 1125
            n_9 = _S306;

#line 1125
            texEmission_0 = _S308;

#line 1125
            texRM_0 = _S307;

#line 1125
            albedo_2 = albedo_1;

#line 1125
        }

#line 1162
        float woN_0 = dot(n_9, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1163
            n_10 = normalize(n_9 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1163
        }
        else
        {

#line 1163
            n_10 = n_9;

#line 1163
        }


        float3 _S324 = float3(kernelContext_44->materials_0[mi_1 + 3U], kernelContext_44->materials_0[mi_1 + 4U], kernelContext_44->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1168
            uint _S325 = emitMask_0(_S277, kernelContext_44);

#line 1168
            uint _S326 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_44);

#line 1168
            _S262 = (_S325 & _S326) == 0U;

#line 1168
        }
        else
        {

#line 1168
            _S262 = false;

#line 1168
        }

#line 1168
        float3 le_1;

#line 1168
        if(_S262)
        {

#line 1168
            le_1 = float3(0.0f) ;

#line 1168
        }
        else
        {

#line 1168
            le_1 = _S324;

#line 1168
        }

#line 1168
        bool _S327;

#line 1168
        bool _S328;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_44->instances_0[inst_3 + 3U];
            if(st_2->misPrev_0)
            {

#line 1174
                _S327 = eb_0 != 0U;

#line 1174
            }
            else
            {

#line 1174
                _S327 = false;

#line 1174
            }

#line 1174
            if(_S327)
            {
                uint e_2 = (eb_0 - 1U + _S278) * 16U;
                float _S329 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1178
                    _S328 = _S297;

#line 1178
                }
                else
                {

#line 1178
                    _S328 = false;

#line 1178
                }

#line 1178
                if(_S328)
                {

#line 1178
                    wB_0 = 1.0f;

#line 1178
                }
                else
                {

#line 1178
                    wB_0 = 1.0f - _S274;

#line 1178
                }

#line 1178
                float pl_1 = wB_0 * kernelContext_44->emitters_0[e_2 + 13U] * _S291 * _S291 / (kernelContext_44->emitters_0[e_2 + 12U] * _S329);

#line 1178
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1174
            }
            else
            {

#line 1174
                wB_0 = 1.0f;

#line 1174
            }

#line 1181
            float3 _S330 = thr_1 * le_1 * float3(wB_0) ;

#line 1181
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S330, kernelContext_44);
            if(_S297)
            {

#line 1182
                _S328 = st_2->gi_0;

#line 1182
            }
            else
            {

#line 1182
                _S328 = false;

#line 1182
            }

#line 1182
            if(_S328)
            {


                uint _S331 = restirScratch_0(pixel_8) + 18U;

#line 1186
                k_5 = 0U;
                for(;;)
                {

#line 1187
                    if(k_5 < 3U)
                    {
                    }
                    else
                    {

#line 1187
                        break;
                    }

#line 1188
                    float device* _S332 = kernelContext_44->restir_0+(_S331 + k_5);

#line 1188
                    *_S332 = *_S332 + _S330[k_5];

#line 1187
                    k_5 = k_5 + 1U;

#line 1187
                }

#line 1182
            }

#line 1170
        }

#line 1191
        float metallic_1 = kernelContext_44->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_44->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_44->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_44->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_44->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1196
            _S327 = transmission_2 > 0.0f;

#line 1196
        }
        else
        {

#line 1196
            _S327 = false;

#line 1196
        }

#line 1196
        float eta_2;

#line 1196
        float _S333;

#line 1196
        float3 thr_2;

#line 1196
        if(_S327)
        {


            if(chan_2 < int(0))
            {
                float _S334 = Rng_next_0(&rng_4);

#line 1202
                int _S335 = min(int(_S334 * 3.0f), int(2));
                if(_S335 == int(0))
                {

#line 1203
                    wB_0 = 1.0f;

#line 1203
                }
                else
                {

#line 1203
                    wB_0 = 0.0f;

#line 1203
                }

#line 1203
                if(_S335 == int(1))
                {

#line 1203
                    eta_2 = 1.0f;

#line 1203
                }
                else
                {

#line 1203
                    eta_2 = 0.0f;

#line 1203
                }

#line 1203
                if(_S335 == int(2))
                {

#line 1203
                    _S333 = 1.0f;

#line 1203
                }
                else
                {

#line 1203
                    _S333 = 0.0f;

#line 1203
                }

#line 1203
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S333));

#line 1203
                chan_1 = _S335;

#line 1203
                thr_2 = thr_3;

#line 1200
            }
            else
            {

#line 1200
                chan_1 = chan_2;

#line 1200
                thr_2 = thr_1;

#line 1200
            }

#line 1200
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1196
        }
        else
        {

#line 1196
            wB_0 = ior_2;

#line 1196
            chan_1 = chan_2;

#line 1196
            thr_2 = thr_1;

#line 1196
        }

#line 1209
        if(_S297)
        {

#line 1209
            _S328 = st_2->gi_0;

#line 1209
        }
        else
        {

#line 1209
            _S328 = false;

#line 1209
        }

#line 1209
        bool _S336;

#line 1209
        if(_S328)
        {

#line 1209
            _S336 = transmission_2 > 0.0f;

#line 1209
        }
        else
        {

#line 1209
            _S336 = false;

#line 1209
        }

#line 1209
        if(_S336)
        {

#line 1210
            *(kernelContext_44->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1209
        }

        float _S337 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1212
            eta_2 = wB_0;

#line 1212
        }
        else
        {

#line 1212
            eta_2 = 1.0f / wB_0;

#line 1212
        }

        thread float3 T_2;

#line 1214
        thread float3 B_2;
        basis_0(n_10, &T_2, &B_2);
        float _S338 = max(dot(wo_1, n_10), 9.9999997473787516e-05f);

#line 1216
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S338);
        float fSel_1 = fresnelDielectric_0(_S338, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S337;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1228
        bool _S339;
        if(kernelContext_44->params_0[int(29)] != 0U)
        {

#line 1229
            _S339 = transmission_2 > 0.0f;

#line 1229
        }
        else
        {

#line 1229
            _S339 = false;

#line 1229
        }

#line 1229
        bool _S340;

#line 1229
        if(_S339)
        {

#line 1229
            _S340 = rough_1 > 0.0f;

#line 1229
        }
        else
        {

#line 1229
            _S340 = false;

#line 1229
        }

#line 1229
        if(_S340)
        {

#line 1229
            float _S341 = dielectricAlbedo_0(_S338, rough_1, wB_0, outside_1, kernelContext_44);
            (&surf_3)->tComp_0 = 1.0f / max(_S341, 0.10000000149011612f);

#line 1229
        }


        if(outside_1)
        {

#line 1232
            _S333 = kernelContext_44->materials_0[mi_1 + 15U];

#line 1232
        }
        else
        {

#line 1232
            _S333 = 0.0f;

#line 1232
        }

#line 1232
        (&surf_3)->coat_0 = _S333;
        uint _S342 = mi_1 + 16U;

#line 1233
        (&surf_3)->coatAlpha_0 = max(kernelContext_44->materials_0[_S342] * kernelContext_44->materials_0[_S342], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S338, 1.5f);
        (&surf_3)->coatP_0 = _S333 * coatF_0;

#line 1235
        float3 _S343;
        if(outside_1)
        {

#line 1236
            _S343 = float3(kernelContext_44->materials_0[mi_1 + 18U], kernelContext_44->materials_0[mi_1 + 19U], kernelContext_44->materials_0[mi_1 + 20U]);

#line 1236
        }
        else
        {

#line 1236
            _S343 = float3(0.0f) ;

#line 1236
        }

#line 1236
        (&surf_3)->sheenColor_0 = _S343;
        float _S344 = max(_S343.x, max(_S343.y, _S343.z));
        float _S345 = max(kernelContext_44->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S345 * _S345;

#line 1239
        float _S346;
        if(_S344 > 0.0f)
        {

#line 1240
            float _S347 = sheenAlbedo_0(_S338, _S345, kernelContext_44);

#line 1240
            _S346 = _S344 * _S347;

#line 1240
        }
        else
        {

#line 1240
            _S346 = 0.0f;

#line 1240
        }

#line 1240
        (&surf_3)->sheenP_0 = _S346;

#line 1240
        bool _S348;



        if(nrcCompiled_0)
        {

#line 1244
            _S348 = kernelContext_44->params_0[int(44)] != 0U;

#line 1244
        }
        else
        {

#line 1244
            _S348 = false;

#line 1244
        }

#line 1244
        bool _S349;

#line 1244
        if(_S348)
        {

#line 1244
            _S349 = _S297;

#line 1244
        }
        else
        {

#line 1244
            _S349 = false;

#line 1244
        }

#line 1244
        bool _S350;

#line 1244
        if(_S349)
        {

#line 1244
            _S350 = cls_4 == 0U;

#line 1244
        }
        else
        {

#line 1244
            _S350 = false;

#line 1244
        }

#line 1244
        bool _S351;

#line 1244
        if(_S350)
        {

#line 1244
            _S351 = !st_2->gi_0;

#line 1244
        }
        else
        {

#line 1244
            _S351 = false;

#line 1244
        }

#line 1244
        bool _S352;

#line 1244
        if(_S351)
        {

#line 1244
            bool _S353 = nrcFallback_0(pixel_8, kernelContext_44);

#line 1244
            _S352 = !_S353;

#line 1244
        }
        else
        {

#line 1244
            _S352 = false;

#line 1244
        }

#line 1244
        bool _S354;
        if(_S352)
        {

#line 1245
            _S354 = metallic_1 == 0.0f;

#line 1245
        }
        else
        {

#line 1245
            _S354 = false;

#line 1245
        }

#line 1245
        bool _S355;

#line 1245
        if(_S354)
        {

#line 1245
            _S355 = transmission_2 == 0.0f;

#line 1245
        }
        else
        {

#line 1245
            _S355 = false;

#line 1245
        }

#line 1245
        bool _S356;

#line 1245
        if(_S355)
        {

#line 1245
            _S356 = ((&surf_3)->coat_0) == 0.0f;

#line 1245
        }
        else
        {

#line 1245
            _S356 = false;

#line 1245
        }

#line 1245
        bool nrcCut_0;

#line 1245
        if(_S356)
        {

#line 1245
            nrcCut_0 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1245
        }
        else
        {

#line 1245
            nrcCut_0 = false;

#line 1245
        }

#line 1245
        k_5 = 0U;



        for(;;)
        {

#line 1249
            if(k_5 < _S273)
            {
            }
            else
            {

#line 1249
                break;
            }
            uint o_7 = k_5 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_44->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_44->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_44->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_44->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1256
                if(_S272)
                {

#line 1256
                    _S265 = depth_6 == 0U;

#line 1256
                }
                else
                {

#line 1256
                    _S265 = false;

#line 1256
                }

#line 1256
                _S265 = !_S265;

#line 1256
            }
            else
            {

#line 1256
                _S265 = false;

#line 1256
            }

#line 1256
            if(_S265)
            {

#line 1257
                k_5 = k_5 + 1U;

#line 1249
                continue;
            }

#line 1259
            uint _S357 = kernelContext_44->lights_0[o_7 + 14U];

#line 1259
            uint _S358 = recvMask_0(_S277, kernelContext_44);

#line 1259
            if((_S357 & _S358) == 0U)
            {

#line 1260
                k_5 = k_5 + 1U;

#line 1249
                continue;
            }

#line 1264
            if(kernelContext_44->lights_0[o_7] == 1U)
            {

#line 1264
                _S266 = true;

#line 1264
            }
            else
            {

#line 1264
                _S266 = virt_0;

#line 1264
            }

#line 1264
            if(_S266)
            {

#line 1264
                wi_6 = - normalize(vec_0);

#line 1264
                dist_4 = 1.00000001504746622e+30f;

#line 1264
                li_0 = col_0;

#line 1264
            }
            else
            {

#line 1272
                float3 toL_1 = vec_0 - p_11;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S359 = o_7 + 15U;

#line 1277
                if(kernelContext_44->lights_0[_S359] != 0U)
                {

#line 1277
                    float _S360 = iesFactor_0(kernelContext_44->lights_0[_S359] - 1U, - wi_7, kernelContext_44);

#line 1277
                    wi_6 = li_1 * float3(_S360) ;

#line 1277
                }
                else
                {

#line 1277
                    wi_6 = li_1;

#line 1277
                }

                if(kernelContext_44->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_44->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_44->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_44->lights_0[o_7 + 12U]))));

#line 1282
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1279
                }
                else
                {

#line 1279
                    li_0 = wi_6;

#line 1279
                }

#line 1279
                wi_6 = wi_7;

#line 1279
                dist_4 = dist_5;

#line 1264
            }

#line 1286
            float c_11 = dot(n_10, wi_6);
            if(c_11 > 0.0f)
            {

#line 1287
                bool _S361 = occluded_0(p_11, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_44);


                if(_S272)
                {

#line 1290
                    track_0 = depth_6 == 0U;

#line 1290
                }
                else
                {

#line 1290
                    track_0 = false;

#line 1290
                }
                bool _S362 = !_S361;

#line 1291
                if(_S362)
                {

#line 1291
                    chooseEnv_0 = true;

#line 1291
                }
                else
                {

#line 1291
                    chooseEnv_0 = track_0;

#line 1291
                }

#line 1291
                if(chooseEnv_0)
                {
                    float3 _S363 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_11);

#line 1293
                    thread Surface_0 _S364 = surf_3;

#line 1293
                    Lobes_0 _S365 = evalLobes_0(&_S364, woL_6, _S363, kernelContext_44);
                    float3 cd_1 = thr_2 * _S365.diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * _S365.specular_1 * li_0;
                    if(_S362)
                    {

#line 1296
                        _S267 = !virt_0;

#line 1296
                    }
                    else
                    {

#line 1296
                        _S267 = false;

#line 1296
                    }

#line 1296
                    if(_S267)
                    {

#line 1296
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, thr_2 * (_S365.diffuse_0 + _S365.specular_1) * li_0, cd_1, cs_1, kernelContext_44);

#line 1296
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1300
                            vv_0 = 0.0f;

#line 1300
                        }
                        else
                        {

#line 1300
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1300
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S361)
                        {

#line 1302
                            us_0 = 0.0f;

#line 1302
                        }
                        else
                        {

#line 1302
                            us_0 = vv_0;

#line 1302
                        }

#line 1302
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S366 = kernelContext_44->lights_0[o_7 + 13U];

#line 1303
                        float3 _S367 = float3(c_11) ;

#line 1303
                        float3 _S368 = cd_1 / _S367;

#line 1303
                        float3 _S369 = cs_1 / _S367;

#line 1303
                        if(_S361)
                        {

#line 1303
                            _S263 = 0.0f;

#line 1303
                        }
                        else
                        {

#line 1303
                            _S263 = 1.0f;

#line 1303
                        }

#line 1303
                        if(_S361)
                        {

#line 1303
                            _S264 = 0.0f;

#line 1303
                        }
                        else
                        {

#line 1303
                            _S264 = c_11;

#line 1303
                        }

#line 1303
                        addSlot_0(pixel_8, _S366, _S368, _S369, wi_6, _S263, _S264, kernelContext_44);

#line 1298
                    }

#line 1291
                }

#line 1287
            }

#line 1249
            k_5 = k_5 + 1U;

#line 1249
        }

#line 1312
        if(restirCompiled_0)
        {

#line 1312
            _S265 = depth_6 == 0U;

#line 1312
        }
        else
        {

#line 1312
            _S265 = false;

#line 1312
        }

#line 1312
        if(_S265)
        {

#line 1312
            _S266 = kernelContext_44->params_0[int(36)] != 0U;

#line 1312
        }
        else
        {

#line 1312
            _S266 = false;

#line 1312
        }

#line 1312
        bool suits_0;

#line 1312
        bool ok_0;

#line 1312
        bool reDI_0;

#line 1312
        bool refracted_0;

#line 1312
        if(_S266)
        {

#line 1312
            float _S370 = pf_0(3U, kernelContext_44);

            if(_S370 == 0.0f)
            {

#line 1314
                chooseEnv_0 = transmission_2 == 0.0f;

#line 1314
            }
            else
            {

#line 1314
                chooseEnv_0 = false;

#line 1314
            }

#line 1314
            if(chooseEnv_0)
            {

#line 1314
                _S267 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1314
            }
            else
            {

#line 1314
                _S267 = false;

#line 1314
            }
            if(_S267)
            {

#line 1315
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1315
                    suits_0 = true;

#line 1315
                }
                else
                {

#line 1315
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1315
                }

#line 1315
            }
            else
            {

#line 1315
                suits_0 = false;

#line 1315
            }
            if(suits_0)
            {

#line 1316
                ok_0 = (kernelContext_44->params_0[int(36)] & 1U) != 0U;

#line 1316
            }
            else
            {

#line 1316
                ok_0 = false;

#line 1316
            }

#line 1316
            if(ok_0)
            {

#line 1316
                reDI_0 = emitterCount_0 > 0U;

#line 1316
            }
            else
            {

#line 1316
                reDI_0 = false;

#line 1316
            }

            if(suits_0)
            {

#line 1318
                refracted_0 = (kernelContext_44->params_0[int(36)] & 2U) != 0U;

#line 1318
            }
            else
            {

#line 1318
                refracted_0 = false;

#line 1318
            }

#line 1318
            if(refracted_0)
            {

#line 1318
                track_0 = !_S272;

#line 1318
            }
            else
            {

#line 1318
                track_0 = false;

#line 1318
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 1321
                restirGbuffer_0(pixel_8, p_11, n_10, kernelContext_44);


                if(track_0)
                {

#line 1324
                    thread Surface_0 _S371 = surf_3;

#line 1324
                    restirGIPrepare_0(pixel_8, p_11, n_10, _S291, &_S371, T_2, B_2, woL_6, &rng_4, kernelContext_44);

#line 1324
                }

#line 1321
            }
            else
            {

#line 1321
                restirClear_0(pixel_8, kernelContext_44);

#line 1321
            }

#line 1312
        }
        else
        {

#line 1312
            reDI_0 = false;

#line 1312
        }

#line 1330
        if(reDI_0)
        {

#line 1330
            uint _S372 = recvMask_0(_S277, kernelContext_44);

#line 1330
            thread Surface_0 _S373 = surf_3;

#line 1330
            RestirPick_0 _S374 = restirDI_0(pixel_8, _S372, p_11, n_10, _S291, &_S373, T_2, B_2, woL_6, &rng_4, kernelContext_44);


            if(_S374.valid_0)
            {


                uint _S375 = _S374.e_1 - 1U;

#line 1337
                uint _S376 = recvMask_0(_S277, kernelContext_44);

#line 1335
                thread float3 wi_8;

#line 1335
                thread float3 g_4;
                thread float dist_6;

#line 1336
                thread float cosi_5;

#line 1336
                thread float plsa_5;

#line 1336
                bool _S377 = restirLight_0(_S375, _S376, _S374.x_6, p_11, n_10, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_44);


                bool _S378 = !_S374.occ_0;

#line 1339
                if(_S378)
                {

#line 1339
                    chooseEnv_0 = true;

#line 1339
                }
                else
                {

#line 1339
                    chooseEnv_0 = _S272;

#line 1339
                }

#line 1339
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1341
                    thread Surface_0 _S379 = surf_3;

#line 1341
                    float _S380 = restirMis_0(&_S379, woL_6, wiL_6, plsa_5);

#line 1341
                    thread Surface_0 _S381 = surf_3;

#line 1341
                    Lobes_0 _S382 = evalLobes_0(&_S381, woL_6, wiL_6, kernelContext_44);

#line 1341
                    float3 _S383 = float3((_S380 * _S374.W_0)) ;


                    float3 cd_2 = thr_2 * _S382.diffuse_0 * g_4 * _S383;
                    float3 cs_2 = thr_2 * _S382.specular_1 * g_4 * _S383;
                    if(_S378)
                    {

#line 1346
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_44);

#line 1346
                    }

                    if(_S272)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S374.occ_0)
                        {

#line 1352
                            dist_4 = 0.0f;

#line 1352
                        }
                        else
                        {

#line 1352
                            dist_4 = vv_1;

#line 1352
                        }

#line 1352
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S384 = cd_2 / float3(cosi_5) ;

#line 1353
                        float3 _S385 = cs_2 / float3(cosi_5) ;

#line 1353
                        float3 _S386 = wi_8;

#line 1353
                        if(_S374.occ_0)
                        {

#line 1353
                            vv_0 = 0.0f;

#line 1353
                        }
                        else
                        {

#line 1353
                            vv_0 = 1.0f;

#line 1353
                        }

#line 1353
                        if(_S374.occ_0)
                        {

#line 1353
                            us_0 = 0.0f;

#line 1353
                        }
                        else
                        {

#line 1353
                            us_0 = cosi_5;

#line 1353
                        }

#line 1353
                        addSlot_0(pixel_8, 3U, _S384, _S385, _S386, vv_0, us_0, kernelContext_44);

#line 1348
                    }

#line 1339
                }

#line 1333
            }

#line 1330
        }

#line 1360
        float chooseLight_0 = Rng_next_0(&rng_4);
        if(reDI_0)
        {

#line 1361
            if(hasEnv_0)
            {

#line 1361
                dist_4 = 1.0f;

#line 1361
            }
            else
            {

#line 1361
                dist_4 = 0.0f;

#line 1361
            }

#line 1361
        }
        else
        {

#line 1361
            dist_4 = _S274;

#line 1361
        }
        if(hasEnv_0)
        {

#line 1362
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1362
        }
        else
        {

#line 1362
            chooseEnv_0 = false;

#line 1362
        }
        if(emitterCount_0 > 0U)
        {

#line 1363
            _S267 = !chooseEnv_0;

#line 1363
        }
        else
        {

#line 1363
            _S267 = false;

#line 1363
        }

#line 1363
        if(_S267)
        {

#line 1363
            suits_0 = !reDI_0;

#line 1363
        }
        else
        {

#line 1363
            suits_0 = false;

#line 1363
        }

#line 1363
        if(suits_0)
        {
            float ue_1 = Rng_next_0(&rng_4);
            float ua_1 = Rng_next_0(&rng_4);
            float ub_1 = Rng_next_0(&rng_4);

            uint e_3 = sampleAlias_0(kernelContext_44->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_7 = float3(kernelContext_44->emitters_0[e_3], kernelContext_44->emitters_0[e_3 + 1U], kernelContext_44->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_44->emitters_0[e_3 + 3U], kernelContext_44->emitters_0[e_3 + 4U], kernelContext_44->emitters_0[e_3 + 5U]);
            float3 c_12 = float3(kernelContext_44->emitters_0[e_3 + 6U], kernelContext_44->emitters_0[e_3 + 7U], kernelContext_44->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_7 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_12 * float3((su_1 * ub_1))  - p_11;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_7, c_12 - a_7)), wi_9));
            float cosi_6 = dot(n_10, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1381
                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1381
            }
            else
            {

#line 1381
                ok_0 = false;

#line 1381
            }

#line 1381
            if(ok_0)
            {

#line 1381
                uint _S387 = (as_type<uint>((kernelContext_44->emitters_0[e_3 + 14U])));

#line 1381
                uint _S388 = recvMask_0(_S277, kernelContext_44);

#line 1381
                refracted_0 = (_S387 & _S388) != 0U;

#line 1381
            }
            else
            {

#line 1381
                refracted_0 = false;

#line 1381
            }

#line 1381
            if(refracted_0)
            {

#line 1381
                bool _S389 = occluded_0(p_11, wi_9, dist_7 * 0.99900001287460327f, kernelContext_44);


                if(_S272)
                {

#line 1384
                    track_0 = depth_6 == 0U;

#line 1384
                }
                else
                {

#line 1384
                    track_0 = false;

#line 1384
                }
                bool _S390 = !_S389;

#line 1385
                bool _S391;

#line 1385
                if(_S390)
                {

#line 1385
                    _S391 = true;

#line 1385
                }
                else
                {

#line 1385
                    _S391 = track_0;

#line 1385
                }

#line 1385
                if(_S391)
                {
                    float pl_2 = (1.0f - _S274) * kernelContext_44->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_44->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1388
                    thread Surface_0 _S392 = surf_3;

#line 1388
                    float _S393 = reflectivePdf_0(&_S392, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1390
                        vv_0 = 1.0f;

#line 1390
                    }
                    else
                    {

#line 1390
                        float _S394 = pl_2 * pl_2;

#line 1390
                        vv_0 = _S394 / (_S394 + _S393 * _S393);

#line 1390
                    }
                    float3 le_2 = float3(kernelContext_44->emitters_0[e_3 + 9U], kernelContext_44->emitters_0[e_3 + 10U], kernelContext_44->emitters_0[e_3 + 11U]);

#line 1391
                    thread Surface_0 _S395 = surf_3;

#line 1391
                    Lobes_0 _S396 = evalLobes_0(&_S395, woL_6, wiL_7, kernelContext_44);

#line 1391
                    float3 _S397 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S396.diffuse_0 * le_2 / _S397 * float3(vv_0) ;
                    float3 cs_3 = thr_2 * _S396.specular_1 * le_2 / _S397 * float3(vv_0) ;
                    if(_S390)
                    {

#line 1395
                        thread Surface_0 _S398 = surf_3;

#line 1395
                        float3 _S399 = evalReflective_0(&_S398, woL_6, wiL_7, kernelContext_44);

#line 1395
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, thr_2 * _S399 * le_2 / _S397 * float3(vv_0) , cd_3, cs_3, kernelContext_44);

#line 1395
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S389)
                        {

#line 1401
                            us_0 = 0.0f;

#line 1401
                        }
                        else
                        {

#line 1401
                            us_0 = vv_2;

#line 1401
                        }

#line 1401
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 1401
                        float3 _S400 = float3(cosi_6) ;
                        float3 _S401 = cd_3 / _S400;

#line 1402
                        float3 _S402 = cs_3 / _S400;

#line 1402
                        if(_S389)
                        {

#line 1402
                            _S263 = 0.0f;

#line 1402
                        }
                        else
                        {

#line 1402
                            _S263 = 1.0f;

#line 1402
                        }

#line 1402
                        if(_S389)
                        {

#line 1402
                            _S264 = 0.0f;

#line 1402
                        }
                        else
                        {

#line 1402
                            _S264 = cosi_6;

#line 1402
                        }

#line 1402
                        addSlot_0(pixel_8, 3U, _S401, _S402, wi_9, _S263, _S264, kernelContext_44);

#line 1397
                    }

#line 1385
                }

#line 1381
            }

#line 1363
        }

#line 1408
        if(chooseEnv_0)
        {
            float e1_0 = Rng_next_0(&rng_4);
            float e2_0 = Rng_next_0(&rng_4);
            float e3_1 = Rng_next_0(&rng_4);
            float e4_0 = Rng_next_0(&rng_4);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1415
            float3 _S403 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_44);

            float cosi_7 = dot(n_10, _S403);
            if(pdfE_0 > 0.0f)
            {

#line 1418
                ok_0 = cosi_7 > 0.0f;

#line 1418
            }
            else
            {

#line 1418
                ok_0 = false;

#line 1418
            }

#line 1418
            if(ok_0)
            {

#line 1418
                bool _S404 = occluded_0(p_11, _S403, 1.00000001504746622e+30f, kernelContext_44);


                if(_S272)
                {

#line 1421
                    track_0 = depth_6 == 0U;

#line 1421
                }
                else
                {

#line 1421
                    track_0 = false;

#line 1421
                }
                bool _S405 = !_S404;

#line 1422
                if(_S405)
                {

#line 1422
                    refracted_0 = true;

#line 1422
                }
                else
                {

#line 1422
                    refracted_0 = track_0;

#line 1422
                }

#line 1422
                if(refracted_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S403, T_2), dot(_S403, B_2), cosi_7);

#line 1425
                    thread Surface_0 _S406 = surf_3;

#line 1425
                    float _S407 = reflectivePdf_0(&_S406, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1427
                        vv_0 = 1.0f;

#line 1427
                    }
                    else
                    {

#line 1427
                        float _S408 = pl_3 * pl_3;

#line 1427
                        vv_0 = _S408 / (_S408 + _S407 * _S407);

#line 1427
                    }

#line 1427
                    thread Surface_0 _S409 = surf_3;

#line 1427
                    Lobes_0 _S410 = evalLobes_0(&_S409, woL_6, wiL_8, kernelContext_44);

#line 1427
                    float3 _S411 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S410.diffuse_0 * leE_0 / _S411 * float3(vv_0) ;
                    float3 cs_4 = thr_2 * _S410.specular_1 * leE_0 / _S411 * float3(vv_0) ;
                    if(_S405)
                    {

#line 1431
                        thread Surface_0 _S412 = surf_3;

#line 1431
                        float3 _S413 = evalReflective_0(&_S412, woL_6, wiL_8, kernelContext_44);

#line 1431
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, thr_2 * _S413 * leE_0 / _S411 * float3(vv_0) , cd_4, cs_4, kernelContext_44);

#line 1431
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S404)
                        {

#line 1437
                            us_0 = 0.0f;

#line 1437
                        }
                        else
                        {

#line 1437
                            us_0 = vv_3;

#line 1437
                        }

#line 1437
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_44->params_0[int(41)] == 0U)
                        {

#line 1438
                            float3 _S414 = float3(cosi_7) ;
                            float3 _S415 = cd_4 / _S414;

#line 1439
                            float3 _S416 = cs_4 / _S414;

#line 1439
                            if(_S404)
                            {

#line 1439
                                _S263 = 0.0f;

#line 1439
                            }
                            else
                            {

#line 1439
                                _S263 = 1.0f;

#line 1439
                            }

#line 1439
                            if(_S404)
                            {

#line 1439
                                _S264 = 0.0f;

#line 1439
                            }
                            else
                            {

#line 1439
                                _S264 = cosi_7;

#line 1439
                            }

#line 1439
                            addSlot_0(pixel_8, 3U, _S415, _S416, _S403, _S263, _S264, kernelContext_44);

#line 1438
                        }

#line 1433
                    }

#line 1422
                }

#line 1418
            }

#line 1408
        }

#line 1445
        if(nrcCut_0)
        {

            float3 _S417 = thr_2 * albedo_2 * float3((1.0f - fSel_1)) ;

#line 1448
            float3 _S418 = nrcQuery_0(p_11, n_10, kernelContext_44);

#line 1448
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S417 * _S418, kernelContext_44);

#line 1448
            alive_0 = false;

#line 1448
            thr_1 = thr_2;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_4);
        float u1_3 = Rng_next_0(&rng_4);
        float u2_3 = Rng_next_0(&rng_4);
        float u3_1 = Rng_next_0(&rng_4);

#line 1464
        if(((&surf_3)->coat_0) > 0.0f)
        {

#line 1464
            float _S419 = Rng_next_0(&rng_4);

#line 1464
            vv_0 = _S419;

#line 1464
        }
        else
        {

#line 1464
            vv_0 = 1.0f;

#line 1464
        }
        if(((&surf_3)->sheenP_0) > 0.0f)
        {

#line 1465
            float _S420 = Rng_next_0(&rng_4);

#line 1465
            us_0 = _S420;

#line 1465
        }
        else
        {

#line 1465
            us_0 = 1.0f;

#line 1465
        }

#line 1465
        uint lobeCls_0;
        if(vv_0 < ((&surf_3)->coatP_0))
        {
            float3 h_6 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_6);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_6 - woL_6;
            float _S421 = wiL_9.z;
            float3 _S422 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S421, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1472
            ok_0 = _S421 > 0.0f;

#line 1472
            lobeCls_0 = 1U;

#line 1472
            refracted_0 = false;

#line 1472
            wi_6 = wiL_9;

#line 1472
            li_0 = _S422;

#line 1466
        }
        else
        {

#line 1474
            if(us_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S423 = wiL_10.z;

#line 1479
                float3 _S424 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S338, _S423, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S423 * (&surf_3)->sheenP_0)) ;

#line 1479
                ok_0 = true;

#line 1479
                lobeCls_0 = 1U;

#line 1479
                refracted_0 = false;

#line 1479
                wi_6 = wiL_10;

#line 1479
                li_0 = _S424;

#line 1474
            }
            else
            {

#line 1481
                if(lobe_0 < metallic_1)
                {
                    float3 h_7 = sampleVndf_0(woL_6, _S337, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_7);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_7 - woL_6;
                    float _S425 = wiL_11.z;

#line 1486
                    bool _S426 = _S425 > 0.0f;
                    float3 _S427 = schlick_0(albedo_2, woh_1);

#line 1487
                    thread Surface_0 _S428 = surf_3;

#line 1487
                    float3 _S429 = multiscatterFactor_0(&_S428, _S338, kernelContext_44);

#line 1487
                    float3 _S430 = _S427 * _S429 * float3(G1_0(max(_S425, 0.0f), _S337)) ;

#line 1487
                    ok_0 = _S426;

#line 1487
                    lobeCls_0 = 1U;

#line 1487
                    refracted_0 = false;

#line 1487
                    wi_6 = wiL_11;

#line 1487
                    li_0 = _S430;

#line 1481
                }
                else
                {

#line 1489
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_8 = sampleVndf_0(woL_6, _S337, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_8);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_8 - woL_6;
                            float _S431 = wiL_12.z;
                            float3 _S432 = float3((G1_0(max(_S431, 0.0f), _S337) * (&surf_3)->tComp_0)) ;

#line 1497
                            ok_0 = _S431 > 0.0f;

#line 1497
                            lobeCls_0 = 1U;

#line 1497
                            refracted_0 = false;

#line 1497
                            wi_6 = wiL_12;

#line 1497
                            li_0 = _S432;

#line 1493
                        }
                        else
                        {

#line 1501
                            float r_7 = 1.0f / eta_2;
                            float k_6 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1502
                            float3 _S433 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S433 + float3((r_7 * woh_2 - sqrt(max(k_6, 0.0f))))  * h_8;
                            float _S434 = wiL_13.z;

#line 1504
                            if(_S434 < 0.0f)
                            {

#line 1504
                                ok_0 = k_6 > 0.0f;

#line 1504
                            }
                            else
                            {

#line 1504
                                ok_0 = false;

#line 1504
                            }



                            float3 _S435 = albedo_2 * float3(G1_0(max(- _S434, 0.0f), _S337))  * _S433 * _S433 * float3((&surf_3)->tComp_0) ;

#line 1508
                            lobeCls_0 = 2U;

#line 1508
                            refracted_0 = true;

#line 1508
                            wi_6 = wiL_13;

#line 1508
                            li_0 = _S435;

#line 1493
                        }

#line 1489
                    }
                    else
                    {

#line 1511
                        if(u3_1 < fSel_1)
                        {
                            float3 h_9 = sampleVndf_0(woL_6, _S337, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_9);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_9 - woL_6;
                            float _S436 = wiL_14.z;
                            float3 _S437 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S436, 0.0f), _S337))) ;

#line 1517
                            ok_0 = _S436 > 0.0f;

#line 1517
                            lobeCls_0 = 1U;

#line 1517
                            wi_6 = wiL_14;

#line 1517
                            li_0 = _S437;

#line 1511
                        }
                        else
                        {

#line 1521
                            float3 _S438 = cosineLocal_0(u1_3, u2_3);

#line 1521
                            ok_0 = true;

#line 1521
                            lobeCls_0 = 0U;

#line 1521
                            wi_6 = _S438;

#line 1521
                            li_0 = albedo_2;

#line 1511
                        }

#line 1511
                        refracted_0 = false;

#line 1489
                    }

#line 1481
                }

#line 1474
            }

#line 1466
        }

#line 1525
        if(!ok_0)
        {

#line 1525
            alive_0 = false;

#line 1525
            thr_1 = thr_2;
            break;
        }

#line 1526
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 1527
            cls_5 = lobeCls_0;

#line 1527
        }
        else
        {

#line 1527
            cls_5 = cls_4;

#line 1527
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 1530
            _S263 = 0.0f;

#line 1530
        }
        else
        {

#line 1530
            thread Surface_0 _S439 = surf_3;

#line 1530
            float _S440 = reflectivePdf_0(&_S439, woL_6, wi_6);

#line 1530
            _S263 = _S440;

#line 1530
        }

#line 1530
        st_2->qPrev_0 = _S263;
        st_2->prevInst_0 = _S277 + 1U;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_10);

        float side_0 = dot(dir_2, ng_0);
        if(refracted_0)
        {

#line 1536
            track_0 = side_0 >= 0.0f;

#line 1536
        }
        else
        {

#line 1536
            track_0 = side_0 <= 0.0f;

#line 1536
        }

#line 1536
        if(track_0)
        {

#line 1536
            dir_1 = dir_2;

#line 1536
            cls_4 = cls_5;

#line 1536
            alive_0 = false;

#line 1536
            thr_1 = thr_2;
            break;
        }

#line 1538
        if(side_0 > 0.0f)
        {

#line 1538
            _S264 = 9.9999997473787516e-05f;

#line 1538
        }
        else
        {

#line 1538
            _S264 = -9.9999997473787516e-05f;

#line 1538
        }

#line 1538
        float3 _S441 = hit_1 + ng_0 * float3(_S264) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_6 >= (kernelContext_44->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S442 = Rng_next_0(&rng_4);

#line 1544
            if(_S442 > pr_0)
            {

#line 1544
                org_1 = _S441;

#line 1544
                dir_1 = dir_2;

#line 1544
                cls_4 = cls_5;

#line 1544
                alive_0 = false;

#line 1544
                thr_1 = thr_4;
                break;
            }

#line 1545
            thr_1 = thr_4 / float3(pr_0) ;

#line 1541
        }
        else
        {

#line 1541
            thr_1 = thr_4;

#line 1541
        }

#line 1026
        uint _S443 = once_0 + 1U;

#line 1026
        cls_4 = cls_5;

#line 1026
        dir_1 = dir_2;

#line 1026
        org_1 = _S441;

#line 1026
        chan_2 = chan_1;

#line 1026
        once_0 = _S443;

#line 1026
    }

#line 1549
    st_2->rng_0 = (&rng_4)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 1555
        _S262 = st_2->gi_0;

#line 1555
    }
    else
    {

#line 1555
        _S262 = false;

#line 1555
    }

#line 1555
    if(_S262)
    {

        uint so_1 = restirScratch_0(pixel_8);

#line 1558
        k_5 = 0U;
        for(;;)
        {

#line 1559
            if(k_5 < 3U)
            {
            }
            else
            {

#line 1559
                break;
            }
            *(kernelContext_44->restir_0+(so_1 + 15U + k_5)) = thr_1[k_5];
            *(kernelContext_44->restir_0+(so_1 + 18U + k_5)) = (&st_2->parts_0)->total_0[k_5];

#line 1559
            k_5 = k_5 + 1U;

#line 1559
        }

#line 1564
        *(kernelContext_44->restir_0+(so_1 + 21U)) = st_2->qPrev_0;

#line 1555
    }

#line 1566
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_12, float v_4, KernelContext_0 thread* kernelContext_45)
{

#line 27
    uint _S444 = pathCount_0(kernelContext_45);

#line 27
    *(kernelContext_45->state_0+(f_3 * _S444 + p_12)) = (as_type<uint>((v_4)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_13, float3 v_5, KernelContext_0 thread* kernelContext_46)
{

#line 29
    putF_0(f_4, p_13, v_5.x, kernelContext_46);

#line 29
    putF_0(f_4 + 1U, p_13, v_5.y, kernelContext_46);

#line 29
    putF_0(f_4 + 2U, p_13, v_5.z, kernelContext_46);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_14, uint p_14, KernelContext_0 thread* kernelContext_47)
{

#line 35
    uint _S445 = pathCount_0(kernelContext_47);

#line 35
    put3_0(0U, p_14, s_14->org_0, kernelContext_47);

#line 35
    put3_0(3U, p_14, s_14->dir_0, kernelContext_47);

#line 35
    put3_0(6U, p_14, s_14->thr_0, kernelContext_47);

#line 41
    *(kernelContext_47->state_0+(9U * _S445 + p_14)) = s_14->rng_0;
    uint device* _S446 = kernelContext_47->state_0+(10U * _S445 + p_14);

#line 42
    uint _S447 = (s_14->cls_0) | (uint(s_14->chan_0 + int(1)) << 2U);

#line 42
    uint _S448;

#line 42
    if(s_14->misPrev_0)
    {

#line 42
        _S448 = 16U;

#line 42
    }
    else
    {

#line 42
        _S448 = 0U;

#line 42
    }

#line 42
    uint _S449 = _S447 | _S448;

#line 42
    if(s_14->restir_1)
    {

#line 42
        _S448 = 32U;

#line 42
    }
    else
    {

#line 42
        _S448 = 0U;

#line 42
    }

#line 42
    uint _S450 = _S449 | _S448;

#line 42
    if(s_14->gi_0)
    {

#line 42
        _S448 = 64U;

#line 42
    }
    else
    {

#line 42
        _S448 = 0U;

#line 42
    }

#line 42
    *_S446 = (_S450 | _S448) | ((s_14->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_14, s_14->pathLen_0, kernelContext_47);

#line 42
    putF_0(12U, p_14, s_14->qPrev_0, kernelContext_47);

#line 42
    put3_0(13U, p_14, (&s_14->parts_0)->total_0, kernelContext_47);



    if(kernelContext_47->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_14, (&s_14->parts_0)->directDiffuse_0, kernelContext_47);

#line 46
        put3_0(19U, p_14, (&s_14->parts_0)->indirectDiffuse_0, kernelContext_47);

#line 46
        put3_0(22U, p_14, (&s_14->parts_0)->specular_0, kernelContext_47);

#line 46
        put3_0(25U, p_14, (&s_14->parts_0)->transmission_0, kernelContext_47);

#line 46
        put3_0(28U, p_14, (&s_14->parts_0)->emission_0, kernelContext_47);

#line 46
        putF_0(31U, p_14, s_14->visLit_0, kernelContext_47);

#line 46
        putF_0(32U, p_14, s_14->visTotal_0, kernelContext_47);

#line 46
    }

#line 56
    return;
}


#line 1590 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_48)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_48->params_0[int(6)] & 1U);
    uint so_2 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_48->restir_0+so_2);
    float m_1 = *(kernelContext_48->restir_0+(so_2 + 1U)) + 1.0f;
    float _S451 = *(kernelContext_48->restir_0+(so_2 + 2U));
    float3 _S452 = float3(*(kernelContext_48->restir_0+(so_2 + 3U)), *(kernelContext_48->restir_0+(so_2 + 4U)), *(kernelContext_48->restir_0+(so_2 + 5U)));
    float3 _S453 = float3(*(kernelContext_48->restir_0+(so_2 + 6U)), *(kernelContext_48->restir_0+(so_2 + 7U)), *(kernelContext_48->restir_0+(so_2 + 8U)));
    float3 _S454 = float3(*(kernelContext_48->restir_0+(so_2 + 9U)), *(kernelContext_48->restir_0+(so_2 + 10U)), *(kernelContext_48->restir_0+(so_2 + 11U)));
    float3 _S455 = float3(*(kernelContext_48->restir_0+(so_2 + 12U)), *(kernelContext_48->restir_0+(so_2 + 13U)), *(kernelContext_48->restir_0+(so_2 + 14U)));
    float _S456 = *(kernelContext_48->restir_0+(so_2 + 15U));

#line 1601
    float _S457 = *(kernelContext_48->restir_0+(so_2 + 16U));

#line 1601
    float _S458 = *(kernelContext_48->restir_0+(so_2 + 17U));
    float3 d0_0 = float3(*(kernelContext_48->restir_0+(so_2 + 18U)), *(kernelContext_48->restir_0+(so_2 + 19U)), *(kernelContext_48->restir_0+(so_2 + 20U)));
    float qPrev_1 = *(kernelContext_48->restir_0+(so_2 + 21U));

#line 1603
    bool own_0;
    if((as_type<uint>((*(kernelContext_48->restir_0+(so_2 + 22U))))) != 0U)
    {

#line 1604
        own_0 = qPrev_1 > 0.0f;

#line 1604
    }
    else
    {

#line 1604
        own_0 = false;

#line 1604
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 1605
    float pSel_2;

#line 1605
    float wsum_6;

#line 1605
    float W_1;

#line 1605
    float3 cSel_2;

#line 1605
    float3 xSel_2;

#line 1605
    float3 nSel_2;

#line 1605
    float3 lSel_2;

#line 1605
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_8;
            (&r_8)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_48->params_0[int(6)] * 2246822507U + 4660U + kernelContext_48->params_0[int(43)] * 1759714724U)));
            float _S459 = Rng_next_0(&r_8);

#line 1617
            if((_S459 * wsum_7) < wOwn_0)
            {


                float3 _S460 = float3(*(kernelContext_48->restir_0+(co_3 + 16U)), *(kernelContext_48->restir_0+(co_3 + 17U)), *(kernelContext_48->restir_0+(co_3 + 18U)));
                float3 _S461 = float3(*(kernelContext_48->restir_0+(co_3 + 19U)), *(kernelContext_48->restir_0+(co_3 + 20U)), *(kernelContext_48->restir_0+(co_3 + 21U)));
                if(_S456 > 9.99999997475242708e-07f)
                {

#line 1623
                    pSel_2 = giTotal_0.x / _S456;

#line 1623
                }
                else
                {

#line 1623
                    pSel_2 = 0.0f;

#line 1623
                }

#line 1623
                if(_S457 > 9.99999997475242708e-07f)
                {

#line 1623
                    wsum_6 = giTotal_0.y / _S457;

#line 1623
                }
                else
                {

#line 1623
                    wsum_6 = 0.0f;

#line 1623
                }

#line 1623
                if(_S458 > 9.99999997475242708e-07f)
                {

#line 1623
                    W_1 = giTotal_0.z / _S458;

#line 1623
                }
                else
                {

#line 1623
                    W_1 = 0.0f;

#line 1623
                }

#line 1623
                float3 _S462 = float3(pSel_2, wsum_6, W_1);

#line 1623
                pSel_2 = pOwn_0;

#line 1623
                cSel_2 = cOwn_0;

#line 1623
                xSel_2 = _S460;

#line 1623
                nSel_2 = _S461;

#line 1623
                lSel_2 = _S462;

#line 1617
            }
            else
            {

#line 1617
                pSel_2 = _S451;

#line 1617
                cSel_2 = _S452;

#line 1617
                xSel_2 = _S453;

#line 1617
                nSel_2 = _S454;

#line 1617
                lSel_2 = _S455;

#line 1617
            }

#line 1617
            wsum_6 = wsum_7;

#line 1611
        }
        else
        {

#line 1611
            pSel_2 = _S451;

#line 1611
            cSel_2 = _S452;

#line 1611
            xSel_2 = _S453;

#line 1611
            nSel_2 = _S454;

#line 1611
            lSel_2 = _S455;

#line 1611
            wsum_6 = wsum_5;

#line 1611
        }

#line 1611
        result_0 = d0_0;

#line 1607
    }
    else
    {

#line 1628
        float3 result_1 = d0_0 + giTotal_0;

#line 1628
        pSel_2 = _S451;

#line 1628
        cSel_2 = _S452;

#line 1628
        xSel_2 = _S453;

#line 1628
        nSel_2 = _S454;

#line 1628
        lSel_2 = _S455;

#line 1628
        wsum_6 = wsum_5;

#line 1628
        result_0 = result_1;

#line 1607
    }

#line 1629
    bool _S463 = pSel_2 > 0.0f;

#line 1629
    if(_S463)
    {

#line 1629
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 1629
    }
    else
    {

#line 1629
        W_1 = 0.0f;

#line 1629
    }
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 1630
    uint k_7 = 0U;
    for(;;)
    {

#line 1631
        if(k_7 < 3U)
        {
        }
        else
        {

#line 1631
            break;
        }
        *(kernelContext_48->restir_0+(co_3 + 16U + k_7)) = xSel_2[k_7];
        *(kernelContext_48->restir_0+(co_3 + 19U + k_7)) = nSel_2[k_7];
        *(kernelContext_48->restir_0+(co_3 + 22U + k_7)) = lSel_2[k_7];

#line 1631
        k_7 = k_7 + 1U;

#line 1631
    }

#line 1637
    *(kernelContext_48->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_48->restir_0+(co_3 + 26U)) = m_1;
    float device* _S464 = kernelContext_48->restir_0+(co_3 + 27U);

#line 1639
    if(_S463)
    {

#line 1639
        k_7 = 1U;

#line 1639
    }
    else
    {

#line 1639
        k_7 = 0U;

#line 1639
    }

#line 1639
    *_S464 = (as_type<float>((k_7)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_49)
{

#line 1644
    Parts_0 _S465 = st_3->parts_0;

#line 1644
    float _S466 = st_3->visLit_0;

#line 1644
    float _S467 = st_3->visTotal_0;

#line 1644
    float3 _S468 = (&st_3->parts_0)->total_0;

#line 1644
    float3 radiance_0;

#line 1650
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 1655
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1654
        }

#line 1654
        float3 _S469 = giFinish_0(_S468, pixel_10, kernelContext_49);

#line 1654
        radiance_0 = _S469;

#line 1650
    }
    else
    {

#line 1650
        radiance_0 = _S468;

#line 1650
    }

#line 1650
    bool _S470;

#line 1658
    if(any(isnan(radiance_0)))
    {

#line 1658
        _S470 = true;

#line 1658
    }
    else
    {

#line 1658
        _S470 = any(isinf(radiance_0));

#line 1658
    }

#line 1658
    Parts_0 parts_1;

#line 1658
    float visLit_1;

#line 1658
    float visTotal_1;

#line 1658
    if(_S470)
    {
        float3 _S471 = float3(0.0f) ;

#line 1660
        radiance_0 = _S471;

#line 1660
        (&parts_1)->total_0 = _S471;

#line 1660
        (&parts_1)->directDiffuse_0 = _S471;

#line 1660
        (&parts_1)->indirectDiffuse_0 = _S471;

#line 1660
        (&parts_1)->specular_0 = _S471;

#line 1660
        (&parts_1)->transmission_0 = _S471;

#line 1660
        (&parts_1)->emission_0 = _S471;

#line 1660
        visLit_1 = 0.0f;

#line 1660
        visTotal_1 = 0.0f;

#line 1658
    }
    else
    {

#line 1658
        parts_1 = _S465;

#line 1658
        visLit_1 = _S466;

#line 1658
        visTotal_1 = _S467;

#line 1658
    }

#line 1666
    uint o_8 = 3U * pixel_10;
    float device* _S472 = kernelContext_49->accum_0+o_8;

#line 1667
    *_S472 = *_S472 + radiance_0.x;
    uint _S473 = o_8 + 1U;

#line 1668
    float device* _S474 = kernelContext_49->accum_0+_S473;

#line 1668
    *_S474 = *_S474 + radiance_0.y;
    uint _S475 = o_8 + 2U;

#line 1669
    float device* _S476 = kernelContext_49->accum_0+_S475;

#line 1669
    *_S476 = *_S476 + radiance_0.z;
    if(kernelContext_49->params_0[int(32)] != 0U)
    {
        float l_3 = lum_0(radiance_0);
        float device* _S477 = kernelContext_49->pixelStats_0+o_8;

#line 1673
        *_S477 = *_S477 + 1.0f;
        float device* _S478 = kernelContext_49->pixelStats_0+_S473;

#line 1674
        *_S478 = *_S478 + l_3;
        float device* _S479 = kernelContext_49->pixelStats_0+_S475;

#line 1675
        *_S479 = *_S479 + l_3 * l_3;

#line 1670
    }

#line 1678
    if(kernelContext_49->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S480 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 1681
        uint k_8 = 0U;
        for(;;)
        {

#line 1682
            if(k_8 < 5U)
            {
            }
            else
            {

#line 1682
                break;
            }
            uint _S481 = lo_1 + 3U * k_8;

#line 1684
            float device* _S482 = kernelContext_49->lighting_0+_S481;

#line 1684
            *_S482 = *_S482 + _S480[k_8].x;
            float device* _S483 = kernelContext_49->lighting_0+(_S481 + 1U);

#line 1685
            *_S483 = *_S483 + _S480[k_8].y;
            float device* _S484 = kernelContext_49->lighting_0+(_S481 + 2U);

#line 1686
            *_S484 = *_S484 + _S480[k_8].z;

#line 1682
            k_8 = k_8 + 1U;

#line 1682
        }

#line 1688
        float device* _S485 = kernelContext_49->lighting_0+(lo_1 + 15U);

#line 1688
        *_S485 = *_S485 + visLit_1;
        float device* _S486 = kernelContext_49->lighting_0+(lo_1 + 16U);

#line 1689
        *_S486 = *_S486 + visTotal_1;

#line 1678
    }

#line 1691
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]])
{

#line 7
    thread KernelContext_0 kernelContext_50;

#line 7
    (&kernelContext_50)->params_0 = params_1;

#line 7
    (&kernelContext_50)->counts_0 = counts_1;

#line 7
    (&kernelContext_50)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_50)->state_0 = state_2;

#line 7
    (&kernelContext_50)->hits_0 = hits_1;

#line 7
    (&kernelContext_50)->restir_0 = restir_2;

#line 7
    (&kernelContext_50)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_50)->instances_0 = instances_1;

#line 7
    (&kernelContext_50)->indices_0 = indices_1;

#line 7
    (&kernelContext_50)->positions_0 = positions_1;

#line 7
    (&kernelContext_50)->materials_0 = materials_1;

#line 7
    (&kernelContext_50)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_50)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_50)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_50)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_50)->lights_0 = lights_1;

#line 7
    (&kernelContext_50)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_50)->scene_0 = scene_1;

#line 7
    (&kernelContext_50)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_50)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_50)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_50)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_50)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_50)->accum_0 = accum_1;

#line 7
    (&kernelContext_50)->pixelStats_0 = pixelStats_1;

    uint d_6 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_6)))
    {

#line 12
        return;
    }

#line 12
    uint _S487 = queuedPath_0(i_8, d_6, &kernelContext_50);

#line 12
    PathState_0 _S488 = loadPath_0(_S487, d_6, &kernelContext_50);

    thread PathState_0 st_4 = _S488;
    thread Hit_0 h_10;
    uint _S489 = 4U * _S487;

#line 16
    (&h_10)->hit_0 = (*((&kernelContext_50)->hits_0+_S489)) != 0U;
    (&h_10)->inst_2 = *((&kernelContext_50)->hits_0+(_S489 + 1U));
    (&h_10)->prim_1 = *((&kernelContext_50)->hits_0+(_S489 + 2U));
    (&h_10)->t_3 = (as_type<float>((*((&kernelContext_50)->hits_0+(_S489 + 3U)))));

#line 19
    thread Hit_0 _S490 = h_10;

#line 19
    bool _S491 = shadePath_0(&st_4, &_S490, d_6, _S487, &kernelContext_50);

#line 19
    bool _S492;
    if(_S491)
    {

#line 20
        _S492 = (d_6 + 1U) < ((&kernelContext_50)->params_0)[int(7)];

#line 20
    }
    else
    {

#line 20
        _S492 = false;

#line 20
    }

#line 20
    if(_S492)
    {

#line 20
        thread PathState_0 _S493 = st_4;

#line 20
        storePath_0(&_S493, _S487, &kernelContext_50);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_50)->counts_0+(d_6 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_50)->queueOut_0+slot_3) = _S487;

#line 20
    }
    else
    {

#line 20
        thread PathState_0 _S494 = st_4;

#line 20
        finishPath_0(&_S494, _S487, &kernelContext_50);

#line 20
    }

#line 29
    return;
}

