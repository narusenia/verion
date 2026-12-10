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


#line 50 "shaders/include/pt_core.slang"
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


#line 73 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 90
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 90
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 80
struct Rng_0
{
    uint state_1;
};


#line 83
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S3 = pcg_0(this_0->state_1);

#line 85
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 476
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 604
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


#line 633
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 639
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 641
    float _S6 = float(h_0);

#line 641
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 642
    float _S8 = Rng_next_0(&rng_1);

#line 642
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 642
    float _S10 = pf_0(39U, kernelContext_2);

#line 642
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 643
    float _S12 = Rng_next_0(&rng_1);

#line 643
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 643
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 644
    float _S16 = pf_0(4U, kernelContext_2);

#line 644
    float3 focal_0 = _S15 * float3(_S16) ;

#line 644
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 645
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 646
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 647
    float _S21 = lensR_0 * sin(lensA_0);
    float3 _S22 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 649
    uint r_0 = 0U;
    for(;;)
    {

#line 650
        if(r_0 < 3U)
        {
        }
        else
        {

#line 650
            break;
        }
        uint _S23 = 4U * r_0;

#line 652
        uint _S24 = 8U + _S23;

#line 652
        uint _S25 = 9U + _S23;

#line 652
        uint _S26 = 10U + _S23;

#line 652
        (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S24]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S25]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S26]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S23])));
        (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S24]))) * _S22.x + (as_type<float>((kernelContext_2->params_0[_S25]))) * _S22.y + (as_type<float>((kernelContext_2->params_0[_S26]))) * _S22.z;

#line 650
        r_0 = r_0 + 1U;

#line 650
    }

#line 655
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

#line 668
    (&(&s_1)->parts_0)->total_0 = _S27;

#line 668
    (&(&s_1)->parts_0)->directDiffuse_0 = _S27;

#line 668
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S27;

#line 668
    (&(&s_1)->parts_0)->specular_0 = _S27;

#line 668
    (&(&s_1)->parts_0)->transmission_0 = _S27;

#line 668
    (&(&s_1)->parts_0)->emission_0 = _S27;
    return s_1;
}


#line 1535
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 1535
    PathState_0 _S28 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 1535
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


#line 55 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 700
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 700
    return pixel_0 * 80U + which_0 * 28U;
}


#line 966
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_8->params_0[int(6)] & 1U);
    float _S52 = (as_type<float>((0U)));

#line 969
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S52;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S52;
    return;
}


#line 92
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 94
    bool _S53;
    if(depth_2 > 0U)
    {

#line 95
        _S53 = limit_0 > 0.0f;

#line 95
    }
    else
    {

#line 95
        _S53 = false;

#line 95
    }

#line 95
    float3 _S54;

#line 95
    if(_S53)
    {
        float _S55 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S55 > limit_0)
        {

#line 98
            _S54 = c_0 * float3((limit_0 / _S55)) ;

#line 98
        }
        else
        {

#line 98
            _S54 = c_0;

#line 98
        }

#line 95
    }
    else
    {

#line 95
        _S54 = c_0;

#line 95
    }

#line 101
    return _S54;
}


#line 510
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 513
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 512
    }
    else
    {

#line 514
        if(cls_1 == 0U)
        {

#line 515
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 514
        }
        else
        {

#line 516
            if(cls_1 == 1U)
            {

#line 517
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 516
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 516
            }

#line 514
        }

#line 512
    }

#line 520
    return;
}


#line 486
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 486
    float3 _S56 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S56;
    Parts_file_0(this_2, depth_4, cls_2, _S56);
    return;
}


#line 278
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_11)
{
    uint w_2 = kernelContext_11->params_0[int(24)];
    uint h_1 = kernelContext_11->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_1)), h_1 - 1U);
    return;
}


#line 271
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_12)
{
    uint o_0 = 3U * (j_1 * kernelContext_12->params_0[int(24)] + i_3);
    return float3(kernelContext_12->envPixels_0[o_0], kernelContext_12->envPixels_0[o_0 + 1U], kernelContext_12->envPixels_0[o_0 + 2U]);
}


#line 211
float lum_0(float3 c_3)
{

#line 211
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 297
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 299
    thread uint j_2;

#line 299
    envCoords_0(d_1, &i_4, &j_2, kernelContext_13);

#line 299
    float3 _S57 = envTexel_0(i_4, j_2, kernelContext_13);

    float _S58 = lum_0(_S57);

#line 301
    float _S59 = pf_0(26U, kernelContext_13);

#line 301
    return _S58 * _S59;
}


#line 288
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_5;

#line 290
    thread uint j_3;

#line 290
    envCoords_0(d_2, &i_5, &j_3, kernelContext_14);

#line 290
    float3 _S60 = envTexel_0(i_5, j_3, kernelContext_14);

    return _S60;
}


#line 118
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_15)
{

#line 118
    uint _S61 = 3U * v_2;

#line 118
    return float3(kernelContext_15->positions_0[_S61], kernelContext_15->positions_0[_S61 + 1U], kernelContext_15->positions_0[_S61 + 2U]);
}


#line 120
float3 transformPoint_0(uint base_0, float3 p_3, KernelContext_0 thread* kernelContext_16)
{
    thread float3 r_1;

#line 122
    uint row_0 = 0U;
    for(;;)
    {

#line 123
        if(row_0 < 3U)
        {
        }
        else
        {

#line 123
            break;
        }
        uint o_1 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_16->instances_0[o_1]))) * p_3.x + (as_type<float>((kernelContext_16->instances_0[o_1 + 1U]))) * p_3.y + (as_type<float>((kernelContext_16->instances_0[o_1 + 2U]))) * p_3.z + (as_type<float>((kernelContext_16->instances_0[o_1 + 3U])));

#line 123
        row_0 = row_0 + 1U;

#line 123
    }

#line 128
    return r_1;
}


#line 328
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 546
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_18)
{
    uint _S62 = instIdx_0 * 16U;

#line 548
    uint mi_0 = kernelContext_18->instances_0[_S62 + 2U] * 24U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 550
    bool _S63;
    if(tex_1 > 0U)
    {

#line 551
        _S63 = op_0 > 0.0f;

#line 551
    }
    else
    {

#line 551
        _S63 = false;

#line 551
    }

#line 551
    float op_1;

#line 551
    if(_S63)
    {
        uint tri_0 = kernelContext_18->instances_0[_S62 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_18->instances_0[_S62];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S64 = tri_0 + 1U;
        uint _S65 = tri_0 + 2U;

#line 557
        float3 _S66 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S64] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S64] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S65] + vo_0)], kernelContext_18->uvs_0[2U * (kernelContext_18->indices_0[_S65] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 557
        op_1 = op_0 * _S66.x;

#line 551
    }
    else
    {

#line 551
        op_1 = op_0;

#line 551
    }

#line 560
    return op_1;
}


#line 701
uint restirScratch_0(uint pixel_2)
{

#line 701
    return pixel_2 * 80U + 56U;
}


#line 143
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_19)
{

#line 143
    uint _S67 = 3U * v_3;

#line 143
    return float3(kernelContext_19->vnormals_0[_S67], kernelContext_19->vnormals_0[_S67 + 1U], kernelContext_19->vnormals_0[_S67 + 2U]);
}


#line 133
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_20)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_20->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_20->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 138
    float s_3;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 139
        s_3 = -1.0f;

#line 139
    }
    else
    {

#line 139
        s_3 = 1.0f;

#line 139
    }
    return float3(s_3)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 225
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_21)
{

#line 225
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 16U + 5888U + 2U * inst_0 + 1U];
}


#line 224
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_22)
{

#line 224
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + 5888U + 2U * inst_1];
}


#line 185
void basis_0(float3 n_1, float3 thread* t_0, float3 thread* b_0)
{

#line 185
    float3 a_0;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 187
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 187
    }
    else
    {

#line 187
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 187
    }
    float3 _S68 = normalize(cross(n_1, a_0));

#line 188
    *b_0 = _S68;
    *t_0 = cross(_S68, n_1);
    return;
}


#line 174
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 178
        return 1.0f;
    }

#line 179
    float cost_0 = sqrt(1.0f - s2_0);
    float _S69 = eta_0 * cost_0;

#line 180
    float rs_0 = (cosi_0 - _S69) / (cosi_0 + _S69);
    float _S70 = eta_0 * cosi_0;

#line 181
    float rp_0 = (_S70 - cost_0) / (_S70 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 222
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_23)
{

#line 222
    return (as_type<float>((kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 16U + i_6])));
}


#line 390
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_24)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S71 = min(uint(x_1), 14U);
    uint _S72 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S73 = x_1 - float(_S71);
    float _S74 = y_0 - float(_S72);
    float fz_0 = z_0 - float(z0_0);

#line 400
    uint k_0;
    if(outside_0)
    {

#line 401
        k_0 = 0U;

#line 401
    }
    else
    {

#line 401
        k_0 = 9U;

#line 401
    }

#line 401
    uint _S75 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 402
    k_0 = 0U;
    for(;;)
    {

#line 403
        if(k_0 < 2U)
        {
        }
        else
        {

#line 403
            break;
        }

        uint _S76 = 1280U + (_S75 + ((z0_0 + k_0) * 16U + _S72) * 16U + _S71);

#line 406
        float _S77 = albedoAt_0(_S76, kernelContext_24);

#line 406
        float _S78 = albedoAt_0(_S76 + 1U, kernelContext_24);

#line 406
        float a_1 = mix(_S77, _S78, _S73);
        uint _S79 = _S76 + 16U;

#line 407
        float _S80 = albedoAt_0(_S79, kernelContext_24);

#line 407
        float _S81 = albedoAt_0(_S79 + 1U, kernelContext_24);
        c_4[k_0] = mix(a_1, mix(_S80, _S81, _S73), _S74);

#line 403
        k_0 = k_0 + 1U;

#line 403
    }

#line 410
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_25)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S82 = min(uint(x_2), 14U);
    uint _S83 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S82);
    float fy_0 = y_1 - float(_S83);
    uint _S84 = 1024U + _S83 * 16U + _S82;

#line 422
    float _S85 = albedoAt_0(_S84, kernelContext_25);

#line 422
    float _S86 = albedoAt_0(_S84 + 1U, kernelContext_25);

#line 422
    float a_2 = mix(_S85, _S86, fx_0);
    uint _S87 = 1024U + (_S83 + 1U) * 16U + _S82;

#line 423
    float _S88 = albedoAt_0(_S87, kernelContext_25);

#line 423
    float _S89 = albedoAt_0(_S87 + 1U, kernelContext_25);
    return mix(a_2, mix(_S88, _S89, fx_0), fy_0);
}


#line 57
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 110
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_26)
{
    uint w_3 = kernelContext_26->params_0[int(0)];
    uint _S90 = pixel_3 / w_3;

#line 113
    uint _S91 = _S90 * 32U / kernelContext_26->params_0[int(1)];

#line 113
    uint _S92 = _S91 * 32U;

#line 113
    uint _S93 = pixel_3 % w_3;

#line 113
    uint _S94 = _S93 * 32U / w_3;

#line 113
    uint tile_0 = _S92 + _S94;
    return ((kernelContext_26->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 229
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_27)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_27->lights_0[po_0]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_27->lights_0[po_0 + 2U])))))));

#line 235
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 236
        ph_1 = ph_0 + 360.0f;

#line 236
    }
    else
    {

#line 236
        ph_1 = ph_0;

#line 236
    }

    uint _S95 = min(uint(th_0), 179U);
    uint _S96 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S95);

    uint t_1 = po_0 + 9U;
    uint _S97 = t_1 + _S96 * 181U + _S95;
    uint _S98 = t_1 + (_S96 + 1U) * 181U + _S95;
    return mix(mix((as_type<float>((kernelContext_27->lights_0[_S97]))), (as_type<float>((kernelContext_27->lights_0[_S97 + 1U]))), ft_0), mix((as_type<float>((kernelContext_27->lights_0[_S98]))), (as_type<float>((kernelContext_27->lights_0[_S98 + 1U]))), ft_0), ph_1 - float(_S96));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 565 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_28)
{
    bool _S99 = kernelContext_28->params_0[int(81)] == 0U;

#line 567
    uint layer_0 = 0U;

#line 567
    float3 _S100 = o_2;

#line 567
    float _S101 = tmax_0;
    for(;;)
    {

#line 568
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 568
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S100;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S101;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_28->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 577
            bool _S102 = ((&q_0)->next());

#line 577
            if(_S102)
            {
            }
            else
            {

#line 577
                break;
            }

#line 577
        }
        uint _S103 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 578
        if(_S103 != 1U)
        {

#line 579
            return false;
        }

#line 580
        if(_S99)
        {

#line 581
            return true;
        }

#line 582
        uint _S104 = ((&q_0)->get_committed_instance_id());

#line 582
        uint _S105 = ((&q_0)->get_committed_primitive_id());

#line 582
        float2 _S106 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 582
        float _S107 = opacityAt_0(_S104, _S105, _S106, kernelContext_28);
        if(_S107 >= 1.0f)
        {

#line 584
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S100.x))) * 73856093U) ^ ((as_type<uint>((_S100.y))) * 19349663U)) ^ ((as_type<uint>((_S100.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S107)
        {

#line 593
            return true;
        }

#line 594
        float _S108 = ((&q_0)->get_committed_distance());

#line 594
        float adv_0 = _S108 + 9.9999997473787516e-05f;
        float3 _S109 = _S100 + d_4 * float3(adv_0) ;
        float _S110 = _S101 - adv_0;
        if(_S110 <= 0.0f)
        {

#line 598
            return false;
        }

#line 568
        layer_0 = layer_0 + 1U;

#line 568
        _S100 = _S109;

#line 568
        _S101 = _S110;

#line 568
    }

#line 600
    return true;
}


#line 159
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_5 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 152
float G1_0(float cosT_0, float alpha_1)
{
    float c2_0 = cosT_0 * cosT_0;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_1 * alpha_1 * ((1.0f - c2_0) / max(c2_0, 9.99999993922529029e-09f))));
}


#line 166
float3 schlick_0(float3 f0_0, float c_5)
{
    float m_0 = 1.0f - saturate(c_5);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 364
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_29)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S111 = min(uint(x_3), 30U);
    uint _S112 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S111);
    float fy_1 = y_2 - float(_S112);
    uint _S113 = _S112 * 32U + _S111;

#line 372
    float _S114 = albedoAt_0(_S113, kernelContext_29);

#line 372
    float _S115 = albedoAt_0(_S113 + 1U, kernelContext_29);

#line 372
    float a_3 = mix(_S114, _S115, fx_1);
    uint _S116 = (_S112 + 1U) * 32U + _S111;

#line 373
    float _S117 = albedoAt_0(_S116, kernelContext_29);

#line 373
    float _S118 = albedoAt_0(_S116 + 1U, kernelContext_29);
    return mix(a_3, mix(_S117, _S118, fx_1), fy_1);
}


#line 338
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


#line 381
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_30)
{
    if(kernelContext_30->params_0[int(29)] == 0U)
    {

#line 384
        return float3(1.0f) ;
    }

#line 384
    float3 _S119 = s_4->albedo_0;

#line 384
    float _S120 = ggxAlbedo_0(cosO_3, s_4->alpha_3, kernelContext_30);
    return float3(1.0f)  + _S119 * float3((1.0f / max(_S120, 0.05000000074505806f) - 1.0f)) ;
}


#line 429
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{



    return (2.0f + 1.0f / alpha_4) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_4) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 356
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 439
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_31)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S121 = max(dot(woL_0, hh_0), 0.0f);

    float _S122 = hh_0.z;

#line 444
    float _S123 = woL_0.z;

#line 444
    float _S124 = wiL_0.z;

#line 444
    float _S125 = 4.0f * _S123;

#line 444
    float core_0 = D_0(_S122, s_5->alpha_3) * G1_0(_S123, s_5->alpha_3) * G1_0(_S124, s_5->alpha_3) / _S125;

#line 444
    float _S126 = s_5->transmission_1;

    thread Lobes_0 l_0;

#line 446
    float _S127 = s_5->metallic_0;

#line 446
    float3 _S128 = s_5->albedo_0;
    float3 _S129 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S121);

#line 447
    float3 _S130 = multiscatterFactor_0(s_5, _S123, kernelContext_31);
    float _S131 = 1.0f - _S127;

#line 448
    float _S132 = 1.0f - _S126;

#line 447
    (&l_0)->specular_1 = _S129 * _S130 * float3(core_0)  + float3((_S131 * (_S126 * fresnelDielectric_0(_S121, s_5->eta_1) * s_5->tComp_0 + _S132 * fresnelDielectric_0(_S121, s_5->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S131 * _S132 * (1.0f - s_5->fSel_0)))  * _S128 * float3((_S124 / 3.1415927410125732f)) ;

#line 449
    float _S133 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 451
        float3 _S134 = float3((1.0f - _S133)) ;

        (&l_0)->specular_1 = _S134 * (&l_0)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S123, _S124, _S122, s_5->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S134;

#line 451
    }

#line 451
    float _S135 = s_5->coat_0;

#line 456
    if((s_5->coat_0) > 0.0f)
    {

#line 456
        float3 _S136 = float3((1.0f - s_5->coatP_0)) ;

#line 462
        (&l_0)->specular_1 = _S136 * (&l_0)->specular_1 + float3((_S135 * fresnelDielectric_0(_S121, 1.5f) * (D_0(_S122, s_5->coatAlpha_0) * G1_0(_S123, s_5->coatAlpha_0) * G1_0(_S124, s_5->coatAlpha_0) / _S125))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S136;

#line 456
    }

#line 465
    return l_0;
}


#line 494
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_6, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_32)
{
    if(depth_5 > 0U)
    {

#line 496
        float3 _S137 = clampIndirect_0(depth_5, c_6, kernelContext_32);


        this_3->total_0 = this_3->total_0 + _S137;
        Parts_file_0(this_3, depth_5, cls_3, _S137);

#line 496
    }
    else
    {

#line 504
        this_3->total_0 = this_3->total_0 + c_6;
        this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
        this_3->specular_0 = this_3->specular_0 + cs_0;

#line 496
    }

#line 508
    return;
}


#line 250
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_33)
{

#line 250
    bool _S138;

    if(any(isnan(u_1)))
    {

#line 252
        _S138 = true;

#line 252
    }
    else
    {

#line 252
        _S138 = any(isinf(u_1));

#line 252
    }

#line 252
    if(_S138)
    {

#line 252
        _S138 = true;

#line 252
    }
    else
    {

#line 252
        _S138 = any(isnan(s_6));

#line 252
    }

#line 252
    if(_S138)
    {

#line 252
        _S138 = true;

#line 252
    }
    else
    {

#line 252
        _S138 = any(isinf(s_6));

#line 252
    }

#line 252
    if(_S138)
    {

#line 253
        return;
    }

#line 254
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_6);
    float device* _S139 = kernelContext_33->lighting_0+o_3;

#line 257
    *_S139 = *_S139 + u_1.x;
    float device* _S140 = kernelContext_33->lighting_0+(o_3 + 1U);

#line 258
    *_S140 = *_S140 + u_1.y;
    float device* _S141 = kernelContext_33->lighting_0+(o_3 + 2U);

#line 259
    *_S141 = *_S141 + u_1.z;
    float device* _S142 = kernelContext_33->lighting_0+(o_3 + 3U);

#line 260
    *_S142 = *_S142 + w_4;
    float device* _S143 = kernelContext_33->lighting_0+(o_3 + 4U);

#line 261
    *_S143 = *_S143 + w_4 * r_3;
    float device* _S144 = kernelContext_33->lighting_0+(o_3 + 5U);

#line 262
    *_S144 = *_S144 + s_6.x;
    float device* _S145 = kernelContext_33->lighting_0+(o_3 + 6U);

#line 263
    *_S145 = *_S145 + s_6.y;
    float device* _S146 = kernelContext_33->lighting_0+(o_3 + 7U);

#line 264
    *_S146 = *_S146 + s_6.z;
    float device* _S147 = kernelContext_33->lighting_0+(o_3 + 8U);

#line 265
    *_S147 = *_S147 + wd_0 * wi_0.x;
    float device* _S148 = kernelContext_33->lighting_0+(o_3 + 9U);

#line 266
    *_S148 = *_S148 + wd_0 * wi_0.y;
    float device* _S149 = kernelContext_33->lighting_0+(o_3 + 10U);

#line 267
    *_S149 = *_S149 + wd_0 * wi_0.z;
    float device* _S150 = kernelContext_33->lighting_0+(o_3 + 11U);

#line 268
    *_S150 = *_S150 + wd_0 * lit_0;
    return;
}


#line 866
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


#line 468
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_35)
{

#line 468
    Lobes_0 _S151 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_35);


    return _S151.specular_1 + _S151.diffuse_0;
}


#line 882
void restirGIPrepare_0(uint pixel_6, float3 p_5, float3 n_3, float pHitT_0, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_36)
{
    uint w_5 = kernelContext_36->params_0[int(0)];
    uint _S152 = kernelContext_36->params_0[int(6)] & 1U;
    float _S153 = float(max(kernelContext_36->params_0[int(38)], 1U));



    float3 _S154 = float3(0.0f) ;

#line 890
    float pSel_0;

#line 890
    float mTotal_0;

#line 890
    float wsum_0;

#line 890
    float3 cSel_0;

#line 890
    float3 xSel_0;

#line 890
    float3 nSel_0;

#line 890
    float3 lSel_0;

#line 890
    uint k_1;



    if(kernelContext_36->params_0[int(6)] > 0U)
    {
        uint _S155 = pixel_6 % w_5;

#line 896
        int nx_0 = int(_S155);
        uint _S156 = pixel_6 / w_5;

#line 897
        int ny_0 = int(_S156);
        uint _S157 = kernelContext_36->params_0[int(85)];
        int _S158 = int(kernelContext_36->params_0[int(84)]);

#line 899
        pSel_0 = 0.0f;

#line 899
        cSel_0 = _S154;

#line 899
        xSel_0 = _S154;

#line 899
        nSel_0 = _S154;

#line 899
        lSel_0 = _S154;

#line 899
        k_1 = 0U;

#line 899
        mTotal_0 = 0.0f;

#line 899
        wsum_0 = 0.0f;
        for(;;)
        {

#line 900
            if(k_1 < (1U + _S157))
            {
            }
            else
            {

#line 900
                break;
            }

#line 900
            bool _S159;

#line 900
            bool _S160;

#line 900
            bool _S161;

#line 900
            int ny_1;

#line 900
            int nx_1;



            if(k_1 > 0U)
            {
                float _S162 = Rng_next_0(rng_2);

#line 906
                float _S163 = float(int(2) * _S158 + int(1));

#line 906
                int nx_2 = nx_0 + (int(_S162 * _S163) - _S158);
                float _S164 = Rng_next_0(rng_2);

#line 907
                int ny_2 = ny_0 + (int(_S164 * _S163) - _S158);
                if(nx_2 < int(0))
                {

#line 908
                    _S159 = true;

#line 908
                }
                else
                {

#line 908
                    _S159 = ny_2 < int(0);

#line 908
                }

#line 908
                if(_S159)
                {

#line 908
                    _S160 = true;

#line 908
                }
                else
                {

#line 908
                    _S160 = nx_2 >= int(w_5);

#line 908
                }

#line 908
                if(_S160)
                {

#line 908
                    _S161 = true;

#line 908
                }
                else
                {

#line 908
                    _S161 = ny_2 >= int(kernelContext_36->params_0[int(1)]);

#line 908
                }

#line 908
                if(_S161)
                {

#line 909
                    k_1 = k_1 + 1U;

#line 900
                    continue;
                }

#line 900
                ny_1 = ny_2;

#line 900
                nx_1 = nx_2;



            }
            else
            {

#line 904
                ny_1 = ny_0;

#line 904
                nx_1 = nx_0;

#line 904
            }

#line 911
            uint ro_0 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S152 ^ 1U);
            if((as_type<uint>((*(kernelContext_36->restir_0+(ro_0 + 14U))))) == 0U)
            {

#line 912
                _S159 = true;

#line 912
            }
            else
            {

#line 912
                _S159 = (as_type<uint>((*(kernelContext_36->restir_0+(ro_0 + 27U))))) == 0U;

#line 912
            }

#line 912
            if(_S159)
            {

#line 913
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 914
            float3 pq_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 8U)), *(kernelContext_36->restir_0+(ro_0 + 9U)), *(kernelContext_36->restir_0+(ro_0 + 10U)));

            if((dot(float3(*(kernelContext_36->restir_0+(ro_0 + 11U)), *(kernelContext_36->restir_0+(ro_0 + 12U)), *(kernelContext_36->restir_0+(ro_0 + 13U))), n_3)) < 0.89999997615814209f)
            {

#line 916
                _S160 = true;

#line 916
            }
            else
            {

#line 916
                _S160 = (length(pq_0 - p_5)) > (0.05000000074505806f * max(pHitT_0, 0.0099999997764825821f));

#line 916
            }

#line 916
            if(_S160)
            {

#line 917
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 918
            float3 x2_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 16U)), *(kernelContext_36->restir_0+(ro_0 + 17U)), *(kernelContext_36->restir_0+(ro_0 + 18U)));
            float3 n2_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 19U)), *(kernelContext_36->restir_0+(ro_0 + 20U)), *(kernelContext_36->restir_0+(ro_0 + 21U)));
            float3 l2_0 = float3(*(kernelContext_36->restir_0+(ro_0 + 22U)), *(kernelContext_36->restir_0+(ro_0 + 23U)), *(kernelContext_36->restir_0+(ro_0 + 24U)));
            float _S165 = min(*(kernelContext_36->restir_0+(ro_0 + 26U)), _S153);
            float mTotal_1 = mTotal_0 + _S165;
            float3 toX_0 = x2_0 - p_5;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_3, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 930
                _S161 = true;

#line 930
            }
            else
            {

#line 930
                _S161 = dR_0 < 0.0010000000474974513f;

#line 930
            }

#line 930
            bool _S166;

#line 930
            if(_S161)
            {

#line 930
                _S166 = true;

#line 930
            }
            else
            {

#line 930
                _S166 = cosR_0 < 0.0010000000474974513f;

#line 930
            }

#line 930
            bool _S167;

#line 930
            if(_S166)
            {

#line 930
                _S167 = true;

#line 930
            }
            else
            {

#line 930
                _S167 = cosQ_0 < 0.0010000000474974513f;

#line 930
            }

#line 930
            if(_S167)
            {

#line 930
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 932
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 932
            bool _S168;
            if(jac_0 > 10.0f)
            {

#line 933
                _S168 = true;

#line 933
            }
            else
            {

#line 933
                _S168 = jac_0 < 0.10000000149011612f;

#line 933
            }

#line 933
            if(_S168)
            {

#line 933
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 900
            float3 _S169 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_36);

#line 935
            float3 c_7 = _S169 * l2_0;
            float phat_0 = lum_0(c_7);

#line 936
            bool _S170;
            if(phat_0 <= 0.0f)
            {

#line 937
                _S170 = true;

#line 937
            }
            else
            {

#line 937
                bool _S171 = occluded_0(p_5, wi_1, dR_0 * 0.99900001287460327f, kernelContext_36);

#line 937
                _S170 = _S171;

#line 937
            }

#line 937
            if(_S170)
            {

#line 937
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 939
            float wgt_0 = phat_0 * *(kernelContext_36->restir_0+(ro_0 + 25U)) * _S165 * jac_0;
            float wsum_1 = wsum_0 + wgt_0;
            float _S172 = Rng_next_0(rng_2);

#line 941
            float pSel_1;

#line 941
            float3 cSel_1;

#line 941
            float3 xSel_1;

#line 941
            float3 nSel_1;

#line 941
            float3 lSel_1;

#line 941
            if((_S172 * wsum_1) < wgt_0)
            {

#line 941
                pSel_1 = phat_0;

#line 941
                cSel_1 = c_7;

#line 941
                xSel_1 = x2_0;

#line 941
                nSel_1 = n2_0;

#line 941
                lSel_1 = l2_0;

#line 941
            }
            else
            {

#line 941
                pSel_1 = pSel_0;

#line 941
                cSel_1 = cSel_0;

#line 941
                xSel_1 = xSel_0;

#line 941
                nSel_1 = nSel_0;

#line 941
                lSel_1 = lSel_0;

#line 941
            }

#line 941
            pSel_0 = pSel_1;

#line 941
            cSel_0 = cSel_1;

#line 941
            xSel_0 = xSel_1;

#line 941
            nSel_0 = nSel_1;

#line 941
            lSel_0 = lSel_1;

#line 941
            mTotal_0 = mTotal_1;

#line 941
            wsum_0 = wsum_1;

#line 900
            k_1 = k_1 + 1U;

#line 900
        }

#line 894
    }
    else
    {

#line 894
        pSel_0 = 0.0f;

#line 894
        cSel_0 = _S154;

#line 894
        xSel_0 = _S154;

#line 894
        nSel_0 = _S154;

#line 894
        lSel_0 = _S154;

#line 894
        wsum_0 = 0.0f;

#line 894
        mTotal_0 = 0.0f;

#line 894
    }

#line 951
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_36->restir_0+so_0) = wsum_0;
    *(kernelContext_36->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_36->restir_0+(so_0 + 2U)) = pSel_0;

#line 954
    k_1 = 0U;
    for(;;)
    {

#line 955
        if(k_1 < 3U)
        {
        }
        else
        {

#line 955
            break;
        }
        *(kernelContext_36->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_36->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_36->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_36->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 955
        k_1 = k_1 + 1U;

#line 955
    }

#line 962
    *(kernelContext_36->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 304
uint sampleAlias_0(float device* table_0, uint base_2, uint n_4, float u_2)
{
    float x_4 = u_2 * float(n_4);
    uint _S173 = min(uint(x_4), n_4 - 1U);

    uint _S174 = base_2 + 2U * _S173;

#line 309
    uint _S175;

#line 309
    if((x_4 - float(_S173)) < table_0[_S174])
    {

#line 309
        _S175 = _S173;

#line 309
    }
    else
    {

#line 309
        _S175 = (as_type<uint>((table_0[_S174 + 1U])));

#line 309
    }

#line 309
    return _S175;
}


#line 706
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_6, float3 n_5, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_37)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_37->emitters_0[o_4], kernelContext_37->emitters_0[o_4 + 1U], kernelContext_37->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_37->emitters_0[o_4 + 3U], kernelContext_37->emitters_0[o_4 + 4U], kernelContext_37->emitters_0[o_4 + 5U]);
    float3 c_8 = float3(kernelContext_37->emitters_0[o_4 + 6U], kernelContext_37->emitters_0[o_4 + 7U], kernelContext_37->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_6;
    float d2_0 = dot(toL_0, toL_0);
    float _S176 = sqrt(d2_0);

#line 714
    *dist_0 = _S176;
    float3 _S177 = toL_0 / float3(max(_S176, 9.99999997475242708e-07f)) ;

#line 715
    *wi_2 = _S177;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_8 - a_4)), _S177));
    *cosi_1 = dot(n_5, _S177);
    *g_0 = float3(kernelContext_37->emitters_0[o_4 + 9U], kernelContext_37->emitters_0[o_4 + 10U], kernelContext_37->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_37->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_37->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 721
    bool _S178;

    if((*cosi_1) > 0.0f)
    {

#line 723
        _S178 = cosl_0 > 9.9999997473787516e-06f;

#line 723
    }
    else
    {

#line 723
        _S178 = false;

#line 723
    }

#line 723
    if(_S178)
    {

#line 723
        _S178 = d2_0 > 9.999999960041972e-13f;

#line 723
    }
    else
    {

#line 723
        _S178 = false;

#line 723
    }

#line 723
    if(_S178)
    {

#line 723
        _S178 = ((as_type<uint>((kernelContext_37->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 723
    }
    else
    {

#line 723
        _S178 = false;

#line 723
    }

#line 723
    return _S178;
}


#line 525
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S179 = woL_3.z;

#line 529
    float _S180 = hh_1.z;

#line 529
    float _S181 = 4.0f * _S179;

    float _S182 = 1.0f - s_8->metallic_0;

#line 531
    float _S183 = 1.0f - s_8->transmission_1;
    float _S184 = wiL_2.z;
    float q_1 = (s_8->metallic_0 + _S182 * (s_8->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_8->eta_1) + _S183 * s_8->fSel_0)) * (G1_0(_S179, s_8->alpha_3) * D_0(_S180, s_8->alpha_3) / _S181) + _S182 * _S183 * (1.0f - s_8->fSel_0) * _S184 / 3.1415927410125732f;

#line 533
    float _S185 = s_8->sheenP_0;

#line 533
    float q_2;
    if((s_8->sheenP_0) > 0.0f)
    {

#line 534
        q_2 = (1.0f - _S185) * q_1 + _S185 * _S184 / 3.1415927410125732f;

#line 534
    }
    else
    {

#line 534
        q_2 = q_1;

#line 534
    }

    if((s_8->coat_0) > 0.0f)
    {

#line 536
        q_2 = (1.0f - s_8->coatP_0) * q_2 + s_8->coatP_0 * (G1_0(_S179, s_8->coatAlpha_0) * D_0(_S180, s_8->coatAlpha_0) / _S181);

#line 536
    }

#line 541
    return q_2;
}


#line 727
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 727
    float _S186 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S187 = plsa_1 * plsa_1;

#line 730
    return _S187 / max(_S187 + _S186 * _S186, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 747
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, float3 p_7, float3 n_6, float pHitT_1, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_38)
{

#line 747
    uint selE_0;

#line 747
    float q_3;

#line 747
    float phat_1;

#line 747
    float selPhat_0;

#line 747
    float3 selX_0;

#line 747
    bool _S188;

    uint w_6 = kernelContext_38->params_0[int(0)];
    uint cur_0 = kernelContext_38->params_0[int(6)] & 1U;
    uint _S189 = kernelContext_38->params_0[int(23)];
    float _S190 = float(max(kernelContext_38->params_0[int(38)], 1U));



    float3 _S191 = float3(0.0f) ;

#line 756
    uint selE_1 = 0U;

#line 756
    float selPhat_1 = 0.0f;

#line 756
    float3 selX_1 = _S191;

#line 756
    uint k_2 = 0U;

#line 756
    float mTotal_2 = 0.0f;

#line 756
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 758
        if(k_2 < (max(kernelContext_38->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 758
            break;
        }
        float ue_0 = Rng_next_0(rng_3);
        float ua_0 = Rng_next_0(rng_3);
        float ub_0 = Rng_next_0(rng_3);
        uint lo_0 = sampleAlias_0(kernelContext_38->emitCdf_0, 0U, _S189, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_38->emitters_0[o_5], kernelContext_38->emitters_0[o_5 + 1U], kernelContext_38->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_38->emitters_0[o_5 + 3U], kernelContext_38->emitters_0[o_5 + 4U], kernelContext_38->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_38->emitters_0[o_5 + 6U], kernelContext_38->emitters_0[o_5 + 7U], kernelContext_38->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_38->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 771
            q_3 = kernelContext_38->emitters_0[o_5 + 13U] / area_0;

#line 771
        }
        else
        {

#line 771
            q_3 = 0.0f;

#line 771
        }
        thread float3 wi_3;

#line 772
        thread float3 g_1;
        thread float dist_1;

#line 773
        thread float cosi_2;

#line 773
        thread float plsa_2;

        if(q_3 > 0.0f)
        {

#line 775
            bool _S192 = restirLight_0(lo_0, recv_1, x_7, p_7, n_6, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_38);

#line 775
            _S188 = _S192;

#line 775
        }
        else
        {

#line 775
            _S188 = false;

#line 775
        }

#line 775
        if(_S188)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 777
            float3 _S193 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_38);
            float _S194 = lum_0(_S193 * g_1);

#line 778
            float _S195 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 778
            phat_1 = _S194 * _S195;

#line 775
        }
        else
        {

#line 775
            phat_1 = 0.0f;

#line 775
        }

#line 780
        float wgt_1 = phat_1 / max(q_3, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S196 = Rng_next_0(rng_3);

#line 785
            if((_S196 * wsum_3) < wgt_1)
            {

#line 785
                selE_0 = lo_0 + 1U;

#line 785
                selPhat_0 = phat_1;

#line 785
                selX_0 = x_7;

#line 785
            }
            else
            {

#line 785
                selE_0 = selE_1;

#line 785
                selPhat_0 = selPhat_1;

#line 785
                selX_0 = selX_1;

#line 785
            }

#line 785
            selE_1 = selE_0;

#line 785
            selPhat_1 = selPhat_0;

#line 785
            selX_1 = selX_0;

#line 785
            wsum_2 = wsum_3;

#line 782
        }

#line 758
        k_2 = k_2 + 1U;

#line 758
        mTotal_2 = mTotal_3;

#line 758
    }

#line 793
    if(kernelContext_38->params_0[int(6)] > 0U)
    {
        uint _S197 = pixel_7 % w_6;

#line 795
        int nx_3 = int(_S197);
        uint _S198 = pixel_7 / w_6;

#line 796
        int ny_3 = int(_S198);
        uint _S199 = kernelContext_38->params_0[int(85)];
        int _S200 = int(kernelContext_38->params_0[int(84)]);

#line 798
        k_2 = 0U;
        for(;;)
        {

#line 799
            if(k_2 < (1U + _S199))
            {
            }
            else
            {

#line 799
                break;
            }

#line 799
            bool _S201;

#line 799
            int ny_4;

#line 799
            int nx_4;



            if(k_2 > 0U)
            {
                float _S202 = Rng_next_0(rng_3);

#line 805
                float _S203 = float(int(2) * _S200 + int(1));

#line 805
                int nx_5 = nx_3 + (int(_S202 * _S203) - _S200);
                float _S204 = Rng_next_0(rng_3);

#line 806
                int ny_5 = ny_3 + (int(_S204 * _S203) - _S200);
                if(nx_5 < int(0))
                {

#line 807
                    _S188 = true;

#line 807
                }
                else
                {

#line 807
                    _S188 = ny_5 < int(0);

#line 807
                }

#line 807
                if(_S188)
                {

#line 807
                    _S201 = true;

#line 807
                }
                else
                {

#line 807
                    _S201 = nx_5 >= int(w_6);

#line 807
                }

#line 807
                bool _S205;

#line 807
                if(_S201)
                {

#line 807
                    _S205 = true;

#line 807
                }
                else
                {

#line 807
                    _S205 = ny_5 >= int(kernelContext_38->params_0[int(1)]);

#line 807
                }

#line 807
                if(_S205)
                {

#line 808
                    k_2 = k_2 + 1U;

#line 799
                    continue;
                }

#line 799
                ny_4 = ny_5;

#line 799
                nx_4 = nx_5;



            }
            else
            {

#line 803
                ny_4 = ny_3;

#line 803
                nx_4 = nx_3;

#line 803
            }

#line 810
            uint ro_1 = restirBase_0(uint(ny_4) * w_6 + uint(nx_4), cur_0 ^ 1U);
            uint ei_0 = (as_type<uint>((*(kernelContext_38->restir_0+ro_1))));
            if((as_type<uint>((*(kernelContext_38->restir_0+(ro_1 + 14U))))) == 0U)
            {

#line 812
                _S188 = true;

#line 812
            }
            else
            {

#line 812
                _S188 = ei_0 == 0U;

#line 812
            }

#line 812
            if(_S188)
            {

#line 813
                k_2 = k_2 + 1U;

#line 799
                continue;
            }

#line 815
            float3 pp_0 = float3(*(kernelContext_38->restir_0+(ro_1 + 8U)), *(kernelContext_38->restir_0+(ro_1 + 9U)), *(kernelContext_38->restir_0+(ro_1 + 10U)));
            if((dot(float3(*(kernelContext_38->restir_0+(ro_1 + 11U)), *(kernelContext_38->restir_0+(ro_1 + 12U)), *(kernelContext_38->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
            {

#line 816
                _S201 = true;

#line 816
            }
            else
            {

#line 816
                _S201 = (length(pp_0 - p_7)) > (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 816
            }

#line 816
            if(_S201)
            {

#line 817
                k_2 = k_2 + 1U;

#line 799
                continue;
            }

#line 818
            float3 xc_0 = float3(*(kernelContext_38->restir_0+(ro_1 + 1U)), *(kernelContext_38->restir_0+(ro_1 + 2U)), *(kernelContext_38->restir_0+(ro_1 + 3U)));
            float _S206 = min(*(kernelContext_38->restir_0+(ro_1 + 5U)), _S190);
            thread float3 wi_4;

#line 820
            thread float3 g_2;
            thread float dist_2;

#line 821
            thread float cosi_3;

#line 821
            thread float plsa_3;

#line 821
            bool _S207 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_7, n_6, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_38);

            if(_S207)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 825
                float3 _S208 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_38);
                float _S209 = lum_0(_S208 * g_2);

#line 826
                float _S210 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 826
                q_3 = _S209 * _S210;

#line 823
            }
            else
            {

#line 823
                q_3 = 0.0f;

#line 823
            }

#line 828
            float wgt_2 = q_3 * *(kernelContext_38->restir_0+(ro_1 + 4U)) * _S206;
            float mTotal_4 = mTotal_2 + _S206;
            if(wgt_2 > 0.0f)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S211 = Rng_next_0(rng_3);

#line 833
                if((_S211 * wsum_4) < wgt_2)
                {

#line 833
                    selE_0 = ei_0;

#line 833
                    phat_1 = q_3;

#line 833
                    selX_0 = xc_0;

#line 833
                }
                else
                {

#line 833
                    selE_0 = selE_1;

#line 833
                    phat_1 = selPhat_1;

#line 833
                    selX_0 = selX_1;

#line 833
                }

#line 833
                selPhat_0 = wsum_4;

#line 830
            }
            else
            {

#line 830
                selE_0 = selE_1;

#line 830
                phat_1 = selPhat_1;

#line 830
                selX_0 = selX_1;

#line 830
                selPhat_0 = wsum_2;

#line 830
            }

#line 830
            selE_1 = selE_0;

#line 830
            selPhat_1 = phat_1;

#line 830
            selX_1 = selX_0;

#line 830
            mTotal_2 = mTotal_4;

#line 830
            wsum_2 = selPhat_0;

#line 799
            k_2 = k_2 + 1U;

#line 799
        }

#line 793
    }

#line 842
    thread RestirPick_0 r_4;
    if(selE_1 != 0U)
    {

#line 843
        _S188 = selPhat_1 > 0.0f;

#line 843
    }
    else
    {

#line 843
        _S188 = false;

#line 843
    }

#line 843
    (&r_4)->valid_0 = _S188;
    (&r_4)->e_1 = selE_1;
    (&r_4)->x_6 = selX_1;
    if(_S188)
    {

#line 846
        selPhat_1 = wsum_2 / (mTotal_2 * selPhat_1);

#line 846
    }
    else
    {

#line 846
        selPhat_1 = 0.0f;

#line 846
    }

#line 846
    (&r_4)->W_0 = selPhat_1;
    (&r_4)->occ_0 = false;
    if((&r_4)->valid_0)
    {
        thread float3 wi_5;

#line 850
        thread float3 g_3;
        thread float dist_3;

#line 851
        thread float cosi_4;

#line 851
        thread float plsa_4;

#line 851
        bool _S212 = restirLight_0(selE_1 - 1U, recv_1, selX_1, p_7, n_6, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_38);

#line 851
        bool _S213 = occluded_0(p_7, wi_5, dist_3 * 0.99900001287460327f, kernelContext_38);

        (&r_4)->occ_0 = _S213;

#line 848
    }

#line 855
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_38->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_38->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_38->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_38->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S214 = kernelContext_38->restir_0+(co_2 + 4U);

#line 860
    if((&r_4)->occ_0)
    {

#line 860
        selPhat_1 = 0.0f;

#line 860
    }
    else
    {

#line 860
        selPhat_1 = (&r_4)->W_0;

#line 860
    }

#line 860
    *_S214 = selPhat_1;
    *(kernelContext_38->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 312
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_39)
{
    uint w_7 = kernelContext_39->params_0[int(24)];
    uint h_5 = kernelContext_39->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_39->envMarginal_0, 0U, h_5, u1_0);
    uint i_7 = sampleAlias_0(kernelContext_39->envCond_0, j_4 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_7) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_0 = sin(theta_0);

#line 320
    float3 _S215 = envTexel_0(i_7, j_4, kernelContext_39);
    *le_0 = _S215;
    float _S216 = lum_0(_S215);

#line 322
    float _S217 = pf_0(26U, kernelContext_39);

#line 322
    *pdf_0 = _S216 * _S217;
    return float3(st_0 * sin(phi_0), cos(theta_0), - st_0 * cos(phi_0));
}


#line 107
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_40)
{

#line 107
    float _S218 = pf_0(45U, kernelContext_40);

#line 107
    float _S219 = pf_0(46U, kernelContext_40);

#line 107
    float _S220 = pf_0(47U, kernelContext_40);

#line 107
    float _S221 = pf_0(48U, kernelContext_40);

#line 107
    return float4(_S218, _S219, _S220, _S221);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_8, KernelContext_0 thread* kernelContext_41)
{

#line 53
    float4 _S222 = nrcBounds_0(kernelContext_41);

#line 53
    return saturate((p_8 - _S222.xyz) * float3(_S222.w) );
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
    uint _S223 = k_3 & 1U;

#line 47
    uint _S224 = (k_3 >> 1U) & 1U;

#line 47
    uint _S225 = (k_3 >> 2U) & 1U;
    uint3 c_10 = uint3(f_2) + uint3(_S223, _S224, _S225);

#line 48
    float _S226;
    if(_S223 != 0U)
    {

#line 49
        _S226 = t_2.x;

#line 49
    }
    else
    {

#line 49
        _S226 = 1.0f - t_2.x;

#line 49
    }

#line 49
    float _S227;

#line 49
    if(_S224 != 0U)
    {

#line 49
        _S227 = t_2.y;

#line 49
    }
    else
    {

#line 49
        _S227 = 1.0f - t_2.y;

#line 49
    }

#line 49
    float _S228 = _S226 * _S227;

#line 49
    if(_S225 != 0U)
    {

#line 49
        _S226 = t_2.z;

#line 49
    }
    else
    {

#line 49
        _S226 = 1.0f - t_2.z;

#line 49
    }

#line 49
    *w_8 = _S228 * _S226;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_10, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S229;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S229 = x_8;

#line 55
    }
    else
    {

#line 55
        _S229 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S229;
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
    float3 _S230 = nrcUnit_0(p_9, kernelContext_42);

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
            nrcCorner_0(_S230, l_2, k_4, &slot_2, &w_9);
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
        uint _S231 = 2U * l_2;

#line 72
        (&a_5)->x_9[_S231] = f0_1;
        (&a_5)->x_9[_S231 + 1U] = f1_0;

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
        float device* _S232 = kernelContext_42->restir_0+(524896U + j_5);

#line 79
        k_4 = 0U;

#line 79
        f0_1 = *_S232;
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
        float device* _S233 = kernelContext_42->restir_0+(525952U + j_5);

#line 86
        k_4 = 0U;

#line 86
        f0_1 = *_S233;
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
        float device* _S234 = kernelContext_42->restir_0+(526080U + o_6);

#line 93
        k_4 = 0U;

#line 93
        f0_1 = *_S234;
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
    NrcAct_0 _S235 = nrcForward_0(p_10, n_8, kernelContext_43);

#line 102
    return _S235.y_3;
}


#line 193 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_5, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_5 * wo_0.x, alpha_5 * wo_0.y, wo_0.z));
    float _S236 = vh_0.x;

#line 196
    float _S237 = vh_0.y;

#line 196
    float lensq_0 = _S236 * _S236 + _S237 * _S237;

#line 196
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 197
        t1_0 = float3(- _S237, _S236, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 197
    }
    else
    {

#line 197
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 197
    }

    float r_5 = sqrt(u1_1);
    float phi_1 = 6.2831854820251465f * u2_1;
    float a_6 = r_5 * cos(phi_1);

    float s_13 = 0.5f * (1.0f + vh_0.z);
    float _S238 = 1.0f - a_6 * a_6;

#line 204
    float b_2 = (1.0f - s_13) * sqrt(_S238) + s_13 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S238 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_5 * nh_0.x, alpha_5 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 145
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 624
struct Hit_0
{
    bool hit_0;
    uint inst_2;
    uint prim_1;
    float t_3;
};


#line 975
bool shadePath_0(PathState_0 thread* st_1, const Hit_0 thread* hq_0, uint depth_6, uint pixel_8, KernelContext_0 thread* kernelContext_44)
{

#line 975
    uint k_5;

#line 975
    int chan_1;

#line 975
    bool alive_0;

#line 975
    bool _S239;

#line 975
    float dist_4;

#line 975
    float vv_0;

#line 975
    float us_0;

#line 975
    float _S240;

#line 975
    float _S241;

#line 975
    float3 wi_6;

#line 975
    float3 li_0;

#line 975
    bool _S242;

#line 975
    bool _S243;

#line 975
    bool chooseEnv_0;

#line 975
    bool _S244;

#line 975
    bool track_0;

#line 975
    float _S245 = pf_0(20U, kernelContext_44);

#line 975
    float _S246 = pf_0(21U, kernelContext_44);

#line 975
    float _S247 = pf_0(22U, kernelContext_44);

    float3 _S248 = float3(_S245, _S246, _S247);
    bool _S249 = kernelContext_44->params_0[int(28)] != 0U;
    uint _S250 = kernelContext_44->params_0[int(5)];
    uint emitterCount_0 = kernelContext_44->params_0[int(23)];
    bool hasEnv_0 = kernelContext_44->params_0[int(24)] > 0U;

#line 981
    float _S251;

    if(hasEnv_0)
    {

#line 983
        if(emitterCount_0 > 0U)
        {

#line 983
            _S251 = 0.5f;

#line 983
        }
        else
        {

#line 983
            _S251 = 1.0f;

#line 983
        }

#line 983
    }
    else
    {

#line 983
        _S251 = 0.0f;

#line 983
    }
    thread Rng_0 rng_4;
    (&rng_4)->state_1 = st_1->rng_0;

#line 985
    uint cls_4 = st_1->cls_0;

#line 985
    float3 dir_1 = st_1->dir_0;

#line 985
    float3 org_1 = st_1->org_0;

#line 985
    int chan_2 = st_1->chan_0;

#line 985
    uint once_0 = 0U;

#line 985
    float3 thr_1 = st_1->thr_0;

#line 992
    for(;;)
    {

#line 992
        if(once_0 < 1U)
        {
        }
        else
        {

#line 992
            chan_1 = chan_2;

#line 992
            alive_0 = true;

#line 992
            break;
        }

#line 992
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 996
                alive_0 = depth_6 == 0U;

#line 996
            }
            else
            {

#line 996
                alive_0 = false;

#line 996
            }

#line 996
            if(alive_0)
            {

#line 996
                alive_0 = kernelContext_44->params_0[int(36)] != 0U;

#line 996
            }
            else
            {

#line 996
                alive_0 = false;

#line 996
            }

#line 996
            if(alive_0)
            {

#line 996
                restirClear_0(pixel_8, kernelContext_44);

#line 996
            }


            if(depth_6 == 0U)
            {

#line 999
                alive_0 = kernelContext_44->params_0[int(42)] != 0U;

#line 999
            }
            else
            {

#line 999
                alive_0 = false;

#line 999
            }

#line 999
            if(alive_0)
            {

#line 999
                chan_1 = chan_2;

#line 999
                alive_0 = false;


                break;
            }

#line 1002
            Parts_add_0(&st_1->parts_0, depth_6, cls_4, thr_1 * _S248, kernelContext_44);



            if(hasEnv_0)
            {

                if(st_1->misPrev_0)
                {
                    if(st_1->restir_1)
                    {

#line 1011
                        alive_0 = depth_6 == 1U;

#line 1011
                    }
                    else
                    {

#line 1011
                        alive_0 = false;

#line 1011
                    }

#line 1011
                    if(alive_0)
                    {

#line 1011
                        _S251 = 1.0f;

#line 1011
                    }

#line 1011
                    float _S252 = envPdf_0(dir_1, kernelContext_44);

#line 1011
                    float pl_0 = _S251 * _S252;
                    float den_0 = st_1->qPrev_0 * st_1->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1013
                        _S251 = st_1->qPrev_0 * st_1->qPrev_0 / den_0;

#line 1013
                    }
                    else
                    {

#line 1013
                        _S251 = 1.0f;

#line 1013
                    }

#line 1013
                    wB_0 = _S251;

#line 1009
                }
                else
                {

#line 1009
                    wB_0 = 1.0f;

#line 1009
                }

#line 1009
                float3 _S253 = envRadiance_0(dir_1, kernelContext_44);

#line 1009
                Parts_add_0(&st_1->parts_0, depth_6, cls_4, thr_1 * _S253 * float3(wB_0) , kernelContext_44);

#line 1006
            }

#line 1006
            chan_1 = chan_2;

#line 1006
            alive_0 = false;

#line 1017
            break;
        }

#line 1017
        uint _S254 = hq_0->inst_2;


        uint inst_3 = hq_0->inst_2 * 16U;

#line 1020
        uint _S255 = hq_0->prim_1;
        uint tri_1 = kernelContext_44->instances_0[inst_3 + 1U] + 3U * hq_0->prim_1;
        uint vo_1 = kernelContext_44->instances_0[inst_3];
        uint _S256 = inst_3 + 4U;

#line 1023
        float3 _S257 = vertexPos_0(kernelContext_44->indices_0[tri_1] + vo_1, kernelContext_44);

#line 1023
        float3 _S258 = transformPoint_0(_S256, _S257, kernelContext_44);
        uint _S259 = tri_1 + 1U;

#line 1024
        float3 _S260 = vertexPos_0(kernelContext_44->indices_0[_S259] + vo_1, kernelContext_44);

#line 1024
        float3 _S261 = transformPoint_0(_S256, _S260, kernelContext_44);
        uint _S262 = tri_1 + 2U;

#line 1025
        float3 _S263 = vertexPos_0(kernelContext_44->indices_0[_S262] + vo_1, kernelContext_44);

#line 1025
        float3 _S264 = transformPoint_0(_S256, _S263, kernelContext_44);

        float3 _S265 = _S261 - _S258;

#line 1027
        float3 _S266 = _S264 - _S258;

#line 1027
        float3 _S267 = cross(_S265, _S266);

#line 1027
        float3 nOut_0 = normalize(_S267);
        float3 wo_1 = - dir_1;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1029
        float3 ng_0;
        if(outside_1)
        {

#line 1030
            ng_0 = nOut_0;

#line 1030
        }
        else
        {

#line 1030
            ng_0 = - nOut_0;

#line 1030
        }

#line 1030
        float _S268 = hq_0->t_3;

        st_1->pathLen_0 = st_1->pathLen_0 + hq_0->t_3;
        float3 hit_1 = org_1 + dir_1 * float3(_S268) ;

#line 1039
        float3 e3_0 = hit_1 - _S258;
        float d11_0 = dot(_S265, _S265);
        float d12_0 = dot(_S265, _S266);
        float d22_0 = dot(_S266, _S266);
        float _S269 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S270 = dot(e3_0, _S265);

#line 1044
        float _S271 = dot(e3_0, _S266);

#line 1044
        float b1_0 = (d22_0 * _S270 - d12_0 * _S271) / _S269;
        float b2_0 = (d11_0 * _S271 - d12_0 * _S270) / _S269;

        if(kernelContext_44->params_0[int(81)] != 0U)
        {

#line 1047
            float _S272 = opacityAt_0(_S254, _S255, float2(b1_0, b2_0), kernelContext_44);


            if(_S272 < 1.0f)
            {

#line 1050
                float _S273 = Rng_next_0(&rng_4);

#line 1050
                alive_0 = _S273 >= _S272;

#line 1050
            }
            else
            {

#line 1050
                alive_0 = false;

#line 1050
            }

#line 1050
            if(alive_0)
            {

#line 1050
                org_1 = hit_1 + dir_1 * float3(9.9999997473787516e-05f) ;

#line 1050
                chan_1 = chan_2;

#line 1050
                alive_0 = true;


                break;
            }

#line 1047
        }

#line 1057
        float3 p_11 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S274 = depth_6 == 1U;

#line 1058
        if(_S274)
        {

#line 1058
            alive_0 = st_1->gi_0;

#line 1058
        }
        else
        {

#line 1058
            alive_0 = false;

#line 1058
        }

#line 1058
        if(alive_0)
        {

            uint _S275 = restirBase_0(pixel_8, kernelContext_44->params_0[int(6)] & 1U);

#line 1061
            k_5 = 0U;
            for(;;)
            {

#line 1062
                if(k_5 < 3U)
                {
                }
                else
                {

#line 1062
                    break;
                }
                *(kernelContext_44->restir_0+(_S275 + 16U + k_5)) = hit_1[k_5];
                *(kernelContext_44->restir_0+(_S275 + 19U + k_5)) = ng_0[k_5];

#line 1062
                k_5 = k_5 + 1U;

#line 1062
            }

#line 1067
            *(kernelContext_44->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1058
        }

#line 1072
        float _S276 = 1.0f - b1_0 - b2_0;

#line 1072
        float3 _S277 = vertexNormal_0(kernelContext_44->indices_0[tri_1] + vo_1, kernelContext_44);

#line 1072
        float3 _S278 = float3(_S276)  * _S277;

#line 1072
        float3 _S279 = vertexNormal_0(kernelContext_44->indices_0[_S259] + vo_1, kernelContext_44);

#line 1072
        float3 _S280 = _S278 + float3(b1_0)  * _S279;

#line 1072
        float3 _S281 = vertexNormal_0(kernelContext_44->indices_0[_S262] + vo_1, kernelContext_44);

#line 1072
        float3 nsObj_0 = _S280 + float3(b2_0)  * _S281;

#line 1072
        float3 ns_0;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1074
            float3 _S282 = transformNormal_0(_S256, nsObj_0, kernelContext_44);

            float3 ns_1 = normalize(_S282);
            if((dot(ns_1, nOut_0)) < 0.0f)
            {

#line 1077
                ns_0 = - ns_1;

#line 1077
            }
            else
            {

#line 1077
                ns_0 = ns_1;

#line 1077
            }

#line 1074
        }
        else
        {

#line 1074
            ns_0 = nOut_0;

#line 1074
        }

#line 1074
        float3 _S283;

#line 1080
        if(outside_1)
        {

#line 1080
            _S283 = ns_0;

#line 1080
        }
        else
        {

#line 1080
            _S283 = - ns_0;

#line 1080
        }

        uint mi_1 = kernelContext_44->instances_0[inst_3 + 2U] * 24U;
        float3 albedo_1 = float3(kernelContext_44->materials_0[mi_1], kernelContext_44->materials_0[mi_1 + 1U], kernelContext_44->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_44->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_44->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_44->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_44->materials_0[mi_1 + 13U]);
        float2 _S284 = float2(1.0f) ;
        float3 _S285 = float3(1.0f) ;

#line 1090
        float3 albedo_2;

#line 1090
        float3 texEmission_0;

#line 1090
        float3 n_9;

#line 1090
        float3 n_10;

#line 1090
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[tri_1] + vo_1)], kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S286 = float2(kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S259] + vo_1)], kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S259] + vo_1) + 1U]) - uv0_1;

#line 1096
            float2 _S287 = float2(kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S262] + vo_1)], kernelContext_44->uvs_0[2U * (kernelContext_44->indices_0[_S262] + vo_1) + 1U]) - uv0_1;

#line 1096
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S286 + float2(b2_0)  * _S287;


            float _S288 = _S286.x;

#line 1099
            float _S289 = _S287.y;

#line 1099
            float _S290 = _S288 * _S289;

#line 1099
            float _S291 = _S286.y;

#line 1099
            float _S292 = _S287.x;

#line 1099
            float uvPerWorld_0 = sqrt(abs(_S290 - _S291 * _S292) / max(length(_S267), 9.99999968265522539e-21f));
            float _S293 = st_1->pathLen_0;

#line 1100
            float _S294 = pf_0(27U, kernelContext_44);

#line 1100
            float footprint_1 = _S293 * _S294 / max(abs(dot(nOut_0, dir_1)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1101
                float3 _S295 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_44);

#line 1101
                albedo_2 = albedo_1 * _S295;

#line 1101
            }
            else
            {

#line 1101
                albedo_2 = albedo_1;

#line 1101
            }

            if(texMR_0 > 0U)
            {

#line 1103
                float3 _S296 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_44);

#line 1103
                texRM_0 = _S296.yz;

#line 1103
            }
            else
            {

#line 1103
                texRM_0 = _S284;

#line 1103
            }

            if(texEm_0 > 0U)
            {

#line 1105
                float3 _S297 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_44);

#line 1105
                texEmission_0 = _S297;

#line 1105
            }
            else
            {

#line 1105
                texEmission_0 = _S285;

#line 1105
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S290 - _S292 * _S291;

#line 1110
                float3 _S298 = float3(det_0) ;
                float3 dPdu_0 = (_S265 * float3(_S289)  - _S266 * float3(_S291) ) / _S298;
                float3 dPdv_0 = (_S266 * float3(_S288)  - _S265 * float3(_S292) ) / _S298;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1114
                    _S239 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1114
                }
                else
                {

#line 1114
                    _S239 = false;

#line 1114
                }

#line 1114
                if(_S239)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1118
                        n_9 = - bt_0;

#line 1118
                    }
                    else
                    {

#line 1118
                        n_9 = bt_0;

#line 1118
                    }

#line 1118
                    float3 _S299 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_44);

                    float3 nt_0 = _S299 * float3(2.0f)  - float3(1.0f) ;
                    uint _S300 = mi_1 + 14U;

#line 1121
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_44->materials_0[_S300]))  * tg_1 + float3((nt_0.y * kernelContext_44->materials_0[_S300]))  * n_9 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1122
                        n_10 = ns_2;

#line 1122
                    }
                    else
                    {

#line 1122
                        n_10 = - ns_2;

#line 1122
                    }

#line 1122
                    n_9 = n_10;

#line 1114
                }
                else
                {

#line 1114
                    n_9 = _S283;

#line 1114
                }

#line 1107
            }
            else
            {

#line 1107
                n_9 = _S283;

#line 1107
            }

#line 1091
        }
        else
        {

#line 1091
            n_9 = _S283;

#line 1091
            texEmission_0 = _S285;

#line 1091
            texRM_0 = _S284;

#line 1091
            albedo_2 = albedo_1;

#line 1091
        }

#line 1128
        float woN_0 = dot(n_9, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1129
            n_10 = normalize(n_9 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1129
        }
        else
        {

#line 1129
            n_10 = n_9;

#line 1129
        }


        float3 _S301 = float3(kernelContext_44->materials_0[mi_1 + 3U], kernelContext_44->materials_0[mi_1 + 4U], kernelContext_44->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_1->prevInst_0) != 0U)
        {

#line 1134
            uint _S302 = emitMask_0(_S254, kernelContext_44);

#line 1134
            uint _S303 = recvMask_0(st_1->prevInst_0 - 1U, kernelContext_44);

#line 1134
            _S239 = (_S302 & _S303) == 0U;

#line 1134
        }
        else
        {

#line 1134
            _S239 = false;

#line 1134
        }

#line 1134
        float3 le_1;

#line 1134
        if(_S239)
        {

#line 1134
            le_1 = float3(0.0f) ;

#line 1134
        }
        else
        {

#line 1134
            le_1 = _S301;

#line 1134
        }

#line 1134
        bool _S304;

#line 1134
        bool _S305;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_44->instances_0[inst_3 + 3U];
            if(st_1->misPrev_0)
            {

#line 1140
                _S304 = eb_0 != 0U;

#line 1140
            }
            else
            {

#line 1140
                _S304 = false;

#line 1140
            }

#line 1140
            if(_S304)
            {
                uint e_2 = (eb_0 - 1U + _S255) * 16U;
                float _S306 = max(abs(dot(nOut_0, dir_1)), 9.9999997473787516e-05f);
                if(st_1->restir_1)
                {

#line 1144
                    _S305 = _S274;

#line 1144
                }
                else
                {

#line 1144
                    _S305 = false;

#line 1144
                }

#line 1144
                if(_S305)
                {

#line 1144
                    wB_0 = 1.0f;

#line 1144
                }
                else
                {

#line 1144
                    wB_0 = 1.0f - _S251;

#line 1144
                }

#line 1144
                float pl_1 = wB_0 * kernelContext_44->emitters_0[e_2 + 13U] * _S268 * _S268 / (kernelContext_44->emitters_0[e_2 + 12U] * _S306);

#line 1144
                wB_0 = st_1->qPrev_0 * st_1->qPrev_0 / (st_1->qPrev_0 * st_1->qPrev_0 + pl_1 * pl_1);

#line 1140
            }
            else
            {

#line 1140
                wB_0 = 1.0f;

#line 1140
            }

#line 1147
            float3 _S307 = thr_1 * le_1 * float3(wB_0) ;

#line 1147
            Parts_add_0(&st_1->parts_0, depth_6, cls_4, _S307, kernelContext_44);
            if(_S274)
            {

#line 1148
                _S305 = st_1->gi_0;

#line 1148
            }
            else
            {

#line 1148
                _S305 = false;

#line 1148
            }

#line 1148
            if(_S305)
            {


                uint _S308 = restirScratch_0(pixel_8) + 18U;

#line 1152
                k_5 = 0U;
                for(;;)
                {

#line 1153
                    if(k_5 < 3U)
                    {
                    }
                    else
                    {

#line 1153
                        break;
                    }

#line 1154
                    float device* _S309 = kernelContext_44->restir_0+(_S308 + k_5);

#line 1154
                    *_S309 = *_S309 + _S307[k_5];

#line 1153
                    k_5 = k_5 + 1U;

#line 1153
                }

#line 1148
            }

#line 1136
        }

#line 1157
        float metallic_1 = kernelContext_44->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_44->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_44->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_44->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_44->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1162
            _S304 = transmission_2 > 0.0f;

#line 1162
        }
        else
        {

#line 1162
            _S304 = false;

#line 1162
        }

#line 1162
        float eta_2;

#line 1162
        float _S310;

#line 1162
        float3 thr_2;

#line 1162
        if(_S304)
        {


            if(chan_2 < int(0))
            {
                float _S311 = Rng_next_0(&rng_4);

#line 1168
                int _S312 = min(int(_S311 * 3.0f), int(2));
                if(_S312 == int(0))
                {

#line 1169
                    wB_0 = 1.0f;

#line 1169
                }
                else
                {

#line 1169
                    wB_0 = 0.0f;

#line 1169
                }

#line 1169
                if(_S312 == int(1))
                {

#line 1169
                    eta_2 = 1.0f;

#line 1169
                }
                else
                {

#line 1169
                    eta_2 = 0.0f;

#line 1169
                }

#line 1169
                if(_S312 == int(2))
                {

#line 1169
                    _S310 = 1.0f;

#line 1169
                }
                else
                {

#line 1169
                    _S310 = 0.0f;

#line 1169
                }

#line 1169
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S310));

#line 1169
                chan_1 = _S312;

#line 1169
                thr_2 = thr_3;

#line 1166
            }
            else
            {

#line 1166
                chan_1 = chan_2;

#line 1166
                thr_2 = thr_1;

#line 1166
            }

#line 1166
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1162
        }
        else
        {

#line 1162
            wB_0 = ior_2;

#line 1162
            chan_1 = chan_2;

#line 1162
            thr_2 = thr_1;

#line 1162
        }

#line 1175
        if(_S274)
        {

#line 1175
            _S305 = st_1->gi_0;

#line 1175
        }
        else
        {

#line 1175
            _S305 = false;

#line 1175
        }

#line 1175
        bool _S313;

#line 1175
        if(_S305)
        {

#line 1175
            _S313 = transmission_2 > 0.0f;

#line 1175
        }
        else
        {

#line 1175
            _S313 = false;

#line 1175
        }

#line 1175
        if(_S313)
        {

#line 1176
            *(kernelContext_44->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1175
        }

        float _S314 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1178
            eta_2 = wB_0;

#line 1178
        }
        else
        {

#line 1178
            eta_2 = 1.0f / wB_0;

#line 1178
        }

        thread float3 T_2;

#line 1180
        thread float3 B_2;
        basis_0(n_10, &T_2, &B_2);
        float _S315 = max(dot(wo_1, n_10), 9.9999997473787516e-05f);

#line 1182
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S315);
        float fSel_1 = fresnelDielectric_0(_S315, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S314;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1194
        bool _S316;
        if(kernelContext_44->params_0[int(29)] != 0U)
        {

#line 1195
            _S316 = transmission_2 > 0.0f;

#line 1195
        }
        else
        {

#line 1195
            _S316 = false;

#line 1195
        }

#line 1195
        bool _S317;

#line 1195
        if(_S316)
        {

#line 1195
            _S317 = rough_1 > 0.0f;

#line 1195
        }
        else
        {

#line 1195
            _S317 = false;

#line 1195
        }

#line 1195
        if(_S317)
        {

#line 1195
            float _S318 = dielectricAlbedo_0(_S315, rough_1, wB_0, outside_1, kernelContext_44);
            (&surf_3)->tComp_0 = 1.0f / max(_S318, 0.10000000149011612f);

#line 1195
        }


        if(outside_1)
        {

#line 1198
            _S310 = kernelContext_44->materials_0[mi_1 + 15U];

#line 1198
        }
        else
        {

#line 1198
            _S310 = 0.0f;

#line 1198
        }

#line 1198
        (&surf_3)->coat_0 = _S310;
        uint _S319 = mi_1 + 16U;

#line 1199
        (&surf_3)->coatAlpha_0 = max(kernelContext_44->materials_0[_S319] * kernelContext_44->materials_0[_S319], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S315, 1.5f);
        (&surf_3)->coatP_0 = _S310 * coatF_0;

#line 1201
        float3 _S320;
        if(outside_1)
        {

#line 1202
            _S320 = float3(kernelContext_44->materials_0[mi_1 + 18U], kernelContext_44->materials_0[mi_1 + 19U], kernelContext_44->materials_0[mi_1 + 20U]);

#line 1202
        }
        else
        {

#line 1202
            _S320 = float3(0.0f) ;

#line 1202
        }

#line 1202
        (&surf_3)->sheenColor_0 = _S320;
        float _S321 = max(_S320.x, max(_S320.y, _S320.z));
        float _S322 = max(kernelContext_44->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S322 * _S322;

#line 1205
        float _S323;
        if(_S321 > 0.0f)
        {

#line 1206
            float _S324 = sheenAlbedo_0(_S315, _S322, kernelContext_44);

#line 1206
            _S323 = _S321 * _S324;

#line 1206
        }
        else
        {

#line 1206
            _S323 = 0.0f;

#line 1206
        }

#line 1206
        (&surf_3)->sheenP_0 = _S323;

#line 1206
        bool _S325;



        if(nrcCompiled_0)
        {

#line 1210
            _S325 = kernelContext_44->params_0[int(44)] != 0U;

#line 1210
        }
        else
        {

#line 1210
            _S325 = false;

#line 1210
        }

#line 1210
        bool _S326;

#line 1210
        if(_S325)
        {

#line 1210
            _S326 = _S274;

#line 1210
        }
        else
        {

#line 1210
            _S326 = false;

#line 1210
        }

#line 1210
        bool _S327;

#line 1210
        if(_S326)
        {

#line 1210
            _S327 = cls_4 == 0U;

#line 1210
        }
        else
        {

#line 1210
            _S327 = false;

#line 1210
        }

#line 1210
        bool _S328;

#line 1210
        if(_S327)
        {

#line 1210
            _S328 = !st_1->gi_0;

#line 1210
        }
        else
        {

#line 1210
            _S328 = false;

#line 1210
        }

#line 1210
        bool _S329;

#line 1210
        if(_S328)
        {

#line 1210
            bool _S330 = nrcFallback_0(pixel_8, kernelContext_44);

#line 1210
            _S329 = !_S330;

#line 1210
        }
        else
        {

#line 1210
            _S329 = false;

#line 1210
        }

#line 1210
        bool _S331;
        if(_S329)
        {

#line 1211
            _S331 = metallic_1 == 0.0f;

#line 1211
        }
        else
        {

#line 1211
            _S331 = false;

#line 1211
        }

#line 1211
        bool _S332;

#line 1211
        if(_S331)
        {

#line 1211
            _S332 = transmission_2 == 0.0f;

#line 1211
        }
        else
        {

#line 1211
            _S332 = false;

#line 1211
        }

#line 1211
        bool _S333;

#line 1211
        if(_S332)
        {

#line 1211
            _S333 = ((&surf_3)->coat_0) == 0.0f;

#line 1211
        }
        else
        {

#line 1211
            _S333 = false;

#line 1211
        }

#line 1211
        bool nrcCut_0;

#line 1211
        if(_S333)
        {

#line 1211
            nrcCut_0 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1211
        }
        else
        {

#line 1211
            nrcCut_0 = false;

#line 1211
        }

#line 1211
        k_5 = 0U;



        for(;;)
        {

#line 1215
            if(k_5 < _S250)
            {
            }
            else
            {

#line 1215
                break;
            }
            uint o_7 = k_5 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_44->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_44->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_44->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_44->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1222
                if(_S249)
                {

#line 1222
                    _S242 = depth_6 == 0U;

#line 1222
                }
                else
                {

#line 1222
                    _S242 = false;

#line 1222
                }

#line 1222
                _S242 = !_S242;

#line 1222
            }
            else
            {

#line 1222
                _S242 = false;

#line 1222
            }

#line 1222
            if(_S242)
            {

#line 1223
                k_5 = k_5 + 1U;

#line 1215
                continue;
            }

#line 1225
            uint _S334 = kernelContext_44->lights_0[o_7 + 14U];

#line 1225
            uint _S335 = recvMask_0(_S254, kernelContext_44);

#line 1225
            if((_S334 & _S335) == 0U)
            {

#line 1226
                k_5 = k_5 + 1U;

#line 1215
                continue;
            }

#line 1230
            if(kernelContext_44->lights_0[o_7] == 1U)
            {

#line 1230
                _S243 = true;

#line 1230
            }
            else
            {

#line 1230
                _S243 = virt_0;

#line 1230
            }

#line 1230
            if(_S243)
            {

#line 1230
                wi_6 = - normalize(vec_0);

#line 1230
                dist_4 = 1.00000001504746622e+30f;

#line 1230
                li_0 = col_0;

#line 1230
            }
            else
            {

#line 1238
                float3 toL_1 = vec_0 - p_11;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S336 = o_7 + 15U;

#line 1243
                if(kernelContext_44->lights_0[_S336] != 0U)
                {

#line 1243
                    float _S337 = iesFactor_0(kernelContext_44->lights_0[_S336] - 1U, - wi_7, kernelContext_44);

#line 1243
                    wi_6 = li_1 * float3(_S337) ;

#line 1243
                }
                else
                {

#line 1243
                    wi_6 = li_1;

#line 1243
                }

                if(kernelContext_44->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_44->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_44->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_44->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_44->lights_0[o_7 + 12U]))));

#line 1248
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1245
                }
                else
                {

#line 1245
                    li_0 = wi_6;

#line 1245
                }

#line 1245
                wi_6 = wi_7;

#line 1245
                dist_4 = dist_5;

#line 1230
            }

#line 1252
            float c_11 = dot(n_10, wi_6);
            if(c_11 > 0.0f)
            {

#line 1253
                bool _S338 = occluded_0(p_11, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_44);


                if(_S249)
                {

#line 1256
                    track_0 = depth_6 == 0U;

#line 1256
                }
                else
                {

#line 1256
                    track_0 = false;

#line 1256
                }
                bool _S339 = !_S338;

#line 1257
                if(_S339)
                {

#line 1257
                    chooseEnv_0 = true;

#line 1257
                }
                else
                {

#line 1257
                    chooseEnv_0 = track_0;

#line 1257
                }

#line 1257
                if(chooseEnv_0)
                {
                    float3 _S340 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_11);

#line 1259
                    thread Surface_0 _S341 = surf_3;

#line 1259
                    Lobes_0 _S342 = evalLobes_0(&_S341, woL_6, _S340, kernelContext_44);
                    float3 cd_1 = thr_2 * _S342.diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * _S342.specular_1 * li_0;
                    if(_S339)
                    {

#line 1262
                        _S244 = !virt_0;

#line 1262
                    }
                    else
                    {

#line 1262
                        _S244 = false;

#line 1262
                    }

#line 1262
                    if(_S244)
                    {

#line 1262
                        Parts_addLight_0(&st_1->parts_0, depth_6, cls_4, thr_2 * (_S342.diffuse_0 + _S342.specular_1) * li_0, cd_1, cs_1, kernelContext_44);

#line 1262
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1266
                            vv_0 = 0.0f;

#line 1266
                        }
                        else
                        {

#line 1266
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1266
                        }
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_0;
                        if(_S338)
                        {

#line 1268
                            us_0 = 0.0f;

#line 1268
                        }
                        else
                        {

#line 1268
                            us_0 = vv_0;

#line 1268
                        }

#line 1268
                        st_1->visLit_0 = st_1->visLit_0 + us_0;
                        uint _S343 = kernelContext_44->lights_0[o_7 + 13U];

#line 1269
                        float3 _S344 = float3(c_11) ;

#line 1269
                        float3 _S345 = cd_1 / _S344;

#line 1269
                        float3 _S346 = cs_1 / _S344;

#line 1269
                        if(_S338)
                        {

#line 1269
                            _S240 = 0.0f;

#line 1269
                        }
                        else
                        {

#line 1269
                            _S240 = 1.0f;

#line 1269
                        }

#line 1269
                        if(_S338)
                        {

#line 1269
                            _S241 = 0.0f;

#line 1269
                        }
                        else
                        {

#line 1269
                            _S241 = c_11;

#line 1269
                        }

#line 1269
                        addSlot_0(pixel_8, _S343, _S345, _S346, wi_6, _S240, _S241, kernelContext_44);

#line 1264
                    }

#line 1257
                }

#line 1253
            }

#line 1215
            k_5 = k_5 + 1U;

#line 1215
        }

#line 1278
        if(restirCompiled_0)
        {

#line 1278
            _S242 = depth_6 == 0U;

#line 1278
        }
        else
        {

#line 1278
            _S242 = false;

#line 1278
        }

#line 1278
        if(_S242)
        {

#line 1278
            _S243 = kernelContext_44->params_0[int(36)] != 0U;

#line 1278
        }
        else
        {

#line 1278
            _S243 = false;

#line 1278
        }

#line 1278
        bool suits_0;

#line 1278
        bool ok_0;

#line 1278
        bool reDI_0;

#line 1278
        bool refracted_0;

#line 1278
        if(_S243)
        {

#line 1278
            float _S347 = pf_0(3U, kernelContext_44);

            if(_S347 == 0.0f)
            {

#line 1280
                chooseEnv_0 = transmission_2 == 0.0f;

#line 1280
            }
            else
            {

#line 1280
                chooseEnv_0 = false;

#line 1280
            }

#line 1280
            if(chooseEnv_0)
            {

#line 1280
                _S244 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1280
            }
            else
            {

#line 1280
                _S244 = false;

#line 1280
            }
            if(_S244)
            {

#line 1281
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1281
                    suits_0 = true;

#line 1281
                }
                else
                {

#line 1281
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1281
                }

#line 1281
            }
            else
            {

#line 1281
                suits_0 = false;

#line 1281
            }
            if(suits_0)
            {

#line 1282
                ok_0 = (kernelContext_44->params_0[int(36)] & 1U) != 0U;

#line 1282
            }
            else
            {

#line 1282
                ok_0 = false;

#line 1282
            }

#line 1282
            if(ok_0)
            {

#line 1282
                reDI_0 = emitterCount_0 > 0U;

#line 1282
            }
            else
            {

#line 1282
                reDI_0 = false;

#line 1282
            }

            if(suits_0)
            {

#line 1284
                refracted_0 = (kernelContext_44->params_0[int(36)] & 2U) != 0U;

#line 1284
            }
            else
            {

#line 1284
                refracted_0 = false;

#line 1284
            }

#line 1284
            if(refracted_0)
            {

#line 1284
                track_0 = !_S249;

#line 1284
            }
            else
            {

#line 1284
                track_0 = false;

#line 1284
            }
            st_1->restir_1 = reDI_0;
            st_1->gi_0 = track_0;
            if(suits_0)
            {

#line 1287
                restirGbuffer_0(pixel_8, p_11, n_10, kernelContext_44);


                if(track_0)
                {

#line 1290
                    thread Surface_0 _S348 = surf_3;

#line 1290
                    restirGIPrepare_0(pixel_8, p_11, n_10, _S268, &_S348, T_2, B_2, woL_6, &rng_4, kernelContext_44);

#line 1290
                }

#line 1287
            }
            else
            {

#line 1287
                restirClear_0(pixel_8, kernelContext_44);

#line 1287
            }

#line 1278
        }
        else
        {

#line 1278
            reDI_0 = false;

#line 1278
        }

#line 1296
        if(reDI_0)
        {

#line 1296
            uint _S349 = recvMask_0(_S254, kernelContext_44);

#line 1296
            thread Surface_0 _S350 = surf_3;

#line 1296
            RestirPick_0 _S351 = restirDI_0(pixel_8, _S349, p_11, n_10, _S268, &_S350, T_2, B_2, woL_6, &rng_4, kernelContext_44);


            if(_S351.valid_0)
            {


                uint _S352 = _S351.e_1 - 1U;

#line 1303
                uint _S353 = recvMask_0(_S254, kernelContext_44);

#line 1301
                thread float3 wi_8;

#line 1301
                thread float3 g_4;
                thread float dist_6;

#line 1302
                thread float cosi_5;

#line 1302
                thread float plsa_5;

#line 1302
                bool _S354 = restirLight_0(_S352, _S353, _S351.x_6, p_11, n_10, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_44);


                bool _S355 = !_S351.occ_0;

#line 1305
                if(_S355)
                {

#line 1305
                    chooseEnv_0 = true;

#line 1305
                }
                else
                {

#line 1305
                    chooseEnv_0 = _S249;

#line 1305
                }

#line 1305
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1307
                    thread Surface_0 _S356 = surf_3;

#line 1307
                    float _S357 = restirMis_0(&_S356, woL_6, wiL_6, plsa_5);

#line 1307
                    thread Surface_0 _S358 = surf_3;

#line 1307
                    Lobes_0 _S359 = evalLobes_0(&_S358, woL_6, wiL_6, kernelContext_44);

#line 1307
                    float3 _S360 = float3((_S357 * _S351.W_0)) ;


                    float3 cd_2 = thr_2 * _S359.diffuse_0 * g_4 * _S360;
                    float3 cs_2 = thr_2 * _S359.specular_1 * g_4 * _S360;
                    if(_S355)
                    {

#line 1312
                        Parts_addLight_0(&st_1->parts_0, depth_6, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_44);

#line 1312
                    }

                    if(_S249)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_1;
                        if(_S351.occ_0)
                        {

#line 1318
                            dist_4 = 0.0f;

#line 1318
                        }
                        else
                        {

#line 1318
                            dist_4 = vv_1;

#line 1318
                        }

#line 1318
                        st_1->visLit_0 = st_1->visLit_0 + dist_4;
                        float3 _S361 = cd_2 / float3(cosi_5) ;

#line 1319
                        float3 _S362 = cs_2 / float3(cosi_5) ;

#line 1319
                        float3 _S363 = wi_8;

#line 1319
                        if(_S351.occ_0)
                        {

#line 1319
                            vv_0 = 0.0f;

#line 1319
                        }
                        else
                        {

#line 1319
                            vv_0 = 1.0f;

#line 1319
                        }

#line 1319
                        if(_S351.occ_0)
                        {

#line 1319
                            us_0 = 0.0f;

#line 1319
                        }
                        else
                        {

#line 1319
                            us_0 = cosi_5;

#line 1319
                        }

#line 1319
                        addSlot_0(pixel_8, 3U, _S361, _S362, _S363, vv_0, us_0, kernelContext_44);

#line 1314
                    }

#line 1305
                }

#line 1299
            }

#line 1296
        }

#line 1326
        float chooseLight_0 = Rng_next_0(&rng_4);
        if(reDI_0)
        {

#line 1327
            if(hasEnv_0)
            {

#line 1327
                dist_4 = 1.0f;

#line 1327
            }
            else
            {

#line 1327
                dist_4 = 0.0f;

#line 1327
            }

#line 1327
        }
        else
        {

#line 1327
            dist_4 = _S251;

#line 1327
        }
        if(hasEnv_0)
        {

#line 1328
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1328
        }
        else
        {

#line 1328
            chooseEnv_0 = false;

#line 1328
        }
        if(emitterCount_0 > 0U)
        {

#line 1329
            _S244 = !chooseEnv_0;

#line 1329
        }
        else
        {

#line 1329
            _S244 = false;

#line 1329
        }

#line 1329
        if(_S244)
        {

#line 1329
            suits_0 = !reDI_0;

#line 1329
        }
        else
        {

#line 1329
            suits_0 = false;

#line 1329
        }

#line 1329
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

#line 1347
                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1347
            }
            else
            {

#line 1347
                ok_0 = false;

#line 1347
            }

#line 1347
            if(ok_0)
            {

#line 1347
                uint _S364 = (as_type<uint>((kernelContext_44->emitters_0[e_3 + 14U])));

#line 1347
                uint _S365 = recvMask_0(_S254, kernelContext_44);

#line 1347
                refracted_0 = (_S364 & _S365) != 0U;

#line 1347
            }
            else
            {

#line 1347
                refracted_0 = false;

#line 1347
            }

#line 1347
            if(refracted_0)
            {

#line 1347
                bool _S366 = occluded_0(p_11, wi_9, dist_7 * 0.99900001287460327f, kernelContext_44);


                if(_S249)
                {

#line 1350
                    track_0 = depth_6 == 0U;

#line 1350
                }
                else
                {

#line 1350
                    track_0 = false;

#line 1350
                }
                bool _S367 = !_S366;

#line 1351
                bool _S368;

#line 1351
                if(_S367)
                {

#line 1351
                    _S368 = true;

#line 1351
                }
                else
                {

#line 1351
                    _S368 = track_0;

#line 1351
                }

#line 1351
                if(_S368)
                {
                    float pl_2 = (1.0f - _S251) * kernelContext_44->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_44->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1354
                    thread Surface_0 _S369 = surf_3;

#line 1354
                    float _S370 = reflectivePdf_0(&_S369, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1356
                        vv_0 = 1.0f;

#line 1356
                    }
                    else
                    {

#line 1356
                        float _S371 = pl_2 * pl_2;

#line 1356
                        vv_0 = _S371 / (_S371 + _S370 * _S370);

#line 1356
                    }
                    float3 le_2 = float3(kernelContext_44->emitters_0[e_3 + 9U], kernelContext_44->emitters_0[e_3 + 10U], kernelContext_44->emitters_0[e_3 + 11U]);

#line 1357
                    thread Surface_0 _S372 = surf_3;

#line 1357
                    Lobes_0 _S373 = evalLobes_0(&_S372, woL_6, wiL_7, kernelContext_44);

#line 1357
                    float3 _S374 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S373.diffuse_0 * le_2 / _S374 * float3(vv_0) ;
                    float3 cs_3 = thr_2 * _S373.specular_1 * le_2 / _S374 * float3(vv_0) ;
                    if(_S367)
                    {

#line 1361
                        thread Surface_0 _S375 = surf_3;

#line 1361
                        float3 _S376 = evalReflective_0(&_S375, woL_6, wiL_7, kernelContext_44);

#line 1361
                        Parts_addLight_0(&st_1->parts_0, depth_6, cls_4, thr_2 * _S376 * le_2 / _S374 * float3(vv_0) , cd_3, cs_3, kernelContext_44);

#line 1361
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_2;
                        if(_S366)
                        {

#line 1367
                            us_0 = 0.0f;

#line 1367
                        }
                        else
                        {

#line 1367
                            us_0 = vv_2;

#line 1367
                        }

#line 1367
                        st_1->visLit_0 = st_1->visLit_0 + us_0;

#line 1367
                        float3 _S377 = float3(cosi_6) ;
                        float3 _S378 = cd_3 / _S377;

#line 1368
                        float3 _S379 = cs_3 / _S377;

#line 1368
                        if(_S366)
                        {

#line 1368
                            _S240 = 0.0f;

#line 1368
                        }
                        else
                        {

#line 1368
                            _S240 = 1.0f;

#line 1368
                        }

#line 1368
                        if(_S366)
                        {

#line 1368
                            _S241 = 0.0f;

#line 1368
                        }
                        else
                        {

#line 1368
                            _S241 = cosi_6;

#line 1368
                        }

#line 1368
                        addSlot_0(pixel_8, 3U, _S378, _S379, wi_9, _S240, _S241, kernelContext_44);

#line 1363
                    }

#line 1351
                }

#line 1347
            }

#line 1329
        }

#line 1374
        if(chooseEnv_0)
        {
            float e1_0 = Rng_next_0(&rng_4);
            float e2_0 = Rng_next_0(&rng_4);
            float e3_1 = Rng_next_0(&rng_4);
            float e4_0 = Rng_next_0(&rng_4);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1381
            float3 _S380 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_44);

            float cosi_7 = dot(n_10, _S380);
            if(pdfE_0 > 0.0f)
            {

#line 1384
                ok_0 = cosi_7 > 0.0f;

#line 1384
            }
            else
            {

#line 1384
                ok_0 = false;

#line 1384
            }

#line 1384
            if(ok_0)
            {

#line 1384
                bool _S381 = occluded_0(p_11, _S380, 1.00000001504746622e+30f, kernelContext_44);


                if(_S249)
                {

#line 1387
                    track_0 = depth_6 == 0U;

#line 1387
                }
                else
                {

#line 1387
                    track_0 = false;

#line 1387
                }
                bool _S382 = !_S381;

#line 1388
                if(_S382)
                {

#line 1388
                    refracted_0 = true;

#line 1388
                }
                else
                {

#line 1388
                    refracted_0 = track_0;

#line 1388
                }

#line 1388
                if(refracted_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S380, T_2), dot(_S380, B_2), cosi_7);

#line 1391
                    thread Surface_0 _S383 = surf_3;

#line 1391
                    float _S384 = reflectivePdf_0(&_S383, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1393
                        vv_0 = 1.0f;

#line 1393
                    }
                    else
                    {

#line 1393
                        float _S385 = pl_3 * pl_3;

#line 1393
                        vv_0 = _S385 / (_S385 + _S384 * _S384);

#line 1393
                    }

#line 1393
                    thread Surface_0 _S386 = surf_3;

#line 1393
                    Lobes_0 _S387 = evalLobes_0(&_S386, woL_6, wiL_8, kernelContext_44);

#line 1393
                    float3 _S388 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S387.diffuse_0 * leE_0 / _S388 * float3(vv_0) ;
                    float3 cs_4 = thr_2 * _S387.specular_1 * leE_0 / _S388 * float3(vv_0) ;
                    if(_S382)
                    {

#line 1397
                        thread Surface_0 _S389 = surf_3;

#line 1397
                        float3 _S390 = evalReflective_0(&_S389, woL_6, wiL_8, kernelContext_44);

#line 1397
                        Parts_addLight_0(&st_1->parts_0, depth_6, cls_4, thr_2 * _S390 * leE_0 / _S388 * float3(vv_0) , cd_4, cs_4, kernelContext_44);

#line 1397
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_3;
                        if(_S381)
                        {

#line 1403
                            us_0 = 0.0f;

#line 1403
                        }
                        else
                        {

#line 1403
                            us_0 = vv_3;

#line 1403
                        }

#line 1403
                        st_1->visLit_0 = st_1->visLit_0 + us_0;
                        if(kernelContext_44->params_0[int(41)] == 0U)
                        {

#line 1404
                            float3 _S391 = float3(cosi_7) ;
                            float3 _S392 = cd_4 / _S391;

#line 1405
                            float3 _S393 = cs_4 / _S391;

#line 1405
                            if(_S381)
                            {

#line 1405
                                _S240 = 0.0f;

#line 1405
                            }
                            else
                            {

#line 1405
                                _S240 = 1.0f;

#line 1405
                            }

#line 1405
                            if(_S381)
                            {

#line 1405
                                _S241 = 0.0f;

#line 1405
                            }
                            else
                            {

#line 1405
                                _S241 = cosi_7;

#line 1405
                            }

#line 1405
                            addSlot_0(pixel_8, 3U, _S392, _S393, _S380, _S240, _S241, kernelContext_44);

#line 1404
                        }

#line 1399
                    }

#line 1388
                }

#line 1384
            }

#line 1374
        }

#line 1411
        if(nrcCut_0)
        {

            float3 _S394 = thr_2 * albedo_2 * float3((1.0f - fSel_1)) ;

#line 1414
            float3 _S395 = nrcQuery_0(p_11, n_10, kernelContext_44);

#line 1414
            Parts_add_0(&st_1->parts_0, depth_6, cls_4, _S394 * _S395, kernelContext_44);

#line 1414
            alive_0 = false;

#line 1414
            thr_1 = thr_2;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_4);
        float u1_3 = Rng_next_0(&rng_4);
        float u2_3 = Rng_next_0(&rng_4);
        float u3_1 = Rng_next_0(&rng_4);

#line 1430
        if(((&surf_3)->coat_0) > 0.0f)
        {

#line 1430
            float _S396 = Rng_next_0(&rng_4);

#line 1430
            vv_0 = _S396;

#line 1430
        }
        else
        {

#line 1430
            vv_0 = 1.0f;

#line 1430
        }
        if(((&surf_3)->sheenP_0) > 0.0f)
        {

#line 1431
            float _S397 = Rng_next_0(&rng_4);

#line 1431
            us_0 = _S397;

#line 1431
        }
        else
        {

#line 1431
            us_0 = 1.0f;

#line 1431
        }

#line 1431
        uint lobeCls_0;
        if(vv_0 < ((&surf_3)->coatP_0))
        {
            float3 h_6 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_6);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_6 - woL_6;
            float _S398 = wiL_9.z;
            float3 _S399 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S398, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1438
            ok_0 = _S398 > 0.0f;

#line 1438
            lobeCls_0 = 1U;

#line 1438
            refracted_0 = false;

#line 1438
            wi_6 = wiL_9;

#line 1438
            li_0 = _S399;

#line 1432
        }
        else
        {

#line 1440
            if(us_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S400 = wiL_10.z;

#line 1445
                float3 _S401 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S315, _S400, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S400 * (&surf_3)->sheenP_0)) ;

#line 1445
                ok_0 = true;

#line 1445
                lobeCls_0 = 1U;

#line 1445
                refracted_0 = false;

#line 1445
                wi_6 = wiL_10;

#line 1445
                li_0 = _S401;

#line 1440
            }
            else
            {

#line 1447
                if(lobe_0 < metallic_1)
                {
                    float3 h_7 = sampleVndf_0(woL_6, _S314, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_7);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_7 - woL_6;
                    float _S402 = wiL_11.z;

#line 1452
                    bool _S403 = _S402 > 0.0f;
                    float3 _S404 = schlick_0(albedo_2, woh_1);

#line 1453
                    thread Surface_0 _S405 = surf_3;

#line 1453
                    float3 _S406 = multiscatterFactor_0(&_S405, _S315, kernelContext_44);

#line 1453
                    float3 _S407 = _S404 * _S406 * float3(G1_0(max(_S402, 0.0f), _S314)) ;

#line 1453
                    ok_0 = _S403;

#line 1453
                    lobeCls_0 = 1U;

#line 1453
                    refracted_0 = false;

#line 1453
                    wi_6 = wiL_11;

#line 1453
                    li_0 = _S407;

#line 1447
                }
                else
                {

#line 1455
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_8 = sampleVndf_0(woL_6, _S314, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_8);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_8 - woL_6;
                            float _S408 = wiL_12.z;
                            float3 _S409 = float3((G1_0(max(_S408, 0.0f), _S314) * (&surf_3)->tComp_0)) ;

#line 1463
                            ok_0 = _S408 > 0.0f;

#line 1463
                            lobeCls_0 = 1U;

#line 1463
                            refracted_0 = false;

#line 1463
                            wi_6 = wiL_12;

#line 1463
                            li_0 = _S409;

#line 1459
                        }
                        else
                        {

#line 1467
                            float r_7 = 1.0f / eta_2;
                            float k_6 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1468
                            float3 _S410 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S410 + float3((r_7 * woh_2 - sqrt(max(k_6, 0.0f))))  * h_8;
                            float _S411 = wiL_13.z;

#line 1470
                            if(_S411 < 0.0f)
                            {

#line 1470
                                ok_0 = k_6 > 0.0f;

#line 1470
                            }
                            else
                            {

#line 1470
                                ok_0 = false;

#line 1470
                            }



                            float3 _S412 = albedo_2 * float3(G1_0(max(- _S411, 0.0f), _S314))  * _S410 * _S410 * float3((&surf_3)->tComp_0) ;

#line 1474
                            lobeCls_0 = 2U;

#line 1474
                            refracted_0 = true;

#line 1474
                            wi_6 = wiL_13;

#line 1474
                            li_0 = _S412;

#line 1459
                        }

#line 1455
                    }
                    else
                    {

#line 1477
                        if(u3_1 < fSel_1)
                        {
                            float3 h_9 = sampleVndf_0(woL_6, _S314, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_9);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_9 - woL_6;
                            float _S413 = wiL_14.z;
                            float3 _S414 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S413, 0.0f), _S314))) ;

#line 1483
                            ok_0 = _S413 > 0.0f;

#line 1483
                            lobeCls_0 = 1U;

#line 1483
                            wi_6 = wiL_14;

#line 1483
                            li_0 = _S414;

#line 1477
                        }
                        else
                        {

#line 1487
                            float3 _S415 = cosineLocal_0(u1_3, u2_3);

#line 1487
                            ok_0 = true;

#line 1487
                            lobeCls_0 = 0U;

#line 1487
                            wi_6 = _S415;

#line 1487
                            li_0 = albedo_2;

#line 1477
                        }

#line 1477
                        refracted_0 = false;

#line 1455
                    }

#line 1447
                }

#line 1440
            }

#line 1432
        }

#line 1491
        if(!ok_0)
        {

#line 1491
            alive_0 = false;

#line 1491
            thr_1 = thr_2;
            break;
        }

#line 1492
        uint cls_5;
        if(depth_6 == 0U)
        {

#line 1493
            cls_5 = lobeCls_0;

#line 1493
        }
        else
        {

#line 1493
            cls_5 = cls_4;

#line 1493
        }

        st_1->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 1496
            _S240 = 0.0f;

#line 1496
        }
        else
        {

#line 1496
            thread Surface_0 _S416 = surf_3;

#line 1496
            float _S417 = reflectivePdf_0(&_S416, woL_6, wi_6);

#line 1496
            _S240 = _S417;

#line 1496
        }

#line 1496
        st_1->qPrev_0 = _S240;
        st_1->prevInst_0 = _S254 + 1U;

        float3 dir_2 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_10);

        float side_0 = dot(dir_2, ng_0);
        if(refracted_0)
        {

#line 1502
            track_0 = side_0 >= 0.0f;

#line 1502
        }
        else
        {

#line 1502
            track_0 = side_0 <= 0.0f;

#line 1502
        }

#line 1502
        if(track_0)
        {

#line 1502
            dir_1 = dir_2;

#line 1502
            cls_4 = cls_5;

#line 1502
            alive_0 = false;

#line 1502
            thr_1 = thr_2;
            break;
        }

#line 1504
        if(side_0 > 0.0f)
        {

#line 1504
            _S241 = 9.9999997473787516e-05f;

#line 1504
        }
        else
        {

#line 1504
            _S241 = -9.9999997473787516e-05f;

#line 1504
        }

#line 1504
        float3 _S418 = hit_1 + ng_0 * float3(_S241) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_6 >= (kernelContext_44->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S419 = Rng_next_0(&rng_4);

#line 1510
            if(_S419 > pr_0)
            {

#line 1510
                org_1 = _S418;

#line 1510
                dir_1 = dir_2;

#line 1510
                cls_4 = cls_5;

#line 1510
                alive_0 = false;

#line 1510
                thr_1 = thr_4;
                break;
            }

#line 1511
            thr_1 = thr_4 / float3(pr_0) ;

#line 1507
        }
        else
        {

#line 1507
            thr_1 = thr_4;

#line 1507
        }

#line 992
        uint _S420 = once_0 + 1U;

#line 992
        cls_4 = cls_5;

#line 992
        dir_1 = dir_2;

#line 992
        org_1 = _S418;

#line 992
        chan_2 = chan_1;

#line 992
        once_0 = _S420;

#line 992
    }

#line 1515
    st_1->rng_0 = (&rng_4)->state_1;
    st_1->org_0 = org_1;
    st_1->dir_0 = dir_1;
    st_1->thr_0 = thr_1;
    st_1->cls_0 = cls_4;
    st_1->chan_0 = chan_1;
    if(depth_6 == 0U)
    {

#line 1521
        _S239 = st_1->gi_0;

#line 1521
    }
    else
    {

#line 1521
        _S239 = false;

#line 1521
    }

#line 1521
    if(_S239)
    {

        uint so_1 = restirScratch_0(pixel_8);

#line 1524
        k_5 = 0U;
        for(;;)
        {

#line 1525
            if(k_5 < 3U)
            {
            }
            else
            {

#line 1525
                break;
            }
            *(kernelContext_44->restir_0+(so_1 + 15U + k_5)) = thr_1[k_5];
            *(kernelContext_44->restir_0+(so_1 + 18U + k_5)) = (&st_1->parts_0)->total_0[k_5];

#line 1525
            k_5 = k_5 + 1U;

#line 1525
        }

#line 1530
        *(kernelContext_44->restir_0+(so_1 + 21U)) = st_1->qPrev_0;

#line 1521
    }

#line 1532
    return alive_0;
}


#line 27 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_12, float v_4, KernelContext_0 thread* kernelContext_45)
{

#line 27
    uint _S421 = pathCount_0(kernelContext_45);

#line 27
    *(kernelContext_45->state_0+(f_3 * _S421 + p_12)) = (as_type<uint>((v_4)));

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
    uint _S422 = pathCount_0(kernelContext_47);

#line 35
    put3_0(0U, p_14, s_14->org_0, kernelContext_47);

#line 35
    put3_0(3U, p_14, s_14->dir_0, kernelContext_47);

#line 35
    put3_0(6U, p_14, s_14->thr_0, kernelContext_47);

#line 41
    *(kernelContext_47->state_0+(9U * _S422 + p_14)) = s_14->rng_0;
    uint device* _S423 = kernelContext_47->state_0+(10U * _S422 + p_14);

#line 42
    uint _S424 = (s_14->cls_0) | (uint(s_14->chan_0 + int(1)) << 2U);

#line 42
    uint _S425;

#line 42
    if(s_14->misPrev_0)
    {

#line 42
        _S425 = 16U;

#line 42
    }
    else
    {

#line 42
        _S425 = 0U;

#line 42
    }

#line 42
    uint _S426 = _S424 | _S425;

#line 42
    if(s_14->restir_1)
    {

#line 42
        _S425 = 32U;

#line 42
    }
    else
    {

#line 42
        _S425 = 0U;

#line 42
    }

#line 42
    uint _S427 = _S426 | _S425;

#line 42
    if(s_14->gi_0)
    {

#line 42
        _S425 = 64U;

#line 42
    }
    else
    {

#line 42
        _S425 = 0U;

#line 42
    }

#line 42
    *_S423 = (_S427 | _S425) | ((s_14->prevInst_0) << 8U);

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


#line 1556 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_48)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_48->params_0[int(6)] & 1U);
    uint so_2 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_48->restir_0+so_2);
    float m_1 = *(kernelContext_48->restir_0+(so_2 + 1U)) + 1.0f;
    float _S428 = *(kernelContext_48->restir_0+(so_2 + 2U));
    float3 _S429 = float3(*(kernelContext_48->restir_0+(so_2 + 3U)), *(kernelContext_48->restir_0+(so_2 + 4U)), *(kernelContext_48->restir_0+(so_2 + 5U)));
    float3 _S430 = float3(*(kernelContext_48->restir_0+(so_2 + 6U)), *(kernelContext_48->restir_0+(so_2 + 7U)), *(kernelContext_48->restir_0+(so_2 + 8U)));
    float3 _S431 = float3(*(kernelContext_48->restir_0+(so_2 + 9U)), *(kernelContext_48->restir_0+(so_2 + 10U)), *(kernelContext_48->restir_0+(so_2 + 11U)));
    float3 _S432 = float3(*(kernelContext_48->restir_0+(so_2 + 12U)), *(kernelContext_48->restir_0+(so_2 + 13U)), *(kernelContext_48->restir_0+(so_2 + 14U)));
    float _S433 = *(kernelContext_48->restir_0+(so_2 + 15U));

#line 1567
    float _S434 = *(kernelContext_48->restir_0+(so_2 + 16U));

#line 1567
    float _S435 = *(kernelContext_48->restir_0+(so_2 + 17U));
    float3 d0_0 = float3(*(kernelContext_48->restir_0+(so_2 + 18U)), *(kernelContext_48->restir_0+(so_2 + 19U)), *(kernelContext_48->restir_0+(so_2 + 20U)));
    float qPrev_1 = *(kernelContext_48->restir_0+(so_2 + 21U));

#line 1569
    bool own_0;
    if((as_type<uint>((*(kernelContext_48->restir_0+(so_2 + 22U))))) != 0U)
    {

#line 1570
        own_0 = qPrev_1 > 0.0f;

#line 1570
    }
    else
    {

#line 1570
        own_0 = false;

#line 1570
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 1571
    float pSel_2;

#line 1571
    float wsum_6;

#line 1571
    float W_1;

#line 1571
    float3 cSel_2;

#line 1571
    float3 xSel_2;

#line 1571
    float3 nSel_2;

#line 1571
    float3 lSel_2;

#line 1571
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
            float _S436 = Rng_next_0(&r_8);

#line 1583
            if((_S436 * wsum_7) < wOwn_0)
            {


                float3 _S437 = float3(*(kernelContext_48->restir_0+(co_3 + 16U)), *(kernelContext_48->restir_0+(co_3 + 17U)), *(kernelContext_48->restir_0+(co_3 + 18U)));
                float3 _S438 = float3(*(kernelContext_48->restir_0+(co_3 + 19U)), *(kernelContext_48->restir_0+(co_3 + 20U)), *(kernelContext_48->restir_0+(co_3 + 21U)));
                if(_S433 > 9.99999997475242708e-07f)
                {

#line 1589
                    pSel_2 = giTotal_0.x / _S433;

#line 1589
                }
                else
                {

#line 1589
                    pSel_2 = 0.0f;

#line 1589
                }

#line 1589
                if(_S434 > 9.99999997475242708e-07f)
                {

#line 1589
                    wsum_6 = giTotal_0.y / _S434;

#line 1589
                }
                else
                {

#line 1589
                    wsum_6 = 0.0f;

#line 1589
                }

#line 1589
                if(_S435 > 9.99999997475242708e-07f)
                {

#line 1589
                    W_1 = giTotal_0.z / _S435;

#line 1589
                }
                else
                {

#line 1589
                    W_1 = 0.0f;

#line 1589
                }

#line 1589
                float3 _S439 = float3(pSel_2, wsum_6, W_1);

#line 1589
                pSel_2 = pOwn_0;

#line 1589
                cSel_2 = cOwn_0;

#line 1589
                xSel_2 = _S437;

#line 1589
                nSel_2 = _S438;

#line 1589
                lSel_2 = _S439;

#line 1583
            }
            else
            {

#line 1583
                pSel_2 = _S428;

#line 1583
                cSel_2 = _S429;

#line 1583
                xSel_2 = _S430;

#line 1583
                nSel_2 = _S431;

#line 1583
                lSel_2 = _S432;

#line 1583
            }

#line 1583
            wsum_6 = wsum_7;

#line 1577
        }
        else
        {

#line 1577
            pSel_2 = _S428;

#line 1577
            cSel_2 = _S429;

#line 1577
            xSel_2 = _S430;

#line 1577
            nSel_2 = _S431;

#line 1577
            lSel_2 = _S432;

#line 1577
            wsum_6 = wsum_5;

#line 1577
        }

#line 1577
        result_0 = d0_0;

#line 1573
    }
    else
    {

#line 1594
        float3 result_1 = d0_0 + giTotal_0;

#line 1594
        pSel_2 = _S428;

#line 1594
        cSel_2 = _S429;

#line 1594
        xSel_2 = _S430;

#line 1594
        nSel_2 = _S431;

#line 1594
        lSel_2 = _S432;

#line 1594
        wsum_6 = wsum_5;

#line 1594
        result_0 = result_1;

#line 1573
    }

#line 1595
    bool _S440 = pSel_2 > 0.0f;

#line 1595
    if(_S440)
    {

#line 1595
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 1595
    }
    else
    {

#line 1595
        W_1 = 0.0f;

#line 1595
    }
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 1596
    uint k_7 = 0U;
    for(;;)
    {

#line 1597
        if(k_7 < 3U)
        {
        }
        else
        {

#line 1597
            break;
        }
        *(kernelContext_48->restir_0+(co_3 + 16U + k_7)) = xSel_2[k_7];
        *(kernelContext_48->restir_0+(co_3 + 19U + k_7)) = nSel_2[k_7];
        *(kernelContext_48->restir_0+(co_3 + 22U + k_7)) = lSel_2[k_7];

#line 1597
        k_7 = k_7 + 1U;

#line 1597
    }

#line 1603
    *(kernelContext_48->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_48->restir_0+(co_3 + 26U)) = m_1;
    float device* _S441 = kernelContext_48->restir_0+(co_3 + 27U);

#line 1605
    if(_S440)
    {

#line 1605
        k_7 = 1U;

#line 1605
    }
    else
    {

#line 1605
        k_7 = 0U;

#line 1605
    }

#line 1605
    *_S441 = (as_type<float>((k_7)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_2, uint pixel_10, KernelContext_0 thread* kernelContext_49)
{

#line 1610
    Parts_0 _S442 = st_2->parts_0;

#line 1610
    float _S443 = st_2->visLit_0;

#line 1610
    float _S444 = st_2->visTotal_0;

#line 1610
    float3 _S445 = (&st_2->parts_0)->total_0;

#line 1610
    float3 radiance_0;

#line 1616
    if(st_2->gi_0)
    {


        if((st_2->chan_0) >= int(0))
        {

#line 1621
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1620
        }

#line 1620
        float3 _S446 = giFinish_0(_S445, pixel_10, kernelContext_49);

#line 1620
        radiance_0 = _S446;

#line 1616
    }
    else
    {

#line 1616
        radiance_0 = _S445;

#line 1616
    }

#line 1616
    bool _S447;

#line 1624
    if(any(isnan(radiance_0)))
    {

#line 1624
        _S447 = true;

#line 1624
    }
    else
    {

#line 1624
        _S447 = any(isinf(radiance_0));

#line 1624
    }

#line 1624
    Parts_0 parts_1;

#line 1624
    float visLit_1;

#line 1624
    float visTotal_1;

#line 1624
    if(_S447)
    {
        float3 _S448 = float3(0.0f) ;

#line 1626
        radiance_0 = _S448;

#line 1626
        (&parts_1)->total_0 = _S448;

#line 1626
        (&parts_1)->directDiffuse_0 = _S448;

#line 1626
        (&parts_1)->indirectDiffuse_0 = _S448;

#line 1626
        (&parts_1)->specular_0 = _S448;

#line 1626
        (&parts_1)->transmission_0 = _S448;

#line 1626
        (&parts_1)->emission_0 = _S448;

#line 1626
        visLit_1 = 0.0f;

#line 1626
        visTotal_1 = 0.0f;

#line 1624
    }
    else
    {

#line 1624
        parts_1 = _S442;

#line 1624
        visLit_1 = _S443;

#line 1624
        visTotal_1 = _S444;

#line 1624
    }

#line 1632
    uint o_8 = 3U * pixel_10;
    float device* _S449 = kernelContext_49->accum_0+o_8;

#line 1633
    *_S449 = *_S449 + radiance_0.x;
    uint _S450 = o_8 + 1U;

#line 1634
    float device* _S451 = kernelContext_49->accum_0+_S450;

#line 1634
    *_S451 = *_S451 + radiance_0.y;
    uint _S452 = o_8 + 2U;

#line 1635
    float device* _S453 = kernelContext_49->accum_0+_S452;

#line 1635
    *_S453 = *_S453 + radiance_0.z;
    if(kernelContext_49->params_0[int(32)] != 0U)
    {
        float l_3 = lum_0(radiance_0);
        float device* _S454 = kernelContext_49->pixelStats_0+o_8;

#line 1639
        *_S454 = *_S454 + 1.0f;
        float device* _S455 = kernelContext_49->pixelStats_0+_S450;

#line 1640
        *_S455 = *_S455 + l_3;
        float device* _S456 = kernelContext_49->pixelStats_0+_S452;

#line 1641
        *_S456 = *_S456 + l_3 * l_3;

#line 1636
    }

#line 1644
    if(kernelContext_49->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S457 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 1647
        uint k_8 = 0U;
        for(;;)
        {

#line 1648
            if(k_8 < 5U)
            {
            }
            else
            {

#line 1648
                break;
            }
            uint _S458 = lo_1 + 3U * k_8;

#line 1650
            float device* _S459 = kernelContext_49->lighting_0+_S458;

#line 1650
            *_S459 = *_S459 + _S457[k_8].x;
            float device* _S460 = kernelContext_49->lighting_0+(_S458 + 1U);

#line 1651
            *_S460 = *_S460 + _S457[k_8].y;
            float device* _S461 = kernelContext_49->lighting_0+(_S458 + 2U);

#line 1652
            *_S461 = *_S461 + _S457[k_8].z;

#line 1648
            k_8 = k_8 + 1U;

#line 1648
        }

#line 1654
        float device* _S462 = kernelContext_49->lighting_0+(lo_1 + 15U);

#line 1654
        *_S462 = *_S462 + visLit_1;
        float device* _S463 = kernelContext_49->lighting_0+(lo_1 + 16U);

#line 1655
        *_S463 = *_S463 + visTotal_1;

#line 1644
    }

#line 1657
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
    uint _S464 = queuedPath_0(i_8, d_6, &kernelContext_50);

#line 12
    PathState_0 _S465 = loadPath_0(_S464, d_6, &kernelContext_50);

    thread PathState_0 st_3 = _S465;
    thread Hit_0 h_10;
    uint _S466 = 4U * _S464;

#line 16
    (&h_10)->hit_0 = (*((&kernelContext_50)->hits_0+_S466)) != 0U;
    (&h_10)->inst_2 = *((&kernelContext_50)->hits_0+(_S466 + 1U));
    (&h_10)->prim_1 = *((&kernelContext_50)->hits_0+(_S466 + 2U));
    (&h_10)->t_3 = (as_type<float>((*((&kernelContext_50)->hits_0+(_S466 + 3U)))));

#line 19
    thread Hit_0 _S467 = h_10;

#line 19
    bool _S468 = shadePath_0(&st_3, &_S467, d_6, _S464, &kernelContext_50);

#line 19
    bool _S469;
    if(_S468)
    {

#line 20
        _S469 = (d_6 + 1U) < ((&kernelContext_50)->params_0)[int(7)];

#line 20
    }
    else
    {

#line 20
        _S469 = false;

#line 20
    }

#line 20
    if(_S469)
    {

#line 20
        thread PathState_0 _S470 = st_3;

#line 20
        storePath_0(&_S470, _S464, &kernelContext_50);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_50)->counts_0+(d_6 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_50)->queueOut_0+slot_3) = _S464;

#line 20
    }
    else
    {

#line 20
        thread PathState_0 _S471 = st_3;

#line 20
        finishPath_0(&_S471, _S464, &kernelContext_50);

#line 20
    }

#line 29
    return;
}

