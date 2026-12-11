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


#line 52 "shaders/include/pt_core.slang"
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
    float device* vnormals_0;
    uint device* lights_0;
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


#line 76 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 93
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 93
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 83
struct Rng_0
{
    uint state_1;
};


#line 86
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 88
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 479
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 607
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


#line 636
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 642
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 644
    float _S6 = float(h_0);

#line 644
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 645
    float _S8 = Rng_next_0(&rng_1);

#line 645
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 645
    float _S10 = pf_0(39U, kernelContext_2);

#line 645
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 646
    float _S12 = Rng_next_0(&rng_1);

#line 646
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 646
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 647
    float _S16 = pf_0(4U, kernelContext_2);

#line 647
    float3 focal_0 = _S15 * float3(_S16) ;

#line 647
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 648
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 649
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 650
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 652
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 656
        float st_0 = _S23 * _S22;

#line 656
        float _S24 = pf_0(9U, kernelContext_2);

#line 656
        float _S25 = pf_0(13U, kernelContext_2);

#line 656
        float _S26 = pf_0(17U, kernelContext_2);

#line 663
        float3 _S27 = float3(_S24, _S25, _S26);

#line 663
        float _S28 = pf_0(87U, kernelContext_2);

#line 663
        float _S29 = pf_0(91U, kernelContext_2);

#line 663
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 662
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 662
        float _S32 = pf_0(10U, kernelContext_2);

#line 662
        float _S33 = pf_0(14U, kernelContext_2);

#line 662
        float _S34 = pf_0(18U, kernelContext_2);

#line 668
        float3 _S35 = float3(_S32, _S33, _S34);

#line 668
        float _S36 = pf_0(88U, kernelContext_2);

#line 668
        float _S37 = pf_0(92U, kernelContext_2);

#line 668
        float _S38 = pf_0(96U, kernelContext_2);

#line 667
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 667
        float _S39 = pf_0(11U, kernelContext_2);

#line 667
        float _S40 = pf_0(15U, kernelContext_2);

#line 667
        float _S41 = pf_0(19U, kernelContext_2);

#line 673
        float3 _S42 = float3(_S39, _S40, _S41);

#line 673
        float _S43 = pf_0(89U, kernelContext_2);

#line 673
        float _S44 = pf_0(93U, kernelContext_2);

#line 673
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 654
    }
    else
    {

#line 654
        uint r_0 = 0U;

#line 685
        for(;;)
        {

#line 685
            if(r_0 < 3U)
            {
            }
            else
            {

#line 685
                break;
            }
            uint _S46 = 4U * r_0;

#line 687
            uint _S47 = 8U + _S46;

#line 687
            uint _S48 = 9U + _S46;

#line 687
            uint _S49 = 10U + _S46;

#line 687
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 685
            r_0 = r_0 + 1U;

#line 685
        }

#line 690
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 654
    }

#line 692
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

#line 704
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 704
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 704
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 704
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 704
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 704
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 1773
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 1773
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 1773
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


#line 57 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 736
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 736
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1123
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_8->params_0[int(6)] & 1U);
    float _S75 = (as_type<float>((0U)));

#line 1126
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S75;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S75;
    return;
}


#line 95
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 97
    bool _S76;
    if(depth_2 > 0U)
    {

#line 98
        _S76 = limit_0 > 0.0f;

#line 98
    }
    else
    {

#line 98
        _S76 = false;

#line 98
    }

#line 98
    float3 _S77;

#line 98
    if(_S76)
    {
        float _S78 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S78 > limit_0)
        {

#line 101
            _S77 = c_0 * float3((limit_0 / _S78)) ;

#line 101
        }
        else
        {

#line 101
            _S77 = c_0;

#line 101
        }

#line 98
    }
    else
    {

#line 98
        _S77 = c_0;

#line 98
    }

#line 104
    return _S77;
}


#line 513
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 516
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 515
    }
    else
    {

#line 517
        if(cls_1 == 0U)
        {

#line 518
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 517
        }
        else
        {

#line 519
            if(cls_1 == 1U)
            {

#line 520
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 519
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 519
            }

#line 517
        }

#line 515
    }

#line 523
    return;
}


#line 489
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 489
    float3 _S79 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S79;
    Parts_file_0(this_2, depth_4, cls_2, _S79);
    return;
}


#line 281
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_1)), h_1 - 1U);
    return;
}


#line 274
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 214
float lum_0(float3 c_3)
{

#line 214
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 300
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 302
    thread uint j_2;

#line 302
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 302
    float3 _S80 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S81 = lum_0(_S80);

#line 304
    float _S82 = pf_0(26U, kernelContext_13);

#line 304
    return _S81 * _S82;
}


#line 291
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_5;

#line 293
    thread uint j_3;

#line 293
    envCoords_0(d_2, &i_5, &j_3, kernelContext_14);

#line 293
    float3 _S83 = envTexel_0(i_5, j_3, kernelContext_14);

    return _S83;
}


#line 121
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_15)
{

#line 121
    uint _S84 = 3U * v_2;

#line 121
    return float3(kernelContext_15->positions_0[_S84], kernelContext_15->positions_0[_S84 + 1U], kernelContext_15->positions_0[_S84 + 2U]);
}


#line 123
float3 transformPoint_0(uint base_0, float3 p_3, KernelContext_0 thread* kernelContext_16)
{
    thread float3 r_1;

#line 125
    uint row_0 = 0U;
    for(;;)
    {

#line 126
        if(row_0 < 3U)
        {
        }
        else
        {

#line 126
            break;
        }
        uint o_1 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_16->instances_0[o_1]))) * p_3.x + (as_type<float>((kernelContext_16->instances_0[o_1 + 1U]))) * p_3.y + (as_type<float>((kernelContext_16->instances_0[o_1 + 2U]))) * p_3.z + (as_type<float>((kernelContext_16->instances_0[o_1 + 3U])));

#line 126
        row_0 = row_0 + 1U;

#line 126
    }

#line 131
    return r_1;
}


#line 331
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 549
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_18)
{
    uint _S85 = instIdx_0 * 16U;

#line 551
    uint mi_0 = kernelContext_18->instances_0[_S85 + 2U] * 32U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 553
    bool _S86;
    if(tex_1 > 0U)
    {

#line 554
        _S86 = op_0 > 0.0f;

#line 554
    }
    else
    {

#line 554
        _S86 = false;

#line 554
    }

#line 554
    float op_1;

#line 554
    if(_S86)
    {
        uint tri_0 = kernelContext_18->instances_0[_S85 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_18->instances_0[_S85];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S87 = tri_0 + 1U;
        uint _S88 = tri_0 + 2U;

#line 560
        float3 _S89 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 560
        op_1 = op_0 * _S89.x;

#line 554
    }
    else
    {

#line 554
        op_1 = op_0;

#line 554
    }

#line 563
    return op_1;
}


#line 737
uint restirScratch_0(uint pixel_2)
{

#line 737
    return pixel_2 * 80U + 56U;
}


#line 146
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_19)
{

#line 146
    uint _S90 = 3U * v_3;

#line 146
    return float3(kernelContext_19->vnormals_0[_S90], kernelContext_19->vnormals_0[_S90 + 1U], kernelContext_19->vnormals_0[_S90 + 2U]);
}


#line 136
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_20)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 141
    float s_3;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 142
        s_3 = -1.0f;

#line 142
    }
    else
    {

#line 142
        s_3 = 1.0f;

#line 142
    }
    return float3(s_3)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 228
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_21)
{

#line 228
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 227
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_22)
{

#line 227
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 188
void basis_0(float3 n_1, float3 thread* t_0, float3 thread* b_0)
{

#line 188
    float3 a_0;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 190
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 190
    }
    else
    {

#line 190
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 190
    }
    float3 _S91 = normalize(cross(n_1, a_0));

#line 191
    *b_0 = _S91;
    *t_0 = cross(_S91, n_1);
    return;
}


#line 177
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 181
        return 1.0f;
    }

#line 182
    float cost_0 = sqrt(1.0f - s2_0);
    float _S92 = eta_0 * cost_0;

#line 183
    float rs_0 = (cosi_0 - _S92) / (cosi_0 + _S92);
    float _S93 = eta_0 * cosi_0;

#line 184
    float rp_0 = (_S93 - cost_0) / (_S93 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 225
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_23)
{

#line 225
    return (as_type<float>((kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + i_6])));
}


#line 393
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

#line 403
    uint k_0;
    if(outside_0)
    {

#line 404
        k_0 = 0U;

#line 404
    }
    else
    {

#line 404
        k_0 = 9U;

#line 404
    }

#line 404
    uint _S98 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 405
    k_0 = 0U;
    for(;;)
    {

#line 406
        if(k_0 < 2U)
        {
        }
        else
        {

#line 406
            break;
        }

        uint _S99 = 1280U + (_S98 + ((z0_0 + k_0) * 16U + _S95) * 16U + _S94);

#line 409
        float _S100 = albedoAt_0(_S99, kernelContext_24);

#line 409
        float _S101 = albedoAt_0(_S99 + 1U, kernelContext_24);

#line 409
        float a_1 = mix(_S100, _S101, _S96);
        uint _S102 = _S99 + 16U;

#line 410
        float _S103 = albedoAt_0(_S102, kernelContext_24);

#line 410
        float _S104 = albedoAt_0(_S102 + 1U, kernelContext_24);
        c_4[k_0] = mix(a_1, mix(_S103, _S104, _S96), _S97);

#line 406
        k_0 = k_0 + 1U;

#line 406
    }

#line 413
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

#line 425
    float _S108 = albedoAt_0(_S107, kernelContext_25);

#line 425
    float _S109 = albedoAt_0(_S107 + 1U, kernelContext_25);

#line 425
    float a_2 = mix(_S108, _S109, fx_0);
    uint _S110 = 1024U + (_S106 + 1U) * 16U + _S105;

#line 426
    float _S111 = albedoAt_0(_S110, kernelContext_25);

#line 426
    float _S112 = albedoAt_0(_S110 + 1U, kernelContext_25);
    return mix(a_2, mix(_S111, _S112, fx_0), fy_0);
}


#line 59
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 113
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_26)
{
    uint w_3 = kernelContext_26->params_0[int(0)];
    uint _S113 = pixel_3 / w_3;

#line 116
    uint _S114 = _S113 * 32U / kernelContext_26->params_0[int(1)];

#line 116
    uint _S115 = _S114 * 32U;

#line 116
    uint _S116 = pixel_3 % w_3;

#line 116
    uint _S117 = _S116 * 32U / w_3;

#line 116
    uint tile_0 = _S115 + _S117;
    return ((kernelContext_26->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 232
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_27)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 2U])))))));

#line 238
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 239
        ph_1 = ph_0 + 360.0f;

#line 239
    }
    else
    {

#line 239
        ph_1 = ph_0;

#line 239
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


#line 568 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_28)
{
    bool _S122 = kernelContext_28->params_0[int(81)] == 0U;

#line 570
    uint layer_0 = 0U;

#line 570
    float3 _S123 = o_2;

#line 570
    float _S124 = tmax_0;
    for(;;)
    {

#line 571
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 571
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

#line 580
            bool _S125 = ((&q_0)->next());

#line 580
            if(_S125)
            {
            }
            else
            {

#line 580
                break;
            }

#line 580
        }
        uint _S126 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 581
        if(_S126 != 1U)
        {

#line 582
            return false;
        }

#line 583
        if(_S122)
        {

#line 584
            return true;
        }

#line 585
        uint _S127 = ((&q_0)->get_committed_instance_id());

#line 585
        uint _S128 = ((&q_0)->get_committed_primitive_id());

#line 585
        float2 _S129 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 585
        float _S130 = opacityAt_0(_S127, _S128, _S129, kernelContext_28);
        if(_S130 >= 1.0f)
        {

#line 587
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S123.x))) * 73856093U) ^ ((as_type<uint>((_S123.y))) * 19349663U)) ^ ((as_type<uint>((_S123.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S130)
        {

#line 596
            return true;
        }

#line 597
        float _S131 = ((&q_0)->get_committed_distance());

#line 597
        float adv_0 = _S131 + 9.9999997473787516e-05f;
        float3 _S132 = _S123 + d_4 * float3(adv_0) ;
        float _S133 = _S124 - adv_0;
        if(_S133 <= 0.0f)
        {

#line 601
            return false;
        }

#line 571
        layer_0 = layer_0 + 1U;

#line 571
        _S123 = _S132;

#line 571
        _S124 = _S133;

#line 571
    }

#line 603
    return true;
}


#line 162
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_5 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 155
float G1_0(float cosT_0, float alpha_1)
{
    float c2_0 = cosT_0 * cosT_0;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_0) / max(c2_0, 9.99999993922529029e-09f))));
}


#line 169
float3 schlick_0(float3 f0_0, float c_5)
{
    float m_0 = 1.0f - saturate(c_5);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 367
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_29)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S134 = min(uint(x_3), 30U);
    uint _S135 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S134);
    float fy_1 = y_2 - float(_S135);
    uint _S136 = _S135 * 32U + _S134;

#line 375
    float _S137 = albedoAt_0(_S136, kernelContext_29);

#line 375
    float _S138 = albedoAt_0(_S136 + 1U, kernelContext_29);

#line 375
    float a_3 = mix(_S137, _S138, fx_1);
    uint _S139 = (_S135 + 1U) * 32U + _S134;

#line 376
    float _S140 = albedoAt_0(_S139, kernelContext_29);

#line 376
    float _S141 = albedoAt_0(_S139 + 1U, kernelContext_29);
    return mix(a_3, mix(_S140, _S141, fx_1), fy_1);
}


#line 341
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


#line 384
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_30)
{
    if(kernelContext_30->params_0[int(29)] == 0U)
    {

#line 387
        return float3(1.0f) ;
    }

#line 387
    float3 _S142 = s_4->albedo_0;

#line 387
    float _S143 = ggxAlbedo_0(cosO_3, s_4->alpha_3, kernelContext_30);
    return float3(1.0f)  + _S142 * float3((1.0f / max(_S143, 0.05000000074505806f) - 1.0f)) ;
}


#line 432
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 359
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 442
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_31)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S144 = max(dot(woL_0, hh_0), 0.0f);

    float _S145 = hh_0.z;

#line 447
    float _S146 = woL_0.z;

#line 447
    float _S147 = wiL_0.z;

#line 447
    float _S148 = 4.0f * _S146;

#line 447
    float core_0 = D_0(_S145, s_5->alpha_3) * G1_0(_S146, s_5->alpha_3) * G1_0(_S147, s_5->alpha_3) / _S148;

#line 447
    float _S149 = s_5->transmission_1;

    thread Lobes_0 l_0;

#line 449
    float _S150 = s_5->metallic_0;

#line 449
    float3 _S151 = s_5->albedo_0;
    float3 _S152 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S144);

#line 450
    float3 _S153 = multiscatterFactor_0(s_5, _S146, kernelContext_31);
    float _S154 = 1.0f - _S150;

#line 451
    float _S155 = 1.0f - _S149;

#line 450
    (&l_0)->specular_1 = _S152 * _S153 * float3(core_0)  + float3((_S154 * (_S149 * fresnelDielectric_0(_S144, s_5->eta_1) * s_5->tComp_0 + _S155 * fresnelDielectric_0(_S144, s_5->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S154 * _S155 * (1.0f - s_5->fSel_0)))  * _S151 * float3((_S147 / 3.1415927410125732f)) ;

#line 452
    float _S156 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 454
        float3 _S157 = float3((1.0f - _S156)) ;

        (&l_0)->specular_1 = _S157 * (&l_0)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S146, _S147, _S145, s_5->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S157;

#line 454
    }

#line 454
    float _S158 = s_5->coat_0;

#line 459
    if((s_5->coat_0) > 0.0f)
    {

#line 459
        float3 _S159 = float3((1.0f - s_5->coatP_0)) ;

#line 465
        (&l_0)->specular_1 = _S159 * (&l_0)->specular_1 + float3((_S158 * fresnelDielectric_0(_S144, 1.5f) * (D_0(_S145, s_5->coatAlpha_0) * G1_0(_S146, s_5->coatAlpha_0) * G1_0(_S147, s_5->coatAlpha_0) / _S148))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S159;

#line 459
    }

#line 468
    return l_0;
}


#line 497
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_6, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_32)
{
    if(depth_5 > 0U)
    {

#line 499
        float3 _S160 = clampIndirect_0(depth_5, c_6, kernelContext_32);


        this_3->total_0 = this_3->total_0 + _S160;
        Parts_file_0(this_3, depth_5, cls_3, _S160);

#line 499
    }
    else
    {

#line 507
        this_3->total_0 = this_3->total_0 + c_6;
        this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
        this_3->specular_0 = this_3->specular_0 + cs_0;

#line 499
    }

#line 511
    return;
}


#line 253
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_33)
{

#line 253
    bool _S161;

    if(any(isnan(u_1)))
    {

#line 255
        _S161 = true;

#line 255
    }
    else
    {

#line 255
        _S161 = any(isinf(u_1));

#line 255
    }

#line 255
    if(_S161)
    {

#line 255
        _S161 = true;

#line 255
    }
    else
    {

#line 255
        _S161 = any(isnan(s_6));

#line 255
    }

#line 255
    if(_S161)
    {

#line 255
        _S161 = true;

#line 255
    }
    else
    {

#line 255
        _S161 = any(isinf(s_6));

#line 255
    }

#line 255
    if(_S161)
    {

#line 256
        return;
    }

#line 257
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_6);
    float device* _S162 = kernelContext_33->lighting_0+o_3;

#line 260
    *_S162 = *_S162 + u_1.x;
    float device* _S163 = kernelContext_33->lighting_0+(o_3 + 1U);

#line 261
    *_S163 = *_S163 + u_1.y;
    float device* _S164 = kernelContext_33->lighting_0+(o_3 + 2U);

#line 262
    *_S164 = *_S164 + u_1.z;
    float device* _S165 = kernelContext_33->lighting_0+(o_3 + 3U);

#line 263
    *_S165 = *_S165 + w_4;
    float device* _S166 = kernelContext_33->lighting_0+(o_3 + 4U);

#line 264
    *_S166 = *_S166 + w_4 * r_3;
    float device* _S167 = kernelContext_33->lighting_0+(o_3 + 5U);

#line 265
    *_S167 = *_S167 + s_6.x;
    float device* _S168 = kernelContext_33->lighting_0+(o_3 + 6U);

#line 266
    *_S168 = *_S168 + s_6.y;
    float device* _S169 = kernelContext_33->lighting_0+(o_3 + 7U);

#line 267
    *_S169 = *_S169 + s_6.z;
    float device* _S170 = kernelContext_33->lighting_0+(o_3 + 8U);

#line 268
    *_S170 = *_S170 + wd_0 * wi_0.x;
    float device* _S171 = kernelContext_33->lighting_0+(o_3 + 9U);

#line 269
    *_S171 = *_S171 + wd_0 * wi_0.y;
    float device* _S172 = kernelContext_33->lighting_0+(o_3 + 10U);

#line 270
    *_S172 = *_S172 + wd_0 * wi_0.z;
    float device* _S173 = kernelContext_33->lighting_0+(o_3 + 11U);

#line 271
    *_S173 = *_S173 + wd_0 * lit_0;
    return;
}


#line 739
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 739
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1008
void restirGbuffer_0(uint pixel_5, float3 p_4, float3 n_2, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_34)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_34->params_0[int(6)] & 1U);
    *(kernelContext_34->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_34->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_34->restir_0+(co_1 + 8U)) = p_4.x;
    *(kernelContext_34->restir_0+(co_1 + 9U)) = p_4.y;
    *(kernelContext_34->restir_0+(co_1 + 10U)) = p_4.z;
    *(kernelContext_34->restir_0+(co_1 + 11U)) = n_2.x;
    *(kernelContext_34->restir_0+(co_1 + 12U)) = n_2.y;
    *(kernelContext_34->restir_0+(co_1 + 13U)) = n_2.z;
    *(kernelContext_34->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_34->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 762
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_2, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S174 = Rng_next_0(rng_2);

#line 770
    float angle_0 = _S174 * 6.2831854820251465f;
    float _S175 = Rng_next_0(rng_2);

#line 771
    float rad_0 = sqrt(_S175) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 773
    bool _S176;
    if((*dx_0) != int(0))
    {

#line 774
        _S176 = true;

#line 774
    }
    else
    {

#line 774
        _S176 = (*dy_0) != int(0);

#line 774
    }

#line 774
    return _S176;
}


#line 742
bool restirCompatible_0(uint ro_0, float3 p_5, float3 n_3, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_35)
{
    if((as_type<uint>((*(kernelContext_35->restir_0+(ro_0 + 14U))))) == 0U)
    {

#line 745
        return false;
    }
    if((dot(float3(*(kernelContext_35->restir_0+(ro_0 + 11U)), *(kernelContext_35->restir_0+(ro_0 + 12U)), *(kernelContext_35->restir_0+(ro_0 + 13U))), n_3)) < 0.89999997615814209f)
    {

#line 748
        return false;
    }

#line 749
    if((abs(*(kernelContext_35->restir_0+(ro_0 + 6U)) - alpha_6)) > 0.25f)
    {

#line 750
        return false;
    }

#line 751
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_35->restir_0+(ro_0 + 15U));

#line 753
        bool _S177;

        if((as_type<uint>((*(kernelContext_35->restir_0+(ro_0 + 7U))))) == objMat_1)
        {

#line 755
            _S177 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 755
        }
        else
        {

#line 755
            _S177 = false;

#line 755
        }

#line 754
        return _S177;
    }


    return (length(float3(*(kernelContext_35->restir_0+(ro_0 + 8U)), *(kernelContext_35->restir_0+(ro_0 + 9U)), *(kernelContext_35->restir_0+(ro_0 + 10U))) - p_5)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 471
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_36)
{

#line 471
    Lobes_0 _S178 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_36);


    return _S178.specular_1 + _S178.diffuse_0;
}


#line 1027
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_6, float3 n_4, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_37)
{
    uint w_5 = kernelContext_37->params_0[int(0)];
    uint _S179 = kernelContext_37->params_0[int(6)] & 1U;
    float _S180 = float(max(kernelContext_37->params_0[int(38)], 1U));



    float3 _S181 = float3(0.0f) ;

#line 1035
    bool hasHistory_0;



    if(kernelContext_37->params_0[int(6)] > 0U)
    {

#line 1039
        hasHistory_0 = true;

#line 1039
    }
    else
    {

#line 1039
        hasHistory_0 = kernelContext_37->params_0[int(99)] != 0U;

#line 1039
    }

#line 1039
    uint k_1;

#line 1039
    float pSel_0;

#line 1039
    float mTotal_0;

#line 1039
    float wsum_0;

#line 1039
    float3 cSel_0;

#line 1039
    float3 xSel_0;

#line 1039
    float3 nSel_0;

#line 1039
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1040
        bool crossFrame_0;

        if(kernelContext_37->params_0[int(6)] == 0U)
        {

#line 1042
            crossFrame_0 = kernelContext_37->params_0[int(99)] != 0U;

#line 1042
        }
        else
        {

#line 1042
            crossFrame_0 = false;

#line 1042
        }
        uint _S182 = pixel_6 % w_5;

#line 1043
        int nx_0 = int(_S182);
        uint _S183 = pixel_6 / w_5;

#line 1044
        int ny_0 = int(_S183);

#line 1044
        uint _S184;

        if(crossFrame_0)
        {

#line 1046
            _S184 = 0U;

#line 1046
        }
        else
        {

#line 1046
            _S184 = kernelContext_37->params_0[int(85)];

#line 1046
        }
        int _S185 = int(kernelContext_37->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_37->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_37->params_0[int(43)] * 1759714724U)));

#line 1050
        pSel_0 = 0.0f;

#line 1050
        cSel_0 = _S181;

#line 1050
        xSel_0 = _S181;

#line 1050
        nSel_0 = _S181;

#line 1050
        lSel_0 = _S181;

#line 1050
        k_1 = 0U;

#line 1050
        mTotal_0 = 0.0f;

#line 1050
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1051
            if(k_1 < (1U + _S184))
            {
            }
            else
            {

#line 1051
                break;
            }

#line 1051
            bool _S186;

#line 1051
            bool _S187;

#line 1051
            int ny_1;

#line 1051
            int nx_1;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1057
                thread int dy_1;
                bool _S188 = sampleDiskOffset_0(_S185, &nrng_0, &dx_1, &dy_1);

#line 1058
                if(!_S188)
                {

#line 1059
                    k_1 = k_1 + 1U;

#line 1051
                    continue;
                }

#line 1060
                int nx_2 = nx_0 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_2 < int(0))
                {

#line 1062
                    hasHistory_0 = true;

#line 1062
                }
                else
                {

#line 1062
                    hasHistory_0 = ny_2 < int(0);

#line 1062
                }

#line 1062
                if(hasHistory_0)
                {

#line 1062
                    _S186 = true;

#line 1062
                }
                else
                {

#line 1062
                    _S186 = nx_2 >= int(w_5);

#line 1062
                }

#line 1062
                if(_S186)
                {

#line 1062
                    _S187 = true;

#line 1062
                }
                else
                {

#line 1062
                    _S187 = ny_2 >= int(kernelContext_37->params_0[int(1)]);

#line 1062
                }

#line 1062
                if(_S187)
                {

#line 1063
                    k_1 = k_1 + 1U;

#line 1051
                    continue;
                }

#line 1051
                ny_1 = ny_2;

#line 1051
                nx_1 = nx_2;



            }
            else
            {

#line 1055
                ny_1 = ny_0;

#line 1055
                nx_1 = nx_0;

#line 1055
            }

#line 1065
            uint ro_1 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S179 ^ 1U);

#line 1065
            float _S189 = surf_0->alpha_3;
            if(crossFrame_0)
            {

#line 1066
                hasHistory_0 = k_1 == 0U;

#line 1066
            }
            else
            {

#line 1066
                hasHistory_0 = false;

#line 1066
            }

#line 1066
            bool _S190 = restirCompatible_0(ro_1, p_6, n_4, pHitT_2, _S189, objMat_2, hasHistory_0, kernelContext_37);

#line 1066
            if(!_S190)
            {

#line 1067
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1068
            float _S191 = min(*(kernelContext_37->restir_0+(ro_1 + 26U)), _S180);
            if(_S191 <= 0.0f)
            {

#line 1070
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1071
            float mTotal_1 = mTotal_0 + _S191;
            if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 27U))))) == 0U)
            {

#line 1072
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1074
            float3 pq_0 = float3(*(kernelContext_37->restir_0+(ro_1 + 8U)), *(kernelContext_37->restir_0+(ro_1 + 9U)), *(kernelContext_37->restir_0+(ro_1 + 10U)));
            float3 x2_0 = float3(*(kernelContext_37->restir_0+(ro_1 + 16U)), *(kernelContext_37->restir_0+(ro_1 + 17U)), *(kernelContext_37->restir_0+(ro_1 + 18U)));
            float3 n2_0 = float3(*(kernelContext_37->restir_0+(ro_1 + 19U)), *(kernelContext_37->restir_0+(ro_1 + 20U)), *(kernelContext_37->restir_0+(ro_1 + 21U)));
            float3 l2_0 = float3(*(kernelContext_37->restir_0+(ro_1 + 22U)), *(kernelContext_37->restir_0+(ro_1 + 23U)), *(kernelContext_37->restir_0+(ro_1 + 24U)));
            float3 toX_0 = x2_0 - p_6;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_4, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 1085
                _S186 = true;

#line 1085
            }
            else
            {

#line 1085
                _S186 = dR_0 < 0.0010000000474974513f;

#line 1085
            }

#line 1085
            if(_S186)
            {

#line 1085
                _S187 = true;

#line 1085
            }
            else
            {

#line 1085
                _S187 = dQ_0 < 0.0010000000474974513f;

#line 1085
            }

#line 1085
            bool _S192;

#line 1085
            if(_S187)
            {

#line 1085
                _S192 = true;

#line 1085
            }
            else
            {

#line 1085
                _S192 = cosR_0 < 0.05000000074505806f;

#line 1085
            }

#line 1085
            bool _S193;

#line 1085
            if(_S192)
            {

#line 1085
                _S193 = true;

#line 1085
            }
            else
            {

#line 1085
                _S193 = cosQ_0 < 0.05000000074505806f;

#line 1085
            }

#line 1085
            if(_S193)
            {

#line 1085
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1087
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1087
            bool _S194;
            if(jac_0 > 5.0f)
            {

#line 1088
                _S194 = true;

#line 1088
            }
            else
            {

#line 1088
                _S194 = jac_0 < 0.20000000298023224f;

#line 1088
            }

#line 1088
            if(_S194)
            {

#line 1088
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1051
            float3 _S195 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_37);

#line 1090
            float3 c_7 = _S195 * l2_0;
            float phat_0 = lum_0(c_7);

#line 1091
            bool _S196;
            if(phat_0 <= 0.0f)
            {

#line 1092
                _S196 = true;

#line 1092
            }
            else
            {

#line 1092
                _S196 = !isfinite(phat_0);

#line 1092
            }

#line 1092
            bool _S197;

#line 1092
            if(_S196)
            {

#line 1092
                _S197 = true;

#line 1092
            }
            else
            {

#line 1092
                bool _S198 = occluded_0(p_6, wi_1, dR_0 * 0.99900001287460327f, kernelContext_37);

#line 1092
                _S197 = _S198;

#line 1092
            }

#line 1092
            if(_S197)
            {

#line 1092
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1094
            float wgt_0 = phat_0 * *(kernelContext_37->restir_0+(ro_1 + 25U)) * _S191 * jac_0;

#line 1094
            bool _S199;
            if(!isfinite(wgt_0))
            {

#line 1095
                _S199 = true;

#line 1095
            }
            else
            {

#line 1095
                _S199 = wgt_0 <= 0.0f;

#line 1095
            }

#line 1095
            if(_S199)
            {

#line 1095
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1097
            float wsum_1 = wsum_0 + wgt_0;
            float _S200 = Rng_next_0(rng_3);

#line 1098
            float pSel_1;

#line 1098
            float3 cSel_1;

#line 1098
            float3 xSel_1;

#line 1098
            float3 nSel_1;

#line 1098
            float3 lSel_1;

#line 1098
            if((_S200 * wsum_1) < wgt_0)
            {

#line 1098
                pSel_1 = phat_0;

#line 1098
                cSel_1 = c_7;

#line 1098
                xSel_1 = x2_0;

#line 1098
                nSel_1 = n2_0;

#line 1098
                lSel_1 = l2_0;

#line 1098
            }
            else
            {

#line 1098
                pSel_1 = pSel_0;

#line 1098
                cSel_1 = cSel_0;

#line 1098
                xSel_1 = xSel_0;

#line 1098
                nSel_1 = nSel_0;

#line 1098
                lSel_1 = lSel_0;

#line 1098
            }

#line 1098
            pSel_0 = pSel_1;

#line 1098
            cSel_0 = cSel_1;

#line 1098
            xSel_0 = xSel_1;

#line 1098
            nSel_0 = nSel_1;

#line 1098
            lSel_0 = lSel_1;

#line 1098
            mTotal_0 = mTotal_1;

#line 1098
            wsum_0 = wsum_1;

#line 1051
            k_1 = k_1 + 1U;

#line 1051
        }

#line 1040
    }
    else
    {

#line 1040
        pSel_0 = 0.0f;

#line 1040
        cSel_0 = _S181;

#line 1040
        xSel_0 = _S181;

#line 1040
        nSel_0 = _S181;

#line 1040
        lSel_0 = _S181;

#line 1040
        wsum_0 = 0.0f;

#line 1040
        mTotal_0 = 0.0f;

#line 1040
    }

#line 1108
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_37->restir_0+so_0) = wsum_0;
    *(kernelContext_37->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_37->restir_0+(so_0 + 2U)) = pSel_0;

#line 1111
    k_1 = 0U;
    for(;;)
    {

#line 1112
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1112
            break;
        }
        *(kernelContext_37->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1112
        k_1 = k_1 + 1U;

#line 1112
    }

#line 1119
    *(kernelContext_37->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 307
uint sampleAlias_0(float device* table_0, uint base_2, uint n_5, float u_2)
{
    float x_4 = u_2 * float(n_5);
    uint _S201 = min(uint(x_4), n_5 - 1U);

    uint _S202 = base_2 + 2U * _S201;

#line 312
    uint _S203;

#line 312
    if((x_4 - float(_S201)) < table_0[_S202])
    {

#line 312
        _S203 = _S201;

#line 312
    }
    else
    {

#line 312
        _S203 = (as_type<uint>((table_0[_S202 + 1U])));

#line 312
    }

#line 312
    return _S203;
}


#line 780
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_7, float3 n_6, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_38)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_38->emitters_0[o_4], kernelContext_38->emitters_0[o_4 + 1U], kernelContext_38->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_38->emitters_0[o_4 + 3U], kernelContext_38->emitters_0[o_4 + 4U], kernelContext_38->emitters_0[o_4 + 5U]);
    float3 c_8 = float3(kernelContext_38->emitters_0[o_4 + 6U], kernelContext_38->emitters_0[o_4 + 7U], kernelContext_38->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_7;
    float d2_0 = dot(toL_0, toL_0);
    float _S204 = sqrt(d2_0);

#line 788
    *dist_0 = _S204;
    float3 _S205 = toL_0 / float3(max(_S204, 9.99999997475242708e-07f)) ;

#line 789
    *wi_2 = _S205;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_8 - a_4)), _S205));
    *cosi_1 = dot(n_6, _S205);
    *g_0 = float3(kernelContext_38->emitters_0[o_4 + 9U], kernelContext_38->emitters_0[o_4 + 10U], kernelContext_38->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_38->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_38->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 795
    bool _S206;

    if((*cosi_1) > 0.0f)
    {

#line 797
        _S206 = cosl_0 > 9.9999997473787516e-06f;

#line 797
    }
    else
    {

#line 797
        _S206 = false;

#line 797
    }

#line 797
    if(_S206)
    {

#line 797
        _S206 = d2_0 > 9.999999960041972e-13f;

#line 797
    }
    else
    {

#line 797
        _S206 = false;

#line 797
    }

#line 797
    if(_S206)
    {

#line 797
        _S206 = ((as_type<uint>((kernelContext_38->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 797
    }
    else
    {

#line 797
        _S206 = false;

#line 797
    }

#line 797
    return _S206;
}


#line 528
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S207 = woL_3.z;

#line 532
    float _S208 = hh_1.z;

#line 532
    float _S209 = 4.0f * _S207;

    float _S210 = 1.0f - s_8->metallic_0;

#line 534
    float _S211 = 1.0f - s_8->transmission_1;
    float _S212 = wiL_2.z;
    float q_1 = (s_8->metallic_0 + _S210 * (s_8->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_8->eta_1) + _S211 * s_8->fSel_0)) * (G1_0(_S207, s_8->alpha_3) * D_0(_S208, s_8->alpha_3) / _S209) + _S210 * _S211 * (1.0f - s_8->fSel_0) * _S212 / 3.1415927410125732f;

#line 536
    float _S213 = s_8->sheenP_0;

#line 536
    float q_2;
    if((s_8->sheenP_0) > 0.0f)
    {

#line 537
        q_2 = (1.0f - _S213) * q_1 + _S213 * _S212 / 3.1415927410125732f;

#line 537
    }
    else
    {

#line 537
        q_2 = q_1;

#line 537
    }

    if((s_8->coat_0) > 0.0f)
    {

#line 539
        q_2 = (1.0f - s_8->coatP_0) * q_2 + s_8->coatP_0 * (G1_0(_S207, s_8->coatAlpha_0) * D_0(_S208, s_8->coatAlpha_0) / _S209);

#line 539
    }

#line 544
    return q_2;
}


#line 801
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 801
    float _S214 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S215 = plsa_1 * plsa_1;

#line 804
    return _S215 / max(_S215 + _S214 * _S214, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 821
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_8, float3 n_7, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_39)
{

#line 821
    uint selE_0;

#line 821
    float q_3;

#line 821
    float phat_1;

#line 821
    float selPhat_0;

#line 821
    float3 selX_0;

#line 821
    bool hasHistory_1;

    uint w_6 = kernelContext_39->params_0[int(0)];
    uint cur_0 = kernelContext_39->params_0[int(6)] & 1U;
    uint _S216 = kernelContext_39->params_0[int(23)];
    float _S217 = float(max(kernelContext_39->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_39->params_0[int(37)], 1U));



    float3 _S218 = float3(0.0f) ;

#line 831
    uint selE_1 = 0U;

#line 831
    float selPhat_1 = 0.0f;

#line 831
    float3 selX_1 = _S218;

#line 831
    uint k_2 = 0U;

#line 831
    float mTotal_2 = 0.0f;

#line 831
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 833
        if(k_2 < (max(kernelContext_39->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 833
            break;
        }
        float ue_0 = Rng_next_0(rng_4);
        float ua_0 = Rng_next_0(rng_4);
        float ub_0 = Rng_next_0(rng_4);
        uint lo_0 = sampleAlias_0(kernelContext_39->emitCdf_0, 0U, _S216, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_39->emitters_0[o_5], kernelContext_39->emitters_0[o_5 + 1U], kernelContext_39->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_39->emitters_0[o_5 + 3U], kernelContext_39->emitters_0[o_5 + 4U], kernelContext_39->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_39->emitters_0[o_5 + 6U], kernelContext_39->emitters_0[o_5 + 7U], kernelContext_39->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_39->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 846
            q_3 = kernelContext_39->emitters_0[o_5 + 13U] / area_0;

#line 846
        }
        else
        {

#line 846
            q_3 = 0.0f;

#line 846
        }
        thread float3 wi_3;

#line 847
        thread float3 g_1;
        thread float dist_1;

#line 848
        thread float cosi_2;

#line 848
        thread float plsa_2;

        if(q_3 > 0.0f)
        {

#line 850
            bool _S219 = restirLight_0(lo_0, recv_1, x_7, p_8, n_7, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_39);

#line 850
            hasHistory_1 = _S219;

#line 850
        }
        else
        {

#line 850
            hasHistory_1 = false;

#line 850
        }

#line 850
        if(hasHistory_1)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 852
            float3 _S220 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_39);
            float _S221 = lum_0(_S220 * g_1);

#line 853
            float _S222 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 853
            phat_1 = _S221 * _S222;

#line 850
        }
        else
        {

#line 850
            phat_1 = 0.0f;

#line 850
        }

#line 855
        float wgt_1 = phat_1 / max(q_3, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S223 = Rng_next_0(rng_4);

#line 860
            if((_S223 * wsum_3) < wgt_1)
            {

#line 860
                selE_0 = lo_0 + 1U;

#line 860
                selPhat_0 = phat_1;

#line 860
                selX_0 = x_7;

#line 860
            }
            else
            {

#line 860
                selE_0 = selE_1;

#line 860
                selPhat_0 = selPhat_1;

#line 860
                selX_0 = selX_1;

#line 860
            }

#line 860
            selE_1 = selE_0;

#line 860
            selPhat_1 = selPhat_0;

#line 860
            selX_1 = selX_0;

#line 860
            wsum_2 = wsum_3;

#line 857
        }

#line 833
        k_2 = k_2 + 1U;

#line 833
        mTotal_2 = mTotal_3;

#line 833
    }

#line 869
    if(kernelContext_39->params_0[int(6)] > 0U)
    {

#line 869
        hasHistory_1 = true;

#line 869
    }
    else
    {

#line 869
        hasHistory_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 869
    }

#line 869
    uint k_3;

#line 869
    bool crossFrame_1;

#line 869
    bool _S224;

#line 869
    bool _S225;

#line 869
    bool _S226;

#line 869
    int ny_3;

#line 869
    int nx_3;
    if(hasHistory_1)
    {
        if(kernelContext_39->params_0[int(6)] == 0U)
        {

#line 872
            crossFrame_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 872
        }
        else
        {

#line 872
            crossFrame_1 = false;

#line 872
        }
        uint _S227 = pixel_7 % w_6;

#line 873
        int nx_4 = int(_S227);
        uint _S228 = pixel_7 / w_6;

#line 874
        int ny_4 = int(_S228);



        if(crossFrame_1)
        {

#line 878
            k_2 = 0U;

#line 878
        }
        else
        {

#line 878
            k_2 = kernelContext_39->params_0[int(85)];

#line 878
        }
        int _S229 = int(kernelContext_39->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_39->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_39->params_0[int(43)] * 1759714724U)));

#line 883
        k_3 = 0U;
        for(;;)
        {

#line 884
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 884
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 890
                thread int dy_2;
                bool _S230 = sampleDiskOffset_0(_S229, &nrng_1, &dx_2, &dy_2);

#line 891
                if(!_S230)
                {

#line 892
                    k_3 = k_3 + 1U;

#line 884
                    continue;
                }

#line 893
                int nx_5 = nx_4 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_5 < int(0))
                {

#line 895
                    _S224 = true;

#line 895
                }
                else
                {

#line 895
                    _S224 = ny_5 < int(0);

#line 895
                }

#line 895
                if(_S224)
                {

#line 895
                    _S225 = true;

#line 895
                }
                else
                {

#line 895
                    _S225 = nx_5 >= int(w_6);

#line 895
                }

#line 895
                if(_S225)
                {

#line 895
                    _S226 = true;

#line 895
                }
                else
                {

#line 895
                    _S226 = ny_5 >= int(kernelContext_39->params_0[int(1)]);

#line 895
                }

#line 895
                if(_S226)
                {

#line 896
                    k_3 = k_3 + 1U;

#line 884
                    continue;
                }

#line 884
                ny_3 = ny_5;

#line 884
                nx_3 = nx_5;



            }
            else
            {

#line 888
                ny_3 = ny_4;

#line 888
                nx_3 = nx_4;

#line 888
            }

#line 898
            uint ro_2 = restirBase_0(uint(ny_3) * w_6 + uint(nx_3), cur_0 ^ 1U);

#line 898
            float _S231 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 899
                _S224 = k_3 == 0U;

#line 899
            }
            else
            {

#line 899
                _S224 = false;

#line 899
            }

#line 899
            bool _S232 = restirCompatible_0(ro_2, p_8, n_7, pHitT_3, _S231, objMat_3, _S224, kernelContext_39);

#line 899
            if(!_S232)
            {

#line 900
                k_3 = k_3 + 1U;

#line 884
                continue;
            }

#line 901
            float _S233 = min(*(kernelContext_39->restir_0+(ro_2 + 5U)), _S217);
            if(_S233 <= 0.0f)
            {

#line 903
                k_3 = k_3 + 1U;

#line 884
                continue;
            }

#line 904
            uint ei_0 = (as_type<uint>((*(kernelContext_39->restir_0+ro_2))));
            float mTotal_4 = mTotal_2 + _S233;
            if(ei_0 == 0U)
            {

#line 906
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 884
                continue;
            }

#line 908
            float3 xc_0 = float3(*(kernelContext_39->restir_0+(ro_2 + 1U)), *(kernelContext_39->restir_0+(ro_2 + 2U)), *(kernelContext_39->restir_0+(ro_2 + 3U)));
            thread float3 wi_4;

#line 909
            thread float3 g_2;
            thread float dist_2;

#line 910
            thread float cosi_3;

#line 910
            thread float plsa_3;

#line 910
            bool _S234 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_8, n_7, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_39);

            if(_S234)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 914
                float3 _S235 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_39);
                float _S236 = lum_0(_S235 * g_2);

#line 915
                float _S237 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 915
                q_3 = _S236 * _S237;

#line 912
            }
            else
            {

#line 912
                q_3 = 0.0f;

#line 912
            }

#line 917
            float wgt_2 = q_3 * *(kernelContext_39->restir_0+(ro_2 + 4U)) * _S233;
            if(wgt_2 > 0.0f)
            {

#line 918
                _S225 = isfinite(wgt_2);

#line 918
            }
            else
            {

#line 918
                _S225 = false;

#line 918
            }

#line 918
            if(_S225)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S238 = Rng_next_0(rng_4);

#line 921
                if((_S238 * wsum_4) < wgt_2)
                {

#line 921
                    selE_0 = ei_0;

#line 921
                    phat_1 = q_3;

#line 921
                    selX_0 = xc_0;

#line 921
                }
                else
                {

#line 921
                    selE_0 = selE_1;

#line 921
                    phat_1 = selPhat_1;

#line 921
                    selX_0 = selX_1;

#line 921
                }

#line 921
                selPhat_0 = wsum_4;

#line 918
            }
            else
            {

#line 918
                selE_0 = selE_1;

#line 918
                phat_1 = selPhat_1;

#line 918
                selX_0 = selX_1;

#line 918
                selPhat_0 = wsum_2;

#line 918
            }

#line 918
            selE_1 = selE_0;

#line 918
            selPhat_1 = phat_1;

#line 918
            selX_1 = selX_0;

#line 918
            mTotal_2 = mTotal_4;

#line 918
            wsum_2 = selPhat_0;

#line 884
            k_3 = k_3 + 1U;

#line 884
        }

#line 870
    }

#line 930
    thread RestirPick_0 r_4;
    if(selE_1 != 0U)
    {

#line 931
        crossFrame_1 = selPhat_1 > 0.0f;

#line 931
    }
    else
    {

#line 931
        crossFrame_1 = false;

#line 931
    }

#line 931
    (&r_4)->valid_0 = crossFrame_1;
    (&r_4)->e_1 = selE_1;
    (&r_4)->x_6 = selX_1;
    (&r_4)->W_0 = 0.0f;
    (&r_4)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S239 = selE_1 - 1U;

#line 938
        thread float3 wi_5;

#line 938
        thread float3 g_3;
        thread float dist_3;

#line 939
        thread float cosi_4;

#line 939
        thread float plsa_4;

#line 939
        bool _S240 = restirLight_0(_S239, recv_1, selX_1, p_8, n_7, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_39);

#line 939
        bool _S241 = occluded_0(p_8, wi_5, dist_3 * 0.99900001287460327f, kernelContext_39);

        (&r_4)->occ_0 = _S241;
        if(!_S241)
        {

#line 948
            if(hasHistory_1)
            {
                if(kernelContext_39->params_0[int(6)] == 0U)
                {

#line 950
                    crossFrame_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 950
                }
                else
                {

#line 950
                    crossFrame_1 = false;

#line 950
                }
                uint _S242 = pixel_7 % w_6;

#line 951
                int nx_6 = int(_S242);
                uint _S243 = pixel_7 / w_6;

#line 952
                int ny_6 = int(_S243);
                if(crossFrame_1)
                {

#line 953
                    k_2 = 0U;

#line 953
                }
                else
                {

#line 953
                    k_2 = kernelContext_39->params_0[int(85)];

#line 953
                }
                int _S244 = int(kernelContext_39->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_39->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_39->params_0[int(43)] * 1759714724U)));

#line 956
                k_3 = 0U;

#line 956
                q_3 = mInit_0;
                for(;;)
                {

#line 957
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 957
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 963
                        thread int dy_3;
                        bool _S245 = sampleDiskOffset_0(_S244, &nrng_2, &dx_3, &dy_3);

#line 964
                        if(!_S245)
                        {

#line 965
                            k_3 = k_3 + 1U;

#line 957
                            continue;
                        }

#line 966
                        int nx_7 = nx_6 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_7 < int(0))
                        {

#line 968
                            hasHistory_1 = true;

#line 968
                        }
                        else
                        {

#line 968
                            hasHistory_1 = ny_7 < int(0);

#line 968
                        }

#line 968
                        if(hasHistory_1)
                        {

#line 968
                            _S224 = true;

#line 968
                        }
                        else
                        {

#line 968
                            _S224 = nx_7 >= int(w_6);

#line 968
                        }

#line 968
                        if(_S224)
                        {

#line 968
                            _S225 = true;

#line 968
                        }
                        else
                        {

#line 968
                            _S225 = ny_7 >= int(kernelContext_39->params_0[int(1)]);

#line 968
                        }

#line 968
                        if(_S225)
                        {

#line 969
                            k_3 = k_3 + 1U;

#line 957
                            continue;
                        }

#line 957
                        ny_3 = ny_7;

#line 957
                        nx_3 = nx_7;



                    }
                    else
                    {

#line 961
                        ny_3 = ny_6;

#line 961
                        nx_3 = nx_6;

#line 961
                    }

#line 971
                    uint ro_3 = restirBase_0(uint(ny_3) * w_6 + uint(nx_3), cur_0 ^ 1U);

#line 971
                    float _S246 = surf_2->alpha_3;
                    if(crossFrame_1)
                    {

#line 972
                        hasHistory_1 = k_3 == 0U;

#line 972
                    }
                    else
                    {

#line 972
                        hasHistory_1 = false;

#line 972
                    }

#line 972
                    bool _S247 = restirCompatible_0(ro_3, p_8, n_7, pHitT_3, _S246, objMat_3, hasHistory_1, kernelContext_39);

#line 972
                    if(!_S247)
                    {

#line 973
                        k_3 = k_3 + 1U;

#line 957
                        continue;
                    }

#line 974
                    float _S248 = min(*(kernelContext_39->restir_0+(ro_3 + 5U)), _S217);
                    if(_S248 <= 0.0f)
                    {

#line 976
                        k_3 = k_3 + 1U;

#line 957
                        continue;
                    }

#line 977
                    if(crossFrame_1)
                    {

#line 977
                        _S224 = k_3 == 0U;

#line 977
                    }
                    else
                    {

#line 977
                        _S224 = false;

#line 977
                    }

#line 977
                    if(_S224)
                    {

#line 977
                        selX_0 = p_8;

#line 977
                    }
                    else
                    {

#line 977
                        selX_0 = float3(*(kernelContext_39->restir_0+(ro_3 + 8U)), *(kernelContext_39->restir_0+(ro_3 + 9U)), *(kernelContext_39->restir_0+(ro_3 + 10U)));

#line 977
                    }
                    if(crossFrame_1)
                    {

#line 978
                        _S225 = k_3 == 0U;

#line 978
                    }
                    else
                    {

#line 978
                        _S225 = false;

#line 978
                    }

#line 978
                    float3 qn_0;

#line 978
                    if(_S225)
                    {

#line 978
                        qn_0 = n_7;

#line 978
                    }
                    else
                    {

#line 978
                        qn_0 = float3(*(kernelContext_39->restir_0+(ro_3 + 11U)), *(kernelContext_39->restir_0+(ro_3 + 12U)), *(kernelContext_39->restir_0+(ro_3 + 13U)));

#line 978
                    }
                    if((length(selX_0 - p_8)) < 9.9999997473787516e-05f)
                    {

#line 979
                        q_3 = q_3 + _S248;


                        k_3 = k_3 + 1U;

#line 957
                        continue;
                    }

#line 984
                    thread float3 qwi_0;

#line 984
                    thread float3 qg_0;
                    thread float qdist_0;

#line 985
                    thread float qcosi_0;

#line 985
                    thread float qplsa_0;

#line 985
                    bool _S249 = restirLight_0(_S239, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_39);

                    if(_S249)
                    {

#line 987
                        bool _S250 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_39);

#line 987
                        _S226 = !_S250;

#line 987
                    }
                    else
                    {

#line 987
                        _S226 = false;

#line 987
                    }

#line 986
                    if(_S226)
                    {

#line 986
                        phat_1 = q_3 + _S248;

#line 986
                    }
                    else
                    {

#line 986
                        phat_1 = q_3;

#line 986
                    }

#line 986
                    q_3 = phat_1;

#line 957
                    k_3 = k_3 + 1U;

#line 957
                }

#line 948
            }
            else
            {

#line 948
                q_3 = mInit_0;

#line 948
            }

#line 993
            float wOut_0 = wsum_2 / max(q_3 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 994
                hasHistory_1 = wOut_0 >= 0.0f;

#line 994
            }
            else
            {

#line 994
                hasHistory_1 = false;

#line 994
            }

#line 994
            if(hasHistory_1)
            {

#line 994
                selPhat_1 = wOut_0;

#line 994
            }
            else
            {

#line 994
                selPhat_1 = 0.0f;

#line 994
            }

#line 994
            (&r_4)->W_0 = selPhat_1;

#line 942
        }

#line 936
    }

#line 997
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_39->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_39->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_39->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_39->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S251 = kernelContext_39->restir_0+(co_2 + 4U);

#line 1002
    if((&r_4)->occ_0)
    {

#line 1002
        selPhat_1 = 0.0f;

#line 1002
    }
    else
    {

#line 1002
        selPhat_1 = (&r_4)->W_0;

#line 1002
    }

#line 1002
    *_S251 = selPhat_1;
    *(kernelContext_39->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 315
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_40)
{
    uint w_7 = kernelContext_40->params_0[int(24)];
    uint h_5 = kernelContext_40->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_40->envMarginal_0, 0U, h_5, u1_0);
    uint i_7 = sampleAlias_0(kernelContext_40->envCond_0, j_4 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_7) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 323
    float3 _S252 = envTexel_0(i_7, j_4, kernelContext_40);
    *le_0 = _S252;
    float _S253 = lum_0(_S252);

#line 325
    float _S254 = pf_0(26U, kernelContext_40);

#line 325
    *pdf_0 = _S253 * _S254;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 110
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_41)
{

#line 110
    float _S255 = pf_0(45U, kernelContext_41);

#line 110
    float _S256 = pf_0(46U, kernelContext_41);

#line 110
    float _S257 = pf_0(47U, kernelContext_41);

#line 110
    float _S258 = pf_0(48U, kernelContext_41);

#line 110
    return float4(_S255, _S256, _S257, _S258);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_9, KernelContext_0 thread* kernelContext_42)
{

#line 53
    float4 _S259 = nrcBounds_0(kernelContext_42);

#line 53
    return saturate((p_9 - _S259.xyz) * float3(_S259.w) );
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
void nrcCorner_0(float3 u_3, uint level_1, uint k_4, uint thread* slot_1, float thread* w_8)
{

    float3 s_9 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_9);
    float3 t_2 = s_9 - f_2;
    uint _S260 = k_4 & 1U;

#line 47
    uint _S261 = (k_4 >> 1U) & 1U;

#line 47
    uint _S262 = (k_4 >> 2U) & 1U;
    uint3 c_10 = uint3(f_2) + uint3(_S260, _S261, _S262);

#line 48
    float _S263;
    if(_S260 != 0U)
    {

#line 49
        _S263 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S263 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S264;

#line 49
    if(_S261 != 0U)
    {

#line 49
        _S264 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S264 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S265 = _S263 * _S264;

#line 49
    if(_S262 != 0U)
    {

#line 49
        _S263 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S263 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_8 = _S265 * _S263;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_10, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S266;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S266 = x_8;

#line 55
    }
    else
    {

#line 55
        _S266 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S266;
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
NrcAct_0 nrcForward_0(float3 p_10, float3 n_8, KernelContext_0 thread* kernelContext_43)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_5;

#line 59
    float3 _S267 = nrcUnit_0(p_10, kernelContext_43);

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
            nrcCorner_0(_S267, l_2, k_5, &slot_2, &w_9);
            float f0_2 = f0_1 + w_9 * *(kernelContext_43->restir_0+slot_2);
            float f1_1 = f1_0 + w_9 * *(kernelContext_43->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S268 = 2U * l_2;

#line 72
        (&a_5)->x_9[_S268] = f0_1;
        (&a_5)->x_9[_S268 + 1U] = f1_0;

#line 61
        l_2 = l_2 + 1U;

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
        (&a_5)->x_9[16U + k_5] = n_8[k_5];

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
        float device* _S269 = kernelContext_43->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S269;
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
            float s_10 = f0_1 + *(kernelContext_43->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_5)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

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
        float device* _S270 = kernelContext_43->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S270;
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
            float s_11 = f0_1 + *(kernelContext_43->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_5)->a1_0[k_5];

#line 87
            k_5 = k_5 + 1U;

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
        float device* _S271 = kernelContext_43->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S271;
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
            float s_12 = f0_1 + *(kernelContext_43->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_5)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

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

float3 nrcQuery_0(float3 p_11, float3 n_9, KernelContext_0 thread* kernelContext_44)
{

#line 102
    NrcAct_0 _S272 = nrcForward_0(p_11, n_9, kernelContext_44);

#line 102
    return _S272.y_3;
}


#line 196 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S273 = vh_0.x;

#line 199
    float _S274 = vh_0.y;

#line 199
    float lensq_0 = _S273 * _S273 + _S274 * _S274;

#line 199
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 200
        t1_0 = float3(- _S274, _S273, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 200
    }
    else
    {

#line 200
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 200
    }

    float r_5 = sqrt(u1_1);
    float phi_1 = 6.2831854820251465f * u2_1;
    float a_6 = r_5 * cos(phi_1);

    float s_13 = 0.5f * (1.0f + vh_0.z);
    float _S275 = 1.0f - a_6 * a_6;

#line 207
    float b_2 = (1.0f - s_13) * sqrt(_S275) + s_13 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S275 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 148
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 627
struct Hit_0
{
    bool hit_0;
    uint inst_2;
    uint prim_1;
    float t_3;
};


#line 1132
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_8, KernelContext_0 thread* kernelContext_45)
{

#line 1132
    uint k_6;

#line 1132
    int chan_1;

#line 1132
    bool alive_0;

#line 1132
    bool _S276;

#line 1132
    float dist_4;

#line 1132
    float cWrap_0;

#line 1132
    float sssLift_0;

#line 1132
    float diffVis_0;

#line 1132
    float vv_0;

#line 1132
    float3 wi_6;

#line 1132
    float3 li_0;

#line 1132
    bool _S277;

#line 1132
    bool _S278;

#line 1132
    bool chooseEnv_0;

#line 1132
    bool _S279;

#line 1132
    bool suits_0;

#line 1132
    bool ok_0;

#line 1132
    bool reDI_0;

#line 1132
    bool track_0;

#line 1132
    float _S280 = pf_0(20U, kernelContext_45);

#line 1132
    float _S281 = pf_0(21U, kernelContext_45);

#line 1132
    float _S282 = pf_0(22U, kernelContext_45);

    float3 _S283 = float3(_S280, _S281, _S282);
    bool _S284 = kernelContext_45->params_0[int(28)] != 0U;
    uint _S285 = kernelContext_45->params_0[int(5)];
    uint emitterCount_0 = kernelContext_45->params_0[int(23)];
    bool hasEnv_0 = kernelContext_45->params_0[int(24)] > 0U;

#line 1138
    float wDist_0;

    if(hasEnv_0)
    {

#line 1140
        if(emitterCount_0 > 0U)
        {

#line 1140
            wDist_0 = 0.5f;

#line 1140
        }
        else
        {

#line 1140
            wDist_0 = 1.0f;

#line 1140
        }

#line 1140
    }
    else
    {

#line 1140
        wDist_0 = 0.0f;

#line 1140
    }
    thread Rng_0 rng_5;
    (&rng_5)->state_1 = st_2->rng_0;

#line 1142
    uint cls_4 = st_2->cls_0;

#line 1142
    float3 dir_1 = st_2->dir_0;

#line 1142
    float3 org_1 = st_2->org_0;

#line 1142
    int chan_2 = st_2->chan_0;

#line 1142
    uint once_0 = 0U;

#line 1142
    float3 thr_1 = st_2->thr_0;

#line 1149
    for(;;)
    {

#line 1149
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1149
            chan_1 = chan_2;

#line 1149
            alive_0 = true;

#line 1149
            break;
        }

#line 1149
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1153
                alive_0 = depth_6 == 0U;

#line 1153
            }
            else
            {

#line 1153
                alive_0 = false;

#line 1153
            }

#line 1153
            if(alive_0)
            {

#line 1153
                alive_0 = kernelContext_45->params_0[int(36)] != 0U;

#line 1153
            }
            else
            {

#line 1153
                alive_0 = false;

#line 1153
            }

#line 1153
            if(alive_0)
            {

#line 1153
                restirClear_0(pixel_8, kernelContext_45);

#line 1153
            }


            if(depth_6 == 0U)
            {

#line 1156
                alive_0 = kernelContext_45->params_0[int(42)] != 0U;

#line 1156
            }
            else
            {

#line 1156
                alive_0 = false;

#line 1156
            }

#line 1156
            if(alive_0)
            {

#line 1156
                chan_1 = chan_2;

#line 1156
                alive_0 = false;


                break;
            }

#line 1159
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S283, kernelContext_45);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1168
                        alive_0 = depth_6 == 1U;

#line 1168
                    }
                    else
                    {

#line 1168
                        alive_0 = false;

#line 1168
                    }

#line 1168
                    if(alive_0)
                    {

#line 1168
                        wDist_0 = 1.0f;

#line 1168
                    }

#line 1168
                    float _S286 = envPdf_0(dir_1, kernelContext_45);

#line 1168
                    float pl_0 = wDist_0 * _S286;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1170
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1170
                    }
                    else
                    {

#line 1170
                        wDist_0 = 1.0f;

#line 1170
                    }

#line 1170
                    wB_0 = wDist_0;

#line 1166
                }
                else
                {

#line 1166
                    wB_0 = 1.0f;

#line 1166
                }

#line 1166
                float3 _S287 = envRadiance_0(dir_1, kernelContext_45);

#line 1166
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S287 * float3(wB_0) , kernelContext_45);

#line 1163
            }

#line 1163
            chan_1 = chan_2;

#line 1163
            alive_0 = false;

#line 1174
            break;
        }

#line 1174
        uint _S288 = hq_0->inst_2;


        uint inst_3 = hq_0->inst_2 * 16U;

#line 1177
        uint _S289 = hq_0->prim_1;
        uint tri_1 = kernelContext_45->instances_0[inst_3 + 1U] + 3U * hq_0->prim_1;
        uint vo_1 = kernelContext_45->instances_0[inst_3];
        uint _S290 = inst_3 + 4U;

#line 1180
        float3 _S291 = vertexPos_0(kernelContext_45->indices_0[tri_1] + vo_1, kernelContext_45);

#line 1180
        float3 _S292 = transformPoint_0(_S290, _S291, kernelContext_45);
        uint _S293 = tri_1 + 1U;

#line 1181
        float3 _S294 = vertexPos_0(kernelContext_45->indices_0[_S293] + vo_1, kernelContext_45);

#line 1181
        float3 _S295 = transformPoint_0(_S290, _S294, kernelContext_45);
        uint _S296 = tri_1 + 2U;

#line 1182
        float3 _S297 = vertexPos_0(kernelContext_45->indices_0[_S296] + vo_1, kernelContext_45);

#line 1182
        float3 _S298 = transformPoint_0(_S290, _S297, kernelContext_45);

        float3 _S299 = _S295 - _S292;

#line 1184
        float3 _S300 = _S298 - _S292;

#line 1184
        float3 _S301 = cross(_S299, _S300);

#line 1184
        float3 nOut_0 = normalize(_S301);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1186
        float3 ng_0;
        if(outside_1)
        {

#line 1187
            ng_0 = nOut_0;

#line 1187
        }
        else
        {

#line 1187
            ng_0 = - nOut_0;

#line 1187
        }

#line 1187
        float _S302 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S302) ;

#line 1196
        float3 e3_0 = hit_1 - _S292;
        float d11_0 = dot(_S299, _S299);
        float d12_0 = dot(_S299, _S300);
        float d22_0 = dot(_S300, _S300);
        float _S303 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S304 = dot(e3_0, _S299);

#line 1201
        float _S305 = dot(e3_0, _S300);

#line 1201
        float b1_0 = (d22_0 * _S304 - d12_0 * _S305) / _S303;
        float b2_0 = (d11_0 * _S305 - d12_0 * _S304) / _S303;

#line 1202
        float3 ns_0;

#line 1202
        float3 n_10;

#line 1202
        float3 albedo_1;

        if(kernelContext_45->params_0[int(81)] != 0U)
        {

#line 1204
            float _S306 = opacityAt_0(_S288, _S289, float2(b1_0, b2_0), kernelContext_45);


            if(_S306 < 1.0f)
            {

#line 1207
                float _S307 = Rng_next_0(&rng_5);

#line 1207
                alive_0 = _S307 >= _S306;

#line 1207
            }
            else
            {

#line 1207
                alive_0 = false;

#line 1207
            }

#line 1207
            if(alive_0)
            {
                uint miPass_0 = kernelContext_45->instances_0[inst_3 + 2U] * 32U;
                float volDens_0 = kernelContext_45->materials_0[miPass_0 + 31U];
                if(volDens_0 > 0.0f)
                {

#line 1211
                    alive_0 = outside_1;

#line 1211
                }
                else
                {

#line 1211
                    alive_0 = false;

#line 1211
                }

#line 1211
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_45->materials_0[miPass_0 + 28U], kernelContext_45->materials_0[miPass_0 + 29U], kernelContext_45->materials_0[miPass_0 + 30U]);
                    float3 _S308 = float3(1.0f) ;

#line 1214
                    float3 sigmaA_0 = ((_S308 - volAbs_0) * float3(0.23999999463558197f)  + float3(0.029999999329447746f) ) * float3(volDens_0) ;
                    float3 _S309 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1215
                    k_6 = 0U;

#line 1215
                    ns_0 = _S309;

#line 1215
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1218
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1218
                            alive_0 = false;

#line 1218
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_0;
                        (&wRay_0)->Direction_0 = dir_1;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_45->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1227
                            bool _S310 = ((&wq_0)->next());

#line 1227
                            if(_S310)
                            {
                            }
                            else
                            {

#line 1227
                                break;
                            }

#line 1227
                        }
                        uint _S311 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1228
                        if(_S311 != 1U)
                        {

#line 1228
                            alive_0 = false;
                            break;
                        }

#line 1230
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S312 = ((&wq_0)->get_committed_instance_id());

#line 1232
                        uint _S313 = ((&wq_0)->get_committed_primitive_id());

#line 1232
                        float2 _S314 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1232
                        float _S315 = opacityAt_0(_S312, _S313, _S314, kernelContext_45);
                        if(_S315 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_0 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1236
                            ns_0 = wOrg_0;

#line 1236
                            wDist_0 = wDist_1;

#line 1218
                            continue;
                        }

#line 1218
                        alive_0 = true;

#line 1218
                        wDist_0 = wDist_1;

#line 1239
                        break;
                    }
                    if(alive_0)
                    {

#line 1241
                        n_10 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1241
                    }
                    else
                    {

#line 1241
                        n_10 = float3(0.0f) ;

#line 1241
                    }
                    if(hasEnv_0)
                    {

#line 1242
                        float3 _S316 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_45);

#line 1242
                        albedo_1 = _S316;

#line 1242
                    }
                    else
                    {

#line 1242
                        albedo_1 = _S283;

#line 1242
                    }

#line 1242
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S308 - n_10) * (volAbs_0 * float3(0.2199999988079071f)  * (albedo_1 + float3(0.18000000715255737f) )), kernelContext_45);


                    if(!alive_0)
                    {

#line 1245
                        chan_1 = chan_2;

#line 1245
                        alive_0 = false;


                        break;
                    }

#line 1248
                    thr_1 = thr_1 * n_10;

#line 1211
                }

#line 1211
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1211
                chan_1 = chan_2;

#line 1211
                alive_0 = true;

#line 1253
                break;
            }

#line 1204
        }

#line 1257
        float3 p_12 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S317 = depth_6 == 1U;

#line 1258
        if(_S317)
        {

#line 1258
            alive_0 = st_2->gi_0;

#line 1258
        }
        else
        {

#line 1258
            alive_0 = false;

#line 1258
        }

#line 1258
        if(alive_0)
        {

            uint _S318 = restirBase_0(pixel_8, kernelContext_45->params_0[int(6)] & 1U);

#line 1261
            k_6 = 0U;
            for(;;)
            {

#line 1262
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1262
                    break;
                }
                *(kernelContext_45->restir_0+(_S318 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_45->restir_0+(_S318 + 19U + k_6)) = ng_0[k_6];

#line 1262
                k_6 = k_6 + 1U;

#line 1262
            }

#line 1267
            *(kernelContext_45->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1258
        }

#line 1272
        float _S319 = 1.0f - b1_0 - b2_0;

#line 1272
        float3 _S320 = vertexNormal_0(kernelContext_45->indices_0[tri_1] + vo_1, kernelContext_45);

#line 1272
        float3 _S321 = float3(_S319)  * _S320;

#line 1272
        float3 _S322 = vertexNormal_0(kernelContext_45->indices_0[_S293] + vo_1, kernelContext_45);

#line 1272
        float3 _S323 = _S321 + float3(b1_0)  * _S322;

#line 1272
        float3 _S324 = vertexNormal_0(kernelContext_45->indices_0[_S296] + vo_1, kernelContext_45);

#line 1272
        float3 nsObj_0 = _S323 + float3(b2_0)  * _S324;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1274
            float3 _S325 = transformNormal_0(_S290, nsObj_0, kernelContext_45);

            float3 ns_1 = normalize(_S325);
            if((dot(ns_1, nOut_0)) < 0.0f)
            {

#line 1277
                ns_0 = - ns_1;

#line 1277
            }
            else
            {

#line 1277
                ns_0 = ns_1;

#line 1277
            }

#line 1274
        }
        else
        {

#line 1274
            ns_0 = nOut_0;

#line 1274
        }

#line 1280
        if(outside_1)
        {

#line 1280
            n_10 = ns_0;

#line 1280
        }
        else
        {

#line 1280
            n_10 = - ns_0;

#line 1280
        }


        uint _S326 = inst_3 + 2U;

#line 1283
        uint mi_1 = kernelContext_45->instances_0[_S326] * 32U;
        float3 albedo_2 = float3(kernelContext_45->materials_0[mi_1], kernelContext_45->materials_0[mi_1 + 1U], kernelContext_45->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_45->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_45->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_45->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_45->materials_0[mi_1 + 13U]);
        float2 _S327 = float2(1.0f) ;
        float3 _S328 = float3(1.0f) ;

#line 1291
        float3 texEmission_0;

#line 1291
        float3 n_11;

#line 1291
        float3 n_12;

#line 1291
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[tri_1] + vo_1)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S329 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S293] + vo_1)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S293] + vo_1) + 1U]) - uv0_1;

#line 1297
            float2 _S330 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S296] + vo_1)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S296] + vo_1) + 1U]) - uv0_1;

#line 1297
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S329 + float2(b2_0)  * _S330;


            float _S331 = _S329.x;

#line 1300
            float _S332 = _S330.y;

#line 1300
            float _S333 = _S331 * _S332;

#line 1300
            float _S334 = _S329.y;

#line 1300
            float _S335 = _S330.x;

#line 1300
            float uvPerWorld_0 = sqrt(abs(_S333 - _S334 * _S335) / max(length(_S301), 9.99999968265522539e-21f));
            float _S336 = st_2->pathLen_0;

#line 1301
            float _S337 = pf_0(27U, kernelContext_45);

#line 1301
            float footprint_1 = _S336 * _S337 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1302
                float3 _S338 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_45);

#line 1302
                albedo_1 = albedo_2 * _S338;

#line 1302
            }
            else
            {

#line 1302
                albedo_1 = albedo_2;

#line 1302
            }

            if(texMR_0 > 0U)
            {

#line 1304
                float3 _S339 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_45);

#line 1304
                texRM_0 = _S339.yz;

#line 1304
            }
            else
            {

#line 1304
                texRM_0 = _S327;

#line 1304
            }

            if(texEm_0 > 0U)
            {

#line 1306
                float3 _S340 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_45);

#line 1306
                texEmission_0 = _S340;

#line 1306
            }
            else
            {

#line 1306
                texEmission_0 = _S328;

#line 1306
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S333 - _S335 * _S334;

#line 1311
                float3 _S341 = float3(det_0) ;
                float3 dPdu_0 = (_S299 * float3(_S332)  - _S300 * float3(_S334) ) / _S341;
                float3 dPdv_0 = (_S300 * float3(_S331)  - _S299 * float3(_S335) ) / _S341;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1315
                    _S276 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1315
                }
                else
                {

#line 1315
                    _S276 = false;

#line 1315
                }

#line 1315
                if(_S276)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1319
                        n_11 = - bt_0;

#line 1319
                    }
                    else
                    {

#line 1319
                        n_11 = bt_0;

#line 1319
                    }

#line 1319
                    float3 _S342 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_45);

                    float3 nt_0 = _S342 * float3(2.0f)  - float3(1.0f) ;
                    uint _S343 = mi_1 + 14U;

#line 1322
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_45->materials_0[_S343]))  * tg_1 + float3((nt_0.y * kernelContext_45->materials_0[_S343]))  * n_11 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1323
                        n_12 = ns_2;

#line 1323
                    }
                    else
                    {

#line 1323
                        n_12 = - ns_2;

#line 1323
                    }

#line 1323
                    n_11 = n_12;

#line 1315
                }
                else
                {

#line 1315
                    n_11 = n_10;

#line 1315
                }

#line 1308
            }
            else
            {

#line 1308
                n_11 = n_10;

#line 1308
            }

#line 1292
        }
        else
        {

#line 1292
            n_11 = n_10;

#line 1292
            texEmission_0 = _S328;

#line 1292
            texRM_0 = _S327;

#line 1292
            albedo_1 = albedo_2;

#line 1292
        }

#line 1329
        float woN_0 = dot(n_11, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1330
            n_12 = normalize(n_11 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1330
        }
        else
        {

#line 1330
            n_12 = n_11;

#line 1330
        }


        float3 _S344 = float3(kernelContext_45->materials_0[mi_1 + 3U], kernelContext_45->materials_0[mi_1 + 4U], kernelContext_45->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1335
            uint _S345 = emitMask_0(_S288, kernelContext_45);

#line 1335
            uint _S346 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_45);

#line 1335
            _S276 = (_S345 & _S346) == 0U;

#line 1335
        }
        else
        {

#line 1335
            _S276 = false;

#line 1335
        }

#line 1335
        float3 le_1;

#line 1335
        if(_S276)
        {

#line 1335
            le_1 = float3(0.0f) ;

#line 1335
        }
        else
        {

#line 1335
            le_1 = _S344;

#line 1335
        }

#line 1335
        float3 _S347 = float3(0.0f) ;

#line 1335
        bool _S348;

#line 1335
        bool _S349;

        if(any(le_1 > _S347))
        {

            uint eb_0 = kernelContext_45->instances_0[inst_3 + 3U];
            if(st_2->misPrev_0)
            {

#line 1341
                _S348 = eb_0 != 0U;

#line 1341
            }
            else
            {

#line 1341
                _S348 = false;

#line 1341
            }

#line 1341
            if(_S348)
            {
                uint e_2 = (eb_0 - 1U + _S289) * 16U;
                float _S350 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1345
                    _S349 = _S317;

#line 1345
                }
                else
                {

#line 1345
                    _S349 = false;

#line 1345
                }

#line 1345
                if(_S349)
                {

#line 1345
                    wB_0 = 1.0f;

#line 1345
                }
                else
                {

#line 1345
                    wB_0 = 1.0f - wDist_0;

#line 1345
                }

#line 1345
                float pl_1 = wB_0 * kernelContext_45->emitters_0[e_2 + 13U] * _S302 * _S302 / (kernelContext_45->emitters_0[e_2 + 12U] * _S350);

#line 1345
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1341
            }
            else
            {

#line 1341
                wB_0 = 1.0f;

#line 1341
            }

#line 1348
            float3 _S351 = thr_1 * le_1 * float3(wB_0) ;

#line 1348
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S351, kernelContext_45);
            if(_S317)
            {

#line 1349
                _S349 = st_2->gi_0;

#line 1349
            }
            else
            {

#line 1349
                _S349 = false;

#line 1349
            }

#line 1349
            if(_S349)
            {


                uint _S352 = restirScratch_0(pixel_8) + 18U;

#line 1353
                k_6 = 0U;
                for(;;)
                {

#line 1354
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1354
                        break;
                    }

#line 1355
                    float device* _S353 = kernelContext_45->restir_0+(_S352 + k_6);

#line 1355
                    *_S353 = *_S353 + _S351[k_6];

#line 1354
                    k_6 = k_6 + 1U;

#line 1354
                }

#line 1349
            }

#line 1337
        }

#line 1358
        float metallic_1 = kernelContext_45->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_45->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_45->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_45->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_45->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1363
            _S348 = transmission_2 > 0.0f;

#line 1363
        }
        else
        {

#line 1363
            _S348 = false;

#line 1363
        }

#line 1363
        float eta_2;

#line 1363
        float _S354;

#line 1363
        float3 thr_2;

#line 1363
        if(_S348)
        {


            if(chan_2 < int(0))
            {
                float _S355 = Rng_next_0(&rng_5);

#line 1369
                int _S356 = min(int(_S355 * 3.0f), int(2));
                if(_S356 == int(0))
                {

#line 1370
                    wB_0 = 1.0f;

#line 1370
                }
                else
                {

#line 1370
                    wB_0 = 0.0f;

#line 1370
                }

#line 1370
                if(_S356 == int(1))
                {

#line 1370
                    eta_2 = 1.0f;

#line 1370
                }
                else
                {

#line 1370
                    eta_2 = 0.0f;

#line 1370
                }

#line 1370
                if(_S356 == int(2))
                {

#line 1370
                    _S354 = 1.0f;

#line 1370
                }
                else
                {

#line 1370
                    _S354 = 0.0f;

#line 1370
                }

#line 1370
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S354));

#line 1370
                chan_1 = _S356;

#line 1370
                thr_2 = thr_3;

#line 1367
            }
            else
            {

#line 1367
                chan_1 = chan_2;

#line 1367
                thr_2 = thr_1;

#line 1367
            }

#line 1367
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1363
        }
        else
        {

#line 1363
            wB_0 = ior_2;

#line 1363
            chan_1 = chan_2;

#line 1363
            thr_2 = thr_1;

#line 1363
        }

#line 1376
        if(_S317)
        {

#line 1376
            _S349 = st_2->gi_0;

#line 1376
        }
        else
        {

#line 1376
            _S349 = false;

#line 1376
        }

#line 1376
        bool _S357;

#line 1376
        if(_S349)
        {

#line 1376
            _S357 = transmission_2 > 0.0f;

#line 1376
        }
        else
        {

#line 1376
            _S357 = false;

#line 1376
        }

#line 1376
        if(_S357)
        {

#line 1377
            *(kernelContext_45->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1376
        }

        float _S358 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1379
            eta_2 = wB_0;

#line 1379
        }
        else
        {

#line 1379
            eta_2 = 1.0f / wB_0;

#line 1379
        }

        float sss_0 = kernelContext_45->materials_0[mi_1 + 24U];
        float _S359 = kernelContext_45->materials_0[mi_1 + 25U];

#line 1382
        float _S360 = kernelContext_45->materials_0[mi_1 + 26U];

#line 1382
        float _S361 = kernelContext_45->materials_0[mi_1 + 27U];

#line 1382
        float3 sssRad_0 = float3(_S359, _S360, _S361);
        float sssAvgR_0 = (_S359 + _S360 + _S361) * 0.3333333432674408f;
        float sssSoft_0 = clamp(sss_0 * sssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
        bool _S362 = sss_0 > 0.0010000000474974513f;

#line 1385
        float3 nSss_0;

#line 1385
        if(_S362)
        {

#line 1385
            nSss_0 = normalize(mix(n_12, n_10, float3(sssSoft_0) ));

#line 1385
        }
        else
        {

#line 1385
            nSss_0 = n_12;

#line 1385
        }
        float _S363 = dot(nSss_0, wo_1);

#line 1386
        float3 nSss_1;

#line 1386
        if(_S363 < 0.05000000074505806f)
        {

#line 1386
            nSss_1 = normalize(nSss_0 + wo_1 * float3((0.05000000074505806f - _S363)) );

#line 1386
        }
        else
        {

#line 1386
            nSss_1 = nSss_0;

#line 1386
        }

        float _S364 = clamp(sss_0 * (0.2800000011920929f + 4.8000001907348633f * sssAvgR_0), 0.0f, 0.72000002861022949f);
        float _S365 = max(_S359, max(_S360, _S361));

#line 1389
        float3 _S366;
        if(_S365 > 9.9999997473787516e-06f)
        {

#line 1390
            _S366 = sssRad_0 / float3(_S365) ;

#line 1390
        }
        else
        {

#line 1390
            _S366 = _S328;

#line 1390
        }

#line 1390
        float3 n_13;
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 1391
            n_13 = normalize(mix(n_12, n_10, float3((sssSoft_0 * 0.64999997615814209f)) ));

#line 1391
        }
        else
        {

#line 1391
            n_13 = n_12;

#line 1391
        }


        thread float3 T_2;

#line 1394
        thread float3 B_2;
        basis_0(n_13, &T_2, &B_2);
        float _S367 = max(dot(wo_1, n_13), 9.9999997473787516e-05f);

#line 1396
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S367);
        float fSel_1 = fresnelDielectric_0(_S367, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_1;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S358;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1408
        bool _S368;
        if(kernelContext_45->params_0[int(29)] != 0U)
        {

#line 1409
            _S368 = transmission_2 > 0.0f;

#line 1409
        }
        else
        {

#line 1409
            _S368 = false;

#line 1409
        }

#line 1409
        bool _S369;

#line 1409
        if(_S368)
        {

#line 1409
            _S369 = rough_1 > 0.0f;

#line 1409
        }
        else
        {

#line 1409
            _S369 = false;

#line 1409
        }

#line 1409
        if(_S369)
        {

#line 1409
            float _S370 = dielectricAlbedo_0(_S367, rough_1, wB_0, outside_1, kernelContext_45);
            (&surf_3)->tComp_0 = 1.0f / max(_S370, 0.10000000149011612f);

#line 1409
        }


        if(outside_1)
        {

#line 1412
            _S354 = kernelContext_45->materials_0[mi_1 + 15U];

#line 1412
        }
        else
        {

#line 1412
            _S354 = 0.0f;

#line 1412
        }

#line 1412
        (&surf_3)->coat_0 = _S354;
        uint _S371 = mi_1 + 16U;

#line 1413
        (&surf_3)->coatAlpha_0 = max(kernelContext_45->materials_0[_S371] * kernelContext_45->materials_0[_S371], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S367, 1.5f);
        (&surf_3)->coatP_0 = _S354 * coatF_0;

#line 1415
        float3 _S372;
        if(outside_1)
        {

#line 1416
            _S372 = float3(kernelContext_45->materials_0[mi_1 + 18U], kernelContext_45->materials_0[mi_1 + 19U], kernelContext_45->materials_0[mi_1 + 20U]);

#line 1416
        }
        else
        {

#line 1416
            _S372 = float3(0.0f) ;

#line 1416
        }

#line 1416
        (&surf_3)->sheenColor_0 = _S372;
        float _S373 = max(_S372.x, max(_S372.y, _S372.z));
        float _S374 = max(kernelContext_45->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S374 * _S374;

#line 1419
        float _S375;
        if(_S373 > 0.0f)
        {

#line 1420
            float _S376 = sheenAlbedo_0(_S367, _S374, kernelContext_45);

#line 1420
            _S375 = _S373 * _S376;

#line 1420
        }
        else
        {

#line 1420
            _S375 = 0.0f;

#line 1420
        }

#line 1420
        (&surf_3)->sheenP_0 = _S375;

#line 1420
        bool _S377;



        if(nrcCompiled_0)
        {

#line 1424
            _S377 = kernelContext_45->params_0[int(44)] != 0U;

#line 1424
        }
        else
        {

#line 1424
            _S377 = false;

#line 1424
        }

#line 1424
        bool _S378;

#line 1424
        if(_S377)
        {

#line 1424
            _S378 = _S317;

#line 1424
        }
        else
        {

#line 1424
            _S378 = false;

#line 1424
        }

#line 1424
        bool _S379;

#line 1424
        if(_S378)
        {

#line 1424
            _S379 = cls_4 == 0U;

#line 1424
        }
        else
        {

#line 1424
            _S379 = false;

#line 1424
        }

#line 1424
        bool _S380;

#line 1424
        if(_S379)
        {

#line 1424
            _S380 = !st_2->gi_0;

#line 1424
        }
        else
        {

#line 1424
            _S380 = false;

#line 1424
        }

#line 1424
        bool _S381;

#line 1424
        if(_S380)
        {

#line 1424
            bool _S382 = nrcFallback_0(pixel_8, kernelContext_45);

#line 1424
            _S381 = !_S382;

#line 1424
        }
        else
        {

#line 1424
            _S381 = false;

#line 1424
        }

#line 1424
        bool _S383;
        if(_S381)
        {

#line 1425
            _S383 = metallic_1 == 0.0f;

#line 1425
        }
        else
        {

#line 1425
            _S383 = false;

#line 1425
        }

#line 1425
        bool _S384;

#line 1425
        if(_S383)
        {

#line 1425
            _S384 = transmission_2 == 0.0f;

#line 1425
        }
        else
        {

#line 1425
            _S384 = false;

#line 1425
        }

#line 1425
        bool _S385;

#line 1425
        if(_S384)
        {

#line 1425
            _S385 = ((&surf_3)->coat_0) == 0.0f;

#line 1425
        }
        else
        {

#line 1425
            _S385 = false;

#line 1425
        }

#line 1425
        bool nrcCut_0;

#line 1425
        if(_S385)
        {

#line 1425
            nrcCut_0 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1425
        }
        else
        {

#line 1425
            nrcCut_0 = false;

#line 1425
        }

#line 1425
        k_6 = 0U;



        for(;;)
        {

#line 1429
            if(k_6 < _S285)
            {
            }
            else
            {

#line 1429
                break;
            }
            uint o_7 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_45->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_45->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_45->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_45->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1436
                if(_S284)
                {

#line 1436
                    _S277 = depth_6 == 0U;

#line 1436
                }
                else
                {

#line 1436
                    _S277 = false;

#line 1436
                }

#line 1436
                _S277 = !_S277;

#line 1436
            }
            else
            {

#line 1436
                _S277 = false;

#line 1436
            }

#line 1436
            if(_S277)
            {

#line 1437
                k_6 = k_6 + 1U;

#line 1429
                continue;
            }

#line 1439
            uint _S386 = kernelContext_45->lights_0[o_7 + 14U];

#line 1439
            uint _S387 = recvMask_0(_S288, kernelContext_45);

#line 1439
            if((_S386 & _S387) == 0U)
            {

#line 1440
                k_6 = k_6 + 1U;

#line 1429
                continue;
            }

#line 1444
            if(kernelContext_45->lights_0[o_7] == 1U)
            {

#line 1444
                _S278 = true;

#line 1444
            }
            else
            {

#line 1444
                _S278 = virt_0;

#line 1444
            }

#line 1444
            if(_S278)
            {

#line 1444
                wi_6 = - normalize(vec_0);

#line 1444
                dist_4 = 1.00000001504746622e+30f;

#line 1444
                li_0 = col_0;

#line 1444
            }
            else
            {

#line 1452
                float3 toL_1 = vec_0 - p_12;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S388 = o_7 + 15U;

#line 1457
                if(kernelContext_45->lights_0[_S388] != 0U)
                {

#line 1457
                    float _S389 = iesFactor_0(kernelContext_45->lights_0[_S388] - 1U, - wi_7, kernelContext_45);

#line 1457
                    wi_6 = li_1 * float3(_S389) ;

#line 1457
                }
                else
                {

#line 1457
                    wi_6 = li_1;

#line 1457
                }

                if(kernelContext_45->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_45->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_45->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_45->lights_0[o_7 + 12U]))));

#line 1462
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1459
                }
                else
                {

#line 1459
                    li_0 = wi_6;

#line 1459
                }

#line 1459
                wi_6 = wi_7;

#line 1459
                dist_4 = dist_5;

#line 1444
            }

#line 1466
            float c_11 = dot(n_13, wi_6);
            float cSssRaw_0 = dot(nSss_1, wi_6);
            if(_S362)
            {

#line 1468
                float _S390 = 1.0f + _S364;

#line 1468
                cWrap_0 = max(0.0f, (cSssRaw_0 + _S364) / (_S390 * _S390));

#line 1468
            }
            else
            {

#line 1468
                cWrap_0 = max(c_11, 0.0f);

#line 1468
            }
            bool _S391 = c_11 > 0.0f;

#line 1469
            if(_S391)
            {

#line 1469
                chooseEnv_0 = true;

#line 1469
            }
            else
            {

#line 1469
                if(_S362)
                {

#line 1469
                    chooseEnv_0 = cWrap_0 > 0.0f;

#line 1469
                }
                else
                {

#line 1469
                    chooseEnv_0 = false;

#line 1469
                }

#line 1469
            }

#line 1469
            if(chooseEnv_0)
            {

#line 1469
                bool _S392 = occluded_0(p_12, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_45);


                if(_S284)
                {

#line 1472
                    track_0 = depth_6 == 0U;

#line 1472
                }
                else
                {

#line 1472
                    track_0 = false;

#line 1472
                }
                if(_S362)
                {

#line 1473
                    sssLift_0 = 0.23999999463558197f * sss_0 * clamp(sssAvgR_0 * 12.0f, 0.20000000298023224f, 1.0f);

#line 1473
                }
                else
                {

#line 1473
                    sssLift_0 = 0.0f;

#line 1473
                }
                if(_S392)
                {

#line 1474
                    if(_S362)
                    {

#line 1474
                        diffVis_0 = sssLift_0 * sss_0;

#line 1474
                    }
                    else
                    {

#line 1474
                        diffVis_0 = 0.0f;

#line 1474
                    }

#line 1474
                }
                else
                {

#line 1474
                    diffVis_0 = 1.0f;

#line 1474
                }
                if(!_S392)
                {

#line 1475
                    _S279 = true;

#line 1475
                }
                else
                {

#line 1475
                    _S279 = track_0;

#line 1475
                }

#line 1475
                if(_S279)
                {

#line 1475
                    suits_0 = true;

#line 1475
                }
                else
                {

#line 1475
                    suits_0 = diffVis_0 > 0.0f;

#line 1475
                }

#line 1475
                if(suits_0)
                {
                    thread Lobes_0 l_3;
                    float3 _S393 = float3(0.0f) ;

#line 1478
                    (&l_3)->diffuse_0 = _S393;
                    (&l_3)->specular_1 = _S393;
                    if(_S391)
                    {

#line 1481
                        float3 _S394 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_11);

#line 1481
                        thread Surface_0 _S395 = surf_3;

#line 1481
                        Lobes_0 _S396 = evalLobes_0(&_S395, woL_6, _S394, kernelContext_45);

#line 1481
                        l_3 = _S396;

#line 1480
                    }

                    if(_S362)
                    {

#line 1482
                        ok_0 = cWrap_0 > 0.0f;

#line 1482
                    }
                    else
                    {

#line 1482
                        ok_0 = false;

#line 1482
                    }

#line 1482
                    if(ok_0)
                    {



                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, (&surf_3)->albedo_0 * float3(((1.0f - (&surf_3)->metallic_0) * (1.0f - (&surf_3)->transmission_1) * (1.0f - (&surf_3)->fSel_0) * (1.0f - (&surf_3)->coatP_0) / 3.1415927410125732f))  * float3(cWrap_0)  * mix(_S328, float3(0.69999998807907104f)  + float3(0.30000001192092896f)  * _S366, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 1482
                    }

#line 1489
                    float3 cd_1 = thr_2 * (&l_3)->diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * (&l_3)->specular_1 * li_0;
                    if(!virt_0)
                    {
                        float3 addD_0 = cd_1 * float3(diffVis_0) ;

#line 1493
                        float3 addS_0;
                        if(_S392)
                        {

#line 1494
                            addS_0 = _S393;

#line 1494
                        }
                        else
                        {

#line 1494
                            addS_0 = cs_1;

#line 1494
                        }
                        if(any(addD_0 > _S347))
                        {

#line 1495
                            reDI_0 = true;

#line 1495
                        }
                        else
                        {

#line 1495
                            reDI_0 = any(addS_0 > _S347);

#line 1495
                        }

#line 1495
                        if(reDI_0)
                        {

#line 1495
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, addD_0 + addS_0, addD_0, addS_0, kernelContext_45);

#line 1495
                        }

#line 1491
                    }

#line 1498
                    if(track_0)
                    {

#line 1498
                        reDI_0 = _S391;

#line 1498
                    }
                    else
                    {

#line 1498
                        reDI_0 = false;

#line 1498
                    }

#line 1498
                    if(reDI_0)
                    {
                        if(virt_0)
                        {

#line 1500
                            vv_0 = 0.0f;

#line 1500
                        }
                        else
                        {

#line 1500
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1500
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;

#line 1501
                        float _S397;
                        if(_S392)
                        {

#line 1502
                            _S397 = 0.0f;

#line 1502
                        }
                        else
                        {

#line 1502
                            _S397 = vv_0;

#line 1502
                        }

#line 1502
                        st_2->visLit_0 = st_2->visLit_0 + _S397;
                        uint _S398 = kernelContext_45->lights_0[o_7 + 13U];

#line 1503
                        float3 _S399 = float3(c_11) ;

#line 1503
                        float3 _S400 = cd_1 / _S399;

#line 1503
                        float3 _S401 = cs_1 / _S399;

#line 1503
                        float _S402;

#line 1503
                        if(_S392)
                        {

#line 1503
                            _S402 = 0.0f;

#line 1503
                        }
                        else
                        {

#line 1503
                            _S402 = 1.0f;

#line 1503
                        }

#line 1503
                        float _S403;

#line 1503
                        if(_S392)
                        {

#line 1503
                            _S403 = 0.0f;

#line 1503
                        }
                        else
                        {

#line 1503
                            _S403 = c_11;

#line 1503
                        }

#line 1503
                        addSlot_0(pixel_8, _S398, _S400, _S401, wi_6, _S402, _S403, kernelContext_45);

#line 1498
                    }

#line 1475
                }

#line 1469
            }

#line 1429
            k_6 = k_6 + 1U;

#line 1429
        }

#line 1512
        uint _S404 = _S288 + 1U;

#line 1512
        uint objMat_4 = packObjMat_0(_S404, kernelContext_45->instances_0[_S326] + 1U);

#line 1512
        float _S405 = pf_0(11U, kernelContext_45);

#line 1512
        float _S406 = pf_0(15U, kernelContext_45);

#line 1512
        float _S407 = pf_0(19U, kernelContext_45);
        float3 camOrg_0 = float3(_S405, _S406, _S407);

#line 1513
        float _S408 = pf_0(10U, kernelContext_45);

#line 1513
        float _S409 = pf_0(14U, kernelContext_45);

#line 1513
        float _S410 = pf_0(18U, kernelContext_45);

        float _S411 = max(dot(p_12 - camOrg_0, - float3(_S408, _S409, _S410)), 0.0f);
        if(restirCompiled_0)
        {

#line 1516
            _S277 = depth_6 == 0U;

#line 1516
        }
        else
        {

#line 1516
            _S277 = false;

#line 1516
        }

#line 1516
        if(_S277)
        {

#line 1516
            _S278 = kernelContext_45->params_0[int(36)] != 0U;

#line 1516
        }
        else
        {

#line 1516
            _S278 = false;

#line 1516
        }

#line 1516
        bool refracted_0;

#line 1516
        if(_S278)
        {

#line 1516
            float _S412 = pf_0(3U, kernelContext_45);

            if(_S412 == 0.0f)
            {

#line 1518
                chooseEnv_0 = transmission_2 == 0.0f;

#line 1518
            }
            else
            {

#line 1518
                chooseEnv_0 = false;

#line 1518
            }

#line 1518
            if(chooseEnv_0)
            {

#line 1518
                _S279 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1518
            }
            else
            {

#line 1518
                _S279 = false;

#line 1518
            }
            if(_S279)
            {

#line 1519
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1519
                    suits_0 = true;

#line 1519
                }
                else
                {

#line 1519
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1519
                }

#line 1519
            }
            else
            {

#line 1519
                suits_0 = false;

#line 1519
            }
            if(suits_0)
            {

#line 1520
                ok_0 = (kernelContext_45->params_0[int(36)] & 1U) != 0U;

#line 1520
            }
            else
            {

#line 1520
                ok_0 = false;

#line 1520
            }

#line 1520
            if(ok_0)
            {

#line 1520
                reDI_0 = emitterCount_0 > 0U;

#line 1520
            }
            else
            {

#line 1520
                reDI_0 = false;

#line 1520
            }

            if(suits_0)
            {

#line 1522
                refracted_0 = (kernelContext_45->params_0[int(36)] & 2U) != 0U;

#line 1522
            }
            else
            {

#line 1522
                refracted_0 = false;

#line 1522
            }

#line 1522
            if(refracted_0)
            {

#line 1522
                track_0 = !_S284;

#line 1522
            }
            else
            {

#line 1522
                track_0 = false;

#line 1522
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 1525
                restirGbuffer_0(pixel_8, p_12, n_13, _S411, (&surf_3)->alpha_3, objMat_4, kernelContext_45);


                if(track_0)
                {

#line 1528
                    thread Surface_0 _S413 = surf_3;

#line 1528
                    restirGIPrepare_0(pixel_8, objMat_4, p_12, n_13, _S411, &_S413, T_2, B_2, woL_6, &rng_5, kernelContext_45);

#line 1528
                }

#line 1525
            }
            else
            {

#line 1525
                restirClear_0(pixel_8, kernelContext_45);

#line 1525
            }

#line 1516
        }
        else
        {

#line 1516
            reDI_0 = false;

#line 1516
        }

#line 1534
        if(reDI_0)
        {

#line 1534
            uint _S414 = recvMask_0(_S288, kernelContext_45);

#line 1534
            thread Surface_0 _S415 = surf_3;

#line 1534
            RestirPick_0 _S416 = restirDI_0(pixel_8, _S414, objMat_4, p_12, n_13, _S411, &_S415, T_2, B_2, woL_6, &rng_5, kernelContext_45);


            if(_S416.valid_0)
            {


                uint _S417 = _S416.e_1 - 1U;

#line 1541
                uint _S418 = recvMask_0(_S288, kernelContext_45);

#line 1539
                thread float3 wi_8;

#line 1539
                thread float3 g_4;
                thread float dist_6;

#line 1540
                thread float cosi_5;

#line 1540
                thread float plsa_5;

#line 1540
                bool _S419 = restirLight_0(_S417, _S418, _S416.x_6, p_12, n_13, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_45);


                bool _S420 = !_S416.occ_0;

#line 1543
                if(_S420)
                {

#line 1543
                    chooseEnv_0 = true;

#line 1543
                }
                else
                {

#line 1543
                    chooseEnv_0 = _S284;

#line 1543
                }

#line 1543
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1545
                    thread Surface_0 _S421 = surf_3;

#line 1545
                    float _S422 = restirMis_0(&_S421, woL_6, wiL_6, plsa_5);

#line 1545
                    thread Surface_0 _S423 = surf_3;

#line 1545
                    Lobes_0 _S424 = evalLobes_0(&_S423, woL_6, wiL_6, kernelContext_45);

#line 1545
                    float3 _S425 = float3((_S422 * _S416.W_0)) ;


                    float3 cd_2 = thr_2 * _S424.diffuse_0 * g_4 * _S425;
                    float3 cs_2 = thr_2 * _S424.specular_1 * g_4 * _S425;
                    if(_S420)
                    {

#line 1550
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_45);

#line 1550
                    }

                    if(_S284)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S416.occ_0)
                        {

#line 1556
                            dist_4 = 0.0f;

#line 1556
                        }
                        else
                        {

#line 1556
                            dist_4 = vv_1;

#line 1556
                        }

#line 1556
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S426 = cd_2 / float3(cosi_5) ;

#line 1557
                        float3 _S427 = cs_2 / float3(cosi_5) ;

#line 1557
                        float3 _S428 = wi_8;

#line 1557
                        if(_S416.occ_0)
                        {

#line 1557
                            cWrap_0 = 0.0f;

#line 1557
                        }
                        else
                        {

#line 1557
                            cWrap_0 = 1.0f;

#line 1557
                        }

#line 1557
                        if(_S416.occ_0)
                        {

#line 1557
                            sssLift_0 = 0.0f;

#line 1557
                        }
                        else
                        {

#line 1557
                            sssLift_0 = cosi_5;

#line 1557
                        }

#line 1557
                        addSlot_0(pixel_8, 3U, _S426, _S427, _S428, cWrap_0, sssLift_0, kernelContext_45);

#line 1552
                    }

#line 1543
                }

#line 1537
            }

#line 1534
        }

#line 1564
        float chooseLight_0 = Rng_next_0(&rng_5);
        if(reDI_0)
        {

#line 1565
            if(hasEnv_0)
            {

#line 1565
                dist_4 = 1.0f;

#line 1565
            }
            else
            {

#line 1565
                dist_4 = 0.0f;

#line 1565
            }

#line 1565
        }
        else
        {

#line 1565
            dist_4 = wDist_0;

#line 1565
        }
        if(hasEnv_0)
        {

#line 1566
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1566
        }
        else
        {

#line 1566
            chooseEnv_0 = false;

#line 1566
        }
        if(emitterCount_0 > 0U)
        {

#line 1567
            _S279 = !chooseEnv_0;

#line 1567
        }
        else
        {

#line 1567
            _S279 = false;

#line 1567
        }

#line 1567
        if(_S279)
        {

#line 1567
            suits_0 = !reDI_0;

#line 1567
        }
        else
        {

#line 1567
            suits_0 = false;

#line 1567
        }

#line 1567
        if(suits_0)
        {
            float ue_1 = Rng_next_0(&rng_5);
            float ua_1 = Rng_next_0(&rng_5);
            float ub_1 = Rng_next_0(&rng_5);

            uint e_3 = sampleAlias_0(kernelContext_45->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_7 = float3(kernelContext_45->emitters_0[e_3], kernelContext_45->emitters_0[e_3 + 1U], kernelContext_45->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_45->emitters_0[e_3 + 3U], kernelContext_45->emitters_0[e_3 + 4U], kernelContext_45->emitters_0[e_3 + 5U]);
            float3 c_12 = float3(kernelContext_45->emitters_0[e_3 + 6U], kernelContext_45->emitters_0[e_3 + 7U], kernelContext_45->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_7 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_12 * float3((su_1 * ub_1))  - p_12;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_7, c_12 - a_7)), wi_9));
            float cosi_6 = dot(n_13, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1585
                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1585
            }
            else
            {

#line 1585
                ok_0 = false;

#line 1585
            }

#line 1585
            if(ok_0)
            {

#line 1585
                uint _S429 = (as_type<uint>((kernelContext_45->emitters_0[e_3 + 14U])));

#line 1585
                uint _S430 = recvMask_0(_S288, kernelContext_45);

#line 1585
                refracted_0 = (_S429 & _S430) != 0U;

#line 1585
            }
            else
            {

#line 1585
                refracted_0 = false;

#line 1585
            }

#line 1585
            if(refracted_0)
            {

#line 1585
                bool _S431 = occluded_0(p_12, wi_9, dist_7 * 0.99900001287460327f, kernelContext_45);


                if(_S284)
                {

#line 1588
                    track_0 = depth_6 == 0U;

#line 1588
                }
                else
                {

#line 1588
                    track_0 = false;

#line 1588
                }
                bool _S432 = !_S431;

#line 1589
                bool _S433;

#line 1589
                if(_S432)
                {

#line 1589
                    _S433 = true;

#line 1589
                }
                else
                {

#line 1589
                    _S433 = track_0;

#line 1589
                }

#line 1589
                if(_S433)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_45->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_45->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1592
                    thread Surface_0 _S434 = surf_3;

#line 1592
                    float _S435 = reflectivePdf_0(&_S434, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1594
                        cWrap_0 = 1.0f;

#line 1594
                    }
                    else
                    {

#line 1594
                        float _S436 = pl_2 * pl_2;

#line 1594
                        cWrap_0 = _S436 / (_S436 + _S435 * _S435);

#line 1594
                    }
                    float3 le_2 = float3(kernelContext_45->emitters_0[e_3 + 9U], kernelContext_45->emitters_0[e_3 + 10U], kernelContext_45->emitters_0[e_3 + 11U]);

#line 1595
                    thread Surface_0 _S437 = surf_3;

#line 1595
                    Lobes_0 _S438 = evalLobes_0(&_S437, woL_6, wiL_7, kernelContext_45);

#line 1595
                    float3 _S439 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S438.diffuse_0 * le_2 / _S439 * float3(cWrap_0) ;
                    float3 cs_3 = thr_2 * _S438.specular_1 * le_2 / _S439 * float3(cWrap_0) ;
                    if(_S432)
                    {

#line 1599
                        thread Surface_0 _S440 = surf_3;

#line 1599
                        float3 _S441 = evalReflective_0(&_S440, woL_6, wiL_7, kernelContext_45);

#line 1599
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, thr_2 * _S441 * le_2 / _S439 * float3(cWrap_0) , cd_3, cs_3, kernelContext_45);

#line 1599
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S431)
                        {

#line 1605
                            sssLift_0 = 0.0f;

#line 1605
                        }
                        else
                        {

#line 1605
                            sssLift_0 = vv_2;

#line 1605
                        }

#line 1605
                        st_2->visLit_0 = st_2->visLit_0 + sssLift_0;

#line 1605
                        float3 _S442 = float3(cosi_6) ;
                        float3 _S443 = cd_3 / _S442;

#line 1606
                        float3 _S444 = cs_3 / _S442;

#line 1606
                        if(_S431)
                        {

#line 1606
                            diffVis_0 = 0.0f;

#line 1606
                        }
                        else
                        {

#line 1606
                            diffVis_0 = 1.0f;

#line 1606
                        }

#line 1606
                        if(_S431)
                        {

#line 1606
                            vv_0 = 0.0f;

#line 1606
                        }
                        else
                        {

#line 1606
                            vv_0 = cosi_6;

#line 1606
                        }

#line 1606
                        addSlot_0(pixel_8, 3U, _S443, _S444, wi_9, diffVis_0, vv_0, kernelContext_45);

#line 1601
                    }

#line 1589
                }

#line 1585
            }

#line 1567
        }

#line 1612
        if(chooseEnv_0)
        {
            float e1_0 = Rng_next_0(&rng_5);
            float e2_0 = Rng_next_0(&rng_5);
            float e3_1 = Rng_next_0(&rng_5);
            float e4_0 = Rng_next_0(&rng_5);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1619
            float3 _S445 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_45);

            float cosi_7 = dot(n_13, _S445);
            if(pdfE_0 > 0.0f)
            {

#line 1622
                ok_0 = cosi_7 > 0.0f;

#line 1622
            }
            else
            {

#line 1622
                ok_0 = false;

#line 1622
            }

#line 1622
            if(ok_0)
            {

#line 1622
                bool _S446 = occluded_0(p_12, _S445, 1.00000001504746622e+30f, kernelContext_45);


                if(_S284)
                {

#line 1625
                    track_0 = depth_6 == 0U;

#line 1625
                }
                else
                {

#line 1625
                    track_0 = false;

#line 1625
                }
                bool _S447 = !_S446;

#line 1626
                if(_S447)
                {

#line 1626
                    refracted_0 = true;

#line 1626
                }
                else
                {

#line 1626
                    refracted_0 = track_0;

#line 1626
                }

#line 1626
                if(refracted_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S445, T_2), dot(_S445, B_2), cosi_7);

#line 1629
                    thread Surface_0 _S448 = surf_3;

#line 1629
                    float _S449 = reflectivePdf_0(&_S448, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1631
                        cWrap_0 = 1.0f;

#line 1631
                    }
                    else
                    {

#line 1631
                        float _S450 = pl_3 * pl_3;

#line 1631
                        cWrap_0 = _S450 / (_S450 + _S449 * _S449);

#line 1631
                    }

#line 1631
                    thread Surface_0 _S451 = surf_3;

#line 1631
                    Lobes_0 _S452 = evalLobes_0(&_S451, woL_6, wiL_8, kernelContext_45);

#line 1631
                    float3 _S453 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S452.diffuse_0 * leE_0 / _S453 * float3(cWrap_0) ;
                    float3 cs_4 = thr_2 * _S452.specular_1 * leE_0 / _S453 * float3(cWrap_0) ;
                    if(_S447)
                    {

#line 1635
                        thread Surface_0 _S454 = surf_3;

#line 1635
                        float3 _S455 = evalReflective_0(&_S454, woL_6, wiL_8, kernelContext_45);

#line 1635
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, thr_2 * _S455 * leE_0 / _S453 * float3(cWrap_0) , cd_4, cs_4, kernelContext_45);

#line 1635
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S446)
                        {

#line 1641
                            sssLift_0 = 0.0f;

#line 1641
                        }
                        else
                        {

#line 1641
                            sssLift_0 = vv_3;

#line 1641
                        }

#line 1641
                        st_2->visLit_0 = st_2->visLit_0 + sssLift_0;
                        if(kernelContext_45->params_0[int(41)] == 0U)
                        {

#line 1642
                            float3 _S456 = float3(cosi_7) ;
                            float3 _S457 = cd_4 / _S456;

#line 1643
                            float3 _S458 = cs_4 / _S456;

#line 1643
                            if(_S446)
                            {

#line 1643
                                diffVis_0 = 0.0f;

#line 1643
                            }
                            else
                            {

#line 1643
                                diffVis_0 = 1.0f;

#line 1643
                            }

#line 1643
                            if(_S446)
                            {

#line 1643
                                vv_0 = 0.0f;

#line 1643
                            }
                            else
                            {

#line 1643
                                vv_0 = cosi_7;

#line 1643
                            }

#line 1643
                            addSlot_0(pixel_8, 3U, _S457, _S458, _S445, diffVis_0, vv_0, kernelContext_45);

#line 1642
                        }

#line 1637
                    }

#line 1626
                }

#line 1622
            }

#line 1612
        }

#line 1649
        if(nrcCut_0)
        {

            float3 _S459 = thr_2 * albedo_1 * float3((1.0f - fSel_1)) ;

#line 1652
            float3 _S460 = nrcQuery_0(p_12, n_13, kernelContext_45);

#line 1652
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S459 * _S460, kernelContext_45);

#line 1652
            alive_0 = false;

#line 1652
            thr_1 = thr_2;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_5);
        float u1_3 = Rng_next_0(&rng_5);
        float u2_3 = Rng_next_0(&rng_5);
        float u3_1 = Rng_next_0(&rng_5);

#line 1668
        if(((&surf_3)->coat_0) > 0.0f)
        {

#line 1668
            float _S461 = Rng_next_0(&rng_5);

#line 1668
            cWrap_0 = _S461;

#line 1668
        }
        else
        {

#line 1668
            cWrap_0 = 1.0f;

#line 1668
        }
        if(((&surf_3)->sheenP_0) > 0.0f)
        {

#line 1669
            float _S462 = Rng_next_0(&rng_5);

#line 1669
            sssLift_0 = _S462;

#line 1669
        }
        else
        {

#line 1669
            sssLift_0 = 1.0f;

#line 1669
        }

#line 1669
        uint lobeCls_0;
        if(cWrap_0 < ((&surf_3)->coatP_0))
        {
            float3 h_6 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_6);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_6 - woL_6;
            float _S463 = wiL_9.z;
            float3 _S464 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S463, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1676
            ok_0 = _S463 > 0.0f;

#line 1676
            lobeCls_0 = 1U;

#line 1676
            refracted_0 = false;

#line 1676
            wi_6 = wiL_9;

#line 1676
            li_0 = _S464;

#line 1670
        }
        else
        {

#line 1678
            if(sssLift_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S465 = wiL_10.z;

#line 1683
                float3 _S466 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S367, _S465, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S465 * (&surf_3)->sheenP_0)) ;

#line 1683
                ok_0 = true;

#line 1683
                lobeCls_0 = 1U;

#line 1683
                refracted_0 = false;

#line 1683
                wi_6 = wiL_10;

#line 1683
                li_0 = _S466;

#line 1678
            }
            else
            {

#line 1685
                if(lobe_0 < metallic_1)
                {
                    float3 h_7 = sampleVndf_0(woL_6, _S358, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_7);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_7 - woL_6;
                    float _S467 = wiL_11.z;

#line 1690
                    bool _S468 = _S467 > 0.0f;
                    float3 _S469 = schlick_0(albedo_1, woh_1);

#line 1691
                    thread Surface_0 _S470 = surf_3;

#line 1691
                    float3 _S471 = multiscatterFactor_0(&_S470, _S367, kernelContext_45);

#line 1691
                    float3 _S472 = _S469 * _S471 * float3(G1_0(max(_S467, 0.0f), _S358)) ;

#line 1691
                    ok_0 = _S468;

#line 1691
                    lobeCls_0 = 1U;

#line 1691
                    refracted_0 = false;

#line 1691
                    wi_6 = wiL_11;

#line 1691
                    li_0 = _S472;

#line 1685
                }
                else
                {

#line 1693
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_8 = sampleVndf_0(woL_6, _S358, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_8);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_8 - woL_6;
                            float _S473 = wiL_12.z;
                            float3 _S474 = float3((G1_0(max(_S473, 0.0f), _S358) * (&surf_3)->tComp_0)) ;

#line 1701
                            ok_0 = _S473 > 0.0f;

#line 1701
                            lobeCls_0 = 1U;

#line 1701
                            refracted_0 = false;

#line 1701
                            wi_6 = wiL_12;

#line 1701
                            li_0 = _S474;

#line 1697
                        }
                        else
                        {

#line 1705
                            float r_7 = 1.0f / eta_2;
                            float k_7 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1706
                            float3 _S475 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S475 + float3((r_7 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_8;
                            float _S476 = wiL_13.z;

#line 1708
                            if(_S476 < 0.0f)
                            {

#line 1708
                                ok_0 = k_7 > 0.0f;

#line 1708
                            }
                            else
                            {

#line 1708
                                ok_0 = false;

#line 1708
                            }



                            float3 _S477 = albedo_1 * float3(G1_0(max(- _S476, 0.0f), _S358))  * _S475 * _S475 * float3((&surf_3)->tComp_0) ;

#line 1712
                            lobeCls_0 = 2U;

#line 1712
                            refracted_0 = true;

#line 1712
                            wi_6 = wiL_13;

#line 1712
                            li_0 = _S477;

#line 1697
                        }

#line 1693
                    }
                    else
                    {

#line 1715
                        if(u3_1 < fSel_1)
                        {
                            float3 h_9 = sampleVndf_0(woL_6, _S358, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_9);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_9 - woL_6;
                            float _S478 = wiL_14.z;
                            float3 _S479 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S478, 0.0f), _S358))) ;

#line 1721
                            ok_0 = _S478 > 0.0f;

#line 1721
                            lobeCls_0 = 1U;

#line 1721
                            wi_6 = wiL_14;

#line 1721
                            li_0 = _S479;

#line 1715
                        }
                        else
                        {

#line 1725
                            float3 _S480 = cosineLocal_0(u1_3, u2_3);

#line 1725
                            ok_0 = true;

#line 1725
                            lobeCls_0 = 0U;

#line 1725
                            wi_6 = _S480;

#line 1725
                            li_0 = albedo_1;

#line 1715
                        }

#line 1715
                        refracted_0 = false;

#line 1693
                    }

#line 1685
                }

#line 1678
            }

#line 1670
        }

#line 1729
        if(!ok_0)
        {

#line 1729
            alive_0 = false;

#line 1729
            thr_1 = thr_2;
            break;
        }

#line 1730
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 1731
            cls_5 = lobeCls_0;

#line 1731
        }
        else
        {

#line 1731
            cls_5 = cls_4;

#line 1731
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 1734
            diffVis_0 = 0.0f;

#line 1734
        }
        else
        {

#line 1734
            thread Surface_0 _S481 = surf_3;

#line 1734
            float _S482 = reflectivePdf_0(&_S481, woL_6, wi_6);

#line 1734
            diffVis_0 = _S482;

#line 1734
        }

#line 1734
        st_2->qPrev_0 = diffVis_0;
        st_2->prevInst_0 = _S404;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_13);

        float side_0 = dot(dir_2, ng_0);
        if(refracted_0)
        {

#line 1740
            track_0 = side_0 >= 0.0f;

#line 1740
        }
        else
        {

#line 1740
            track_0 = side_0 <= 0.0f;

#line 1740
        }

#line 1740
        if(track_0)
        {

#line 1740
            dir_1 = dir_2;

#line 1740
            cls_4 = cls_5;

#line 1740
            alive_0 = false;

#line 1740
            thr_1 = thr_2;
            break;
        }

#line 1742
        if(side_0 > 0.0f)
        {

#line 1742
            vv_0 = 9.9999997473787516e-05f;

#line 1742
        }
        else
        {

#line 1742
            vv_0 = -9.9999997473787516e-05f;

#line 1742
        }

#line 1742
        float3 _S483 = hit_1 + ng_0 * float3(vv_0) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_6 >= (kernelContext_45->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S484 = Rng_next_0(&rng_5);

#line 1748
            if(_S484 > pr_0)
            {

#line 1748
                org_1 = _S483;

#line 1748
                dir_1 = dir_2;

#line 1748
                cls_4 = cls_5;

#line 1748
                alive_0 = false;

#line 1748
                thr_1 = thr_4;
                break;
            }

#line 1749
            thr_1 = thr_4 / float3(pr_0) ;

#line 1745
        }
        else
        {

#line 1745
            thr_1 = thr_4;

#line 1745
        }

#line 1149
        uint _S485 = once_0 + 1U;

#line 1149
        cls_4 = cls_5;

#line 1149
        dir_1 = dir_2;

#line 1149
        org_1 = _S483;

#line 1149
        chan_2 = chan_1;

#line 1149
        once_0 = _S485;

#line 1149
    }

#line 1753
    st_2->rng_0 = (&rng_5)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 1759
        _S276 = st_2->gi_0;

#line 1759
    }
    else
    {

#line 1759
        _S276 = false;

#line 1759
    }

#line 1759
    if(_S276)
    {

        uint so_1 = restirScratch_0(pixel_8);

#line 1762
        k_6 = 0U;
        for(;;)
        {

#line 1763
            if(k_6 < 3U)
            {
            }
            else
            {

#line 1763
                break;
            }
            *(kernelContext_45->restir_0+(so_1 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_45->restir_0+(so_1 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 1763
            k_6 = k_6 + 1U;

#line 1763
        }

#line 1768
        *(kernelContext_45->restir_0+(so_1 + 21U)) = st_2->qPrev_0;

#line 1759
    }

#line 1770
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_13, float v_4, KernelContext_0 thread* kernelContext_46)
{

#line 27
    uint _S486 = pathCount_0(kernelContext_46);

#line 27
    *(kernelContext_46->state_0+(f_3 * _S486 + p_13)) = (as_type<uint>((v_4)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_14, float3 v_5, KernelContext_0 thread* kernelContext_47)
{

#line 29
    putF_0(f_4, p_14, v_5.x, kernelContext_47);

#line 29
    putF_0(f_4 + 1U, p_14, v_5.y, kernelContext_47);

#line 29
    putF_0(f_4 + 2U, p_14, v_5.z, kernelContext_47);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_14, uint p_15, KernelContext_0 thread* kernelContext_48)
{

#line 35
    uint _S487 = pathCount_0(kernelContext_48);

#line 35
    put3_0(0U, p_15, s_14->org_0, kernelContext_48);

#line 35
    put3_0(3U, p_15, s_14->dir_0, kernelContext_48);

#line 35
    put3_0(6U, p_15, s_14->thr_0, kernelContext_48);

#line 41
    *(kernelContext_48->state_0+(9U * _S487 + p_15)) = s_14->rng_0;
    uint device* _S488 = kernelContext_48->state_0+(10U * _S487 + p_15);

#line 42
    uint _S489 = (s_14->cls_0) | (uint(s_14->chan_0 + int(1)) << 2U);

#line 42
    uint _S490;

#line 42
    if(s_14->misPrev_0)
    {

#line 42
        _S490 = 16U;

#line 42
    }
    else
    {

#line 42
        _S490 = 0U;

#line 42
    }

#line 42
    uint _S491 = _S489 | _S490;

#line 42
    if(s_14->restir_1)
    {

#line 42
        _S490 = 32U;

#line 42
    }
    else
    {

#line 42
        _S490 = 0U;

#line 42
    }

#line 42
    uint _S492 = _S491 | _S490;

#line 42
    if(s_14->gi_0)
    {

#line 42
        _S490 = 64U;

#line 42
    }
    else
    {

#line 42
        _S490 = 0U;

#line 42
    }

#line 42
    *_S488 = (_S492 | _S490) | ((s_14->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_15, s_14->pathLen_0, kernelContext_48);

#line 42
    putF_0(12U, p_15, s_14->qPrev_0, kernelContext_48);

#line 42
    put3_0(13U, p_15, (&s_14->parts_0)->total_0, kernelContext_48);



    if(kernelContext_48->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_15, (&s_14->parts_0)->directDiffuse_0, kernelContext_48);

#line 46
        put3_0(19U, p_15, (&s_14->parts_0)->indirectDiffuse_0, kernelContext_48);

#line 46
        put3_0(22U, p_15, (&s_14->parts_0)->specular_0, kernelContext_48);

#line 46
        put3_0(25U, p_15, (&s_14->parts_0)->transmission_0, kernelContext_48);

#line 46
        put3_0(28U, p_15, (&s_14->parts_0)->emission_0, kernelContext_48);

#line 46
        putF_0(31U, p_15, s_14->visLit_0, kernelContext_48);

#line 46
        putF_0(32U, p_15, s_14->visTotal_0, kernelContext_48);

#line 46
    }

#line 56
    return;
}


#line 1794 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_49)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_49->params_0[int(6)] & 1U);
    uint so_2 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_49->restir_0+so_2);
    float m_1 = *(kernelContext_49->restir_0+(so_2 + 1U)) + 1.0f;
    float _S493 = *(kernelContext_49->restir_0+(so_2 + 2U));
    float3 _S494 = float3(*(kernelContext_49->restir_0+(so_2 + 3U)), *(kernelContext_49->restir_0+(so_2 + 4U)), *(kernelContext_49->restir_0+(so_2 + 5U)));
    float3 _S495 = float3(*(kernelContext_49->restir_0+(so_2 + 6U)), *(kernelContext_49->restir_0+(so_2 + 7U)), *(kernelContext_49->restir_0+(so_2 + 8U)));
    float3 _S496 = float3(*(kernelContext_49->restir_0+(so_2 + 9U)), *(kernelContext_49->restir_0+(so_2 + 10U)), *(kernelContext_49->restir_0+(so_2 + 11U)));
    float3 _S497 = float3(*(kernelContext_49->restir_0+(so_2 + 12U)), *(kernelContext_49->restir_0+(so_2 + 13U)), *(kernelContext_49->restir_0+(so_2 + 14U)));
    float _S498 = *(kernelContext_49->restir_0+(so_2 + 15U));

#line 1805
    float _S499 = *(kernelContext_49->restir_0+(so_2 + 16U));

#line 1805
    float _S500 = *(kernelContext_49->restir_0+(so_2 + 17U));
    float3 d0_0 = float3(*(kernelContext_49->restir_0+(so_2 + 18U)), *(kernelContext_49->restir_0+(so_2 + 19U)), *(kernelContext_49->restir_0+(so_2 + 20U)));
    float qPrev_1 = *(kernelContext_49->restir_0+(so_2 + 21U));

#line 1807
    bool own_0;
    if((as_type<uint>((*(kernelContext_49->restir_0+(so_2 + 22U))))) != 0U)
    {

#line 1808
        own_0 = qPrev_1 > 0.0f;

#line 1808
    }
    else
    {

#line 1808
        own_0 = false;

#line 1808
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 1809
    float pSel_2;

#line 1809
    float wsum_6;

#line 1809
    float W_1;

#line 1809
    float3 lSel_2;

#line 1809
    float3 cSel_2;

#line 1809
    float3 xSel_2;

#line 1809
    float3 nSel_2;

#line 1809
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
            (&r_8)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_49->params_0[int(6)] * 2246822507U + 4660U + kernelContext_49->params_0[int(43)] * 1759714724U)));
            float _S501 = Rng_next_0(&r_8);

#line 1821
            if((_S501 * wsum_7) < wOwn_0)
            {


                float3 _S502 = float3(*(kernelContext_49->restir_0+(co_3 + 16U)), *(kernelContext_49->restir_0+(co_3 + 17U)), *(kernelContext_49->restir_0+(co_3 + 18U)));
                float3 _S503 = float3(*(kernelContext_49->restir_0+(co_3 + 19U)), *(kernelContext_49->restir_0+(co_3 + 20U)), *(kernelContext_49->restir_0+(co_3 + 21U)));
                if(_S498 > 9.9999997473787516e-05f)
                {

#line 1827
                    pSel_2 = giTotal_0.x / _S498;

#line 1827
                }
                else
                {

#line 1827
                    pSel_2 = 0.0f;

#line 1827
                }

#line 1827
                if(_S499 > 9.9999997473787516e-05f)
                {

#line 1827
                    wsum_6 = giTotal_0.y / _S499;

#line 1827
                }
                else
                {

#line 1827
                    wsum_6 = 0.0f;

#line 1827
                }

#line 1827
                if(_S500 > 9.9999997473787516e-05f)
                {

#line 1827
                    W_1 = giTotal_0.z / _S500;

#line 1827
                }
                else
                {

#line 1827
                    W_1 = 0.0f;

#line 1827
                }

#line 1827
                float3 _S504 = float3(pSel_2, wsum_6, W_1);

#line 1827
                pSel_2 = pOwn_0;

#line 1827
                lSel_2 = _S504;

#line 1827
                cSel_2 = cOwn_0;

#line 1827
                xSel_2 = _S502;

#line 1827
                nSel_2 = _S503;

#line 1821
            }
            else
            {

#line 1821
                pSel_2 = _S493;

#line 1821
                lSel_2 = _S497;

#line 1821
                cSel_2 = _S494;

#line 1821
                xSel_2 = _S495;

#line 1821
                nSel_2 = _S496;

#line 1821
            }

#line 1821
            wsum_6 = wsum_7;

#line 1815
        }
        else
        {

#line 1815
            pSel_2 = _S493;

#line 1815
            lSel_2 = _S497;

#line 1815
            cSel_2 = _S494;

#line 1815
            xSel_2 = _S495;

#line 1815
            nSel_2 = _S496;

#line 1815
            wsum_6 = wsum_5;

#line 1815
        }

#line 1815
        result_0 = d0_0;

#line 1811
    }
    else
    {

#line 1832
        float3 result_1 = d0_0 + giTotal_0;

#line 1832
        pSel_2 = _S493;

#line 1832
        lSel_2 = _S497;

#line 1832
        cSel_2 = _S494;

#line 1832
        xSel_2 = _S495;

#line 1832
        nSel_2 = _S496;

#line 1832
        wsum_6 = wsum_5;

#line 1832
        result_0 = result_1;

#line 1811
    }

#line 1837
    if(pSel_2 > 0.0f)
    {

#line 1837
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 1837
    }
    else
    {

#line 1837
        W_1 = 0.0f;

#line 1837
    }
    if(!isfinite(W_1))
    {

#line 1838
        own_0 = true;

#line 1838
    }
    else
    {

#line 1838
        own_0 = W_1 < 0.0f;

#line 1838
    }

#line 1838
    if(own_0)
    {

#line 1838
        own_0 = true;

#line 1838
    }
    else
    {

#line 1838
        own_0 = any(isnan(lSel_2));

#line 1838
    }

#line 1838
    if(own_0)
    {

#line 1838
        own_0 = true;

#line 1838
    }
    else
    {

#line 1838
        own_0 = any(isinf(lSel_2));

#line 1838
    }

#line 1838
    if(own_0)
    {


        float3 _S505 = float3(0.0f) ;

#line 1842
        W_1 = 0.0f;

#line 1842
        lSel_2 = _S505;

#line 1842
        pSel_2 = 0.0f;

#line 1838
    }

#line 1844
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 1844
    uint k_8 = 0U;
    for(;;)
    {

#line 1845
        if(k_8 < 3U)
        {
        }
        else
        {

#line 1845
            break;
        }
        *(kernelContext_49->restir_0+(co_3 + 16U + k_8)) = xSel_2[k_8];
        *(kernelContext_49->restir_0+(co_3 + 19U + k_8)) = nSel_2[k_8];
        *(kernelContext_49->restir_0+(co_3 + 22U + k_8)) = lSel_2[k_8];

#line 1845
        k_8 = k_8 + 1U;

#line 1845
    }

#line 1851
    *(kernelContext_49->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_49->restir_0+(co_3 + 26U)) = m_1;
    float device* _S506 = kernelContext_49->restir_0+(co_3 + 27U);

#line 1853
    if(pSel_2 > 0.0f)
    {

#line 1853
        k_8 = 1U;

#line 1853
    }
    else
    {

#line 1853
        k_8 = 0U;

#line 1853
    }

#line 1853
    *_S506 = (as_type<float>((k_8)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_50)
{

#line 1858
    Parts_0 _S507 = st_3->parts_0;

#line 1858
    float _S508 = st_3->visLit_0;

#line 1858
    float _S509 = st_3->visTotal_0;

#line 1858
    float3 _S510 = (&st_3->parts_0)->total_0;

#line 1858
    float3 radiance_0;

#line 1864
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 1869
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1868
        }

#line 1868
        float3 _S511 = giFinish_0(_S510, pixel_10, kernelContext_50);

#line 1868
        radiance_0 = _S511;

#line 1864
    }
    else
    {

#line 1864
        radiance_0 = _S510;

#line 1864
    }

#line 1864
    bool _S512;

#line 1872
    if(any(isnan(radiance_0)))
    {

#line 1872
        _S512 = true;

#line 1872
    }
    else
    {

#line 1872
        _S512 = any(isinf(radiance_0));

#line 1872
    }

#line 1872
    Parts_0 parts_1;

#line 1872
    float visLit_1;

#line 1872
    float visTotal_1;

#line 1872
    if(_S512)
    {
        float3 _S513 = float3(0.0f) ;

#line 1874
        radiance_0 = _S513;

#line 1874
        (&parts_1)->total_0 = _S513;

#line 1874
        (&parts_1)->directDiffuse_0 = _S513;

#line 1874
        (&parts_1)->indirectDiffuse_0 = _S513;

#line 1874
        (&parts_1)->specular_0 = _S513;

#line 1874
        (&parts_1)->transmission_0 = _S513;

#line 1874
        (&parts_1)->emission_0 = _S513;

#line 1874
        visLit_1 = 0.0f;

#line 1874
        visTotal_1 = 0.0f;

#line 1872
    }
    else
    {

#line 1872
        parts_1 = _S507;

#line 1872
        visLit_1 = _S508;

#line 1872
        visTotal_1 = _S509;

#line 1872
    }

#line 1880
    uint o_8 = 3U * pixel_10;
    float device* _S514 = kernelContext_50->accum_0+o_8;

#line 1881
    *_S514 = *_S514 + radiance_0.x;
    uint _S515 = o_8 + 1U;

#line 1882
    float device* _S516 = kernelContext_50->accum_0+_S515;

#line 1882
    *_S516 = *_S516 + radiance_0.y;
    uint _S517 = o_8 + 2U;

#line 1883
    float device* _S518 = kernelContext_50->accum_0+_S517;

#line 1883
    *_S518 = *_S518 + radiance_0.z;
    if(kernelContext_50->params_0[int(32)] != 0U)
    {
        float l_4 = lum_0(radiance_0);
        float device* _S519 = kernelContext_50->pixelStats_0+o_8;

#line 1887
        *_S519 = *_S519 + 1.0f;
        float device* _S520 = kernelContext_50->pixelStats_0+_S515;

#line 1888
        *_S520 = *_S520 + l_4;
        float device* _S521 = kernelContext_50->pixelStats_0+_S517;

#line 1889
        *_S521 = *_S521 + l_4 * l_4;

#line 1884
    }

#line 1892
    if(kernelContext_50->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S522 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 1895
        uint k_9 = 0U;
        for(;;)
        {

#line 1896
            if(k_9 < 5U)
            {
            }
            else
            {

#line 1896
                break;
            }
            uint _S523 = lo_1 + 3U * k_9;

#line 1898
            float device* _S524 = kernelContext_50->lighting_0+_S523;

#line 1898
            *_S524 = *_S524 + _S522[k_9].x;
            float device* _S525 = kernelContext_50->lighting_0+(_S523 + 1U);

#line 1899
            *_S525 = *_S525 + _S522[k_9].y;
            float device* _S526 = kernelContext_50->lighting_0+(_S523 + 2U);

#line 1900
            *_S526 = *_S526 + _S522[k_9].z;

#line 1896
            k_9 = k_9 + 1U;

#line 1896
        }

#line 1902
        float device* _S527 = kernelContext_50->lighting_0+(lo_1 + 15U);

#line 1902
        *_S527 = *_S527 + visLit_1;
        float device* _S528 = kernelContext_50->lighting_0+(lo_1 + 16U);

#line 1903
        *_S528 = *_S528 + visTotal_1;

#line 1892
    }

#line 1905
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]])
{

#line 7
    thread KernelContext_0 kernelContext_51;

#line 7
    (&kernelContext_51)->params_0 = params_1;

#line 7
    (&kernelContext_51)->counts_0 = counts_1;

#line 7
    (&kernelContext_51)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_51)->state_0 = state_2;

#line 7
    (&kernelContext_51)->hits_0 = hits_1;

#line 7
    (&kernelContext_51)->restir_0 = restir_2;

#line 7
    (&kernelContext_51)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_51)->instances_0 = instances_1;

#line 7
    (&kernelContext_51)->indices_0 = indices_1;

#line 7
    (&kernelContext_51)->positions_0 = positions_1;

#line 7
    (&kernelContext_51)->materials_0 = materials_1;

#line 7
    (&kernelContext_51)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_51)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_51)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_51)->scene_0 = scene_1;

#line 7
    (&kernelContext_51)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_51)->lights_0 = lights_1;

#line 7
    (&kernelContext_51)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_51)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_51)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_51)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_51)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_51)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_51)->accum_0 = accum_1;

#line 7
    (&kernelContext_51)->pixelStats_0 = pixelStats_1;

    uint d_6 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_6)))
    {

#line 12
        return;
    }

#line 12
    uint _S529 = queuedPath_0(i_8, d_6, &kernelContext_51);

#line 12
    PathState_0 _S530 = loadPath_0(_S529, d_6, &kernelContext_51);

    thread PathState_0 st_4 = _S530;
    thread Hit_0 h_10;
    uint _S531 = 4U * _S529;

#line 16
    (&h_10)->hit_0 = (*((&kernelContext_51)->hits_0+_S531)) != 0U;
    (&h_10)->inst_2 = *((&kernelContext_51)->hits_0+(_S531 + 1U));
    (&h_10)->prim_1 = *((&kernelContext_51)->hits_0+(_S531 + 2U));
    (&h_10)->t_3 = (as_type<float>((*((&kernelContext_51)->hits_0+(_S531 + 3U)))));

#line 19
    thread Hit_0 _S532 = h_10;

#line 19
    bool _S533 = shadePath_0(&st_4, &_S532, d_6, _S529, &kernelContext_51);

#line 19
    bool _S534;
    if(_S533)
    {

#line 20
        _S534 = (d_6 + 1U) < ((&kernelContext_51)->params_0)[int(7)];

#line 20
    }
    else
    {

#line 20
        _S534 = false;

#line 20
    }

#line 20
    if(_S534)
    {

#line 20
        thread PathState_0 _S535 = st_4;

#line 20
        storePath_0(&_S535, _S529, &kernelContext_51);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_51)->counts_0+(d_6 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_51)->queueOut_0+slot_3) = _S529;

#line 20
    }
    else
    {

#line 20
        thread PathState_0 _S536 = st_4;

#line 20
        finishPath_0(&_S536, _S529, &kernelContext_51);

#line 20
    }

#line 29
    return;
}

