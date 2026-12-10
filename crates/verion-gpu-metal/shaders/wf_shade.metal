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


#line 49 "shaders/include/pt_core.slang"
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


#line 72 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 89
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 89
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 79
struct Rng_0
{
    uint state_1;
};


#line 82
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 84
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 463
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 586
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


#line 615
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 621
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 623
    float _S6 = float(h_0);

#line 623
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 624
    float _S8 = Rng_next_0(&rng_1);

#line 624
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 624
    float _S10 = pf_0(39U, kernelContext_2);

#line 624
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 625
    float _S12 = Rng_next_0(&rng_1);

#line 625
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 625
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 626
    float _S16 = pf_0(4U, kernelContext_2);

#line 626
    float3 focal_0 = _S15 * float3(_S16) ;

#line 626
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 627
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 628
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 629
    float _S21 = lensR_0 * sin(lensA_0);
    float3 _S22 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 631
    uint r_0 = 0U;
    for(;;)
    {

#line 632
        if(r_0 < 3U)
        {
        }
        else
        {

#line 632
            break;
        }
        uint _S23 = 4U * r_0;

#line 634
        uint _S24 = 8U + _S23;

#line 634
        uint _S25 = 9U + _S23;

#line 634
        uint _S26 = 10U + _S23;

#line 634
        (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S24]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S25]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S26]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S23])));
        (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S24]))) * _S22.x + (as_type<float>((kernelContext_2->params_0[_S25]))) * _S22.y + (as_type<float>((kernelContext_2->params_0[_S26]))) * _S22.z;

#line 632
        r_0 = r_0 + 1U;

#line 632
    }

#line 637
    (&s_1)->dir_0 = normalize((&s_1)->dir_0);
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
    float3 _S27 = float3(0.0f) ;

#line 650
    (&(&s_1)->parts_0)->total_0 = _S27;

#line 650
    (&(&s_1)->parts_0)->directDiffuse_0 = _S27;

#line 650
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S27;

#line 650
    (&(&s_1)->parts_0)->specular_0 = _S27;

#line 650
    (&(&s_1)->parts_0)->transmission_0 = _S27;

#line 650
    (&(&s_1)->parts_0)->emission_0 = _S27;
    return s_1;
}


#line 1513
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 1513
    PathState_0 _S28 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 1513
    return _S28;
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
    uint _S29 = pathCount_0(kernelContext_5);

#line 28
    return (as_type<float>((*(kernelContext_5->state_0+(f_0 * _S29 + p_0)))));
}


#line 30
float3 get3_0(uint f_1, uint p_1, KernelContext_0 thread* kernelContext_6)
{

#line 30
    float _S30 = getF_0(f_1, p_1, kernelContext_6);

#line 30
    float _S31 = getF_0(f_1 + 1U, p_1, kernelContext_6);

#line 30
    float _S32 = getF_0(f_1 + 2U, p_1, kernelContext_6);

#line 30
    return float3(_S30, _S31, _S32);
}


#line 58
PathState_0 loadPath_0(uint p_2, uint depth_1, KernelContext_0 thread* kernelContext_7)
{
    if(depth_1 == 0U)
    {

#line 61
        uint _S33 = p_2 % kernelContext_7->params_0[int(0)];

#line 61
        uint _S34 = p_2 / kernelContext_7->params_0[int(0)];

#line 61
        PathState_0 _S35 = generatePath_0(_S33, _S34, kernelContext_7);

#line 61
        return _S35;
    }

#line 61
    uint _S36 = pathCount_0(kernelContext_7);

    thread PathState_0 s_2;

#line 63
    float3 _S37 = get3_0(0U, p_2, kernelContext_7);
    (&s_2)->org_0 = _S37;

#line 64
    float3 _S38 = get3_0(3U, p_2, kernelContext_7);
    (&s_2)->dir_0 = _S38;

#line 65
    float3 _S39 = get3_0(6U, p_2, kernelContext_7);
    (&s_2)->thr_0 = _S39;
    (&s_2)->rng_0 = *(kernelContext_7->state_0+(9U * _S36 + p_2));
    uint device* _S40 = kernelContext_7->state_0+(10U * _S36 + p_2);
    (&s_2)->cls_0 = (*_S40) & 3U;
    (&s_2)->chan_0 = int(((*_S40) >> 2U) & 3U) - int(1);
    (&s_2)->misPrev_0 = ((*_S40) & 16U) != 0U;
    (&s_2)->restir_1 = ((*_S40) & 32U) != 0U;
    (&s_2)->gi_0 = ((*_S40) & 64U) != 0U;
    (&s_2)->prevInst_0 = (*_S40) >> 8U;

#line 74
    float _S41 = getF_0(11U, p_2, kernelContext_7);
    (&s_2)->pathLen_0 = _S41;

#line 75
    float _S42 = getF_0(12U, p_2, kernelContext_7);
    (&s_2)->qPrev_0 = _S42;
    float3 _S43 = float3(0.0f) ;

#line 77
    (&(&s_2)->parts_0)->total_0 = _S43;

#line 77
    (&(&s_2)->parts_0)->directDiffuse_0 = _S43;

#line 77
    (&(&s_2)->parts_0)->indirectDiffuse_0 = _S43;

#line 77
    (&(&s_2)->parts_0)->specular_0 = _S43;

#line 77
    (&(&s_2)->parts_0)->transmission_0 = _S43;

#line 77
    (&(&s_2)->parts_0)->emission_0 = _S43;

#line 77
    float3 _S44 = get3_0(13U, p_2, kernelContext_7);
    (&(&s_2)->parts_0)->total_0 = _S44;
    (&s_2)->visLit_0 = 0.0f;
    (&s_2)->visTotal_0 = 0.0f;
    if(kernelContext_7->params_0[int(28)] != 0U)
    {

#line 81
        float3 _S45 = get3_0(16U, p_2, kernelContext_7);

        (&(&s_2)->parts_0)->directDiffuse_0 = _S45;

#line 83
        float3 _S46 = get3_0(19U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->indirectDiffuse_0 = _S46;

#line 84
        float3 _S47 = get3_0(22U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->specular_0 = _S47;

#line 85
        float3 _S48 = get3_0(25U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->transmission_0 = _S48;

#line 86
        float3 _S49 = get3_0(28U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->emission_0 = _S49;

#line 87
        float _S50 = getF_0(31U, p_2, kernelContext_7);
        (&s_2)->visLit_0 = _S50;

#line 88
        float _S51 = getF_0(32U, p_2, kernelContext_7);
        (&s_2)->visTotal_0 = _S51;

#line 81
    }

#line 91
    return s_2;
}


#line 54 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 682
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 682
    return pixel_0 * 80U + which_0 * 28U;
}


#line 944
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_8->params_0[int(6)] & 1U);
    float _S52 = (as_type<float>((0U)));

#line 947
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S52;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S52;
    return;
}


#line 492
void Parts_file_0(Parts_0 thread* this_1, uint depth_2, uint cls_1, float3 c_0)
{
    if(depth_2 == 0U)
    {

#line 495
        this_1->emission_0 = this_1->emission_0 + c_0;

#line 494
    }
    else
    {

#line 496
        if(cls_1 == 0U)
        {

#line 497
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_0;

#line 496
        }
        else
        {

#line 498
            if(cls_1 == 1U)
            {

#line 499
                this_1->specular_0 = this_1->specular_0 + c_0;

#line 498
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_0;

#line 498
            }

#line 496
        }

#line 494
    }

#line 502
    return;
}


#line 473
void Parts_add_0(Parts_0 thread* this_2, uint depth_3, uint cls_2, float3 c_1)
{
    this_2->total_0 = this_2->total_0 + c_1;
    Parts_file_0(this_2, depth_3, cls_2, c_1);
    return;
}


#line 265
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_9)
{
    uint w_2 = kernelContext_9->params_0[int(24)];
    uint h_1 = kernelContext_9->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_1)), h_1 - 1U);
    return;
}


#line 258
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_10)
{
    uint o_0 = 3U * (j_1 * kernelContext_10->params_0[int(24)] + i_3);
    return float3(kernelContext_10->envPixels_0[o_0], kernelContext_10->envPixels_0[o_0 + 1U], kernelContext_10->envPixels_0[o_0 + 2U]);
}


#line 198
float lum_0(float3 c_2)
{

#line 198
    return dot(c_2, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 284
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_11)
{
    thread uint i_4;

#line 286
    thread uint j_2;

#line 286
    envCoords_0(d_1, &i_4, &j_2, kernelContext_11);

#line 286
    float3 _S53 = envTexel_0(i_4, j_2, kernelContext_11);

    float _S54 = lum_0(_S53);

#line 288
    float _S55 = pf_0(26U, kernelContext_11);

#line 288
    return _S54 * _S55;
}


#line 275
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_5;

#line 277
    thread uint j_3;

#line 277
    envCoords_0(d_2, &i_5, &j_3, kernelContext_12);

#line 277
    float3 _S56 = envTexel_0(i_5, j_3, kernelContext_12);

    return _S56;
}


#line 105
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_13)
{

#line 105
    uint _S57 = 3U * v_2;

#line 105
    return float3(kernelContext_13->positions_0[_S57], kernelContext_13->positions_0[_S57 + 1U], kernelContext_13->positions_0[_S57 + 2U]);
}


#line 107
float3 transformPoint_0(uint base_0, float3 p_3, KernelContext_0 thread* kernelContext_14)
{
    thread float3 r_1;

#line 109
    uint row_0 = 0U;
    for(;;)
    {

#line 110
        if(row_0 < 3U)
        {
        }
        else
        {

#line 110
            break;
        }
        uint o_1 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_14->instances_0[o_1]))) * p_3.x + (as_type<float>((kernelContext_14->instances_0[o_1 + 1U]))) * p_3.y + (as_type<float>((kernelContext_14->instances_0[o_1 + 2U]))) * p_3.z + (as_type<float>((kernelContext_14->instances_0[o_1 + 3U])));

#line 110
        row_0 = row_0 + 1U;

#line 110
    }

#line 115
    return r_1;
}


#line 315
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_15)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_15->texInfo_0[ti_0 + 1U], kernelContext_15->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_15->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_15->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_15->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 528
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_16)
{
    uint _S58 = instIdx_0 * 16U;

#line 530
    uint mi_0 = kernelContext_16->instances_0[_S58 + 2U] * 24U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 532
    bool _S59;
    if(tex_1 > 0U)
    {

#line 533
        _S59 = op_0 > 0.0f;

#line 533
    }
    else
    {

#line 533
        _S59 = false;

#line 533
    }

#line 533
    float op_1;

#line 533
    if(_S59)
    {
        uint tri_0 = kernelContext_16->instances_0[_S58 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S58];
        float2 uv0_0 = float2(kernelContext_16->uvs_0[2U * (kernelContext_16->indices_0[tri_0] + vo_0)], kernelContext_16->uvs_0[2U * (kernelContext_16->indices_0[tri_0] + vo_0) + 1U]);
        uint _S60 = tri_0 + 1U;
        uint _S61 = tri_0 + 2U;

#line 539
        float3 _S62 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_16->uvs_0[2U * (kernelContext_16->indices_0[_S60] + vo_0)], kernelContext_16->uvs_0[2U * (kernelContext_16->indices_0[_S60] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_16->uvs_0[2U * (kernelContext_16->indices_0[_S61] + vo_0)], kernelContext_16->uvs_0[2U * (kernelContext_16->indices_0[_S61] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_16);

#line 539
        op_1 = op_0 * _S62.x;

#line 533
    }
    else
    {

#line 533
        op_1 = op_0;

#line 533
    }

#line 542
    return op_1;
}


#line 683
uint restirScratch_0(uint pixel_2)
{

#line 683
    return pixel_2 * 80U + 56U;
}


#line 130
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_17)
{

#line 130
    uint _S63 = 3U * v_3;

#line 130
    return float3(kernelContext_17->vnormals_0[_S63], kernelContext_17->vnormals_0[_S63 + 1U], kernelContext_17->vnormals_0[_S63 + 2U]);
}


#line 120
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_18)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_18->instances_0[base_1]))), (as_type<float>((kernelContext_18->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_18->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_18->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_18->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_18->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_18->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_18->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_18->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 125
    float s_3;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 126
        s_3 = -1.0f;

#line 126
    }
    else
    {

#line 126
        s_3 = 1.0f;

#line 126
    }
    return float3(s_3)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 212
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_19)
{

#line 212
    return kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 211
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_20)
{

#line 211
    return kernelContext_20->lights_0[kernelContext_20->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 172
void basis_0(float3 n_1, float3 thread* t_0, float3 thread* b_0)
{

#line 172
    float3 a_0;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 174
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 174
    }
    else
    {

#line 174
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 174
    }
    float3 _S64 = normalize(cross(n_1, a_0));

#line 175
    *b_0 = _S64;
    *t_0 = cross(_S64, n_1);
    return;
}


#line 161
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 165
        return 1.0f;
    }

#line 166
    float cost_0 = sqrt(1.0f - s2_0);
    float _S65 = eta_0 * cost_0;

#line 167
    float rs_0 = (cosi_0 - _S65) / (cosi_0 + _S65);
    float _S66 = eta_0 * cosi_0;

#line 168
    float rp_0 = (_S66 - cost_0) / (_S66 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 209
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_21)
{

#line 209
    return (as_type<float>((kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 16U + i_6])));
}


#line 377
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_22)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S67 = min(uint(x_1), 14U);
    uint _S68 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S69 = x_1 - float(_S67);
    float _S70 = y_0 - float(_S68);
    float fz_0 = z_0 - float(z0_0);

#line 387
    uint k_0;
    if(outside_0)
    {

#line 388
        k_0 = 0U;

#line 388
    }
    else
    {

#line 388
        k_0 = 9U;

#line 388
    }

#line 388
    uint _S71 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_3;

#line 389
    k_0 = 0U;
    for(;;)
    {

#line 390
        if(k_0 < 2U)
        {
        }
        else
        {

#line 390
            break;
        }

        uint _S72 = 1280U + (_S71 + ((z0_0 + k_0) * 16U + _S68) * 16U + _S67);

#line 393
        float _S73 = albedoAt_0(_S72, kernelContext_22);

#line 393
        float _S74 = albedoAt_0(_S72 + 1U, kernelContext_22);

#line 393
        float a_1 = mix(_S73, _S74, _S69);
        uint _S75 = _S72 + 16U;

#line 394
        float _S76 = albedoAt_0(_S75, kernelContext_22);

#line 394
        float _S77 = albedoAt_0(_S75 + 1U, kernelContext_22);
        c_3[k_0] = mix(a_1, mix(_S76, _S77, _S69), _S70);

#line 390
        k_0 = k_0 + 1U;

#line 390
    }

#line 397
    return mix(c_3[int(0)], c_3[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_23)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S78 = min(uint(x_2), 14U);
    uint _S79 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S78);
    float fy_0 = y_1 - float(_S79);
    uint _S80 = 1024U + _S79 * 16U + _S78;

#line 409
    float _S81 = albedoAt_0(_S80, kernelContext_23);

#line 409
    float _S82 = albedoAt_0(_S80 + 1U, kernelContext_23);

#line 409
    float a_2 = mix(_S81, _S82, fx_0);
    uint _S83 = 1024U + (_S79 + 1U) * 16U + _S78;

#line 410
    float _S84 = albedoAt_0(_S83, kernelContext_23);

#line 410
    float _S85 = albedoAt_0(_S83 + 1U, kernelContext_23);
    return mix(a_2, mix(_S84, _S85, fx_0), fy_0);
}


#line 56
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 97
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_24)
{
    uint w_3 = kernelContext_24->params_0[int(0)];
    uint _S86 = pixel_3 / w_3;

#line 100
    uint _S87 = _S86 * 32U / kernelContext_24->params_0[int(1)];

#line 100
    uint _S88 = _S87 * 32U;

#line 100
    uint _S89 = pixel_3 % w_3;

#line 100
    uint _S90 = _S89 * 32U / w_3;

#line 100
    uint tile_0 = _S88 + _S90;
    return ((kernelContext_24->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 216
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_25)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_25->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_25->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_25->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_25->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_25->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_25->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_25->lights_0[po_0]))), (as_type<float>((kernelContext_25->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_25->lights_0[po_0 + 2U])))))));

#line 222
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 223
        ph_1 = ph_0 + 360.0f;

#line 223
    }
    else
    {

#line 223
        ph_1 = ph_0;

#line 223
    }

    uint _S91 = min(uint(th_0), 179U);
    uint _S92 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S91);

    uint t_1 = po_0 + 9U;
    uint _S93 = t_1 + _S92 * 181U + _S91;
    uint _S94 = t_1 + (_S92 + 1U) * 181U + _S91;
    return mix(mix((as_type<float>((kernelContext_25->lights_0[_S93]))), (as_type<float>((kernelContext_25->lights_0[_S93 + 1U]))), ft_0), mix((as_type<float>((kernelContext_25->lights_0[_S94]))), (as_type<float>((kernelContext_25->lights_0[_S94 + 1U]))), ft_0), ph_1 - float(_S92));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 547 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_26)
{
    bool _S95 = kernelContext_26->params_0[int(81)] == 0U;

#line 549
    uint layer_0 = 0U;

#line 549
    float3 _S96 = o_2;

#line 549
    float _S97 = tmax_0;
    for(;;)
    {

#line 550
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 550
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S96;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S97;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_26->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 559
            bool _S98 = ((&q_0)->next());

#line 559
            if(_S98)
            {
            }
            else
            {

#line 559
                break;
            }

#line 559
        }
        uint _S99 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 560
        if(_S99 != 1U)
        {

#line 561
            return false;
        }

#line 562
        if(_S95)
        {

#line 563
            return true;
        }

#line 564
        uint _S100 = ((&q_0)->get_committed_instance_id());

#line 564
        uint _S101 = ((&q_0)->get_committed_primitive_id());

#line 564
        float2 _S102 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 564
        float _S103 = opacityAt_0(_S100, _S101, _S102, kernelContext_26);
        if(_S103 >= 1.0f)
        {

#line 566
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S96.x))) * 73856093U) ^ ((as_type<uint>((_S96.y))) * 19349663U)) ^ ((as_type<uint>((_S96.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S103)
        {

#line 575
            return true;
        }

#line 576
        float _S104 = ((&q_0)->get_committed_distance());

#line 576
        float adv_0 = _S104 + 9.9999997473787516e-05f;
        float3 _S105 = _S96 + d_4 * float3(adv_0) ;
        float _S106 = _S97 - adv_0;
        if(_S106 <= 0.0f)
        {

#line 580
            return false;
        }

#line 550
        layer_0 = layer_0 + 1U;

#line 550
        _S96 = _S105;

#line 550
        _S97 = _S106;

#line 550
    }

#line 582
    return true;
}


#line 146
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_5 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 139
float G1_0(float cosT_0, float alpha_1)
{
    float c2_0 = cosT_0 * cosT_0;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_0) / max(c2_0, 9.99999993922529029e-09f))));
}


#line 153
float3 schlick_0(float3 f0_0, float c_4)
{
    float m_0 = 1.0f - saturate(c_4);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 351
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_27)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S107 = min(uint(x_3), 30U);
    uint _S108 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S107);
    float fy_1 = y_2 - float(_S108);
    uint _S109 = _S108 * 32U + _S107;

#line 359
    float _S110 = albedoAt_0(_S109, kernelContext_27);

#line 359
    float _S111 = albedoAt_0(_S109 + 1U, kernelContext_27);

#line 359
    float a_3 = mix(_S110, _S111, fx_1);
    uint _S112 = (_S108 + 1U) * 32U + _S107;

#line 360
    float _S113 = albedoAt_0(_S112, kernelContext_27);

#line 360
    float _S114 = albedoAt_0(_S112 + 1U, kernelContext_27);
    return mix(a_3, mix(_S113, _S114, fx_1), fy_1);
}


#line 325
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


#line 368
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_28)
{
    if(kernelContext_28->params_0[int(29)] == 0U)
    {

#line 371
        return float3(1.0f) ;
    }

#line 371
    float3 _S115 = s_4->albedo_0;

#line 371
    float _S116 = ggxAlbedo_0(cosO_3, s_4->alpha_3, kernelContext_28);
    return float3(1.0f)  + _S115 * float3((1.0f / max(_S116, 0.05000000074505806f) - 1.0f)) ;
}


#line 416
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 343
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 426
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_29)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S117 = max(dot(woL_0, hh_0), 0.0f);

    float _S118 = hh_0.z;

#line 431
    float _S119 = woL_0.z;

#line 431
    float _S120 = wiL_0.z;

#line 431
    float _S121 = 4.0f * _S119;

#line 431
    float core_0 = D_0(_S118, s_5->alpha_3) * G1_0(_S119, s_5->alpha_3) * G1_0(_S120, s_5->alpha_3) / _S121;

#line 431
    float _S122 = s_5->transmission_1;

    thread Lobes_0 l_0;

#line 433
    float _S123 = s_5->metallic_0;

#line 433
    float3 _S124 = s_5->albedo_0;
    float3 _S125 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S117);

#line 434
    float3 _S126 = multiscatterFactor_0(s_5, _S119, kernelContext_29);
    float _S127 = 1.0f - _S123;

#line 435
    float _S128 = 1.0f - _S122;

#line 434
    (&l_0)->specular_1 = _S125 * _S126 * float3(core_0)  + float3((_S127 * (_S122 * fresnelDielectric_0(_S117, s_5->eta_1) * s_5->tComp_0 + _S128 * fresnelDielectric_0(_S117, s_5->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S127 * _S128 * (1.0f - s_5->fSel_0)))  * _S124 * float3((_S120 / 3.1415927410125732f)) ;

#line 436
    float _S129 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 438
        float3 _S130 = float3((1.0f - _S129)) ;

        (&l_0)->specular_1 = _S130 * (&l_0)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S119, _S120, _S118, s_5->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S130;

#line 438
    }

#line 438
    float _S131 = s_5->coat_0;

#line 443
    if((s_5->coat_0) > 0.0f)
    {

#line 443
        float3 _S132 = float3((1.0f - s_5->coatP_0)) ;

#line 449
        (&l_0)->specular_1 = _S132 * (&l_0)->specular_1 + float3((_S131 * fresnelDielectric_0(_S117, 1.5f) * (D_0(_S118, s_5->coatAlpha_0) * G1_0(_S119, s_5->coatAlpha_0) * G1_0(_S120, s_5->coatAlpha_0) / _S121))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S132;

#line 443
    }

#line 452
    return l_0;
}


#line 480
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_4, uint cls_3, float3 c_5, float3 cd_0, float3 cs_0)
{
    this_3->total_0 = this_3->total_0 + c_5;
    if(depth_4 == 0U)
    {
        this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
        this_3->specular_0 = this_3->specular_0 + cs_0;

#line 483
    }
    else
    {



        Parts_file_0(this_3, depth_4, cls_3, cd_0 + cs_0);

#line 483
    }

#line 490
    return;
}


#line 237
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_30)
{

#line 237
    bool _S133;

    if(any(isnan(u_1)))
    {

#line 239
        _S133 = true;

#line 239
    }
    else
    {

#line 239
        _S133 = any(isinf(u_1));

#line 239
    }

#line 239
    if(_S133)
    {

#line 239
        _S133 = true;

#line 239
    }
    else
    {

#line 239
        _S133 = any(isnan(s_6));

#line 239
    }

#line 239
    if(_S133)
    {

#line 239
        _S133 = true;

#line 239
    }
    else
    {

#line 239
        _S133 = any(isinf(s_6));

#line 239
    }

#line 239
    if(_S133)
    {

#line 240
        return;
    }

#line 241
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_6);
    float device* _S134 = kernelContext_30->lighting_0+o_3;

#line 244
    *_S134 = *_S134 + u_1.x;
    float device* _S135 = kernelContext_30->lighting_0+(o_3 + 1U);

#line 245
    *_S135 = *_S135 + u_1.y;
    float device* _S136 = kernelContext_30->lighting_0+(o_3 + 2U);

#line 246
    *_S136 = *_S136 + u_1.z;
    float device* _S137 = kernelContext_30->lighting_0+(o_3 + 3U);

#line 247
    *_S137 = *_S137 + w_4;
    float device* _S138 = kernelContext_30->lighting_0+(o_3 + 4U);

#line 248
    *_S138 = *_S138 + w_4 * r_3;
    float device* _S139 = kernelContext_30->lighting_0+(o_3 + 5U);

#line 249
    *_S139 = *_S139 + s_6.x;
    float device* _S140 = kernelContext_30->lighting_0+(o_3 + 6U);

#line 250
    *_S140 = *_S140 + s_6.y;
    float device* _S141 = kernelContext_30->lighting_0+(o_3 + 7U);

#line 251
    *_S141 = *_S141 + s_6.z;
    float device* _S142 = kernelContext_30->lighting_0+(o_3 + 8U);

#line 252
    *_S142 = *_S142 + wd_0 * wi_0.x;
    float device* _S143 = kernelContext_30->lighting_0+(o_3 + 9U);

#line 253
    *_S143 = *_S143 + wd_0 * wi_0.y;
    float device* _S144 = kernelContext_30->lighting_0+(o_3 + 10U);

#line 254
    *_S144 = *_S144 + wd_0 * wi_0.z;
    float device* _S145 = kernelContext_30->lighting_0+(o_3 + 11U);

#line 255
    *_S145 = *_S145 + wd_0 * lit_0;
    return;
}


#line 846
void restirGbuffer_0(uint pixel_5, float3 p_4, float3 n_2, KernelContext_0 thread* kernelContext_31)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_31->params_0[int(6)] & 1U);
    *(kernelContext_31->restir_0+(co_1 + 8U)) = p_4.x;
    *(kernelContext_31->restir_0+(co_1 + 9U)) = p_4.y;
    *(kernelContext_31->restir_0+(co_1 + 10U)) = p_4.z;
    *(kernelContext_31->restir_0+(co_1 + 11U)) = n_2.x;
    *(kernelContext_31->restir_0+(co_1 + 12U)) = n_2.y;
    *(kernelContext_31->restir_0+(co_1 + 13U)) = n_2.z;
    *(kernelContext_31->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    return;
}


#line 455
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_32)
{

#line 455
    Lobes_0 _S146 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_32);


    return _S146.specular_1 + _S146.diffuse_0;
}


#line 862
void restirGIPrepare_0(uint pixel_6, float3 p_5, float3 n_3, float pHitT_0, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_33)
{
    uint w_5 = kernelContext_33->params_0[int(0)];
    uint _S147 = kernelContext_33->params_0[int(6)] & 1U;
    float _S148 = float(max(kernelContext_33->params_0[int(38)], 1U));



    float3 _S149 = float3(0.0f) ;

#line 870
    float pSel_0;

#line 870
    float mTotal_0;

#line 870
    float wsum_0;

#line 870
    float3 cSel_0;

#line 870
    float3 xSel_0;

#line 870
    float3 nSel_0;

#line 870
    float3 lSel_0;

#line 870
    uint k_1;



    if(kernelContext_33->params_0[int(6)] > 0U)
    {
        uint _S150 = pixel_6 % w_5;

#line 876
        int nx_0 = int(_S150);
        uint _S151 = pixel_6 / w_5;

#line 877
        int ny_0 = int(_S151);

#line 877
        pSel_0 = 0.0f;

#line 877
        cSel_0 = _S149;

#line 877
        xSel_0 = _S149;

#line 877
        nSel_0 = _S149;

#line 877
        lSel_0 = _S149;

#line 877
        k_1 = 0U;

#line 877
        mTotal_0 = 0.0f;

#line 877
        wsum_0 = 0.0f;
        for(;;)
        {

#line 878
            if(k_1 < 3U)
            {
            }
            else
            {

#line 878
                break;
            }

#line 878
            bool _S152;

#line 878
            bool _S153;

#line 878
            bool _S154;

#line 878
            int ny_1;

#line 878
            int nx_1;



            if(k_1 > 0U)
            {
                float _S155 = Rng_next_0(rng_2);

#line 884
                int nx_2 = nx_0 + (int(_S155 * 13.0f) - int(6));
                float _S156 = Rng_next_0(rng_2);

#line 885
                int ny_2 = ny_0 + (int(_S156 * 13.0f) - int(6));
                if(nx_2 < int(0))
                {

#line 886
                    _S152 = true;

#line 886
                }
                else
                {

#line 886
                    _S152 = ny_2 < int(0);

#line 886
                }

#line 886
                if(_S152)
                {

#line 886
                    _S153 = true;

#line 886
                }
                else
                {

#line 886
                    _S153 = nx_2 >= int(w_5);

#line 886
                }

#line 886
                if(_S153)
                {

#line 886
                    _S154 = true;

#line 886
                }
                else
                {

#line 886
                    _S154 = ny_2 >= int(kernelContext_33->params_0[int(1)]);

#line 886
                }

#line 886
                if(_S154)
                {

#line 887
                    k_1 = k_1 + 1U;

#line 878
                    continue;
                }

#line 878
                ny_1 = ny_2;

#line 878
                nx_1 = nx_2;



            }
            else
            {

#line 882
                ny_1 = ny_0;

#line 882
                nx_1 = nx_0;

#line 882
            }

#line 889
            uint ro_0 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S147 ^ 1U);
            if((as_type<uint>((*(kernelContext_33->restir_0+(ro_0 + 14U))))) == 0U)
            {

#line 890
                _S152 = true;

#line 890
            }
            else
            {

#line 890
                _S152 = (as_type<uint>((*(kernelContext_33->restir_0+(ro_0 + 27U))))) == 0U;

#line 890
            }

#line 890
            if(_S152)
            {

#line 891
                k_1 = k_1 + 1U;

#line 878
                continue;
            }

#line 892
            float3 pq_0 = float3(*(kernelContext_33->restir_0+(ro_0 + 8U)), *(kernelContext_33->restir_0+(ro_0 + 9U)), *(kernelContext_33->restir_0+(ro_0 + 10U)));

            if((dot(float3(*(kernelContext_33->restir_0+(ro_0 + 11U)), *(kernelContext_33->restir_0+(ro_0 + 12U)), *(kernelContext_33->restir_0+(ro_0 + 13U))), n_3)) < 0.89999997615814209f)
            {

#line 894
                _S153 = true;

#line 894
            }
            else
            {

#line 894
                _S153 = (length(pq_0 - p_5)) > (0.05000000074505806f * max(pHitT_0, 0.0099999997764825821f));

#line 894
            }

#line 894
            if(_S153)
            {

#line 895
                k_1 = k_1 + 1U;

#line 878
                continue;
            }

#line 896
            float3 x2_0 = float3(*(kernelContext_33->restir_0+(ro_0 + 16U)), *(kernelContext_33->restir_0+(ro_0 + 17U)), *(kernelContext_33->restir_0+(ro_0 + 18U)));
            float3 n2_0 = float3(*(kernelContext_33->restir_0+(ro_0 + 19U)), *(kernelContext_33->restir_0+(ro_0 + 20U)), *(kernelContext_33->restir_0+(ro_0 + 21U)));
            float3 l2_0 = float3(*(kernelContext_33->restir_0+(ro_0 + 22U)), *(kernelContext_33->restir_0+(ro_0 + 23U)), *(kernelContext_33->restir_0+(ro_0 + 24U)));
            float _S157 = min(*(kernelContext_33->restir_0+(ro_0 + 26U)), _S148);
            float mTotal_1 = mTotal_0 + _S157;
            float3 toX_0 = x2_0 - p_5;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_3, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 908
                _S154 = true;

#line 908
            }
            else
            {

#line 908
                _S154 = dR_0 < 0.0010000000474974513f;

#line 908
            }

#line 908
            bool _S158;

#line 908
            if(_S154)
            {

#line 908
                _S158 = true;

#line 908
            }
            else
            {

#line 908
                _S158 = cosR_0 < 0.0010000000474974513f;

#line 908
            }

#line 908
            bool _S159;

#line 908
            if(_S158)
            {

#line 908
                _S159 = true;

#line 908
            }
            else
            {

#line 908
                _S159 = cosQ_0 < 0.0010000000474974513f;

#line 908
            }

#line 908
            if(_S159)
            {

#line 908
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 878
                continue;
            }

#line 910
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 910
            bool _S160;
            if(jac_0 > 10.0f)
            {

#line 911
                _S160 = true;

#line 911
            }
            else
            {

#line 911
                _S160 = jac_0 < 0.10000000149011612f;

#line 911
            }

#line 911
            if(_S160)
            {

#line 911
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 878
                continue;
            }

#line 878
            float3 _S161 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_33);

#line 913
            float3 c_6 = _S161 * l2_0;
            float phat_0 = lum_0(c_6);

#line 914
            bool _S162;
            if(phat_0 <= 0.0f)
            {

#line 915
                _S162 = true;

#line 915
            }
            else
            {

#line 915
                bool _S163 = occluded_0(p_5, wi_1, dR_0 * 0.99900001287460327f, kernelContext_33);

#line 915
                _S162 = _S163;

#line 915
            }

#line 915
            if(_S162)
            {

#line 915
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 878
                continue;
            }

#line 917
            float wgt_0 = phat_0 * *(kernelContext_33->restir_0+(ro_0 + 25U)) * _S157 * jac_0;
            float wsum_1 = wsum_0 + wgt_0;
            float _S164 = Rng_next_0(rng_2);

#line 919
            float pSel_1;

#line 919
            float3 cSel_1;

#line 919
            float3 xSel_1;

#line 919
            float3 nSel_1;

#line 919
            float3 lSel_1;

#line 919
            if((_S164 * wsum_1) < wgt_0)
            {

#line 919
                pSel_1 = phat_0;

#line 919
                cSel_1 = c_6;

#line 919
                xSel_1 = x2_0;

#line 919
                nSel_1 = n2_0;

#line 919
                lSel_1 = l2_0;

#line 919
            }
            else
            {

#line 919
                pSel_1 = pSel_0;

#line 919
                cSel_1 = cSel_0;

#line 919
                xSel_1 = xSel_0;

#line 919
                nSel_1 = nSel_0;

#line 919
                lSel_1 = lSel_0;

#line 919
            }

#line 919
            pSel_0 = pSel_1;

#line 919
            cSel_0 = cSel_1;

#line 919
            xSel_0 = xSel_1;

#line 919
            nSel_0 = nSel_1;

#line 919
            lSel_0 = lSel_1;

#line 919
            mTotal_0 = mTotal_1;

#line 919
            wsum_0 = wsum_1;

#line 878
            k_1 = k_1 + 1U;

#line 878
        }

#line 874
    }
    else
    {

#line 874
        pSel_0 = 0.0f;

#line 874
        cSel_0 = _S149;

#line 874
        xSel_0 = _S149;

#line 874
        nSel_0 = _S149;

#line 874
        lSel_0 = _S149;

#line 874
        wsum_0 = 0.0f;

#line 874
        mTotal_0 = 0.0f;

#line 874
    }

#line 929
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_33->restir_0+so_0) = wsum_0;
    *(kernelContext_33->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_33->restir_0+(so_0 + 2U)) = pSel_0;

#line 932
    k_1 = 0U;
    for(;;)
    {

#line 933
        if(k_1 < 3U)
        {
        }
        else
        {

#line 933
            break;
        }
        *(kernelContext_33->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 933
        k_1 = k_1 + 1U;

#line 933
    }

#line 940
    *(kernelContext_33->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 291
uint sampleAlias_0(float device* table_0, uint base_2, uint n_4, float u_2)
{
    float x_4 = u_2 * float(n_4);
    uint _S165 = min(uint(x_4), n_4 - 1U);

    uint _S166 = base_2 + 2U * _S165;

#line 296
    uint _S167;

#line 296
    if((x_4 - float(_S165)) < table_0[_S166])
    {

#line 296
        _S167 = _S165;

#line 296
    }
    else
    {

#line 296
        _S167 = (as_type<uint>((table_0[_S166 + 1U])));

#line 296
    }

#line 296
    return _S167;
}


#line 688
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_6, float3 n_5, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_34)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_34->emitters_0[o_4], kernelContext_34->emitters_0[o_4 + 1U], kernelContext_34->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_34->emitters_0[o_4 + 3U], kernelContext_34->emitters_0[o_4 + 4U], kernelContext_34->emitters_0[o_4 + 5U]);
    float3 c_7 = float3(kernelContext_34->emitters_0[o_4 + 6U], kernelContext_34->emitters_0[o_4 + 7U], kernelContext_34->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_6;
    float d2_0 = dot(toL_0, toL_0);
    float _S168 = sqrt(d2_0);

#line 696
    *dist_0 = _S168;
    float3 _S169 = toL_0 / float3(max(_S168, 9.99999997475242708e-07f)) ;

#line 697
    *wi_2 = _S169;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_7 - a_4)), _S169));
    *cosi_1 = dot(n_5, _S169);
    *g_0 = float3(kernelContext_34->emitters_0[o_4 + 9U], kernelContext_34->emitters_0[o_4 + 10U], kernelContext_34->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_34->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_34->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 703
    bool _S170;

    if((*cosi_1) > 0.0f)
    {

#line 705
        _S170 = cosl_0 > 9.9999997473787516e-06f;

#line 705
    }
    else
    {

#line 705
        _S170 = false;

#line 705
    }

#line 705
    if(_S170)
    {

#line 705
        _S170 = d2_0 > 9.999999960041972e-13f;

#line 705
    }
    else
    {

#line 705
        _S170 = false;

#line 705
    }

#line 705
    if(_S170)
    {

#line 705
        _S170 = ((as_type<uint>((kernelContext_34->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 705
    }
    else
    {

#line 705
        _S170 = false;

#line 705
    }

#line 705
    return _S170;
}


#line 507
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S171 = woL_3.z;

#line 511
    float _S172 = hh_1.z;

#line 511
    float _S173 = 4.0f * _S171;

    float _S174 = 1.0f - s_8->metallic_0;

#line 513
    float _S175 = 1.0f - s_8->transmission_1;
    float _S176 = wiL_2.z;
    float q_1 = (s_8->metallic_0 + _S174 * (s_8->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_8->eta_1) + _S175 * s_8->fSel_0)) * (G1_0(_S171, s_8->alpha_3) * D_0(_S172, s_8->alpha_3) / _S173) + _S174 * _S175 * (1.0f - s_8->fSel_0) * _S176 / 3.1415927410125732f;

#line 515
    float _S177 = s_8->sheenP_0;

#line 515
    float q_2;
    if((s_8->sheenP_0) > 0.0f)
    {

#line 516
        q_2 = (1.0f - _S177) * q_1 + _S177 * _S176 / 3.1415927410125732f;

#line 516
    }
    else
    {

#line 516
        q_2 = q_1;

#line 516
    }

    if((s_8->coat_0) > 0.0f)
    {

#line 518
        q_2 = (1.0f - s_8->coatP_0) * q_2 + s_8->coatP_0 * (G1_0(_S171, s_8->coatAlpha_0) * D_0(_S172, s_8->coatAlpha_0) / _S173);

#line 518
    }

#line 523
    return q_2;
}


#line 709
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 709
    float _S178 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S179 = plsa_1 * plsa_1;

#line 712
    return _S179 / max(_S179 + _S178 * _S178, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 729
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, float3 p_7, float3 n_6, float pHitT_1, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_35)
{

#line 729
    uint selE_0;

#line 729
    float q_3;

#line 729
    float phat_1;

#line 729
    float selPhat_0;

#line 729
    float3 selX_0;

#line 729
    bool _S180;

    uint w_6 = kernelContext_35->params_0[int(0)];
    uint cur_0 = kernelContext_35->params_0[int(6)] & 1U;
    uint _S181 = kernelContext_35->params_0[int(23)];
    float _S182 = float(max(kernelContext_35->params_0[int(38)], 1U));



    float3 _S183 = float3(0.0f) ;

#line 738
    uint selE_1 = 0U;

#line 738
    float selPhat_1 = 0.0f;

#line 738
    float3 selX_1 = _S183;

#line 738
    uint k_2 = 0U;

#line 738
    float mTotal_2 = 0.0f;

#line 738
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 740
        if(k_2 < (max(kernelContext_35->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 740
            break;
        }
        float ue_0 = Rng_next_0(rng_3);
        float ua_0 = Rng_next_0(rng_3);
        float ub_0 = Rng_next_0(rng_3);
        uint lo_0 = sampleAlias_0(kernelContext_35->emitCdf_0, 0U, _S181, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_35->emitters_0[o_5], kernelContext_35->emitters_0[o_5 + 1U], kernelContext_35->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_35->emitters_0[o_5 + 3U], kernelContext_35->emitters_0[o_5 + 4U], kernelContext_35->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_35->emitters_0[o_5 + 6U], kernelContext_35->emitters_0[o_5 + 7U], kernelContext_35->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_35->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 753
            q_3 = kernelContext_35->emitters_0[o_5 + 13U] / area_0;

#line 753
        }
        else
        {

#line 753
            q_3 = 0.0f;

#line 753
        }
        thread float3 wi_3;

#line 754
        thread float3 g_1;
        thread float dist_1;

#line 755
        thread float cosi_2;

#line 755
        thread float plsa_2;

        if(q_3 > 0.0f)
        {

#line 757
            bool _S184 = restirLight_0(lo_0, recv_1, x_7, p_7, n_6, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_35);

#line 757
            _S180 = _S184;

#line 757
        }
        else
        {

#line 757
            _S180 = false;

#line 757
        }

#line 757
        if(_S180)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 759
            float3 _S185 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_35);
            float _S186 = lum_0(_S185 * g_1);

#line 760
            float _S187 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 760
            phat_1 = _S186 * _S187;

#line 757
        }
        else
        {

#line 757
            phat_1 = 0.0f;

#line 757
        }

#line 762
        float wgt_1 = phat_1 / max(q_3, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S188 = Rng_next_0(rng_3);

#line 767
            if((_S188 * wsum_3) < wgt_1)
            {

#line 767
                selE_0 = lo_0 + 1U;

#line 767
                selPhat_0 = phat_1;

#line 767
                selX_0 = x_7;

#line 767
            }
            else
            {

#line 767
                selE_0 = selE_1;

#line 767
                selPhat_0 = selPhat_1;

#line 767
                selX_0 = selX_1;

#line 767
            }

#line 767
            selE_1 = selE_0;

#line 767
            selPhat_1 = selPhat_0;

#line 767
            selX_1 = selX_0;

#line 767
            wsum_2 = wsum_3;

#line 764
        }

#line 740
        k_2 = k_2 + 1U;

#line 740
        mTotal_2 = mTotal_3;

#line 740
    }

#line 775
    if(kernelContext_35->params_0[int(6)] > 0U)
    {
        uint _S189 = pixel_7 % w_6;

#line 777
        int nx_3 = int(_S189);
        uint _S190 = pixel_7 / w_6;

#line 778
        int ny_3 = int(_S190);

#line 778
        k_2 = 0U;
        for(;;)
        {

#line 779
            if(k_2 < 3U)
            {
            }
            else
            {

#line 779
                break;
            }

#line 779
            bool _S191;

#line 779
            int ny_4;

#line 779
            int nx_4;



            if(k_2 > 0U)
            {
                float _S192 = Rng_next_0(rng_3);

#line 785
                int nx_5 = nx_3 + (int(_S192 * 13.0f) - int(6));
                float _S193 = Rng_next_0(rng_3);

#line 786
                int ny_5 = ny_3 + (int(_S193 * 13.0f) - int(6));
                if(nx_5 < int(0))
                {

#line 787
                    _S180 = true;

#line 787
                }
                else
                {

#line 787
                    _S180 = ny_5 < int(0);

#line 787
                }

#line 787
                if(_S180)
                {

#line 787
                    _S191 = true;

#line 787
                }
                else
                {

#line 787
                    _S191 = nx_5 >= int(w_6);

#line 787
                }

#line 787
                bool _S194;

#line 787
                if(_S191)
                {

#line 787
                    _S194 = true;

#line 787
                }
                else
                {

#line 787
                    _S194 = ny_5 >= int(kernelContext_35->params_0[int(1)]);

#line 787
                }

#line 787
                if(_S194)
                {

#line 788
                    k_2 = k_2 + 1U;

#line 779
                    continue;
                }

#line 779
                ny_4 = ny_5;

#line 779
                nx_4 = nx_5;



            }
            else
            {

#line 783
                ny_4 = ny_3;

#line 783
                nx_4 = nx_3;

#line 783
            }

#line 790
            uint ro_1 = restirBase_0(uint(ny_4) * w_6 + uint(nx_4), cur_0 ^ 1U);
            uint ei_0 = (as_type<uint>((*(kernelContext_35->restir_0+ro_1))));
            if((as_type<uint>((*(kernelContext_35->restir_0+(ro_1 + 14U))))) == 0U)
            {

#line 792
                _S180 = true;

#line 792
            }
            else
            {

#line 792
                _S180 = ei_0 == 0U;

#line 792
            }

#line 792
            if(_S180)
            {

#line 793
                k_2 = k_2 + 1U;

#line 779
                continue;
            }

#line 795
            float3 pp_0 = float3(*(kernelContext_35->restir_0+(ro_1 + 8U)), *(kernelContext_35->restir_0+(ro_1 + 9U)), *(kernelContext_35->restir_0+(ro_1 + 10U)));
            if((dot(float3(*(kernelContext_35->restir_0+(ro_1 + 11U)), *(kernelContext_35->restir_0+(ro_1 + 12U)), *(kernelContext_35->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
            {

#line 796
                _S191 = true;

#line 796
            }
            else
            {

#line 796
                _S191 = (length(pp_0 - p_7)) > (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 796
            }

#line 796
            if(_S191)
            {

#line 797
                k_2 = k_2 + 1U;

#line 779
                continue;
            }

#line 798
            float3 xc_0 = float3(*(kernelContext_35->restir_0+(ro_1 + 1U)), *(kernelContext_35->restir_0+(ro_1 + 2U)), *(kernelContext_35->restir_0+(ro_1 + 3U)));
            float _S195 = min(*(kernelContext_35->restir_0+(ro_1 + 5U)), _S182);
            thread float3 wi_4;

#line 800
            thread float3 g_2;
            thread float dist_2;

#line 801
            thread float cosi_3;

#line 801
            thread float plsa_3;

#line 801
            bool _S196 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_7, n_6, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_35);

            if(_S196)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 805
                float3 _S197 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_35);
                float _S198 = lum_0(_S197 * g_2);

#line 806
                float _S199 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 806
                q_3 = _S198 * _S199;

#line 803
            }
            else
            {

#line 803
                q_3 = 0.0f;

#line 803
            }

#line 808
            float wgt_2 = q_3 * *(kernelContext_35->restir_0+(ro_1 + 4U)) * _S195;
            float mTotal_4 = mTotal_2 + _S195;
            if(wgt_2 > 0.0f)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S200 = Rng_next_0(rng_3);

#line 813
                if((_S200 * wsum_4) < wgt_2)
                {

#line 813
                    selE_0 = ei_0;

#line 813
                    phat_1 = q_3;

#line 813
                    selX_0 = xc_0;

#line 813
                }
                else
                {

#line 813
                    selE_0 = selE_1;

#line 813
                    phat_1 = selPhat_1;

#line 813
                    selX_0 = selX_1;

#line 813
                }

#line 813
                selPhat_0 = wsum_4;

#line 810
            }
            else
            {

#line 810
                selE_0 = selE_1;

#line 810
                phat_1 = selPhat_1;

#line 810
                selX_0 = selX_1;

#line 810
                selPhat_0 = wsum_2;

#line 810
            }

#line 810
            selE_1 = selE_0;

#line 810
            selPhat_1 = phat_1;

#line 810
            selX_1 = selX_0;

#line 810
            mTotal_2 = mTotal_4;

#line 810
            wsum_2 = selPhat_0;

#line 779
            k_2 = k_2 + 1U;

#line 779
        }

#line 775
    }

#line 822
    thread RestirPick_0 r_4;
    if(selE_1 != 0U)
    {

#line 823
        _S180 = selPhat_1 > 0.0f;

#line 823
    }
    else
    {

#line 823
        _S180 = false;

#line 823
    }

#line 823
    (&r_4)->valid_0 = _S180;
    (&r_4)->e_1 = selE_1;
    (&r_4)->x_6 = selX_1;
    if(_S180)
    {

#line 826
        selPhat_1 = wsum_2 / (mTotal_2 * selPhat_1);

#line 826
    }
    else
    {

#line 826
        selPhat_1 = 0.0f;

#line 826
    }

#line 826
    (&r_4)->W_0 = selPhat_1;
    (&r_4)->occ_0 = false;
    if((&r_4)->valid_0)
    {
        thread float3 wi_5;

#line 830
        thread float3 g_3;
        thread float dist_3;

#line 831
        thread float cosi_4;

#line 831
        thread float plsa_4;

#line 831
        bool _S201 = restirLight_0(selE_1 - 1U, recv_1, selX_1, p_7, n_6, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_35);

#line 831
        bool _S202 = occluded_0(p_7, wi_5, dist_3 * 0.99900001287460327f, kernelContext_35);

        (&r_4)->occ_0 = _S202;

#line 828
    }

#line 835
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_35->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_35->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_35->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_35->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S203 = kernelContext_35->restir_0+(co_2 + 4U);

#line 840
    if((&r_4)->occ_0)
    {

#line 840
        selPhat_1 = 0.0f;

#line 840
    }
    else
    {

#line 840
        selPhat_1 = (&r_4)->W_0;

#line 840
    }

#line 840
    *_S203 = selPhat_1;
    *(kernelContext_35->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 299
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_36)
{
    uint w_7 = kernelContext_36->params_0[int(24)];
    uint h_5 = kernelContext_36->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_36->envMarginal_0, 0U, h_5, u1_0);
    uint i_7 = sampleAlias_0(kernelContext_36->envCond_0, j_4 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_7) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_0 = sin(theta_0);

#line 307
    float3 _S204 = envTexel_0(i_7, j_4, kernelContext_36);
    *le_0 = _S204;
    float _S205 = lum_0(_S204);

#line 309
    float _S206 = pf_0(26U, kernelContext_36);

#line 309
    *pdf_0 = _S205 * _S206;
    return float3(st_0 * sin(phi_0), cos(theta_0), - st_0 * cos(phi_0));
}


#line 94
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_37)
{

#line 94
    float _S207 = pf_0(45U, kernelContext_37);

#line 94
    float _S208 = pf_0(46U, kernelContext_37);

#line 94
    float _S209 = pf_0(47U, kernelContext_37);

#line 94
    float _S210 = pf_0(48U, kernelContext_37);

#line 94
    return float4(_S207, _S208, _S209, _S210);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_8, KernelContext_0 thread* kernelContext_38)
{

#line 53
    float4 _S211 = nrcBounds_0(kernelContext_38);

#line 53
    return saturate((p_8 - _S211.xyz) * float3(_S211.w) );
}


#line 29
float nrcLevelRes_0(uint l_1)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_1)));
}


#line 24
uint nrcHash_0(uint3 c_8, uint level_0)
{
    return ((((c_8.x) ^ (c_8.y * 2654435761U)) ^ (c_8.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_3, uint level_1, uint k_3, uint thread* slot_1, float thread* w_8)
{

    float3 s_9 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_9);
    float3 t_2 = s_9 - f_2;
    uint _S212 = k_3 & 1U;

#line 47
    uint _S213 = (k_3 >> 1U) & 1U;

#line 47
    uint _S214 = (k_3 >> 2U) & 1U;
    uint3 c_9 = uint3(f_2) + uint3(_S212, _S213, _S214);

#line 48
    float _S215;
    if(_S212 != 0U)
    {

#line 49
        _S215 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S215 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S216;

#line 49
    if(_S213 != 0U)
    {

#line 49
        _S216 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S216 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S217 = _S215 * _S216;

#line 49
    if(_S214 != 0U)
    {

#line 49
        _S215 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S215 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_8 = _S217 * _S215;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_9, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S218;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S218 = x_8;

#line 55
    }
    else
    {

#line 55
        _S218 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S218;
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
NrcAct_0 nrcForward_0(float3 p_9, float3 n_7, KernelContext_0 thread* kernelContext_39)
{

#line 57
    uint k_4;

#line 57
    float f0_1;

    thread NrcAct_0 a_5;

#line 59
    float3 _S219 = nrcUnit_0(p_9, kernelContext_39);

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
            nrcCorner_0(_S219, l_2, k_4, &slot_2, &w_9);
            float f0_2 = f0_1 + w_9 * *(kernelContext_39->restir_0+slot_2);
            float f1_1 = f1_0 + w_9 * *(kernelContext_39->restir_0+(slot_2 + 1U));

#line 64
            k_4 = k_4 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S220 = 2U * l_2;

#line 72
        (&a_5)->x_9[_S220] = f0_1;
        (&a_5)->x_9[_S220 + 1U] = f1_0;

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
        float device* _S221 = kernelContext_39->restir_0+(524896U + j_5);

#line 79
        k_4 = 0U;

#line 79
        f0_1 = *_S221;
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
            float s_10 = f0_1 + *(kernelContext_39->restir_0+(524288U + j_5 * 19U + k_4)) * (&a_5)->x_9[k_4];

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
        float device* _S222 = kernelContext_39->restir_0+(525952U + j_5);

#line 86
        k_4 = 0U;

#line 86
        f0_1 = *_S222;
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
            float s_11 = f0_1 + *(kernelContext_39->restir_0+(524928U + j_5 * 32U + k_4)) * (&a_5)->a1_0[k_4];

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
        float device* _S223 = kernelContext_39->restir_0+(526080U + o_6);

#line 93
        k_4 = 0U;

#line 93
        f0_1 = *_S223;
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
            float s_12 = f0_1 + *(kernelContext_39->restir_0+(525984U + o_6 * 32U + k_4)) * (&a_5)->a2_1[k_4];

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

float3 nrcQuery_0(float3 p_10, float3 n_8, KernelContext_0 thread* kernelContext_40)
{

#line 102
    NrcAct_0 _S224 = nrcForward_0(p_10, n_8, kernelContext_40);

#line 102
    return _S224.y_3;
}


#line 180 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_5, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_5 * wo_0.x, alpha_5 * wo_0.y, wo_0.z));
    float _S225 = vh_0.x;

#line 183
    float _S226 = vh_0.y;

#line 183
    float lensq_0 = _S225 * _S225 + _S226 * _S226;

#line 183
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 184
        t1_0 = float3(- _S226, _S225, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 184
    }
    else
    {

#line 184
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 184
    }

    float r_5 = sqrt(u1_1);
    float phi_1 = 6.2831854820251465f * u2_1;
    float a_6 = r_5 * cos(phi_1);

    float s_13 = 0.5f * (1.0f + vh_0.z);
    float _S227 = 1.0f - a_6 * a_6;

#line 191
    float b_2 = (1.0f - s_13) * sqrt(_S227) + s_13 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S227 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_5 * nh_0.x, alpha_5 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 132
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 606
struct Hit_0
{
    bool hit_0;
    uint inst_2;
    uint prim_1;
    float t_3;
};


#line 953
bool shadePath_0(PathState_0 thread* st_1, const Hit_0 thread* hq_0, uint depth_5, uint pixel_8, KernelContext_0 thread* kernelContext_41)
{

#line 953
    uint k_5;

#line 953
    int chan_1;

#line 953
    bool alive_0;

#line 953
    bool _S228;

#line 953
    float dist_4;

#line 953
    float vv_0;

#line 953
    float us_0;

#line 953
    float _S229;

#line 953
    float _S230;

#line 953
    float3 wi_6;

#line 953
    float3 li_0;

#line 953
    bool _S231;

#line 953
    bool _S232;

#line 953
    bool chooseEnv_0;

#line 953
    bool _S233;

#line 953
    bool track_0;

#line 953
    float _S234 = pf_0(20U, kernelContext_41);

#line 953
    float _S235 = pf_0(21U, kernelContext_41);

#line 953
    float _S236 = pf_0(22U, kernelContext_41);

    float3 _S237 = float3(_S234, _S235, _S236);
    bool _S238 = kernelContext_41->params_0[int(28)] != 0U;
    uint _S239 = kernelContext_41->params_0[int(5)];
    uint emitterCount_0 = kernelContext_41->params_0[int(23)];
    bool hasEnv_0 = kernelContext_41->params_0[int(24)] > 0U;

#line 959
    float _S240;

    if(hasEnv_0)
    {

#line 961
        if(emitterCount_0 > 0U)
        {

#line 961
            _S240 = 0.5f;

#line 961
        }
        else
        {

#line 961
            _S240 = 1.0f;

#line 961
        }

#line 961
    }
    else
    {

#line 961
        _S240 = 0.0f;

#line 961
    }
    thread Rng_0 rng_4;
    (&rng_4)->state_1 = st_1->rng_0;

#line 963
    uint cls_4 = st_1->cls_0;

#line 963
    float3 dir_1 = st_1->dir_0;

#line 963
    float3 org_1 = st_1->org_0;

#line 963
    int chan_2 = st_1->chan_0;

#line 963
    uint once_0 = 0U;

#line 963
    float3 thr_1 = st_1->thr_0;

#line 970
    for(;;)
    {

#line 970
        if(once_0 < 1U)
        {
        }
        else
        {

#line 970
            chan_1 = chan_2;

#line 970
            alive_0 = true;

#line 970
            break;
        }

#line 970
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 974
                alive_0 = depth_5 == 0U;

#line 974
            }
            else
            {

#line 974
                alive_0 = false;

#line 974
            }

#line 974
            if(alive_0)
            {

#line 974
                alive_0 = kernelContext_41->params_0[int(36)] != 0U;

#line 974
            }
            else
            {

#line 974
                alive_0 = false;

#line 974
            }

#line 974
            if(alive_0)
            {

#line 974
                restirClear_0(pixel_8, kernelContext_41);

#line 974
            }


            if(depth_5 == 0U)
            {

#line 977
                alive_0 = kernelContext_41->params_0[int(42)] != 0U;

#line 977
            }
            else
            {

#line 977
                alive_0 = false;

#line 977
            }

#line 977
            if(alive_0)
            {

#line 977
                chan_1 = chan_2;

#line 977
                alive_0 = false;


                break;
            }

            Parts_add_0(&st_1->parts_0, depth_5, cls_4, thr_1 * _S237);
            if(hasEnv_0)
            {

                if(st_1->misPrev_0)
                {
                    if(st_1->restir_1)
                    {

#line 989
                        alive_0 = depth_5 == 1U;

#line 989
                    }
                    else
                    {

#line 989
                        alive_0 = false;

#line 989
                    }

#line 989
                    if(alive_0)
                    {

#line 989
                        _S240 = 1.0f;

#line 989
                    }

#line 989
                    float _S241 = envPdf_0(dir_1, kernelContext_41);

#line 989
                    float pl_0 = _S240 * _S241;
                    float den_0 = st_1->qPrev_0 * st_1->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 991
                        _S240 = st_1->qPrev_0 * st_1->qPrev_0 / den_0;

#line 991
                    }
                    else
                    {

#line 991
                        _S240 = 1.0f;

#line 991
                    }

#line 991
                    wB_0 = _S240;

#line 987
                }
                else
                {

#line 987
                    wB_0 = 1.0f;

#line 987
                }

#line 987
                float3 _S242 = envRadiance_0(dir_1, kernelContext_41);

#line 993
                Parts_add_0(&st_1->parts_0, depth_5, cls_4, thr_1 * _S242 * float3(wB_0) );

#line 984
            }

#line 984
            chan_1 = chan_2;

#line 984
            alive_0 = false;

#line 995
            break;
        }

#line 995
        uint _S243 = hq_0->inst_2;


        uint inst_3 = hq_0->inst_2 * 16U;

#line 998
        uint _S244 = hq_0->prim_1;
        uint tri_1 = kernelContext_41->instances_0[inst_3 + 1U] + 3U * hq_0->prim_1;
        uint vo_1 = kernelContext_41->instances_0[inst_3];
        uint _S245 = inst_3 + 4U;

#line 1001
        float3 _S246 = vertexPos_0(kernelContext_41->indices_0[tri_1] + vo_1, kernelContext_41);

#line 1001
        float3 _S247 = transformPoint_0(_S245, _S246, kernelContext_41);
        uint _S248 = tri_1 + 1U;

#line 1002
        float3 _S249 = vertexPos_0(kernelContext_41->indices_0[_S248] + vo_1, kernelContext_41);

#line 1002
        float3 _S250 = transformPoint_0(_S245, _S249, kernelContext_41);
        uint _S251 = tri_1 + 2U;

#line 1003
        float3 _S252 = vertexPos_0(kernelContext_41->indices_0[_S251] + vo_1, kernelContext_41);

#line 1003
        float3 _S253 = transformPoint_0(_S245, _S252, kernelContext_41);

        float3 _S254 = _S250 - _S247;

#line 1005
        float3 _S255 = _S253 - _S247;

#line 1005
        float3 _S256 = cross(_S254, _S255);

#line 1005
        float3 nOut_0 = normalize(_S256);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1007
        float3 ng_0;
        if(outside_1)
        {

#line 1008
            ng_0 = nOut_0;

#line 1008
        }
        else
        {

#line 1008
            ng_0 = - nOut_0;

#line 1008
        }

#line 1008
        float _S257 = hq_0->t_3;

        st_1->pathLen_0 = st_1->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S257) ;

#line 1017
        float3 e3_0 = hit_1 - _S247;
        float d11_0 = dot(_S254, _S254);
        float d12_0 = dot(_S254, _S255);
        float d22_0 = dot(_S255, _S255);
        float _S258 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S259 = dot(e3_0, _S254);

#line 1022
        float _S260 = dot(e3_0, _S255);

#line 1022
        float b1_0 = (d22_0 * _S259 - d12_0 * _S260) / _S258;
        float b2_0 = (d11_0 * _S260 - d12_0 * _S259) / _S258;

        if(kernelContext_41->params_0[int(81)] != 0U)
        {

#line 1025
            float _S261 = opacityAt_0(_S243, _S244, float2(b1_0, b2_0), kernelContext_41);


            if(_S261 < 1.0f)
            {

#line 1028
                float _S262 = Rng_next_0(&rng_4);

#line 1028
                alive_0 = _S262 >= _S261;

#line 1028
            }
            else
            {

#line 1028
                alive_0 = false;

#line 1028
            }

#line 1028
            if(alive_0)
            {

#line 1028
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1028
                chan_1 = chan_2;

#line 1028
                alive_0 = true;


                break;
            }

#line 1025
        }

#line 1035
        float3 p_11 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S263 = depth_5 == 1U;

#line 1036
        if(_S263)
        {

#line 1036
            alive_0 = st_1->gi_0;

#line 1036
        }
        else
        {

#line 1036
            alive_0 = false;

#line 1036
        }

#line 1036
        if(alive_0)
        {

            uint _S264 = restirBase_0(pixel_8, kernelContext_41->params_0[int(6)] & 1U);

#line 1039
            k_5 = 0U;
            for(;;)
            {

#line 1040
                if(k_5 < 3U)
                {
                }
                else
                {

#line 1040
                    break;
                }
                *(kernelContext_41->restir_0+(_S264 + 16U + k_5)) = hit_1[k_5];
                *(kernelContext_41->restir_0+(_S264 + 19U + k_5)) = ng_0[k_5];

#line 1040
                k_5 = k_5 + 1U;

#line 1040
            }

#line 1045
            *(kernelContext_41->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1036
        }

#line 1050
        float _S265 = 1.0f - b1_0 - b2_0;

#line 1050
        float3 _S266 = vertexNormal_0(kernelContext_41->indices_0[tri_1] + vo_1, kernelContext_41);

#line 1050
        float3 _S267 = float3(_S265)  * _S266;

#line 1050
        float3 _S268 = vertexNormal_0(kernelContext_41->indices_0[_S248] + vo_1, kernelContext_41);

#line 1050
        float3 _S269 = _S267 + float3(b1_0)  * _S268;

#line 1050
        float3 _S270 = vertexNormal_0(kernelContext_41->indices_0[_S251] + vo_1, kernelContext_41);

#line 1050
        float3 nsObj_0 = _S269 + float3(b2_0)  * _S270;

#line 1050
        float3 ns_0;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1052
            float3 _S271 = transformNormal_0(_S245, nsObj_0, kernelContext_41);

            float3 ns_1 = normalize(_S271);
            if((dot(ns_1, nOut_0)) < 0.0f)
            {

#line 1055
                ns_0 = - ns_1;

#line 1055
            }
            else
            {

#line 1055
                ns_0 = ns_1;

#line 1055
            }

#line 1052
        }
        else
        {

#line 1052
            ns_0 = nOut_0;

#line 1052
        }

#line 1052
        float3 _S272;

#line 1058
        if(outside_1)
        {

#line 1058
            _S272 = ns_0;

#line 1058
        }
        else
        {

#line 1058
            _S272 = - ns_0;

#line 1058
        }

        uint mi_1 = kernelContext_41->instances_0[inst_3 + 2U] * 24U;
        float3 albedo_1 = float3(kernelContext_41->materials_0[mi_1], kernelContext_41->materials_0[mi_1 + 1U], kernelContext_41->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_41->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_41->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_41->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_41->materials_0[mi_1 + 13U]);
        float2 _S273 = float2(1.0f) ;
        float3 _S274 = float3(1.0f) ;

#line 1068
        float3 albedo_2;

#line 1068
        float3 texEmission_0;

#line 1068
        float3 n_9;

#line 1068
        float3 n_10;

#line 1068
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[tri_1] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S275 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S248] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S248] + vo_1) + 1U]) - uv0_1;

#line 1074
            float2 _S276 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S251] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S251] + vo_1) + 1U]) - uv0_1;

#line 1074
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S275 + float2(b2_0)  * _S276;


            float _S277 = _S275.x;

#line 1077
            float _S278 = _S276.y;

#line 1077
            float _S279 = _S277 * _S278;

#line 1077
            float _S280 = _S275.y;

#line 1077
            float _S281 = _S276.x;

#line 1077
            float uvPerWorld_0 = sqrt(abs(_S279 - _S280 * _S281) / max(length(_S256), 9.99999968265522539e-21f));
            float _S282 = st_1->pathLen_0;

#line 1078
            float _S283 = pf_0(27U, kernelContext_41);

#line 1078
            float footprint_1 = _S282 * _S283 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1079
                float3 _S284 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1079
                albedo_2 = albedo_1 * _S284;

#line 1079
            }
            else
            {

#line 1079
                albedo_2 = albedo_1;

#line 1079
            }

            if(texMR_0 > 0U)
            {

#line 1081
                float3 _S285 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1081
                texRM_0 = _S285.yz;

#line 1081
            }
            else
            {

#line 1081
                texRM_0 = _S273;

#line 1081
            }

            if(texEm_0 > 0U)
            {

#line 1083
                float3 _S286 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1083
                texEmission_0 = _S286;

#line 1083
            }
            else
            {

#line 1083
                texEmission_0 = _S274;

#line 1083
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S279 - _S281 * _S280;

#line 1088
                float3 _S287 = float3(det_0) ;
                float3 dPdu_0 = (_S254 * float3(_S278)  - _S255 * float3(_S280) ) / _S287;
                float3 dPdv_0 = (_S255 * float3(_S277)  - _S254 * float3(_S281) ) / _S287;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1092
                    _S228 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1092
                }
                else
                {

#line 1092
                    _S228 = false;

#line 1092
                }

#line 1092
                if(_S228)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1096
                        n_9 = - bt_0;

#line 1096
                    }
                    else
                    {

#line 1096
                        n_9 = bt_0;

#line 1096
                    }

#line 1096
                    float3 _S288 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_41);

                    float3 nt_0 = _S288 * float3(2.0f)  - float3(1.0f) ;
                    uint _S289 = mi_1 + 14U;

#line 1099
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_41->materials_0[_S289]))  * tg_1 + float3((nt_0.y * kernelContext_41->materials_0[_S289]))  * n_9 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1100
                        n_10 = ns_2;

#line 1100
                    }
                    else
                    {

#line 1100
                        n_10 = - ns_2;

#line 1100
                    }

#line 1100
                    n_9 = n_10;

#line 1092
                }
                else
                {

#line 1092
                    n_9 = _S272;

#line 1092
                }

#line 1085
            }
            else
            {

#line 1085
                n_9 = _S272;

#line 1085
            }

#line 1069
        }
        else
        {

#line 1069
            n_9 = _S272;

#line 1069
            texEmission_0 = _S274;

#line 1069
            texRM_0 = _S273;

#line 1069
            albedo_2 = albedo_1;

#line 1069
        }

#line 1106
        float woN_0 = dot(n_9, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1107
            n_10 = normalize(n_9 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1107
        }
        else
        {

#line 1107
            n_10 = n_9;

#line 1107
        }


        float3 _S290 = float3(kernelContext_41->materials_0[mi_1 + 3U], kernelContext_41->materials_0[mi_1 + 4U], kernelContext_41->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_1->prevInst_0) != 0U)
        {

#line 1112
            uint _S291 = emitMask_0(_S243, kernelContext_41);

#line 1112
            uint _S292 = recvMask_0(st_1->prevInst_0 - 1U, kernelContext_41);

#line 1112
            _S228 = (_S291 & _S292) == 0U;

#line 1112
        }
        else
        {

#line 1112
            _S228 = false;

#line 1112
        }

#line 1112
        float3 le_1;

#line 1112
        if(_S228)
        {

#line 1112
            le_1 = float3(0.0f) ;

#line 1112
        }
        else
        {

#line 1112
            le_1 = _S290;

#line 1112
        }

#line 1112
        bool _S293;

#line 1112
        bool _S294;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_41->instances_0[inst_3 + 3U];
            if(st_1->misPrev_0)
            {

#line 1118
                _S293 = eb_0 != 0U;

#line 1118
            }
            else
            {

#line 1118
                _S293 = false;

#line 1118
            }

#line 1118
            if(_S293)
            {
                uint e_2 = (eb_0 - 1U + _S244) * 16U;
                float _S295 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_1->restir_1)
                {

#line 1122
                    _S294 = _S263;

#line 1122
                }
                else
                {

#line 1122
                    _S294 = false;

#line 1122
                }

#line 1122
                if(_S294)
                {

#line 1122
                    wB_0 = 1.0f;

#line 1122
                }
                else
                {

#line 1122
                    wB_0 = 1.0f - _S240;

#line 1122
                }

#line 1122
                float pl_1 = wB_0 * kernelContext_41->emitters_0[e_2 + 13U] * _S257 * _S257 / (kernelContext_41->emitters_0[e_2 + 12U] * _S295);

#line 1122
                wB_0 = st_1->qPrev_0 * st_1->qPrev_0 / (st_1->qPrev_0 * st_1->qPrev_0 + pl_1 * pl_1);

#line 1118
            }
            else
            {

#line 1118
                wB_0 = 1.0f;

#line 1118
            }

#line 1125
            float3 _S296 = thr_1 * le_1 * float3(wB_0) ;

#line 1125
            Parts_add_0(&st_1->parts_0, depth_5, cls_4, _S296);
            if(_S263)
            {

#line 1126
                _S294 = st_1->gi_0;

#line 1126
            }
            else
            {

#line 1126
                _S294 = false;

#line 1126
            }

#line 1126
            if(_S294)
            {


                uint _S297 = restirScratch_0(pixel_8) + 18U;

#line 1130
                k_5 = 0U;
                for(;;)
                {

#line 1131
                    if(k_5 < 3U)
                    {
                    }
                    else
                    {

#line 1131
                        break;
                    }

#line 1132
                    float device* _S298 = kernelContext_41->restir_0+(_S297 + k_5);

#line 1132
                    *_S298 = *_S298 + _S296[k_5];

#line 1131
                    k_5 = k_5 + 1U;

#line 1131
                }

#line 1126
            }

#line 1114
        }

#line 1135
        float metallic_1 = kernelContext_41->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_41->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_41->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_41->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_41->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1140
            _S293 = transmission_2 > 0.0f;

#line 1140
        }
        else
        {

#line 1140
            _S293 = false;

#line 1140
        }

#line 1140
        float eta_2;

#line 1140
        float _S299;

#line 1140
        float3 thr_2;

#line 1140
        if(_S293)
        {


            if(chan_2 < int(0))
            {
                float _S300 = Rng_next_0(&rng_4);

#line 1146
                int _S301 = min(int(_S300 * 3.0f), int(2));
                if(_S301 == int(0))
                {

#line 1147
                    wB_0 = 1.0f;

#line 1147
                }
                else
                {

#line 1147
                    wB_0 = 0.0f;

#line 1147
                }

#line 1147
                if(_S301 == int(1))
                {

#line 1147
                    eta_2 = 1.0f;

#line 1147
                }
                else
                {

#line 1147
                    eta_2 = 0.0f;

#line 1147
                }

#line 1147
                if(_S301 == int(2))
                {

#line 1147
                    _S299 = 1.0f;

#line 1147
                }
                else
                {

#line 1147
                    _S299 = 0.0f;

#line 1147
                }

#line 1147
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S299));

#line 1147
                chan_1 = _S301;

#line 1147
                thr_2 = thr_3;

#line 1144
            }
            else
            {

#line 1144
                chan_1 = chan_2;

#line 1144
                thr_2 = thr_1;

#line 1144
            }

#line 1144
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1140
        }
        else
        {

#line 1140
            wB_0 = ior_2;

#line 1140
            chan_1 = chan_2;

#line 1140
            thr_2 = thr_1;

#line 1140
        }

#line 1153
        if(_S263)
        {

#line 1153
            _S294 = st_1->gi_0;

#line 1153
        }
        else
        {

#line 1153
            _S294 = false;

#line 1153
        }

#line 1153
        bool _S302;

#line 1153
        if(_S294)
        {

#line 1153
            _S302 = transmission_2 > 0.0f;

#line 1153
        }
        else
        {

#line 1153
            _S302 = false;

#line 1153
        }

#line 1153
        if(_S302)
        {

#line 1154
            *(kernelContext_41->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1153
        }

        float _S303 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1156
            eta_2 = wB_0;

#line 1156
        }
        else
        {

#line 1156
            eta_2 = 1.0f / wB_0;

#line 1156
        }

        thread float3 T_2;

#line 1158
        thread float3 B_2;
        basis_0(n_10, &T_2, &B_2);
        float _S304 = max(dot(wo_1, n_10), 9.9999997473787516e-05f);

#line 1160
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S304);
        float fSel_1 = fresnelDielectric_0(_S304, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S303;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1172
        bool _S305;
        if(kernelContext_41->params_0[int(29)] != 0U)
        {

#line 1173
            _S305 = transmission_2 > 0.0f;

#line 1173
        }
        else
        {

#line 1173
            _S305 = false;

#line 1173
        }

#line 1173
        bool _S306;

#line 1173
        if(_S305)
        {

#line 1173
            _S306 = rough_1 > 0.0f;

#line 1173
        }
        else
        {

#line 1173
            _S306 = false;

#line 1173
        }

#line 1173
        if(_S306)
        {

#line 1173
            float _S307 = dielectricAlbedo_0(_S304, rough_1, wB_0, outside_1, kernelContext_41);
            (&surf_3)->tComp_0 = 1.0f / max(_S307, 0.10000000149011612f);

#line 1173
        }


        if(outside_1)
        {

#line 1176
            _S299 = kernelContext_41->materials_0[mi_1 + 15U];

#line 1176
        }
        else
        {

#line 1176
            _S299 = 0.0f;

#line 1176
        }

#line 1176
        (&surf_3)->coat_0 = _S299;
        uint _S308 = mi_1 + 16U;

#line 1177
        (&surf_3)->coatAlpha_0 = max(kernelContext_41->materials_0[_S308] * kernelContext_41->materials_0[_S308], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S304, 1.5f);
        (&surf_3)->coatP_0 = _S299 * coatF_0;

#line 1179
        float3 _S309;
        if(outside_1)
        {

#line 1180
            _S309 = float3(kernelContext_41->materials_0[mi_1 + 18U], kernelContext_41->materials_0[mi_1 + 19U], kernelContext_41->materials_0[mi_1 + 20U]);

#line 1180
        }
        else
        {

#line 1180
            _S309 = float3(0.0f) ;

#line 1180
        }

#line 1180
        (&surf_3)->sheenColor_0 = _S309;
        float _S310 = max(_S309.x, max(_S309.y, _S309.z));
        float _S311 = max(kernelContext_41->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S311 * _S311;

#line 1183
        float _S312;
        if(_S310 > 0.0f)
        {

#line 1184
            float _S313 = sheenAlbedo_0(_S304, _S311, kernelContext_41);

#line 1184
            _S312 = _S310 * _S313;

#line 1184
        }
        else
        {

#line 1184
            _S312 = 0.0f;

#line 1184
        }

#line 1184
        (&surf_3)->sheenP_0 = _S312;

#line 1184
        bool _S314;



        if(nrcCompiled_0)
        {

#line 1188
            _S314 = kernelContext_41->params_0[int(44)] != 0U;

#line 1188
        }
        else
        {

#line 1188
            _S314 = false;

#line 1188
        }

#line 1188
        bool _S315;

#line 1188
        if(_S314)
        {

#line 1188
            _S315 = _S263;

#line 1188
        }
        else
        {

#line 1188
            _S315 = false;

#line 1188
        }

#line 1188
        bool _S316;

#line 1188
        if(_S315)
        {

#line 1188
            _S316 = cls_4 == 0U;

#line 1188
        }
        else
        {

#line 1188
            _S316 = false;

#line 1188
        }

#line 1188
        bool _S317;

#line 1188
        if(_S316)
        {

#line 1188
            _S317 = !st_1->gi_0;

#line 1188
        }
        else
        {

#line 1188
            _S317 = false;

#line 1188
        }

#line 1188
        bool _S318;

#line 1188
        if(_S317)
        {

#line 1188
            bool _S319 = nrcFallback_0(pixel_8, kernelContext_41);

#line 1188
            _S318 = !_S319;

#line 1188
        }
        else
        {

#line 1188
            _S318 = false;

#line 1188
        }

#line 1188
        bool _S320;
        if(_S318)
        {

#line 1189
            _S320 = metallic_1 == 0.0f;

#line 1189
        }
        else
        {

#line 1189
            _S320 = false;

#line 1189
        }

#line 1189
        bool _S321;

#line 1189
        if(_S320)
        {

#line 1189
            _S321 = transmission_2 == 0.0f;

#line 1189
        }
        else
        {

#line 1189
            _S321 = false;

#line 1189
        }

#line 1189
        bool _S322;

#line 1189
        if(_S321)
        {

#line 1189
            _S322 = ((&surf_3)->coat_0) == 0.0f;

#line 1189
        }
        else
        {

#line 1189
            _S322 = false;

#line 1189
        }

#line 1189
        bool nrcCut_0;

#line 1189
        if(_S322)
        {

#line 1189
            nrcCut_0 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1189
        }
        else
        {

#line 1189
            nrcCut_0 = false;

#line 1189
        }

#line 1189
        k_5 = 0U;



        for(;;)
        {

#line 1193
            if(k_5 < _S239)
            {
            }
            else
            {

#line 1193
                break;
            }
            uint o_7 = k_5 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_41->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_41->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_41->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_41->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1200
                if(_S238)
                {

#line 1200
                    _S231 = depth_5 == 0U;

#line 1200
                }
                else
                {

#line 1200
                    _S231 = false;

#line 1200
                }

#line 1200
                _S231 = !_S231;

#line 1200
            }
            else
            {

#line 1200
                _S231 = false;

#line 1200
            }

#line 1200
            if(_S231)
            {

#line 1201
                k_5 = k_5 + 1U;

#line 1193
                continue;
            }

#line 1203
            uint _S323 = kernelContext_41->lights_0[o_7 + 14U];

#line 1203
            uint _S324 = recvMask_0(_S243, kernelContext_41);

#line 1203
            if((_S323 & _S324) == 0U)
            {

#line 1204
                k_5 = k_5 + 1U;

#line 1193
                continue;
            }

#line 1208
            if(kernelContext_41->lights_0[o_7] == 1U)
            {

#line 1208
                _S232 = true;

#line 1208
            }
            else
            {

#line 1208
                _S232 = virt_0;

#line 1208
            }

#line 1208
            if(_S232)
            {

#line 1208
                wi_6 = - normalize(vec_0);

#line 1208
                dist_4 = 1.00000001504746622e+30f;

#line 1208
                li_0 = col_0;

#line 1208
            }
            else
            {

#line 1216
                float3 toL_1 = vec_0 - p_11;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S325 = o_7 + 15U;

#line 1221
                if(kernelContext_41->lights_0[_S325] != 0U)
                {

#line 1221
                    float _S326 = iesFactor_0(kernelContext_41->lights_0[_S325] - 1U, - wi_7, kernelContext_41);

#line 1221
                    wi_6 = li_1 * float3(_S326) ;

#line 1221
                }
                else
                {

#line 1221
                    wi_6 = li_1;

#line 1221
                }

                if(kernelContext_41->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_41->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_41->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_41->lights_0[o_7 + 12U]))));

#line 1226
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1223
                }
                else
                {

#line 1223
                    li_0 = wi_6;

#line 1223
                }

#line 1223
                wi_6 = wi_7;

#line 1223
                dist_4 = dist_5;

#line 1208
            }

#line 1230
            float c_10 = dot(n_10, wi_6);
            if(c_10 > 0.0f)
            {

#line 1231
                bool _S327 = occluded_0(p_11, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_41);


                if(_S238)
                {

#line 1234
                    track_0 = depth_5 == 0U;

#line 1234
                }
                else
                {

#line 1234
                    track_0 = false;

#line 1234
                }
                bool _S328 = !_S327;

#line 1235
                if(_S328)
                {

#line 1235
                    chooseEnv_0 = true;

#line 1235
                }
                else
                {

#line 1235
                    chooseEnv_0 = track_0;

#line 1235
                }

#line 1235
                if(chooseEnv_0)
                {
                    float3 _S329 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_10);

#line 1237
                    thread Surface_0 _S330 = surf_3;

#line 1237
                    Lobes_0 _S331 = evalLobes_0(&_S330, woL_6, _S329, kernelContext_41);
                    float3 cd_1 = thr_2 * _S331.diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * _S331.specular_1 * li_0;
                    if(_S328)
                    {

#line 1240
                        _S233 = !virt_0;

#line 1240
                    }
                    else
                    {

#line 1240
                        _S233 = false;

#line 1240
                    }

#line 1240
                    if(_S233)
                    {

#line 1241
                        Parts_addLight_0(&st_1->parts_0, depth_5, cls_4, thr_2 * (_S331.diffuse_0 + _S331.specular_1) * li_0, cd_1, cs_1);

#line 1240
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1244
                            vv_0 = 0.0f;

#line 1244
                        }
                        else
                        {

#line 1244
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1244
                        }
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_0;
                        if(_S327)
                        {

#line 1246
                            us_0 = 0.0f;

#line 1246
                        }
                        else
                        {

#line 1246
                            us_0 = vv_0;

#line 1246
                        }

#line 1246
                        st_1->visLit_0 = st_1->visLit_0 + us_0;
                        uint _S332 = kernelContext_41->lights_0[o_7 + 13U];

#line 1247
                        float3 _S333 = float3(c_10) ;

#line 1247
                        float3 _S334 = cd_1 / _S333;

#line 1247
                        float3 _S335 = cs_1 / _S333;

#line 1247
                        if(_S327)
                        {

#line 1247
                            _S229 = 0.0f;

#line 1247
                        }
                        else
                        {

#line 1247
                            _S229 = 1.0f;

#line 1247
                        }

#line 1247
                        if(_S327)
                        {

#line 1247
                            _S230 = 0.0f;

#line 1247
                        }
                        else
                        {

#line 1247
                            _S230 = c_10;

#line 1247
                        }

#line 1247
                        addSlot_0(pixel_8, _S332, _S334, _S335, wi_6, _S229, _S230, kernelContext_41);

#line 1242
                    }

#line 1235
                }

#line 1231
            }

#line 1193
            k_5 = k_5 + 1U;

#line 1193
        }

#line 1256
        if(restirCompiled_0)
        {

#line 1256
            _S231 = depth_5 == 0U;

#line 1256
        }
        else
        {

#line 1256
            _S231 = false;

#line 1256
        }

#line 1256
        if(_S231)
        {

#line 1256
            _S232 = kernelContext_41->params_0[int(36)] != 0U;

#line 1256
        }
        else
        {

#line 1256
            _S232 = false;

#line 1256
        }

#line 1256
        bool suits_0;

#line 1256
        bool ok_0;

#line 1256
        bool reDI_0;

#line 1256
        bool refracted_0;

#line 1256
        if(_S232)
        {

#line 1256
            float _S336 = pf_0(3U, kernelContext_41);

            if(_S336 == 0.0f)
            {

#line 1258
                chooseEnv_0 = transmission_2 == 0.0f;

#line 1258
            }
            else
            {

#line 1258
                chooseEnv_0 = false;

#line 1258
            }

#line 1258
            if(chooseEnv_0)
            {

#line 1258
                _S233 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1258
            }
            else
            {

#line 1258
                _S233 = false;

#line 1258
            }
            if(_S233)
            {

#line 1259
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1259
                    suits_0 = true;

#line 1259
                }
                else
                {

#line 1259
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1259
                }

#line 1259
            }
            else
            {

#line 1259
                suits_0 = false;

#line 1259
            }
            if(suits_0)
            {

#line 1260
                ok_0 = (kernelContext_41->params_0[int(36)] & 1U) != 0U;

#line 1260
            }
            else
            {

#line 1260
                ok_0 = false;

#line 1260
            }

#line 1260
            if(ok_0)
            {

#line 1260
                reDI_0 = emitterCount_0 > 0U;

#line 1260
            }
            else
            {

#line 1260
                reDI_0 = false;

#line 1260
            }

            if(suits_0)
            {

#line 1262
                refracted_0 = (kernelContext_41->params_0[int(36)] & 2U) != 0U;

#line 1262
            }
            else
            {

#line 1262
                refracted_0 = false;

#line 1262
            }

#line 1262
            if(refracted_0)
            {

#line 1262
                track_0 = !_S238;

#line 1262
            }
            else
            {

#line 1262
                track_0 = false;

#line 1262
            }
            st_1->restir_1 = reDI_0;
            st_1->gi_0 = track_0;
            if(suits_0)
            {

#line 1265
                restirGbuffer_0(pixel_8, p_11, n_10, kernelContext_41);


                if(track_0)
                {

#line 1268
                    thread Surface_0 _S337 = surf_3;

#line 1268
                    restirGIPrepare_0(pixel_8, p_11, n_10, _S257, &_S337, T_2, B_2, woL_6, &rng_4, kernelContext_41);

#line 1268
                }

#line 1265
            }
            else
            {

#line 1265
                restirClear_0(pixel_8, kernelContext_41);

#line 1265
            }

#line 1256
        }
        else
        {

#line 1256
            reDI_0 = false;

#line 1256
        }

#line 1274
        if(reDI_0)
        {

#line 1274
            uint _S338 = recvMask_0(_S243, kernelContext_41);

#line 1274
            thread Surface_0 _S339 = surf_3;

#line 1274
            RestirPick_0 _S340 = restirDI_0(pixel_8, _S338, p_11, n_10, _S257, &_S339, T_2, B_2, woL_6, &rng_4, kernelContext_41);


            if(_S340.valid_0)
            {


                uint _S341 = _S340.e_1 - 1U;

#line 1281
                uint _S342 = recvMask_0(_S243, kernelContext_41);

#line 1279
                thread float3 wi_8;

#line 1279
                thread float3 g_4;
                thread float dist_6;

#line 1280
                thread float cosi_5;

#line 1280
                thread float plsa_5;

#line 1280
                bool _S343 = restirLight_0(_S341, _S342, _S340.x_6, p_11, n_10, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_41);


                bool _S344 = !_S340.occ_0;

#line 1283
                if(_S344)
                {

#line 1283
                    chooseEnv_0 = true;

#line 1283
                }
                else
                {

#line 1283
                    chooseEnv_0 = _S238;

#line 1283
                }

#line 1283
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1285
                    thread Surface_0 _S345 = surf_3;

#line 1285
                    float _S346 = restirMis_0(&_S345, woL_6, wiL_6, plsa_5);

#line 1285
                    thread Surface_0 _S347 = surf_3;

#line 1285
                    Lobes_0 _S348 = evalLobes_0(&_S347, woL_6, wiL_6, kernelContext_41);

#line 1285
                    float3 _S349 = float3((_S346 * _S340.W_0)) ;


                    float3 cd_2 = thr_2 * _S348.diffuse_0 * g_4 * _S349;
                    float3 cs_2 = thr_2 * _S348.specular_1 * g_4 * _S349;
                    if(_S344)
                    {

#line 1291
                        Parts_addLight_0(&st_1->parts_0, depth_5, cls_4, cd_2 + cs_2, cd_2, cs_2);

#line 1290
                    }

                    if(_S238)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_1;
                        if(_S340.occ_0)
                        {

#line 1296
                            dist_4 = 0.0f;

#line 1296
                        }
                        else
                        {

#line 1296
                            dist_4 = vv_1;

#line 1296
                        }

#line 1296
                        st_1->visLit_0 = st_1->visLit_0 + dist_4;
                        float3 _S350 = cd_2 / float3(cosi_5) ;

#line 1297
                        float3 _S351 = cs_2 / float3(cosi_5) ;

#line 1297
                        float3 _S352 = wi_8;

#line 1297
                        if(_S340.occ_0)
                        {

#line 1297
                            vv_0 = 0.0f;

#line 1297
                        }
                        else
                        {

#line 1297
                            vv_0 = 1.0f;

#line 1297
                        }

#line 1297
                        if(_S340.occ_0)
                        {

#line 1297
                            us_0 = 0.0f;

#line 1297
                        }
                        else
                        {

#line 1297
                            us_0 = cosi_5;

#line 1297
                        }

#line 1297
                        addSlot_0(pixel_8, 3U, _S350, _S351, _S352, vv_0, us_0, kernelContext_41);

#line 1292
                    }

#line 1283
                }

#line 1277
            }

#line 1274
        }

#line 1304
        float chooseLight_0 = Rng_next_0(&rng_4);
        if(reDI_0)
        {

#line 1305
            if(hasEnv_0)
            {

#line 1305
                dist_4 = 1.0f;

#line 1305
            }
            else
            {

#line 1305
                dist_4 = 0.0f;

#line 1305
            }

#line 1305
        }
        else
        {

#line 1305
            dist_4 = _S240;

#line 1305
        }
        if(hasEnv_0)
        {

#line 1306
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1306
        }
        else
        {

#line 1306
            chooseEnv_0 = false;

#line 1306
        }
        if(emitterCount_0 > 0U)
        {

#line 1307
            _S233 = !chooseEnv_0;

#line 1307
        }
        else
        {

#line 1307
            _S233 = false;

#line 1307
        }

#line 1307
        if(_S233)
        {

#line 1307
            suits_0 = !reDI_0;

#line 1307
        }
        else
        {

#line 1307
            suits_0 = false;

#line 1307
        }

#line 1307
        if(suits_0)
        {
            float ue_1 = Rng_next_0(&rng_4);
            float ua_1 = Rng_next_0(&rng_4);
            float ub_1 = Rng_next_0(&rng_4);

            uint e_3 = sampleAlias_0(kernelContext_41->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_7 = float3(kernelContext_41->emitters_0[e_3], kernelContext_41->emitters_0[e_3 + 1U], kernelContext_41->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_41->emitters_0[e_3 + 3U], kernelContext_41->emitters_0[e_3 + 4U], kernelContext_41->emitters_0[e_3 + 5U]);
            float3 c_11 = float3(kernelContext_41->emitters_0[e_3 + 6U], kernelContext_41->emitters_0[e_3 + 7U], kernelContext_41->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_7 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_11 * float3((su_1 * ub_1))  - p_11;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_7, c_11 - a_7)), wi_9));
            float cosi_6 = dot(n_10, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1325
                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1325
            }
            else
            {

#line 1325
                ok_0 = false;

#line 1325
            }

#line 1325
            if(ok_0)
            {

#line 1325
                uint _S353 = (as_type<uint>((kernelContext_41->emitters_0[e_3 + 14U])));

#line 1325
                uint _S354 = recvMask_0(_S243, kernelContext_41);

#line 1325
                refracted_0 = (_S353 & _S354) != 0U;

#line 1325
            }
            else
            {

#line 1325
                refracted_0 = false;

#line 1325
            }

#line 1325
            if(refracted_0)
            {

#line 1325
                bool _S355 = occluded_0(p_11, wi_9, dist_7 * 0.99900001287460327f, kernelContext_41);


                if(_S238)
                {

#line 1328
                    track_0 = depth_5 == 0U;

#line 1328
                }
                else
                {

#line 1328
                    track_0 = false;

#line 1328
                }
                bool _S356 = !_S355;

#line 1329
                bool _S357;

#line 1329
                if(_S356)
                {

#line 1329
                    _S357 = true;

#line 1329
                }
                else
                {

#line 1329
                    _S357 = track_0;

#line 1329
                }

#line 1329
                if(_S357)
                {
                    float pl_2 = (1.0f - _S240) * kernelContext_41->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_41->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1332
                    thread Surface_0 _S358 = surf_3;

#line 1332
                    float _S359 = reflectivePdf_0(&_S358, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1334
                        vv_0 = 1.0f;

#line 1334
                    }
                    else
                    {

#line 1334
                        float _S360 = pl_2 * pl_2;

#line 1334
                        vv_0 = _S360 / (_S360 + _S359 * _S359);

#line 1334
                    }
                    float3 le_2 = float3(kernelContext_41->emitters_0[e_3 + 9U], kernelContext_41->emitters_0[e_3 + 10U], kernelContext_41->emitters_0[e_3 + 11U]);

#line 1335
                    thread Surface_0 _S361 = surf_3;

#line 1335
                    Lobes_0 _S362 = evalLobes_0(&_S361, woL_6, wiL_7, kernelContext_41);

#line 1335
                    float3 _S363 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S362.diffuse_0 * le_2 / _S363 * float3(vv_0) ;
                    float3 cs_3 = thr_2 * _S362.specular_1 * le_2 / _S363 * float3(vv_0) ;
                    if(_S356)
                    {

#line 1339
                        thread Surface_0 _S364 = surf_3;

#line 1339
                        float3 _S365 = evalReflective_0(&_S364, woL_6, wiL_7, kernelContext_41);
                        Parts_addLight_0(&st_1->parts_0, depth_5, cls_4, thr_2 * _S365 * le_2 / _S363 * float3(vv_0) , cd_3, cs_3);

#line 1339
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_2;
                        if(_S355)
                        {

#line 1345
                            us_0 = 0.0f;

#line 1345
                        }
                        else
                        {

#line 1345
                            us_0 = vv_2;

#line 1345
                        }

#line 1345
                        st_1->visLit_0 = st_1->visLit_0 + us_0;

#line 1345
                        float3 _S366 = float3(cosi_6) ;
                        float3 _S367 = cd_3 / _S366;

#line 1346
                        float3 _S368 = cs_3 / _S366;

#line 1346
                        if(_S355)
                        {

#line 1346
                            _S229 = 0.0f;

#line 1346
                        }
                        else
                        {

#line 1346
                            _S229 = 1.0f;

#line 1346
                        }

#line 1346
                        if(_S355)
                        {

#line 1346
                            _S230 = 0.0f;

#line 1346
                        }
                        else
                        {

#line 1346
                            _S230 = cosi_6;

#line 1346
                        }

#line 1346
                        addSlot_0(pixel_8, 3U, _S367, _S368, wi_9, _S229, _S230, kernelContext_41);

#line 1341
                    }

#line 1329
                }

#line 1325
            }

#line 1307
        }

#line 1352
        if(chooseEnv_0)
        {
            float e1_0 = Rng_next_0(&rng_4);
            float e2_0 = Rng_next_0(&rng_4);
            float e3_1 = Rng_next_0(&rng_4);
            float e4_0 = Rng_next_0(&rng_4);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1359
            float3 _S369 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_41);

            float cosi_7 = dot(n_10, _S369);
            if(pdfE_0 > 0.0f)
            {

#line 1362
                ok_0 = cosi_7 > 0.0f;

#line 1362
            }
            else
            {

#line 1362
                ok_0 = false;

#line 1362
            }

#line 1362
            if(ok_0)
            {

#line 1362
                bool _S370 = occluded_0(p_11, _S369, 1.00000001504746622e+30f, kernelContext_41);


                if(_S238)
                {

#line 1365
                    track_0 = depth_5 == 0U;

#line 1365
                }
                else
                {

#line 1365
                    track_0 = false;

#line 1365
                }
                bool _S371 = !_S370;

#line 1366
                if(_S371)
                {

#line 1366
                    refracted_0 = true;

#line 1366
                }
                else
                {

#line 1366
                    refracted_0 = track_0;

#line 1366
                }

#line 1366
                if(refracted_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S369, T_2), dot(_S369, B_2), cosi_7);

#line 1369
                    thread Surface_0 _S372 = surf_3;

#line 1369
                    float _S373 = reflectivePdf_0(&_S372, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1371
                        vv_0 = 1.0f;

#line 1371
                    }
                    else
                    {

#line 1371
                        float _S374 = pl_3 * pl_3;

#line 1371
                        vv_0 = _S374 / (_S374 + _S373 * _S373);

#line 1371
                    }

#line 1371
                    thread Surface_0 _S375 = surf_3;

#line 1371
                    Lobes_0 _S376 = evalLobes_0(&_S375, woL_6, wiL_8, kernelContext_41);

#line 1371
                    float3 _S377 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S376.diffuse_0 * leE_0 / _S377 * float3(vv_0) ;
                    float3 cs_4 = thr_2 * _S376.specular_1 * leE_0 / _S377 * float3(vv_0) ;
                    if(_S371)
                    {

#line 1375
                        thread Surface_0 _S378 = surf_3;

#line 1375
                        float3 _S379 = evalReflective_0(&_S378, woL_6, wiL_8, kernelContext_41);
                        Parts_addLight_0(&st_1->parts_0, depth_5, cls_4, thr_2 * _S379 * leE_0 / _S377 * float3(vv_0) , cd_4, cs_4);

#line 1375
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_3;
                        if(_S370)
                        {

#line 1381
                            us_0 = 0.0f;

#line 1381
                        }
                        else
                        {

#line 1381
                            us_0 = vv_3;

#line 1381
                        }

#line 1381
                        st_1->visLit_0 = st_1->visLit_0 + us_0;
                        if(kernelContext_41->params_0[int(41)] == 0U)
                        {

#line 1382
                            float3 _S380 = float3(cosi_7) ;
                            float3 _S381 = cd_4 / _S380;

#line 1383
                            float3 _S382 = cs_4 / _S380;

#line 1383
                            if(_S370)
                            {

#line 1383
                                _S229 = 0.0f;

#line 1383
                            }
                            else
                            {

#line 1383
                                _S229 = 1.0f;

#line 1383
                            }

#line 1383
                            if(_S370)
                            {

#line 1383
                                _S230 = 0.0f;

#line 1383
                            }
                            else
                            {

#line 1383
                                _S230 = cosi_7;

#line 1383
                            }

#line 1383
                            addSlot_0(pixel_8, 3U, _S381, _S382, _S369, _S229, _S230, kernelContext_41);

#line 1382
                        }

#line 1377
                    }

#line 1366
                }

#line 1362
            }

#line 1352
        }

#line 1389
        if(nrcCut_0)
        {

            float3 _S383 = thr_2 * albedo_2 * float3((1.0f - fSel_1)) ;

#line 1392
            float3 _S384 = nrcQuery_0(p_11, n_10, kernelContext_41);

#line 1392
            Parts_add_0(&st_1->parts_0, depth_5, cls_4, _S383 * _S384);

#line 1392
            alive_0 = false;

#line 1392
            thr_1 = thr_2;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_4);
        float u1_3 = Rng_next_0(&rng_4);
        float u2_3 = Rng_next_0(&rng_4);
        float u3_1 = Rng_next_0(&rng_4);

#line 1408
        if(((&surf_3)->coat_0) > 0.0f)
        {

#line 1408
            float _S385 = Rng_next_0(&rng_4);

#line 1408
            vv_0 = _S385;

#line 1408
        }
        else
        {

#line 1408
            vv_0 = 1.0f;

#line 1408
        }
        if(((&surf_3)->sheenP_0) > 0.0f)
        {

#line 1409
            float _S386 = Rng_next_0(&rng_4);

#line 1409
            us_0 = _S386;

#line 1409
        }
        else
        {

#line 1409
            us_0 = 1.0f;

#line 1409
        }

#line 1409
        uint lobeCls_0;
        if(vv_0 < ((&surf_3)->coatP_0))
        {
            float3 h_6 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_6);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_6 - woL_6;
            float _S387 = wiL_9.z;
            float3 _S388 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S387, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1416
            ok_0 = _S387 > 0.0f;

#line 1416
            lobeCls_0 = 1U;

#line 1416
            refracted_0 = false;

#line 1416
            wi_6 = wiL_9;

#line 1416
            li_0 = _S388;

#line 1410
        }
        else
        {

#line 1418
            if(us_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S389 = wiL_10.z;

#line 1423
                float3 _S390 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S304, _S389, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S389 * (&surf_3)->sheenP_0)) ;

#line 1423
                ok_0 = true;

#line 1423
                lobeCls_0 = 1U;

#line 1423
                refracted_0 = false;

#line 1423
                wi_6 = wiL_10;

#line 1423
                li_0 = _S390;

#line 1418
            }
            else
            {

#line 1425
                if(lobe_0 < metallic_1)
                {
                    float3 h_7 = sampleVndf_0(woL_6, _S303, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_7);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_7 - woL_6;
                    float _S391 = wiL_11.z;

#line 1430
                    bool _S392 = _S391 > 0.0f;
                    float3 _S393 = schlick_0(albedo_2, woh_1);

#line 1431
                    thread Surface_0 _S394 = surf_3;

#line 1431
                    float3 _S395 = multiscatterFactor_0(&_S394, _S304, kernelContext_41);

#line 1431
                    float3 _S396 = _S393 * _S395 * float3(G1_0(max(_S391, 0.0f), _S303)) ;

#line 1431
                    ok_0 = _S392;

#line 1431
                    lobeCls_0 = 1U;

#line 1431
                    refracted_0 = false;

#line 1431
                    wi_6 = wiL_11;

#line 1431
                    li_0 = _S396;

#line 1425
                }
                else
                {

#line 1433
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_8 = sampleVndf_0(woL_6, _S303, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_8);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_8 - woL_6;
                            float _S397 = wiL_12.z;
                            float3 _S398 = float3((G1_0(max(_S397, 0.0f), _S303) * (&surf_3)->tComp_0)) ;

#line 1441
                            ok_0 = _S397 > 0.0f;

#line 1441
                            lobeCls_0 = 1U;

#line 1441
                            refracted_0 = false;

#line 1441
                            wi_6 = wiL_12;

#line 1441
                            li_0 = _S398;

#line 1437
                        }
                        else
                        {

#line 1445
                            float r_7 = 1.0f / eta_2;
                            float k_6 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1446
                            float3 _S399 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S399 + float3((r_7 * woh_2 - sqrt(max(k_6, 0.0f))))  * h_8;
                            float _S400 = wiL_13.z;

#line 1448
                            if(_S400 < 0.0f)
                            {

#line 1448
                                ok_0 = k_6 > 0.0f;

#line 1448
                            }
                            else
                            {

#line 1448
                                ok_0 = false;

#line 1448
                            }



                            float3 _S401 = albedo_2 * float3(G1_0(max(- _S400, 0.0f), _S303))  * _S399 * _S399 * float3((&surf_3)->tComp_0) ;

#line 1452
                            lobeCls_0 = 2U;

#line 1452
                            refracted_0 = true;

#line 1452
                            wi_6 = wiL_13;

#line 1452
                            li_0 = _S401;

#line 1437
                        }

#line 1433
                    }
                    else
                    {

#line 1455
                        if(u3_1 < fSel_1)
                        {
                            float3 h_9 = sampleVndf_0(woL_6, _S303, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_9);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_9 - woL_6;
                            float _S402 = wiL_14.z;
                            float3 _S403 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S402, 0.0f), _S303))) ;

#line 1461
                            ok_0 = _S402 > 0.0f;

#line 1461
                            lobeCls_0 = 1U;

#line 1461
                            wi_6 = wiL_14;

#line 1461
                            li_0 = _S403;

#line 1455
                        }
                        else
                        {

#line 1465
                            float3 _S404 = cosineLocal_0(u1_3, u2_3);

#line 1465
                            ok_0 = true;

#line 1465
                            lobeCls_0 = 0U;

#line 1465
                            wi_6 = _S404;

#line 1465
                            li_0 = albedo_2;

#line 1455
                        }

#line 1455
                        refracted_0 = false;

#line 1433
                    }

#line 1425
                }

#line 1418
            }

#line 1410
        }

#line 1469
        if(!ok_0)
        {

#line 1469
            alive_0 = false;

#line 1469
            thr_1 = thr_2;
            break;
        }

#line 1470
        uint cls_5;
        if(depth_5 == 0U)
        {

#line 1471
            cls_5 = lobeCls_0;

#line 1471
        }
        else
        {

#line 1471
            cls_5 = cls_4;

#line 1471
        }

        st_1->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 1474
            _S229 = 0.0f;

#line 1474
        }
        else
        {

#line 1474
            thread Surface_0 _S405 = surf_3;

#line 1474
            float _S406 = reflectivePdf_0(&_S405, woL_6, wi_6);

#line 1474
            _S229 = _S406;

#line 1474
        }

#line 1474
        st_1->qPrev_0 = _S229;
        st_1->prevInst_0 = _S243 + 1U;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_10);

        float side_0 = dot(dir_2, ng_0);
        if(refracted_0)
        {

#line 1480
            track_0 = side_0 >= 0.0f;

#line 1480
        }
        else
        {

#line 1480
            track_0 = side_0 <= 0.0f;

#line 1480
        }

#line 1480
        if(track_0)
        {

#line 1480
            dir_1 = dir_2;

#line 1480
            cls_4 = cls_5;

#line 1480
            alive_0 = false;

#line 1480
            thr_1 = thr_2;
            break;
        }

#line 1482
        if(side_0 > 0.0f)
        {

#line 1482
            _S230 = 9.9999997473787516e-05f;

#line 1482
        }
        else
        {

#line 1482
            _S230 = -9.9999997473787516e-05f;

#line 1482
        }

#line 1482
        float3 _S407 = hit_1 + ng_0 * float3(_S230) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_5 >= 2U)
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S408 = Rng_next_0(&rng_4);

#line 1488
            if(_S408 > pr_0)
            {

#line 1488
                org_1 = _S407;

#line 1488
                dir_1 = dir_2;

#line 1488
                cls_4 = cls_5;

#line 1488
                alive_0 = false;

#line 1488
                thr_1 = thr_4;
                break;
            }

#line 1489
            thr_1 = thr_4 / float3(pr_0) ;

#line 1485
        }
        else
        {

#line 1485
            thr_1 = thr_4;

#line 1485
        }

#line 970
        uint _S409 = once_0 + 1U;

#line 970
        cls_4 = cls_5;

#line 970
        dir_1 = dir_2;

#line 970
        org_1 = _S407;

#line 970
        chan_2 = chan_1;

#line 970
        once_0 = _S409;

#line 970
    }

#line 1493
    st_1->rng_0 = (&rng_4)->state_1;
    st_1->org_0 = org_1;
    st_1->dir_0 = dir_1;
    st_1->thr_0 = thr_1;
    st_1->cls_0 = cls_4;
    st_1->chan_0 = chan_1;
    if(depth_5 == 0U)
    {

#line 1499
        _S228 = st_1->gi_0;

#line 1499
    }
    else
    {

#line 1499
        _S228 = false;

#line 1499
    }

#line 1499
    if(_S228)
    {

        uint so_1 = restirScratch_0(pixel_8);

#line 1502
        k_5 = 0U;
        for(;;)
        {

#line 1503
            if(k_5 < 3U)
            {
            }
            else
            {

#line 1503
                break;
            }
            *(kernelContext_41->restir_0+(so_1 + 15U + k_5)) = thr_1[k_5];
            *(kernelContext_41->restir_0+(so_1 + 18U + k_5)) = (&st_1->parts_0)->total_0[k_5];

#line 1503
            k_5 = k_5 + 1U;

#line 1503
        }

#line 1508
        *(kernelContext_41->restir_0+(so_1 + 21U)) = st_1->qPrev_0;

#line 1499
    }

#line 1510
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_12, float v_4, KernelContext_0 thread* kernelContext_42)
{

#line 27
    uint _S410 = pathCount_0(kernelContext_42);

#line 27
    *(kernelContext_42->state_0+(f_3 * _S410 + p_12)) = (as_type<uint>((v_4)));

#line 27
    return;
}


#line 29
void put3_0(uint f_4, uint p_13, float3 v_5, KernelContext_0 thread* kernelContext_43)
{

#line 29
    putF_0(f_4, p_13, v_5.x, kernelContext_43);

#line 29
    putF_0(f_4 + 1U, p_13, v_5.y, kernelContext_43);

#line 29
    putF_0(f_4 + 2U, p_13, v_5.z, kernelContext_43);

#line 29
    return;
}




void storePath_0(const PathState_0 thread* s_14, uint p_14, KernelContext_0 thread* kernelContext_44)
{

#line 35
    uint _S411 = pathCount_0(kernelContext_44);

#line 35
    put3_0(0U, p_14, s_14->org_0, kernelContext_44);

#line 35
    put3_0(3U, p_14, s_14->dir_0, kernelContext_44);

#line 35
    put3_0(6U, p_14, s_14->thr_0, kernelContext_44);

#line 41
    *(kernelContext_44->state_0+(9U * _S411 + p_14)) = s_14->rng_0;
    uint device* _S412 = kernelContext_44->state_0+(10U * _S411 + p_14);

#line 42
    uint _S413 = (s_14->cls_0) | (uint(s_14->chan_0 + int(1)) << 2U);

#line 42
    uint _S414;

#line 42
    if(s_14->misPrev_0)
    {

#line 42
        _S414 = 16U;

#line 42
    }
    else
    {

#line 42
        _S414 = 0U;

#line 42
    }

#line 42
    uint _S415 = _S413 | _S414;

#line 42
    if(s_14->restir_1)
    {

#line 42
        _S414 = 32U;

#line 42
    }
    else
    {

#line 42
        _S414 = 0U;

#line 42
    }

#line 42
    uint _S416 = _S415 | _S414;

#line 42
    if(s_14->gi_0)
    {

#line 42
        _S414 = 64U;

#line 42
    }
    else
    {

#line 42
        _S414 = 0U;

#line 42
    }

#line 42
    *_S412 = (_S416 | _S414) | ((s_14->prevInst_0) << 8U);

#line 42
    putF_0(11U, p_14, s_14->pathLen_0, kernelContext_44);

#line 42
    putF_0(12U, p_14, s_14->qPrev_0, kernelContext_44);

#line 42
    put3_0(13U, p_14, (&s_14->parts_0)->total_0, kernelContext_44);



    if(kernelContext_44->params_0[int(28)] != 0U)
    {

#line 46
        put3_0(16U, p_14, (&s_14->parts_0)->directDiffuse_0, kernelContext_44);

#line 46
        put3_0(19U, p_14, (&s_14->parts_0)->indirectDiffuse_0, kernelContext_44);

#line 46
        put3_0(22U, p_14, (&s_14->parts_0)->specular_0, kernelContext_44);

#line 46
        put3_0(25U, p_14, (&s_14->parts_0)->transmission_0, kernelContext_44);

#line 46
        put3_0(28U, p_14, (&s_14->parts_0)->emission_0, kernelContext_44);

#line 46
        putF_0(31U, p_14, s_14->visLit_0, kernelContext_44);

#line 46
        putF_0(32U, p_14, s_14->visTotal_0, kernelContext_44);

#line 46
    }

#line 56
    return;
}


#line 1534 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_45)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_45->params_0[int(6)] & 1U);
    uint so_2 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_45->restir_0+so_2);
    float m_1 = *(kernelContext_45->restir_0+(so_2 + 1U)) + 1.0f;
    float _S417 = *(kernelContext_45->restir_0+(so_2 + 2U));
    float3 _S418 = float3(*(kernelContext_45->restir_0+(so_2 + 3U)), *(kernelContext_45->restir_0+(so_2 + 4U)), *(kernelContext_45->restir_0+(so_2 + 5U)));
    float3 _S419 = float3(*(kernelContext_45->restir_0+(so_2 + 6U)), *(kernelContext_45->restir_0+(so_2 + 7U)), *(kernelContext_45->restir_0+(so_2 + 8U)));
    float3 _S420 = float3(*(kernelContext_45->restir_0+(so_2 + 9U)), *(kernelContext_45->restir_0+(so_2 + 10U)), *(kernelContext_45->restir_0+(so_2 + 11U)));
    float3 _S421 = float3(*(kernelContext_45->restir_0+(so_2 + 12U)), *(kernelContext_45->restir_0+(so_2 + 13U)), *(kernelContext_45->restir_0+(so_2 + 14U)));
    float _S422 = *(kernelContext_45->restir_0+(so_2 + 15U));

#line 1545
    float _S423 = *(kernelContext_45->restir_0+(so_2 + 16U));

#line 1545
    float _S424 = *(kernelContext_45->restir_0+(so_2 + 17U));
    float3 d0_0 = float3(*(kernelContext_45->restir_0+(so_2 + 18U)), *(kernelContext_45->restir_0+(so_2 + 19U)), *(kernelContext_45->restir_0+(so_2 + 20U)));
    float qPrev_1 = *(kernelContext_45->restir_0+(so_2 + 21U));

#line 1547
    bool own_0;
    if((as_type<uint>((*(kernelContext_45->restir_0+(so_2 + 22U))))) != 0U)
    {

#line 1548
        own_0 = qPrev_1 > 0.0f;

#line 1548
    }
    else
    {

#line 1548
        own_0 = false;

#line 1548
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 1549
    float pSel_2;

#line 1549
    float wsum_6;

#line 1549
    float W_1;

#line 1549
    float3 cSel_2;

#line 1549
    float3 xSel_2;

#line 1549
    float3 nSel_2;

#line 1549
    float3 lSel_2;

#line 1549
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
            (&r_8)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_45->params_0[int(6)] * 2246822507U + 4660U + kernelContext_45->params_0[int(43)] * 1759714724U)));
            float _S425 = Rng_next_0(&r_8);

#line 1561
            if((_S425 * wsum_7) < wOwn_0)
            {


                float3 _S426 = float3(*(kernelContext_45->restir_0+(co_3 + 16U)), *(kernelContext_45->restir_0+(co_3 + 17U)), *(kernelContext_45->restir_0+(co_3 + 18U)));
                float3 _S427 = float3(*(kernelContext_45->restir_0+(co_3 + 19U)), *(kernelContext_45->restir_0+(co_3 + 20U)), *(kernelContext_45->restir_0+(co_3 + 21U)));
                if(_S422 > 9.99999997475242708e-07f)
                {

#line 1567
                    pSel_2 = giTotal_0.x / _S422;

#line 1567
                }
                else
                {

#line 1567
                    pSel_2 = 0.0f;

#line 1567
                }

#line 1567
                if(_S423 > 9.99999997475242708e-07f)
                {

#line 1567
                    wsum_6 = giTotal_0.y / _S423;

#line 1567
                }
                else
                {

#line 1567
                    wsum_6 = 0.0f;

#line 1567
                }

#line 1567
                if(_S424 > 9.99999997475242708e-07f)
                {

#line 1567
                    W_1 = giTotal_0.z / _S424;

#line 1567
                }
                else
                {

#line 1567
                    W_1 = 0.0f;

#line 1567
                }

#line 1567
                float3 _S428 = float3(pSel_2, wsum_6, W_1);

#line 1567
                pSel_2 = pOwn_0;

#line 1567
                cSel_2 = cOwn_0;

#line 1567
                xSel_2 = _S426;

#line 1567
                nSel_2 = _S427;

#line 1567
                lSel_2 = _S428;

#line 1561
            }
            else
            {

#line 1561
                pSel_2 = _S417;

#line 1561
                cSel_2 = _S418;

#line 1561
                xSel_2 = _S419;

#line 1561
                nSel_2 = _S420;

#line 1561
                lSel_2 = _S421;

#line 1561
            }

#line 1561
            wsum_6 = wsum_7;

#line 1555
        }
        else
        {

#line 1555
            pSel_2 = _S417;

#line 1555
            cSel_2 = _S418;

#line 1555
            xSel_2 = _S419;

#line 1555
            nSel_2 = _S420;

#line 1555
            lSel_2 = _S421;

#line 1555
            wsum_6 = wsum_5;

#line 1555
        }

#line 1555
        result_0 = d0_0;

#line 1551
    }
    else
    {

#line 1572
        float3 result_1 = d0_0 + giTotal_0;

#line 1572
        pSel_2 = _S417;

#line 1572
        cSel_2 = _S418;

#line 1572
        xSel_2 = _S419;

#line 1572
        nSel_2 = _S420;

#line 1572
        lSel_2 = _S421;

#line 1572
        wsum_6 = wsum_5;

#line 1572
        result_0 = result_1;

#line 1551
    }

#line 1573
    bool _S429 = pSel_2 > 0.0f;

#line 1573
    if(_S429)
    {

#line 1573
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 1573
    }
    else
    {

#line 1573
        W_1 = 0.0f;

#line 1573
    }
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 1574
    uint k_7 = 0U;
    for(;;)
    {

#line 1575
        if(k_7 < 3U)
        {
        }
        else
        {

#line 1575
            break;
        }
        *(kernelContext_45->restir_0+(co_3 + 16U + k_7)) = xSel_2[k_7];
        *(kernelContext_45->restir_0+(co_3 + 19U + k_7)) = nSel_2[k_7];
        *(kernelContext_45->restir_0+(co_3 + 22U + k_7)) = lSel_2[k_7];

#line 1575
        k_7 = k_7 + 1U;

#line 1575
    }

#line 1581
    *(kernelContext_45->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_45->restir_0+(co_3 + 26U)) = m_1;
    float device* _S430 = kernelContext_45->restir_0+(co_3 + 27U);

#line 1583
    if(_S429)
    {

#line 1583
        k_7 = 1U;

#line 1583
    }
    else
    {

#line 1583
        k_7 = 0U;

#line 1583
    }

#line 1583
    *_S430 = (as_type<float>((k_7)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_2, uint pixel_10, KernelContext_0 thread* kernelContext_46)
{

#line 1588
    Parts_0 _S431 = st_2->parts_0;

#line 1588
    float _S432 = st_2->visLit_0;

#line 1588
    float _S433 = st_2->visTotal_0;

#line 1588
    float3 _S434 = (&st_2->parts_0)->total_0;

#line 1588
    float3 radiance_0;

#line 1594
    if(st_2->gi_0)
    {


        if((st_2->chan_0) >= int(0))
        {

#line 1599
            *(kernelContext_46->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1598
        }

#line 1598
        float3 _S435 = giFinish_0(_S434, pixel_10, kernelContext_46);

#line 1598
        radiance_0 = _S435;

#line 1594
    }
    else
    {

#line 1594
        radiance_0 = _S434;

#line 1594
    }

#line 1594
    bool _S436;

#line 1602
    if(any(isnan(radiance_0)))
    {

#line 1602
        _S436 = true;

#line 1602
    }
    else
    {

#line 1602
        _S436 = any(isinf(radiance_0));

#line 1602
    }

#line 1602
    Parts_0 parts_1;

#line 1602
    float visLit_1;

#line 1602
    float visTotal_1;

#line 1602
    if(_S436)
    {
        float3 _S437 = float3(0.0f) ;

#line 1604
        radiance_0 = _S437;

#line 1604
        (&parts_1)->total_0 = _S437;

#line 1604
        (&parts_1)->directDiffuse_0 = _S437;

#line 1604
        (&parts_1)->indirectDiffuse_0 = _S437;

#line 1604
        (&parts_1)->specular_0 = _S437;

#line 1604
        (&parts_1)->transmission_0 = _S437;

#line 1604
        (&parts_1)->emission_0 = _S437;

#line 1604
        visLit_1 = 0.0f;

#line 1604
        visTotal_1 = 0.0f;

#line 1602
    }
    else
    {

#line 1602
        parts_1 = _S431;

#line 1602
        visLit_1 = _S432;

#line 1602
        visTotal_1 = _S433;

#line 1602
    }

#line 1610
    uint o_8 = 3U * pixel_10;
    float device* _S438 = kernelContext_46->accum_0+o_8;

#line 1611
    *_S438 = *_S438 + radiance_0.x;
    uint _S439 = o_8 + 1U;

#line 1612
    float device* _S440 = kernelContext_46->accum_0+_S439;

#line 1612
    *_S440 = *_S440 + radiance_0.y;
    uint _S441 = o_8 + 2U;

#line 1613
    float device* _S442 = kernelContext_46->accum_0+_S441;

#line 1613
    *_S442 = *_S442 + radiance_0.z;
    if(kernelContext_46->params_0[int(32)] != 0U)
    {
        float l_3 = lum_0(radiance_0);
        float device* _S443 = kernelContext_46->pixelStats_0+o_8;

#line 1617
        *_S443 = *_S443 + 1.0f;
        float device* _S444 = kernelContext_46->pixelStats_0+_S439;

#line 1618
        *_S444 = *_S444 + l_3;
        float device* _S445 = kernelContext_46->pixelStats_0+_S441;

#line 1619
        *_S445 = *_S445 + l_3 * l_3;

#line 1614
    }

#line 1622
    if(kernelContext_46->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S446 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 1625
        uint k_8 = 0U;
        for(;;)
        {

#line 1626
            if(k_8 < 5U)
            {
            }
            else
            {

#line 1626
                break;
            }
            uint _S447 = lo_1 + 3U * k_8;

#line 1628
            float device* _S448 = kernelContext_46->lighting_0+_S447;

#line 1628
            *_S448 = *_S448 + _S446[k_8].x;
            float device* _S449 = kernelContext_46->lighting_0+(_S447 + 1U);

#line 1629
            *_S449 = *_S449 + _S446[k_8].y;
            float device* _S450 = kernelContext_46->lighting_0+(_S447 + 2U);

#line 1630
            *_S450 = *_S450 + _S446[k_8].z;

#line 1626
            k_8 = k_8 + 1U;

#line 1626
        }

#line 1632
        float device* _S451 = kernelContext_46->lighting_0+(lo_1 + 15U);

#line 1632
        *_S451 = *_S451 + visLit_1;
        float device* _S452 = kernelContext_46->lighting_0+(lo_1 + 16U);

#line 1633
        *_S452 = *_S452 + visTotal_1;

#line 1622
    }

#line 1635
    return;
}


#line 7 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]])
{

#line 7
    thread KernelContext_0 kernelContext_47;

#line 7
    (&kernelContext_47)->params_0 = params_1;

#line 7
    (&kernelContext_47)->counts_0 = counts_1;

#line 7
    (&kernelContext_47)->queueIn_0 = queueIn_1;

#line 7
    (&kernelContext_47)->state_0 = state_2;

#line 7
    (&kernelContext_47)->hits_0 = hits_1;

#line 7
    (&kernelContext_47)->restir_0 = restir_2;

#line 7
    (&kernelContext_47)->envPixels_0 = envPixels_1;

#line 7
    (&kernelContext_47)->instances_0 = instances_1;

#line 7
    (&kernelContext_47)->indices_0 = indices_1;

#line 7
    (&kernelContext_47)->positions_0 = positions_1;

#line 7
    (&kernelContext_47)->materials_0 = materials_1;

#line 7
    (&kernelContext_47)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_47)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_47)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_47)->vnormals_0 = vnormals_1;

#line 7
    (&kernelContext_47)->lights_0 = lights_1;

#line 7
    (&kernelContext_47)->emitters_0 = emitters_1;

#line 7
    (&kernelContext_47)->scene_0 = scene_1;

#line 7
    (&kernelContext_47)->lighting_0 = lighting_1;

#line 7
    (&kernelContext_47)->emitCdf_0 = emitCdf_1;

#line 7
    (&kernelContext_47)->envMarginal_0 = envMarginal_1;

#line 7
    (&kernelContext_47)->envCond_0 = envCond_1;

#line 7
    (&kernelContext_47)->queueOut_0 = queueOut_1;

#line 7
    (&kernelContext_47)->accum_0 = accum_1;

#line 7
    (&kernelContext_47)->pixelStats_0 = pixelStats_1;

    uint d_6 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_6)))
    {

#line 12
        return;
    }

#line 12
    uint _S453 = queuedPath_0(i_8, d_6, &kernelContext_47);

#line 12
    PathState_0 _S454 = loadPath_0(_S453, d_6, &kernelContext_47);

    thread PathState_0 st_3 = _S454;
    thread Hit_0 h_10;
    uint _S455 = 4U * _S453;

#line 16
    (&h_10)->hit_0 = (*((&kernelContext_47)->hits_0+_S455)) != 0U;
    (&h_10)->inst_2 = *((&kernelContext_47)->hits_0+(_S455 + 1U));
    (&h_10)->prim_1 = *((&kernelContext_47)->hits_0+(_S455 + 2U));
    (&h_10)->t_3 = (as_type<float>((*((&kernelContext_47)->hits_0+(_S455 + 3U)))));

#line 19
    thread Hit_0 _S456 = h_10;

#line 19
    bool _S457 = shadePath_0(&st_3, &_S456, d_6, _S453, &kernelContext_47);

#line 19
    bool _S458;
    if(_S457)
    {

#line 20
        _S458 = (d_6 + 1U) < ((&kernelContext_47)->params_0)[int(7)];

#line 20
    }
    else
    {

#line 20
        _S458 = false;

#line 20
    }

#line 20
    if(_S458)
    {

#line 20
        thread PathState_0 _S459 = st_3;

#line 20
        storePath_0(&_S459, _S453, &kernelContext_47);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_47)->counts_0+(d_6 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_47)->queueOut_0+slot_3) = _S453;

#line 20
    }
    else
    {

#line 20
        thread PathState_0 _S460 = st_3;

#line 20
        finishPath_0(&_S460, _S453, &kernelContext_47);

#line 20
    }

#line 29
    return;
}

