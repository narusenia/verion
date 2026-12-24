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


#line 106 "shaders/include/pt_core.slang"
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


#line 104
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 116
    uint _S3 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S3].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S3].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 124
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
    uint _S4 = pcg_0(this_0->state_1);

#line 95
    this_0->state_1 = _S4;
    return float(_S4 >> 8U) * 5.9604644775390625e-08f;
}


#line 601
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 734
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


#line 765
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 773
    float _S5 = pf_0(2U, kernelContext_2);

    float _S6 = float(w_1);

#line 775
    float _S7 = float(h_0);

#line 775
    float aspect_0 = _S6 / _S7;
    float _S8 = 2.0f * (float(px_0) + qPix_0.x) / _S6 - 1.0f;

#line 776
    float _S9 = pf_0(39U, kernelContext_2);

#line 776
    float u_0 = (_S8 + _S9) * aspect_0 * _S5;
    float _S10 = 1.0f - 2.0f * (float(py_0) + qPix_0.y) / _S7;

#line 777
    float _S11 = pf_0(40U, kernelContext_2);

#line 777
    float v_1 = (_S10 + _S11) * _S5;
    float3 _S12 = float3(0.0f) ;

#line 778
    float _S13 = pf_0(3U, kernelContext_2);

#line 778
    float3 lens_0;

#line 778
    float3 dc_0;


    if(_S13 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        float3 _S14 = float3(u_0, v_1, -1.0f);

#line 784
        float _S15 = pf_0(4U, kernelContext_2);
        float lensR_0 = _S13 * sqrt(qLens_0.x);
        float lensA_0 = 6.2831854820251465f * qLens_0.y;
        float3 lens_1 = float3(lensR_0 * cos(lensA_0), lensR_0 * sin(lensA_0), 0.0f);
        float3 _S16 = normalize(_S14 * float3(_S15)  - lens_1);

#line 788
        lens_0 = lens_1;

#line 788
        dc_0 = _S16;

#line 781
    }
    else
    {

#line 792
        float3 _S17 = normalize(float3(u_0, v_1, -1.0f));

#line 792
        lens_0 = _S12;

#line 792
        dc_0 = _S17;

#line 781
    }

#line 794
    thread PathState_0 s_1;

#line 794
    float _S18 = pf_0(98U, kernelContext_2);

    if(_S18 > 0.0f)
    {
        float _S19 = Rng_next_0(&rng_1);

#line 798
        float st_0 = _S19 * _S18;

#line 798
        float _S20 = pf_0(9U, kernelContext_2);

#line 798
        float _S21 = pf_0(13U, kernelContext_2);

#line 798
        float _S22 = pf_0(17U, kernelContext_2);

#line 805
        float3 _S23 = float3(_S20, _S21, _S22);

#line 805
        float _S24 = pf_0(87U, kernelContext_2);

#line 805
        float _S25 = pf_0(91U, kernelContext_2);

#line 805
        float _S26 = pf_0(95U, kernelContext_2);

        float3 _S27 = float3(st_0) ;

#line 804
        float3 cy_0 = mix(_S23, float3(_S24, _S25, _S26), _S27);

#line 804
        float _S28 = pf_0(10U, kernelContext_2);

#line 804
        float _S29 = pf_0(14U, kernelContext_2);

#line 804
        float _S30 = pf_0(18U, kernelContext_2);

#line 810
        float3 _S31 = float3(_S28, _S29, _S30);

#line 810
        float _S32 = pf_0(88U, kernelContext_2);

#line 810
        float _S33 = pf_0(92U, kernelContext_2);

#line 810
        float _S34 = pf_0(96U, kernelContext_2);

#line 809
        float3 cz_0 = mix(_S31, float3(_S32, _S33, _S34), _S27);

#line 809
        float _S35 = pf_0(11U, kernelContext_2);

#line 809
        float _S36 = pf_0(15U, kernelContext_2);

#line 809
        float _S37 = pf_0(19U, kernelContext_2);

#line 815
        float3 _S38 = float3(_S35, _S36, _S37);

#line 815
        float _S39 = pf_0(89U, kernelContext_2);

#line 815
        float _S40 = pf_0(93U, kernelContext_2);

#line 815
        float _S41 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S38, float3(_S39, _S40, _S41), _S27);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 796
    }
    else
    {

#line 796
        uint r_0 = 0U;

#line 827
        for(;;)
        {

#line 827
            if(r_0 < 3U)
            {
            }
            else
            {

#line 827
                break;
            }
            uint _S42 = 4U * r_0;

#line 829
            uint _S43 = 8U + _S42;

#line 829
            uint _S44 = 9U + _S42;

#line 829
            uint _S45 = 10U + _S42;

#line 829
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S43]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S44]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S45]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S42])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S43]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S44]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S45]))) * dc_0.z;

#line 827
            r_0 = r_0 + 1U;

#line 827
        }

#line 832
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 796
    }

#line 834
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

#line 845
    (&(&s_1)->parts_0)->total_0 = _S12;

#line 845
    (&(&s_1)->parts_0)->directDiffuse_0 = _S12;

#line 845
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S12;

#line 845
    (&(&s_1)->parts_0)->specular_0 = _S12;

#line 845
    (&(&s_1)->parts_0)->transmission_0 = _S12;

#line 845
    (&(&s_1)->parts_0)->emission_0 = _S12;

    return s_1;
}


#line 2297
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2297
    PathState_0 _S46 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2297
    return _S46;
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
    uint _S47 = pathCount_0(kernelContext_5);

#line 28
    return (as_type<float>((*(kernelContext_5->state_0+(f_0 * _S47 + p_0)))));
}


#line 30
float3 get3_0(uint f_1, uint p_1, KernelContext_0 thread* kernelContext_6)
{

#line 30
    float _S48 = getF_0(f_1, p_1, kernelContext_6);

#line 30
    float _S49 = getF_0(f_1 + 1U, p_1, kernelContext_6);

#line 30
    float _S50 = getF_0(f_1 + 2U, p_1, kernelContext_6);

#line 30
    return float3(_S48, _S49, _S50);
}


#line 58
PathState_0 loadPath_0(uint p_2, uint depth_1, KernelContext_0 thread* kernelContext_7)
{
    if(depth_1 == 0U)
    {

#line 61
        uint _S51 = p_2 % kernelContext_7->params_0[int(0)];

#line 61
        uint _S52 = p_2 / kernelContext_7->params_0[int(0)];

#line 61
        PathState_0 _S53 = generatePath_0(_S51, _S52, kernelContext_7);

#line 61
        return _S53;
    }

#line 61
    uint _S54 = pathCount_0(kernelContext_7);

    thread PathState_0 s_2;

#line 63
    float3 _S55 = get3_0(0U, p_2, kernelContext_7);
    (&s_2)->org_0 = _S55;

#line 64
    float3 _S56 = get3_0(3U, p_2, kernelContext_7);
    (&s_2)->dir_0 = _S56;

#line 65
    float3 _S57 = get3_0(6U, p_2, kernelContext_7);
    (&s_2)->thr_0 = _S57;
    (&s_2)->rng_0 = *(kernelContext_7->state_0+(9U * _S54 + p_2));
    uint device* _S58 = kernelContext_7->state_0+(10U * _S54 + p_2);
    (&s_2)->cls_0 = (*_S58) & 3U;
    (&s_2)->chan_0 = int(((*_S58) >> 2U) & 3U) - int(1);
    (&s_2)->misPrev_0 = ((*_S58) & 16U) != 0U;
    (&s_2)->restir_1 = ((*_S58) & 32U) != 0U;
    (&s_2)->gi_0 = ((*_S58) & 64U) != 0U;
    (&s_2)->prevInst_0 = (*_S58) >> 8U;

#line 74
    float _S59 = getF_0(11U, p_2, kernelContext_7);
    (&s_2)->pathLen_0 = _S59;

#line 75
    float _S60 = getF_0(12U, p_2, kernelContext_7);
    (&s_2)->qPrev_0 = _S60;
    float3 _S61 = float3(0.0f) ;

#line 77
    (&(&s_2)->parts_0)->total_0 = _S61;

#line 77
    (&(&s_2)->parts_0)->directDiffuse_0 = _S61;

#line 77
    (&(&s_2)->parts_0)->indirectDiffuse_0 = _S61;

#line 77
    (&(&s_2)->parts_0)->specular_0 = _S61;

#line 77
    (&(&s_2)->parts_0)->transmission_0 = _S61;

#line 77
    (&(&s_2)->parts_0)->emission_0 = _S61;

#line 77
    float3 _S62 = get3_0(13U, p_2, kernelContext_7);
    (&(&s_2)->parts_0)->total_0 = _S62;
    (&s_2)->visLit_0 = 0.0f;
    (&s_2)->visTotal_0 = 0.0f;
    if(kernelContext_7->params_0[int(28)] != 0U)
    {

#line 81
        float3 _S63 = get3_0(16U, p_2, kernelContext_7);

        (&(&s_2)->parts_0)->directDiffuse_0 = _S63;

#line 83
        float3 _S64 = get3_0(19U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->indirectDiffuse_0 = _S64;

#line 84
        float3 _S65 = get3_0(22U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->specular_0 = _S65;

#line 85
        float3 _S66 = get3_0(25U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->transmission_0 = _S66;

#line 86
        float3 _S67 = get3_0(28U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->emission_0 = _S67;

#line 87
        float _S68 = getF_0(31U, p_2, kernelContext_7);
        (&s_2)->visLit_0 = _S68;

#line 88
        float _S69 = getF_0(32U, p_2, kernelContext_7);
        (&s_2)->visTotal_0 = _S69;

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

#line 1093
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1093
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1480
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S70 = (as_type<float>((0U)));

#line 1483
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S70;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S70;
    return;
}


#line 126
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 128
    bool _S71;
    if(depth_2 > 0U)
    {

#line 129
        _S71 = limit_0 > 0.0f;

#line 129
    }
    else
    {

#line 129
        _S71 = false;

#line 129
    }

#line 129
    float3 _S72;

#line 129
    if(_S71)
    {
        float _S73 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S73 > limit_0)
        {

#line 132
            _S72 = c_0 * float3((limit_0 / _S73)) ;

#line 132
        }
        else
        {

#line 132
            _S72 = c_0;

#line 132
        }

#line 129
    }
    else
    {

#line 129
        _S72 = c_0;

#line 129
    }

#line 135
    return _S72;
}


#line 640
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 643
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 642
    }
    else
    {

#line 644
        if(cls_1 == 0U)
        {

#line 645
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 644
        }
        else
        {

#line 646
            if(cls_1 == 1U)
            {

#line 647
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 646
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 646
            }

#line 644
        }

#line 642
    }

#line 650
    return;
}


#line 611
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 611
    float3 _S74 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S74;
    if(lightingCompiled_0)
    {

#line 616
        Parts_file_0(this_2, depth_4, cls_2, _S74);

#line 615
    }

    return;
}


#line 348
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_1)), h_1 - 1U);
    return;
}


#line 341
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 281
float lum_0(float3 c_3)
{

#line 281
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 392
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 394
    thread uint j_2;

#line 394
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 394
    float3 _S75 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S76 = lum_0(_S75);

#line 396
    float _S77 = pf_0(26U, kernelContext_13);

#line 396
    return _S76 * _S77;
}


#line 367
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    uint w_3 = kernelContext_14->params_0[int(24)];
    uint h_2 = kernelContext_14->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S78 = h_2 - 1U;

#line 374
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S78));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S79 = int(w_3);

#line 379
    int _S80 = i0_0 % _S79;

#line 379
    int _S81 = (_S80 + _S79) % _S79;

#line 379
    uint x0_0 = uint(_S81);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S78)));
    uint _S82 = min(y0_0 + 1U, _S78);

#line 382
    float3 _S83 = envTexel_0(x0_0, y0_0, kernelContext_14);

#line 382
    float3 _S84 = envTexel_0(x1_0, y0_0, kernelContext_14);

#line 382
    float3 _S85 = envTexel_0(x0_0, _S82, kernelContext_14);

#line 382
    float3 _S86 = envTexel_0(x1_0, _S82, kernelContext_14);

#line 387
    float3 _S87 = float3(tx_0) ;

#line 387
    return mix(mix(_S83, _S84, _S87), mix(_S85, _S86, _S87), float3(ty_0) );
}


#line 358
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_15)
{
    thread uint i_5;

#line 360
    thread uint j_3;

#line 360
    envCoords_0(d_3, &i_5, &j_3, kernelContext_15);

#line 360
    float3 _S88 = envTexel_0(i_5, j_3, kernelContext_15);

    return _S88;
}


#line 154
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 168
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_16)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_16->instances_0[base_0]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_16->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_16->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_16->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 152
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_17)
{

#line 152
    uint _S89 = 3U * v_3;

#line 152
    return float3(kernelContext_17->positions_0[_S89], kernelContext_17->positions_0[_S89 + 1U], kernelContext_17->positions_0[_S89 + 2U]);
}


#line 177
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_3)
{
    return float3(dot(xf_1->r0_0.xyz, p_3) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_3) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_3) + xf_1->r2_0.w);
}


#line 423
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_18)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_18->texInfo_0[ti_0 + 1U], kernelContext_18->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_18->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_18->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 676
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_19)
{
    uint _S90 = instIdx_0 * 16U;

#line 678
    uint mi_0 = kernelContext_19->instances_0[_S90 + 2U] * 32U;
    float op_0 = kernelContext_19->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_19->materials_0[mi_0 + 23U]);

#line 680
    bool _S91;
    if(tex_1 > 0U)
    {

#line 681
        _S91 = op_0 > 0.0f;

#line 681
    }
    else
    {

#line 681
        _S91 = false;

#line 681
    }

#line 681
    float op_1;

#line 681
    if(_S91)
    {
        uint tri_0 = kernelContext_19->instances_0[_S90 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_19->instances_0[_S90];
        float2 uv0_0 = float2(kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[tri_0] + vo_0)], kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[tri_0] + vo_0) + 1U]);
        uint _S92 = tri_0 + 1U;
        uint _S93 = tri_0 + 2U;

#line 687
        float3 _S94 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S92] + vo_0)], kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S92] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S93] + vo_0)], kernelContext_19->uvs_0[2U * (kernelContext_19->indices_0[_S93] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_19);

#line 687
        op_1 = op_0 * _S94.x;

#line 681
    }
    else
    {

#line 681
        op_1 = op_0;

#line 681
    }

#line 690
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


#line 695 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_1, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_20)
{
    bool _S95 = kernelContext_20->params_0[int(81)] == 0U;

#line 697
    uint layer_0 = 0U;

#line 697
    float3 _S96 = o_1;

#line 697
    float _S97 = tmax_0;
    for(;;)
    {

#line 698
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 698
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S96;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S97;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_20->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 707
            bool _S98 = ((&q_0)->next());

#line 707
            if(_S98)
            {
            }
            else
            {

#line 707
                break;
            }

#line 707
        }
        uint _S99 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 708
        if(_S99 != 1U)
        {

#line 709
            return false;
        }

#line 710
        if(_S95)
        {

#line 711
            return true;
        }

#line 712
        uint _S100 = ((&q_0)->get_committed_instance_id());

#line 712
        uint _S101 = ((&q_0)->get_committed_primitive_id());

#line 712
        float2 _S102 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 712
        float _S103 = opacityAt_0(_S100, _S101, _S102, kernelContext_20);
        if(_S103 >= 1.0f)
        {

#line 714
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S96.x))) * 73856093U) ^ ((as_type<uint>((_S96.y))) * 19349663U)) ^ ((as_type<uint>((_S96.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S103)
        {

#line 723
            return true;
        }

#line 724
        float _S104 = ((&q_0)->get_committed_distance());

#line 724
        float adv_0 = _S104 + 9.9999997473787516e-05f;
        float3 _S105 = _S96 + d_4 * float3(adv_0) ;
        float _S106 = _S97 - adv_0;
        if(_S106 <= 0.0f)
        {

#line 728
            return false;
        }

#line 698
        layer_0 = layer_0 + 1U;

#line 698
        _S96 = _S105;

#line 698
        _S97 = _S106;

#line 698
    }

#line 730
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_4, float3 ng_0, float rayT_0)
{

    return p_4 + ng_0 * float3(max(max(max(abs(p_4.x), abs(p_4.y)), max(abs(p_4.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1094 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_3)
{

#line 1094
    return pixel_3 * 80U + 56U;
}


#line 213
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_21)
{

#line 213
    uint _S107 = 3U * v_4;

#line 213
    return float3(kernelContext_21->vnormals_0[_S107], kernelContext_21->vnormals_0[_S107 + 1U], kernelContext_21->vnormals_0[_S107 + 2U]);
}


#line 161
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 185
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S108 = xf_2->r1_0.xyz;

#line 187
    float3 _S109 = xf_2->r2_0.xyz;

#line 187
    float3 c0_1 = cross(_S108, _S109);
    float3 _S110 = xf_2->r0_0.xyz;

#line 188
    float s_3;

#line 188
    if((dot(_S110, c0_1)) < 0.0f)
    {

#line 188
        s_3 = -1.0f;

#line 188
    }
    else
    {

#line 188
        s_3 = 1.0f;

#line 188
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_3)  * c0_1;
    (&nx_0)->c1_0 = float3(s_3)  * cross(_S109, _S110);
    (&nx_0)->c2_0 = float3(s_3)  * cross(_S110, _S108);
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
    float3 _S111 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S111), 0.0f))  * _S111;
}

float3 shadingPointOffset_0(float3 p_5, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S112 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S113 = float3(b1_0) ;

#line 20
    float3 _S114 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S112 * n0_0 + _S113 * n1_0 + _S114 * n2_0, ng_1)) < 0.0f)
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
    return p_5 + _S112 * terminatorLift_0(p_5 - p0_0, float3(s_4)  * n0_0) + _S113 * terminatorLift_0(p_5 - p1_0, float3(s_4)  * n1_0) + _S114 * terminatorLift_0(p_5 - p2_0, float3(s_4)  * n2_0);
}


#line 295 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_22)
{

#line 295
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 294
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_23)
{

#line 294
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 255
void basis_0(float3 n_2, float3 thread* t_0, float3 thread* b_0)
{

#line 255
    float3 a_0;

    if((abs(n_2.x)) > 0.89999997615814209f)
    {

#line 257
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 257
    }
    else
    {

#line 257
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 257
    }
    float3 _S115 = normalize(cross(n_2, a_0));

#line 258
    *b_0 = _S115;
    *t_0 = cross(_S115, n_2);
    return;
}


#line 244
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 248
        return 1.0f;
    }

#line 249
    float cost_0 = sqrt(1.0f - s2_0);
    float _S116 = eta_0 * cost_0;

#line 250
    float rs_0 = (cosi_0 - _S116) / (cosi_0 + _S116);
    float _S117 = eta_0 * cosi_0;

#line 251
    float rp_0 = (_S117 - cost_0) / (_S117 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 292
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_24)
{

#line 292
    return (as_type<float>((kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 16U + i_6])));
}


#line 461
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_25)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S118 = min(uint(x_1), 30U);
    uint _S119 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S118);
    float fy_1 = y_0 - float(_S119);
    uint _S120 = _S119 * 32U + _S118;

#line 469
    float _S121 = albedoAt_0(_S120, kernelContext_25);

#line 469
    float _S122 = albedoAt_0(_S120 + 1U, kernelContext_25);

#line 469
    float a_1 = mix(_S121, _S122, fx_1);
    uint _S123 = (_S119 + 1U) * 32U + _S118;

#line 470
    float _S124 = albedoAt_0(_S123, kernelContext_25);

#line 470
    float _S125 = albedoAt_0(_S123 + 1U, kernelContext_25);
    return mix(a_1, mix(_S124, _S125, fx_1), fy_1);
}


#line 487
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_26)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S126 = min(uint(x_2), 14U);
    uint _S127 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S128 = x_2 - float(_S126);
    float _S129 = y_1 - float(_S127);
    float fz_0 = z_0 - float(z0_0);

#line 497
    uint k_0;
    if(outside_0)
    {

#line 498
        k_0 = 0U;

#line 498
    }
    else
    {

#line 498
        k_0 = 9U;

#line 498
    }

#line 498
    uint _S130 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 499
    k_0 = 0U;
    for(;;)
    {

#line 500
        if(k_0 < 2U)
        {
        }
        else
        {

#line 500
            break;
        }

        uint _S131 = 1280U + (_S130 + ((z0_0 + k_0) * 16U + _S127) * 16U + _S126);

#line 503
        float _S132 = albedoAt_0(_S131, kernelContext_26);

#line 503
        float _S133 = albedoAt_0(_S131 + 1U, kernelContext_26);

#line 503
        float a_2 = mix(_S132, _S133, _S128);
        uint _S134 = _S131 + 16U;

#line 504
        float _S135 = albedoAt_0(_S134, kernelContext_26);

#line 504
        float _S136 = albedoAt_0(_S134 + 1U, kernelContext_26);
        c_4[k_0] = mix(a_2, mix(_S135, _S136, _S128), _S129);

#line 500
        k_0 = k_0 + 1U;

#line 500
    }

#line 507
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_1, KernelContext_0 thread* kernelContext_27)
{
    float x_3 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_1) * 15.0f;
    uint _S137 = min(uint(x_3), 14U);
    uint _S138 = min(uint(y_2), 14U);
    float fx_2 = x_3 - float(_S137);
    float fy_2 = y_2 - float(_S138);
    uint _S139 = 1024U + _S138 * 16U + _S137;

#line 519
    float _S140 = albedoAt_0(_S139, kernelContext_27);

#line 519
    float _S141 = albedoAt_0(_S139 + 1U, kernelContext_27);

#line 519
    float a_3 = mix(_S140, _S141, fx_2);
    uint _S142 = 1024U + (_S138 + 1U) * 16U + _S137;

#line 520
    float _S143 = albedoAt_0(_S142, kernelContext_27);

#line 520
    float _S144 = albedoAt_0(_S142 + 1U, kernelContext_27);
    return mix(a_3, mix(_S143, _S144, fx_2), fy_2);
}


#line 215
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_2 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_2 * cos(phi_0), r_2 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 201
float3 transformPoint_0(uint base_1, float3 p_6, KernelContext_0 thread* kernelContext_28)
{

#line 201
    InstXform_0 _S145 = loadInstXform_0(base_1, kernelContext_28);

#line 201
    thread InstXform_0 _S146 = _S145;

#line 201
    float3 _S147 = xformPoint_0(&_S146, p_6);

    return _S147;
}


#line 870
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_29)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_29->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_29->instances_0[inst_2];
    uint _S148 = inst_2 + 4U;

#line 875
    float3 _S149 = vertexPos_0(kernelContext_29->indices_0[tri_1] + vo_1, kernelContext_29);

#line 875
    float3 _S150 = transformPoint_0(_S148, _S149, kernelContext_29);

#line 875
    float3 _S151 = vertexPos_0(kernelContext_29->indices_0[tri_1 + 1U] + vo_1, kernelContext_29);

#line 875
    float3 _S152 = transformPoint_0(_S148, _S151, kernelContext_29);

#line 875
    float3 _S153 = vertexPos_0(kernelContext_29->indices_0[tri_1 + 2U] + vo_1, kernelContext_29);

#line 875
    float3 _S154 = transformPoint_0(_S148, _S153, kernelContext_29);


    float3 c_5 = cross(_S152 - _S150, _S154 - _S150);
    float l2_0 = dot(c_5, c_5);

#line 879
    float3 _S155;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 880
        _S155 = c_5 * float3(rsqrt(l2_0)) ;

#line 880
    }
    else
    {

#line 880
        _S155 = float3(0.0f, 1.0f, 0.0f);

#line 880
    }

#line 880
    return _S155;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_30)
{

#line 898
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 901
    uint hop_0 = 0U;

#line 901
    float walked_0 = 0.0f;
    for(;;)
    {

#line 902
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 902
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 906
            return false;
        }

#line 907
        thread RayDesc_0 r_3;
        (&r_3)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_3)->Direction_0 = rd_0;
        (&r_3)->TMin_0 = 0.0f;
        (&r_3)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (r_3.Origin_0), (r_3.Direction_0), (r_3.TMin_0), (r_3.TMax_0) }, (kernelContext_30->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 914
            bool _S156 = ((&q_1)->next());

#line 914
            if(_S156)
            {
            }
            else
            {

#line 914
                break;
            }

#line 914
        }
        uint _S157 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 915
        if(_S157 != 1U)
        {

#line 916
            return false;
        }

#line 917
        float dt_0 = ((&q_1)->get_committed_distance());
        uint _S158 = ((&q_1)->get_committed_instance_id());

#line 918
        if(_S158 == targetInst_0)
        {
            uint prim_1 = ((&q_1)->get_committed_primitive_id());

#line 920
            float3 _S159 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_30);

            if((dot(rd_0, _S159)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S159;
                *exitPrim_0 = prim_1;
                float2 _S160 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 927
                *exitBary_0 = _S160;
                return true;
            }

#line 918
        }

#line 931
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 902
        hop_0 = hop_0 + 1U;

#line 902
        walked_0 = walked_1;

#line 902
    }

#line 933
    return false;
}


#line 208
float3 transformNormal_0(uint base_2, float3 n_3, KernelContext_0 thread* kernelContext_31)
{

#line 208
    InstXform_0 _S161 = loadInstXform_0(base_2, kernelContext_31);

#line 208
    thread InstXform_0 _S162 = _S161;

#line 208
    NormalXform_0 _S163 = makeNormalXform_0(&_S162);

#line 208
    thread NormalXform_0 _S164 = _S163;

#line 208
    float3 _S165 = xformNormal_0(&_S164, n_3);

    return _S165;
}


#line 938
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

#line 948
    float3 _S166 = vertexNormal_0(i0_1, kernelContext_32);
    float3 _S167 = float3(b0_0)  * _S166;

#line 949
    float3 _S168 = vertexNormal_0(i1_0, kernelContext_32);

#line 949
    float3 _S169 = _S167 + float3(b1_1)  * _S168;

#line 949
    float3 _S170 = vertexNormal_0(i2_0, kernelContext_32);

#line 949
    float3 nsObj_0 = _S169 + float3(b2_1)  * _S170;

#line 949
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 951
        float3 _S171 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_32);

        float3 ns_1 = normalize(_S171);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 954
            ns_0 = - ns_1;

#line 954
        }
        else
        {

#line 954
            ns_0 = ns_1;

#line 954
        }

#line 951
    }
    else
    {

#line 951
        ns_0 = ngOut_0;

#line 951
    }

#line 957
    uint mi_1 = kernelContext_32->instances_0[inst_3 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_32->materials_0[mi_1 + 13U]);

#line 958
    bool _S172;
    if(texNm_0 > 0U)
    {

#line 959
        _S172 = bumpWeight_0 > 0.0099999997764825821f;

#line 959
    }
    else
    {

#line 959
        _S172 = false;

#line 959
    }

#line 959
    if(_S172)
    {
        uint _S173 = inst_3 + 4U;

#line 961
        float3 _S174 = vertexPos_0(i0_1, kernelContext_32);

#line 961
        float3 _S175 = transformPoint_0(_S173, _S174, kernelContext_32);

#line 961
        float3 _S176 = vertexPos_0(i1_0, kernelContext_32);

#line 961
        float3 _S177 = transformPoint_0(_S173, _S176, kernelContext_32);

#line 961
        float3 _S178 = vertexPos_0(i2_0, kernelContext_32);

#line 961
        float3 _S179 = transformPoint_0(_S173, _S178, kernelContext_32);


        float3 e1_0 = _S177 - _S175;
        float3 e2_0 = _S179 - _S175;
        uint _S180 = 2U * i0_1;

#line 966
        float2 uv0_1 = float2(kernelContext_32->uvs_0[_S180], kernelContext_32->uvs_0[_S180 + 1U]);
        uint _S181 = 2U * i1_0;
        uint _S182 = 2U * i2_0;
        float2 _S183 = float2(kernelContext_32->uvs_0[_S181], kernelContext_32->uvs_0[_S181 + 1U]) - uv0_1;

#line 969
        float2 _S184 = float2(kernelContext_32->uvs_0[_S182], kernelContext_32->uvs_0[_S182 + 1U]) - uv0_1;

#line 969
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S183 + float2(b2_1)  * _S184;


        float _S185 = _S183.x;

#line 972
        float _S186 = _S184.y;

#line 972
        float _S187 = _S184.x;

#line 972
        float _S188 = _S183.y;

#line 972
        float det_0 = _S185 * _S186 - _S187 * _S188;

#line 972
        float3 _S189 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S186)  - e2_0 * float3(_S188) ) / _S189;
        float3 dPdv_0 = (e2_0 * float3(_S185)  - e1_0 * float3(_S187) ) / _S189;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 976
            _S172 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 976
        }
        else
        {

#line 976
            _S172 = false;

#line 976
        }

#line 976
        if(_S172)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 979
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 980
                bt_1 = - bt_0;

#line 980
            }
            else
            {

#line 980
                bt_1 = bt_0;

#line 980
            }

#line 980
            float3 _S190 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_32);

            float3 nt_0 = _S190 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_32->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 983
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 976
        }

#line 959
    }

#line 987
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 987
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 987
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_33)
{

#line 1007
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S191 = float3(1.0f) ;

#line 1010
    *rwThr_0 = _S191;
    float3 a_4 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1011
    float3 _S192 = float3(1.0f) ;

    float3 sssAlpha_0 = _S192 - exp(a_4 * (float3(-5.094059944152832f)  + a_4 * (float3(2.6118800640106201f)  - a_4 * float3(4.3180499076843262f) )));


    float3 _S193 = float3(9.9999997473787516e-05f) ;
    float3 _S194 = _S192 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S191 - sssAlpha_0), _S193)), float3(0.18000000715255737f) , _S191), _S193);


    float _S195 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S196 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S197 = - ngIn_0;

#line 1024
    thread float3 tIn_0;

#line 1024
    thread float3 bIn_0;
    basis_0(_S197, &tIn_0, &bIn_0);
    float _S198 = Rng_next_0(rng_2);

#line 1026
    float _S199 = Rng_next_0(rng_2);

#line 1026
    float3 dLoc_0 = cosineLocal_0(_S198, _S199);

#line 1026
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S197);

#line 1026
    uint step_0 = 0U;

#line 1026
    float3 pos_0 = _S196;


    for(;;)
    {

#line 1029
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1029
            break;
        }
        float3 _S200 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S200.x + _S200.y + _S200.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1034
            return false;
        }

#line 1035
        float3 cpdf_0 = _S200 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S201 = cpdf_0.x;

#line 1037
        uint ch_0;

#line 1037
        if(uc_0 < _S201)
        {

#line 1037
            ch_0 = 0U;

#line 1037
        }
        else
        {

#line 1037
            if(uc_0 < (_S201 + cpdf_0.y))
            {

#line 1037
                ch_0 = 1U;

#line 1037
            }
            else
            {

#line 1037
                ch_0 = 2U;

#line 1037
            }

#line 1037
        }

        float _S202 = Rng_next_0(rng_2);

#line 1039
        float tStep_0 = - log(max(1.0f - _S202, 9.99999997475242708e-07f)) / _S194[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1044
        bool _S203 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_33);
        if(_S203)
        {
            float3 tr_0 = exp(- _S194 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1050
                return false;
            }

#line 1051
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1053
            float3 _S204 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S195, kernelContext_33);
            *nExitShade_0 = _S204;
            return true;
        }

#line 1055
        float3 _S205 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S205;
        float3 tr_1 = exp(- _S194 * _S205);
        float pdfScat_0 = dot(cpdf_0, _S194 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1062
            return false;
        }

#line 1063
        *rwThr_0 = *rwThr_0 * (_S194 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S206 = Rng_next_0(rng_2);

#line 1066
        float cosT_0 = 1.0f - 2.0f * _S206;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S207 = Rng_next_0(rng_2);

#line 1068
        float phi_1 = 6.2831854820251465f * _S207;
        float3 _S208 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S209 = Rng_next_0(rng_2);

#line 1075
            if(_S209 > pr_0)
            {

#line 1076
                return false;
            }

#line 1077
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1072
        }

#line 1029
        uint _S210 = step_0 + 1U;

#line 1029
        rd_1 = _S208;

#line 1029
        step_0 = _S210;

#line 1029
        pos_0 = pos_1;

#line 1029
    }

#line 1080
    return false;
}


#line 60
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 144
bool nrcFallback_0(uint pixel_4, KernelContext_0 thread* kernelContext_34)
{
    uint w_4 = kernelContext_34->params_0[int(0)];
    uint _S211 = pixel_4 / w_4;

#line 147
    uint _S212 = _S211 * 32U / kernelContext_34->params_0[int(1)];

#line 147
    uint _S213 = _S212 * 32U;

#line 147
    uint _S214 = pixel_4 % w_4;

#line 147
    uint _S215 = _S214 * 32U / w_4;

#line 147
    uint tile_0 = _S213 + _S215;
    return ((kernelContext_34->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 299
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_35)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_35->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_6, float3((as_type<float>((kernelContext_35->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 5U]))))), dot(d_6, float3((as_type<float>((kernelContext_35->lights_0[po_0]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 2U])))))));

#line 305
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 306
        ph_1 = ph_0 + 360.0f;

#line 306
    }
    else
    {

#line 306
        ph_1 = ph_0;

#line 306
    }

    uint _S216 = min(uint(th_0), 179U);
    uint _S217 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S216);

    uint t_1 = po_0 + 9U;
    uint _S218 = t_1 + _S217 * 181U + _S216;
    uint _S219 = t_1 + (_S217 + 1U) * 181U + _S216;
    return mix(mix((as_type<float>((kernelContext_35->lights_0[_S218]))), (as_type<float>((kernelContext_35->lights_0[_S218 + 1U]))), ft_0), mix((as_type<float>((kernelContext_35->lights_0[_S219]))), (as_type<float>((kernelContext_35->lights_0[_S219 + 1U]))), ft_0), ph_1 - float(_S217));
}


#line 229
float D_0(float hz_0, float alpha_1)
{
    float a2_0 = alpha_1 * alpha_1;
    float d_7 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_7 * d_7);
}


#line 222
float G1_0(float cosT_1, float alpha_2)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_2 * alpha_2 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 236
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 433
struct Surface_0
{
    float3 albedo_1;
    float metallic_0;
    float alpha_3;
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


#line 478
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_36)
{
    if(kernelContext_36->params_0[int(29)] == 0U)
    {

#line 481
        return float3(1.0f) ;
    }

#line 481
    float3 _S220 = s_5->albedo_1;

#line 481
    float _S221 = ggxAlbedo_0(cosO_3, s_5->alpha_3, kernelContext_36);
    return float3(1.0f)  + _S220 * float3((1.0f / max(_S221, 0.05000000074505806f) - 1.0f)) ;
}


#line 526
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 453
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 536
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_37)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S222 = max(dot(woL_0, hh_0), 0.0f);

    float _S223 = hh_0.z;

#line 541
    float _S224 = woL_0.z;

#line 541
    float _S225 = wiL_0.z;

#line 541
    float _S226 = 4.0f * _S224;

#line 541
    float core_0 = D_0(_S223, s_6->alpha_3) * G1_0(_S224, s_6->alpha_3) * G1_0(_S225, s_6->alpha_3) / _S226;

#line 541
    float _S227 = s_6->transmission_1;

    thread Lobes_0 l_1;

#line 543
    float _S228 = s_6->metallic_0;

#line 543
    float3 _S229 = s_6->albedo_1;
    float3 _S230 = float3(s_6->metallic_0)  * schlick_0(s_6->albedo_1, _S222);

#line 544
    float3 _S231 = multiscatterFactor_0(s_6, _S224, kernelContext_37);
    float _S232 = 1.0f - _S228;

#line 545
    float _S233 = 1.0f - _S227;

#line 544
    (&l_1)->specular_1 = _S230 * _S231 * float3(core_0)  + float3((_S232 * (_S227 * fresnelDielectric_0(_S222, s_6->eta_1) * s_6->tComp_0 + _S233 * fresnelDielectric_0(_S222, s_6->ior_1)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S232 * _S233 * (1.0f - s_6->fSelEval_0)))  * _S229 * float3((_S225 / 3.1415927410125732f)) ;

#line 546
    float _S234 = s_6->sheenP_0;

    if((s_6->sheenP_0) > 0.0f)
    {

#line 548
        float3 _S235 = float3((1.0f - _S234)) ;

        (&l_1)->specular_1 = _S235 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S224, _S225, _S223, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S235;

#line 548
    }

#line 548
    float _S236 = s_6->coat_0;

#line 553
    if((s_6->coat_0) > 0.0f)
    {

#line 553
        float3 _S237 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_1 = _S237 * (&l_1)->specular_1 + float3((_S236 * fresnelDielectric_0(_S222, 1.5f) * (D_0(_S223, s_6->coatAlpha_0) * G1_0(_S224, s_6->coatAlpha_0) * G1_0(_S225, s_6->coatAlpha_0) / _S226))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S237;

#line 553
    }

#line 560
    return l_1;
}


#line 620
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_38)
{
    if(depth_5 > 0U)
    {

#line 622
        float3 _S238 = clampIndirect_0(depth_5, c_7, kernelContext_38);


        this_3->total_0 = this_3->total_0 + _S238;
        if(lightingCompiled_0)
        {

#line 627
            Parts_file_0(this_3, depth_5, cls_3, _S238);

#line 626
        }

#line 622
    }
    else
    {

#line 631
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 632
        }

#line 622
    }

#line 638
    return;
}


#line 320
void addSlot_0(uint pixel_5, uint slot_0, float3 u_1, float3 s_7, float3 wi_0, float lit_0, float r_4, KernelContext_0 thread* kernelContext_39)
{

#line 320
    bool _S239;

    if(any(isnan(u_1)))
    {

#line 322
        _S239 = true;

#line 322
    }
    else
    {

#line 322
        _S239 = any(isinf(u_1));

#line 322
    }

#line 322
    if(_S239)
    {

#line 322
        _S239 = true;

#line 322
    }
    else
    {

#line 322
        _S239 = any(isnan(s_7));

#line 322
    }

#line 322
    if(_S239)
    {

#line 322
        _S239 = true;

#line 322
    }
    else
    {

#line 322
        _S239 = any(isinf(s_7));

#line 322
    }

#line 322
    if(_S239)
    {

#line 323
        return;
    }

#line 324
    uint o_2 = 65U * pixel_5 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_1);
    float wd_0 = w_5 + lum_0(s_7);
    float device* _S240 = kernelContext_39->lighting_0+o_2;

#line 327
    *_S240 = *_S240 + u_1.x;
    float device* _S241 = kernelContext_39->lighting_0+(o_2 + 1U);

#line 328
    *_S241 = *_S241 + u_1.y;
    float device* _S242 = kernelContext_39->lighting_0+(o_2 + 2U);

#line 329
    *_S242 = *_S242 + u_1.z;
    float device* _S243 = kernelContext_39->lighting_0+(o_2 + 3U);

#line 330
    *_S243 = *_S243 + w_5;
    float device* _S244 = kernelContext_39->lighting_0+(o_2 + 4U);

#line 331
    *_S244 = *_S244 + w_5 * r_4;
    float device* _S245 = kernelContext_39->lighting_0+(o_2 + 5U);

#line 332
    *_S245 = *_S245 + s_7.x;
    float device* _S246 = kernelContext_39->lighting_0+(o_2 + 6U);

#line 333
    *_S246 = *_S246 + s_7.y;
    float device* _S247 = kernelContext_39->lighting_0+(o_2 + 7U);

#line 334
    *_S247 = *_S247 + s_7.z;
    float device* _S248 = kernelContext_39->lighting_0+(o_2 + 8U);

#line 335
    *_S248 = *_S248 + wd_0 * wi_0.x;
    float device* _S249 = kernelContext_39->lighting_0+(o_2 + 9U);

#line 336
    *_S249 = *_S249 + wd_0 * wi_0.y;
    float device* _S250 = kernelContext_39->lighting_0+(o_2 + 10U);

#line 337
    *_S250 = *_S250 + wd_0 * wi_0.z;
    float device* _S251 = kernelContext_39->lighting_0+(o_2 + 11U);

#line 338
    *_S251 = *_S251 + wd_0 * lit_0;
    return;
}


#line 565
float3 evalTransmissive_0(const Surface_0 thread* s_8, float3 woL_1, float3 wiL_1)
{

#line 565
    float _S252 = s_8->transmission_1;

#line 565
    bool _S253;

    if((s_8->transmission_1) <= 0.0f)
    {

#line 567
        _S253 = true;

#line 567
    }
    else
    {

#line 567
        _S253 = (s_8->metallic_0) >= 1.0f;

#line 567
    }

#line 567
    if(_S253)
    {

#line 567
        _S253 = true;

#line 567
    }
    else
    {

#line 567
        _S253 = (s_8->alpha_3) < 0.0020000000949949026f;

#line 567
    }

#line 567
    if(_S253)
    {

#line 567
        _S253 = true;

#line 567
    }
    else
    {

#line 567
        _S253 = (wiL_1.z) >= 0.0f;

#line 567
    }

#line 567
    if(_S253)
    {

#line 568
        return float3(0.0f) ;
    }

#line 568
    float _S254 = s_8->eta_1;
    if((abs(s_8->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 570
        return float3(0.0f) ;
    }

#line 571
    float3 ht_0 = - (woL_1 + float3(_S254)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 574
        return float3(0.0f) ;
    }

#line 575
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 575
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 576
        ht_2 = - ht_1;

#line 576
    }
    else
    {

#line 576
        ht_2 = ht_1;

#line 576
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 580
        _S253 = true;

#line 580
    }
    else
    {

#line 580
        _S253 = lh_0 >= 0.0f;

#line 580
    }

#line 580
    if(_S253)
    {

#line 581
        return float3(0.0f) ;
    }

#line 582
    float denom_0 = vh_0 + _S254 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 585
        return float3(0.0f) ;
    }
    float _S255 = woL_1.z;


    return s_8->albedo_1 * float3(((1.0f - s_8->metallic_0) * _S252 * (1.0f - s_8->sheenP_0) * (1.0f - s_8->coatAtten_0) * s_8->tComp_0 * (vh_0 * abs(lh_0) / max(_S255, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S254)) * D_0(ht_2.z, s_8->alpha_3) * G1_0(_S255, s_8->alpha_3) * G1_0(abs(wiL_1.z), s_8->alpha_3)) / denom2_0))) ;
}


#line 1096
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1096
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1365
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


#line 1119
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S256 = Rng_next_0(rng_3);

#line 1127
    float angle_0 = _S256 * 6.2831854820251465f;
    float _S257 = Rng_next_0(rng_3);

#line 1128
    float rad_0 = sqrt(_S257) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1130
    bool _S258;
    if((*dx_0) != int(0))
    {

#line 1131
        _S258 = true;

#line 1131
    }
    else
    {

#line 1131
        _S258 = (*dy_0) != int(0);

#line 1131
    }

#line 1131
    return _S258;
}


#line 1099
bool restirCompatible_0(uint ro_1, float3 p_8, float3 n_5, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_41)
{
    if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1102
        return false;
    }
    if((dot(float3(*(kernelContext_41->restir_0+(ro_1 + 11U)), *(kernelContext_41->restir_0+(ro_1 + 12U)), *(kernelContext_41->restir_0+(ro_1 + 13U))), n_5)) < 0.89999997615814209f)
    {

#line 1105
        return false;
    }

#line 1106
    if((abs(*(kernelContext_41->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1107
        return false;
    }

#line 1108
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_41->restir_0+(ro_1 + 15U));

#line 1110
        bool _S259;

        if((as_type<uint>((*(kernelContext_41->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1112
            _S259 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1112
        }
        else
        {

#line 1112
            _S259 = false;

#line 1112
        }

#line 1111
        return _S259;
    }


    return (length(float3(*(kernelContext_41->restir_0+(ro_1 + 8U)), *(kernelContext_41->restir_0+(ro_1 + 9U)), *(kernelContext_41->restir_0+(ro_1 + 10U))) - p_8)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 593
float3 evalReflective_0(const Surface_0 thread* s_9, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_42)
{

#line 593
    Lobes_0 _S260 = evalLobes_0(s_9, woL_2, wiL_2, kernelContext_42);


    return _S260.specular_1 + _S260.diffuse_0;
}


#line 1384
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_9, float3 n_6, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_43)
{
    uint w_6 = kernelContext_43->params_0[int(0)];
    uint _S261 = kernelContext_43->params_0[int(6)] & 1U;
    float _S262 = float(max(kernelContext_43->params_0[int(38)], 1U));



    float3 _S263 = float3(0.0f) ;

#line 1392
    bool hasHistory_0;



    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1396
        hasHistory_0 = true;

#line 1396
    }
    else
    {

#line 1396
        hasHistory_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1396
    }

#line 1396
    uint k_1;

#line 1396
    float pSel_0;

#line 1396
    float mTotal_0;

#line 1396
    float wsum_0;

#line 1396
    float3 cSel_0;

#line 1396
    float3 xSel_0;

#line 1396
    float3 nSel_0;

#line 1396
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1397
        bool crossFrame_0;

        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1399
            crossFrame_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1399
        }
        else
        {

#line 1399
            crossFrame_0 = false;

#line 1399
        }
        uint _S264 = pixel_7 % w_6;

#line 1400
        int nx_2 = int(_S264);
        uint _S265 = pixel_7 / w_6;

#line 1401
        int ny_0 = int(_S265);

#line 1401
        uint _S266;

        if(crossFrame_0)
        {

#line 1403
            _S266 = 0U;

#line 1403
        }
        else
        {

#line 1403
            _S266 = kernelContext_43->params_0[int(85)];

#line 1403
        }
        int _S267 = int(kernelContext_43->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1407
        pSel_0 = 0.0f;

#line 1407
        cSel_0 = _S263;

#line 1407
        xSel_0 = _S263;

#line 1407
        nSel_0 = _S263;

#line 1407
        lSel_0 = _S263;

#line 1407
        k_1 = 0U;

#line 1407
        mTotal_0 = 0.0f;

#line 1407
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1408
            if(k_1 < (1U + _S266))
            {
            }
            else
            {

#line 1408
                break;
            }

#line 1408
            bool _S268;

#line 1408
            bool _S269;

#line 1408
            int ny_1;

#line 1408
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1414
                thread int dy_1;
                bool _S270 = sampleDiskOffset_0(_S267, &nrng_0, &dx_1, &dy_1);

#line 1415
                if(!_S270)
                {

#line 1416
                    k_1 = k_1 + 1U;

#line 1408
                    continue;
                }

#line 1417
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1419
                    hasHistory_0 = true;

#line 1419
                }
                else
                {

#line 1419
                    hasHistory_0 = ny_2 < int(0);

#line 1419
                }

#line 1419
                if(hasHistory_0)
                {

#line 1419
                    _S268 = true;

#line 1419
                }
                else
                {

#line 1419
                    _S268 = nx_4 >= int(w_6);

#line 1419
                }

#line 1419
                if(_S268)
                {

#line 1419
                    _S269 = true;

#line 1419
                }
                else
                {

#line 1419
                    _S269 = ny_2 >= int(kernelContext_43->params_0[int(1)]);

#line 1419
                }

#line 1419
                if(_S269)
                {

#line 1420
                    k_1 = k_1 + 1U;

#line 1408
                    continue;
                }

#line 1408
                ny_1 = ny_2;

#line 1408
                nx_3 = nx_4;



            }
            else
            {

#line 1412
                ny_1 = ny_0;

#line 1412
                nx_3 = nx_2;

#line 1412
            }

#line 1422
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S261 ^ 1U);

#line 1422
            float _S271 = surf_0->alpha_3;
            if(crossFrame_0)
            {

#line 1423
                hasHistory_0 = k_1 == 0U;

#line 1423
            }
            else
            {

#line 1423
                hasHistory_0 = false;

#line 1423
            }

#line 1423
            bool _S272 = restirCompatible_0(ro_2, p_9, n_6, pHitT_2, _S271, objMat_2, hasHistory_0, kernelContext_43);

#line 1423
            if(!_S272)
            {

#line 1424
                k_1 = k_1 + 1U;

#line 1408
                continue;
            }

#line 1425
            float _S273 = min(*(kernelContext_43->restir_0+(ro_2 + 26U)), _S262);
            if(_S273 <= 0.0f)
            {

#line 1427
                k_1 = k_1 + 1U;

#line 1408
                continue;
            }

#line 1428
            float mTotal_1 = mTotal_0 + _S273;
            if((as_type<uint>((*(kernelContext_43->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1429
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1408
                continue;
            }

#line 1431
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

#line 1442
                _S268 = true;

#line 1442
            }
            else
            {

#line 1442
                _S268 = dR_0 < 0.0010000000474974513f;

#line 1442
            }

#line 1442
            if(_S268)
            {

#line 1442
                _S269 = true;

#line 1442
            }
            else
            {

#line 1442
                _S269 = dQ_0 < 0.0010000000474974513f;

#line 1442
            }

#line 1442
            bool _S274;

#line 1442
            if(_S269)
            {

#line 1442
                _S274 = true;

#line 1442
            }
            else
            {

#line 1442
                _S274 = cosR_0 < 0.05000000074505806f;

#line 1442
            }

#line 1442
            bool _S275;

#line 1442
            if(_S274)
            {

#line 1442
                _S275 = true;

#line 1442
            }
            else
            {

#line 1442
                _S275 = cosQ_0 < 0.05000000074505806f;

#line 1442
            }

#line 1442
            if(_S275)
            {

#line 1442
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1408
                continue;
            }

#line 1444
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1444
            bool _S276;
            if(jac_0 > 5.0f)
            {

#line 1445
                _S276 = true;

#line 1445
            }
            else
            {

#line 1445
                _S276 = jac_0 < 0.20000000298023224f;

#line 1445
            }

#line 1445
            if(_S276)
            {

#line 1445
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1408
                continue;
            }

#line 1408
            float3 _S277 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_43);

#line 1447
            float3 c_8 = _S277 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1448
            bool _S278;
            if(phat_0 <= 0.0f)
            {

#line 1449
                _S278 = true;

#line 1449
            }
            else
            {

#line 1449
                _S278 = !isfinite(phat_0);

#line 1449
            }

#line 1449
            bool _S279;

#line 1449
            if(_S278)
            {

#line 1449
                _S279 = true;

#line 1449
            }
            else
            {

#line 1449
                bool _S280 = occluded_0(p_9, wi_1, dR_0 * 0.99900001287460327f, kernelContext_43);

#line 1449
                _S279 = _S280;

#line 1449
            }

#line 1449
            if(_S279)
            {

#line 1449
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1408
                continue;
            }

#line 1451
            float wgt_0 = phat_0 * *(kernelContext_43->restir_0+(ro_2 + 25U)) * _S273 * jac_0;

#line 1451
            bool _S281;
            if(!isfinite(wgt_0))
            {

#line 1452
                _S281 = true;

#line 1452
            }
            else
            {

#line 1452
                _S281 = wgt_0 <= 0.0f;

#line 1452
            }

#line 1452
            if(_S281)
            {

#line 1452
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1408
                continue;
            }

#line 1454
            float wsum_1 = wsum_0 + wgt_0;
            float _S282 = Rng_next_0(rng_4);

#line 1455
            float pSel_1;

#line 1455
            float3 cSel_1;

#line 1455
            float3 xSel_1;

#line 1455
            float3 nSel_1;

#line 1455
            float3 lSel_1;

#line 1455
            if((_S282 * wsum_1) < wgt_0)
            {

#line 1455
                pSel_1 = phat_0;

#line 1455
                cSel_1 = c_8;

#line 1455
                xSel_1 = x2_0;

#line 1455
                nSel_1 = n2_1;

#line 1455
                lSel_1 = l2_1;

#line 1455
            }
            else
            {

#line 1455
                pSel_1 = pSel_0;

#line 1455
                cSel_1 = cSel_0;

#line 1455
                xSel_1 = xSel_0;

#line 1455
                nSel_1 = nSel_0;

#line 1455
                lSel_1 = lSel_0;

#line 1455
            }

#line 1455
            pSel_0 = pSel_1;

#line 1455
            cSel_0 = cSel_1;

#line 1455
            xSel_0 = xSel_1;

#line 1455
            nSel_0 = nSel_1;

#line 1455
            lSel_0 = lSel_1;

#line 1455
            mTotal_0 = mTotal_1;

#line 1455
            wsum_0 = wsum_1;

#line 1408
            k_1 = k_1 + 1U;

#line 1408
        }

#line 1397
    }
    else
    {

#line 1397
        pSel_0 = 0.0f;

#line 1397
        cSel_0 = _S263;

#line 1397
        xSel_0 = _S263;

#line 1397
        nSel_0 = _S263;

#line 1397
        lSel_0 = _S263;

#line 1397
        wsum_0 = 0.0f;

#line 1397
        mTotal_0 = 0.0f;

#line 1397
    }

#line 1465
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_43->restir_0+so_0) = wsum_0;
    *(kernelContext_43->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_43->restir_0+(so_0 + 2U)) = pSel_0;

#line 1468
    k_1 = 0U;
    for(;;)
    {

#line 1469
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1469
            break;
        }
        *(kernelContext_43->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_43->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1469
        k_1 = k_1 + 1U;

#line 1469
    }

#line 1476
    *(kernelContext_43->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 399
uint sampleAlias_0(float device* table_0, uint base_3, uint n_7, float u_2)
{
    float x_4 = u_2 * float(n_7);
    uint _S283 = min(uint(x_4), n_7 - 1U);

    uint _S284 = base_3 + 2U * _S283;

#line 404
    uint _S285;

#line 404
    if((x_4 - float(_S283)) < table_0[_S284])
    {

#line 404
        _S285 = _S283;

#line 404
    }
    else
    {

#line 404
        _S285 = (as_type<uint>((table_0[_S284 + 1U])));

#line 404
    }

#line 404
    return _S285;
}


#line 1137
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_10, float3 n_8, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_44)
{
    uint o_3 = e_0 * 16U;
    float3 a_5 = float3(kernelContext_44->emitters_0[o_3], kernelContext_44->emitters_0[o_3 + 1U], kernelContext_44->emitters_0[o_3 + 2U]);
    float3 b_1 = float3(kernelContext_44->emitters_0[o_3 + 3U], kernelContext_44->emitters_0[o_3 + 4U], kernelContext_44->emitters_0[o_3 + 5U]);
    float3 c_9 = float3(kernelContext_44->emitters_0[o_3 + 6U], kernelContext_44->emitters_0[o_3 + 7U], kernelContext_44->emitters_0[o_3 + 8U]);
    float3 toL_0 = x_5 - p_10;
    float d2_0 = dot(toL_0, toL_0);
    float _S286 = sqrt(d2_0);

#line 1145
    *dist_0 = _S286;
    float3 _S287 = toL_0 / float3(max(_S286, 9.99999997475242708e-07f)) ;

#line 1146
    *wi_2 = _S287;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_5, c_9 - a_5)), _S287));
    *cosi_1 = dot(n_8, _S287);
    *g_0 = float3(kernelContext_44->emitters_0[o_3 + 9U], kernelContext_44->emitters_0[o_3 + 10U], kernelContext_44->emitters_0[o_3 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_44->emitters_0[o_3 + 13U] * d2_0 / (max(kernelContext_44->emitters_0[o_3 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1152
    bool _S288;

    if((*cosi_1) > 0.0f)
    {

#line 1154
        _S288 = cosl_0 > 9.9999997473787516e-06f;

#line 1154
    }
    else
    {

#line 1154
        _S288 = false;

#line 1154
    }

#line 1154
    if(_S288)
    {

#line 1154
        _S288 = d2_0 > 9.999999960041972e-13f;

#line 1154
    }
    else
    {

#line 1154
        _S288 = false;

#line 1154
    }

#line 1154
    if(_S288)
    {

#line 1154
        _S288 = ((as_type<uint>((kernelContext_44->emitters_0[o_3 + 14U]))) & recv_0) != 0U;

#line 1154
    }
    else
    {

#line 1154
        _S288 = false;

#line 1154
    }

#line 1154
    return _S288;
}


#line 655
float reflectivePdf_0(const Surface_0 thread* s_10, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S289 = woL_4.z;

#line 659
    float _S290 = hh_1.z;

#line 659
    float _S291 = 4.0f * _S289;

    float _S292 = 1.0f - s_10->metallic_0;

#line 661
    float _S293 = 1.0f - s_10->transmission_1;
    float _S294 = wiL_3.z;
    float q_2 = (s_10->metallic_0 + _S292 * (s_10->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_10->eta_1) + _S293 * s_10->fSel_0)) * (G1_0(_S289, s_10->alpha_3) * D_0(_S290, s_10->alpha_3) / _S291) + _S292 * _S293 * (1.0f - s_10->fSel_0) * _S294 / 3.1415927410125732f;

#line 663
    float _S295 = s_10->sheenP_0;

#line 663
    float q_3;
    if((s_10->sheenP_0) > 0.0f)
    {

#line 664
        q_3 = (1.0f - _S295) * q_2 + _S295 * _S294 / 3.1415927410125732f;

#line 664
    }
    else
    {

#line 664
        q_3 = q_2;

#line 664
    }

    if((s_10->coat_0) > 0.0f)
    {

#line 666
        q_3 = (1.0f - s_10->coatP_0) * q_3 + s_10->coatP_0 * (G1_0(_S289, s_10->coatAlpha_0) * D_0(_S290, s_10->coatAlpha_0) / _S291);

#line 666
    }

#line 671
    return q_3;
}


#line 1158
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1158
    float _S296 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S297 = plsa_1 * plsa_1;

#line 1161
    return _S297 / max(_S297 + _S296 * _S296, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1178
RestirPick_0 restirDI_0(uint pixel_8, uint recv_1, uint objMat_3, float3 p_11, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_45)
{

#line 1178
    uint selE_0;

#line 1178
    float q_4;

#line 1178
    float phat_1;

#line 1178
    float selPhat_0;

#line 1178
    float3 selX_0;

#line 1178
    bool hasHistory_1;

    uint w_7 = kernelContext_45->params_0[int(0)];
    uint cur_0 = kernelContext_45->params_0[int(6)] & 1U;
    uint _S298 = kernelContext_45->params_0[int(23)];
    float _S299 = float(max(kernelContext_45->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_45->params_0[int(37)], 1U));



    float3 _S300 = float3(0.0f) ;

#line 1188
    uint selE_1 = 0U;

#line 1188
    float selPhat_1 = 0.0f;

#line 1188
    float3 selX_1 = _S300;

#line 1188
    uint k_2 = 0U;

#line 1188
    float mTotal_2 = 0.0f;

#line 1188
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1190
        if(k_2 < (max(kernelContext_45->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1190
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_45->emitCdf_0, 0U, _S298, ue_0);
        uint o_4 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_45->emitters_0[o_4], kernelContext_45->emitters_0[o_4 + 1U], kernelContext_45->emitters_0[o_4 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_45->emitters_0[o_4 + 3U], kernelContext_45->emitters_0[o_4 + 4U], kernelContext_45->emitters_0[o_4 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_45->emitters_0[o_4 + 6U], kernelContext_45->emitters_0[o_4 + 7U], kernelContext_45->emitters_0[o_4 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_45->emitters_0[o_4 + 12U];
        if(area_0 > 0.0f)
        {

#line 1203
            q_4 = kernelContext_45->emitters_0[o_4 + 13U] / area_0;

#line 1203
        }
        else
        {

#line 1203
            q_4 = 0.0f;

#line 1203
        }
        thread float3 wi_3;

#line 1204
        thread float3 g_1;
        thread float dist_1;

#line 1205
        thread float cosi_2;

#line 1205
        thread float plsa_2;

        if(q_4 > 0.0f)
        {

#line 1207
            bool _S301 = restirLight_0(lo_0, recv_1, x_7, p_11, n_9, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_45);

#line 1207
            hasHistory_1 = _S301;

#line 1207
        }
        else
        {

#line 1207
            hasHistory_1 = false;

#line 1207
        }

#line 1207
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1209
            float3 _S302 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_45);
            float _S303 = lum_0(_S302 * g_1);

#line 1210
            float _S304 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1210
            phat_1 = _S303 * _S304;

#line 1207
        }
        else
        {

#line 1207
            phat_1 = 0.0f;

#line 1207
        }

#line 1212
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S305 = Rng_next_0(rng_5);

#line 1217
            if((_S305 * wsum_3) < wgt_1)
            {

#line 1217
                selE_0 = lo_0 + 1U;

#line 1217
                selPhat_0 = phat_1;

#line 1217
                selX_0 = x_7;

#line 1217
            }
            else
            {

#line 1217
                selE_0 = selE_1;

#line 1217
                selPhat_0 = selPhat_1;

#line 1217
                selX_0 = selX_1;

#line 1217
            }

#line 1217
            selE_1 = selE_0;

#line 1217
            selPhat_1 = selPhat_0;

#line 1217
            selX_1 = selX_0;

#line 1217
            wsum_2 = wsum_3;

#line 1214
        }

#line 1190
        k_2 = k_2 + 1U;

#line 1190
        mTotal_2 = mTotal_3;

#line 1190
    }

#line 1226
    if(kernelContext_45->params_0[int(6)] > 0U)
    {

#line 1226
        hasHistory_1 = true;

#line 1226
    }
    else
    {

#line 1226
        hasHistory_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1226
    }

#line 1226
    uint k_3;

#line 1226
    bool crossFrame_1;

#line 1226
    bool _S306;

#line 1226
    bool _S307;

#line 1226
    bool _S308;

#line 1226
    int ny_3;

#line 1226
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_45->params_0[int(6)] == 0U)
        {

#line 1229
            crossFrame_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1229
        }
        else
        {

#line 1229
            crossFrame_1 = false;

#line 1229
        }
        uint _S309 = pixel_8 % w_7;

#line 1230
        int nx_6 = int(_S309);
        uint _S310 = pixel_8 / w_7;

#line 1231
        int ny_4 = int(_S310);



        if(crossFrame_1)
        {

#line 1235
            k_2 = 0U;

#line 1235
        }
        else
        {

#line 1235
            k_2 = kernelContext_45->params_0[int(85)];

#line 1235
        }
        int _S311 = int(kernelContext_45->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1240
        k_3 = 0U;
        for(;;)
        {

#line 1241
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1241
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1247
                thread int dy_2;
                bool _S312 = sampleDiskOffset_0(_S311, &nrng_1, &dx_2, &dy_2);

#line 1248
                if(!_S312)
                {

#line 1249
                    k_3 = k_3 + 1U;

#line 1241
                    continue;
                }

#line 1250
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1252
                    _S306 = true;

#line 1252
                }
                else
                {

#line 1252
                    _S306 = ny_5 < int(0);

#line 1252
                }

#line 1252
                if(_S306)
                {

#line 1252
                    _S307 = true;

#line 1252
                }
                else
                {

#line 1252
                    _S307 = nx_7 >= int(w_7);

#line 1252
                }

#line 1252
                if(_S307)
                {

#line 1252
                    _S308 = true;

#line 1252
                }
                else
                {

#line 1252
                    _S308 = ny_5 >= int(kernelContext_45->params_0[int(1)]);

#line 1252
                }

#line 1252
                if(_S308)
                {

#line 1253
                    k_3 = k_3 + 1U;

#line 1241
                    continue;
                }

#line 1241
                ny_3 = ny_5;

#line 1241
                nx_5 = nx_7;



            }
            else
            {

#line 1245
                ny_3 = ny_4;

#line 1245
                nx_5 = nx_6;

#line 1245
            }

#line 1255
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1255
            float _S313 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1256
                _S306 = k_3 == 0U;

#line 1256
            }
            else
            {

#line 1256
                _S306 = false;

#line 1256
            }

#line 1256
            bool _S314 = restirCompatible_0(ro_3, p_11, n_9, pHitT_3, _S313, objMat_3, _S306, kernelContext_45);

#line 1256
            if(!_S314)
            {

#line 1257
                k_3 = k_3 + 1U;

#line 1241
                continue;
            }

#line 1258
            float _S315 = min(*(kernelContext_45->restir_0+(ro_3 + 5U)), _S299);
            if(_S315 <= 0.0f)
            {

#line 1260
                k_3 = k_3 + 1U;

#line 1241
                continue;
            }

#line 1261
            uint ei_0 = (as_type<uint>((*(kernelContext_45->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S315;
            if(ei_0 == 0U)
            {

#line 1263
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1241
                continue;
            }

#line 1265
            float3 xc_0 = float3(*(kernelContext_45->restir_0+(ro_3 + 1U)), *(kernelContext_45->restir_0+(ro_3 + 2U)), *(kernelContext_45->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1266
            thread float3 g_2;
            thread float dist_2;

#line 1267
            thread float cosi_3;

#line 1267
            thread float plsa_3;

#line 1267
            bool _S316 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_11, n_9, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_45);

            if(_S316)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1271
                float3 _S317 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_45);
                float _S318 = lum_0(_S317 * g_2);

#line 1272
                float _S319 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1272
                q_4 = _S318 * _S319;

#line 1269
            }
            else
            {

#line 1269
                q_4 = 0.0f;

#line 1269
            }

#line 1274
            float wgt_2 = q_4 * *(kernelContext_45->restir_0+(ro_3 + 4U)) * _S315;
            if(wgt_2 > 0.0f)
            {

#line 1275
                _S307 = isfinite(wgt_2);

#line 1275
            }
            else
            {

#line 1275
                _S307 = false;

#line 1275
            }

#line 1275
            if(_S307)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S320 = Rng_next_0(rng_5);

#line 1278
                if((_S320 * wsum_4) < wgt_2)
                {

#line 1278
                    selE_0 = ei_0;

#line 1278
                    phat_1 = q_4;

#line 1278
                    selX_0 = xc_0;

#line 1278
                }
                else
                {

#line 1278
                    selE_0 = selE_1;

#line 1278
                    phat_1 = selPhat_1;

#line 1278
                    selX_0 = selX_1;

#line 1278
                }

#line 1278
                selPhat_0 = wsum_4;

#line 1275
            }
            else
            {

#line 1275
                selE_0 = selE_1;

#line 1275
                phat_1 = selPhat_1;

#line 1275
                selX_0 = selX_1;

#line 1275
                selPhat_0 = wsum_2;

#line 1275
            }

#line 1275
            selE_1 = selE_0;

#line 1275
            selPhat_1 = phat_1;

#line 1275
            selX_1 = selX_0;

#line 1275
            mTotal_2 = mTotal_4;

#line 1275
            wsum_2 = selPhat_0;

#line 1241
            k_3 = k_3 + 1U;

#line 1241
        }

#line 1227
    }

#line 1287
    thread RestirPick_0 r_5;
    if(selE_1 != 0U)
    {

#line 1288
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1288
    }
    else
    {

#line 1288
        crossFrame_1 = false;

#line 1288
    }

#line 1288
    (&r_5)->valid_0 = crossFrame_1;
    (&r_5)->e_1 = selE_1;
    (&r_5)->x_6 = selX_1;
    (&r_5)->W_0 = 0.0f;
    (&r_5)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S321 = selE_1 - 1U;

#line 1295
        thread float3 wi_5;

#line 1295
        thread float3 g_3;
        thread float dist_3;

#line 1296
        thread float cosi_4;

#line 1296
        thread float plsa_4;

#line 1296
        bool _S322 = restirLight_0(_S321, recv_1, selX_1, p_11, n_9, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_45);

#line 1296
        bool _S323 = occluded_0(p_11, wi_5, dist_3 * 0.99900001287460327f, kernelContext_45);

        (&r_5)->occ_0 = _S323;
        if(!_S323)
        {

#line 1305
            if(hasHistory_1)
            {
                if(kernelContext_45->params_0[int(6)] == 0U)
                {

#line 1307
                    crossFrame_1 = kernelContext_45->params_0[int(99)] != 0U;

#line 1307
                }
                else
                {

#line 1307
                    crossFrame_1 = false;

#line 1307
                }
                uint _S324 = pixel_8 % w_7;

#line 1308
                int nx_8 = int(_S324);
                uint _S325 = pixel_8 / w_7;

#line 1309
                int ny_6 = int(_S325);
                if(crossFrame_1)
                {

#line 1310
                    k_2 = 0U;

#line 1310
                }
                else
                {

#line 1310
                    k_2 = kernelContext_45->params_0[int(85)];

#line 1310
                }
                int _S326 = int(kernelContext_45->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_45->params_0[int(43)] * 1759714724U)));

#line 1313
                k_3 = 0U;

#line 1313
                q_4 = mInit_0;
                for(;;)
                {

#line 1314
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1314
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1320
                        thread int dy_3;
                        bool _S327 = sampleDiskOffset_0(_S326, &nrng_2, &dx_3, &dy_3);

#line 1321
                        if(!_S327)
                        {

#line 1322
                            k_3 = k_3 + 1U;

#line 1314
                            continue;
                        }

#line 1323
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1325
                            hasHistory_1 = true;

#line 1325
                        }
                        else
                        {

#line 1325
                            hasHistory_1 = ny_7 < int(0);

#line 1325
                        }

#line 1325
                        if(hasHistory_1)
                        {

#line 1325
                            _S306 = true;

#line 1325
                        }
                        else
                        {

#line 1325
                            _S306 = nx_9 >= int(w_7);

#line 1325
                        }

#line 1325
                        if(_S306)
                        {

#line 1325
                            _S307 = true;

#line 1325
                        }
                        else
                        {

#line 1325
                            _S307 = ny_7 >= int(kernelContext_45->params_0[int(1)]);

#line 1325
                        }

#line 1325
                        if(_S307)
                        {

#line 1326
                            k_3 = k_3 + 1U;

#line 1314
                            continue;
                        }

#line 1314
                        ny_3 = ny_7;

#line 1314
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1318
                        ny_3 = ny_6;

#line 1318
                        nx_5 = nx_8;

#line 1318
                    }

#line 1328
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1328
                    float _S328 = surf_2->alpha_3;
                    if(crossFrame_1)
                    {

#line 1329
                        hasHistory_1 = k_3 == 0U;

#line 1329
                    }
                    else
                    {

#line 1329
                        hasHistory_1 = false;

#line 1329
                    }

#line 1329
                    bool _S329 = restirCompatible_0(ro_4, p_11, n_9, pHitT_3, _S328, objMat_3, hasHistory_1, kernelContext_45);

#line 1329
                    if(!_S329)
                    {

#line 1330
                        k_3 = k_3 + 1U;

#line 1314
                        continue;
                    }

#line 1331
                    float _S330 = min(*(kernelContext_45->restir_0+(ro_4 + 5U)), _S299);
                    if(_S330 <= 0.0f)
                    {

#line 1333
                        k_3 = k_3 + 1U;

#line 1314
                        continue;
                    }

#line 1334
                    if(crossFrame_1)
                    {

#line 1334
                        _S306 = k_3 == 0U;

#line 1334
                    }
                    else
                    {

#line 1334
                        _S306 = false;

#line 1334
                    }

#line 1334
                    if(_S306)
                    {

#line 1334
                        selX_0 = p_11;

#line 1334
                    }
                    else
                    {

#line 1334
                        selX_0 = float3(*(kernelContext_45->restir_0+(ro_4 + 8U)), *(kernelContext_45->restir_0+(ro_4 + 9U)), *(kernelContext_45->restir_0+(ro_4 + 10U)));

#line 1334
                    }
                    if(crossFrame_1)
                    {

#line 1335
                        _S307 = k_3 == 0U;

#line 1335
                    }
                    else
                    {

#line 1335
                        _S307 = false;

#line 1335
                    }

#line 1335
                    float3 qn_0;

#line 1335
                    if(_S307)
                    {

#line 1335
                        qn_0 = n_9;

#line 1335
                    }
                    else
                    {

#line 1335
                        qn_0 = float3(*(kernelContext_45->restir_0+(ro_4 + 11U)), *(kernelContext_45->restir_0+(ro_4 + 12U)), *(kernelContext_45->restir_0+(ro_4 + 13U)));

#line 1335
                    }
                    if((length(selX_0 - p_11)) < 9.9999997473787516e-05f)
                    {

#line 1336
                        q_4 = q_4 + _S330;


                        k_3 = k_3 + 1U;

#line 1314
                        continue;
                    }

#line 1341
                    thread float3 qwi_0;

#line 1341
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1342
                    thread float qcosi_0;

#line 1342
                    thread float qplsa_0;

#line 1342
                    bool _S331 = restirLight_0(_S321, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_45);

                    if(_S331)
                    {

#line 1344
                        bool _S332 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_45);

#line 1344
                        _S308 = !_S332;

#line 1344
                    }
                    else
                    {

#line 1344
                        _S308 = false;

#line 1344
                    }

#line 1343
                    if(_S308)
                    {

#line 1343
                        phat_1 = q_4 + _S330;

#line 1343
                    }
                    else
                    {

#line 1343
                        phat_1 = q_4;

#line 1343
                    }

#line 1343
                    q_4 = phat_1;

#line 1314
                    k_3 = k_3 + 1U;

#line 1314
                }

#line 1305
            }
            else
            {

#line 1305
                q_4 = mInit_0;

#line 1305
            }

#line 1350
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1351
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1351
            }
            else
            {

#line 1351
                hasHistory_1 = false;

#line 1351
            }

#line 1351
            if(hasHistory_1)
            {

#line 1351
                selPhat_1 = wOut_0;

#line 1351
            }
            else
            {

#line 1351
                selPhat_1 = 0.0f;

#line 1351
            }

#line 1351
            (&r_5)->W_0 = selPhat_1;

#line 1299
        }

#line 1293
    }

#line 1354
    uint co_2 = restirBase_0(pixel_8, cur_0);
    *(kernelContext_45->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_45->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_45->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_45->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S333 = kernelContext_45->restir_0+(co_2 + 4U);

#line 1359
    if((&r_5)->occ_0)
    {

#line 1359
        selPhat_1 = 0.0f;

#line 1359
    }
    else
    {

#line 1359
        selPhat_1 = (&r_5)->W_0;

#line 1359
    }

#line 1359
    *_S333 = selPhat_1;
    *(kernelContext_45->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_5;
}


#line 407
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_46)
{
    uint w_8 = kernelContext_46->params_0[int(24)];
    uint h_6 = kernelContext_46->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_46->envMarginal_0, 0U, h_6, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_46->envCond_0, j_4 * w_8 * 2U, w_8, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_6) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 415
    float3 _S334 = envTexel_0(i_7, j_4, kernelContext_46);
    *le_0 = _S334;
    float _S335 = lum_0(_S334);

#line 417
    float _S336 = pf_0(26U, kernelContext_46);

#line 417
    *pdf_0 = _S335 * _S336;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 141
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_47)
{

#line 141
    float _S337 = pf_0(45U, kernelContext_47);

#line 141
    float _S338 = pf_0(46U, kernelContext_47);

#line 141
    float _S339 = pf_0(47U, kernelContext_47);

#line 141
    float _S340 = pf_0(48U, kernelContext_47);

#line 141
    return float4(_S337, _S338, _S339, _S340);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_12, KernelContext_0 thread* kernelContext_48)
{

#line 53
    float4 _S341 = nrcBounds_0(kernelContext_48);

#line 53
    return saturate((p_12 - _S341.xyz) * float3(_S341.w) );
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
    uint _S342 = k_4 & 1U;

#line 47
    uint _S343 = (k_4 >> 1U) & 1U;

#line 47
    uint _S344 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S342, _S343, _S344);

#line 48
    float _S345;
    if(_S342 != 0U)
    {

#line 49
        _S345 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S345 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S346;

#line 49
    if(_S343 != 0U)
    {

#line 49
        _S346 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S346 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S347 = _S345 * _S346;

#line 49
    if(_S344 != 0U)
    {

#line 49
        _S345 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S345 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_9 = _S347 * _S345;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S348;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S348 = x_8;

#line 55
    }
    else
    {

#line 55
        _S348 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S348;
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
NrcAct_0 nrcForward_0(float3 p_13, float3 n_10, KernelContext_0 thread* kernelContext_49)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_6;

#line 59
    float3 _S349 = nrcUnit_0(p_13, kernelContext_49);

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
            nrcCorner_0(_S349, l_3, k_5, &slot_2, &w_10);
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
        uint _S350 = 2U * l_3;

#line 72
        (&a_6)->x_9[_S350] = f0_1;
        (&a_6)->x_9[_S350 + 1U] = f1_0;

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
        float device* _S351 = kernelContext_49->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S351;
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
            float s_12 = f0_1 + *(kernelContext_49->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_6)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

#line 80
            f0_1 = s_12;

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
        float device* _S352 = kernelContext_49->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S352;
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
            float s_13 = f0_1 + *(kernelContext_49->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_6)->a1_0[k_5];

#line 87
            k_5 = k_5 + 1U;

#line 87
            f0_1 = s_13;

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
        float device* _S353 = kernelContext_49->restir_0+(526080U + o_5);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S353;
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
            float s_14 = f0_1 + *(kernelContext_49->restir_0+(525984U + o_5 * 32U + k_5)) * (&a_6)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_14;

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

float3 nrcQuery_0(float3 p_14, float3 n_11, KernelContext_0 thread* kernelContext_50)
{

#line 102
    NrcAct_0 _S354 = nrcForward_0(p_14, n_11, kernelContext_50);

#line 102
    return _S354.y_3;
}


#line 263 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S355 = vh_1.x;

#line 266
    float _S356 = vh_1.y;

#line 266
    float lensq_0 = _S355 * _S355 + _S356 * _S356;

#line 266
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 267
        t1_0 = float3(- _S356, _S355, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 267
    }
    else
    {

#line 267
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 267
    }

    float r_6 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_7 = r_6 * cos(phi_3);

    float s_15 = 0.5f * (1.0f + vh_1.z);
    float _S357 = 1.0f - a_7 * a_7;

#line 274
    float b_2 = (1.0f - s_15) * sqrt(_S357) + s_15 * (r_6 * sin(phi_3));
    float3 nh_0 = float3(a_7)  * t1_0 + float3(b_2)  * cross(vh_1, t1_0) + float3(sqrt(max(0.0f, _S357 - b_2 * b_2)))  * vh_1;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 754
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_3;
    float2 bary_2;
    bool hasBary_0;
};


#line 1489
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_9, uint sampleIdx_1, KernelContext_0 thread* kernelContext_51)
{

#line 1489
    bool _S358;

#line 1489
    uint k_6;

#line 1489
    int chan_1;

#line 1489
    bool _S359;

#line 1489
    bool _S360;

#line 1489
    bool chooseEnv_0;

#line 1489
    bool _S361;

#line 1489
    bool _S362;

#line 1489
    bool suits_0;

#line 1489
    bool track_0;

#line 1489
    float dist_4;

#line 1489
    float vv_0;

#line 1489
    float us_0;

#line 1489
    float _S363;

#line 1489
    float _S364;

#line 1489
    float3 wi_6;

#line 1489
    float3 li_0;

#line 1489
    float _S365 = pf_0(20U, kernelContext_51);

#line 1489
    float _S366 = pf_0(21U, kernelContext_51);

#line 1489
    float _S367 = pf_0(22U, kernelContext_51);

    float3 _S368 = float3(_S365, _S366, _S367);

#line 1491
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1492
        alive_0 = kernelContext_51->params_0[int(28)] != 0U;

#line 1492
    }
    else
    {

#line 1492
        alive_0 = false;

#line 1492
    }
    uint _S369 = kernelContext_51->params_0[int(5)];
    uint emitterCount_0 = kernelContext_51->params_0[int(23)];
    bool hasEnv_0 = kernelContext_51->params_0[int(24)] > 0U;

#line 1495
    float wDist_0;

    if(hasEnv_0)
    {

#line 1497
        if(emitterCount_0 > 0U)
        {

#line 1497
            wDist_0 = 0.5f;

#line 1497
        }
        else
        {

#line 1497
            wDist_0 = 1.0f;

#line 1497
        }

#line 1497
    }
    else
    {

#line 1497
        wDist_0 = 0.0f;

#line 1497
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1499
    uint cls_4 = st_2->cls_0;

#line 1499
    float3 dir_1 = st_2->dir_0;

#line 1499
    float3 org_1 = st_2->org_0;

#line 1499
    int chan_2 = st_2->chan_0;

#line 1499
    uint once_0 = 0U;

#line 1499
    float3 thr_1 = st_2->thr_0;

#line 1506
    for(;;)
    {

#line 1506
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1506
            chan_1 = chan_2;

#line 1506
            alive_0 = true;

#line 1506
            break;
        }

#line 1506
        float wB_0;

#line 1506
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1510
                alive_0 = depth_6 == 0U;

#line 1510
            }
            else
            {

#line 1510
                alive_0 = false;

#line 1510
            }

#line 1510
            if(alive_0)
            {

#line 1510
                alive_0 = kernelContext_51->params_0[int(36)] != 0U;

#line 1510
            }
            else
            {

#line 1510
                alive_0 = false;

#line 1510
            }

#line 1510
            if(alive_0)
            {

#line 1510
                restirClear_0(pixel_9, kernelContext_51);

#line 1510
            }


            bool _S370 = depth_6 == 0U;

#line 1513
            if(_S370)
            {

#line 1513
                alive_0 = kernelContext_51->params_0[int(42)] != 0U;

#line 1513
            }
            else
            {

#line 1513
                alive_0 = false;

#line 1513
            }

#line 1513
            if(alive_0)
            {

#line 1513
                chan_1 = chan_2;

#line 1513
                alive_0 = false;


                break;
            }

#line 1516
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * _S368, kernelContext_51);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1525
                        alive_0 = depth_6 == 1U;

#line 1525
                    }
                    else
                    {

#line 1525
                        alive_0 = false;

#line 1525
                    }

#line 1525
                    if(alive_0)
                    {

#line 1525
                        wDist_0 = 1.0f;

#line 1525
                    }

#line 1525
                    float _S371 = envPdf_0(dir_1, kernelContext_51);

#line 1525
                    float pl_0 = wDist_0 * _S371;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1527
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1527
                    }
                    else
                    {

#line 1527
                        wDist_0 = 1.0f;

#line 1527
                    }

#line 1527
                    wB_0 = wDist_0;

#line 1523
                }
                else
                {

#line 1523
                    wB_0 = 1.0f;

#line 1523
                }

#line 1529
                if(_S370)
                {

#line 1529
                    float3 _S372 = envRadianceBilinear_0(dir_1, kernelContext_51);

#line 1529
                    envCol_0 = _S372;

#line 1529
                }
                else
                {

#line 1529
                    float3 _S373 = envRadiance_0(dir_1, kernelContext_51);

#line 1529
                    envCol_0 = _S373;

#line 1529
                }

#line 1529
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * envCol_0 * float3(wB_0) , kernelContext_51);

#line 1520
            }

#line 1520
            chan_1 = chan_2;

#line 1520
            alive_0 = false;

#line 1532
            break;
        }

#line 1532
        uint _S374 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;

#line 1535
        uint _S375 = hq_0->prim_2;
        uint tri_3 = kernelContext_51->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_51->instances_0[inst_5];
        uint i0_2 = kernelContext_51->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_51->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_51->indices_0[tri_3 + 2U] + vo_3;

#line 1540
        InstXform_0 _S376 = loadInstXform_0(inst_5 + 4U, kernelContext_51);

#line 1540
        float3 _S377 = vertexPos_0(i0_2, kernelContext_51);

#line 1540
        thread InstXform_0 _S378 = _S376;

#line 1540
        float3 _S379 = xformPoint_0(&_S378, _S377);

#line 1540
        float3 _S380 = vertexPos_0(i1_1, kernelContext_51);

#line 1540
        thread InstXform_0 _S381 = _S376;

#line 1540
        float3 _S382 = xformPoint_0(&_S381, _S380);

#line 1540
        float3 _S383 = vertexPos_0(i2_1, kernelContext_51);

#line 1540
        thread InstXform_0 _S384 = _S376;

#line 1540
        float3 _S385 = xformPoint_0(&_S384, _S383);

#line 1546
        float3 e1_1 = _S382 - _S379;
        float3 e2_1 = _S385 - _S379;
        float3 _S386 = cross(e1_1, e2_1);

#line 1548
        float3 nOut_0 = normalize(_S386);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;
        if(outside_1)
        {

#line 1551
            envCol_0 = nOut_0;

#line 1551
        }
        else
        {

#line 1551
            envCol_0 = - nOut_0;

#line 1551
        }

#line 1551
        float _S387 = hq_0->t_3;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S387) ;

#line 1554
        float b1_2;

#line 1554
        float b2_2;

#line 1560
        if(hq_0->hasBary_0)
        {

            float _S388 = hq_0->bary_2.y;

#line 1563
            b1_2 = hq_0->bary_2.x;

#line 1563
            b2_2 = _S388;

#line 1560
        }
        else
        {

#line 1567
            float3 e3_0 = hit_1 - _S379;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S389 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S390 = dot(e3_0, e1_1);

#line 1572
            float _S391 = dot(e3_0, e2_1);
            float _S392 = (d11_0 * _S391 - d12_0 * _S390) / _S389;

#line 1573
            b1_2 = (d22_0 * _S390 - d12_0 * _S391) / _S389;

#line 1573
            b2_2 = _S392;

#line 1560
        }

#line 1575
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1575
        uint lobeCls_0;

#line 1575
        float3 ns_2;

#line 1575
        float3 p_15;

#line 1575
        float3 n_12;

#line 1575
        float3 albedo_2;

        if(kernelContext_51->params_0[int(81)] != 0U)
        {

#line 1577
            float _S393 = opacityAt_0(_S374, _S375, float2(b1_2, b2_2), kernelContext_51);


            if(_S393 < 1.0f)
            {

#line 1580
                float _S394 = Rng_next_0(&rng_6);

#line 1580
                _S358 = _S394 >= _S393;

#line 1580
            }
            else
            {

#line 1580
                _S358 = false;

#line 1580
            }

#line 1580
            if(_S358)
            {
                uint miPass_0 = kernelContext_51->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_51->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1584
                    alive_0 = volDens_0 > 0.0f;

#line 1584
                }
                else
                {

#line 1584
                    alive_0 = false;

#line 1584
                }

#line 1584
                if(alive_0)
                {

#line 1584
                    alive_0 = outside_1;

#line 1584
                }
                else
                {

#line 1584
                    alive_0 = false;

#line 1584
                }

#line 1584
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_51->materials_0[miPass_0 + 28U], kernelContext_51->materials_0[miPass_0 + 29U], kernelContext_51->materials_0[miPass_0 + 30U]);
                    float3 _S395 = float3(1.0f) ;

#line 1587
                    float3 sigmaA_0 = ((_S395 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S396 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1588
                    k_6 = 0U;

#line 1588
                    ns_2 = _S396;

#line 1588
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1591
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1591
                            alive_0 = false;

#line 1591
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

#line 1600
                            bool _S397 = ((&wq_0)->next());

#line 1600
                            if(_S397)
                            {
                            }
                            else
                            {

#line 1600
                                break;
                            }

#line 1600
                        }
                        uint _S398 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1601
                        if(_S398 != 1U)
                        {

#line 1601
                            alive_0 = false;
                            break;
                        }

#line 1603
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S399 = ((&wq_0)->get_committed_instance_id());

#line 1605
                        uint _S400 = ((&wq_0)->get_committed_primitive_id());

#line 1605
                        float2 _S401 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1605
                        float _S402 = opacityAt_0(_S399, _S400, _S401, kernelContext_51);
                        if(_S402 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_1 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1609
                            ns_2 = wOrg_0;

#line 1609
                            wDist_0 = wDist_1;

#line 1591
                            continue;
                        }

#line 1591
                        alive_0 = true;

#line 1591
                        wDist_0 = wDist_1;

#line 1612
                        break;
                    }
                    if(alive_0)
                    {

#line 1614
                        p_15 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1614
                    }
                    else
                    {

#line 1614
                        p_15 = float3(0.0f) ;

#line 1614
                    }
                    if(hasEnv_0)
                    {

#line 1615
                        float3 _S403 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_51);

#line 1615
                        n_12 = _S403;

#line 1615
                    }
                    else
                    {

#line 1615
                        n_12 = _S368;

#line 1615
                    }

                    float3 _S404 = float3(0.0f) ;

#line 1617
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1618
                        if(lobeCls_0 < _S369)
                        {
                        }
                        else
                        {

#line 1618
                            albedo_2 = _S404;

#line 1618
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_51->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_51->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 7U])))));
                            float _S405 = sWi_0.y;

#line 1624
                            if(_S405 > 0.0f)
                            {

#line 1624
                                bool _S406 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_51);

#line 1624
                                _S358 = !_S406;

#line 1624
                            }
                            else
                            {

#line 1624
                                _S358 = false;

#line 1624
                            }

#line 1624
                            if(_S358)
                            {

#line 1624
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_51->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_51->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_51->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S405)) , _S404, float3(0.2800000011920929f) );

#line 1624
                            }
                            else
                            {

#line 1624
                                albedo_2 = _S404;

#line 1624
                            }

#line 1629
                            break;
                        }

#line 1618
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1618
                    }

#line 1618
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S395 - p_15) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2)), kernelContext_51);

#line 1634
                    if(!alive_0)
                    {

#line 1634
                        chan_1 = chan_2;

#line 1634
                        alive_0 = false;


                        break;
                    }

#line 1637
                    thr_1 = thr_1 * p_15;

#line 1584
                }

#line 1584
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1584
                chan_1 = chan_2;

#line 1584
                alive_0 = true;

#line 1642
                break;
            }

#line 1577
        }

#line 1645
        float3 _S407 = offsetRayT_0(hit_1, envCol_0, _S387);
        bool _S408 = depth_6 == 1U;

#line 1646
        if(_S408)
        {

#line 1646
            _S358 = st_2->gi_0;

#line 1646
        }
        else
        {

#line 1646
            _S358 = false;

#line 1646
        }

#line 1646
        if(_S358)
        {

            uint _S409 = restirBase_0(pixel_9, kernelContext_51->params_0[int(6)] & 1U);

#line 1649
            k_6 = 0U;
            for(;;)
            {

#line 1650
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1650
                    break;
                }
                *(kernelContext_51->restir_0+(_S409 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_51->restir_0+(_S409 + 19U + k_6)) = envCol_0[k_6];

#line 1650
                k_6 = k_6 + 1U;

#line 1650
            }

#line 1655
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((1U)));

#line 1646
        }

#line 1646
        float3 _S410 = vertexNormal_0(i0_2, kernelContext_51);

#line 1646
        float3 _S411 = vertexNormal_0(i1_1, kernelContext_51);

#line 1646
        float3 _S412 = vertexNormal_0(i2_1, kernelContext_51);

#line 1646
        float3 _S413 = float3(b0_1) ;

#line 1663
        float3 nsObj_1 = _S413 * _S410 + float3(b1_2)  * _S411 + float3(b2_2)  * _S412;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1665
            thread InstXform_0 _S414 = _S376;

#line 1665
            NormalXform_0 _S415 = makeNormalXform_0(&_S414);

#line 1665
            thread NormalXform_0 _S416 = _S415;

#line 1665
            float3 _S417 = xformNormal_0(&_S416, _S410);

#line 1665
            thread NormalXform_0 _S418 = _S415;

#line 1665
            float3 _S419 = xformNormal_0(&_S418, _S411);

#line 1665
            thread NormalXform_0 _S420 = _S415;

#line 1665
            float3 _S421 = xformNormal_0(&_S420, _S412);

#line 1671
            float3 ns_3 = normalize(_S413 * _S417 + float3(b1_2)  * _S419 + float3(b2_2)  * _S421);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1672
                ns_2 = - ns_3;

#line 1672
            }
            else
            {

#line 1672
                ns_2 = ns_3;

#line 1672
            }

#line 1672
            p_15 = offsetRayT_0(shadingPointOffset_0(hit_1, _S379, _S382, _S385, _S417, _S419, _S421, b1_2, b2_2, envCol_0), envCol_0, _S387);

#line 1665
        }
        else
        {

#line 1665
            ns_2 = nOut_0;

#line 1665
            p_15 = _S407;

#line 1665
        }

#line 1677
        if(outside_1)
        {

#line 1677
            n_12 = ns_2;

#line 1677
        }
        else
        {

#line 1677
            n_12 = - ns_2;

#line 1677
        }


        uint _S422 = inst_5 + 2U;

#line 1680
        uint mi_2 = kernelContext_51->instances_0[_S422] * 32U;
        float3 albedo_3 = float3(kernelContext_51->materials_0[mi_2], kernelContext_51->materials_0[mi_2 + 1U], kernelContext_51->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_51->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_51->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_51->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_51->materials_0[mi_2 + 13U]);
        float2 _S423 = float2(1.0f) ;
        float3 _S424 = float3(1.0f) ;

#line 1688
        bool _S425;

#line 1688
        float3 texEmission_0;

#line 1688
        float3 n_13;

#line 1688
        float3 n_14;

#line 1688
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            uint _S426 = 2U * i0_2;

#line 1691
            float2 uv0_2 = float2(kernelContext_51->uvs_0[_S426], kernelContext_51->uvs_0[_S426 + 1U]);
            uint _S427 = 2U * i1_1;
            uint _S428 = 2U * i2_1;
            float2 _S429 = float2(kernelContext_51->uvs_0[_S427], kernelContext_51->uvs_0[_S427 + 1U]) - uv0_2;

#line 1694
            float2 _S430 = float2(kernelContext_51->uvs_0[_S428], kernelContext_51->uvs_0[_S428 + 1U]) - uv0_2;

#line 1694
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S429 + float2(b2_2)  * _S430;


            float _S431 = _S429.x;

#line 1697
            float _S432 = _S430.y;

#line 1697
            float _S433 = _S431 * _S432;

#line 1697
            float _S434 = _S429.y;

#line 1697
            float _S435 = _S430.x;

#line 1697
            float uvPerWorld_0 = sqrt(abs(_S433 - _S434 * _S435) / max(length(_S386), 9.99999968265522539e-21f));
            float _S436 = st_2->pathLen_0;

#line 1698
            float _S437 = pf_0(27U, kernelContext_51);

#line 1698
            float footprint_1 = _S436 * _S437 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1699
                float3 _S438 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1699
                albedo_2 = albedo_3 * _S438;

#line 1699
            }
            else
            {

#line 1699
                albedo_2 = albedo_3;

#line 1699
            }

            if(texMR_0 > 0U)
            {

#line 1701
                float3 _S439 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1701
                texRM_0 = _S439.yz;

#line 1701
            }
            else
            {

#line 1701
                texRM_0 = _S423;

#line 1701
            }

            if(texEm_0 > 0U)
            {

#line 1703
                float3 _S440 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_51);

#line 1703
                texEmission_0 = _S440;

#line 1703
            }
            else
            {

#line 1703
                texEmission_0 = _S424;

#line 1703
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S433 - _S435 * _S434;

#line 1708
                float3 _S441 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S432)  - e2_1 * float3(_S434) ) / _S441;
                float3 dPdv_1 = (e2_1 * float3(_S431)  - e1_1 * float3(_S435) ) / _S441;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1712
                    _S425 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1712
                }
                else
                {

#line 1712
                    _S425 = false;

#line 1712
                }

#line 1712
                if(_S425)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1716
                        n_13 = - bt_2;

#line 1716
                    }
                    else
                    {

#line 1716
                        n_13 = bt_2;

#line 1716
                    }

#line 1716
                    float3 _S442 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_51);

                    float3 nt_1 = _S442 * float3(2.0f)  - float3(1.0f) ;
                    uint _S443 = mi_2 + 14U;

#line 1719
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_51->materials_0[_S443]))  * tg_3 + float3((nt_1.y * kernelContext_51->materials_0[_S443]))  * n_13 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1720
                        n_14 = ns_4;

#line 1720
                    }
                    else
                    {

#line 1720
                        n_14 = - ns_4;

#line 1720
                    }

#line 1720
                    n_13 = n_14;

#line 1712
                }
                else
                {

#line 1712
                    n_13 = n_12;

#line 1712
                }

#line 1705
            }
            else
            {

#line 1705
                n_13 = n_12;

#line 1705
            }

#line 1689
        }
        else
        {

#line 1689
            n_13 = n_12;

#line 1689
            texEmission_0 = _S424;

#line 1689
            texRM_0 = _S423;

#line 1689
            albedo_2 = albedo_3;

#line 1689
        }

#line 1726
        float woN_0 = dot(n_13, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1727
            n_14 = normalize(n_13 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1727
        }
        else
        {

#line 1727
            n_14 = n_13;

#line 1727
        }


        float3 _S444 = float3(kernelContext_51->materials_0[mi_2 + 3U], kernelContext_51->materials_0[mi_2 + 4U], kernelContext_51->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1732
            uint _S445 = emitMask_0(_S374, kernelContext_51);

#line 1732
            uint _S446 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_51);

#line 1732
            _S425 = (_S445 & _S446) == 0U;

#line 1732
        }
        else
        {

#line 1732
            _S425 = false;

#line 1732
        }

#line 1732
        float3 le_1;

#line 1732
        if(_S425)
        {

#line 1732
            le_1 = float3(0.0f) ;

#line 1732
        }
        else
        {

#line 1732
            le_1 = _S444;

#line 1732
        }

#line 1732
        float3 _S447 = float3(0.0f) ;

#line 1732
        bool _S448;

#line 1732
        bool _S449;

        if(any(le_1 > _S447))
        {

            uint eb_0 = kernelContext_51->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1738
                _S448 = eb_0 != 0U;

#line 1738
            }
            else
            {

#line 1738
                _S448 = false;

#line 1738
            }

#line 1738
            if(_S448)
            {
                uint e_2 = (eb_0 - 1U + _S375) * 16U;
                float _S450 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1742
                    _S449 = _S408;

#line 1742
                }
                else
                {

#line 1742
                    _S449 = false;

#line 1742
                }

#line 1742
                if(_S449)
                {

#line 1742
                    wB_0 = 1.0f;

#line 1742
                }
                else
                {

#line 1742
                    wB_0 = 1.0f - wDist_0;

#line 1742
                }

#line 1742
                float pl_1 = wB_0 * kernelContext_51->emitters_0[e_2 + 13U] * _S387 * _S387 / (kernelContext_51->emitters_0[e_2 + 12U] * _S450);

#line 1742
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1738
            }
            else
            {

#line 1738
                wB_0 = 1.0f;

#line 1738
            }

#line 1745
            float3 _S451 = thr_1 * le_1 * float3(wB_0) ;

#line 1745
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S451, kernelContext_51);
            if(_S408)
            {

#line 1746
                _S449 = st_2->gi_0;

#line 1746
            }
            else
            {

#line 1746
                _S449 = false;

#line 1746
            }

#line 1746
            if(_S449)
            {


                uint _S452 = restirScratch_0(pixel_9) + 18U;

#line 1750
                k_6 = 0U;
                for(;;)
                {

#line 1751
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1751
                        break;
                    }

#line 1752
                    float device* _S453 = kernelContext_51->restir_0+(_S452 + k_6);

#line 1752
                    *_S453 = *_S453 + _S451[k_6];

#line 1751
                    k_6 = k_6 + 1U;

#line 1751
                }

#line 1746
            }

#line 1734
        }

#line 1755
        float metallic_1 = kernelContext_51->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_51->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_51->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_51->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_51->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1760
            _S448 = transmission_2 > 0.0f;

#line 1760
        }
        else
        {

#line 1760
            _S448 = false;

#line 1760
        }

#line 1760
        float eta_2;

#line 1760
        float sss_0;

#line 1760
        float3 thr_2;

#line 1760
        if(_S448)
        {


            if(chan_2 < int(0))
            {
                float _S454 = Rng_next_0(&rng_6);

#line 1766
                int _S455 = min(int(_S454 * 3.0f), int(2));
                if(_S455 == int(0))
                {

#line 1767
                    wB_0 = 1.0f;

#line 1767
                }
                else
                {

#line 1767
                    wB_0 = 0.0f;

#line 1767
                }

#line 1767
                if(_S455 == int(1))
                {

#line 1767
                    eta_2 = 1.0f;

#line 1767
                }
                else
                {

#line 1767
                    eta_2 = 0.0f;

#line 1767
                }

#line 1767
                if(_S455 == int(2))
                {

#line 1767
                    sss_0 = 1.0f;

#line 1767
                }
                else
                {

#line 1767
                    sss_0 = 0.0f;

#line 1767
                }

#line 1767
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1767
                chan_1 = _S455;

#line 1767
                thr_2 = thr_3;

#line 1764
            }
            else
            {

#line 1764
                chan_1 = chan_2;

#line 1764
                thr_2 = thr_1;

#line 1764
            }

#line 1764
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1760
        }
        else
        {

#line 1760
            wB_0 = ior_2;

#line 1760
            chan_1 = chan_2;

#line 1760
            thr_2 = thr_1;

#line 1760
        }

#line 1773
        if(_S408)
        {

#line 1773
            _S449 = st_2->gi_0;

#line 1773
        }
        else
        {

#line 1773
            _S449 = false;

#line 1773
        }

#line 1773
        bool _S456;

#line 1773
        if(_S449)
        {

#line 1773
            _S456 = transmission_2 > 0.0f;

#line 1773
        }
        else
        {

#line 1773
            _S456 = false;

#line 1773
        }

#line 1773
        if(_S456)
        {

#line 1774
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((0U)));

#line 1773
        }

        float _S457 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1776
            eta_2 = wB_0;

#line 1776
        }
        else
        {

#line 1776
            eta_2 = 1.0f / wB_0;

#line 1776
        }

        if(sssCompiled_0)
        {

#line 1778
            sss_0 = kernelContext_51->materials_0[mi_2 + 24U];

#line 1778
        }
        else
        {

#line 1778
            sss_0 = 0.0f;

#line 1778
        }

#line 1778
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1779
            sssRad_1 = float3(kernelContext_51->materials_0[mi_2 + 25U], kernelContext_51->materials_0[mi_2 + 26U], kernelContext_51->materials_0[mi_2 + 27U]);

#line 1779
        }
        else
        {

#line 1779
            sssRad_1 = float3(0.0f) ;

#line 1779
        }
        float _S458 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1780
        bool _S459;
        if(sssCompiled_0)
        {

#line 1781
            _S459 = outside_1;

#line 1781
        }
        else
        {

#line 1781
            _S459 = false;

#line 1781
        }

#line 1781
        bool _S460;

#line 1781
        if(_S459)
        {

#line 1781
            _S460 = sss_0 > 0.0010000000474974513f;

#line 1781
        }
        else
        {

#line 1781
            _S460 = false;

#line 1781
        }

#line 1781
        bool _S461;

#line 1781
        if(_S460)
        {

#line 1781
            _S461 = _S458 > 9.9999997473787516e-06f;

#line 1781
        }
        else
        {

#line 1781
            _S461 = false;

#line 1781
        }

#line 1781
        bool _S462;

#line 1781
        if(_S461)
        {

#line 1781
            _S462 = metallic_1 < 0.99900001287460327f;

#line 1781
        }
        else
        {

#line 1781
            _S462 = false;

#line 1781
        }

#line 1781
        bool useRwSss_0;

#line 1781
        if(_S462)
        {

#line 1781
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1781
        }
        else
        {

#line 1781
            useRwSss_0 = false;

#line 1781
        }

#line 1781
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1782
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1782
        }
        else
        {

#line 1782
            sssEff_0 = 0.0f;

#line 1782
        }

        thread float3 T_2;

#line 1784
        thread float3 B_2;
        basis_0(n_14, &T_2, &B_2);
        float _S463 = max(dot(wo_1, n_14), 9.9999997473787516e-05f);

#line 1786
        float3 woL_7 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S463);
        float fSel_1 = fresnelDielectric_0(_S463, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S457;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;

#line 1795
        bool _S464;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1796
            _S464 = transmission_2 < 1.0f;

#line 1796
        }
        else
        {

#line 1796
            _S464 = false;

#line 1796
        }

#line 1796
        float _S465;
        if(_S464)
        {

#line 1797
            float _S466 = ggxAlbedo_0(_S463, _S457, kernelContext_51);

#line 1797
            _S465 = fSel_1 * _S466;

#line 1797
        }
        else
        {

#line 1797
            _S465 = fSel_1;

#line 1797
        }

#line 1796
        (&surf_3)->fSelEval_0 = _S465;

#line 1801
        (&surf_3)->tComp_0 = 1.0f;

#line 1801
        bool _S467;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1802
            _S467 = transmission_2 > 0.0f;

#line 1802
        }
        else
        {

#line 1802
            _S467 = false;

#line 1802
        }

#line 1802
        bool _S468;

#line 1802
        if(_S467)
        {

#line 1802
            _S468 = rough_1 > 0.0f;

#line 1802
        }
        else
        {

#line 1802
            _S468 = false;

#line 1802
        }

#line 1802
        if(_S468)
        {

#line 1802
            float _S469 = dielectricAlbedo_0(_S463, rough_1, wB_0, outside_1, kernelContext_51);
            (&surf_3)->tComp_0 = 1.0f / max(_S469, 0.10000000149011612f);

#line 1802
        }

#line 1802
        float _S470;


        if(outside_1)
        {

#line 1805
            _S470 = kernelContext_51->materials_0[mi_2 + 15U];

#line 1805
        }
        else
        {

#line 1805
            _S470 = 0.0f;

#line 1805
        }

#line 1805
        (&surf_3)->coat_0 = _S470;
        uint _S471 = mi_2 + 16U;

#line 1806
        (&surf_3)->coatAlpha_0 = max(kernelContext_51->materials_0[_S471] * kernelContext_51->materials_0[_S471], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S463, 1.5f);
        (&surf_3)->coatP_0 = _S470 * coatF_0;

#line 1808
        bool _S472;
        if(kernelContext_51->params_0[int(29)] != 0U)
        {

#line 1809
            _S472 = ((&surf_3)->coat_0) > 0.0f;

#line 1809
        }
        else
        {

#line 1809
            _S472 = false;

#line 1809
        }

#line 1809
        float _S473;
        if(_S472)
        {

#line 1810
            float _S474 = ggxAlbedo_0(_S463, (&surf_3)->coatAlpha_0, kernelContext_51);

#line 1810
            _S473 = (&surf_3)->coatP_0 * _S474;

#line 1810
        }
        else
        {

#line 1810
            _S473 = (&surf_3)->coatP_0;

#line 1810
        }

#line 1809
        (&surf_3)->coatAtten_0 = _S473;

#line 1809
        float3 _S475;


        if(outside_1)
        {

#line 1812
            _S475 = float3(kernelContext_51->materials_0[mi_2 + 18U], kernelContext_51->materials_0[mi_2 + 19U], kernelContext_51->materials_0[mi_2 + 20U]);

#line 1812
        }
        else
        {

#line 1812
            _S475 = float3(0.0f) ;

#line 1812
        }

#line 1812
        (&surf_3)->sheenColor_0 = _S475;
        float _S476 = max(_S475.x, max(_S475.y, _S475.z));
        float _S477 = max(kernelContext_51->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S477 * _S477;

#line 1815
        float _S478;
        if(_S476 > 0.0f)
        {

#line 1816
            float _S479 = sheenAlbedo_0(_S463, _S477, kernelContext_51);

#line 1816
            _S478 = _S476 * _S479;

#line 1816
        }
        else
        {

#line 1816
            _S478 = 0.0f;

#line 1816
        }

#line 1816
        (&surf_3)->sheenP_0 = _S478;

#line 1816
        bool _S480;

#line 1823
        if(sssCompiled_0)
        {

#line 1823
            _S480 = sssEff_0 > 0.0f;

#line 1823
        }
        else
        {

#line 1823
            _S480 = false;

#line 1823
        }

#line 1823
        float metallic_2;

#line 1823
        float transmission_3;

#line 1823
        float diffSurfaceShare_0;

#line 1823
        float neeSurfaceScale_0;

#line 1823
        float fSel_2;

#line 1823
        float pSssBranch_0;

#line 1823
        float3 p_16;

#line 1823
        float3 n_15;

#line 1823
        float3 woL_8;

#line 1823
        float3 ng_2;

#line 1823
        float3 hit_2;

#line 1823
        float3 thr_4;

#line 1823
        float3 albedo_4;

#line 1823
        if(_S480)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S481 = Rng_next_0(&rng_6);

#line 1827
            if(_S481 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1829
                thread float3 ngExit_1;

#line 1829
                thread float3 nExit_1;

#line 1829
                thread float3 rwThr_1;

#line 1829
                bool _S482 = randomWalkSss_0(_S374, hit_1, envCol_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_51);
                if(!_S482)
                {

#line 1830
                    alive_0 = false;

#line 1830
                    thr_1 = thr_2;
                    break;
                }


                float3 _S483 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S484 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1843
                (&surf_3)->albedo_1 = _S424;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = float3(0.0f) ;

#line 1852
                metallic_2 = 0.0f;

#line 1852
                transmission_3 = 0.0f;

#line 1852
                p_16 = _S483;

#line 1852
                n_15 = nExit_1;

#line 1852
                woL_8 = _S484;

#line 1852
                diffSurfaceShare_0 = 1.0f;

#line 1852
                neeSurfaceScale_0 = 1.0f;

#line 1852
                ng_2 = ngExit_1;

#line 1852
                hit_2 = pExit_1;

#line 1852
                fSel_2 = 0.0f;

#line 1852
                pSssBranch_0 = 0.0f;

#line 1852
                thr_4 = thr_5;

#line 1852
                albedo_4 = _S424;

#line 1827
            }
            else
            {

#line 1857
                float _S485 = 1.0f - sssEff_0;
                float _S486 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1858
                metallic_2 = metallic_1;

#line 1858
                transmission_3 = transmission_2;

#line 1858
                p_16 = p_15;

#line 1858
                n_15 = n_14;

#line 1858
                woL_8 = woL_7;

#line 1858
                diffSurfaceShare_0 = _S485;

#line 1858
                neeSurfaceScale_0 = _S486;

#line 1858
                ng_2 = envCol_0;

#line 1858
                hit_2 = hit_1;

#line 1858
                fSel_2 = fSel_1;

#line 1858
                pSssBranch_0 = pSssBranch_1;

#line 1858
                thr_4 = thr_2;

#line 1858
                albedo_4 = albedo_2;

#line 1827
            }

#line 1823
        }
        else
        {

#line 1823
            metallic_2 = metallic_1;

#line 1823
            transmission_3 = transmission_2;

#line 1823
            p_16 = p_15;

#line 1823
            n_15 = n_14;

#line 1823
            woL_8 = woL_7;

#line 1823
            diffSurfaceShare_0 = 1.0f;

#line 1823
            neeSurfaceScale_0 = 1.0f;

#line 1823
            ng_2 = envCol_0;

#line 1823
            hit_2 = hit_1;

#line 1823
            fSel_2 = fSel_1;

#line 1823
            pSssBranch_0 = 0.0f;

#line 1823
            thr_4 = thr_2;

#line 1823
            albedo_4 = albedo_2;

#line 1823
        }

#line 1823
        bool _S487;

#line 1864
        if(nrcCompiled_0)
        {

#line 1864
            _S487 = kernelContext_51->params_0[int(44)] != 0U;

#line 1864
        }
        else
        {

#line 1864
            _S487 = false;

#line 1864
        }

#line 1864
        bool _S488;

#line 1864
        if(_S487)
        {

#line 1864
            _S488 = _S408;

#line 1864
        }
        else
        {

#line 1864
            _S488 = false;

#line 1864
        }

#line 1864
        bool _S489;

#line 1864
        if(_S488)
        {

#line 1864
            _S489 = cls_4 == 0U;

#line 1864
        }
        else
        {

#line 1864
            _S489 = false;

#line 1864
        }

#line 1864
        bool _S490;

#line 1864
        if(_S489)
        {

#line 1864
            _S490 = !st_2->gi_0;

#line 1864
        }
        else
        {

#line 1864
            _S490 = false;

#line 1864
        }

#line 1864
        bool _S491;

#line 1864
        if(_S490)
        {

#line 1864
            bool _S492 = nrcFallback_0(pixel_9, kernelContext_51);

#line 1864
            _S491 = !_S492;

#line 1864
        }
        else
        {

#line 1864
            _S491 = false;

#line 1864
        }

#line 1864
        bool _S493;
        if(_S491)
        {

#line 1865
            _S493 = metallic_2 == 0.0f;

#line 1865
        }
        else
        {

#line 1865
            _S493 = false;

#line 1865
        }

#line 1865
        bool _S494;

#line 1865
        if(_S493)
        {

#line 1865
            _S494 = transmission_3 == 0.0f;

#line 1865
        }
        else
        {

#line 1865
            _S494 = false;

#line 1865
        }

#line 1865
        bool _S495;

#line 1865
        if(_S494)
        {

#line 1865
            _S495 = ((&surf_3)->coat_0) == 0.0f;

#line 1865
        }
        else
        {

#line 1865
            _S495 = false;

#line 1865
        }

#line 1865
        bool _S496;

#line 1865
        if(_S495)
        {

#line 1865
            _S496 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1865
        }
        else
        {

#line 1865
            _S496 = false;

#line 1865
        }

#line 1865
        bool nrcCut_0;

#line 1865
        if(_S496)
        {

#line 1865
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 1865
        }
        else
        {

#line 1865
            nrcCut_0 = false;

#line 1865
        }

#line 1865
        k_6 = 0U;



        for(;;)
        {

#line 1869
            if(k_6 < _S369)
            {
            }
            else
            {

#line 1869
                break;
            }
            uint o_6 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_51->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_51->lights_0[o_6 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_51->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 7U]))));

            bool virt_0 = kernelContext_51->lights_0[o_6] == 3U;
            if(virt_0)
            {

#line 1876
                if(alive_0)
                {

#line 1876
                    _S359 = depth_6 == 0U;

#line 1876
                }
                else
                {

#line 1876
                    _S359 = false;

#line 1876
                }

#line 1876
                _S359 = !_S359;

#line 1876
            }
            else
            {

#line 1876
                _S359 = false;

#line 1876
            }

#line 1876
            if(_S359)
            {

#line 1877
                k_6 = k_6 + 1U;

#line 1869
                continue;
            }

#line 1879
            uint _S497 = kernelContext_51->lights_0[o_6 + 14U];

#line 1879
            uint _S498 = recvMask_0(_S374, kernelContext_51);

#line 1879
            if((_S497 & _S498) == 0U)
            {

#line 1880
                k_6 = k_6 + 1U;

#line 1869
                continue;
            }

#line 1884
            if(kernelContext_51->lights_0[o_6] == 1U)
            {

#line 1884
                _S360 = true;

#line 1884
            }
            else
            {

#line 1884
                _S360 = virt_0;

#line 1884
            }

#line 1884
            if(_S360)
            {

#line 1884
                wi_6 = - normalize(vec_0);

#line 1884
                dist_4 = 1.00000001504746622e+30f;

#line 1884
                li_0 = col_0;

#line 1884
            }
            else
            {

#line 1892
                float3 toL_1 = vec_0 - p_16;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S499 = o_6 + 15U;

#line 1897
                if(kernelContext_51->lights_0[_S499] != 0U)
                {

#line 1897
                    float _S500 = iesFactor_0(kernelContext_51->lights_0[_S499] - 1U, - wi_7, kernelContext_51);

#line 1897
                    wi_6 = li_1 * float3(_S500) ;

#line 1897
                }
                else
                {

#line 1897
                    wi_6 = li_1;

#line 1897
                }

                if(kernelContext_51->lights_0[o_6] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_51->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_51->lights_0[o_6 + 10U])))), - wi_7) * (as_type<float>((kernelContext_51->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_51->lights_0[o_6 + 12U]))));

#line 1902
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1899
                }
                else
                {

#line 1899
                    li_0 = wi_6;

#line 1899
                }

#line 1899
                wi_6 = wi_7;

#line 1899
                dist_4 = dist_5;

#line 1884
            }

#line 1906
            float c_12 = dot(n_15, wi_6);
            if(c_12 > 0.0f)
            {

#line 1907
                bool _S501 = occluded_0(p_16, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_51);


                if(alive_0)
                {

#line 1910
                    track_0 = depth_6 == 0U;

#line 1910
                }
                else
                {

#line 1910
                    track_0 = false;

#line 1910
                }
                bool _S502 = !_S501;

#line 1911
                if(_S502)
                {

#line 1911
                    chooseEnv_0 = true;

#line 1911
                }
                else
                {

#line 1911
                    chooseEnv_0 = track_0;

#line 1911
                }

#line 1911
                if(chooseEnv_0)
                {
                    float3 _S503 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1913
                    thread Surface_0 _S504 = surf_3;

#line 1913
                    Lobes_0 _S505 = evalLobes_0(&_S504, woL_8, _S503, kernelContext_51);

#line 1913
                    thread Lobes_0 l_4 = _S505;
                    float3 _S506 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1914
                    (&l_4)->diffuse_0 = _S506;
                    float3 cd_1 = thr_4 * _S506 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S502)
                    {

#line 1917
                        _S361 = !virt_0;

#line 1917
                    }
                    else
                    {

#line 1917
                        _S361 = false;

#line 1917
                    }

#line 1917
                    if(_S361)
                    {

#line 1917
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_1, cd_1, cs_1, kernelContext_51);

#line 1917
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1921
                            vv_0 = 0.0f;

#line 1921
                        }
                        else
                        {

#line 1921
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1921
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S501)
                        {

#line 1923
                            us_0 = 0.0f;

#line 1923
                        }
                        else
                        {

#line 1923
                            us_0 = vv_0;

#line 1923
                        }

#line 1923
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S507 = kernelContext_51->lights_0[o_6 + 13U];

#line 1924
                        float3 _S508 = float3(c_12) ;

#line 1924
                        float3 _S509 = cd_1 / _S508;

#line 1924
                        float3 _S510 = cs_1 / _S508;

#line 1924
                        if(_S501)
                        {

#line 1924
                            _S363 = 0.0f;

#line 1924
                        }
                        else
                        {

#line 1924
                            _S363 = 1.0f;

#line 1924
                        }

#line 1924
                        if(_S501)
                        {

#line 1924
                            _S364 = 0.0f;

#line 1924
                        }
                        else
                        {

#line 1924
                            _S364 = c_12;

#line 1924
                        }

#line 1924
                        addSlot_0(pixel_9, _S507, _S509, _S510, wi_6, _S363, _S364, kernelContext_51);

#line 1919
                    }

#line 1911
                }

#line 1907
            }
            else
            {

#line 1928
                if(!virt_0)
                {

#line 1928
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 1928
                }
                else
                {

#line 1928
                    chooseEnv_0 = false;

#line 1928
                }

#line 1928
                if(chooseEnv_0)
                {

#line 1928
                    _S361 = metallic_2 < 1.0f;

#line 1928
                }
                else
                {

#line 1928
                    _S361 = false;

#line 1928
                }

#line 1928
                if(_S361)
                {

#line 1928
                    _S362 = _S457 >= 0.0020000000949949026f;

#line 1928
                }
                else
                {

#line 1928
                    _S362 = false;

#line 1928
                }

#line 1928
                if(_S362)
                {

#line 1928
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 1928
                }
                else
                {

#line 1928
                    suits_0 = false;

#line 1928
                }

#line 1928
                if(suits_0)
                {

#line 1928
                    bool _S511 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S387), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_51);


                    if(!_S511)
                    {
                        float3 _S512 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1933
                        thread Surface_0 _S513 = surf_3;

#line 1933
                        float3 _S514 = evalTransmissive_0(&_S513, woL_8, _S512);
                        float3 ct_0 = thr_4 * _S514 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S447))
                        {

#line 1936
                            if(depth_6 == 0U)
                            {

#line 1936
                                lobeCls_0 = 2U;

#line 1936
                            }
                            else
                            {

#line 1936
                                lobeCls_0 = cls_4;

#line 1936
                            }

#line 1936
                            Parts_add_0(&st_2->parts_0, depth_6, lobeCls_0, ct_0, kernelContext_51);

#line 1935
                        }

#line 1931
                    }

#line 1928
                }

#line 1907
            }

#line 1869
            k_6 = k_6 + 1U;

#line 1869
        }

#line 1944
        uint _S515 = _S374 + 1U;

#line 1944
        uint objMat_4 = packObjMat_0(_S515, kernelContext_51->instances_0[_S422] + 1U);

#line 1944
        float _S516 = pf_0(11U, kernelContext_51);

#line 1944
        float _S517 = pf_0(15U, kernelContext_51);

#line 1944
        float _S518 = pf_0(19U, kernelContext_51);
        float3 camOrg_0 = float3(_S516, _S517, _S518);

#line 1945
        float _S519 = pf_0(10U, kernelContext_51);

#line 1945
        float _S520 = pf_0(14U, kernelContext_51);

#line 1945
        float _S521 = pf_0(18U, kernelContext_51);

        float _S522 = max(dot(p_16 - camOrg_0, - float3(_S519, _S520, _S521)), 0.0f);
        if(restirCompiled_0)
        {

#line 1948
            _S359 = depth_6 == 0U;

#line 1948
        }
        else
        {

#line 1948
            _S359 = false;

#line 1948
        }

#line 1948
        if(_S359)
        {

#line 1948
            _S360 = kernelContext_51->params_0[int(36)] != 0U;

#line 1948
        }
        else
        {

#line 1948
            _S360 = false;

#line 1948
        }

#line 1948
        bool _S523;

#line 1948
        bool reDI_0;

#line 1948
        bool refracted_0;

#line 1948
        if(_S360)
        {

#line 1948
            float _S524 = pf_0(3U, kernelContext_51);

            if(_S524 == 0.0f)
            {

#line 1950
                chooseEnv_0 = transmission_3 == 0.0f;

#line 1950
            }
            else
            {

#line 1950
                chooseEnv_0 = false;

#line 1950
            }

#line 1950
            if(chooseEnv_0)
            {

#line 1950
                _S361 = sssEff_0 <= 0.0099999997764825821f;

#line 1950
            }
            else
            {

#line 1950
                _S361 = false;

#line 1950
            }

#line 1950
            if(_S361)
            {

#line 1950
                _S362 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1950
            }
            else
            {

#line 1950
                _S362 = false;

#line 1950
            }
            if(_S362)
            {

#line 1951
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1951
                    suits_0 = true;

#line 1951
                }
                else
                {

#line 1951
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1951
                }

#line 1951
            }
            else
            {

#line 1951
                suits_0 = false;

#line 1951
            }
            if(suits_0)
            {

#line 1952
                _S523 = (kernelContext_51->params_0[int(36)] & 1U) != 0U;

#line 1952
            }
            else
            {

#line 1952
                _S523 = false;

#line 1952
            }

#line 1952
            if(_S523)
            {

#line 1952
                reDI_0 = emitterCount_0 > 0U;

#line 1952
            }
            else
            {

#line 1952
                reDI_0 = false;

#line 1952
            }

            if(suits_0)
            {

#line 1954
                track_0 = (kernelContext_51->params_0[int(36)] & 2U) != 0U;

#line 1954
            }
            else
            {

#line 1954
                track_0 = false;

#line 1954
            }

#line 1954
            if(track_0)
            {

#line 1954
                refracted_0 = !alive_0;

#line 1954
            }
            else
            {

#line 1954
                refracted_0 = false;

#line 1954
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = refracted_0;
            if(suits_0)
            {

#line 1957
                restirGbuffer_0(pixel_9, p_16, n_15, _S522, (&surf_3)->alpha_3, objMat_4, kernelContext_51);


                if(refracted_0)
                {

#line 1960
                    thread Surface_0 _S525 = surf_3;

#line 1960
                    restirGIPrepare_0(pixel_9, objMat_4, p_16, n_15, _S522, &_S525, T_2, B_2, woL_8, &rng_6, kernelContext_51);

#line 1960
                }

#line 1957
            }
            else
            {

#line 1957
                restirClear_0(pixel_9, kernelContext_51);

#line 1957
            }

#line 1948
        }
        else
        {

#line 1948
            reDI_0 = false;

#line 1948
        }

#line 1966
        if(reDI_0)
        {

#line 1966
            uint _S526 = recvMask_0(_S374, kernelContext_51);

#line 1966
            thread Surface_0 _S527 = surf_3;

#line 1966
            RestirPick_0 _S528 = restirDI_0(pixel_9, _S526, objMat_4, p_16, n_15, _S522, &_S527, T_2, B_2, woL_8, &rng_6, kernelContext_51);


            if(_S528.valid_0)
            {


                uint _S529 = _S528.e_1 - 1U;

#line 1973
                uint _S530 = recvMask_0(_S374, kernelContext_51);

#line 1971
                thread float3 wi_8;

#line 1971
                thread float3 g_4;
                thread float dist_6;

#line 1972
                thread float cosi_5;

#line 1972
                thread float plsa_5;

#line 1972
                bool _S531 = restirLight_0(_S529, _S530, _S528.x_6, p_16, n_15, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_51);


                bool _S532 = !_S528.occ_0;

#line 1975
                if(_S532)
                {

#line 1975
                    chooseEnv_0 = true;

#line 1975
                }
                else
                {

#line 1975
                    chooseEnv_0 = alive_0;

#line 1975
                }

#line 1975
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1977
                    thread Surface_0 _S533 = surf_3;

#line 1977
                    float _S534 = restirMis_0(&_S533, woL_8, wiL_7, plsa_5);

#line 1977
                    thread Surface_0 _S535 = surf_3;

#line 1977
                    Lobes_0 _S536 = evalLobes_0(&_S535, woL_8, wiL_7, kernelContext_51);

#line 1977
                    float3 _S537 = float3((_S534 * _S528.W_0)) ;


                    float3 cd_2 = thr_4 * _S536.diffuse_0 * g_4 * _S537;
                    float3 cs_2 = thr_4 * _S536.specular_1 * g_4 * _S537;
                    if(_S532)
                    {

#line 1982
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_51);

#line 1982
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S528.occ_0)
                        {

#line 1988
                            dist_4 = 0.0f;

#line 1988
                        }
                        else
                        {

#line 1988
                            dist_4 = vv_1;

#line 1988
                        }

#line 1988
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S538 = cd_2 / float3(cosi_5) ;

#line 1989
                        float3 _S539 = cs_2 / float3(cosi_5) ;

#line 1989
                        float3 _S540 = wi_8;

#line 1989
                        if(_S528.occ_0)
                        {

#line 1989
                            vv_0 = 0.0f;

#line 1989
                        }
                        else
                        {

#line 1989
                            vv_0 = 1.0f;

#line 1989
                        }

#line 1989
                        if(_S528.occ_0)
                        {

#line 1989
                            us_0 = 0.0f;

#line 1989
                        }
                        else
                        {

#line 1989
                            us_0 = cosi_5;

#line 1989
                        }

#line 1989
                        addSlot_0(pixel_9, 3U, _S538, _S539, _S540, vv_0, us_0, kernelContext_51);

#line 1984
                    }

#line 1975
                }

#line 1969
            }

#line 1966
        }

#line 1996
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 1997
            if(hasEnv_0)
            {

#line 1997
                dist_4 = 1.0f;

#line 1997
            }
            else
            {

#line 1997
                dist_4 = 0.0f;

#line 1997
            }

#line 1997
        }
        else
        {

#line 1997
            dist_4 = wDist_0;

#line 1997
        }
        if(hasEnv_0)
        {

#line 1998
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1998
        }
        else
        {

#line 1998
            chooseEnv_0 = false;

#line 1998
        }
        uint qmcPixelSeed_0 = pixel_9 ^ (kernelContext_51->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2000
            _S361 = !chooseEnv_0;

#line 2000
        }
        else
        {

#line 2000
            _S361 = false;

#line 2000
        }

#line 2000
        if(_S361)
        {

#line 2000
            _S362 = !reDI_0;

#line 2000
        }
        else
        {

#line 2000
            _S362 = false;

#line 2000
        }

#line 2000
        float2 qLobe_0;

#line 2000
        if(_S362)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_6 < 2U)
            {

#line 2004
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2004
            }
            else
            {

#line 2005
                float _S541 = Rng_next_0(&rng_6);

#line 2005
                float _S542 = Rng_next_0(&rng_6);

#line 2005
                qLobe_0 = float2(_S541, _S542);

#line 2004
            }


            float ub_1 = qLobe_0.y;

            uint e_3 = sampleAlias_0(kernelContext_51->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_8 = float3(kernelContext_51->emitters_0[e_3], kernelContext_51->emitters_0[e_3 + 1U], kernelContext_51->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_51->emitters_0[e_3 + 3U], kernelContext_51->emitters_0[e_3 + 4U], kernelContext_51->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_51->emitters_0[e_3 + 6U], kernelContext_51->emitters_0[e_3 + 7U], kernelContext_51->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(qLobe_0.x);

            float3 toL_2 = a_8 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_16;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_8, c_13 - a_8)), wi_9));
            float cosi_6 = dot(n_15, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 2021
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2021
            }
            else
            {

#line 2021
                suits_0 = false;

#line 2021
            }

#line 2021
            if(suits_0)
            {

#line 2021
                uint _S543 = (as_type<uint>((kernelContext_51->emitters_0[e_3 + 14U])));

#line 2021
                uint _S544 = recvMask_0(_S374, kernelContext_51);

#line 2021
                _S523 = (_S543 & _S544) != 0U;

#line 2021
            }
            else
            {

#line 2021
                _S523 = false;

#line 2021
            }

#line 2021
            if(_S523)
            {

#line 2021
                bool _S545 = occluded_0(p_16, wi_9, dist_7 * 0.99900001287460327f, kernelContext_51);


                if(alive_0)
                {

#line 2024
                    track_0 = depth_6 == 0U;

#line 2024
                }
                else
                {

#line 2024
                    track_0 = false;

#line 2024
                }
                bool _S546 = !_S545;

#line 2025
                if(_S546)
                {

#line 2025
                    refracted_0 = true;

#line 2025
                }
                else
                {

#line 2025
                    refracted_0 = track_0;

#line 2025
                }

#line 2025
                if(refracted_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_51->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_51->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 2028
                    thread Surface_0 _S547 = surf_3;

#line 2028
                    float _S548 = reflectivePdf_0(&_S547, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2030
                        vv_0 = 1.0f;

#line 2030
                    }
                    else
                    {

#line 2030
                        float _S549 = pl_2 * pl_2;

#line 2030
                        vv_0 = _S549 / (_S549 + _S548 * _S548);

#line 2030
                    }
                    float3 le_2 = float3(kernelContext_51->emitters_0[e_3 + 9U], kernelContext_51->emitters_0[e_3 + 10U], kernelContext_51->emitters_0[e_3 + 11U]);

#line 2031
                    thread Surface_0 _S550 = surf_3;

#line 2031
                    Lobes_0 _S551 = evalLobes_0(&_S550, woL_8, wiL_8, kernelContext_51);
                    thread Lobes_0 l_5 = _S551;
                    float3 _S552 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2033
                    (&l_5)->diffuse_0 = _S552;

#line 2033
                    float3 _S553 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S552 * le_2 / _S553 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_4 * (&l_5)->specular_1 * le_2 / _S553 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S546)
                    {

#line 2036
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_3, cd_3, cs_3, kernelContext_51);

#line 2036
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S545)
                        {

#line 2042
                            us_0 = 0.0f;

#line 2042
                        }
                        else
                        {

#line 2042
                            us_0 = vv_2;

#line 2042
                        }

#line 2042
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2042
                        float3 _S554 = float3(cosi_6) ;
                        float3 _S555 = cd_3 / _S554;

#line 2043
                        float3 _S556 = cs_3 / _S554;

#line 2043
                        if(_S545)
                        {

#line 2043
                            _S363 = 0.0f;

#line 2043
                        }
                        else
                        {

#line 2043
                            _S363 = 1.0f;

#line 2043
                        }

#line 2043
                        if(_S545)
                        {

#line 2043
                            _S364 = 0.0f;

#line 2043
                        }
                        else
                        {

#line 2043
                            _S364 = cosi_6;

#line 2043
                        }

#line 2043
                        addSlot_0(pixel_9, 3U, _S555, _S556, wi_9, _S363, _S364, kernelContext_51);

#line 2038
                    }

#line 2025
                }

#line 2021
            }

#line 2000
        }

#line 2049
        if(chooseEnv_0)
        {

            if(depth_6 < 2U)
            {

#line 2052
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2052
            }
            else
            {

#line 2053
                float _S557 = Rng_next_0(&rng_6);

#line 2053
                float _S558 = Rng_next_0(&rng_6);

#line 2053
                qLobe_0 = float2(_S557, _S558);

#line 2052
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2059
            float3 _S559 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_51);

            float cosi_7 = dot(n_15, _S559);
            if(pdfE_0 > 0.0f)
            {

#line 2062
                suits_0 = cosi_7 > 0.0f;

#line 2062
            }
            else
            {

#line 2062
                suits_0 = false;

#line 2062
            }

#line 2062
            if(suits_0)
            {

#line 2062
                bool _S560 = occluded_0(p_16, _S559, 1.00000001504746622e+30f, kernelContext_51);


                if(alive_0)
                {

#line 2065
                    track_0 = depth_6 == 0U;

#line 2065
                }
                else
                {

#line 2065
                    track_0 = false;

#line 2065
                }
                bool _S561 = !_S560;

#line 2066
                if(_S561)
                {

#line 2066
                    _S523 = true;

#line 2066
                }
                else
                {

#line 2066
                    _S523 = track_0;

#line 2066
                }

#line 2066
                if(_S523)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S559, T_2), dot(_S559, B_2), cosi_7);

#line 2069
                    thread Surface_0 _S562 = surf_3;

#line 2069
                    float _S563 = reflectivePdf_0(&_S562, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2071
                        vv_0 = 1.0f;

#line 2071
                    }
                    else
                    {

#line 2071
                        float _S564 = pl_3 * pl_3;

#line 2071
                        vv_0 = _S564 / (_S564 + _S563 * _S563);

#line 2071
                    }

#line 2071
                    thread Surface_0 _S565 = surf_3;

#line 2071
                    Lobes_0 _S566 = evalLobes_0(&_S565, woL_8, wiL_9, kernelContext_51);
                    thread Lobes_0 l_6 = _S566;
                    float3 _S567 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2073
                    (&l_6)->diffuse_0 = _S567;

#line 2073
                    float3 _S568 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S567 * leE_0 / _S568 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_6)->specular_1 * leE_0 / _S568 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S561)
                    {

#line 2076
                        Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_4, cd_4, cs_4, kernelContext_51);

#line 2076
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S560)
                        {

#line 2082
                            us_0 = 0.0f;

#line 2082
                        }
                        else
                        {

#line 2082
                            us_0 = vv_3;

#line 2082
                        }

#line 2082
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_51->params_0[int(41)] == 0U)
                        {

#line 2083
                            float3 _S569 = float3(cosi_7) ;
                            float3 _S570 = cd_4 / _S569;

#line 2084
                            float3 _S571 = cs_4 / _S569;

#line 2084
                            if(_S560)
                            {

#line 2084
                                _S363 = 0.0f;

#line 2084
                            }
                            else
                            {

#line 2084
                                _S363 = 1.0f;

#line 2084
                            }

#line 2084
                            if(_S560)
                            {

#line 2084
                                _S364 = 0.0f;

#line 2084
                            }
                            else
                            {

#line 2084
                                _S364 = cosi_7;

#line 2084
                            }

#line 2084
                            addSlot_0(pixel_9, 3U, _S570, _S571, _S559, _S363, _S364, kernelContext_51);

#line 2083
                        }

#line 2078
                    }

#line 2066
                }

#line 2062
            }

#line 2049
        }

#line 2090
        if(nrcCut_0)
        {

            float3 _S572 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 2093
            float3 _S573 = nrcQuery_0(p_16, n_15, kernelContext_51);

#line 2093
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S572 * _S573, kernelContext_51);

#line 2093
            alive_0 = false;

#line 2093
            thr_1 = thr_4;

            break;
        }



        bool _S574 = depth_6 < 2U;
        if(_S574)
        {

#line 2101
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 2101
        }
        else
        {

#line 2102
            float _S575 = Rng_next_0(&rng_6);

#line 2102
            float _S576 = Rng_next_0(&rng_6);

#line 2102
            qLobe_0 = float2(_S575, _S576);

#line 2101
        }

        float lobe_0 = qLobe_0.x;

#line 2103
        float2 qBsdf_0;

        if(_S574)
        {

#line 2105
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 2105
        }
        else
        {

#line 2106
            float _S577 = Rng_next_0(&rng_6);

#line 2106
            float _S578 = Rng_next_0(&rng_6);

#line 2106
            qBsdf_0 = float2(_S577, _S578);

#line 2105
        }

        float u1_3 = qBsdf_0.x;
        float u2_3 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2117
        if(sssCompiled_0)
        {

#line 2117
            suits_0 = pSssBranch_0 > 0.0f;

#line 2117
        }
        else
        {

#line 2117
            suits_0 = false;

#line 2117
        }

#line 2117
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S579 = pBase_0 * (1.0f - metallic_2);

#line 2125
            float pTrans_0 = _S579 * transmission_3;
            float pSpec_0 = _S579 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_7 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_0 = dot(woL_8, h_7);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_7 - woL_8;
                float _S580 = wiL_10.z;
                float3 _S581 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S580, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2134
                track_0 = _S580 > 0.0f;

#line 2134
                lobeCls_0 = 1U;

#line 2134
                refracted_0 = false;

#line 2134
                wi_6 = wiL_10;

#line 2134
                li_0 = _S581;

#line 2128
            }
            else
            {

#line 2136
                float _S582 = pCoat_0 + pSheen_0;

#line 2136
                if(uLobe_0 < _S582)
                {
                    float3 wiL_11 = cosineLocal_0(u1_3, u2_3);

                    float _S583 = wiL_11.z;

#line 2140
                    float3 _S584 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S583, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S583 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2140
                    track_0 = true;

#line 2140
                    lobeCls_0 = 1U;

#line 2140
                    refracted_0 = false;

#line 2140
                    wi_6 = wiL_11;

#line 2140
                    li_0 = _S584;

#line 2136
                }
                else
                {



                    float _S585 = _S582 + pMetal_0;

#line 2142
                    if(uLobe_0 < _S585)
                    {
                        float3 h_8 = sampleVndf_0(woL_8, _S457, u1_3, u2_3);
                        float woh_1 = dot(woL_8, h_8);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_8 - woL_8;
                        float _S586 = wiL_12.z;

#line 2147
                        bool _S587 = _S586 > 0.0f;
                        float3 _S588 = schlick_0(albedo_4, woh_1);

#line 2148
                        float _S589 = woL_8.z;

#line 2148
                        thread Surface_0 _S590 = surf_3;

#line 2148
                        float3 _S591 = multiscatterFactor_0(&_S590, _S589, kernelContext_51);

#line 2148
                        float3 _S592 = _S588 * _S591 * float3(G1_0(max(_S586, 0.0f), _S457))  * float3(coatBaseScale_0) ;

#line 2148
                        track_0 = _S587;

#line 2148
                        lobeCls_0 = 1U;

#line 2148
                        refracted_0 = false;

#line 2148
                        wi_6 = wiL_12;

#line 2148
                        li_0 = _S592;

#line 2142
                    }
                    else
                    {

#line 2150
                        float _S593 = _S585 + pTrans_0;

#line 2150
                        if(uLobe_0 < _S593)
                        {
                            float3 h_9 = sampleVndf_0(woL_8, _S457, u1_3, u2_3);
                            float woh_2 = dot(woL_8, h_9);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_9 - woL_8;
                                float _S594 = wiL_13.z;
                                float3 _S595 = float3((G1_0(max(_S594, 0.0f), _S457) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2158
                                track_0 = _S594 > 0.0f;

#line 2158
                                lobeCls_0 = 1U;

#line 2158
                                refracted_0 = false;

#line 2158
                                wi_6 = wiL_13;

#line 2158
                                li_0 = _S595;

#line 2154
                            }
                            else
                            {

#line 2162
                                float r_7 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 2163
                                float3 _S596 = float3(r_7) ;
                                float3 wiL_14 = - woL_8 * _S596 + float3((r_7 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_9;
                                float _S597 = wiL_14.z;

#line 2165
                                if(_S597 < 0.0f)
                                {

#line 2165
                                    _S523 = k_7 > 0.0f;

#line 2165
                                }
                                else
                                {

#line 2165
                                    _S523 = false;

#line 2165
                                }


                                float3 _S598 = albedo_4 * float3(G1_0(max(- _S597, 0.0f), _S457))  * _S596 * _S596 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2168
                                track_0 = _S523;

#line 2168
                                lobeCls_0 = 2U;

#line 2168
                                refracted_0 = true;

#line 2168
                                wi_6 = wiL_14;

#line 2168
                                li_0 = _S598;

#line 2154
                            }

#line 2150
                        }
                        else
                        {

#line 2171
                            if(uLobe_0 < (_S593 + pSpec_0))
                            {
                                float3 h_10 = sampleVndf_0(woL_8, _S457, u1_3, u2_3);
                                float woh_3 = dot(woL_8, h_10);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_10 - woL_8;
                                float _S599 = wiL_15.z;
                                float3 _S600 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S599, 0.0f), _S457) * coatBaseScale_0)) ;

#line 2177
                                track_0 = _S599 > 0.0f;

#line 2177
                                lobeCls_0 = 1U;

#line 2177
                                wi_6 = wiL_15;

#line 2177
                                li_0 = _S600;

#line 2171
                            }
                            else
                            {

#line 2181
                                float3 _S601 = cosineLocal_0(u1_3, u2_3);
                                float3 _S602 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2182
                                track_0 = true;

#line 2182
                                lobeCls_0 = 0U;

#line 2182
                                wi_6 = _S601;

#line 2182
                                li_0 = _S602;

#line 2171
                            }

#line 2171
                            refracted_0 = false;

#line 2150
                        }

#line 2142
                    }

#line 2136
                }

#line 2128
            }

#line 2117
        }
        else
        {

#line 2188
            if(_S574)
            {

#line 2188
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2188
                    _S523 = true;

#line 2188
                }
                else
                {

#line 2188
                    _S523 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2188
                }

#line 2188
            }
            else
            {

#line 2188
                _S523 = false;

#line 2188
            }

#line 2188
            float2 qLayer_0;
            if(_S523)
            {

#line 2189
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 2189
            }
            else
            {

#line 2189
                qLayer_0 = float2(1.0f, 1.0f);

#line 2189
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2191
                if(_S574)
                {

#line 2191
                    vv_0 = qLayer_0.x;

#line 2191
                }
                else
                {

#line 2191
                    float _S603 = Rng_next_0(&rng_6);

#line 2191
                    vv_0 = _S603;

#line 2191
                }

#line 2191
            }
            else
            {

#line 2191
                vv_0 = 1.0f;

#line 2191
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2192
                if(_S574)
                {

#line 2192
                    us_0 = qLayer_0.y;

#line 2192
                }
                else
                {

#line 2192
                    float _S604 = Rng_next_0(&rng_6);

#line 2192
                    us_0 = _S604;

#line 2192
                }

#line 2192
            }
            else
            {

#line 2192
                us_0 = 1.0f;

#line 2192
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_11 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_4 = dot(woL_8, h_11);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_11 - woL_8;
                float _S605 = wiL_16.z;
                float3 _S606 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S605, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2199
                track_0 = _S605 > 0.0f;

#line 2199
                lobeCls_0 = 1U;

#line 2199
                refracted_0 = false;

#line 2199
                wi_6 = wiL_16;

#line 2199
                li_0 = _S606;

#line 2193
            }
            else
            {

#line 2201
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_3, u2_3);

                    float _S607 = wiL_17.z;

#line 2206
                    float3 _S608 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S607, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S607 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2206
                    track_0 = true;

#line 2206
                    lobeCls_0 = 1U;

#line 2206
                    refracted_0 = false;

#line 2206
                    wi_6 = wiL_17;

#line 2206
                    li_0 = _S608;

#line 2201
                }
                else
                {

#line 2208
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_12 = sampleVndf_0(woL_8, _S457, u1_3, u2_3);
                        float woh_5 = dot(woL_8, h_12);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_12 - woL_8;
                        float _S609 = wiL_18.z;

#line 2213
                        bool _S610 = _S609 > 0.0f;
                        float3 _S611 = schlick_0(albedo_4, woh_5);

#line 2214
                        float _S612 = woL_8.z;

#line 2214
                        thread Surface_0 _S613 = surf_3;

#line 2214
                        float3 _S614 = multiscatterFactor_0(&_S613, _S612, kernelContext_51);

#line 2214
                        float3 _S615 = _S611 * _S614 * float3(G1_0(max(_S609, 0.0f), _S457))  * float3(coatBaseScale_0) ;

#line 2214
                        track_0 = _S610;

#line 2214
                        lobeCls_0 = 1U;

#line 2214
                        refracted_0 = false;

#line 2214
                        wi_6 = wiL_18;

#line 2214
                        li_0 = _S615;

#line 2208
                    }
                    else
                    {

#line 2216
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_13 = sampleVndf_0(woL_8, _S457, u1_3, u2_3);
                            float woh_6 = dot(woL_8, h_13);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_13 - woL_8;
                                float _S616 = wiL_19.z;
                                float3 _S617 = float3((G1_0(max(_S616, 0.0f), _S457) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2224
                                track_0 = _S616 > 0.0f;

#line 2224
                                lobeCls_0 = 1U;

#line 2224
                                refracted_0 = false;

#line 2224
                                wi_6 = wiL_19;

#line 2224
                                li_0 = _S617;

#line 2220
                            }
                            else
                            {

#line 2228
                                float r_8 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_8 * r_8 * (1.0f - woh_6 * woh_6);

#line 2229
                                float3 _S618 = float3(r_8) ;
                                float3 wiL_20 = - woL_8 * _S618 + float3((r_8 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_13;
                                float _S619 = wiL_20.z;

#line 2231
                                if(_S619 < 0.0f)
                                {

#line 2231
                                    track_0 = k_8 > 0.0f;

#line 2231
                                }
                                else
                                {

#line 2231
                                    track_0 = false;

#line 2231
                                }



                                float3 _S620 = albedo_4 * float3(G1_0(max(- _S619, 0.0f), _S457))  * _S618 * _S618 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2235
                                lobeCls_0 = 2U;

#line 2235
                                refracted_0 = true;

#line 2235
                                wi_6 = wiL_20;

#line 2235
                                li_0 = _S620;

#line 2220
                            }

#line 2216
                        }
                        else
                        {

#line 2238
                            if(u3_1 < fSel_2)
                            {
                                float3 h_14 = sampleVndf_0(woL_8, _S457, u1_3, u2_3);
                                float woh_7 = dot(woL_8, h_14);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_14 - woL_8;
                                float _S621 = wiL_21.z;
                                float3 _S622 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S621, 0.0f), _S457) * coatBaseScale_0)) ;

#line 2244
                                track_0 = _S621 > 0.0f;

#line 2244
                                lobeCls_0 = 1U;

#line 2244
                                wi_6 = wiL_21;

#line 2244
                                li_0 = _S622;

#line 2238
                            }
                            else
                            {

#line 2248
                                float3 _S623 = cosineLocal_0(u1_3, u2_3);
                                float3 _S624 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2249
                                track_0 = true;

#line 2249
                                lobeCls_0 = 0U;

#line 2249
                                wi_6 = _S623;

#line 2249
                                li_0 = _S624;

#line 2238
                            }

#line 2238
                            refracted_0 = false;

#line 2216
                        }

#line 2208
                    }

#line 2201
                }

#line 2193
            }

#line 2117
        }

#line 2253
        if(!track_0)
        {

#line 2253
            alive_0 = false;

#line 2253
            thr_1 = thr_4;
            break;
        }

#line 2254
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 2255
            cls_5 = lobeCls_0;

#line 2255
        }
        else
        {

#line 2255
            cls_5 = cls_4;

#line 2255
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 2258
            vv_0 = 0.0f;

#line 2258
        }
        else
        {

#line 2258
            thread Surface_0 _S625 = surf_3;

#line 2258
            float _S626 = reflectivePdf_0(&_S625, woL_8, wi_6);

#line 2258
            vv_0 = _S626;

#line 2258
        }

#line 2258
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S515;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_15);

        float side_0 = dot(dir_2, ng_2);
        if(refracted_0)
        {

#line 2264
            _S523 = side_0 >= 0.0f;

#line 2264
        }
        else
        {

#line 2264
            _S523 = side_0 <= 0.0f;

#line 2264
        }

#line 2264
        if(_S523)
        {

#line 2264
            dir_1 = dir_2;

#line 2264
            cls_4 = cls_5;

#line 2264
            alive_0 = false;

#line 2264
            thr_1 = thr_4;
            break;
        }

#line 2265
        float3 _S627;
        if(side_0 > 0.0f)
        {

#line 2266
            _S627 = p_16;

#line 2266
        }
        else
        {

#line 2266
            _S627 = offsetRayT_0(hit_2, - ng_2, _S387);

#line 2266
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_6 >= (kernelContext_51->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S628 = Rng_next_0(&rng_6);

#line 2272
            if(_S628 > pr_1)
            {

#line 2272
                org_1 = _S627;

#line 2272
                dir_1 = dir_2;

#line 2272
                cls_4 = cls_5;

#line 2272
                alive_0 = false;

#line 2272
                thr_1 = thr_6;
                break;
            }

#line 2273
            thr_1 = thr_6 / float3(pr_1) ;

#line 2269
        }
        else
        {

#line 2269
            thr_1 = thr_6;

#line 2269
        }

#line 1506
        uint _S629 = once_0 + 1U;

#line 1506
        cls_4 = cls_5;

#line 1506
        dir_1 = dir_2;

#line 1506
        org_1 = _S627;

#line 1506
        chan_2 = chan_1;

#line 1506
        once_0 = _S629;

#line 1506
    }

#line 2277
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_1;
    st_2->dir_0 = dir_1;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 2283
        _S358 = st_2->gi_0;

#line 2283
    }
    else
    {

#line 2283
        _S358 = false;

#line 2283
    }

#line 2283
    if(_S358)
    {

        uint so_2 = restirScratch_0(pixel_9);

#line 2286
        k_6 = 0U;
        for(;;)
        {

#line 2287
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2287
                break;
            }
            *(kernelContext_51->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_51->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2287
            k_6 = k_6 + 1U;

#line 2287
        }

#line 2292
        *(kernelContext_51->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2283
    }

#line 2294
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_17, float v_5, KernelContext_0 thread* kernelContext_52)
{

#line 27
    uint _S630 = pathCount_0(kernelContext_52);

#line 27
    *(kernelContext_52->state_0+(f_3 * _S630 + p_17)) = (as_type<uint>((v_5)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_18, float3 v_6, KernelContext_0 thread* kernelContext_53)
{

#line 29
    putF_0(f_4, p_18, v_6.x, kernelContext_53);

#line 29
    putF_0(f_4 + 1U, p_18, v_6.y, kernelContext_53);

#line 29
    putF_0(f_4 + 2U, p_18, v_6.z, kernelContext_53);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_16, uint p_19, KernelContext_0 thread* kernelContext_54)
{

#line 35
    uint _S631 = pathCount_0(kernelContext_54);

#line 35
    put3_0(0U, p_19, s_16->org_0, kernelContext_54);

#line 35
    put3_0(3U, p_19, s_16->dir_0, kernelContext_54);

#line 35
    put3_0(6U, p_19, s_16->thr_0, kernelContext_54);

#line 41
    *(kernelContext_54->state_0+(9U * _S631 + p_19)) = s_16->rng_0;
    uint device* _S632 = kernelContext_54->state_0+(10U * _S631 + p_19);

#line 42
    uint _S633 = (s_16->cls_0) | (uint(s_16->chan_0 + int(1)) << 2U);

#line 42
    uint _S634;

#line 42
    if(s_16->misPrev_0)
    {

#line 42
        _S634 = 16U;

#line 42
    }
    else
    {

#line 42
        _S634 = 0U;

#line 42
    }

#line 42
    uint _S635 = _S633 | _S634;

#line 42
    if(s_16->restir_1)
    {

#line 42
        _S634 = 32U;

#line 42
    }
    else
    {

#line 42
        _S634 = 0U;

#line 42
    }

#line 42
    uint _S636 = _S635 | _S634;

#line 42
    if(s_16->gi_0)
    {

#line 42
        _S634 = 64U;

#line 42
    }
    else
    {

#line 42
        _S634 = 0U;

#line 42
    }

#line 42
    *_S632 = (_S636 | _S634) | ((s_16->prevInst_0) << 8U);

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


#line 2320 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_10, KernelContext_0 thread* kernelContext_55)
{
    uint co_3 = restirBase_0(pixel_10, kernelContext_55->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_10);
    float wsum_5 = *(kernelContext_55->restir_0+so_3);
    float m_1 = *(kernelContext_55->restir_0+(so_3 + 1U)) + 1.0f;
    float _S637 = *(kernelContext_55->restir_0+(so_3 + 2U));
    float3 _S638 = float3(*(kernelContext_55->restir_0+(so_3 + 3U)), *(kernelContext_55->restir_0+(so_3 + 4U)), *(kernelContext_55->restir_0+(so_3 + 5U)));
    float3 _S639 = float3(*(kernelContext_55->restir_0+(so_3 + 6U)), *(kernelContext_55->restir_0+(so_3 + 7U)), *(kernelContext_55->restir_0+(so_3 + 8U)));
    float3 _S640 = float3(*(kernelContext_55->restir_0+(so_3 + 9U)), *(kernelContext_55->restir_0+(so_3 + 10U)), *(kernelContext_55->restir_0+(so_3 + 11U)));
    float3 _S641 = float3(*(kernelContext_55->restir_0+(so_3 + 12U)), *(kernelContext_55->restir_0+(so_3 + 13U)), *(kernelContext_55->restir_0+(so_3 + 14U)));
    float _S642 = *(kernelContext_55->restir_0+(so_3 + 15U));

#line 2331
    float _S643 = *(kernelContext_55->restir_0+(so_3 + 16U));

#line 2331
    float _S644 = *(kernelContext_55->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_55->restir_0+(so_3 + 18U)), *(kernelContext_55->restir_0+(so_3 + 19U)), *(kernelContext_55->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_55->restir_0+(so_3 + 21U));

#line 2333
    bool own_0;
    if((as_type<uint>((*(kernelContext_55->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2334
        own_0 = qPrev_1 > 0.0f;

#line 2334
    }
    else
    {

#line 2334
        own_0 = false;

#line 2334
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2335
    float pSel_2;

#line 2335
    float wsum_6;

#line 2335
    float W_1;

#line 2335
    float3 lSel_2;

#line 2335
    float3 cSel_2;

#line 2335
    float3 xSel_2;

#line 2335
    float3 nSel_2;

#line 2335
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
            (&r_9)->state_1 = pcg_0(pixel_10 ^ (pcg_0(kernelContext_55->params_0[int(6)] * 2246822507U + 4660U + kernelContext_55->params_0[int(43)] * 1759714724U)));
            float _S645 = Rng_next_0(&r_9);

#line 2347
            if((_S645 * wsum_7) < wOwn_0)
            {


                float3 _S646 = float3(*(kernelContext_55->restir_0+(co_3 + 16U)), *(kernelContext_55->restir_0+(co_3 + 17U)), *(kernelContext_55->restir_0+(co_3 + 18U)));
                float3 _S647 = float3(*(kernelContext_55->restir_0+(co_3 + 19U)), *(kernelContext_55->restir_0+(co_3 + 20U)), *(kernelContext_55->restir_0+(co_3 + 21U)));
                if(_S642 > 9.9999997473787516e-05f)
                {

#line 2353
                    pSel_2 = giTotal_0.x / _S642;

#line 2353
                }
                else
                {

#line 2353
                    pSel_2 = 0.0f;

#line 2353
                }

#line 2353
                if(_S643 > 9.9999997473787516e-05f)
                {

#line 2353
                    wsum_6 = giTotal_0.y / _S643;

#line 2353
                }
                else
                {

#line 2353
                    wsum_6 = 0.0f;

#line 2353
                }

#line 2353
                if(_S644 > 9.9999997473787516e-05f)
                {

#line 2353
                    W_1 = giTotal_0.z / _S644;

#line 2353
                }
                else
                {

#line 2353
                    W_1 = 0.0f;

#line 2353
                }

#line 2353
                float3 _S648 = float3(pSel_2, wsum_6, W_1);

#line 2353
                pSel_2 = pOwn_0;

#line 2353
                lSel_2 = _S648;

#line 2353
                cSel_2 = cOwn_0;

#line 2353
                xSel_2 = _S646;

#line 2353
                nSel_2 = _S647;

#line 2347
            }
            else
            {

#line 2347
                pSel_2 = _S637;

#line 2347
                lSel_2 = _S641;

#line 2347
                cSel_2 = _S638;

#line 2347
                xSel_2 = _S639;

#line 2347
                nSel_2 = _S640;

#line 2347
            }

#line 2347
            wsum_6 = wsum_7;

#line 2341
        }
        else
        {

#line 2341
            pSel_2 = _S637;

#line 2341
            lSel_2 = _S641;

#line 2341
            cSel_2 = _S638;

#line 2341
            xSel_2 = _S639;

#line 2341
            nSel_2 = _S640;

#line 2341
            wsum_6 = wsum_5;

#line 2341
        }

#line 2341
        result_0 = d0_0;

#line 2337
    }
    else
    {

#line 2358
        float3 result_1 = d0_0 + giTotal_0;

#line 2358
        pSel_2 = _S637;

#line 2358
        lSel_2 = _S641;

#line 2358
        cSel_2 = _S638;

#line 2358
        xSel_2 = _S639;

#line 2358
        nSel_2 = _S640;

#line 2358
        wsum_6 = wsum_5;

#line 2358
        result_0 = result_1;

#line 2337
    }

#line 2363
    if(pSel_2 > 0.0f)
    {

#line 2363
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2363
    }
    else
    {

#line 2363
        W_1 = 0.0f;

#line 2363
    }
    if(!isfinite(W_1))
    {

#line 2364
        own_0 = true;

#line 2364
    }
    else
    {

#line 2364
        own_0 = W_1 < 0.0f;

#line 2364
    }

#line 2364
    if(own_0)
    {

#line 2364
        own_0 = true;

#line 2364
    }
    else
    {

#line 2364
        own_0 = any(isnan(lSel_2));

#line 2364
    }

#line 2364
    if(own_0)
    {

#line 2364
        own_0 = true;

#line 2364
    }
    else
    {

#line 2364
        own_0 = any(isinf(lSel_2));

#line 2364
    }

#line 2364
    if(own_0)
    {


        float3 _S649 = float3(0.0f) ;

#line 2368
        W_1 = 0.0f;

#line 2368
        lSel_2 = _S649;

#line 2368
        pSel_2 = 0.0f;

#line 2364
    }

#line 2370
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2370
    uint k_9 = 0U;
    for(;;)
    {

#line 2371
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2371
            break;
        }
        *(kernelContext_55->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_55->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_55->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2371
        k_9 = k_9 + 1U;

#line 2371
    }

#line 2377
    *(kernelContext_55->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_55->restir_0+(co_3 + 26U)) = m_1;
    float device* _S650 = kernelContext_55->restir_0+(co_3 + 27U);

#line 2379
    if(pSel_2 > 0.0f)
    {

#line 2379
        k_9 = 1U;

#line 2379
    }
    else
    {

#line 2379
        k_9 = 0U;

#line 2379
    }

#line 2379
    *_S650 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_11, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_56)
{

#line 2385
    Parts_0 _S651 = st_3->parts_0;

#line 2385
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2388
        visLit_1 = st_3->visLit_0;

#line 2388
    }
    else
    {

#line 2388
        visLit_1 = 0.0f;

#line 2388
    }

#line 2388
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2389
        visTotal_1 = st_3->visTotal_0;

#line 2389
    }
    else
    {

#line 2389
        visTotal_1 = 0.0f;

#line 2389
    }

#line 2389
    float3 _S652 = (&st_3->parts_0)->total_0;

#line 2389
    bool _S653;

    if(restirCompiled_0)
    {

#line 2391
        _S653 = st_3->gi_0;

#line 2391
    }
    else
    {

#line 2391
        _S653 = false;

#line 2391
    }

#line 2391
    float3 radiance_0;

#line 2391
    if(_S653)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2396
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_11) + 22U)) = (as_type<float>((0U)));

#line 2395
        }

#line 2395
        float3 _S654 = giFinish_0(_S652, pixel_11, kernelContext_56);

#line 2395
        radiance_0 = _S654;

#line 2391
    }
    else
    {

#line 2391
        radiance_0 = _S652;

#line 2391
    }

#line 2399
    if(any(isnan(radiance_0)))
    {

#line 2399
        _S653 = true;

#line 2399
    }
    else
    {

#line 2399
        _S653 = any(isinf(radiance_0));

#line 2399
    }

#line 2399
    Parts_0 parts_1;

#line 2399
    if(_S653)
    {
        float3 _S655 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2402
            (&parts_1)->total_0 = _S655;

#line 2402
            (&parts_1)->directDiffuse_0 = _S655;

#line 2402
            (&parts_1)->indirectDiffuse_0 = _S655;

#line 2402
            (&parts_1)->specular_0 = _S655;

#line 2402
            (&parts_1)->transmission_0 = _S655;

#line 2402
            (&parts_1)->emission_0 = _S655;

#line 2402
            visLit_1 = 0.0f;

#line 2402
            visTotal_1 = 0.0f;

#line 2402
        }
        else
        {

#line 2402
            parts_1 = _S651;

#line 2402
        }

#line 2402
        radiance_0 = _S655;

#line 2399
    }
    else
    {

#line 2399
        parts_1 = _S651;

#line 2399
    }

#line 2410
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_56->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S656 = 3U * pixel_11;

#line 2414
        float device* _S657 = kernelContext_56->pixelStats_0+_S656;

#line 2414
        *_S657 = *_S657 + 1.0f;
        float device* _S658 = kernelContext_56->pixelStats_0+(_S656 + 1U);

#line 2415
        *_S658 = *_S658 + l_7;
        float device* _S659 = kernelContext_56->pixelStats_0+(_S656 + 2U);

#line 2416
        *_S659 = *_S659 + l_7 * l_7;

#line 2411
    }

#line 2419
    if(lightingCompiled_0)
    {

#line 2419
        _S653 = kernelContext_56->params_0[int(28)] != 0U;

#line 2419
    }
    else
    {

#line 2419
        _S653 = false;

#line 2419
    }

#line 2419
    if(_S653)
    {
        uint lo_1 = 65U * pixel_11;

#line 2387
        Parts_0 _S660 = parts_1;

#line 2422
        float3 _S661 = float3(0.0f) ;

#line 2422
        if(any((parts_1.directDiffuse_0) != _S661))
        {
            float device* _S662 = kernelContext_56->lighting_0+lo_1;

#line 2424
            *_S662 = *_S662 + _S660.directDiffuse_0.x;
            float device* _S663 = kernelContext_56->lighting_0+(lo_1 + 1U);

#line 2425
            *_S663 = *_S663 + _S660.directDiffuse_0.y;
            float device* _S664 = kernelContext_56->lighting_0+(lo_1 + 2U);

#line 2426
            *_S664 = *_S664 + _S660.directDiffuse_0.z;

#line 2422
        }

#line 2387
        Parts_0 _S665 = parts_1;

#line 2428
        if(any((parts_1.indirectDiffuse_0) != _S661))
        {
            float device* _S666 = kernelContext_56->lighting_0+(lo_1 + 3U);

#line 2430
            *_S666 = *_S666 + _S665.indirectDiffuse_0.x;
            float device* _S667 = kernelContext_56->lighting_0+(lo_1 + 4U);

#line 2431
            *_S667 = *_S667 + _S665.indirectDiffuse_0.y;
            float device* _S668 = kernelContext_56->lighting_0+(lo_1 + 5U);

#line 2432
            *_S668 = *_S668 + _S665.indirectDiffuse_0.z;

#line 2428
        }

#line 2387
        Parts_0 _S669 = parts_1;

#line 2434
        if(any((parts_1.specular_0) != _S661))
        {
            float device* _S670 = kernelContext_56->lighting_0+(lo_1 + 6U);

#line 2436
            *_S670 = *_S670 + _S669.specular_0.x;
            float device* _S671 = kernelContext_56->lighting_0+(lo_1 + 7U);

#line 2437
            *_S671 = *_S671 + _S669.specular_0.y;
            float device* _S672 = kernelContext_56->lighting_0+(lo_1 + 8U);

#line 2438
            *_S672 = *_S672 + _S669.specular_0.z;

#line 2434
        }

#line 2387
        Parts_0 _S673 = parts_1;

#line 2440
        if(any((parts_1.transmission_0) != _S661))
        {
            float device* _S674 = kernelContext_56->lighting_0+(lo_1 + 9U);

#line 2442
            *_S674 = *_S674 + _S673.transmission_0.x;
            float device* _S675 = kernelContext_56->lighting_0+(lo_1 + 10U);

#line 2443
            *_S675 = *_S675 + _S673.transmission_0.y;
            float device* _S676 = kernelContext_56->lighting_0+(lo_1 + 11U);

#line 2444
            *_S676 = *_S676 + _S673.transmission_0.z;

#line 2440
        }

#line 2387
        Parts_0 _S677 = parts_1;

#line 2446
        if(any((parts_1.emission_0) != _S661))
        {
            float device* _S678 = kernelContext_56->lighting_0+(lo_1 + 12U);

#line 2448
            *_S678 = *_S678 + _S677.emission_0.x;
            float device* _S679 = kernelContext_56->lighting_0+(lo_1 + 13U);

#line 2449
            *_S679 = *_S679 + _S677.emission_0.y;
            float device* _S680 = kernelContext_56->lighting_0+(lo_1 + 14U);

#line 2450
            *_S680 = *_S680 + _S677.emission_0.z;

#line 2446
        }

#line 2452
        if(visLit_1 != 0.0f)
        {

#line 2453
            float device* _S681 = kernelContext_56->lighting_0+(lo_1 + 15U);

#line 2453
            *_S681 = *_S681 + visLit_1;

#line 2452
        }

        if(visTotal_1 != 0.0f)
        {

#line 2455
            float device* _S682 = kernelContext_56->lighting_0+(lo_1 + 16U);

#line 2455
            *_S682 = *_S682 + visTotal_1;

#line 2454
        }

#line 2419
    }

#line 2457
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_12, KernelContext_0 thread* kernelContext_57)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 2462
    finishPathInto_0(st_4, pixel_12, &accRad_1, kernelContext_57);

    uint o_7 = 3U * pixel_12;
    float device* _S683 = kernelContext_57->accum_0+o_7;

#line 2465
    *_S683 = *_S683 + accRad_1.x;
    float device* _S684 = kernelContext_57->accum_0+(o_7 + 1U);

#line 2466
    *_S684 = *_S684 + accRad_1.y;
    float device* _S685 = kernelContext_57->accum_0+(o_7 + 2U);

#line 2467
    *_S685 = *_S685 + accRad_1.z;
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

    uint d_8 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_8)))
    {

#line 12
        return;
    }

#line 12
    uint _S686 = queuedPath_0(i_8, d_8, &kernelContext_58);

#line 12
    PathState_0 _S687 = loadPath_0(_S686, d_8, &kernelContext_58);

    thread PathState_0 st_5 = _S687;
    thread Hit_0 h_15;
    uint _S688 = 4U * _S686;

#line 16
    (&h_15)->hit_0 = (*((&kernelContext_58)->hits_0+_S688)) != 0U;
    (&h_15)->inst_4 = *((&kernelContext_58)->hits_0+(_S688 + 1U));
    (&h_15)->prim_2 = *((&kernelContext_58)->hits_0+(_S688 + 2U));
    (&h_15)->t_3 = (as_type<float>((*((&kernelContext_58)->hits_0+(_S688 + 3U)))));
    (&h_15)->bary_2 = float2(0.0f) ;
    (&h_15)->hasBary_0 = false;
    uint _S689 = (&kernelContext_58)->params_0[int(6)];

#line 22
    thread Hit_0 _S690 = h_15;

#line 22
    bool _S691 = shadePath_0(&st_5, &_S690, d_8, _S686, _S689, &kernelContext_58);

#line 22
    bool _S692;

#line 22
    if(_S691)
    {

#line 22
        _S692 = (d_8 + 1U) < ((&kernelContext_58)->params_0)[int(7)];

#line 22
    }
    else
    {

#line 22
        _S692 = false;

#line 22
    }

#line 22
    if(_S692)
    {

#line 22
        thread PathState_0 _S693 = st_5;

#line 22
        storePath_0(&_S693, _S686, &kernelContext_58);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_58)->counts_0+(d_8 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_58)->queueOut_0+slot_3) = _S686;

#line 22
    }
    else
    {

#line 22
        thread PathState_0 _S694 = st_5;

#line 22
        finishPath_0(&_S694, _S686, &kernelContext_58);

#line 22
    }

#line 31
    return;
}

