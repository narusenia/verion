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


#line 79 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 96
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 96
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 86
struct Rng_0
{
    uint state_1;
};


#line 89
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 91
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 482
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 610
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


#line 639
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 645
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 647
    float _S6 = float(h_0);

#line 647
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 648
    float _S8 = Rng_next_0(&rng_1);

#line 648
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 648
    float _S10 = pf_0(39U, kernelContext_2);

#line 648
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 649
    float _S12 = Rng_next_0(&rng_1);

#line 649
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 649
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 650
    float _S16 = pf_0(4U, kernelContext_2);

#line 650
    float3 focal_0 = _S15 * float3(_S16) ;

#line 650
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 651
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 652
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 653
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 655
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 659
        float st_0 = _S23 * _S22;

#line 659
        float _S24 = pf_0(9U, kernelContext_2);

#line 659
        float _S25 = pf_0(13U, kernelContext_2);

#line 659
        float _S26 = pf_0(17U, kernelContext_2);

#line 666
        float3 _S27 = float3(_S24, _S25, _S26);

#line 666
        float _S28 = pf_0(87U, kernelContext_2);

#line 666
        float _S29 = pf_0(91U, kernelContext_2);

#line 666
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 665
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 665
        float _S32 = pf_0(10U, kernelContext_2);

#line 665
        float _S33 = pf_0(14U, kernelContext_2);

#line 665
        float _S34 = pf_0(18U, kernelContext_2);

#line 671
        float3 _S35 = float3(_S32, _S33, _S34);

#line 671
        float _S36 = pf_0(88U, kernelContext_2);

#line 671
        float _S37 = pf_0(92U, kernelContext_2);

#line 671
        float _S38 = pf_0(96U, kernelContext_2);

#line 670
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 670
        float _S39 = pf_0(11U, kernelContext_2);

#line 670
        float _S40 = pf_0(15U, kernelContext_2);

#line 670
        float _S41 = pf_0(19U, kernelContext_2);

#line 676
        float3 _S42 = float3(_S39, _S40, _S41);

#line 676
        float _S43 = pf_0(89U, kernelContext_2);

#line 676
        float _S44 = pf_0(93U, kernelContext_2);

#line 676
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 657
    }
    else
    {

#line 657
        uint r_0 = 0U;

#line 688
        for(;;)
        {

#line 688
            if(r_0 < 3U)
            {
            }
            else
            {

#line 688
                break;
            }
            uint _S46 = 4U * r_0;

#line 690
            uint _S47 = 8U + _S46;

#line 690
            uint _S48 = 9U + _S46;

#line 690
            uint _S49 = 10U + _S46;

#line 690
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 688
            r_0 = r_0 + 1U;

#line 688
        }

#line 693
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 657
    }

#line 695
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

#line 707
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 707
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 707
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 707
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 707
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 707
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 2091
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2091
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2091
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

#line 948
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 948
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1335
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_8->params_0[int(6)] & 1U);
    float _S75 = (as_type<float>((0U)));

#line 1338
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S75;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S75;
    return;
}


#line 98
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 100
    bool _S76;
    if(depth_2 > 0U)
    {

#line 101
        _S76 = limit_0 > 0.0f;

#line 101
    }
    else
    {

#line 101
        _S76 = false;

#line 101
    }

#line 101
    float3 _S77;

#line 101
    if(_S76)
    {
        float _S78 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S78 > limit_0)
        {

#line 104
            _S77 = c_0 * float3((limit_0 / _S78)) ;

#line 104
        }
        else
        {

#line 104
            _S77 = c_0;

#line 104
        }

#line 101
    }
    else
    {

#line 101
        _S77 = c_0;

#line 101
    }

#line 107
    return _S77;
}


#line 516
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 519
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 518
    }
    else
    {

#line 520
        if(cls_1 == 0U)
        {

#line 521
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 520
        }
        else
        {

#line 522
            if(cls_1 == 1U)
            {

#line 523
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 522
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 522
            }

#line 520
        }

#line 518
    }

#line 526
    return;
}


#line 492
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 492
    float3 _S79 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S79;
    Parts_file_0(this_2, depth_4, cls_2, _S79);
    return;
}


#line 284
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_1)), h_1 - 1U);
    return;
}


#line 277
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 217
float lum_0(float3 c_3)
{

#line 217
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 303
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 305
    thread uint j_2;

#line 305
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 305
    float3 _S80 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S81 = lum_0(_S80);

#line 307
    float _S82 = pf_0(26U, kernelContext_13);

#line 307
    return _S81 * _S82;
}


#line 294
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_5;

#line 296
    thread uint j_3;

#line 296
    envCoords_0(d_2, &i_5, &j_3, kernelContext_14);

#line 296
    float3 _S83 = envTexel_0(i_5, j_3, kernelContext_14);

    return _S83;
}


#line 124
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_15)
{

#line 124
    uint _S84 = 3U * v_2;

#line 124
    return float3(kernelContext_15->positions_0[_S84], kernelContext_15->positions_0[_S84 + 1U], kernelContext_15->positions_0[_S84 + 2U]);
}


#line 126
float3 transformPoint_0(uint base_0, float3 p_3, KernelContext_0 thread* kernelContext_16)
{
    thread float3 r_1;

#line 128
    uint row_0 = 0U;
    for(;;)
    {

#line 129
        if(row_0 < 3U)
        {
        }
        else
        {

#line 129
            break;
        }
        uint o_1 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_16->instances_0[o_1]))) * p_3.x + (as_type<float>((kernelContext_16->instances_0[o_1 + 1U]))) * p_3.y + (as_type<float>((kernelContext_16->instances_0[o_1 + 2U]))) * p_3.z + (as_type<float>((kernelContext_16->instances_0[o_1 + 3U])));

#line 129
        row_0 = row_0 + 1U;

#line 129
    }

#line 134
    return r_1;
}


#line 334
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 552
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_18)
{
    uint _S85 = instIdx_0 * 16U;

#line 554
    uint mi_0 = kernelContext_18->instances_0[_S85 + 2U] * 32U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 556
    bool _S86;
    if(tex_1 > 0U)
    {

#line 557
        _S86 = op_0 > 0.0f;

#line 557
    }
    else
    {

#line 557
        _S86 = false;

#line 557
    }

#line 557
    float op_1;

#line 557
    if(_S86)
    {
        uint tri_0 = kernelContext_18->instances_0[_S85 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_18->instances_0[_S85];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S87 = tri_0 + 1U;
        uint _S88 = tri_0 + 2U;

#line 563
        float3 _S89 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S87] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S88] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 563
        op_1 = op_0 * _S89.x;

#line 557
    }
    else
    {

#line 557
        op_1 = op_0;

#line 557
    }

#line 566
    return op_1;
}


#line 62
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


#line 571 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_19)
{
    bool _S90 = kernelContext_19->params_0[int(81)] == 0U;

#line 573
    uint layer_0 = 0U;

#line 573
    float3 _S91 = o_2;

#line 573
    float _S92 = tmax_0;
    for(;;)
    {

#line 574
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 574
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

#line 583
            bool _S93 = ((&q_0)->next());

#line 583
            if(_S93)
            {
            }
            else
            {

#line 583
                break;
            }

#line 583
        }
        uint _S94 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 584
        if(_S94 != 1U)
        {

#line 585
            return false;
        }

#line 586
        if(_S90)
        {

#line 587
            return true;
        }

#line 588
        uint _S95 = ((&q_0)->get_committed_instance_id());

#line 588
        uint _S96 = ((&q_0)->get_committed_primitive_id());

#line 588
        float2 _S97 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 588
        float _S98 = opacityAt_0(_S95, _S96, _S97, kernelContext_19);
        if(_S98 >= 1.0f)
        {

#line 590
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S91.x))) * 73856093U) ^ ((as_type<uint>((_S91.y))) * 19349663U)) ^ ((as_type<uint>((_S91.z))) * 83492791U)) ^ ((as_type<uint>((d_3.x))) * 2654435761U)) ^ ((as_type<uint>((d_3.y))) * 40503U)) ^ ((as_type<uint>((d_3.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S98)
        {

#line 599
            return true;
        }

#line 600
        float _S99 = ((&q_0)->get_committed_distance());

#line 600
        float adv_0 = _S99 + 9.9999997473787516e-05f;
        float3 _S100 = _S91 + d_3 * float3(adv_0) ;
        float _S101 = _S92 - adv_0;
        if(_S101 <= 0.0f)
        {

#line 604
            return false;
        }

#line 574
        layer_0 = layer_0 + 1U;

#line 574
        _S91 = _S100;

#line 574
        _S92 = _S101;

#line 574
    }

#line 606
    return true;
}


#line 949
uint restirScratch_0(uint pixel_2)
{

#line 949
    return pixel_2 * 80U + 56U;
}


#line 149
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_20)
{

#line 149
    uint _S102 = 3U * v_3;

#line 149
    return float3(kernelContext_20->vnormals_0[_S102], kernelContext_20->vnormals_0[_S102 + 1U], kernelContext_20->vnormals_0[_S102 + 2U]);
}


#line 139
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_21)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_21->instances_0[base_1]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_21->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_21->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_21->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 144
    float s_3;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 145
        s_3 = -1.0f;

#line 145
    }
    else
    {

#line 145
        s_3 = 1.0f;

#line 145
    }
    return float3(s_3)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 231
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_22)
{

#line 231
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 230
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_23)
{

#line 230
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 191
void basis_0(float3 n_1, float3 thread* t_0, float3 thread* b_0)
{

#line 191
    float3 a_0;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 193
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 193
    }
    else
    {

#line 193
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 193
    }
    float3 _S103 = normalize(cross(n_1, a_0));

#line 194
    *b_0 = _S103;
    *t_0 = cross(_S103, n_1);
    return;
}


#line 180
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 184
        return 1.0f;
    }

#line 185
    float cost_0 = sqrt(1.0f - s2_0);
    float _S104 = eta_0 * cost_0;

#line 186
    float rs_0 = (cosi_0 - _S104) / (cosi_0 + _S104);
    float _S105 = eta_0 * cosi_0;

#line 187
    float rp_0 = (_S105 - cost_0) / (_S105 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 228
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_24)
{

#line 228
    return (as_type<float>((kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 16U + i_6])));
}


#line 396
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_25)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S106 = min(uint(x_1), 14U);
    uint _S107 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S108 = x_1 - float(_S106);
    float _S109 = y_0 - float(_S107);
    float fz_0 = z_0 - float(z0_0);

#line 406
    uint k_0;
    if(outside_0)
    {

#line 407
        k_0 = 0U;

#line 407
    }
    else
    {

#line 407
        k_0 = 9U;

#line 407
    }

#line 407
    uint _S110 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 408
    k_0 = 0U;
    for(;;)
    {

#line 409
        if(k_0 < 2U)
        {
        }
        else
        {

#line 409
            break;
        }

        uint _S111 = 1280U + (_S110 + ((z0_0 + k_0) * 16U + _S107) * 16U + _S106);

#line 412
        float _S112 = albedoAt_0(_S111, kernelContext_25);

#line 412
        float _S113 = albedoAt_0(_S111 + 1U, kernelContext_25);

#line 412
        float a_1 = mix(_S112, _S113, _S108);
        uint _S114 = _S111 + 16U;

#line 413
        float _S115 = albedoAt_0(_S114, kernelContext_25);

#line 413
        float _S116 = albedoAt_0(_S114 + 1U, kernelContext_25);
        c_4[k_0] = mix(a_1, mix(_S115, _S116, _S108), _S109);

#line 409
        k_0 = k_0 + 1U;

#line 409
    }

#line 416
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_26)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S117 = min(uint(x_2), 14U);
    uint _S118 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S117);
    float fy_0 = y_1 - float(_S118);
    uint _S119 = 1024U + _S118 * 16U + _S117;

#line 428
    float _S120 = albedoAt_0(_S119, kernelContext_26);

#line 428
    float _S121 = albedoAt_0(_S119 + 1U, kernelContext_26);

#line 428
    float a_2 = mix(_S120, _S121, fx_0);
    uint _S122 = 1024U + (_S118 + 1U) * 16U + _S117;

#line 429
    float _S123 = albedoAt_0(_S122, kernelContext_26);

#line 429
    float _S124 = albedoAt_0(_S122 + 1U, kernelContext_26);
    return mix(a_2, mix(_S123, _S124, fx_0), fy_0);
}


#line 151
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 729
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_27)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_27->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_27->instances_0[inst_2];
    uint _S125 = inst_2 + 4U;

#line 734
    float3 _S126 = vertexPos_0(kernelContext_27->indices_0[tri_1] + vo_1, kernelContext_27);

#line 734
    float3 _S127 = transformPoint_0(_S125, _S126, kernelContext_27);

#line 734
    float3 _S128 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 1U] + vo_1, kernelContext_27);

#line 734
    float3 _S129 = transformPoint_0(_S125, _S128, kernelContext_27);

#line 734
    float3 _S130 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 2U] + vo_1, kernelContext_27);

#line 734
    float3 _S131 = transformPoint_0(_S125, _S130, kernelContext_27);


    float3 c_5 = cross(_S129 - _S127, _S131 - _S127);
    float l2_0 = dot(c_5, c_5);

#line 738
    float3 _S132;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 739
        _S132 = c_5 * float3(rsqrt(l2_0)) ;

#line 739
    }
    else
    {

#line 739
        _S132 = float3(0.0f, 1.0f, 0.0f);

#line 739
    }

#line 739
    return _S132;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_28)
{

#line 757
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 760
    uint hop_0 = 0U;

#line 760
    float walked_0 = 0.0f;
    for(;;)
    {

#line 761
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 761
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 765
            return false;
        }

#line 766
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_28->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 773
            bool _S133 = ((&q_1)->next());

#line 773
            if(_S133)
            {
            }
            else
            {

#line 773
                break;
            }

#line 773
        }
        uint _S134 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 774
        if(_S134 != 1U)
        {

#line 775
            return false;
        }

#line 776
        float dt_0 = ((&q_1)->get_committed_distance());
        uint _S135 = ((&q_1)->get_committed_instance_id());

#line 777
        if(_S135 == targetInst_0)
        {
            uint prim_1 = ((&q_1)->get_committed_primitive_id());

#line 779
            float3 _S136 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_28);

            if((dot(rd_0, _S136)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S136;
                *exitPrim_0 = prim_1;
                float2 _S137 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 786
                *exitBary_0 = _S137;
                return true;
            }

#line 777
        }

#line 790
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 761
        hop_0 = hop_0 + 1U;

#line 761
        walked_0 = walked_1;

#line 761
    }

#line 792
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
    float b1_0 = bary_1.x;
    float b2_0 = bary_1.y;
    float b0_0 = 1.0f - b1_0 - b2_0;

#line 807
    float3 _S138 = vertexNormal_0(i0_0, kernelContext_29);
    float3 _S139 = float3(b0_0)  * _S138;

#line 808
    float3 _S140 = vertexNormal_0(i1_0, kernelContext_29);

#line 808
    float3 _S141 = _S139 + float3(b1_0)  * _S140;

#line 808
    float3 _S142 = vertexNormal_0(i2_0, kernelContext_29);

#line 808
    float3 nsObj_0 = _S141 + float3(b2_0)  * _S142;

#line 808
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 810
        float3 _S143 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_29);

        float3 ns_1 = normalize(_S143);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 813
            ns_0 = - ns_1;

#line 813
        }
        else
        {

#line 813
            ns_0 = ns_1;

#line 813
        }

#line 810
    }
    else
    {

#line 810
        ns_0 = ngOut_0;

#line 810
    }

#line 816
    uint mi_1 = kernelContext_29->instances_0[inst_3 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_29->materials_0[mi_1 + 13U]);

#line 817
    bool _S144;
    if(texNm_0 > 0U)
    {

#line 818
        _S144 = bumpWeight_0 > 0.0099999997764825821f;

#line 818
    }
    else
    {

#line 818
        _S144 = false;

#line 818
    }

#line 818
    if(_S144)
    {
        uint _S145 = inst_3 + 4U;

#line 820
        float3 _S146 = vertexPos_0(i0_0, kernelContext_29);

#line 820
        float3 _S147 = transformPoint_0(_S145, _S146, kernelContext_29);

#line 820
        float3 _S148 = vertexPos_0(i1_0, kernelContext_29);

#line 820
        float3 _S149 = transformPoint_0(_S145, _S148, kernelContext_29);

#line 820
        float3 _S150 = vertexPos_0(i2_0, kernelContext_29);

#line 820
        float3 _S151 = transformPoint_0(_S145, _S150, kernelContext_29);


        float3 e1_0 = _S149 - _S147;
        float3 e2_0 = _S151 - _S147;
        uint _S152 = 2U * i0_0;

#line 825
        float2 uv0_1 = float2(kernelContext_29->uvs_0[_S152], kernelContext_29->uvs_0[_S152 + 1U]);
        uint _S153 = 2U * i1_0;
        uint _S154 = 2U * i2_0;
        float2 _S155 = float2(kernelContext_29->uvs_0[_S153], kernelContext_29->uvs_0[_S153 + 1U]) - uv0_1;

#line 828
        float2 _S156 = float2(kernelContext_29->uvs_0[_S154], kernelContext_29->uvs_0[_S154 + 1U]) - uv0_1;

#line 828
        float2 uv_1 = uv0_1 + float2(b1_0)  * _S155 + float2(b2_0)  * _S156;


        float _S157 = _S155.x;

#line 831
        float _S158 = _S156.y;

#line 831
        float _S159 = _S156.x;

#line 831
        float _S160 = _S155.y;

#line 831
        float det_0 = _S157 * _S158 - _S159 * _S160;

#line 831
        float3 _S161 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S158)  - e2_0 * float3(_S160) ) / _S161;
        float3 dPdv_0 = (e2_0 * float3(_S157)  - e1_0 * float3(_S159) ) / _S161;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 835
            _S144 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 835
        }
        else
        {

#line 835
            _S144 = false;

#line 835
        }

#line 835
        if(_S144)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 838
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 839
                bt_1 = - bt_0;

#line 839
            }
            else
            {

#line 839
                bt_1 = bt_0;

#line 839
            }

#line 839
            float3 _S162 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_29);

            float3 nt_0 = _S162 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_29->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 842
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 835
        }

#line 818
    }

#line 846
    if((dot(ns_0, ngOut_0)) < 0.15000000596046448f)
    {

#line 846
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.5f) ));

#line 846
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_30)
{

#line 866
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    *rwThr_0 = float3(1.0f) ;
    float3 a_3 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 870
    float3 _S163 = float3(1.0f) ;

    float3 _S164 = _S163 - exp(a_3 * (float3(-5.094059944152832f)  + a_3 * (float3(2.6118800640106201f)  - a_3 * float3(4.3180499076843262f) )));
    float3 _S165 = _S163 / max(sssRad_0, float3(9.9999997473787516e-05f) );

    float _S166 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 9.0f, 0.20000000298023224f, 0.55000001192092896f);


    float3 _S167 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S168 = - ngIn_0;

#line 879
    thread float3 tIn_0;

#line 879
    thread float3 bIn_0;
    basis_0(_S168, &tIn_0, &bIn_0);
    float _S169 = Rng_next_0(rng_2);

#line 881
    float _S170 = Rng_next_0(rng_2);

#line 881
    float3 dLoc_0 = cosineLocal_0(_S169, _S170);

#line 881
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S168);

#line 881
    uint step_0 = 0U;

#line 881
    float3 pos_0 = _S167;


    for(;;)
    {

#line 884
        if(step_0 < 48U)
        {
        }
        else
        {

#line 884
            break;
        }
        float3 _S171 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S171.x + _S171.y + _S171.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 889
            return false;
        }

#line 890
        float3 cpdf_0 = _S171 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S172 = cpdf_0.x;

#line 892
        uint ch_0;

#line 892
        if(uc_0 < _S172)
        {

#line 892
            ch_0 = 0U;

#line 892
        }
        else
        {

#line 892
            if(uc_0 < (_S172 + cpdf_0.y))
            {

#line 892
                ch_0 = 1U;

#line 892
            }
            else
            {

#line 892
                ch_0 = 2U;

#line 892
            }

#line 892
        }

        float _S173 = Rng_next_0(rng_2);

#line 894
        float tStep_0 = - log(max(1.0f - _S173, 9.99999997475242708e-07f)) / _S165[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 899
        bool _S174 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_30);
        if(_S174)
        {
            float3 tr_0 = exp(- _S165 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 905
                return false;
            }

#line 906
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 908
            float3 _S175 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S166, kernelContext_30);
            *nExitShade_0 = _S175;
            return true;
        }

#line 910
        float3 _S176 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S176;
        float3 tr_1 = exp(- _S165 * _S176);
        float pdfScat_0 = dot(cpdf_0, _S165 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 917
            return false;
        }

#line 918
        *rwThr_0 = *rwThr_0 * (_S165 * _S164 * tr_1 / float3(pdfScat_0) );


        float _S177 = Rng_next_0(rng_2);

#line 921
        float cosT_0 = 1.0f - 2.0f * _S177;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S178 = Rng_next_0(rng_2);

#line 923
        float phi_1 = 6.2831854820251465f * _S178;
        float3 _S179 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S180 = Rng_next_0(rng_2);

#line 930
            if(_S180 > pr_0)
            {

#line 931
                return false;
            }

#line 932
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 927
        }

#line 884
        uint _S181 = step_0 + 1U;

#line 884
        rd_1 = _S179;

#line 884
        step_0 = _S181;

#line 884
        pos_0 = pos_1;

#line 884
    }

#line 935
    return false;
}


#line 59
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 116
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_31)
{
    uint w_3 = kernelContext_31->params_0[int(0)];
    uint _S182 = pixel_3 / w_3;

#line 119
    uint _S183 = _S182 * 32U / kernelContext_31->params_0[int(1)];

#line 119
    uint _S184 = _S183 * 32U;

#line 119
    uint _S185 = pixel_3 % w_3;

#line 119
    uint _S186 = _S185 * 32U / w_3;

#line 119
    uint tile_0 = _S184 + _S186;
    return ((kernelContext_31->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 235
float iesFactor_0(uint po_0, float3 d_4, KernelContext_0 thread* kernelContext_32)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_4, float3((as_type<float>((kernelContext_32->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_4, float3((as_type<float>((kernelContext_32->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 5U]))))), dot(d_4, float3((as_type<float>((kernelContext_32->lights_0[po_0]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_32->lights_0[po_0 + 2U])))))));

#line 241
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 242
        ph_1 = ph_0 + 360.0f;

#line 242
    }
    else
    {

#line 242
        ph_1 = ph_0;

#line 242
    }

    uint _S187 = min(uint(th_0), 179U);
    uint _S188 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S187);

    uint t_1 = po_0 + 9U;
    uint _S189 = t_1 + _S188 * 181U + _S187;
    uint _S190 = t_1 + (_S188 + 1U) * 181U + _S187;
    return mix(mix((as_type<float>((kernelContext_32->lights_0[_S189]))), (as_type<float>((kernelContext_32->lights_0[_S189 + 1U]))), ft_0), mix((as_type<float>((kernelContext_32->lights_0[_S190]))), (as_type<float>((kernelContext_32->lights_0[_S190 + 1U]))), ft_0), ph_1 - float(_S188));
}


#line 165
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_5 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 158
float G1_0(float cosT_1, float alpha_1)
{
    float c2_0 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_0) / max(c2_0, 9.99999993922529029e-09f))));
}


#line 172
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 370
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_33)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S191 = min(uint(x_3), 30U);
    uint _S192 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S191);
    float fy_1 = y_2 - float(_S192);
    uint _S193 = _S192 * 32U + _S191;

#line 378
    float _S194 = albedoAt_0(_S193, kernelContext_33);

#line 378
    float _S195 = albedoAt_0(_S193 + 1U, kernelContext_33);

#line 378
    float a_4 = mix(_S194, _S195, fx_1);
    uint _S196 = (_S192 + 1U) * 32U + _S191;

#line 379
    float _S197 = albedoAt_0(_S196, kernelContext_33);

#line 379
    float _S198 = albedoAt_0(_S196 + 1U, kernelContext_33);
    return mix(a_4, mix(_S197, _S198, fx_1), fy_1);
}


#line 344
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


#line 387
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_34)
{
    if(kernelContext_34->params_0[int(29)] == 0U)
    {

#line 390
        return float3(1.0f) ;
    }

#line 390
    float3 _S199 = s_4->albedo_1;

#line 390
    float _S200 = ggxAlbedo_0(cosO_3, s_4->alpha_3, kernelContext_34);
    return float3(1.0f)  + _S199 * float3((1.0f / max(_S200, 0.05000000074505806f) - 1.0f)) ;
}


#line 435
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 362
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 445
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_35)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S201 = max(dot(woL_0, hh_0), 0.0f);

    float _S202 = hh_0.z;

#line 450
    float _S203 = woL_0.z;

#line 450
    float _S204 = wiL_0.z;

#line 450
    float _S205 = 4.0f * _S203;

#line 450
    float core_0 = D_0(_S202, s_5->alpha_3) * G1_0(_S203, s_5->alpha_3) * G1_0(_S204, s_5->alpha_3) / _S205;

#line 450
    float _S206 = s_5->transmission_1;

    thread Lobes_0 l_0;

#line 452
    float _S207 = s_5->metallic_0;

#line 452
    float3 _S208 = s_5->albedo_1;
    float3 _S209 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_1, _S201);

#line 453
    float3 _S210 = multiscatterFactor_0(s_5, _S203, kernelContext_35);
    float _S211 = 1.0f - _S207;

#line 454
    float _S212 = 1.0f - _S206;

#line 453
    (&l_0)->specular_1 = _S209 * _S210 * float3(core_0)  + float3((_S211 * (_S206 * fresnelDielectric_0(_S201, s_5->eta_1) * s_5->tComp_0 + _S212 * fresnelDielectric_0(_S201, s_5->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S211 * _S212 * (1.0f - s_5->fSel_0)))  * _S208 * float3((_S204 / 3.1415927410125732f)) ;

#line 455
    float _S213 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 457
        float3 _S214 = float3((1.0f - _S213)) ;

        (&l_0)->specular_1 = _S214 * (&l_0)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S203, _S204, _S202, s_5->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S214;

#line 457
    }

#line 457
    float _S215 = s_5->coat_0;

#line 462
    if((s_5->coat_0) > 0.0f)
    {

#line 462
        float3 _S216 = float3((1.0f - s_5->coatP_0)) ;

#line 468
        (&l_0)->specular_1 = _S216 * (&l_0)->specular_1 + float3((_S215 * fresnelDielectric_0(_S201, 1.5f) * (D_0(_S202, s_5->coatAlpha_0) * G1_0(_S203, s_5->coatAlpha_0) * G1_0(_S204, s_5->coatAlpha_0) / _S205))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S216;

#line 462
    }

#line 471
    return l_0;
}


#line 500
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_36)
{
    if(depth_5 > 0U)
    {

#line 502
        float3 _S217 = clampIndirect_0(depth_5, c_7, kernelContext_36);


        this_3->total_0 = this_3->total_0 + _S217;
        Parts_file_0(this_3, depth_5, cls_3, _S217);

#line 502
    }
    else
    {

#line 510
        this_3->total_0 = this_3->total_0 + c_7;
        this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
        this_3->specular_0 = this_3->specular_0 + cs_0;

#line 502
    }

#line 514
    return;
}


#line 256
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_37)
{

#line 256
    bool _S218;

    if(any(isnan(u_1)))
    {

#line 258
        _S218 = true;

#line 258
    }
    else
    {

#line 258
        _S218 = any(isinf(u_1));

#line 258
    }

#line 258
    if(_S218)
    {

#line 258
        _S218 = true;

#line 258
    }
    else
    {

#line 258
        _S218 = any(isnan(s_6));

#line 258
    }

#line 258
    if(_S218)
    {

#line 258
        _S218 = true;

#line 258
    }
    else
    {

#line 258
        _S218 = any(isinf(s_6));

#line 258
    }

#line 258
    if(_S218)
    {

#line 259
        return;
    }

#line 260
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_6);
    float device* _S219 = kernelContext_37->lighting_0+o_3;

#line 263
    *_S219 = *_S219 + u_1.x;
    float device* _S220 = kernelContext_37->lighting_0+(o_3 + 1U);

#line 264
    *_S220 = *_S220 + u_1.y;
    float device* _S221 = kernelContext_37->lighting_0+(o_3 + 2U);

#line 265
    *_S221 = *_S221 + u_1.z;
    float device* _S222 = kernelContext_37->lighting_0+(o_3 + 3U);

#line 266
    *_S222 = *_S222 + w_4;
    float device* _S223 = kernelContext_37->lighting_0+(o_3 + 4U);

#line 267
    *_S223 = *_S223 + w_4 * r_5;
    float device* _S224 = kernelContext_37->lighting_0+(o_3 + 5U);

#line 268
    *_S224 = *_S224 + s_6.x;
    float device* _S225 = kernelContext_37->lighting_0+(o_3 + 6U);

#line 269
    *_S225 = *_S225 + s_6.y;
    float device* _S226 = kernelContext_37->lighting_0+(o_3 + 7U);

#line 270
    *_S226 = *_S226 + s_6.z;
    float device* _S227 = kernelContext_37->lighting_0+(o_3 + 8U);

#line 271
    *_S227 = *_S227 + wd_0 * wi_0.x;
    float device* _S228 = kernelContext_37->lighting_0+(o_3 + 9U);

#line 272
    *_S228 = *_S228 + wd_0 * wi_0.y;
    float device* _S229 = kernelContext_37->lighting_0+(o_3 + 10U);

#line 273
    *_S229 = *_S229 + wd_0 * wi_0.z;
    float device* _S230 = kernelContext_37->lighting_0+(o_3 + 11U);

#line 274
    *_S230 = *_S230 + wd_0 * lit_0;
    return;
}


#line 951
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 951
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1220
void restirGbuffer_0(uint pixel_5, float3 p_4, float3 n_2, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_38)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_38->params_0[int(6)] & 1U);
    *(kernelContext_38->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_38->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_38->restir_0+(co_1 + 8U)) = p_4.x;
    *(kernelContext_38->restir_0+(co_1 + 9U)) = p_4.y;
    *(kernelContext_38->restir_0+(co_1 + 10U)) = p_4.z;
    *(kernelContext_38->restir_0+(co_1 + 11U)) = n_2.x;
    *(kernelContext_38->restir_0+(co_1 + 12U)) = n_2.y;
    *(kernelContext_38->restir_0+(co_1 + 13U)) = n_2.z;
    *(kernelContext_38->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_38->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 974
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S231 = Rng_next_0(rng_3);

#line 982
    float angle_0 = _S231 * 6.2831854820251465f;
    float _S232 = Rng_next_0(rng_3);

#line 983
    float rad_0 = sqrt(_S232) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 985
    bool _S233;
    if((*dx_0) != int(0))
    {

#line 986
        _S233 = true;

#line 986
    }
    else
    {

#line 986
        _S233 = (*dy_0) != int(0);

#line 986
    }

#line 986
    return _S233;
}


#line 954
bool restirCompatible_0(uint ro_1, float3 p_5, float3 n_3, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_39)
{
    if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 957
        return false;
    }
    if((dot(float3(*(kernelContext_39->restir_0+(ro_1 + 11U)), *(kernelContext_39->restir_0+(ro_1 + 12U)), *(kernelContext_39->restir_0+(ro_1 + 13U))), n_3)) < 0.89999997615814209f)
    {

#line 960
        return false;
    }

#line 961
    if((abs(*(kernelContext_39->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 962
        return false;
    }

#line 963
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_39->restir_0+(ro_1 + 15U));

#line 965
        bool _S234;

        if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 967
            _S234 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 967
        }
        else
        {

#line 967
            _S234 = false;

#line 967
        }

#line 966
        return _S234;
    }


    return (length(float3(*(kernelContext_39->restir_0+(ro_1 + 8U)), *(kernelContext_39->restir_0+(ro_1 + 9U)), *(kernelContext_39->restir_0+(ro_1 + 10U))) - p_5)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 474
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_40)
{

#line 474
    Lobes_0 _S235 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_40);


    return _S235.specular_1 + _S235.diffuse_0;
}


#line 1239
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_6, float3 n_4, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_41)
{
    uint w_5 = kernelContext_41->params_0[int(0)];
    uint _S236 = kernelContext_41->params_0[int(6)] & 1U;
    float _S237 = float(max(kernelContext_41->params_0[int(38)], 1U));



    float3 _S238 = float3(0.0f) ;

#line 1247
    bool hasHistory_0;



    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1251
        hasHistory_0 = true;

#line 1251
    }
    else
    {

#line 1251
        hasHistory_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1251
    }

#line 1251
    uint k_1;

#line 1251
    float pSel_0;

#line 1251
    float mTotal_0;

#line 1251
    float wsum_0;

#line 1251
    float3 cSel_0;

#line 1251
    float3 xSel_0;

#line 1251
    float3 nSel_0;

#line 1251
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1252
        bool crossFrame_0;

        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1254
            crossFrame_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1254
        }
        else
        {

#line 1254
            crossFrame_0 = false;

#line 1254
        }
        uint _S239 = pixel_6 % w_5;

#line 1255
        int nx_0 = int(_S239);
        uint _S240 = pixel_6 / w_5;

#line 1256
        int ny_0 = int(_S240);

#line 1256
        uint _S241;

        if(crossFrame_0)
        {

#line 1258
            _S241 = 0U;

#line 1258
        }
        else
        {

#line 1258
            _S241 = kernelContext_41->params_0[int(85)];

#line 1258
        }
        int _S242 = int(kernelContext_41->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1262
        pSel_0 = 0.0f;

#line 1262
        cSel_0 = _S238;

#line 1262
        xSel_0 = _S238;

#line 1262
        nSel_0 = _S238;

#line 1262
        lSel_0 = _S238;

#line 1262
        k_1 = 0U;

#line 1262
        mTotal_0 = 0.0f;

#line 1262
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1263
            if(k_1 < (1U + _S241))
            {
            }
            else
            {

#line 1263
                break;
            }

#line 1263
            bool _S243;

#line 1263
            bool _S244;

#line 1263
            int ny_1;

#line 1263
            int nx_1;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1269
                thread int dy_1;
                bool _S245 = sampleDiskOffset_0(_S242, &nrng_0, &dx_1, &dy_1);

#line 1270
                if(!_S245)
                {

#line 1271
                    k_1 = k_1 + 1U;

#line 1263
                    continue;
                }

#line 1272
                int nx_2 = nx_0 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_2 < int(0))
                {

#line 1274
                    hasHistory_0 = true;

#line 1274
                }
                else
                {

#line 1274
                    hasHistory_0 = ny_2 < int(0);

#line 1274
                }

#line 1274
                if(hasHistory_0)
                {

#line 1274
                    _S243 = true;

#line 1274
                }
                else
                {

#line 1274
                    _S243 = nx_2 >= int(w_5);

#line 1274
                }

#line 1274
                if(_S243)
                {

#line 1274
                    _S244 = true;

#line 1274
                }
                else
                {

#line 1274
                    _S244 = ny_2 >= int(kernelContext_41->params_0[int(1)]);

#line 1274
                }

#line 1274
                if(_S244)
                {

#line 1275
                    k_1 = k_1 + 1U;

#line 1263
                    continue;
                }

#line 1263
                ny_1 = ny_2;

#line 1263
                nx_1 = nx_2;



            }
            else
            {

#line 1267
                ny_1 = ny_0;

#line 1267
                nx_1 = nx_0;

#line 1267
            }

#line 1277
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S236 ^ 1U);

#line 1277
            float _S246 = surf_0->alpha_3;
            if(crossFrame_0)
            {

#line 1278
                hasHistory_0 = k_1 == 0U;

#line 1278
            }
            else
            {

#line 1278
                hasHistory_0 = false;

#line 1278
            }

#line 1278
            bool _S247 = restirCompatible_0(ro_2, p_6, n_4, pHitT_2, _S246, objMat_2, hasHistory_0, kernelContext_41);

#line 1278
            if(!_S247)
            {

#line 1279
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1280
            float _S248 = min(*(kernelContext_41->restir_0+(ro_2 + 26U)), _S237);
            if(_S248 <= 0.0f)
            {

#line 1282
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1283
            float mTotal_1 = mTotal_0 + _S248;
            if((as_type<uint>((*(kernelContext_41->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1284
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1286
            float3 pq_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 8U)), *(kernelContext_41->restir_0+(ro_2 + 9U)), *(kernelContext_41->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 16U)), *(kernelContext_41->restir_0+(ro_2 + 17U)), *(kernelContext_41->restir_0+(ro_2 + 18U)));
            float3 n2_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 19U)), *(kernelContext_41->restir_0+(ro_2 + 20U)), *(kernelContext_41->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_41->restir_0+(ro_2 + 22U)), *(kernelContext_41->restir_0+(ro_2 + 23U)), *(kernelContext_41->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_6;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_4, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1297
                _S243 = true;

#line 1297
            }
            else
            {

#line 1297
                _S243 = dR_0 < 0.0010000000474974513f;

#line 1297
            }

#line 1297
            if(_S243)
            {

#line 1297
                _S244 = true;

#line 1297
            }
            else
            {

#line 1297
                _S244 = dQ_0 < 0.0010000000474974513f;

#line 1297
            }

#line 1297
            bool _S249;

#line 1297
            if(_S244)
            {

#line 1297
                _S249 = true;

#line 1297
            }
            else
            {

#line 1297
                _S249 = cosR_0 < 0.05000000074505806f;

#line 1297
            }

#line 1297
            bool _S250;

#line 1297
            if(_S249)
            {

#line 1297
                _S250 = true;

#line 1297
            }
            else
            {

#line 1297
                _S250 = cosQ_0 < 0.05000000074505806f;

#line 1297
            }

#line 1297
            if(_S250)
            {

#line 1297
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1299
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1299
            bool _S251;
            if(jac_0 > 5.0f)
            {

#line 1300
                _S251 = true;

#line 1300
            }
            else
            {

#line 1300
                _S251 = jac_0 < 0.20000000298023224f;

#line 1300
            }

#line 1300
            if(_S251)
            {

#line 1300
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1263
            float3 _S252 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_41);

#line 1302
            float3 c_8 = _S252 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1303
            bool _S253;
            if(phat_0 <= 0.0f)
            {

#line 1304
                _S253 = true;

#line 1304
            }
            else
            {

#line 1304
                _S253 = !isfinite(phat_0);

#line 1304
            }

#line 1304
            bool _S254;

#line 1304
            if(_S253)
            {

#line 1304
                _S254 = true;

#line 1304
            }
            else
            {

#line 1304
                bool _S255 = occluded_0(p_6, wi_1, dR_0 * 0.99900001287460327f, kernelContext_41);

#line 1304
                _S254 = _S255;

#line 1304
            }

#line 1304
            if(_S254)
            {

#line 1304
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1306
            float wgt_0 = phat_0 * *(kernelContext_41->restir_0+(ro_2 + 25U)) * _S248 * jac_0;

#line 1306
            bool _S256;
            if(!isfinite(wgt_0))
            {

#line 1307
                _S256 = true;

#line 1307
            }
            else
            {

#line 1307
                _S256 = wgt_0 <= 0.0f;

#line 1307
            }

#line 1307
            if(_S256)
            {

#line 1307
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1309
            float wsum_1 = wsum_0 + wgt_0;
            float _S257 = Rng_next_0(rng_4);

#line 1310
            float pSel_1;

#line 1310
            float3 cSel_1;

#line 1310
            float3 xSel_1;

#line 1310
            float3 nSel_1;

#line 1310
            float3 lSel_1;

#line 1310
            if((_S257 * wsum_1) < wgt_0)
            {

#line 1310
                pSel_1 = phat_0;

#line 1310
                cSel_1 = c_8;

#line 1310
                xSel_1 = x2_0;

#line 1310
                nSel_1 = n2_0;

#line 1310
                lSel_1 = l2_1;

#line 1310
            }
            else
            {

#line 1310
                pSel_1 = pSel_0;

#line 1310
                cSel_1 = cSel_0;

#line 1310
                xSel_1 = xSel_0;

#line 1310
                nSel_1 = nSel_0;

#line 1310
                lSel_1 = lSel_0;

#line 1310
            }

#line 1310
            pSel_0 = pSel_1;

#line 1310
            cSel_0 = cSel_1;

#line 1310
            xSel_0 = xSel_1;

#line 1310
            nSel_0 = nSel_1;

#line 1310
            lSel_0 = lSel_1;

#line 1310
            mTotal_0 = mTotal_1;

#line 1310
            wsum_0 = wsum_1;

#line 1263
            k_1 = k_1 + 1U;

#line 1263
        }

#line 1252
    }
    else
    {

#line 1252
        pSel_0 = 0.0f;

#line 1252
        cSel_0 = _S238;

#line 1252
        xSel_0 = _S238;

#line 1252
        nSel_0 = _S238;

#line 1252
        lSel_0 = _S238;

#line 1252
        wsum_0 = 0.0f;

#line 1252
        mTotal_0 = 0.0f;

#line 1252
    }

#line 1320
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_41->restir_0+so_0) = wsum_0;
    *(kernelContext_41->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_41->restir_0+(so_0 + 2U)) = pSel_0;

#line 1323
    k_1 = 0U;
    for(;;)
    {

#line 1324
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1324
            break;
        }
        *(kernelContext_41->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1324
        k_1 = k_1 + 1U;

#line 1324
    }

#line 1331
    *(kernelContext_41->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 310
uint sampleAlias_0(float device* table_0, uint base_2, uint n_5, float u_2)
{
    float x_4 = u_2 * float(n_5);
    uint _S258 = min(uint(x_4), n_5 - 1U);

    uint _S259 = base_2 + 2U * _S258;

#line 315
    uint _S260;

#line 315
    if((x_4 - float(_S258)) < table_0[_S259])
    {

#line 315
        _S260 = _S258;

#line 315
    }
    else
    {

#line 315
        _S260 = (as_type<uint>((table_0[_S259 + 1U])));

#line 315
    }

#line 315
    return _S260;
}


#line 992
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_7, float3 n_6, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_42)
{
    uint o_4 = e_0 * 16U;
    float3 a_5 = float3(kernelContext_42->emitters_0[o_4], kernelContext_42->emitters_0[o_4 + 1U], kernelContext_42->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_42->emitters_0[o_4 + 3U], kernelContext_42->emitters_0[o_4 + 4U], kernelContext_42->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_42->emitters_0[o_4 + 6U], kernelContext_42->emitters_0[o_4 + 7U], kernelContext_42->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_7;
    float d2_0 = dot(toL_0, toL_0);
    float _S261 = sqrt(d2_0);

#line 1000
    *dist_0 = _S261;
    float3 _S262 = toL_0 / float3(max(_S261, 9.99999997475242708e-07f)) ;

#line 1001
    *wi_2 = _S262;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_5, c_9 - a_5)), _S262));
    *cosi_1 = dot(n_6, _S262);
    *g_0 = float3(kernelContext_42->emitters_0[o_4 + 9U], kernelContext_42->emitters_0[o_4 + 10U], kernelContext_42->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_42->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_42->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1007
    bool _S263;

    if((*cosi_1) > 0.0f)
    {

#line 1009
        _S263 = cosl_0 > 9.9999997473787516e-06f;

#line 1009
    }
    else
    {

#line 1009
        _S263 = false;

#line 1009
    }

#line 1009
    if(_S263)
    {

#line 1009
        _S263 = d2_0 > 9.999999960041972e-13f;

#line 1009
    }
    else
    {

#line 1009
        _S263 = false;

#line 1009
    }

#line 1009
    if(_S263)
    {

#line 1009
        _S263 = ((as_type<uint>((kernelContext_42->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1009
    }
    else
    {

#line 1009
        _S263 = false;

#line 1009
    }

#line 1009
    return _S263;
}


#line 531
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S264 = woL_3.z;

#line 535
    float _S265 = hh_1.z;

#line 535
    float _S266 = 4.0f * _S264;

    float _S267 = 1.0f - s_8->metallic_0;

#line 537
    float _S268 = 1.0f - s_8->transmission_1;
    float _S269 = wiL_2.z;
    float q_2 = (s_8->metallic_0 + _S267 * (s_8->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_8->eta_1) + _S268 * s_8->fSel_0)) * (G1_0(_S264, s_8->alpha_3) * D_0(_S265, s_8->alpha_3) / _S266) + _S267 * _S268 * (1.0f - s_8->fSel_0) * _S269 / 3.1415927410125732f;

#line 539
    float _S270 = s_8->sheenP_0;

#line 539
    float q_3;
    if((s_8->sheenP_0) > 0.0f)
    {

#line 540
        q_3 = (1.0f - _S270) * q_2 + _S270 * _S269 / 3.1415927410125732f;

#line 540
    }
    else
    {

#line 540
        q_3 = q_2;

#line 540
    }

    if((s_8->coat_0) > 0.0f)
    {

#line 542
        q_3 = (1.0f - s_8->coatP_0) * q_3 + s_8->coatP_0 * (G1_0(_S264, s_8->coatAlpha_0) * D_0(_S265, s_8->coatAlpha_0) / _S266);

#line 542
    }

#line 547
    return q_3;
}


#line 1013
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 1013
    float _S271 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S272 = plsa_1 * plsa_1;

#line 1016
    return _S272 / max(_S272 + _S271 * _S271, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1033
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_8, float3 n_7, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_43)
{

#line 1033
    uint selE_0;

#line 1033
    float q_4;

#line 1033
    float phat_1;

#line 1033
    float selPhat_0;

#line 1033
    float3 selX_0;

#line 1033
    bool hasHistory_1;

    uint w_6 = kernelContext_43->params_0[int(0)];
    uint cur_0 = kernelContext_43->params_0[int(6)] & 1U;
    uint _S273 = kernelContext_43->params_0[int(23)];
    float _S274 = float(max(kernelContext_43->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_43->params_0[int(37)], 1U));



    float3 _S275 = float3(0.0f) ;

#line 1043
    uint selE_1 = 0U;

#line 1043
    float selPhat_1 = 0.0f;

#line 1043
    float3 selX_1 = _S275;

#line 1043
    uint k_2 = 0U;

#line 1043
    float mTotal_2 = 0.0f;

#line 1043
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1045
        if(k_2 < (max(kernelContext_43->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1045
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_43->emitCdf_0, 0U, _S273, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_43->emitters_0[o_5], kernelContext_43->emitters_0[o_5 + 1U], kernelContext_43->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_43->emitters_0[o_5 + 3U], kernelContext_43->emitters_0[o_5 + 4U], kernelContext_43->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_43->emitters_0[o_5 + 6U], kernelContext_43->emitters_0[o_5 + 7U], kernelContext_43->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_43->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1058
            q_4 = kernelContext_43->emitters_0[o_5 + 13U] / area_0;

#line 1058
        }
        else
        {

#line 1058
            q_4 = 0.0f;

#line 1058
        }
        thread float3 wi_3;

#line 1059
        thread float3 g_1;
        thread float dist_1;

#line 1060
        thread float cosi_2;

#line 1060
        thread float plsa_2;

        if(q_4 > 0.0f)
        {

#line 1062
            bool _S276 = restirLight_0(lo_0, recv_1, x_7, p_8, n_7, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_43);

#line 1062
            hasHistory_1 = _S276;

#line 1062
        }
        else
        {

#line 1062
            hasHistory_1 = false;

#line 1062
        }

#line 1062
        if(hasHistory_1)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1064
            float3 _S277 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_43);
            float _S278 = lum_0(_S277 * g_1);

#line 1065
            float _S279 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 1065
            phat_1 = _S278 * _S279;

#line 1062
        }
        else
        {

#line 1062
            phat_1 = 0.0f;

#line 1062
        }

#line 1067
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S280 = Rng_next_0(rng_5);

#line 1072
            if((_S280 * wsum_3) < wgt_1)
            {

#line 1072
                selE_0 = lo_0 + 1U;

#line 1072
                selPhat_0 = phat_1;

#line 1072
                selX_0 = x_7;

#line 1072
            }
            else
            {

#line 1072
                selE_0 = selE_1;

#line 1072
                selPhat_0 = selPhat_1;

#line 1072
                selX_0 = selX_1;

#line 1072
            }

#line 1072
            selE_1 = selE_0;

#line 1072
            selPhat_1 = selPhat_0;

#line 1072
            selX_1 = selX_0;

#line 1072
            wsum_2 = wsum_3;

#line 1069
        }

#line 1045
        k_2 = k_2 + 1U;

#line 1045
        mTotal_2 = mTotal_3;

#line 1045
    }

#line 1081
    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1081
        hasHistory_1 = true;

#line 1081
    }
    else
    {

#line 1081
        hasHistory_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1081
    }

#line 1081
    uint k_3;

#line 1081
    bool crossFrame_1;

#line 1081
    bool _S281;

#line 1081
    bool _S282;

#line 1081
    bool _S283;

#line 1081
    int ny_3;

#line 1081
    int nx_3;
    if(hasHistory_1)
    {
        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1084
            crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1084
        }
        else
        {

#line 1084
            crossFrame_1 = false;

#line 1084
        }
        uint _S284 = pixel_7 % w_6;

#line 1085
        int nx_4 = int(_S284);
        uint _S285 = pixel_7 / w_6;

#line 1086
        int ny_4 = int(_S285);



        if(crossFrame_1)
        {

#line 1090
            k_2 = 0U;

#line 1090
        }
        else
        {

#line 1090
            k_2 = kernelContext_43->params_0[int(85)];

#line 1090
        }
        int _S286 = int(kernelContext_43->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1095
        k_3 = 0U;
        for(;;)
        {

#line 1096
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1096
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1102
                thread int dy_2;
                bool _S287 = sampleDiskOffset_0(_S286, &nrng_1, &dx_2, &dy_2);

#line 1103
                if(!_S287)
                {

#line 1104
                    k_3 = k_3 + 1U;

#line 1096
                    continue;
                }

#line 1105
                int nx_5 = nx_4 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_5 < int(0))
                {

#line 1107
                    _S281 = true;

#line 1107
                }
                else
                {

#line 1107
                    _S281 = ny_5 < int(0);

#line 1107
                }

#line 1107
                if(_S281)
                {

#line 1107
                    _S282 = true;

#line 1107
                }
                else
                {

#line 1107
                    _S282 = nx_5 >= int(w_6);

#line 1107
                }

#line 1107
                if(_S282)
                {

#line 1107
                    _S283 = true;

#line 1107
                }
                else
                {

#line 1107
                    _S283 = ny_5 >= int(kernelContext_43->params_0[int(1)]);

#line 1107
                }

#line 1107
                if(_S283)
                {

#line 1108
                    k_3 = k_3 + 1U;

#line 1096
                    continue;
                }

#line 1096
                ny_3 = ny_5;

#line 1096
                nx_3 = nx_5;



            }
            else
            {

#line 1100
                ny_3 = ny_4;

#line 1100
                nx_3 = nx_4;

#line 1100
            }

#line 1110
            uint ro_3 = restirBase_0(uint(ny_3) * w_6 + uint(nx_3), cur_0 ^ 1U);

#line 1110
            float _S288 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1111
                _S281 = k_3 == 0U;

#line 1111
            }
            else
            {

#line 1111
                _S281 = false;

#line 1111
            }

#line 1111
            bool _S289 = restirCompatible_0(ro_3, p_8, n_7, pHitT_3, _S288, objMat_3, _S281, kernelContext_43);

#line 1111
            if(!_S289)
            {

#line 1112
                k_3 = k_3 + 1U;

#line 1096
                continue;
            }

#line 1113
            float _S290 = min(*(kernelContext_43->restir_0+(ro_3 + 5U)), _S274);
            if(_S290 <= 0.0f)
            {

#line 1115
                k_3 = k_3 + 1U;

#line 1096
                continue;
            }

#line 1116
            uint ei_0 = (as_type<uint>((*(kernelContext_43->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S290;
            if(ei_0 == 0U)
            {

#line 1118
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1096
                continue;
            }

#line 1120
            float3 xc_0 = float3(*(kernelContext_43->restir_0+(ro_3 + 1U)), *(kernelContext_43->restir_0+(ro_3 + 2U)), *(kernelContext_43->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1121
            thread float3 g_2;
            thread float dist_2;

#line 1122
            thread float cosi_3;

#line 1122
            thread float plsa_3;

#line 1122
            bool _S291 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_8, n_7, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_43);

            if(_S291)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1126
                float3 _S292 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_43);
                float _S293 = lum_0(_S292 * g_2);

#line 1127
                float _S294 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 1127
                q_4 = _S293 * _S294;

#line 1124
            }
            else
            {

#line 1124
                q_4 = 0.0f;

#line 1124
            }

#line 1129
            float wgt_2 = q_4 * *(kernelContext_43->restir_0+(ro_3 + 4U)) * _S290;
            if(wgt_2 > 0.0f)
            {

#line 1130
                _S282 = isfinite(wgt_2);

#line 1130
            }
            else
            {

#line 1130
                _S282 = false;

#line 1130
            }

#line 1130
            if(_S282)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S295 = Rng_next_0(rng_5);

#line 1133
                if((_S295 * wsum_4) < wgt_2)
                {

#line 1133
                    selE_0 = ei_0;

#line 1133
                    phat_1 = q_4;

#line 1133
                    selX_0 = xc_0;

#line 1133
                }
                else
                {

#line 1133
                    selE_0 = selE_1;

#line 1133
                    phat_1 = selPhat_1;

#line 1133
                    selX_0 = selX_1;

#line 1133
                }

#line 1133
                selPhat_0 = wsum_4;

#line 1130
            }
            else
            {

#line 1130
                selE_0 = selE_1;

#line 1130
                phat_1 = selPhat_1;

#line 1130
                selX_0 = selX_1;

#line 1130
                selPhat_0 = wsum_2;

#line 1130
            }

#line 1130
            selE_1 = selE_0;

#line 1130
            selPhat_1 = phat_1;

#line 1130
            selX_1 = selX_0;

#line 1130
            mTotal_2 = mTotal_4;

#line 1130
            wsum_2 = selPhat_0;

#line 1096
            k_3 = k_3 + 1U;

#line 1096
        }

#line 1082
    }

#line 1142
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1143
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1143
    }
    else
    {

#line 1143
        crossFrame_1 = false;

#line 1143
    }

#line 1143
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S296 = selE_1 - 1U;

#line 1150
        thread float3 wi_5;

#line 1150
        thread float3 g_3;
        thread float dist_3;

#line 1151
        thread float cosi_4;

#line 1151
        thread float plsa_4;

#line 1151
        bool _S297 = restirLight_0(_S296, recv_1, selX_1, p_8, n_7, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_43);

#line 1151
        bool _S298 = occluded_0(p_8, wi_5, dist_3 * 0.99900001287460327f, kernelContext_43);

        (&r_6)->occ_0 = _S298;
        if(!_S298)
        {

#line 1160
            if(hasHistory_1)
            {
                if(kernelContext_43->params_0[int(6)] == 0U)
                {

#line 1162
                    crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1162
                }
                else
                {

#line 1162
                    crossFrame_1 = false;

#line 1162
                }
                uint _S299 = pixel_7 % w_6;

#line 1163
                int nx_6 = int(_S299);
                uint _S300 = pixel_7 / w_6;

#line 1164
                int ny_6 = int(_S300);
                if(crossFrame_1)
                {

#line 1165
                    k_2 = 0U;

#line 1165
                }
                else
                {

#line 1165
                    k_2 = kernelContext_43->params_0[int(85)];

#line 1165
                }
                int _S301 = int(kernelContext_43->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1168
                k_3 = 0U;

#line 1168
                q_4 = mInit_0;
                for(;;)
                {

#line 1169
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1169
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1175
                        thread int dy_3;
                        bool _S302 = sampleDiskOffset_0(_S301, &nrng_2, &dx_3, &dy_3);

#line 1176
                        if(!_S302)
                        {

#line 1177
                            k_3 = k_3 + 1U;

#line 1169
                            continue;
                        }

#line 1178
                        int nx_7 = nx_6 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_7 < int(0))
                        {

#line 1180
                            hasHistory_1 = true;

#line 1180
                        }
                        else
                        {

#line 1180
                            hasHistory_1 = ny_7 < int(0);

#line 1180
                        }

#line 1180
                        if(hasHistory_1)
                        {

#line 1180
                            _S281 = true;

#line 1180
                        }
                        else
                        {

#line 1180
                            _S281 = nx_7 >= int(w_6);

#line 1180
                        }

#line 1180
                        if(_S281)
                        {

#line 1180
                            _S282 = true;

#line 1180
                        }
                        else
                        {

#line 1180
                            _S282 = ny_7 >= int(kernelContext_43->params_0[int(1)]);

#line 1180
                        }

#line 1180
                        if(_S282)
                        {

#line 1181
                            k_3 = k_3 + 1U;

#line 1169
                            continue;
                        }

#line 1169
                        ny_3 = ny_7;

#line 1169
                        nx_3 = nx_7;



                    }
                    else
                    {

#line 1173
                        ny_3 = ny_6;

#line 1173
                        nx_3 = nx_6;

#line 1173
                    }

#line 1183
                    uint ro_4 = restirBase_0(uint(ny_3) * w_6 + uint(nx_3), cur_0 ^ 1U);

#line 1183
                    float _S303 = surf_2->alpha_3;
                    if(crossFrame_1)
                    {

#line 1184
                        hasHistory_1 = k_3 == 0U;

#line 1184
                    }
                    else
                    {

#line 1184
                        hasHistory_1 = false;

#line 1184
                    }

#line 1184
                    bool _S304 = restirCompatible_0(ro_4, p_8, n_7, pHitT_3, _S303, objMat_3, hasHistory_1, kernelContext_43);

#line 1184
                    if(!_S304)
                    {

#line 1185
                        k_3 = k_3 + 1U;

#line 1169
                        continue;
                    }

#line 1186
                    float _S305 = min(*(kernelContext_43->restir_0+(ro_4 + 5U)), _S274);
                    if(_S305 <= 0.0f)
                    {

#line 1188
                        k_3 = k_3 + 1U;

#line 1169
                        continue;
                    }

#line 1189
                    if(crossFrame_1)
                    {

#line 1189
                        _S281 = k_3 == 0U;

#line 1189
                    }
                    else
                    {

#line 1189
                        _S281 = false;

#line 1189
                    }

#line 1189
                    if(_S281)
                    {

#line 1189
                        selX_0 = p_8;

#line 1189
                    }
                    else
                    {

#line 1189
                        selX_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 8U)), *(kernelContext_43->restir_0+(ro_4 + 9U)), *(kernelContext_43->restir_0+(ro_4 + 10U)));

#line 1189
                    }
                    if(crossFrame_1)
                    {

#line 1190
                        _S282 = k_3 == 0U;

#line 1190
                    }
                    else
                    {

#line 1190
                        _S282 = false;

#line 1190
                    }

#line 1190
                    float3 qn_0;

#line 1190
                    if(_S282)
                    {

#line 1190
                        qn_0 = n_7;

#line 1190
                    }
                    else
                    {

#line 1190
                        qn_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 11U)), *(kernelContext_43->restir_0+(ro_4 + 12U)), *(kernelContext_43->restir_0+(ro_4 + 13U)));

#line 1190
                    }
                    if((length(selX_0 - p_8)) < 9.9999997473787516e-05f)
                    {

#line 1191
                        q_4 = q_4 + _S305;


                        k_3 = k_3 + 1U;

#line 1169
                        continue;
                    }

#line 1196
                    thread float3 qwi_0;

#line 1196
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1197
                    thread float qcosi_0;

#line 1197
                    thread float qplsa_0;

#line 1197
                    bool _S306 = restirLight_0(_S296, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_43);

                    if(_S306)
                    {

#line 1199
                        bool _S307 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_43);

#line 1199
                        _S283 = !_S307;

#line 1199
                    }
                    else
                    {

#line 1199
                        _S283 = false;

#line 1199
                    }

#line 1198
                    if(_S283)
                    {

#line 1198
                        phat_1 = q_4 + _S305;

#line 1198
                    }
                    else
                    {

#line 1198
                        phat_1 = q_4;

#line 1198
                    }

#line 1198
                    q_4 = phat_1;

#line 1169
                    k_3 = k_3 + 1U;

#line 1169
                }

#line 1160
            }
            else
            {

#line 1160
                q_4 = mInit_0;

#line 1160
            }

#line 1205
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1206
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1206
            }
            else
            {

#line 1206
                hasHistory_1 = false;

#line 1206
            }

#line 1206
            if(hasHistory_1)
            {

#line 1206
                selPhat_1 = wOut_0;

#line 1206
            }
            else
            {

#line 1206
                selPhat_1 = 0.0f;

#line 1206
            }

#line 1206
            (&r_6)->W_0 = selPhat_1;

#line 1154
        }

#line 1148
    }

#line 1209
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_43->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_43->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_43->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_43->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S308 = kernelContext_43->restir_0+(co_2 + 4U);

#line 1214
    if((&r_6)->occ_0)
    {

#line 1214
        selPhat_1 = 0.0f;

#line 1214
    }
    else
    {

#line 1214
        selPhat_1 = (&r_6)->W_0;

#line 1214
    }

#line 1214
    *_S308 = selPhat_1;
    *(kernelContext_43->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 318
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_44)
{
    uint w_7 = kernelContext_44->params_0[int(24)];
    uint h_5 = kernelContext_44->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_44->envMarginal_0, 0U, h_5, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_44->envCond_0, j_4 * w_7 * 2U, w_7, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 326
    float3 _S309 = envTexel_0(i_7, j_4, kernelContext_44);
    *le_0 = _S309;
    float _S310 = lum_0(_S309);

#line 328
    float _S311 = pf_0(26U, kernelContext_44);

#line 328
    *pdf_0 = _S310 * _S311;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 113
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_45)
{

#line 113
    float _S312 = pf_0(45U, kernelContext_45);

#line 113
    float _S313 = pf_0(46U, kernelContext_45);

#line 113
    float _S314 = pf_0(47U, kernelContext_45);

#line 113
    float _S315 = pf_0(48U, kernelContext_45);

#line 113
    return float4(_S312, _S313, _S314, _S315);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_9, KernelContext_0 thread* kernelContext_46)
{

#line 53
    float4 _S316 = nrcBounds_0(kernelContext_46);

#line 53
    return saturate((p_9 - _S316.xyz) * float3(_S316.w) );
}


#line 29
float nrcLevelRes_0(uint l_1)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_1)));
}


#line 24
uint nrcHash_0(uint3 c_10, uint level_0)
{
    return ((((c_10.x) ^ (c_10.y * 2654435761U)) ^ (c_10.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_3, uint level_1, uint k_4, uint thread* slot_1, float thread* w_8)
{

    float3 s_9 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_9);
    float3 t_2 = s_9 - f_2;
    uint _S317 = k_4 & 1U;

#line 47
    uint _S318 = (k_4 >> 1U) & 1U;

#line 47
    uint _S319 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S317, _S318, _S319);

#line 48
    float _S320;
    if(_S317 != 0U)
    {

#line 49
        _S320 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S320 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S321;

#line 49
    if(_S318 != 0U)
    {

#line 49
        _S321 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S321 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S322 = _S320 * _S321;

#line 49
    if(_S319 != 0U)
    {

#line 49
        _S320 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S320 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_8 = _S322 * _S320;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S323;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S323 = x_8;

#line 55
    }
    else
    {

#line 55
        _S323 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S323;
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
NrcAct_0 nrcForward_0(float3 p_10, float3 n_8, KernelContext_0 thread* kernelContext_47)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_6;

#line 59
    float3 _S324 = nrcUnit_0(p_10, kernelContext_47);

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
            nrcCorner_0(_S324, l_2, k_5, &slot_2, &w_9);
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
        uint _S325 = 2U * l_2;

#line 72
        (&a_6)->x_9[_S325] = f0_1;
        (&a_6)->x_9[_S325 + 1U] = f1_0;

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
        (&a_6)->x_9[16U + k_5] = n_8[k_5];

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
        float device* _S326 = kernelContext_47->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S326;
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
            float s_10 = f0_1 + *(kernelContext_47->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_6)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

#line 80
            f0_1 = s_10;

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
        float device* _S327 = kernelContext_47->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S327;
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
            float s_11 = f0_1 + *(kernelContext_47->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_6)->a1_0[k_5];

#line 87
            k_5 = k_5 + 1U;

#line 87
            f0_1 = s_11;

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
        float device* _S328 = kernelContext_47->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S328;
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
            float s_12 = f0_1 + *(kernelContext_47->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_6)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_12;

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

float3 nrcQuery_0(float3 p_11, float3 n_9, KernelContext_0 thread* kernelContext_48)
{

#line 102
    NrcAct_0 _S329 = nrcForward_0(p_11, n_9, kernelContext_48);

#line 102
    return _S329.y_3;
}


#line 199 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_2, float u2_2)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S330 = vh_0.x;

#line 202
    float _S331 = vh_0.y;

#line 202
    float lensq_0 = _S330 * _S330 + _S331 * _S331;

#line 202
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 203
        t1_0 = float3(- _S331, _S330, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 203
    }
    else
    {

#line 203
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 203
    }

    float r_7 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_7 = r_7 * cos(phi_3);

    float s_13 = 0.5f * (1.0f + vh_0.z);
    float _S332 = 1.0f - a_7 * a_7;

#line 210
    float b_2 = (1.0f - s_13) * sqrt(_S332) + s_13 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_7)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S332 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 630
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_3;
};


#line 1344
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_8, KernelContext_0 thread* kernelContext_49)
{

#line 1344
    uint k_6;

#line 1344
    int chan_1;

#line 1344
    bool alive_0;

#line 1344
    bool _S333;

#line 1344
    float dist_4;

#line 1344
    float vv_0;

#line 1344
    float us_0;

#line 1344
    float _S334;

#line 1344
    float _S335;

#line 1344
    float3 wi_6;

#line 1344
    float3 li_0;

#line 1344
    bool _S336;

#line 1344
    bool _S337;

#line 1344
    bool chooseEnv_0;

#line 1344
    bool _S338;

#line 1344
    bool track_0;

#line 1344
    float _S339 = pf_0(20U, kernelContext_49);

#line 1344
    float _S340 = pf_0(21U, kernelContext_49);

#line 1344
    float _S341 = pf_0(22U, kernelContext_49);

    float3 _S342 = float3(_S339, _S340, _S341);
    bool _S343 = kernelContext_49->params_0[int(28)] != 0U;
    uint _S344 = kernelContext_49->params_0[int(5)];
    uint emitterCount_0 = kernelContext_49->params_0[int(23)];
    bool hasEnv_0 = kernelContext_49->params_0[int(24)] > 0U;

#line 1350
    float wDist_0;

    if(hasEnv_0)
    {

#line 1352
        if(emitterCount_0 > 0U)
        {

#line 1352
            wDist_0 = 0.5f;

#line 1352
        }
        else
        {

#line 1352
            wDist_0 = 1.0f;

#line 1352
        }

#line 1352
    }
    else
    {

#line 1352
        wDist_0 = 0.0f;

#line 1352
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1354
    uint cls_4 = st_2->cls_0;

#line 1354
    float3 dir_1 = st_2->dir_0;

#line 1354
    float3 org_1 = st_2->org_0;

#line 1354
    int chan_2 = st_2->chan_0;

#line 1354
    uint once_0 = 0U;

#line 1354
    float3 thr_1 = st_2->thr_0;

#line 1361
    for(;;)
    {

#line 1361
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1361
            chan_1 = chan_2;

#line 1361
            alive_0 = true;

#line 1361
            break;
        }

#line 1361
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1365
                alive_0 = depth_6 == 0U;

#line 1365
            }
            else
            {

#line 1365
                alive_0 = false;

#line 1365
            }

#line 1365
            if(alive_0)
            {

#line 1365
                alive_0 = kernelContext_49->params_0[int(36)] != 0U;

#line 1365
            }
            else
            {

#line 1365
                alive_0 = false;

#line 1365
            }

#line 1365
            if(alive_0)
            {

#line 1365
                restirClear_0(pixel_8, kernelContext_49);

#line 1365
            }


            if(depth_6 == 0U)
            {

#line 1368
                alive_0 = kernelContext_49->params_0[int(42)] != 0U;

#line 1368
            }
            else
            {

#line 1368
                alive_0 = false;

#line 1368
            }

#line 1368
            if(alive_0)
            {

#line 1368
                chan_1 = chan_2;

#line 1368
                alive_0 = false;


                break;
            }

#line 1371
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S342, kernelContext_49);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1380
                        alive_0 = depth_6 == 1U;

#line 1380
                    }
                    else
                    {

#line 1380
                        alive_0 = false;

#line 1380
                    }

#line 1380
                    if(alive_0)
                    {

#line 1380
                        wDist_0 = 1.0f;

#line 1380
                    }

#line 1380
                    float _S345 = envPdf_0(dir_1, kernelContext_49);

#line 1380
                    float pl_0 = wDist_0 * _S345;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1382
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1382
                    }
                    else
                    {

#line 1382
                        wDist_0 = 1.0f;

#line 1382
                    }

#line 1382
                    wB_0 = wDist_0;

#line 1378
                }
                else
                {

#line 1378
                    wB_0 = 1.0f;

#line 1378
                }

#line 1378
                float3 _S346 = envRadiance_0(dir_1, kernelContext_49);

#line 1378
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S346 * float3(wB_0) , kernelContext_49);

#line 1375
            }

#line 1375
            chan_1 = chan_2;

#line 1375
            alive_0 = false;

#line 1386
            break;
        }

#line 1386
        uint _S347 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;

#line 1389
        uint _S348 = hq_0->prim_2;
        uint tri_3 = kernelContext_49->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_49->instances_0[inst_5];
        uint _S349 = inst_5 + 4U;

#line 1392
        float3 _S350 = vertexPos_0(kernelContext_49->indices_0[tri_3] + vo_3, kernelContext_49);

#line 1392
        float3 _S351 = transformPoint_0(_S349, _S350, kernelContext_49);
        uint _S352 = tri_3 + 1U;

#line 1393
        float3 _S353 = vertexPos_0(kernelContext_49->indices_0[_S352] + vo_3, kernelContext_49);

#line 1393
        float3 _S354 = transformPoint_0(_S349, _S353, kernelContext_49);
        uint _S355 = tri_3 + 2U;

#line 1394
        float3 _S356 = vertexPos_0(kernelContext_49->indices_0[_S355] + vo_3, kernelContext_49);

#line 1394
        float3 _S357 = transformPoint_0(_S349, _S356, kernelContext_49);

        float3 _S358 = _S354 - _S351;

#line 1396
        float3 _S359 = _S357 - _S351;

#line 1396
        float3 _S360 = cross(_S358, _S359);

#line 1396
        float3 nOut_0 = normalize(_S360);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1398
        float3 ng_0;
        if(outside_1)
        {

#line 1399
            ng_0 = nOut_0;

#line 1399
        }
        else
        {

#line 1399
            ng_0 = - nOut_0;

#line 1399
        }

#line 1399
        float _S361 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S361) ;

#line 1408
        float3 e3_0 = hit_1 - _S351;
        float d11_0 = dot(_S358, _S358);
        float d12_0 = dot(_S358, _S359);
        float d22_0 = dot(_S359, _S359);
        float _S362 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S363 = dot(e3_0, _S358);

#line 1413
        float _S364 = dot(e3_0, _S359);

#line 1413
        float b1_1 = (d22_0 * _S363 - d12_0 * _S364) / _S362;
        float b2_1 = (d11_0 * _S364 - d12_0 * _S363) / _S362;

#line 1414
        uint lobeCls_0;

#line 1414
        float3 ns_2;

#line 1414
        float3 n_10;

#line 1414
        float3 albedo_2;

#line 1414
        float3 texEmission_0;

        if(kernelContext_49->params_0[int(81)] != 0U)
        {

#line 1416
            float _S365 = opacityAt_0(_S347, _S348, float2(b1_1, b2_1), kernelContext_49);


            if(_S365 < 1.0f)
            {

#line 1419
                float _S366 = Rng_next_0(&rng_6);

#line 1419
                alive_0 = _S366 >= _S365;

#line 1419
            }
            else
            {

#line 1419
                alive_0 = false;

#line 1419
            }

#line 1419
            if(alive_0)
            {
                uint miPass_0 = kernelContext_49->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_49->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1423
                    alive_0 = volDens_0 > 0.0f;

#line 1423
                }
                else
                {

#line 1423
                    alive_0 = false;

#line 1423
                }

#line 1423
                if(alive_0)
                {

#line 1423
                    alive_0 = outside_1;

#line 1423
                }
                else
                {

#line 1423
                    alive_0 = false;

#line 1423
                }

#line 1423
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_49->materials_0[miPass_0 + 28U], kernelContext_49->materials_0[miPass_0 + 29U], kernelContext_49->materials_0[miPass_0 + 30U]);
                    float3 _S367 = float3(1.0f) ;

#line 1426
                    float3 sigmaA_0 = ((_S367 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S368 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1427
                    k_6 = 0U;

#line 1427
                    ns_2 = _S368;

#line 1427
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1430
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1430
                            alive_0 = false;

#line 1430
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

#line 1439
                            bool _S369 = ((&wq_0)->next());

#line 1439
                            if(_S369)
                            {
                            }
                            else
                            {

#line 1439
                                break;
                            }

#line 1439
                        }
                        uint _S370 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1440
                        if(_S370 != 1U)
                        {

#line 1440
                            alive_0 = false;
                            break;
                        }

#line 1442
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S371 = ((&wq_0)->get_committed_instance_id());

#line 1444
                        uint _S372 = ((&wq_0)->get_committed_primitive_id());

#line 1444
                        float2 _S373 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1444
                        float _S374 = opacityAt_0(_S371, _S372, _S373, kernelContext_49);
                        if(_S374 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1448
                            ns_2 = wOrg_0;

#line 1448
                            wDist_0 = wDist_1;

#line 1430
                            continue;
                        }

#line 1430
                        alive_0 = true;

#line 1430
                        wDist_0 = wDist_1;

#line 1451
                        break;
                    }
                    if(alive_0)
                    {

#line 1453
                        n_10 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1453
                    }
                    else
                    {

#line 1453
                        n_10 = float3(0.0f) ;

#line 1453
                    }
                    if(hasEnv_0)
                    {

#line 1454
                        float3 _S375 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_49);

#line 1454
                        albedo_2 = _S375;

#line 1454
                    }
                    else
                    {

#line 1454
                        albedo_2 = _S342;

#line 1454
                    }

                    float3 _S376 = float3(0.0f) ;

#line 1456
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1457
                        if(lobeCls_0 < _S344)
                        {
                        }
                        else
                        {

#line 1457
                            texEmission_0 = _S376;

#line 1457
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_49->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 7U])))));
                            float _S377 = sWi_0.y;

#line 1463
                            if(_S377 > 0.0f)
                            {

#line 1463
                                bool _S378 = occluded_0(hit_1 + ng_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_49);

#line 1463
                                _S333 = !_S378;

#line 1463
                            }
                            else
                            {

#line 1463
                                _S333 = false;

#line 1463
                            }

#line 1463
                            if(_S333)
                            {

#line 1463
                                texEmission_0 = clamp(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S377)) , _S376, float3(0.2800000011920929f) );

#line 1463
                            }
                            else
                            {

#line 1463
                                texEmission_0 = _S376;

#line 1463
                            }

#line 1468
                            break;
                        }

#line 1457
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1457
                    }

#line 1457
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S367 - n_10) * (volAbs_0 * (float3(0.045000001788139343f)  * albedo_2 + texEmission_0 + float3(0.045000001788139343f) )), kernelContext_49);

#line 1473
                    if(!alive_0)
                    {

#line 1473
                        chan_1 = chan_2;

#line 1473
                        alive_0 = false;


                        break;
                    }

#line 1476
                    thr_1 = thr_1 * n_10;

#line 1423
                }

#line 1423
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1423
                chan_1 = chan_2;

#line 1423
                alive_0 = true;

#line 1481
                break;
            }

#line 1416
        }

#line 1485
        float3 _S379 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S380 = depth_6 == 1U;

#line 1486
        if(_S380)
        {

#line 1486
            alive_0 = st_2->gi_0;

#line 1486
        }
        else
        {

#line 1486
            alive_0 = false;

#line 1486
        }

#line 1486
        if(alive_0)
        {

            uint _S381 = restirBase_0(pixel_8, kernelContext_49->params_0[int(6)] & 1U);

#line 1489
            k_6 = 0U;
            for(;;)
            {

#line 1490
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1490
                    break;
                }
                *(kernelContext_49->restir_0+(_S381 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_49->restir_0+(_S381 + 19U + k_6)) = ng_0[k_6];

#line 1490
                k_6 = k_6 + 1U;

#line 1490
            }

#line 1495
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1486
        }

#line 1500
        float _S382 = 1.0f - b1_1 - b2_1;

#line 1500
        float3 _S383 = vertexNormal_0(kernelContext_49->indices_0[tri_3] + vo_3, kernelContext_49);

#line 1500
        float3 _S384 = float3(_S382)  * _S383;

#line 1500
        float3 _S385 = vertexNormal_0(kernelContext_49->indices_0[_S352] + vo_3, kernelContext_49);

#line 1500
        float3 _S386 = _S384 + float3(b1_1)  * _S385;

#line 1500
        float3 _S387 = vertexNormal_0(kernelContext_49->indices_0[_S355] + vo_3, kernelContext_49);

#line 1500
        float3 nsObj_1 = _S386 + float3(b2_1)  * _S387;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1502
            float3 _S388 = transformNormal_0(_S349, nsObj_1, kernelContext_49);

            float3 ns_3 = normalize(_S388);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1505
                ns_2 = - ns_3;

#line 1505
            }
            else
            {

#line 1505
                ns_2 = ns_3;

#line 1505
            }

#line 1502
        }
        else
        {

#line 1502
            ns_2 = nOut_0;

#line 1502
        }

#line 1508
        if(outside_1)
        {

#line 1508
            n_10 = ns_2;

#line 1508
        }
        else
        {

#line 1508
            n_10 = - ns_2;

#line 1508
        }


        uint _S389 = inst_5 + 2U;

#line 1511
        uint mi_2 = kernelContext_49->instances_0[_S389] * 32U;
        float3 albedo_3 = float3(kernelContext_49->materials_0[mi_2], kernelContext_49->materials_0[mi_2 + 1U], kernelContext_49->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_49->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_49->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_49->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_49->materials_0[mi_2 + 13U]);
        float2 _S390 = float2(1.0f) ;
        float3 _S391 = float3(1.0f) ;

#line 1519
        float3 n_11;

#line 1519
        float3 n_12;

#line 1519
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            float2 uv0_2 = float2(kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[tri_3] + vo_3)], kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[tri_3] + vo_3) + 1U]);


            float2 _S392 = float2(kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S352] + vo_3)], kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S352] + vo_3) + 1U]) - uv0_2;

#line 1525
            float2 _S393 = float2(kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S355] + vo_3)], kernelContext_49->uvs_0[2U * (kernelContext_49->indices_0[_S355] + vo_3) + 1U]) - uv0_2;

#line 1525
            float2 uv_2 = uv0_2 + float2(b1_1)  * _S392 + float2(b2_1)  * _S393;


            float _S394 = _S392.x;

#line 1528
            float _S395 = _S393.y;

#line 1528
            float _S396 = _S394 * _S395;

#line 1528
            float _S397 = _S392.y;

#line 1528
            float _S398 = _S393.x;

#line 1528
            float uvPerWorld_0 = sqrt(abs(_S396 - _S397 * _S398) / max(length(_S360), 9.99999968265522539e-21f));
            float _S399 = st_2->pathLen_0;

#line 1529
            float _S400 = pf_0(27U, kernelContext_49);

#line 1529
            float footprint_1 = _S399 * _S400 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1530
                float3 _S401 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1530
                albedo_2 = albedo_3 * _S401;

#line 1530
            }
            else
            {

#line 1530
                albedo_2 = albedo_3;

#line 1530
            }

            if(texMR_0 > 0U)
            {

#line 1532
                float3 _S402 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1532
                texRM_0 = _S402.yz;

#line 1532
            }
            else
            {

#line 1532
                texRM_0 = _S390;

#line 1532
            }

            if(texEm_0 > 0U)
            {

#line 1534
                float3 _S403 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1534
                texEmission_0 = _S403;

#line 1534
            }
            else
            {

#line 1534
                texEmission_0 = _S391;

#line 1534
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S396 - _S398 * _S397;

#line 1539
                float3 _S404 = float3(det_1) ;
                float3 dPdu_1 = (_S358 * float3(_S395)  - _S359 * float3(_S397) ) / _S404;
                float3 dPdv_1 = (_S359 * float3(_S394)  - _S358 * float3(_S398) ) / _S404;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1543
                    _S333 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1543
                }
                else
                {

#line 1543
                    _S333 = false;

#line 1543
                }

#line 1543
                if(_S333)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1547
                        n_11 = - bt_2;

#line 1547
                    }
                    else
                    {

#line 1547
                        n_11 = bt_2;

#line 1547
                    }

#line 1547
                    float3 _S405 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_49);

                    float3 nt_1 = _S405 * float3(2.0f)  - float3(1.0f) ;
                    uint _S406 = mi_2 + 14U;

#line 1550
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_49->materials_0[_S406]))  * tg_3 + float3((nt_1.y * kernelContext_49->materials_0[_S406]))  * n_11 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1551
                        n_12 = ns_4;

#line 1551
                    }
                    else
                    {

#line 1551
                        n_12 = - ns_4;

#line 1551
                    }

#line 1551
                    n_11 = n_12;

#line 1543
                }
                else
                {

#line 1543
                    n_11 = n_10;

#line 1543
                }

#line 1536
            }
            else
            {

#line 1536
                n_11 = n_10;

#line 1536
            }

#line 1520
        }
        else
        {

#line 1520
            n_11 = n_10;

#line 1520
            texEmission_0 = _S391;

#line 1520
            texRM_0 = _S390;

#line 1520
            albedo_2 = albedo_3;

#line 1520
        }

#line 1557
        float woN_0 = dot(n_11, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1558
            n_12 = normalize(n_11 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1558
        }
        else
        {

#line 1558
            n_12 = n_11;

#line 1558
        }


        float3 _S407 = float3(kernelContext_49->materials_0[mi_2 + 3U], kernelContext_49->materials_0[mi_2 + 4U], kernelContext_49->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1563
            uint _S408 = emitMask_0(_S347, kernelContext_49);

#line 1563
            uint _S409 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_49);

#line 1563
            _S333 = (_S408 & _S409) == 0U;

#line 1563
        }
        else
        {

#line 1563
            _S333 = false;

#line 1563
        }

#line 1563
        float3 le_1;

#line 1563
        if(_S333)
        {

#line 1563
            le_1 = float3(0.0f) ;

#line 1563
        }
        else
        {

#line 1563
            le_1 = _S407;

#line 1563
        }

#line 1563
        bool _S410;

#line 1563
        bool _S411;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_49->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1569
                _S410 = eb_0 != 0U;

#line 1569
            }
            else
            {

#line 1569
                _S410 = false;

#line 1569
            }

#line 1569
            if(_S410)
            {
                uint e_2 = (eb_0 - 1U + _S348) * 16U;
                float _S412 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1573
                    _S411 = _S380;

#line 1573
                }
                else
                {

#line 1573
                    _S411 = false;

#line 1573
                }

#line 1573
                if(_S411)
                {

#line 1573
                    wB_0 = 1.0f;

#line 1573
                }
                else
                {

#line 1573
                    wB_0 = 1.0f - wDist_0;

#line 1573
                }

#line 1573
                float pl_1 = wB_0 * kernelContext_49->emitters_0[e_2 + 13U] * _S361 * _S361 / (kernelContext_49->emitters_0[e_2 + 12U] * _S412);

#line 1573
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1569
            }
            else
            {

#line 1569
                wB_0 = 1.0f;

#line 1569
            }

#line 1576
            float3 _S413 = thr_1 * le_1 * float3(wB_0) ;

#line 1576
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S413, kernelContext_49);
            if(_S380)
            {

#line 1577
                _S411 = st_2->gi_0;

#line 1577
            }
            else
            {

#line 1577
                _S411 = false;

#line 1577
            }

#line 1577
            if(_S411)
            {


                uint _S414 = restirScratch_0(pixel_8) + 18U;

#line 1581
                k_6 = 0U;
                for(;;)
                {

#line 1582
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1582
                        break;
                    }

#line 1583
                    float device* _S415 = kernelContext_49->restir_0+(_S414 + k_6);

#line 1583
                    *_S415 = *_S415 + _S413[k_6];

#line 1582
                    k_6 = k_6 + 1U;

#line 1582
                }

#line 1577
            }

#line 1565
        }

#line 1586
        float metallic_1 = kernelContext_49->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_49->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_49->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_49->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_49->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1591
            _S410 = transmission_2 > 0.0f;

#line 1591
        }
        else
        {

#line 1591
            _S410 = false;

#line 1591
        }

#line 1591
        float eta_2;

#line 1591
        float sss_0;

#line 1591
        float3 thr_2;

#line 1591
        if(_S410)
        {


            if(chan_2 < int(0))
            {
                float _S416 = Rng_next_0(&rng_6);

#line 1597
                int _S417 = min(int(_S416 * 3.0f), int(2));
                if(_S417 == int(0))
                {

#line 1598
                    wB_0 = 1.0f;

#line 1598
                }
                else
                {

#line 1598
                    wB_0 = 0.0f;

#line 1598
                }

#line 1598
                if(_S417 == int(1))
                {

#line 1598
                    eta_2 = 1.0f;

#line 1598
                }
                else
                {

#line 1598
                    eta_2 = 0.0f;

#line 1598
                }

#line 1598
                if(_S417 == int(2))
                {

#line 1598
                    sss_0 = 1.0f;

#line 1598
                }
                else
                {

#line 1598
                    sss_0 = 0.0f;

#line 1598
                }

#line 1598
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1598
                chan_1 = _S417;

#line 1598
                thr_2 = thr_3;

#line 1595
            }
            else
            {

#line 1595
                chan_1 = chan_2;

#line 1595
                thr_2 = thr_1;

#line 1595
            }

#line 1595
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1591
        }
        else
        {

#line 1591
            wB_0 = ior_2;

#line 1591
            chan_1 = chan_2;

#line 1591
            thr_2 = thr_1;

#line 1591
        }

#line 1604
        if(_S380)
        {

#line 1604
            _S411 = st_2->gi_0;

#line 1604
        }
        else
        {

#line 1604
            _S411 = false;

#line 1604
        }

#line 1604
        bool _S418;

#line 1604
        if(_S411)
        {

#line 1604
            _S418 = transmission_2 > 0.0f;

#line 1604
        }
        else
        {

#line 1604
            _S418 = false;

#line 1604
        }

#line 1604
        if(_S418)
        {

#line 1605
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1604
        }

        float _S419 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1607
            eta_2 = wB_0;

#line 1607
        }
        else
        {

#line 1607
            eta_2 = 1.0f / wB_0;

#line 1607
        }

        if(sssCompiled_0)
        {

#line 1609
            sss_0 = kernelContext_49->materials_0[mi_2 + 24U];

#line 1609
        }
        else
        {

#line 1609
            sss_0 = 0.0f;

#line 1609
        }

#line 1609
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1610
            sssRad_1 = float3(kernelContext_49->materials_0[mi_2 + 25U], kernelContext_49->materials_0[mi_2 + 26U], kernelContext_49->materials_0[mi_2 + 27U]);

#line 1610
        }
        else
        {

#line 1610
            sssRad_1 = float3(0.0f) ;

#line 1610
        }
        float _S420 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1611
        bool _S421;
        if(sssCompiled_0)
        {

#line 1612
            _S421 = outside_1;

#line 1612
        }
        else
        {

#line 1612
            _S421 = false;

#line 1612
        }

#line 1612
        bool _S422;

#line 1612
        if(_S421)
        {

#line 1612
            _S422 = sss_0 > 0.0010000000474974513f;

#line 1612
        }
        else
        {

#line 1612
            _S422 = false;

#line 1612
        }

#line 1612
        bool _S423;

#line 1612
        if(_S422)
        {

#line 1612
            _S423 = _S420 > 9.9999997473787516e-06f;

#line 1612
        }
        else
        {

#line 1612
            _S423 = false;

#line 1612
        }

#line 1612
        bool _S424;

#line 1612
        if(_S423)
        {

#line 1612
            _S424 = metallic_1 < 0.99900001287460327f;

#line 1612
        }
        else
        {

#line 1612
            _S424 = false;

#line 1612
        }

#line 1612
        bool useRwSss_0;

#line 1612
        if(_S424)
        {

#line 1612
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1612
        }
        else
        {

#line 1612
            useRwSss_0 = false;

#line 1612
        }

#line 1612
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1613
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1613
        }
        else
        {

#line 1613
            sssEff_0 = 0.0f;

#line 1613
        }

        thread float3 T_2;

#line 1615
        thread float3 B_2;
        basis_0(n_12, &T_2, &B_2);
        float _S425 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);

#line 1617
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S425);
        float fSel_1 = fresnelDielectric_0(_S425, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S419;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1629
        bool _S426;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1630
            _S426 = transmission_2 > 0.0f;

#line 1630
        }
        else
        {

#line 1630
            _S426 = false;

#line 1630
        }

#line 1630
        bool _S427;

#line 1630
        if(_S426)
        {

#line 1630
            _S427 = rough_1 > 0.0f;

#line 1630
        }
        else
        {

#line 1630
            _S427 = false;

#line 1630
        }

#line 1630
        if(_S427)
        {

#line 1630
            float _S428 = dielectricAlbedo_0(_S425, rough_1, wB_0, outside_1, kernelContext_49);
            (&surf_3)->tComp_0 = 1.0f / max(_S428, 0.10000000149011612f);

#line 1630
        }

#line 1630
        float _S429;


        if(outside_1)
        {

#line 1633
            _S429 = kernelContext_49->materials_0[mi_2 + 15U];

#line 1633
        }
        else
        {

#line 1633
            _S429 = 0.0f;

#line 1633
        }

#line 1633
        (&surf_3)->coat_0 = _S429;
        uint _S430 = mi_2 + 16U;

#line 1634
        (&surf_3)->coatAlpha_0 = max(kernelContext_49->materials_0[_S430] * kernelContext_49->materials_0[_S430], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S425, 1.5f);
        (&surf_3)->coatP_0 = _S429 * coatF_0;

#line 1636
        float3 _S431;
        if(outside_1)
        {

#line 1637
            _S431 = float3(kernelContext_49->materials_0[mi_2 + 18U], kernelContext_49->materials_0[mi_2 + 19U], kernelContext_49->materials_0[mi_2 + 20U]);

#line 1637
        }
        else
        {

#line 1637
            _S431 = float3(0.0f) ;

#line 1637
        }

#line 1637
        (&surf_3)->sheenColor_0 = _S431;
        float _S432 = max(_S431.x, max(_S431.y, _S431.z));
        float _S433 = max(kernelContext_49->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S433 * _S433;

#line 1640
        float _S434;
        if(_S432 > 0.0f)
        {

#line 1641
            float _S435 = sheenAlbedo_0(_S425, _S433, kernelContext_49);

#line 1641
            _S434 = _S432 * _S435;

#line 1641
        }
        else
        {

#line 1641
            _S434 = 0.0f;

#line 1641
        }

#line 1641
        (&surf_3)->sheenP_0 = _S434;

#line 1641
        bool _S436;

#line 1648
        if(sssCompiled_0)
        {

#line 1648
            _S436 = sssEff_0 > 0.0f;

#line 1648
        }
        else
        {

#line 1648
            _S436 = false;

#line 1648
        }

#line 1648
        float metallic_2;

#line 1648
        float transmission_3;

#line 1648
        float diffSurfaceShare_0;

#line 1648
        float neeSurfaceScale_0;

#line 1648
        float fSel_2;

#line 1648
        float pSssBranch_0;

#line 1648
        float3 p_12;

#line 1648
        float3 n_13;

#line 1648
        float3 woL_7;

#line 1648
        float3 ng_1;

#line 1648
        float3 hit_2;

#line 1648
        float3 thr_4;

#line 1648
        float3 albedo_4;

#line 1648
        if(_S436)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S437 = Rng_next_0(&rng_6);

#line 1652
            if(_S437 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1654
                thread float3 ngExit_1;

#line 1654
                thread float3 nExit_1;

#line 1654
                thread float3 rwThr_1;

#line 1654
                bool _S438 = randomWalkSss_0(_S347, hit_1, ng_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_49);
                if(!_S438)
                {

#line 1655
                    alive_0 = false;

#line 1655
                    thr_1 = thr_2;
                    break;
                }


                float3 _S439 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S440 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1668
                (&surf_3)->albedo_1 = _S391;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = float3(0.0f) ;

#line 1675
                metallic_2 = 0.0f;

#line 1675
                transmission_3 = 0.0f;

#line 1675
                p_12 = _S439;

#line 1675
                n_13 = nExit_1;

#line 1675
                woL_7 = _S440;

#line 1675
                diffSurfaceShare_0 = 1.0f;

#line 1675
                neeSurfaceScale_0 = 1.0f;

#line 1675
                fSel_2 = 0.0f;

#line 1675
                pSssBranch_0 = 0.0f;

#line 1675
                ng_1 = ngExit_1;

#line 1675
                hit_2 = pExit_1;

#line 1675
                thr_4 = thr_5;

#line 1675
                albedo_4 = _S391;

#line 1652
            }
            else
            {

#line 1680
                float _S441 = 1.0f - sssEff_0;
                float _S442 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1681
                metallic_2 = metallic_1;

#line 1681
                transmission_3 = transmission_2;

#line 1681
                p_12 = _S379;

#line 1681
                n_13 = n_12;

#line 1681
                woL_7 = woL_6;

#line 1681
                diffSurfaceShare_0 = _S441;

#line 1681
                neeSurfaceScale_0 = _S442;

#line 1681
                fSel_2 = fSel_1;

#line 1681
                pSssBranch_0 = pSssBranch_1;

#line 1681
                ng_1 = ng_0;

#line 1681
                hit_2 = hit_1;

#line 1681
                thr_4 = thr_2;

#line 1681
                albedo_4 = albedo_2;

#line 1652
            }

#line 1648
        }
        else
        {

#line 1648
            metallic_2 = metallic_1;

#line 1648
            transmission_3 = transmission_2;

#line 1648
            p_12 = _S379;

#line 1648
            n_13 = n_12;

#line 1648
            woL_7 = woL_6;

#line 1648
            diffSurfaceShare_0 = 1.0f;

#line 1648
            neeSurfaceScale_0 = 1.0f;

#line 1648
            fSel_2 = fSel_1;

#line 1648
            pSssBranch_0 = 0.0f;

#line 1648
            ng_1 = ng_0;

#line 1648
            hit_2 = hit_1;

#line 1648
            thr_4 = thr_2;

#line 1648
            albedo_4 = albedo_2;

#line 1648
        }

#line 1648
        bool _S443;

#line 1687
        if(nrcCompiled_0)
        {

#line 1687
            _S443 = kernelContext_49->params_0[int(44)] != 0U;

#line 1687
        }
        else
        {

#line 1687
            _S443 = false;

#line 1687
        }

#line 1687
        bool _S444;

#line 1687
        if(_S443)
        {

#line 1687
            _S444 = _S380;

#line 1687
        }
        else
        {

#line 1687
            _S444 = false;

#line 1687
        }

#line 1687
        bool _S445;

#line 1687
        if(_S444)
        {

#line 1687
            _S445 = cls_4 == 0U;

#line 1687
        }
        else
        {

#line 1687
            _S445 = false;

#line 1687
        }

#line 1687
        bool _S446;

#line 1687
        if(_S445)
        {

#line 1687
            _S446 = !st_2->gi_0;

#line 1687
        }
        else
        {

#line 1687
            _S446 = false;

#line 1687
        }

#line 1687
        bool _S447;

#line 1687
        if(_S446)
        {

#line 1687
            bool _S448 = nrcFallback_0(pixel_8, kernelContext_49);

#line 1687
            _S447 = !_S448;

#line 1687
        }
        else
        {

#line 1687
            _S447 = false;

#line 1687
        }

#line 1687
        bool _S449;
        if(_S447)
        {

#line 1688
            _S449 = metallic_2 == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S449 = false;

#line 1688
        }

#line 1688
        bool _S450;

#line 1688
        if(_S449)
        {

#line 1688
            _S450 = transmission_3 == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S450 = false;

#line 1688
        }

#line 1688
        bool _S451;

#line 1688
        if(_S450)
        {

#line 1688
            _S451 = ((&surf_3)->coat_0) == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S451 = false;

#line 1688
        }

#line 1688
        bool _S452;

#line 1688
        if(_S451)
        {

#line 1688
            _S452 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S452 = false;

#line 1688
        }

#line 1688
        bool nrcCut_0;

#line 1688
        if(_S452)
        {

#line 1688
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 1688
        }
        else
        {

#line 1688
            nrcCut_0 = false;

#line 1688
        }

#line 1688
        k_6 = 0U;



        for(;;)
        {

#line 1692
            if(k_6 < _S344)
            {
            }
            else
            {

#line 1692
                break;
            }
            uint o_7 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_49->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_49->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_49->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1699
                if(_S343)
                {

#line 1699
                    _S336 = depth_6 == 0U;

#line 1699
                }
                else
                {

#line 1699
                    _S336 = false;

#line 1699
                }

#line 1699
                _S336 = !_S336;

#line 1699
            }
            else
            {

#line 1699
                _S336 = false;

#line 1699
            }

#line 1699
            if(_S336)
            {

#line 1700
                k_6 = k_6 + 1U;

#line 1692
                continue;
            }

#line 1702
            uint _S453 = kernelContext_49->lights_0[o_7 + 14U];

#line 1702
            uint _S454 = recvMask_0(_S347, kernelContext_49);

#line 1702
            if((_S453 & _S454) == 0U)
            {

#line 1703
                k_6 = k_6 + 1U;

#line 1692
                continue;
            }

#line 1707
            if(kernelContext_49->lights_0[o_7] == 1U)
            {

#line 1707
                _S337 = true;

#line 1707
            }
            else
            {

#line 1707
                _S337 = virt_0;

#line 1707
            }

#line 1707
            if(_S337)
            {

#line 1707
                wi_6 = - normalize(vec_0);

#line 1707
                dist_4 = 1.00000001504746622e+30f;

#line 1707
                li_0 = col_0;

#line 1707
            }
            else
            {

#line 1715
                float3 toL_1 = vec_0 - p_12;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S455 = o_7 + 15U;

#line 1720
                if(kernelContext_49->lights_0[_S455] != 0U)
                {

#line 1720
                    float _S456 = iesFactor_0(kernelContext_49->lights_0[_S455] - 1U, - wi_7, kernelContext_49);

#line 1720
                    wi_6 = li_1 * float3(_S456) ;

#line 1720
                }
                else
                {

#line 1720
                    wi_6 = li_1;

#line 1720
                }

                if(kernelContext_49->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_49->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_49->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_49->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_49->lights_0[o_7 + 12U]))));

#line 1725
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1722
                }
                else
                {

#line 1722
                    li_0 = wi_6;

#line 1722
                }

#line 1722
                wi_6 = wi_7;

#line 1722
                dist_4 = dist_5;

#line 1707
            }

#line 1729
            float c_12 = dot(n_13, wi_6);
            if(c_12 > 0.0f)
            {

#line 1730
                bool _S457 = occluded_0(p_12, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_49);


                if(_S343)
                {

#line 1733
                    track_0 = depth_6 == 0U;

#line 1733
                }
                else
                {

#line 1733
                    track_0 = false;

#line 1733
                }
                bool _S458 = !_S457;

#line 1734
                if(_S458)
                {

#line 1734
                    chooseEnv_0 = true;

#line 1734
                }
                else
                {

#line 1734
                    chooseEnv_0 = track_0;

#line 1734
                }

#line 1734
                if(chooseEnv_0)
                {
                    float3 _S459 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1736
                    thread Surface_0 _S460 = surf_3;

#line 1736
                    Lobes_0 _S461 = evalLobes_0(&_S460, woL_7, _S459, kernelContext_49);

#line 1736
                    thread Lobes_0 l_3 = _S461;
                    float3 _S462 = (&l_3)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1737
                    (&l_3)->diffuse_0 = _S462;
                    float3 cd_1 = thr_4 * _S462 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_4 * (&l_3)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S458)
                    {

#line 1740
                        _S338 = !virt_0;

#line 1740
                    }
                    else
                    {

#line 1740
                        _S338 = false;

#line 1740
                    }

#line 1740
                    if(_S338)
                    {

#line 1740
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_1, cd_1, cs_1, kernelContext_49);

#line 1740
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1744
                            vv_0 = 0.0f;

#line 1744
                        }
                        else
                        {

#line 1744
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1744
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S457)
                        {

#line 1746
                            us_0 = 0.0f;

#line 1746
                        }
                        else
                        {

#line 1746
                            us_0 = vv_0;

#line 1746
                        }

#line 1746
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S463 = kernelContext_49->lights_0[o_7 + 13U];

#line 1747
                        float3 _S464 = float3(c_12) ;

#line 1747
                        float3 _S465 = cd_1 / _S464;

#line 1747
                        float3 _S466 = cs_1 / _S464;

#line 1747
                        if(_S457)
                        {

#line 1747
                            _S334 = 0.0f;

#line 1747
                        }
                        else
                        {

#line 1747
                            _S334 = 1.0f;

#line 1747
                        }

#line 1747
                        if(_S457)
                        {

#line 1747
                            _S335 = 0.0f;

#line 1747
                        }
                        else
                        {

#line 1747
                            _S335 = c_12;

#line 1747
                        }

#line 1747
                        addSlot_0(pixel_8, _S463, _S465, _S466, wi_6, _S334, _S335, kernelContext_49);

#line 1742
                    }

#line 1734
                }

#line 1730
            }

#line 1692
            k_6 = k_6 + 1U;

#line 1692
        }

#line 1756
        uint _S467 = _S347 + 1U;

#line 1756
        uint objMat_4 = packObjMat_0(_S467, kernelContext_49->instances_0[_S389] + 1U);

#line 1756
        float _S468 = pf_0(11U, kernelContext_49);

#line 1756
        float _S469 = pf_0(15U, kernelContext_49);

#line 1756
        float _S470 = pf_0(19U, kernelContext_49);
        float3 camOrg_0 = float3(_S468, _S469, _S470);

#line 1757
        float _S471 = pf_0(10U, kernelContext_49);

#line 1757
        float _S472 = pf_0(14U, kernelContext_49);

#line 1757
        float _S473 = pf_0(18U, kernelContext_49);

        float _S474 = max(dot(p_12 - camOrg_0, - float3(_S471, _S472, _S473)), 0.0f);
        if(restirCompiled_0)
        {

#line 1760
            _S336 = depth_6 == 0U;

#line 1760
        }
        else
        {

#line 1760
            _S336 = false;

#line 1760
        }

#line 1760
        if(_S336)
        {

#line 1760
            _S337 = kernelContext_49->params_0[int(36)] != 0U;

#line 1760
        }
        else
        {

#line 1760
            _S337 = false;

#line 1760
        }

#line 1760
        bool _S475;

#line 1760
        bool suits_0;

#line 1760
        bool ok_0;

#line 1760
        bool reDI_0;

#line 1760
        bool reGI_0;

#line 1760
        if(_S337)
        {

#line 1760
            float _S476 = pf_0(3U, kernelContext_49);

            if(_S476 == 0.0f)
            {

#line 1762
                chooseEnv_0 = transmission_3 == 0.0f;

#line 1762
            }
            else
            {

#line 1762
                chooseEnv_0 = false;

#line 1762
            }

#line 1762
            if(chooseEnv_0)
            {

#line 1762
                _S338 = sssEff_0 <= 0.0099999997764825821f;

#line 1762
            }
            else
            {

#line 1762
                _S338 = false;

#line 1762
            }

#line 1762
            if(_S338)
            {

#line 1762
                _S475 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1762
            }
            else
            {

#line 1762
                _S475 = false;

#line 1762
            }
            if(_S475)
            {

#line 1763
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1763
                    suits_0 = true;

#line 1763
                }
                else
                {

#line 1763
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1763
                }

#line 1763
            }
            else
            {

#line 1763
                suits_0 = false;

#line 1763
            }
            if(suits_0)
            {

#line 1764
                ok_0 = (kernelContext_49->params_0[int(36)] & 1U) != 0U;

#line 1764
            }
            else
            {

#line 1764
                ok_0 = false;

#line 1764
            }

#line 1764
            if(ok_0)
            {

#line 1764
                reDI_0 = emitterCount_0 > 0U;

#line 1764
            }
            else
            {

#line 1764
                reDI_0 = false;

#line 1764
            }

            if(suits_0)
            {

#line 1766
                track_0 = (kernelContext_49->params_0[int(36)] & 2U) != 0U;

#line 1766
            }
            else
            {

#line 1766
                track_0 = false;

#line 1766
            }

#line 1766
            if(track_0)
            {

#line 1766
                reGI_0 = !_S343;

#line 1766
            }
            else
            {

#line 1766
                reGI_0 = false;

#line 1766
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = reGI_0;
            if(suits_0)
            {

#line 1769
                restirGbuffer_0(pixel_8, p_12, n_13, _S474, (&surf_3)->alpha_3, objMat_4, kernelContext_49);


                if(reGI_0)
                {

#line 1772
                    thread Surface_0 _S477 = surf_3;

#line 1772
                    restirGIPrepare_0(pixel_8, objMat_4, p_12, n_13, _S474, &_S477, T_2, B_2, woL_7, &rng_6, kernelContext_49);

#line 1772
                }

#line 1769
            }
            else
            {

#line 1769
                restirClear_0(pixel_8, kernelContext_49);

#line 1769
            }

#line 1760
        }
        else
        {

#line 1760
            reDI_0 = false;

#line 1760
        }

#line 1778
        if(reDI_0)
        {

#line 1778
            uint _S478 = recvMask_0(_S347, kernelContext_49);

#line 1778
            thread Surface_0 _S479 = surf_3;

#line 1778
            RestirPick_0 _S480 = restirDI_0(pixel_8, _S478, objMat_4, p_12, n_13, _S474, &_S479, T_2, B_2, woL_7, &rng_6, kernelContext_49);


            if(_S480.valid_0)
            {


                uint _S481 = _S480.e_1 - 1U;

#line 1785
                uint _S482 = recvMask_0(_S347, kernelContext_49);

#line 1783
                thread float3 wi_8;

#line 1783
                thread float3 g_4;
                thread float dist_6;

#line 1784
                thread float cosi_5;

#line 1784
                thread float plsa_5;

#line 1784
                bool _S483 = restirLight_0(_S481, _S482, _S480.x_6, p_12, n_13, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_49);


                bool _S484 = !_S480.occ_0;

#line 1787
                if(_S484)
                {

#line 1787
                    chooseEnv_0 = true;

#line 1787
                }
                else
                {

#line 1787
                    chooseEnv_0 = _S343;

#line 1787
                }

#line 1787
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1789
                    thread Surface_0 _S485 = surf_3;

#line 1789
                    float _S486 = restirMis_0(&_S485, woL_7, wiL_6, plsa_5);

#line 1789
                    thread Surface_0 _S487 = surf_3;

#line 1789
                    Lobes_0 _S488 = evalLobes_0(&_S487, woL_7, wiL_6, kernelContext_49);

#line 1789
                    float3 _S489 = float3((_S486 * _S480.W_0)) ;


                    float3 cd_2 = thr_4 * _S488.diffuse_0 * g_4 * _S489;
                    float3 cs_2 = thr_4 * _S488.specular_1 * g_4 * _S489;
                    if(_S484)
                    {

#line 1794
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_49);

#line 1794
                    }

                    if(_S343)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S480.occ_0)
                        {

#line 1800
                            dist_4 = 0.0f;

#line 1800
                        }
                        else
                        {

#line 1800
                            dist_4 = vv_1;

#line 1800
                        }

#line 1800
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S490 = cd_2 / float3(cosi_5) ;

#line 1801
                        float3 _S491 = cs_2 / float3(cosi_5) ;

#line 1801
                        float3 _S492 = wi_8;

#line 1801
                        if(_S480.occ_0)
                        {

#line 1801
                            vv_0 = 0.0f;

#line 1801
                        }
                        else
                        {

#line 1801
                            vv_0 = 1.0f;

#line 1801
                        }

#line 1801
                        if(_S480.occ_0)
                        {

#line 1801
                            us_0 = 0.0f;

#line 1801
                        }
                        else
                        {

#line 1801
                            us_0 = cosi_5;

#line 1801
                        }

#line 1801
                        addSlot_0(pixel_8, 3U, _S490, _S491, _S492, vv_0, us_0, kernelContext_49);

#line 1796
                    }

#line 1787
                }

#line 1781
            }

#line 1778
        }

#line 1808
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 1809
            if(hasEnv_0)
            {

#line 1809
                dist_4 = 1.0f;

#line 1809
            }
            else
            {

#line 1809
                dist_4 = 0.0f;

#line 1809
            }

#line 1809
        }
        else
        {

#line 1809
            dist_4 = wDist_0;

#line 1809
        }
        if(hasEnv_0)
        {

#line 1810
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1810
        }
        else
        {

#line 1810
            chooseEnv_0 = false;

#line 1810
        }
        if(emitterCount_0 > 0U)
        {

#line 1811
            _S338 = !chooseEnv_0;

#line 1811
        }
        else
        {

#line 1811
            _S338 = false;

#line 1811
        }

#line 1811
        if(_S338)
        {

#line 1811
            _S475 = !reDI_0;

#line 1811
        }
        else
        {

#line 1811
            _S475 = false;

#line 1811
        }

#line 1811
        if(_S475)
        {
            float ue_1 = Rng_next_0(&rng_6);
            float ua_1 = Rng_next_0(&rng_6);
            float ub_1 = Rng_next_0(&rng_6);

            uint e_3 = sampleAlias_0(kernelContext_49->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_8 = float3(kernelContext_49->emitters_0[e_3], kernelContext_49->emitters_0[e_3 + 1U], kernelContext_49->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_49->emitters_0[e_3 + 3U], kernelContext_49->emitters_0[e_3 + 4U], kernelContext_49->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_49->emitters_0[e_3 + 6U], kernelContext_49->emitters_0[e_3 + 7U], kernelContext_49->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_8 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_12;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_8, c_13 - a_8)), wi_9));
            float cosi_6 = dot(n_13, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1829
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1829
            }
            else
            {

#line 1829
                suits_0 = false;

#line 1829
            }

#line 1829
            if(suits_0)
            {

#line 1829
                uint _S493 = (as_type<uint>((kernelContext_49->emitters_0[e_3 + 14U])));

#line 1829
                uint _S494 = recvMask_0(_S347, kernelContext_49);

#line 1829
                ok_0 = (_S493 & _S494) != 0U;

#line 1829
            }
            else
            {

#line 1829
                ok_0 = false;

#line 1829
            }

#line 1829
            if(ok_0)
            {

#line 1829
                bool _S495 = occluded_0(p_12, wi_9, dist_7 * 0.99900001287460327f, kernelContext_49);


                if(_S343)
                {

#line 1832
                    track_0 = depth_6 == 0U;

#line 1832
                }
                else
                {

#line 1832
                    track_0 = false;

#line 1832
                }
                bool _S496 = !_S495;

#line 1833
                if(_S496)
                {

#line 1833
                    reGI_0 = true;

#line 1833
                }
                else
                {

#line 1833
                    reGI_0 = track_0;

#line 1833
                }

#line 1833
                if(reGI_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_49->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_49->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1836
                    thread Surface_0 _S497 = surf_3;

#line 1836
                    float _S498 = reflectivePdf_0(&_S497, woL_7, wiL_7);

                    if(nrcCut_0)
                    {

#line 1838
                        vv_0 = 1.0f;

#line 1838
                    }
                    else
                    {

#line 1838
                        float _S499 = pl_2 * pl_2;

#line 1838
                        vv_0 = _S499 / (_S499 + _S498 * _S498);

#line 1838
                    }
                    float3 le_2 = float3(kernelContext_49->emitters_0[e_3 + 9U], kernelContext_49->emitters_0[e_3 + 10U], kernelContext_49->emitters_0[e_3 + 11U]);

#line 1839
                    thread Surface_0 _S500 = surf_3;

#line 1839
                    Lobes_0 _S501 = evalLobes_0(&_S500, woL_7, wiL_7, kernelContext_49);
                    thread Lobes_0 l_4 = _S501;
                    float3 _S502 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1841
                    (&l_4)->diffuse_0 = _S502;

#line 1841
                    float3 _S503 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S502 * le_2 / _S503 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_4 * (&l_4)->specular_1 * le_2 / _S503 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S496)
                    {

#line 1844
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_3, cd_3, cs_3, kernelContext_49);

#line 1844
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S495)
                        {

#line 1850
                            us_0 = 0.0f;

#line 1850
                        }
                        else
                        {

#line 1850
                            us_0 = vv_2;

#line 1850
                        }

#line 1850
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 1850
                        float3 _S504 = float3(cosi_6) ;
                        float3 _S505 = cd_3 / _S504;

#line 1851
                        float3 _S506 = cs_3 / _S504;

#line 1851
                        if(_S495)
                        {

#line 1851
                            _S334 = 0.0f;

#line 1851
                        }
                        else
                        {

#line 1851
                            _S334 = 1.0f;

#line 1851
                        }

#line 1851
                        if(_S495)
                        {

#line 1851
                            _S335 = 0.0f;

#line 1851
                        }
                        else
                        {

#line 1851
                            _S335 = cosi_6;

#line 1851
                        }

#line 1851
                        addSlot_0(pixel_8, 3U, _S505, _S506, wi_9, _S334, _S335, kernelContext_49);

#line 1846
                    }

#line 1833
                }

#line 1829
            }

#line 1811
        }

#line 1857
        if(chooseEnv_0)
        {
            float e1_1 = Rng_next_0(&rng_6);
            float e2_1 = Rng_next_0(&rng_6);
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1864
            float3 _S507 = envSample_0(e1_1, e2_1, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_49);

            float cosi_7 = dot(n_13, _S507);
            if(pdfE_0 > 0.0f)
            {

#line 1867
                suits_0 = cosi_7 > 0.0f;

#line 1867
            }
            else
            {

#line 1867
                suits_0 = false;

#line 1867
            }

#line 1867
            if(suits_0)
            {

#line 1867
                bool _S508 = occluded_0(p_12, _S507, 1.00000001504746622e+30f, kernelContext_49);


                if(_S343)
                {

#line 1870
                    track_0 = depth_6 == 0U;

#line 1870
                }
                else
                {

#line 1870
                    track_0 = false;

#line 1870
                }
                bool _S509 = !_S508;

#line 1871
                if(_S509)
                {

#line 1871
                    ok_0 = true;

#line 1871
                }
                else
                {

#line 1871
                    ok_0 = track_0;

#line 1871
                }

#line 1871
                if(ok_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S507, T_2), dot(_S507, B_2), cosi_7);

#line 1874
                    thread Surface_0 _S510 = surf_3;

#line 1874
                    float _S511 = reflectivePdf_0(&_S510, woL_7, wiL_8);

                    if(nrcCut_0)
                    {

#line 1876
                        vv_0 = 1.0f;

#line 1876
                    }
                    else
                    {

#line 1876
                        float _S512 = pl_3 * pl_3;

#line 1876
                        vv_0 = _S512 / (_S512 + _S511 * _S511);

#line 1876
                    }

#line 1876
                    thread Surface_0 _S513 = surf_3;

#line 1876
                    Lobes_0 _S514 = evalLobes_0(&_S513, woL_7, wiL_8, kernelContext_49);
                    thread Lobes_0 l_5 = _S514;
                    float3 _S515 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1878
                    (&l_5)->diffuse_0 = _S515;

#line 1878
                    float3 _S516 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S515 * leE_0 / _S516 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * leE_0 / _S516 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S509)
                    {

#line 1881
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_4, cd_4, cs_4, kernelContext_49);

#line 1881
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S508)
                        {

#line 1887
                            us_0 = 0.0f;

#line 1887
                        }
                        else
                        {

#line 1887
                            us_0 = vv_3;

#line 1887
                        }

#line 1887
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_49->params_0[int(41)] == 0U)
                        {

#line 1888
                            float3 _S517 = float3(cosi_7) ;
                            float3 _S518 = cd_4 / _S517;

#line 1889
                            float3 _S519 = cs_4 / _S517;

#line 1889
                            if(_S508)
                            {

#line 1889
                                _S334 = 0.0f;

#line 1889
                            }
                            else
                            {

#line 1889
                                _S334 = 1.0f;

#line 1889
                            }

#line 1889
                            if(_S508)
                            {

#line 1889
                                _S335 = 0.0f;

#line 1889
                            }
                            else
                            {

#line 1889
                                _S335 = cosi_7;

#line 1889
                            }

#line 1889
                            addSlot_0(pixel_8, 3U, _S518, _S519, _S507, _S334, _S335, kernelContext_49);

#line 1888
                        }

#line 1883
                    }

#line 1871
                }

#line 1867
            }

#line 1857
        }

#line 1895
        if(nrcCut_0)
        {

            float3 _S520 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 1898
            float3 _S521 = nrcQuery_0(p_12, n_13, kernelContext_49);

#line 1898
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S520 * _S521, kernelContext_49);

#line 1898
            alive_0 = false;

#line 1898
            thr_1 = thr_4;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_6);
        float u1_3 = Rng_next_0(&rng_6);
        float u2_3 = Rng_next_0(&rng_6);
        float u3_1 = Rng_next_0(&rng_6);

#line 1914
        if(sssCompiled_0)
        {

#line 1914
            suits_0 = pSssBranch_0 > 0.0f;

#line 1914
        }
        else
        {

#line 1914
            suits_0 = false;

#line 1914
        }

#line 1914
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S522 = pBase_0 * (1.0f - metallic_2);

#line 1922
            float pTrans_0 = _S522 * transmission_3;
            float pSpec_0 = _S522 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_6 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_0 = dot(woL_7, h_6);
                float3 wiL_9 = float3((2.0f * woh_0))  * h_6 - woL_7;
                float _S523 = wiL_9.z;
                float3 _S524 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S523, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1931
                ok_0 = _S523 > 0.0f;

#line 1931
                lobeCls_0 = 1U;

#line 1931
                track_0 = false;

#line 1931
                wi_6 = wiL_9;

#line 1931
                li_0 = _S524;

#line 1925
            }
            else
            {

#line 1933
                float _S525 = pCoat_0 + pSheen_0;

#line 1933
                if(uLobe_0 < _S525)
                {
                    float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                    float _S526 = wiL_10.z;

#line 1937
                    float3 _S527 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S526, normalize(woL_7 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S526 * (&surf_3)->sheenP_0)) ;

#line 1937
                    ok_0 = true;

#line 1937
                    lobeCls_0 = 1U;

#line 1937
                    track_0 = false;

#line 1937
                    wi_6 = wiL_10;

#line 1937
                    li_0 = _S527;

#line 1933
                }
                else
                {



                    float _S528 = _S525 + pMetal_0;

#line 1939
                    if(uLobe_0 < _S528)
                    {
                        float3 h_7 = sampleVndf_0(woL_7, _S419, u1_3, u2_3);
                        float woh_1 = dot(woL_7, h_7);
                        float3 wiL_11 = float3((2.0f * woh_1))  * h_7 - woL_7;
                        float _S529 = wiL_11.z;

#line 1944
                        bool _S530 = _S529 > 0.0f;
                        float3 _S531 = schlick_0(albedo_4, woh_1);

#line 1945
                        float _S532 = woL_7.z;

#line 1945
                        thread Surface_0 _S533 = surf_3;

#line 1945
                        float3 _S534 = multiscatterFactor_0(&_S533, _S532, kernelContext_49);

#line 1945
                        float3 _S535 = _S531 * _S534 * float3(G1_0(max(_S529, 0.0f), _S419)) ;

#line 1945
                        ok_0 = _S530;

#line 1945
                        lobeCls_0 = 1U;

#line 1945
                        track_0 = false;

#line 1945
                        wi_6 = wiL_11;

#line 1945
                        li_0 = _S535;

#line 1939
                    }
                    else
                    {

#line 1947
                        float _S536 = _S528 + pTrans_0;

#line 1947
                        if(uLobe_0 < _S536)
                        {
                            float3 h_8 = sampleVndf_0(woL_7, _S419, u1_3, u2_3);
                            float woh_2 = dot(woL_7, h_8);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_12 = float3((2.0f * woh_2))  * h_8 - woL_7;
                                float _S537 = wiL_12.z;
                                float3 _S538 = float3((G1_0(max(_S537, 0.0f), _S419) * (&surf_3)->tComp_0)) ;

#line 1955
                                ok_0 = _S537 > 0.0f;

#line 1955
                                lobeCls_0 = 1U;

#line 1955
                                track_0 = false;

#line 1955
                                wi_6 = wiL_12;

#line 1955
                                li_0 = _S538;

#line 1951
                            }
                            else
                            {

#line 1959
                                float r_8 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 1960
                                float3 _S539 = float3(r_8) ;
                                float3 wiL_13 = - woL_7 * _S539 + float3((r_8 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_8;
                                float _S540 = wiL_13.z;

#line 1962
                                if(_S540 < 0.0f)
                                {

#line 1962
                                    ok_0 = k_7 > 0.0f;

#line 1962
                                }
                                else
                                {

#line 1962
                                    ok_0 = false;

#line 1962
                                }


                                float3 _S541 = albedo_4 * float3(G1_0(max(- _S540, 0.0f), _S419))  * _S539 * _S539 * float3((&surf_3)->tComp_0) ;

#line 1965
                                lobeCls_0 = 2U;

#line 1965
                                track_0 = true;

#line 1965
                                wi_6 = wiL_13;

#line 1965
                                li_0 = _S541;

#line 1951
                            }

#line 1947
                        }
                        else
                        {

#line 1968
                            if(uLobe_0 < (_S536 + pSpec_0))
                            {
                                float3 h_9 = sampleVndf_0(woL_7, _S419, u1_3, u2_3);
                                float woh_3 = dot(woL_7, h_9);
                                float3 wiL_14 = float3((2.0f * woh_3))  * h_9 - woL_7;
                                float _S542 = wiL_14.z;
                                float3 _S543 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S542, 0.0f), _S419))) ;

#line 1974
                                ok_0 = _S542 > 0.0f;

#line 1974
                                lobeCls_0 = 1U;

#line 1974
                                wi_6 = wiL_14;

#line 1974
                                li_0 = _S543;

#line 1968
                            }
                            else
                            {

#line 1978
                                float3 _S544 = cosineLocal_0(u1_3, u2_3);

#line 1978
                                ok_0 = true;

#line 1978
                                lobeCls_0 = 0U;

#line 1978
                                wi_6 = _S544;

#line 1978
                                li_0 = albedo_4;

#line 1968
                            }

#line 1968
                            track_0 = false;

#line 1947
                        }

#line 1939
                    }

#line 1933
                }

#line 1925
            }

#line 1914
        }
        else
        {

#line 1985
            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 1985
                float _S545 = Rng_next_0(&rng_6);

#line 1985
                vv_0 = _S545;

#line 1985
            }
            else
            {

#line 1985
                vv_0 = 1.0f;

#line 1985
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 1986
                float _S546 = Rng_next_0(&rng_6);

#line 1986
                us_0 = _S546;

#line 1986
            }
            else
            {

#line 1986
                us_0 = 1.0f;

#line 1986
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_10 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_4 = dot(woL_7, h_10);
                float3 wiL_15 = float3((2.0f * woh_4))  * h_10 - woL_7;
                float _S547 = wiL_15.z;
                float3 _S548 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S547, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1993
                ok_0 = _S547 > 0.0f;

#line 1993
                lobeCls_0 = 1U;

#line 1993
                track_0 = false;

#line 1993
                wi_6 = wiL_15;

#line 1993
                li_0 = _S548;

#line 1987
            }
            else
            {

#line 1995
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_16 = cosineLocal_0(u1_3, u2_3);

                    float _S549 = wiL_16.z;

#line 2000
                    float3 _S550 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S549, normalize(woL_7 + wiL_16).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S549 * (&surf_3)->sheenP_0)) ;

#line 2000
                    ok_0 = true;

#line 2000
                    lobeCls_0 = 1U;

#line 2000
                    track_0 = false;

#line 2000
                    wi_6 = wiL_16;

#line 2000
                    li_0 = _S550;

#line 1995
                }
                else
                {

#line 2002
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_11 = sampleVndf_0(woL_7, _S419, u1_3, u2_3);
                        float woh_5 = dot(woL_7, h_11);
                        float3 wiL_17 = float3((2.0f * woh_5))  * h_11 - woL_7;
                        float _S551 = wiL_17.z;

#line 2007
                        bool _S552 = _S551 > 0.0f;
                        float3 _S553 = schlick_0(albedo_4, woh_5);

#line 2008
                        float _S554 = woL_7.z;

#line 2008
                        thread Surface_0 _S555 = surf_3;

#line 2008
                        float3 _S556 = multiscatterFactor_0(&_S555, _S554, kernelContext_49);

#line 2008
                        float3 _S557 = _S553 * _S556 * float3(G1_0(max(_S551, 0.0f), _S419)) ;

#line 2008
                        ok_0 = _S552;

#line 2008
                        lobeCls_0 = 1U;

#line 2008
                        track_0 = false;

#line 2008
                        wi_6 = wiL_17;

#line 2008
                        li_0 = _S557;

#line 2002
                    }
                    else
                    {

#line 2010
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_12 = sampleVndf_0(woL_7, _S419, u1_3, u2_3);
                            float woh_6 = dot(woL_7, h_12);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_18 = float3((2.0f * woh_6))  * h_12 - woL_7;
                                float _S558 = wiL_18.z;
                                float3 _S559 = float3((G1_0(max(_S558, 0.0f), _S419) * (&surf_3)->tComp_0)) ;

#line 2018
                                ok_0 = _S558 > 0.0f;

#line 2018
                                lobeCls_0 = 1U;

#line 2018
                                track_0 = false;

#line 2018
                                wi_6 = wiL_18;

#line 2018
                                li_0 = _S559;

#line 2014
                            }
                            else
                            {

#line 2022
                                float r_9 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2023
                                float3 _S560 = float3(r_9) ;
                                float3 wiL_19 = - woL_7 * _S560 + float3((r_9 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_12;
                                float _S561 = wiL_19.z;

#line 2025
                                if(_S561 < 0.0f)
                                {

#line 2025
                                    ok_0 = k_8 > 0.0f;

#line 2025
                                }
                                else
                                {

#line 2025
                                    ok_0 = false;

#line 2025
                                }



                                float3 _S562 = albedo_4 * float3(G1_0(max(- _S561, 0.0f), _S419))  * _S560 * _S560 * float3((&surf_3)->tComp_0) ;

#line 2029
                                lobeCls_0 = 2U;

#line 2029
                                track_0 = true;

#line 2029
                                wi_6 = wiL_19;

#line 2029
                                li_0 = _S562;

#line 2014
                            }

#line 2010
                        }
                        else
                        {

#line 2032
                            if(u3_1 < fSel_2)
                            {
                                float3 h_13 = sampleVndf_0(woL_7, _S419, u1_3, u2_3);
                                float woh_7 = dot(woL_7, h_13);
                                float3 wiL_20 = float3((2.0f * woh_7))  * h_13 - woL_7;
                                float _S563 = wiL_20.z;
                                float3 _S564 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S563, 0.0f), _S419))) ;

#line 2038
                                ok_0 = _S563 > 0.0f;

#line 2038
                                lobeCls_0 = 1U;

#line 2038
                                wi_6 = wiL_20;

#line 2038
                                li_0 = _S564;

#line 2032
                            }
                            else
                            {

#line 2042
                                float3 _S565 = cosineLocal_0(u1_3, u2_3);

#line 2042
                                ok_0 = true;

#line 2042
                                lobeCls_0 = 0U;

#line 2042
                                wi_6 = _S565;

#line 2042
                                li_0 = albedo_4;

#line 2032
                            }

#line 2032
                            track_0 = false;

#line 2010
                        }

#line 2002
                    }

#line 1995
                }

#line 1987
            }

#line 1914
        }

#line 2047
        if(!ok_0)
        {

#line 2047
            alive_0 = false;

#line 2047
            thr_1 = thr_4;
            break;
        }

#line 2048
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 2049
            cls_5 = lobeCls_0;

#line 2049
        }
        else
        {

#line 2049
            cls_5 = cls_4;

#line 2049
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2052
            vv_0 = 0.0f;

#line 2052
        }
        else
        {

#line 2052
            thread Surface_0 _S566 = surf_3;

#line 2052
            float _S567 = reflectivePdf_0(&_S566, woL_7, wi_6);

#line 2052
            vv_0 = _S567;

#line 2052
        }

#line 2052
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S467;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_13);

        float side_0 = dot(dir_2, ng_1);
        if(track_0)
        {

#line 2058
            reGI_0 = side_0 >= 0.0f;

#line 2058
        }
        else
        {

#line 2058
            reGI_0 = side_0 <= 0.0f;

#line 2058
        }

#line 2058
        if(reGI_0)
        {

#line 2058
            dir_1 = dir_2;

#line 2058
            cls_4 = cls_5;

#line 2058
            alive_0 = false;

#line 2058
            thr_1 = thr_4;
            break;
        }

#line 2060
        if(side_0 > 0.0f)
        {

#line 2060
            us_0 = 9.9999997473787516e-05f;

#line 2060
        }
        else
        {

#line 2060
            us_0 = -9.9999997473787516e-05f;

#line 2060
        }

#line 2060
        float3 _S568 = hit_2 + ng_1 * float3(us_0) ;
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_49->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S569 = Rng_next_0(&rng_6);

#line 2066
            if(_S569 > pr_1)
            {

#line 2066
                org_1 = _S568;

#line 2066
                dir_1 = dir_2;

#line 2066
                cls_4 = cls_5;

#line 2066
                alive_0 = false;

#line 2066
                thr_1 = thr_6;
                break;
            }

#line 2067
            thr_1 = thr_6 / float3(pr_1) ;

#line 2063
        }
        else
        {

#line 2063
            thr_1 = thr_6;

#line 2063
        }

#line 1361
        uint _S570 = once_0 + 1U;

#line 1361
        cls_4 = cls_5;

#line 1361
        dir_1 = dir_2;

#line 1361
        org_1 = _S568;

#line 1361
        chan_2 = chan_1;

#line 1361
        once_0 = _S570;

#line 1361
    }

#line 2071
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 2077
        _S333 = st_2->gi_0;

#line 2077
    }
    else
    {

#line 2077
        _S333 = false;

#line 2077
    }

#line 2077
    if(_S333)
    {

        uint so_2 = restirScratch_0(pixel_8);

#line 2080
        k_6 = 0U;
        for(;;)
        {

#line 2081
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2081
                break;
            }
            *(kernelContext_49->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_49->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2081
            k_6 = k_6 + 1U;

#line 2081
        }

#line 2086
        *(kernelContext_49->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2077
    }

#line 2088
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_13, float v_4, KernelContext_0 thread* kernelContext_50)
{

#line 27
    uint _S571 = pathCount_0(kernelContext_50);

#line 27
    *(kernelContext_50->state_0+(f_3 * _S571 + p_13)) = (as_type<uint>((v_4)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_14, float3 v_5, KernelContext_0 thread* kernelContext_51)
{

#line 29
    putF_0(f_4, p_14, v_5.x, kernelContext_51);

#line 29
    putF_0(f_4 + 1U, p_14, v_5.y, kernelContext_51);

#line 29
    putF_0(f_4 + 2U, p_14, v_5.z, kernelContext_51);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_14, uint p_15, KernelContext_0 thread* kernelContext_52)
{

#line 35
    uint _S572 = pathCount_0(kernelContext_52);

#line 35
    put3_0(0U, p_15, s_14->org_0, kernelContext_52);

#line 35
    put3_0(3U, p_15, s_14->dir_0, kernelContext_52);

#line 35
    put3_0(6U, p_15, s_14->thr_0, kernelContext_52);

#line 41
    *(kernelContext_52->state_0+(9U * _S572 + p_15)) = s_14->rng_0;
    uint device* _S573 = kernelContext_52->state_0+(10U * _S572 + p_15);

#line 42
    uint _S574 = (s_14->cls_0) | (uint(s_14->chan_0 + int(1)) << 2U);

#line 42
    uint _S575;

#line 42
    if(s_14->misPrev_0)
    {

#line 42
        _S575 = 16U;

#line 42
    }
    else
    {

#line 42
        _S575 = 0U;

#line 42
    }

#line 42
    uint _S576 = _S574 | _S575;

#line 42
    if(s_14->restir_1)
    {

#line 42
        _S575 = 32U;

#line 42
    }
    else
    {

#line 42
        _S575 = 0U;

#line 42
    }

#line 42
    uint _S577 = _S576 | _S575;

#line 42
    if(s_14->gi_0)
    {

#line 42
        _S575 = 64U;

#line 42
    }
    else
    {

#line 42
        _S575 = 0U;

#line 42
    }

#line 42
    *_S573 = (_S577 | _S575) | ((s_14->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_15, s_14->pathLen_0, kernelContext_52);

#line 42
    putF_0(12U, p_15, s_14->qPrev_0, kernelContext_52);

#line 42
    put3_0(13U, p_15, (&s_14->parts_0)->total_0, kernelContext_52);



    if(kernelContext_52->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_15, (&s_14->parts_0)->directDiffuse_0, kernelContext_52);

#line 46
        put3_0(19U, p_15, (&s_14->parts_0)->indirectDiffuse_0, kernelContext_52);

#line 46
        put3_0(22U, p_15, (&s_14->parts_0)->specular_0, kernelContext_52);

#line 46
        put3_0(25U, p_15, (&s_14->parts_0)->transmission_0, kernelContext_52);

#line 46
        put3_0(28U, p_15, (&s_14->parts_0)->emission_0, kernelContext_52);

#line 46
        putF_0(31U, p_15, s_14->visLit_0, kernelContext_52);

#line 46
        putF_0(32U, p_15, s_14->visTotal_0, kernelContext_52);

#line 46
    }

#line 56
    return;
}


#line 2112 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_53)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_53->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_53->restir_0+so_3);
    float m_1 = *(kernelContext_53->restir_0+(so_3 + 1U)) + 1.0f;
    float _S578 = *(kernelContext_53->restir_0+(so_3 + 2U));
    float3 _S579 = float3(*(kernelContext_53->restir_0+(so_3 + 3U)), *(kernelContext_53->restir_0+(so_3 + 4U)), *(kernelContext_53->restir_0+(so_3 + 5U)));
    float3 _S580 = float3(*(kernelContext_53->restir_0+(so_3 + 6U)), *(kernelContext_53->restir_0+(so_3 + 7U)), *(kernelContext_53->restir_0+(so_3 + 8U)));
    float3 _S581 = float3(*(kernelContext_53->restir_0+(so_3 + 9U)), *(kernelContext_53->restir_0+(so_3 + 10U)), *(kernelContext_53->restir_0+(so_3 + 11U)));
    float3 _S582 = float3(*(kernelContext_53->restir_0+(so_3 + 12U)), *(kernelContext_53->restir_0+(so_3 + 13U)), *(kernelContext_53->restir_0+(so_3 + 14U)));
    float _S583 = *(kernelContext_53->restir_0+(so_3 + 15U));

#line 2123
    float _S584 = *(kernelContext_53->restir_0+(so_3 + 16U));

#line 2123
    float _S585 = *(kernelContext_53->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_53->restir_0+(so_3 + 18U)), *(kernelContext_53->restir_0+(so_3 + 19U)), *(kernelContext_53->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_53->restir_0+(so_3 + 21U));

#line 2125
    bool own_0;
    if((as_type<uint>((*(kernelContext_53->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2126
        own_0 = qPrev_1 > 0.0f;

#line 2126
    }
    else
    {

#line 2126
        own_0 = false;

#line 2126
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2127
    float pSel_2;

#line 2127
    float wsum_6;

#line 2127
    float W_1;

#line 2127
    float3 lSel_2;

#line 2127
    float3 cSel_2;

#line 2127
    float3 xSel_2;

#line 2127
    float3 nSel_2;

#line 2127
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
            float _S586 = Rng_next_0(&r_10);

#line 2139
            if((_S586 * wsum_7) < wOwn_0)
            {


                float3 _S587 = float3(*(kernelContext_53->restir_0+(co_3 + 16U)), *(kernelContext_53->restir_0+(co_3 + 17U)), *(kernelContext_53->restir_0+(co_3 + 18U)));
                float3 _S588 = float3(*(kernelContext_53->restir_0+(co_3 + 19U)), *(kernelContext_53->restir_0+(co_3 + 20U)), *(kernelContext_53->restir_0+(co_3 + 21U)));
                if(_S583 > 9.9999997473787516e-05f)
                {

#line 2145
                    pSel_2 = giTotal_0.x / _S583;

#line 2145
                }
                else
                {

#line 2145
                    pSel_2 = 0.0f;

#line 2145
                }

#line 2145
                if(_S584 > 9.9999997473787516e-05f)
                {

#line 2145
                    wsum_6 = giTotal_0.y / _S584;

#line 2145
                }
                else
                {

#line 2145
                    wsum_6 = 0.0f;

#line 2145
                }

#line 2145
                if(_S585 > 9.9999997473787516e-05f)
                {

#line 2145
                    W_1 = giTotal_0.z / _S585;

#line 2145
                }
                else
                {

#line 2145
                    W_1 = 0.0f;

#line 2145
                }

#line 2145
                float3 _S589 = float3(pSel_2, wsum_6, W_1);

#line 2145
                pSel_2 = pOwn_0;

#line 2145
                lSel_2 = _S589;

#line 2145
                cSel_2 = cOwn_0;

#line 2145
                xSel_2 = _S587;

#line 2145
                nSel_2 = _S588;

#line 2139
            }
            else
            {

#line 2139
                pSel_2 = _S578;

#line 2139
                lSel_2 = _S582;

#line 2139
                cSel_2 = _S579;

#line 2139
                xSel_2 = _S580;

#line 2139
                nSel_2 = _S581;

#line 2139
            }

#line 2139
            wsum_6 = wsum_7;

#line 2133
        }
        else
        {

#line 2133
            pSel_2 = _S578;

#line 2133
            lSel_2 = _S582;

#line 2133
            cSel_2 = _S579;

#line 2133
            xSel_2 = _S580;

#line 2133
            nSel_2 = _S581;

#line 2133
            wsum_6 = wsum_5;

#line 2133
        }

#line 2133
        result_0 = d0_0;

#line 2129
    }
    else
    {

#line 2150
        float3 result_1 = d0_0 + giTotal_0;

#line 2150
        pSel_2 = _S578;

#line 2150
        lSel_2 = _S582;

#line 2150
        cSel_2 = _S579;

#line 2150
        xSel_2 = _S580;

#line 2150
        nSel_2 = _S581;

#line 2150
        wsum_6 = wsum_5;

#line 2150
        result_0 = result_1;

#line 2129
    }

#line 2155
    if(pSel_2 > 0.0f)
    {

#line 2155
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2155
    }
    else
    {

#line 2155
        W_1 = 0.0f;

#line 2155
    }
    if(!isfinite(W_1))
    {

#line 2156
        own_0 = true;

#line 2156
    }
    else
    {

#line 2156
        own_0 = W_1 < 0.0f;

#line 2156
    }

#line 2156
    if(own_0)
    {

#line 2156
        own_0 = true;

#line 2156
    }
    else
    {

#line 2156
        own_0 = any(isnan(lSel_2));

#line 2156
    }

#line 2156
    if(own_0)
    {

#line 2156
        own_0 = true;

#line 2156
    }
    else
    {

#line 2156
        own_0 = any(isinf(lSel_2));

#line 2156
    }

#line 2156
    if(own_0)
    {


        float3 _S590 = float3(0.0f) ;

#line 2160
        W_1 = 0.0f;

#line 2160
        lSel_2 = _S590;

#line 2160
        pSel_2 = 0.0f;

#line 2156
    }

#line 2162
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2162
    uint k_9 = 0U;
    for(;;)
    {

#line 2163
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2163
            break;
        }
        *(kernelContext_53->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_53->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_53->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2163
        k_9 = k_9 + 1U;

#line 2163
    }

#line 2169
    *(kernelContext_53->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_53->restir_0+(co_3 + 26U)) = m_1;
    float device* _S591 = kernelContext_53->restir_0+(co_3 + 27U);

#line 2171
    if(pSel_2 > 0.0f)
    {

#line 2171
        k_9 = 1U;

#line 2171
    }
    else
    {

#line 2171
        k_9 = 0U;

#line 2171
    }

#line 2171
    *_S591 = (as_type<float>((k_9)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_54)
{

#line 2176
    Parts_0 _S592 = st_3->parts_0;

#line 2176
    float _S593 = st_3->visLit_0;

#line 2176
    float _S594 = st_3->visTotal_0;

#line 2176
    float3 _S595 = (&st_3->parts_0)->total_0;

#line 2176
    float3 radiance_0;

#line 2182
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2187
            *(kernelContext_54->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2186
        }

#line 2186
        float3 _S596 = giFinish_0(_S595, pixel_10, kernelContext_54);

#line 2186
        radiance_0 = _S596;

#line 2182
    }
    else
    {

#line 2182
        radiance_0 = _S595;

#line 2182
    }

#line 2182
    bool _S597;

#line 2190
    if(any(isnan(radiance_0)))
    {

#line 2190
        _S597 = true;

#line 2190
    }
    else
    {

#line 2190
        _S597 = any(isinf(radiance_0));

#line 2190
    }

#line 2190
    Parts_0 parts_1;

#line 2190
    float visLit_1;

#line 2190
    float visTotal_1;

#line 2190
    if(_S597)
    {
        float3 _S598 = float3(0.0f) ;

#line 2192
        radiance_0 = _S598;

#line 2192
        (&parts_1)->total_0 = _S598;

#line 2192
        (&parts_1)->directDiffuse_0 = _S598;

#line 2192
        (&parts_1)->indirectDiffuse_0 = _S598;

#line 2192
        (&parts_1)->specular_0 = _S598;

#line 2192
        (&parts_1)->transmission_0 = _S598;

#line 2192
        (&parts_1)->emission_0 = _S598;

#line 2192
        visLit_1 = 0.0f;

#line 2192
        visTotal_1 = 0.0f;

#line 2190
    }
    else
    {

#line 2190
        parts_1 = _S592;

#line 2190
        visLit_1 = _S593;

#line 2190
        visTotal_1 = _S594;

#line 2190
    }

#line 2198
    uint o_8 = 3U * pixel_10;
    float device* _S599 = kernelContext_54->accum_0+o_8;

#line 2199
    *_S599 = *_S599 + radiance_0.x;
    uint _S600 = o_8 + 1U;

#line 2200
    float device* _S601 = kernelContext_54->accum_0+_S600;

#line 2200
    *_S601 = *_S601 + radiance_0.y;
    uint _S602 = o_8 + 2U;

#line 2201
    float device* _S603 = kernelContext_54->accum_0+_S602;

#line 2201
    *_S603 = *_S603 + radiance_0.z;
    if(kernelContext_54->params_0[int(32)] != 0U)
    {
        float l_6 = lum_0(radiance_0);
        float device* _S604 = kernelContext_54->pixelStats_0+o_8;

#line 2205
        *_S604 = *_S604 + 1.0f;
        float device* _S605 = kernelContext_54->pixelStats_0+_S600;

#line 2206
        *_S605 = *_S605 + l_6;
        float device* _S606 = kernelContext_54->pixelStats_0+_S602;

#line 2207
        *_S606 = *_S606 + l_6 * l_6;

#line 2202
    }

#line 2210
    if(kernelContext_54->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S607 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 2213
        uint k_10 = 0U;
        for(;;)
        {

#line 2214
            if(k_10 < 5U)
            {
            }
            else
            {

#line 2214
                break;
            }
            uint _S608 = lo_1 + 3U * k_10;

#line 2216
            float device* _S609 = kernelContext_54->lighting_0+_S608;

#line 2216
            *_S609 = *_S609 + _S607[k_10].x;
            float device* _S610 = kernelContext_54->lighting_0+(_S608 + 1U);

#line 2217
            *_S610 = *_S610 + _S607[k_10].y;
            float device* _S611 = kernelContext_54->lighting_0+(_S608 + 2U);

#line 2218
            *_S611 = *_S611 + _S607[k_10].z;

#line 2214
            k_10 = k_10 + 1U;

#line 2214
        }

#line 2220
        float device* _S612 = kernelContext_54->lighting_0+(lo_1 + 15U);

#line 2220
        *_S612 = *_S612 + visLit_1;
        float device* _S613 = kernelContext_54->lighting_0+(lo_1 + 16U);

#line 2221
        *_S613 = *_S613 + visTotal_1;

#line 2210
    }

#line 2223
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

    uint d_6 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_6)))
    {

#line 12
        return;
    }

#line 12
    uint _S614 = queuedPath_0(i_8, d_6, &kernelContext_55);

#line 12
    PathState_0 _S615 = loadPath_0(_S614, d_6, &kernelContext_55);

    thread PathState_0 st_4 = _S615;
    thread Hit_0 h_14;
    uint _S616 = 4U * _S614;

#line 16
    (&h_14)->hit_0 = (*((&kernelContext_55)->hits_0+_S616)) != 0U;
    (&h_14)->inst_4 = *((&kernelContext_55)->hits_0+(_S616 + 1U));
    (&h_14)->prim_2 = *((&kernelContext_55)->hits_0+(_S616 + 2U));
    (&h_14)->t_3 = (as_type<float>((*((&kernelContext_55)->hits_0+(_S616 + 3U)))));

#line 19
    thread Hit_0 _S617 = h_14;

#line 19
    bool _S618 = shadePath_0(&st_4, &_S617, d_6, _S614, &kernelContext_55);

#line 19
    bool _S619;
    if(_S618)
    {

#line 20
        _S619 = (d_6 + 1U) < ((&kernelContext_55)->params_0)[int(7)];

#line 20
    }
    else
    {

#line 20
        _S619 = false;

#line 20
    }

#line 20
    if(_S619)
    {

#line 20
        thread PathState_0 _S620 = st_4;

#line 20
        storePath_0(&_S620, _S614, &kernelContext_55);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_55)->counts_0+(d_6 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_55)->queueOut_0+slot_3) = _S614;

#line 20
    }
    else
    {

#line 20
        thread PathState_0 _S621 = st_4;

#line 20
        finishPath_0(&_S621, _S614, &kernelContext_55);

#line 20
    }

#line 29
    return;
}

