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


#line 32 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* pixelStats_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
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
    float device* lighting_0;
    float device* emitCdf_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* accum_0;
};


#line 90
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 90
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 1541
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S1 = 3U * p_0;

#line 1543
    float device* _S2 = kernelContext_1->pixelStats_0+_S1;

#line 1543
    float n_0 = *_S2;
    if((*_S2) < float(kernelContext_1->params_0[int(34)]))
    {

#line 1545
        return true;
    }

#line 1546
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S1 + 1U)) / n_0;

    float _S3 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S1 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 1548
    float _S4 = pf_0(33U, kernelContext_1);

#line 1548
    return _S3 > (_S4 * max(mean_0, 0.05000000074505806f));
}


#line 73
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}

struct Rng_0
{
    uint state_0;
};


#line 83
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S5 = pcg_0(this_0->state_0);

#line 85
    this_0->state_0 = _S5;
    return float(_S5 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 639
    float _S6 = pf_0(2U, kernelContext_2);

    float _S7 = float(w_1);

#line 641
    float _S8 = float(h_0);

#line 641
    float aspect_0 = _S7 / _S8;
    float _S9 = float(px_0);

#line 642
    float _S10 = Rng_next_0(&rng_1);

#line 642
    float _S11 = 2.0f * (_S9 + _S10) / _S7 - 1.0f;

#line 642
    float _S12 = pf_0(39U, kernelContext_2);

#line 642
    float u_0 = (_S11 + _S12) * aspect_0 * _S6;
    float _S13 = float(py_0);

#line 643
    float _S14 = Rng_next_0(&rng_1);

#line 643
    float _S15 = 1.0f - 2.0f * (_S13 + _S14) / _S8;

#line 643
    float _S16 = pf_0(40U, kernelContext_2);
    float3 _S17 = float3(u_0, (_S15 + _S16) * _S6, -1.0f);

#line 644
    float _S18 = pf_0(4U, kernelContext_2);

#line 644
    float3 focal_0 = _S17 * float3(_S18) ;

#line 644
    float _S19 = pf_0(3U, kernelContext_2);
    float _S20 = Rng_next_0(&rng_1);

#line 645
    float lensR_0 = _S19 * sqrt(_S20);
    float _S21 = Rng_next_0(&rng_1);

#line 646
    float lensA_0 = 6.2831854820251465f * _S21;
    float _S22 = lensR_0 * cos(lensA_0);

#line 647
    float _S23 = lensR_0 * sin(lensA_0);
    float3 _S24 = normalize(focal_0 - float3(_S22, _S23, 0.0f));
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
        uint _S25 = 4U * r_0;

#line 652
        uint _S26 = 8U + _S25;

#line 652
        uint _S27 = 9U + _S25;

#line 652
        uint _S28 = 10U + _S25;

#line 652
        (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S26]))) * _S22 + (as_type<float>((kernelContext_2->params_0[_S27]))) * _S23 + (as_type<float>((kernelContext_2->params_0[_S28]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S25])));
        (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S26]))) * _S24.x + (as_type<float>((kernelContext_2->params_0[_S27]))) * _S24.y + (as_type<float>((kernelContext_2->params_0[_S28]))) * _S24.z;

#line 650
        r_0 = r_0 + 1U;

#line 650
    }

#line 655
    (&s_1)->dir_0 = normalize((&s_1)->dir_0);
    (&s_1)->thr_0 = float3(1.0f) ;
    (&s_1)->rng_0 = (&rng_1)->state_0;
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
    float3 _S29 = float3(0.0f) ;

#line 668
    (&(&s_1)->parts_0)->total_0 = _S29;

#line 668
    (&(&s_1)->parts_0)->directDiffuse_0 = _S29;

#line 668
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S29;

#line 668
    (&(&s_1)->parts_0)->specular_0 = _S29;

#line 668
    (&(&s_1)->parts_0)->transmission_0 = _S29;

#line 668
    (&(&s_1)->parts_0)->emission_0 = _S29;
    return s_1;
}


#line 624
struct Hit_0
{
    bool hit_0;
    uint inst_0;
    uint prim_0;
    float t_0;
};


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 672 "shaders/include/pt_core.slang"
Hit_0 traceClosest_0(float3 org_1, float3 dir_1, KernelContext_0 thread* kernelContext_3)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = 1.00000001504746622e+30f;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_3->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 681
        bool _S30 = ((&q_0)->next());

#line 681
        if(_S30)
        {
        }
        else
        {

#line 681
            break;
        }

#line 681
    }
    thread Hit_0 h_1;
    uint _S31 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 683
    bool _S32 = _S31 == 1U;

#line 683
    (&h_1)->hit_0 = _S32;

#line 683
    uint _S33;
    if(_S32)
    {

#line 684
        uint _S34 = ((&q_0)->get_committed_instance_id());

#line 684
        _S33 = _S34;

#line 684
    }
    else
    {

#line 684
        _S33 = 0U;

#line 684
    }

#line 684
    (&h_1)->inst_0 = _S33;
    if((&h_1)->hit_0)
    {

#line 685
        uint _S35 = ((&q_0)->get_committed_primitive_id());

#line 685
        _S33 = _S35;

#line 685
    }
    else
    {

#line 685
        _S33 = 0U;

#line 685
    }

#line 685
    (&h_1)->prim_0 = _S33;

#line 685
    float _S36;
    if((&h_1)->hit_0)
    {

#line 686
        float _S37 = ((&q_0)->get_committed_distance());

#line 686
        _S36 = _S37;

#line 686
    }
    else
    {

#line 686
        _S36 = 0.0f;

#line 686
    }

#line 686
    (&h_1)->t_0 = _S36;
    return h_1;
}


#line 55
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 700
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 700
    return pixel_0 * 80U + which_0 * 28U;
}


#line 966
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_4)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_4->params_0[int(6)] & 1U);
    float _S38 = (as_type<float>((0U)));

#line 969
    *(kernelContext_4->restir_0+(co_0 + 14U)) = _S38;
    *(kernelContext_4->restir_0+(co_0 + 27U)) = _S38;
    return;
}


#line 92
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_5)
{
    float limit_0 = (as_type<float>((kernelContext_5->params_0[int(83)])));

#line 94
    bool _S39;
    if(depth_0 > 0U)
    {

#line 95
        _S39 = limit_0 > 0.0f;

#line 95
    }
    else
    {

#line 95
        _S39 = false;

#line 95
    }

#line 95
    float3 _S40;

#line 95
    if(_S39)
    {
        float _S41 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S41 > limit_0)
        {

#line 98
            _S40 = c_0 * float3((limit_0 / _S41)) ;

#line 98
        }
        else
        {

#line 98
            _S40 = c_0;

#line 98
        }

#line 95
    }
    else
    {

#line 95
        _S40 = c_0;

#line 95
    }

#line 101
    return _S40;
}


#line 510
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_1, float3 c_1)
{
    if(depth_1 == 0U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_6)
{

#line 486
    float3 _S42 = clampIndirect_0(depth_2, c_2, kernelContext_6);


    this_2->total_0 = this_2->total_0 + _S42;
    Parts_file_0(this_2, depth_2, cls_2, _S42);
    return;
}


#line 278
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_7)
{
    uint w_2 = kernelContext_7->params_0[int(24)];
    uint h_2 = kernelContext_7->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_2)), h_2 - 1U);
    return;
}


#line 271
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_8)
{
    uint o_0 = 3U * (j_1 * kernelContext_8->params_0[int(24)] + i_2);
    return float3(kernelContext_8->envPixels_0[o_0], kernelContext_8->envPixels_0[o_0 + 1U], kernelContext_8->envPixels_0[o_0 + 2U]);
}


#line 211
float lum_0(float3 c_3)
{

#line 211
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 297
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint i_3;

#line 299
    thread uint j_2;

#line 299
    envCoords_0(d_1, &i_3, &j_2, kernelContext_9);

#line 299
    float3 _S43 = envTexel_0(i_3, j_2, kernelContext_9);

    float _S44 = lum_0(_S43);

#line 301
    float _S45 = pf_0(26U, kernelContext_9);

#line 301
    return _S44 * _S45;
}


#line 288
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_10)
{
    thread uint i_4;

#line 290
    thread uint j_3;

#line 290
    envCoords_0(d_2, &i_4, &j_3, kernelContext_10);

#line 290
    float3 _S46 = envTexel_0(i_4, j_3, kernelContext_10);

    return _S46;
}


#line 118
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_11)
{

#line 118
    uint _S47 = 3U * v_2;

#line 118
    return float3(kernelContext_11->positions_0[_S47], kernelContext_11->positions_0[_S47 + 1U], kernelContext_11->positions_0[_S47 + 2U]);
}


#line 120
float3 transformPoint_0(uint base_0, float3 p_1, KernelContext_0 thread* kernelContext_12)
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
        r_1[row_0] = (as_type<float>((kernelContext_12->instances_0[o_1]))) * p_1.x + (as_type<float>((kernelContext_12->instances_0[o_1 + 1U]))) * p_1.y + (as_type<float>((kernelContext_12->instances_0[o_1 + 2U]))) * p_1.z + (as_type<float>((kernelContext_12->instances_0[o_1 + 3U])));

#line 123
        row_0 = row_0 + 1U;

#line 123
    }

#line 128
    return r_1;
}


#line 328
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_13)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_13->texInfo_0[ti_0 + 1U], kernelContext_13->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_13->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_13->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_13->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 546
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_0, KernelContext_0 thread* kernelContext_14)
{
    uint _S48 = instIdx_0 * 16U;

#line 548
    uint mi_0 = kernelContext_14->instances_0[_S48 + 2U] * 24U;
    float op_0 = kernelContext_14->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_14->materials_0[mi_0 + 23U]);

#line 550
    bool _S49;
    if(tex_1 > 0U)
    {

#line 551
        _S49 = op_0 > 0.0f;

#line 551
    }
    else
    {

#line 551
        _S49 = false;

#line 551
    }

#line 551
    float op_1;

#line 551
    if(_S49)
    {
        uint tri_0 = kernelContext_14->instances_0[_S48 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_14->instances_0[_S48];
        float2 uv0_0 = float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0) + 1U]);
        uint _S50 = tri_0 + 1U;
        uint _S51 = tri_0 + 2U;

#line 557
        float3 _S52 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S50] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S50] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S51] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S51] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_14);

#line 557
        op_1 = op_0 * _S52.x;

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
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_15)
{

#line 143
    uint _S53 = 3U * v_3;

#line 143
    return float3(kernelContext_15->vnormals_0[_S53], kernelContext_15->vnormals_0[_S53 + 1U], kernelContext_15->vnormals_0[_S53 + 2U]);
}


#line 133
float3 transformNormal_0(uint base_1, float3 n_1, KernelContext_0 thread* kernelContext_16)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 138
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 139
        s_2 = -1.0f;

#line 139
    }
    else
    {

#line 139
        s_2 = 1.0f;

#line 139
    }
    return float3(s_2)  * float3(dot(c0_0, n_1), dot(cross(r2_0, r0_0), n_1), dot(cross(r0_0, r1_0), n_1));
}


#line 225
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_17)
{

#line 225
    return kernelContext_17->lights_0[kernelContext_17->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 224
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_18)
{

#line 224
    return kernelContext_18->lights_0[kernelContext_18->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
}


#line 185
void basis_0(float3 n_2, float3 thread* t_1, float3 thread* b_0)
{

#line 185
    float3 a_0;

    if((abs(n_2.x)) > 0.89999997615814209f)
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
    float3 _S54 = normalize(cross(n_2, a_0));

#line 188
    *b_0 = _S54;
    *t_1 = cross(_S54, n_2);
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
    float _S55 = eta_0 * cost_0;

#line 180
    float rs_0 = (cosi_0 - _S55) / (cosi_0 + _S55);
    float _S56 = eta_0 * cosi_0;

#line 181
    float rp_0 = (_S56 - cost_0) / (_S56 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 222
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_19)
{

#line 222
    return (as_type<float>((kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + i_5])));
}


#line 390
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_20)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S57 = min(uint(x_1), 14U);
    uint _S58 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S59 = x_1 - float(_S57);
    float _S60 = y_0 - float(_S58);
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
    uint _S61 = k_0 * 16U * 16U;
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

        uint _S62 = 1280U + (_S61 + ((z0_0 + k_0) * 16U + _S58) * 16U + _S57);

#line 406
        float _S63 = albedoAt_0(_S62, kernelContext_20);

#line 406
        float _S64 = albedoAt_0(_S62 + 1U, kernelContext_20);

#line 406
        float a_1 = mix(_S63, _S64, _S59);
        uint _S65 = _S62 + 16U;

#line 407
        float _S66 = albedoAt_0(_S65, kernelContext_20);

#line 407
        float _S67 = albedoAt_0(_S65 + 1U, kernelContext_20);
        c_4[k_0] = mix(a_1, mix(_S66, _S67, _S59), _S60);

#line 403
        k_0 = k_0 + 1U;

#line 403
    }

#line 410
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_21)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S68 = min(uint(x_2), 14U);
    uint _S69 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S68);
    float fy_0 = y_1 - float(_S69);
    uint _S70 = 1024U + _S69 * 16U + _S68;

#line 422
    float _S71 = albedoAt_0(_S70, kernelContext_21);

#line 422
    float _S72 = albedoAt_0(_S70 + 1U, kernelContext_21);

#line 422
    float a_2 = mix(_S71, _S72, fx_0);
    uint _S73 = 1024U + (_S69 + 1U) * 16U + _S68;

#line 423
    float _S74 = albedoAt_0(_S73, kernelContext_21);

#line 423
    float _S75 = albedoAt_0(_S73 + 1U, kernelContext_21);
    return mix(a_2, mix(_S74, _S75, fx_0), fy_0);
}


#line 57
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 110
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_22)
{
    uint w_3 = kernelContext_22->params_0[int(0)];
    uint _S76 = pixel_3 / w_3;

#line 113
    uint _S77 = _S76 * 32U / kernelContext_22->params_0[int(1)];

#line 113
    uint _S78 = _S77 * 32U;

#line 113
    uint _S79 = pixel_3 % w_3;

#line 113
    uint _S80 = _S79 * 32U / w_3;

#line 113
    uint tile_0 = _S78 + _S80;
    return ((kernelContext_22->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 229
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_23)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 2U])))))));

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

    uint _S81 = min(uint(th_0), 179U);
    uint _S82 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S81);

    uint t_2 = po_0 + 9U;
    uint _S83 = t_2 + _S82 * 181U + _S81;
    uint _S84 = t_2 + (_S82 + 1U) * 181U + _S81;
    return mix(mix((as_type<float>((kernelContext_23->lights_0[_S83]))), (as_type<float>((kernelContext_23->lights_0[_S83 + 1U]))), ft_0), mix((as_type<float>((kernelContext_23->lights_0[_S84]))), (as_type<float>((kernelContext_23->lights_0[_S84 + 1U]))), ft_0), ph_1 - float(_S82));
}


#line 565
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_24)
{
    bool _S85 = kernelContext_24->params_0[int(81)] == 0U;

#line 567
    uint layer_0 = 0U;

#line 567
    float3 _S86 = o_2;

#line 567
    float _S87 = tmax_0;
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
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S86;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S87;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_24->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 577
            bool _S88 = ((&q_1)->next());

#line 577
            if(_S88)
            {
            }
            else
            {

#line 577
                break;
            }

#line 577
        }
        uint _S89 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 578
        if(_S89 != 1U)
        {

#line 579
            return false;
        }

#line 580
        if(_S85)
        {

#line 581
            return true;
        }

#line 582
        uint _S90 = ((&q_1)->get_committed_instance_id());

#line 582
        uint _S91 = ((&q_1)->get_committed_primitive_id());

#line 582
        float2 _S92 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 582
        float _S93 = opacityAt_0(_S90, _S91, _S92, kernelContext_24);
        if(_S93 >= 1.0f)
        {

#line 584
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S86.x))) * 73856093U) ^ ((as_type<uint>((_S86.y))) * 19349663U)) ^ ((as_type<uint>((_S86.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S93)
        {

#line 593
            return true;
        }

#line 594
        float _S94 = ((&q_1)->get_committed_distance());

#line 594
        float adv_0 = _S94 + 9.9999997473787516e-05f;
        float3 _S95 = _S86 + d_4 * float3(adv_0) ;
        float _S96 = _S87 - adv_0;
        if(_S96 <= 0.0f)
        {

#line 598
            return false;
        }

#line 568
        layer_0 = layer_0 + 1U;

#line 568
        _S86 = _S95;

#line 568
        _S87 = _S96;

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
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_25)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S97 = min(uint(x_3), 30U);
    uint _S98 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S97);
    float fy_1 = y_2 - float(_S98);
    uint _S99 = _S98 * 32U + _S97;

#line 372
    float _S100 = albedoAt_0(_S99, kernelContext_25);

#line 372
    float _S101 = albedoAt_0(_S99 + 1U, kernelContext_25);

#line 372
    float a_3 = mix(_S100, _S101, fx_1);
    uint _S102 = (_S98 + 1U) * 32U + _S97;

#line 373
    float _S103 = albedoAt_0(_S102, kernelContext_25);

#line 373
    float _S104 = albedoAt_0(_S102 + 1U, kernelContext_25);
    return mix(a_3, mix(_S103, _S104, fx_1), fy_1);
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
float3 multiscatterFactor_0(const Surface_0 thread* s_3, float cosO_3, KernelContext_0 thread* kernelContext_26)
{
    if(kernelContext_26->params_0[int(29)] == 0U)
    {

#line 384
        return float3(1.0f) ;
    }

#line 384
    float3 _S105 = s_3->albedo_0;

#line 384
    float _S106 = ggxAlbedo_0(cosO_3, s_3->alpha_3, kernelContext_26);
    return float3(1.0f)  + _S105 * float3((1.0f / max(_S106, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_4, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_27)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S107 = max(dot(woL_0, hh_0), 0.0f);

    float _S108 = hh_0.z;

#line 444
    float _S109 = woL_0.z;

#line 444
    float _S110 = wiL_0.z;

#line 444
    float _S111 = 4.0f * _S109;

#line 444
    float core_0 = D_0(_S108, s_4->alpha_3) * G1_0(_S109, s_4->alpha_3) * G1_0(_S110, s_4->alpha_3) / _S111;

#line 444
    float _S112 = s_4->transmission_1;

    thread Lobes_0 l_0;

#line 446
    float _S113 = s_4->metallic_0;

#line 446
    float3 _S114 = s_4->albedo_0;
    float3 _S115 = float3(s_4->metallic_0)  * schlick_0(s_4->albedo_0, _S107);

#line 447
    float3 _S116 = multiscatterFactor_0(s_4, _S109, kernelContext_27);
    float _S117 = 1.0f - _S113;

#line 448
    float _S118 = 1.0f - _S112;

#line 447
    (&l_0)->specular_1 = _S115 * _S116 * float3(core_0)  + float3((_S117 * (_S112 * fresnelDielectric_0(_S107, s_4->eta_1) * s_4->tComp_0 + _S118 * fresnelDielectric_0(_S107, s_4->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S117 * _S118 * (1.0f - s_4->fSel_0)))  * _S114 * float3((_S110 / 3.1415927410125732f)) ;

#line 449
    float _S119 = s_4->sheenP_0;

    if((s_4->sheenP_0) > 0.0f)
    {

#line 451
        float3 _S120 = float3((1.0f - _S119)) ;

        (&l_0)->specular_1 = _S120 * (&l_0)->specular_1 + s_4->sheenColor_0 * float3(sheenCore_0(_S109, _S110, _S108, s_4->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S120;

#line 451
    }

#line 451
    float _S121 = s_4->coat_0;

#line 456
    if((s_4->coat_0) > 0.0f)
    {

#line 456
        float3 _S122 = float3((1.0f - s_4->coatP_0)) ;

#line 462
        (&l_0)->specular_1 = _S122 * (&l_0)->specular_1 + float3((_S121 * fresnelDielectric_0(_S107, 1.5f) * (D_0(_S108, s_4->coatAlpha_0) * G1_0(_S109, s_4->coatAlpha_0) * G1_0(_S110, s_4->coatAlpha_0) / _S111))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S122;

#line 456
    }

#line 465
    return l_0;
}


#line 494
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_3, float3 c_6, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_28)
{
    if(depth_3 > 0U)
    {

#line 496
        float3 _S123 = clampIndirect_0(depth_3, c_6, kernelContext_28);


        this_3->total_0 = this_3->total_0 + _S123;
        Parts_file_0(this_3, depth_3, cls_3, _S123);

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
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_5, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_29)
{

#line 250
    bool _S124;

    if(any(isnan(u_1)))
    {

#line 252
        _S124 = true;

#line 252
    }
    else
    {

#line 252
        _S124 = any(isinf(u_1));

#line 252
    }

#line 252
    if(_S124)
    {

#line 252
        _S124 = true;

#line 252
    }
    else
    {

#line 252
        _S124 = any(isnan(s_5));

#line 252
    }

#line 252
    if(_S124)
    {

#line 252
        _S124 = true;

#line 252
    }
    else
    {

#line 252
        _S124 = any(isinf(s_5));

#line 252
    }

#line 252
    if(_S124)
    {

#line 253
        return;
    }

#line 254
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_5);
    float device* _S125 = kernelContext_29->lighting_0+o_3;

#line 257
    *_S125 = *_S125 + u_1.x;
    float device* _S126 = kernelContext_29->lighting_0+(o_3 + 1U);

#line 258
    *_S126 = *_S126 + u_1.y;
    float device* _S127 = kernelContext_29->lighting_0+(o_3 + 2U);

#line 259
    *_S127 = *_S127 + u_1.z;
    float device* _S128 = kernelContext_29->lighting_0+(o_3 + 3U);

#line 260
    *_S128 = *_S128 + w_4;
    float device* _S129 = kernelContext_29->lighting_0+(o_3 + 4U);

#line 261
    *_S129 = *_S129 + w_4 * r_3;
    float device* _S130 = kernelContext_29->lighting_0+(o_3 + 5U);

#line 262
    *_S130 = *_S130 + s_5.x;
    float device* _S131 = kernelContext_29->lighting_0+(o_3 + 6U);

#line 263
    *_S131 = *_S131 + s_5.y;
    float device* _S132 = kernelContext_29->lighting_0+(o_3 + 7U);

#line 264
    *_S132 = *_S132 + s_5.z;
    float device* _S133 = kernelContext_29->lighting_0+(o_3 + 8U);

#line 265
    *_S133 = *_S133 + wd_0 * wi_0.x;
    float device* _S134 = kernelContext_29->lighting_0+(o_3 + 9U);

#line 266
    *_S134 = *_S134 + wd_0 * wi_0.y;
    float device* _S135 = kernelContext_29->lighting_0+(o_3 + 10U);

#line 267
    *_S135 = *_S135 + wd_0 * wi_0.z;
    float device* _S136 = kernelContext_29->lighting_0+(o_3 + 11U);

#line 268
    *_S136 = *_S136 + wd_0 * lit_0;
    return;
}


#line 866
void restirGbuffer_0(uint pixel_5, float3 p_2, float3 n_3, KernelContext_0 thread* kernelContext_30)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_30->params_0[int(6)] & 1U);
    *(kernelContext_30->restir_0+(co_1 + 8U)) = p_2.x;
    *(kernelContext_30->restir_0+(co_1 + 9U)) = p_2.y;
    *(kernelContext_30->restir_0+(co_1 + 10U)) = p_2.z;
    *(kernelContext_30->restir_0+(co_1 + 11U)) = n_3.x;
    *(kernelContext_30->restir_0+(co_1 + 12U)) = n_3.y;
    *(kernelContext_30->restir_0+(co_1 + 13U)) = n_3.z;
    *(kernelContext_30->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    return;
}


#line 468
float3 evalReflective_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_31)
{

#line 468
    Lobes_0 _S137 = evalLobes_0(s_6, woL_1, wiL_1, kernelContext_31);


    return _S137.specular_1 + _S137.diffuse_0;
}


#line 882
void restirGIPrepare_0(uint pixel_6, float3 p_3, float3 n_4, float pHitT_0, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_32)
{
    uint w_5 = kernelContext_32->params_0[int(0)];
    uint _S138 = kernelContext_32->params_0[int(6)] & 1U;
    float _S139 = float(max(kernelContext_32->params_0[int(38)], 1U));



    float3 _S140 = float3(0.0f) ;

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



    if(kernelContext_32->params_0[int(6)] > 0U)
    {
        uint _S141 = pixel_6 % w_5;

#line 896
        int nx_0 = int(_S141);
        uint _S142 = pixel_6 / w_5;

#line 897
        int ny_0 = int(_S142);
        uint _S143 = kernelContext_32->params_0[int(85)];
        int _S144 = int(kernelContext_32->params_0[int(84)]);

#line 899
        pSel_0 = 0.0f;

#line 899
        cSel_0 = _S140;

#line 899
        xSel_0 = _S140;

#line 899
        nSel_0 = _S140;

#line 899
        lSel_0 = _S140;

#line 899
        k_1 = 0U;

#line 899
        mTotal_0 = 0.0f;

#line 899
        wsum_0 = 0.0f;
        for(;;)
        {

#line 900
            if(k_1 < (1U + _S143))
            {
            }
            else
            {

#line 900
                break;
            }

#line 900
            bool _S145;

#line 900
            bool _S146;

#line 900
            bool _S147;

#line 900
            int ny_1;

#line 900
            int nx_1;



            if(k_1 > 0U)
            {
                float _S148 = Rng_next_0(rng_2);

#line 906
                float _S149 = float(int(2) * _S144 + int(1));

#line 906
                int nx_2 = nx_0 + (int(_S148 * _S149) - _S144);
                float _S150 = Rng_next_0(rng_2);

#line 907
                int ny_2 = ny_0 + (int(_S150 * _S149) - _S144);
                if(nx_2 < int(0))
                {

#line 908
                    _S145 = true;

#line 908
                }
                else
                {

#line 908
                    _S145 = ny_2 < int(0);

#line 908
                }

#line 908
                if(_S145)
                {

#line 908
                    _S146 = true;

#line 908
                }
                else
                {

#line 908
                    _S146 = nx_2 >= int(w_5);

#line 908
                }

#line 908
                if(_S146)
                {

#line 908
                    _S147 = true;

#line 908
                }
                else
                {

#line 908
                    _S147 = ny_2 >= int(kernelContext_32->params_0[int(1)]);

#line 908
                }

#line 908
                if(_S147)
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
            uint ro_0 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S138 ^ 1U);
            if((as_type<uint>((*(kernelContext_32->restir_0+(ro_0 + 14U))))) == 0U)
            {

#line 912
                _S145 = true;

#line 912
            }
            else
            {

#line 912
                _S145 = (as_type<uint>((*(kernelContext_32->restir_0+(ro_0 + 27U))))) == 0U;

#line 912
            }

#line 912
            if(_S145)
            {

#line 913
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 914
            float3 pq_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 8U)), *(kernelContext_32->restir_0+(ro_0 + 9U)), *(kernelContext_32->restir_0+(ro_0 + 10U)));

            if((dot(float3(*(kernelContext_32->restir_0+(ro_0 + 11U)), *(kernelContext_32->restir_0+(ro_0 + 12U)), *(kernelContext_32->restir_0+(ro_0 + 13U))), n_4)) < 0.89999997615814209f)
            {

#line 916
                _S146 = true;

#line 916
            }
            else
            {

#line 916
                _S146 = (length(pq_0 - p_3)) > (0.05000000074505806f * max(pHitT_0, 0.0099999997764825821f));

#line 916
            }

#line 916
            if(_S146)
            {

#line 917
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 918
            float3 x2_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 16U)), *(kernelContext_32->restir_0+(ro_0 + 17U)), *(kernelContext_32->restir_0+(ro_0 + 18U)));
            float3 n2_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 19U)), *(kernelContext_32->restir_0+(ro_0 + 20U)), *(kernelContext_32->restir_0+(ro_0 + 21U)));
            float3 l2_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 22U)), *(kernelContext_32->restir_0+(ro_0 + 23U)), *(kernelContext_32->restir_0+(ro_0 + 24U)));
            float _S151 = min(*(kernelContext_32->restir_0+(ro_0 + 26U)), _S139);
            float mTotal_1 = mTotal_0 + _S151;
            float3 toX_0 = x2_0 - p_3;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_4, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 930
                _S147 = true;

#line 930
            }
            else
            {

#line 930
                _S147 = dR_0 < 0.0010000000474974513f;

#line 930
            }

#line 930
            bool _S152;

#line 930
            if(_S147)
            {

#line 930
                _S152 = true;

#line 930
            }
            else
            {

#line 930
                _S152 = cosR_0 < 0.0010000000474974513f;

#line 930
            }

#line 930
            bool _S153;

#line 930
            if(_S152)
            {

#line 930
                _S153 = true;

#line 930
            }
            else
            {

#line 930
                _S153 = cosQ_0 < 0.0010000000474974513f;

#line 930
            }

#line 930
            if(_S153)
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
            bool _S154;
            if(jac_0 > 10.0f)
            {

#line 933
                _S154 = true;

#line 933
            }
            else
            {

#line 933
                _S154 = jac_0 < 0.10000000149011612f;

#line 933
            }

#line 933
            if(_S154)
            {

#line 933
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 900
            float3 _S155 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_32);

#line 935
            float3 c_7 = _S155 * l2_0;
            float phat_0 = lum_0(c_7);

#line 936
            bool _S156;
            if(phat_0 <= 0.0f)
            {

#line 937
                _S156 = true;

#line 937
            }
            else
            {

#line 937
                bool _S157 = occluded_0(p_3, wi_1, dR_0 * 0.99900001287460327f, kernelContext_32);

#line 937
                _S156 = _S157;

#line 937
            }

#line 937
            if(_S156)
            {

#line 937
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 900
                continue;
            }

#line 939
            float wgt_0 = phat_0 * *(kernelContext_32->restir_0+(ro_0 + 25U)) * _S151 * jac_0;
            float wsum_1 = wsum_0 + wgt_0;
            float _S158 = Rng_next_0(rng_2);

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
            if((_S158 * wsum_1) < wgt_0)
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
        cSel_0 = _S140;

#line 894
        xSel_0 = _S140;

#line 894
        nSel_0 = _S140;

#line 894
        lSel_0 = _S140;

#line 894
        wsum_0 = 0.0f;

#line 894
        mTotal_0 = 0.0f;

#line 894
    }

#line 951
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_32->restir_0+so_0) = wsum_0;
    *(kernelContext_32->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_32->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_32->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_32->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_32->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_32->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 955
        k_1 = k_1 + 1U;

#line 955
    }

#line 962
    *(kernelContext_32->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 304
uint sampleAlias_0(float device* table_0, uint base_2, uint n_5, float u_2)
{
    float x_4 = u_2 * float(n_5);
    uint _S159 = min(uint(x_4), n_5 - 1U);

    uint _S160 = base_2 + 2U * _S159;

#line 309
    uint _S161;

#line 309
    if((x_4 - float(_S159)) < table_0[_S160])
    {

#line 309
        _S161 = _S159;

#line 309
    }
    else
    {

#line 309
        _S161 = (as_type<uint>((table_0[_S160 + 1U])));

#line 309
    }

#line 309
    return _S161;
}


#line 706
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_4, float3 n_6, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_33)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_33->emitters_0[o_4], kernelContext_33->emitters_0[o_4 + 1U], kernelContext_33->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_33->emitters_0[o_4 + 3U], kernelContext_33->emitters_0[o_4 + 4U], kernelContext_33->emitters_0[o_4 + 5U]);
    float3 c_8 = float3(kernelContext_33->emitters_0[o_4 + 6U], kernelContext_33->emitters_0[o_4 + 7U], kernelContext_33->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_4;
    float d2_0 = dot(toL_0, toL_0);
    float _S162 = sqrt(d2_0);

#line 714
    *dist_0 = _S162;
    float3 _S163 = toL_0 / float3(max(_S162, 9.99999997475242708e-07f)) ;

#line 715
    *wi_2 = _S163;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_8 - a_4)), _S163));
    *cosi_1 = dot(n_6, _S163);
    *g_0 = float3(kernelContext_33->emitters_0[o_4 + 9U], kernelContext_33->emitters_0[o_4 + 10U], kernelContext_33->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_33->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_33->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 721
    bool _S164;

    if((*cosi_1) > 0.0f)
    {

#line 723
        _S164 = cosl_0 > 9.9999997473787516e-06f;

#line 723
    }
    else
    {

#line 723
        _S164 = false;

#line 723
    }

#line 723
    if(_S164)
    {

#line 723
        _S164 = d2_0 > 9.999999960041972e-13f;

#line 723
    }
    else
    {

#line 723
        _S164 = false;

#line 723
    }

#line 723
    if(_S164)
    {

#line 723
        _S164 = ((as_type<uint>((kernelContext_33->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 723
    }
    else
    {

#line 723
        _S164 = false;

#line 723
    }

#line 723
    return _S164;
}


#line 525
float reflectivePdf_0(const Surface_0 thread* s_7, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S165 = woL_3.z;

#line 529
    float _S166 = hh_1.z;

#line 529
    float _S167 = 4.0f * _S165;

    float _S168 = 1.0f - s_7->metallic_0;

#line 531
    float _S169 = 1.0f - s_7->transmission_1;
    float _S170 = wiL_2.z;
    float q_2 = (s_7->metallic_0 + _S168 * (s_7->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_7->eta_1) + _S169 * s_7->fSel_0)) * (G1_0(_S165, s_7->alpha_3) * D_0(_S166, s_7->alpha_3) / _S167) + _S168 * _S169 * (1.0f - s_7->fSel_0) * _S170 / 3.1415927410125732f;

#line 533
    float _S171 = s_7->sheenP_0;

#line 533
    float q_3;
    if((s_7->sheenP_0) > 0.0f)
    {

#line 534
        q_3 = (1.0f - _S171) * q_2 + _S171 * _S170 / 3.1415927410125732f;

#line 534
    }
    else
    {

#line 534
        q_3 = q_2;

#line 534
    }

    if((s_7->coat_0) > 0.0f)
    {

#line 536
        q_3 = (1.0f - s_7->coatP_0) * q_3 + s_7->coatP_0 * (G1_0(_S165, s_7->coatAlpha_0) * D_0(_S166, s_7->coatAlpha_0) / _S167);

#line 536
    }

#line 541
    return q_3;
}


#line 727
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 727
    float _S172 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S173 = plsa_1 * plsa_1;

#line 730
    return _S173 / max(_S173 + _S172 * _S172, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, float3 p_5, float3 n_7, float pHitT_1, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_34)
{

#line 747
    uint selE_0;

#line 747
    float q_4;

#line 747
    float phat_1;

#line 747
    float selPhat_0;

#line 747
    float3 selX_0;

#line 747
    bool _S174;

    uint w_6 = kernelContext_34->params_0[int(0)];
    uint cur_0 = kernelContext_34->params_0[int(6)] & 1U;
    uint _S175 = kernelContext_34->params_0[int(23)];
    float _S176 = float(max(kernelContext_34->params_0[int(38)], 1U));



    float3 _S177 = float3(0.0f) ;

#line 756
    uint selE_1 = 0U;

#line 756
    float selPhat_1 = 0.0f;

#line 756
    float3 selX_1 = _S177;

#line 756
    uint k_2 = 0U;

#line 756
    float mTotal_2 = 0.0f;

#line 756
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 758
        if(k_2 < (max(kernelContext_34->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_34->emitCdf_0, 0U, _S175, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_34->emitters_0[o_5], kernelContext_34->emitters_0[o_5 + 1U], kernelContext_34->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_34->emitters_0[o_5 + 3U], kernelContext_34->emitters_0[o_5 + 4U], kernelContext_34->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_34->emitters_0[o_5 + 6U], kernelContext_34->emitters_0[o_5 + 7U], kernelContext_34->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_34->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 771
            q_4 = kernelContext_34->emitters_0[o_5 + 13U] / area_0;

#line 771
        }
        else
        {

#line 771
            q_4 = 0.0f;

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

        if(q_4 > 0.0f)
        {

#line 775
            bool _S178 = restirLight_0(lo_0, recv_1, x_7, p_5, n_7, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_34);

#line 775
            _S174 = _S178;

#line 775
        }
        else
        {

#line 775
            _S174 = false;

#line 775
        }

#line 775
        if(_S174)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 777
            float3 _S179 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_34);
            float _S180 = lum_0(_S179 * g_1);

#line 778
            float _S181 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 778
            phat_1 = _S180 * _S181;

#line 775
        }
        else
        {

#line 775
            phat_1 = 0.0f;

#line 775
        }

#line 780
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S182 = Rng_next_0(rng_3);

#line 785
            if((_S182 * wsum_3) < wgt_1)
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
    if(kernelContext_34->params_0[int(6)] > 0U)
    {
        uint _S183 = pixel_7 % w_6;

#line 795
        int nx_3 = int(_S183);
        uint _S184 = pixel_7 / w_6;

#line 796
        int ny_3 = int(_S184);
        uint _S185 = kernelContext_34->params_0[int(85)];
        int _S186 = int(kernelContext_34->params_0[int(84)]);

#line 798
        k_2 = 0U;
        for(;;)
        {

#line 799
            if(k_2 < (1U + _S185))
            {
            }
            else
            {

#line 799
                break;
            }

#line 799
            bool _S187;

#line 799
            int ny_4;

#line 799
            int nx_4;



            if(k_2 > 0U)
            {
                float _S188 = Rng_next_0(rng_3);

#line 805
                float _S189 = float(int(2) * _S186 + int(1));

#line 805
                int nx_5 = nx_3 + (int(_S188 * _S189) - _S186);
                float _S190 = Rng_next_0(rng_3);

#line 806
                int ny_5 = ny_3 + (int(_S190 * _S189) - _S186);
                if(nx_5 < int(0))
                {

#line 807
                    _S174 = true;

#line 807
                }
                else
                {

#line 807
                    _S174 = ny_5 < int(0);

#line 807
                }

#line 807
                if(_S174)
                {

#line 807
                    _S187 = true;

#line 807
                }
                else
                {

#line 807
                    _S187 = nx_5 >= int(w_6);

#line 807
                }

#line 807
                bool _S191;

#line 807
                if(_S187)
                {

#line 807
                    _S191 = true;

#line 807
                }
                else
                {

#line 807
                    _S191 = ny_5 >= int(kernelContext_34->params_0[int(1)]);

#line 807
                }

#line 807
                if(_S191)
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
            uint ei_0 = (as_type<uint>((*(kernelContext_34->restir_0+ro_1))));
            if((as_type<uint>((*(kernelContext_34->restir_0+(ro_1 + 14U))))) == 0U)
            {

#line 812
                _S174 = true;

#line 812
            }
            else
            {

#line 812
                _S174 = ei_0 == 0U;

#line 812
            }

#line 812
            if(_S174)
            {

#line 813
                k_2 = k_2 + 1U;

#line 799
                continue;
            }

#line 815
            float3 pp_0 = float3(*(kernelContext_34->restir_0+(ro_1 + 8U)), *(kernelContext_34->restir_0+(ro_1 + 9U)), *(kernelContext_34->restir_0+(ro_1 + 10U)));
            if((dot(float3(*(kernelContext_34->restir_0+(ro_1 + 11U)), *(kernelContext_34->restir_0+(ro_1 + 12U)), *(kernelContext_34->restir_0+(ro_1 + 13U))), n_7)) < 0.89999997615814209f)
            {

#line 816
                _S187 = true;

#line 816
            }
            else
            {

#line 816
                _S187 = (length(pp_0 - p_5)) > (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 816
            }

#line 816
            if(_S187)
            {

#line 817
                k_2 = k_2 + 1U;

#line 799
                continue;
            }

#line 818
            float3 xc_0 = float3(*(kernelContext_34->restir_0+(ro_1 + 1U)), *(kernelContext_34->restir_0+(ro_1 + 2U)), *(kernelContext_34->restir_0+(ro_1 + 3U)));
            float _S192 = min(*(kernelContext_34->restir_0+(ro_1 + 5U)), _S176);
            thread float3 wi_4;

#line 820
            thread float3 g_2;
            thread float dist_2;

#line 821
            thread float cosi_3;

#line 821
            thread float plsa_3;

#line 821
            bool _S193 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_5, n_7, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_34);

            if(_S193)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 825
                float3 _S194 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_34);
                float _S195 = lum_0(_S194 * g_2);

#line 826
                float _S196 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 826
                q_4 = _S195 * _S196;

#line 823
            }
            else
            {

#line 823
                q_4 = 0.0f;

#line 823
            }

#line 828
            float wgt_2 = q_4 * *(kernelContext_34->restir_0+(ro_1 + 4U)) * _S192;
            float mTotal_4 = mTotal_2 + _S192;
            if(wgt_2 > 0.0f)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S197 = Rng_next_0(rng_3);

#line 833
                if((_S197 * wsum_4) < wgt_2)
                {

#line 833
                    selE_0 = ei_0;

#line 833
                    phat_1 = q_4;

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
        _S174 = selPhat_1 > 0.0f;

#line 843
    }
    else
    {

#line 843
        _S174 = false;

#line 843
    }

#line 843
    (&r_4)->valid_0 = _S174;
    (&r_4)->e_1 = selE_1;
    (&r_4)->x_6 = selX_1;
    if(_S174)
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
        bool _S198 = restirLight_0(selE_1 - 1U, recv_1, selX_1, p_5, n_7, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_34);

#line 851
        bool _S199 = occluded_0(p_5, wi_5, dist_3 * 0.99900001287460327f, kernelContext_34);

        (&r_4)->occ_0 = _S199;

#line 848
    }

#line 855
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_34->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_34->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_34->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_34->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S200 = kernelContext_34->restir_0+(co_2 + 4U);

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
    *_S200 = selPhat_1;
    *(kernelContext_34->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 312
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_35)
{
    uint w_7 = kernelContext_35->params_0[int(24)];
    uint h_6 = kernelContext_35->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_35->envMarginal_0, 0U, h_6, u1_0);
    uint i_6 = sampleAlias_0(kernelContext_35->envCond_0, j_4 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_6) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_6) * 3.1415927410125732f;
    float st_0 = sin(theta_0);

#line 320
    float3 _S201 = envTexel_0(i_6, j_4, kernelContext_35);
    *le_0 = _S201;
    float _S202 = lum_0(_S201);

#line 322
    float _S203 = pf_0(26U, kernelContext_35);

#line 322
    *pdf_0 = _S202 * _S203;
    return float3(st_0 * sin(phi_0), cos(theta_0), - st_0 * cos(phi_0));
}


#line 107
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_36)
{

#line 107
    float _S204 = pf_0(45U, kernelContext_36);

#line 107
    float _S205 = pf_0(46U, kernelContext_36);

#line 107
    float _S206 = pf_0(47U, kernelContext_36);

#line 107
    float _S207 = pf_0(48U, kernelContext_36);

#line 107
    return float4(_S204, _S205, _S206, _S207);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_6, KernelContext_0 thread* kernelContext_37)
{

#line 53
    float4 _S208 = nrcBounds_0(kernelContext_37);

#line 53
    return saturate((p_6 - _S208.xyz) * float3(_S208.w) );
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

    float3 s_8 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_8);
    float3 t_3 = s_8 - f_0;
    uint _S209 = k_3 & 1U;

#line 47
    uint _S210 = (k_3 >> 1U) & 1U;

#line 47
    uint _S211 = (k_3 >> 2U) & 1U;
    uint3 c_10 = uint3(f_0) + uint3(_S209, _S210, _S211);

#line 48
    float _S212;
    if(_S209 != 0U)
    {

#line 49
        _S212 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S212 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S213;

#line 49
    if(_S210 != 0U)
    {

#line 49
        _S213 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S213 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S214 = _S212 * _S213;

#line 49
    if(_S211 != 0U)
    {

#line 49
        _S212 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S212 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_8 = _S214 * _S212;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_10, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S215;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S215 = x_8;

#line 55
    }
    else
    {

#line 55
        _S215 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S215;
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
NrcAct_0 nrcForward_0(float3 p_7, float3 n_8, KernelContext_0 thread* kernelContext_38)
{

#line 57
    uint k_4;

#line 57
    float f0_1;

    thread NrcAct_0 a_5;

#line 59
    float3 _S216 = nrcUnit_0(p_7, kernelContext_38);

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
            nrcCorner_0(_S216, l_2, k_4, &slot_2, &w_9);
            float f0_2 = f0_1 + w_9 * *(kernelContext_38->restir_0+slot_2);
            float f1_1 = f1_0 + w_9 * *(kernelContext_38->restir_0+(slot_2 + 1U));

#line 64
            k_4 = k_4 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S217 = 2U * l_2;

#line 72
        (&a_5)->x_9[_S217] = f0_1;
        (&a_5)->x_9[_S217 + 1U] = f1_0;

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
        (&a_5)->x_9[16U + k_4] = n_8[k_4];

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
        float device* _S218 = kernelContext_38->restir_0+(524896U + j_5);

#line 79
        k_4 = 0U;

#line 79
        f0_1 = *_S218;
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
            float s_9 = f0_1 + *(kernelContext_38->restir_0+(524288U + j_5 * 19U + k_4)) * (&a_5)->x_9[k_4];

#line 80
            k_4 = k_4 + 1U;

#line 80
            f0_1 = s_9;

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
        float device* _S219 = kernelContext_38->restir_0+(525952U + j_5);

#line 86
        k_4 = 0U;

#line 86
        f0_1 = *_S219;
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
            float s_10 = f0_1 + *(kernelContext_38->restir_0+(524928U + j_5 * 32U + k_4)) * (&a_5)->a1_0[k_4];

#line 87
            k_4 = k_4 + 1U;

#line 87
            f0_1 = s_10;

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
        float device* _S220 = kernelContext_38->restir_0+(526080U + o_6);

#line 93
        k_4 = 0U;

#line 93
        f0_1 = *_S220;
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
            float s_11 = f0_1 + *(kernelContext_38->restir_0+(525984U + o_6 * 32U + k_4)) * (&a_5)->a2_1[k_4];

#line 94
            k_4 = k_4 + 1U;

#line 94
            f0_1 = s_11;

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

float3 nrcQuery_0(float3 p_8, float3 n_9, KernelContext_0 thread* kernelContext_39)
{

#line 102
    NrcAct_0 _S221 = nrcForward_0(p_8, n_9, kernelContext_39);

#line 102
    return _S221.y_3;
}


#line 193 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_5, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_5 * wo_0.x, alpha_5 * wo_0.y, wo_0.z));
    float _S222 = vh_0.x;

#line 196
    float _S223 = vh_0.y;

#line 196
    float lensq_0 = _S222 * _S222 + _S223 * _S223;

#line 196
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 197
        t1_0 = float3(- _S223, _S222, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_12 = 0.5f * (1.0f + vh_0.z);
    float _S224 = 1.0f - a_6 * a_6;

#line 204
    float b_2 = (1.0f - s_12) * sqrt(_S224) + s_12 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S224 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_5 * nh_0.x, alpha_5 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 145
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 975
bool shadePath_0(PathState_0 thread* st_1, const Hit_0 thread* hq_0, uint depth_4, uint pixel_8, KernelContext_0 thread* kernelContext_40)
{

#line 975
    uint k_5;

#line 975
    int chan_1;

#line 975
    bool alive_0;

#line 975
    bool _S225;

#line 975
    float dist_4;

#line 975
    float vv_0;

#line 975
    float us_0;

#line 975
    float _S226;

#line 975
    float _S227;

#line 975
    float3 wi_6;

#line 975
    float3 li_0;

#line 975
    bool _S228;

#line 975
    bool _S229;

#line 975
    bool chooseEnv_0;

#line 975
    bool _S230;

#line 975
    bool track_0;

#line 975
    float _S231 = pf_0(20U, kernelContext_40);

#line 975
    float _S232 = pf_0(21U, kernelContext_40);

#line 975
    float _S233 = pf_0(22U, kernelContext_40);

    float3 _S234 = float3(_S231, _S232, _S233);
    bool _S235 = kernelContext_40->params_0[int(28)] != 0U;
    uint _S236 = kernelContext_40->params_0[int(5)];
    uint emitterCount_0 = kernelContext_40->params_0[int(23)];
    bool hasEnv_0 = kernelContext_40->params_0[int(24)] > 0U;

#line 981
    float _S237;

    if(hasEnv_0)
    {

#line 983
        if(emitterCount_0 > 0U)
        {

#line 983
            _S237 = 0.5f;

#line 983
        }
        else
        {

#line 983
            _S237 = 1.0f;

#line 983
        }

#line 983
    }
    else
    {

#line 983
        _S237 = 0.0f;

#line 983
    }
    thread Rng_0 rng_4;
    (&rng_4)->state_0 = st_1->rng_0;

#line 985
    uint cls_4 = st_1->cls_0;

#line 985
    float3 dir_2 = st_1->dir_0;

#line 985
    float3 org_2 = st_1->org_0;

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
                alive_0 = depth_4 == 0U;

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
                alive_0 = kernelContext_40->params_0[int(36)] != 0U;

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
                restirClear_0(pixel_8, kernelContext_40);

#line 996
            }


            if(depth_4 == 0U)
            {

#line 999
                alive_0 = kernelContext_40->params_0[int(42)] != 0U;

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
            Parts_add_0(&st_1->parts_0, depth_4, cls_4, thr_1 * _S234, kernelContext_40);



            if(hasEnv_0)
            {

                if(st_1->misPrev_0)
                {
                    if(st_1->restir_1)
                    {

#line 1011
                        alive_0 = depth_4 == 1U;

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
                        _S237 = 1.0f;

#line 1011
                    }

#line 1011
                    float _S238 = envPdf_0(dir_2, kernelContext_40);

#line 1011
                    float pl_0 = _S237 * _S238;
                    float den_0 = st_1->qPrev_0 * st_1->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1013
                        _S237 = st_1->qPrev_0 * st_1->qPrev_0 / den_0;

#line 1013
                    }
                    else
                    {

#line 1013
                        _S237 = 1.0f;

#line 1013
                    }

#line 1013
                    wB_0 = _S237;

#line 1009
                }
                else
                {

#line 1009
                    wB_0 = 1.0f;

#line 1009
                }

#line 1009
                float3 _S239 = envRadiance_0(dir_2, kernelContext_40);

#line 1009
                Parts_add_0(&st_1->parts_0, depth_4, cls_4, thr_1 * _S239 * float3(wB_0) , kernelContext_40);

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
        uint _S240 = hq_0->inst_0;


        uint inst_3 = hq_0->inst_0 * 16U;

#line 1020
        uint _S241 = hq_0->prim_0;
        uint tri_1 = kernelContext_40->instances_0[inst_3 + 1U] + 3U * hq_0->prim_0;
        uint vo_1 = kernelContext_40->instances_0[inst_3];
        uint _S242 = inst_3 + 4U;

#line 1023
        float3 _S243 = vertexPos_0(kernelContext_40->indices_0[tri_1] + vo_1, kernelContext_40);

#line 1023
        float3 _S244 = transformPoint_0(_S242, _S243, kernelContext_40);
        uint _S245 = tri_1 + 1U;

#line 1024
        float3 _S246 = vertexPos_0(kernelContext_40->indices_0[_S245] + vo_1, kernelContext_40);

#line 1024
        float3 _S247 = transformPoint_0(_S242, _S246, kernelContext_40);
        uint _S248 = tri_1 + 2U;

#line 1025
        float3 _S249 = vertexPos_0(kernelContext_40->indices_0[_S248] + vo_1, kernelContext_40);

#line 1025
        float3 _S250 = transformPoint_0(_S242, _S249, kernelContext_40);

        float3 _S251 = _S247 - _S244;

#line 1027
        float3 _S252 = _S250 - _S244;

#line 1027
        float3 _S253 = cross(_S251, _S252);

#line 1027
        float3 nOut_0 = normalize(_S253);
        float3 wo_1 = - dir_2;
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
        float _S254 = hq_0->t_0;

        st_1->pathLen_0 = st_1->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_2 + dir_2 * float3(_S254) ;

#line 1039
        float3 e3_0 = hit_1 - _S244;
        float d11_0 = dot(_S251, _S251);
        float d12_0 = dot(_S251, _S252);
        float d22_0 = dot(_S252, _S252);
        float _S255 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S256 = dot(e3_0, _S251);

#line 1044
        float _S257 = dot(e3_0, _S252);

#line 1044
        float b1_0 = (d22_0 * _S256 - d12_0 * _S257) / _S255;
        float b2_0 = (d11_0 * _S257 - d12_0 * _S256) / _S255;

        if(kernelContext_40->params_0[int(81)] != 0U)
        {

#line 1047
            float _S258 = opacityAt_0(_S240, _S241, float2(b1_0, b2_0), kernelContext_40);


            if(_S258 < 1.0f)
            {

#line 1050
                float _S259 = Rng_next_0(&rng_4);

#line 1050
                alive_0 = _S259 >= _S258;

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
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1050
                chan_1 = chan_2;

#line 1050
                alive_0 = true;


                break;
            }

#line 1047
        }

#line 1057
        float3 p_9 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S260 = depth_4 == 1U;

#line 1058
        if(_S260)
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

            uint _S261 = restirBase_0(pixel_8, kernelContext_40->params_0[int(6)] & 1U);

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
                *(kernelContext_40->restir_0+(_S261 + 16U + k_5)) = hit_1[k_5];
                *(kernelContext_40->restir_0+(_S261 + 19U + k_5)) = ng_0[k_5];

#line 1062
                k_5 = k_5 + 1U;

#line 1062
            }

#line 1067
            *(kernelContext_40->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1058
        }

#line 1072
        float _S262 = 1.0f - b1_0 - b2_0;

#line 1072
        float3 _S263 = vertexNormal_0(kernelContext_40->indices_0[tri_1] + vo_1, kernelContext_40);

#line 1072
        float3 _S264 = float3(_S262)  * _S263;

#line 1072
        float3 _S265 = vertexNormal_0(kernelContext_40->indices_0[_S245] + vo_1, kernelContext_40);

#line 1072
        float3 _S266 = _S264 + float3(b1_0)  * _S265;

#line 1072
        float3 _S267 = vertexNormal_0(kernelContext_40->indices_0[_S248] + vo_1, kernelContext_40);

#line 1072
        float3 nsObj_0 = _S266 + float3(b2_0)  * _S267;

#line 1072
        float3 ns_0;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1074
            float3 _S268 = transformNormal_0(_S242, nsObj_0, kernelContext_40);

            float3 ns_1 = normalize(_S268);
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
        float3 _S269;

#line 1080
        if(outside_1)
        {

#line 1080
            _S269 = ns_0;

#line 1080
        }
        else
        {

#line 1080
            _S269 = - ns_0;

#line 1080
        }

        uint mi_1 = kernelContext_40->instances_0[inst_3 + 2U] * 24U;
        float3 albedo_1 = float3(kernelContext_40->materials_0[mi_1], kernelContext_40->materials_0[mi_1 + 1U], kernelContext_40->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_40->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_40->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_40->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_40->materials_0[mi_1 + 13U]);
        float2 _S270 = float2(1.0f) ;
        float3 _S271 = float3(1.0f) ;

#line 1090
        float3 albedo_2;

#line 1090
        float3 texEmission_0;

#line 1090
        float3 n_10;

#line 1090
        float3 n_11;

#line 1090
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[tri_1] + vo_1)], kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S272 = float2(kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S245] + vo_1)], kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S245] + vo_1) + 1U]) - uv0_1;

#line 1096
            float2 _S273 = float2(kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S248] + vo_1)], kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S248] + vo_1) + 1U]) - uv0_1;

#line 1096
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S272 + float2(b2_0)  * _S273;


            float _S274 = _S272.x;

#line 1099
            float _S275 = _S273.y;

#line 1099
            float _S276 = _S274 * _S275;

#line 1099
            float _S277 = _S272.y;

#line 1099
            float _S278 = _S273.x;

#line 1099
            float uvPerWorld_0 = sqrt(abs(_S276 - _S277 * _S278) / max(length(_S253), 9.99999968265522539e-21f));
            float _S279 = st_1->pathLen_0;

#line 1100
            float _S280 = pf_0(27U, kernelContext_40);

#line 1100
            float footprint_1 = _S279 * _S280 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1101
                float3 _S281 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_40);

#line 1101
                albedo_2 = albedo_1 * _S281;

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
                float3 _S282 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_40);

#line 1103
                texRM_0 = _S282.yz;

#line 1103
            }
            else
            {

#line 1103
                texRM_0 = _S270;

#line 1103
            }

            if(texEm_0 > 0U)
            {

#line 1105
                float3 _S283 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_40);

#line 1105
                texEmission_0 = _S283;

#line 1105
            }
            else
            {

#line 1105
                texEmission_0 = _S271;

#line 1105
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S276 - _S278 * _S277;

#line 1110
                float3 _S284 = float3(det_0) ;
                float3 dPdu_0 = (_S251 * float3(_S275)  - _S252 * float3(_S277) ) / _S284;
                float3 dPdv_0 = (_S252 * float3(_S274)  - _S251 * float3(_S278) ) / _S284;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1114
                    _S225 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1114
                }
                else
                {

#line 1114
                    _S225 = false;

#line 1114
                }

#line 1114
                if(_S225)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1118
                        n_10 = - bt_0;

#line 1118
                    }
                    else
                    {

#line 1118
                        n_10 = bt_0;

#line 1118
                    }

#line 1118
                    float3 _S285 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_40);

                    float3 nt_0 = _S285 * float3(2.0f)  - float3(1.0f) ;
                    uint _S286 = mi_1 + 14U;

#line 1121
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_40->materials_0[_S286]))  * tg_1 + float3((nt_0.y * kernelContext_40->materials_0[_S286]))  * n_10 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1122
                        n_11 = ns_2;

#line 1122
                    }
                    else
                    {

#line 1122
                        n_11 = - ns_2;

#line 1122
                    }

#line 1122
                    n_10 = n_11;

#line 1114
                }
                else
                {

#line 1114
                    n_10 = _S269;

#line 1114
                }

#line 1107
            }
            else
            {

#line 1107
                n_10 = _S269;

#line 1107
            }

#line 1091
        }
        else
        {

#line 1091
            n_10 = _S269;

#line 1091
            texEmission_0 = _S271;

#line 1091
            texRM_0 = _S270;

#line 1091
            albedo_2 = albedo_1;

#line 1091
        }

#line 1128
        float woN_0 = dot(n_10, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1129
            n_11 = normalize(n_10 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1129
        }
        else
        {

#line 1129
            n_11 = n_10;

#line 1129
        }


        float3 _S287 = float3(kernelContext_40->materials_0[mi_1 + 3U], kernelContext_40->materials_0[mi_1 + 4U], kernelContext_40->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_1->prevInst_0) != 0U)
        {

#line 1134
            uint _S288 = emitMask_0(_S240, kernelContext_40);

#line 1134
            uint _S289 = recvMask_0(st_1->prevInst_0 - 1U, kernelContext_40);

#line 1134
            _S225 = (_S288 & _S289) == 0U;

#line 1134
        }
        else
        {

#line 1134
            _S225 = false;

#line 1134
        }

#line 1134
        float3 le_1;

#line 1134
        if(_S225)
        {

#line 1134
            le_1 = float3(0.0f) ;

#line 1134
        }
        else
        {

#line 1134
            le_1 = _S287;

#line 1134
        }

#line 1134
        bool _S290;

#line 1134
        bool _S291;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_40->instances_0[inst_3 + 3U];
            if(st_1->misPrev_0)
            {

#line 1140
                _S290 = eb_0 != 0U;

#line 1140
            }
            else
            {

#line 1140
                _S290 = false;

#line 1140
            }

#line 1140
            if(_S290)
            {
                uint e_2 = (eb_0 - 1U + _S241) * 16U;
                float _S292 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_1->restir_1)
                {

#line 1144
                    _S291 = _S260;

#line 1144
                }
                else
                {

#line 1144
                    _S291 = false;

#line 1144
                }

#line 1144
                if(_S291)
                {

#line 1144
                    wB_0 = 1.0f;

#line 1144
                }
                else
                {

#line 1144
                    wB_0 = 1.0f - _S237;

#line 1144
                }

#line 1144
                float pl_1 = wB_0 * kernelContext_40->emitters_0[e_2 + 13U] * _S254 * _S254 / (kernelContext_40->emitters_0[e_2 + 12U] * _S292);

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
            float3 _S293 = thr_1 * le_1 * float3(wB_0) ;

#line 1147
            Parts_add_0(&st_1->parts_0, depth_4, cls_4, _S293, kernelContext_40);
            if(_S260)
            {

#line 1148
                _S291 = st_1->gi_0;

#line 1148
            }
            else
            {

#line 1148
                _S291 = false;

#line 1148
            }

#line 1148
            if(_S291)
            {


                uint _S294 = restirScratch_0(pixel_8) + 18U;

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
                    float device* _S295 = kernelContext_40->restir_0+(_S294 + k_5);

#line 1154
                    *_S295 = *_S295 + _S293[k_5];

#line 1153
                    k_5 = k_5 + 1U;

#line 1153
                }

#line 1148
            }

#line 1136
        }

#line 1157
        float metallic_1 = kernelContext_40->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_40->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_40->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_40->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_40->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1162
            _S290 = transmission_2 > 0.0f;

#line 1162
        }
        else
        {

#line 1162
            _S290 = false;

#line 1162
        }

#line 1162
        float eta_2;

#line 1162
        float _S296;

#line 1162
        float3 thr_2;

#line 1162
        if(_S290)
        {


            if(chan_2 < int(0))
            {
                float _S297 = Rng_next_0(&rng_4);

#line 1168
                int _S298 = min(int(_S297 * 3.0f), int(2));
                if(_S298 == int(0))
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
                if(_S298 == int(1))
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
                if(_S298 == int(2))
                {

#line 1169
                    _S296 = 1.0f;

#line 1169
                }
                else
                {

#line 1169
                    _S296 = 0.0f;

#line 1169
                }

#line 1169
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S296));

#line 1169
                chan_1 = _S298;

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
        if(_S260)
        {

#line 1175
            _S291 = st_1->gi_0;

#line 1175
        }
        else
        {

#line 1175
            _S291 = false;

#line 1175
        }

#line 1175
        bool _S299;

#line 1175
        if(_S291)
        {

#line 1175
            _S299 = transmission_2 > 0.0f;

#line 1175
        }
        else
        {

#line 1175
            _S299 = false;

#line 1175
        }

#line 1175
        if(_S299)
        {

#line 1176
            *(kernelContext_40->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1175
        }

        float _S300 = max(rough_1 * rough_1, 0.0010000000474974513f);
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
        basis_0(n_11, &T_2, &B_2);
        float _S301 = max(dot(wo_1, n_11), 9.9999997473787516e-05f);

#line 1182
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S301);
        float fSel_1 = fresnelDielectric_0(_S301, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S300;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1194
        bool _S302;
        if(kernelContext_40->params_0[int(29)] != 0U)
        {

#line 1195
            _S302 = transmission_2 > 0.0f;

#line 1195
        }
        else
        {

#line 1195
            _S302 = false;

#line 1195
        }

#line 1195
        bool _S303;

#line 1195
        if(_S302)
        {

#line 1195
            _S303 = rough_1 > 0.0f;

#line 1195
        }
        else
        {

#line 1195
            _S303 = false;

#line 1195
        }

#line 1195
        if(_S303)
        {

#line 1195
            float _S304 = dielectricAlbedo_0(_S301, rough_1, wB_0, outside_1, kernelContext_40);
            (&surf_3)->tComp_0 = 1.0f / max(_S304, 0.10000000149011612f);

#line 1195
        }


        if(outside_1)
        {

#line 1198
            _S296 = kernelContext_40->materials_0[mi_1 + 15U];

#line 1198
        }
        else
        {

#line 1198
            _S296 = 0.0f;

#line 1198
        }

#line 1198
        (&surf_3)->coat_0 = _S296;
        uint _S305 = mi_1 + 16U;

#line 1199
        (&surf_3)->coatAlpha_0 = max(kernelContext_40->materials_0[_S305] * kernelContext_40->materials_0[_S305], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S301, 1.5f);
        (&surf_3)->coatP_0 = _S296 * coatF_0;

#line 1201
        float3 _S306;
        if(outside_1)
        {

#line 1202
            _S306 = float3(kernelContext_40->materials_0[mi_1 + 18U], kernelContext_40->materials_0[mi_1 + 19U], kernelContext_40->materials_0[mi_1 + 20U]);

#line 1202
        }
        else
        {

#line 1202
            _S306 = float3(0.0f) ;

#line 1202
        }

#line 1202
        (&surf_3)->sheenColor_0 = _S306;
        float _S307 = max(_S306.x, max(_S306.y, _S306.z));
        float _S308 = max(kernelContext_40->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S308 * _S308;

#line 1205
        float _S309;
        if(_S307 > 0.0f)
        {

#line 1206
            float _S310 = sheenAlbedo_0(_S301, _S308, kernelContext_40);

#line 1206
            _S309 = _S307 * _S310;

#line 1206
        }
        else
        {

#line 1206
            _S309 = 0.0f;

#line 1206
        }

#line 1206
        (&surf_3)->sheenP_0 = _S309;

#line 1206
        bool _S311;



        if(nrcCompiled_0)
        {

#line 1210
            _S311 = kernelContext_40->params_0[int(44)] != 0U;

#line 1210
        }
        else
        {

#line 1210
            _S311 = false;

#line 1210
        }

#line 1210
        bool _S312;

#line 1210
        if(_S311)
        {

#line 1210
            _S312 = _S260;

#line 1210
        }
        else
        {

#line 1210
            _S312 = false;

#line 1210
        }

#line 1210
        bool _S313;

#line 1210
        if(_S312)
        {

#line 1210
            _S313 = cls_4 == 0U;

#line 1210
        }
        else
        {

#line 1210
            _S313 = false;

#line 1210
        }

#line 1210
        bool _S314;

#line 1210
        if(_S313)
        {

#line 1210
            _S314 = !st_1->gi_0;

#line 1210
        }
        else
        {

#line 1210
            _S314 = false;

#line 1210
        }

#line 1210
        bool _S315;

#line 1210
        if(_S314)
        {

#line 1210
            bool _S316 = nrcFallback_0(pixel_8, kernelContext_40);

#line 1210
            _S315 = !_S316;

#line 1210
        }
        else
        {

#line 1210
            _S315 = false;

#line 1210
        }

#line 1210
        bool _S317;
        if(_S315)
        {

#line 1211
            _S317 = metallic_1 == 0.0f;

#line 1211
        }
        else
        {

#line 1211
            _S317 = false;

#line 1211
        }

#line 1211
        bool _S318;

#line 1211
        if(_S317)
        {

#line 1211
            _S318 = transmission_2 == 0.0f;

#line 1211
        }
        else
        {

#line 1211
            _S318 = false;

#line 1211
        }

#line 1211
        bool _S319;

#line 1211
        if(_S318)
        {

#line 1211
            _S319 = ((&surf_3)->coat_0) == 0.0f;

#line 1211
        }
        else
        {

#line 1211
            _S319 = false;

#line 1211
        }

#line 1211
        bool nrcCut_0;

#line 1211
        if(_S319)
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
            if(k_5 < _S236)
            {
            }
            else
            {

#line 1215
                break;
            }
            uint o_7 = k_5 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_40->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_40->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_40->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_40->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1222
                if(_S235)
                {

#line 1222
                    _S228 = depth_4 == 0U;

#line 1222
                }
                else
                {

#line 1222
                    _S228 = false;

#line 1222
                }

#line 1222
                _S228 = !_S228;

#line 1222
            }
            else
            {

#line 1222
                _S228 = false;

#line 1222
            }

#line 1222
            if(_S228)
            {

#line 1223
                k_5 = k_5 + 1U;

#line 1215
                continue;
            }

#line 1225
            uint _S320 = kernelContext_40->lights_0[o_7 + 14U];

#line 1225
            uint _S321 = recvMask_0(_S240, kernelContext_40);

#line 1225
            if((_S320 & _S321) == 0U)
            {

#line 1226
                k_5 = k_5 + 1U;

#line 1215
                continue;
            }

#line 1230
            if(kernelContext_40->lights_0[o_7] == 1U)
            {

#line 1230
                _S229 = true;

#line 1230
            }
            else
            {

#line 1230
                _S229 = virt_0;

#line 1230
            }

#line 1230
            if(_S229)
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
                float3 toL_1 = vec_0 - p_9;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S322 = o_7 + 15U;

#line 1243
                if(kernelContext_40->lights_0[_S322] != 0U)
                {

#line 1243
                    float _S323 = iesFactor_0(kernelContext_40->lights_0[_S322] - 1U, - wi_7, kernelContext_40);

#line 1243
                    wi_6 = li_1 * float3(_S323) ;

#line 1243
                }
                else
                {

#line 1243
                    wi_6 = li_1;

#line 1243
                }

                if(kernelContext_40->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_40->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_40->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_40->lights_0[o_7 + 12U]))));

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
            float c_11 = dot(n_11, wi_6);
            if(c_11 > 0.0f)
            {

#line 1253
                bool _S324 = occluded_0(p_9, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_40);


                if(_S235)
                {

#line 1256
                    track_0 = depth_4 == 0U;

#line 1256
                }
                else
                {

#line 1256
                    track_0 = false;

#line 1256
                }
                bool _S325 = !_S324;

#line 1257
                if(_S325)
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
                    float3 _S326 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_11);

#line 1259
                    thread Surface_0 _S327 = surf_3;

#line 1259
                    Lobes_0 _S328 = evalLobes_0(&_S327, woL_6, _S326, kernelContext_40);
                    float3 cd_1 = thr_2 * _S328.diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * _S328.specular_1 * li_0;
                    if(_S325)
                    {

#line 1262
                        _S230 = !virt_0;

#line 1262
                    }
                    else
                    {

#line 1262
                        _S230 = false;

#line 1262
                    }

#line 1262
                    if(_S230)
                    {

#line 1262
                        Parts_addLight_0(&st_1->parts_0, depth_4, cls_4, thr_2 * (_S328.diffuse_0 + _S328.specular_1) * li_0, cd_1, cs_1, kernelContext_40);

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
                        if(_S324)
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
                        uint _S329 = kernelContext_40->lights_0[o_7 + 13U];

#line 1269
                        float3 _S330 = float3(c_11) ;

#line 1269
                        float3 _S331 = cd_1 / _S330;

#line 1269
                        float3 _S332 = cs_1 / _S330;

#line 1269
                        if(_S324)
                        {

#line 1269
                            _S226 = 0.0f;

#line 1269
                        }
                        else
                        {

#line 1269
                            _S226 = 1.0f;

#line 1269
                        }

#line 1269
                        if(_S324)
                        {

#line 1269
                            _S227 = 0.0f;

#line 1269
                        }
                        else
                        {

#line 1269
                            _S227 = c_11;

#line 1269
                        }

#line 1269
                        addSlot_0(pixel_8, _S329, _S331, _S332, wi_6, _S226, _S227, kernelContext_40);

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
            _S228 = depth_4 == 0U;

#line 1278
        }
        else
        {

#line 1278
            _S228 = false;

#line 1278
        }

#line 1278
        if(_S228)
        {

#line 1278
            _S229 = kernelContext_40->params_0[int(36)] != 0U;

#line 1278
        }
        else
        {

#line 1278
            _S229 = false;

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
        if(_S229)
        {

#line 1278
            float _S333 = pf_0(3U, kernelContext_40);

            if(_S333 == 0.0f)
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
                _S230 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1280
            }
            else
            {

#line 1280
                _S230 = false;

#line 1280
            }
            if(_S230)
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
                ok_0 = (kernelContext_40->params_0[int(36)] & 1U) != 0U;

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
                refracted_0 = (kernelContext_40->params_0[int(36)] & 2U) != 0U;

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
                track_0 = !_S235;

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
                restirGbuffer_0(pixel_8, p_9, n_11, kernelContext_40);


                if(track_0)
                {

#line 1290
                    thread Surface_0 _S334 = surf_3;

#line 1290
                    restirGIPrepare_0(pixel_8, p_9, n_11, _S254, &_S334, T_2, B_2, woL_6, &rng_4, kernelContext_40);

#line 1290
                }

#line 1287
            }
            else
            {

#line 1287
                restirClear_0(pixel_8, kernelContext_40);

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
            uint _S335 = recvMask_0(_S240, kernelContext_40);

#line 1296
            thread Surface_0 _S336 = surf_3;

#line 1296
            RestirPick_0 _S337 = restirDI_0(pixel_8, _S335, p_9, n_11, _S254, &_S336, T_2, B_2, woL_6, &rng_4, kernelContext_40);


            if(_S337.valid_0)
            {


                uint _S338 = _S337.e_1 - 1U;

#line 1303
                uint _S339 = recvMask_0(_S240, kernelContext_40);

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
                bool _S340 = restirLight_0(_S338, _S339, _S337.x_6, p_9, n_11, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_40);


                bool _S341 = !_S337.occ_0;

#line 1305
                if(_S341)
                {

#line 1305
                    chooseEnv_0 = true;

#line 1305
                }
                else
                {

#line 1305
                    chooseEnv_0 = _S235;

#line 1305
                }

#line 1305
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1307
                    thread Surface_0 _S342 = surf_3;

#line 1307
                    float _S343 = restirMis_0(&_S342, woL_6, wiL_6, plsa_5);

#line 1307
                    thread Surface_0 _S344 = surf_3;

#line 1307
                    Lobes_0 _S345 = evalLobes_0(&_S344, woL_6, wiL_6, kernelContext_40);

#line 1307
                    float3 _S346 = float3((_S343 * _S337.W_0)) ;


                    float3 cd_2 = thr_2 * _S345.diffuse_0 * g_4 * _S346;
                    float3 cs_2 = thr_2 * _S345.specular_1 * g_4 * _S346;
                    if(_S341)
                    {

#line 1312
                        Parts_addLight_0(&st_1->parts_0, depth_4, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_40);

#line 1312
                    }

                    if(_S235)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_1;
                        if(_S337.occ_0)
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
                        float3 _S347 = cd_2 / float3(cosi_5) ;

#line 1319
                        float3 _S348 = cs_2 / float3(cosi_5) ;

#line 1319
                        float3 _S349 = wi_8;

#line 1319
                        if(_S337.occ_0)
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
                        if(_S337.occ_0)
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
                        addSlot_0(pixel_8, 3U, _S347, _S348, _S349, vv_0, us_0, kernelContext_40);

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
            dist_4 = _S237;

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
            _S230 = !chooseEnv_0;

#line 1329
        }
        else
        {

#line 1329
            _S230 = false;

#line 1329
        }

#line 1329
        if(_S230)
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

            uint e_3 = sampleAlias_0(kernelContext_40->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_7 = float3(kernelContext_40->emitters_0[e_3], kernelContext_40->emitters_0[e_3 + 1U], kernelContext_40->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_40->emitters_0[e_3 + 3U], kernelContext_40->emitters_0[e_3 + 4U], kernelContext_40->emitters_0[e_3 + 5U]);
            float3 c_12 = float3(kernelContext_40->emitters_0[e_3 + 6U], kernelContext_40->emitters_0[e_3 + 7U], kernelContext_40->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_7 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_12 * float3((su_1 * ub_1))  - p_9;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_7, c_12 - a_7)), wi_9));
            float cosi_6 = dot(n_11, wi_9);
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
                uint _S350 = (as_type<uint>((kernelContext_40->emitters_0[e_3 + 14U])));

#line 1347
                uint _S351 = recvMask_0(_S240, kernelContext_40);

#line 1347
                refracted_0 = (_S350 & _S351) != 0U;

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
                bool _S352 = occluded_0(p_9, wi_9, dist_7 * 0.99900001287460327f, kernelContext_40);


                if(_S235)
                {

#line 1350
                    track_0 = depth_4 == 0U;

#line 1350
                }
                else
                {

#line 1350
                    track_0 = false;

#line 1350
                }
                bool _S353 = !_S352;

#line 1351
                bool _S354;

#line 1351
                if(_S353)
                {

#line 1351
                    _S354 = true;

#line 1351
                }
                else
                {

#line 1351
                    _S354 = track_0;

#line 1351
                }

#line 1351
                if(_S354)
                {
                    float pl_2 = (1.0f - _S237) * kernelContext_40->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_40->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1354
                    thread Surface_0 _S355 = surf_3;

#line 1354
                    float _S356 = reflectivePdf_0(&_S355, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1356
                        vv_0 = 1.0f;

#line 1356
                    }
                    else
                    {

#line 1356
                        float _S357 = pl_2 * pl_2;

#line 1356
                        vv_0 = _S357 / (_S357 + _S356 * _S356);

#line 1356
                    }
                    float3 le_2 = float3(kernelContext_40->emitters_0[e_3 + 9U], kernelContext_40->emitters_0[e_3 + 10U], kernelContext_40->emitters_0[e_3 + 11U]);

#line 1357
                    thread Surface_0 _S358 = surf_3;

#line 1357
                    Lobes_0 _S359 = evalLobes_0(&_S358, woL_6, wiL_7, kernelContext_40);

#line 1357
                    float3 _S360 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S359.diffuse_0 * le_2 / _S360 * float3(vv_0) ;
                    float3 cs_3 = thr_2 * _S359.specular_1 * le_2 / _S360 * float3(vv_0) ;
                    if(_S353)
                    {

#line 1361
                        thread Surface_0 _S361 = surf_3;

#line 1361
                        float3 _S362 = evalReflective_0(&_S361, woL_6, wiL_7, kernelContext_40);

#line 1361
                        Parts_addLight_0(&st_1->parts_0, depth_4, cls_4, thr_2 * _S362 * le_2 / _S360 * float3(vv_0) , cd_3, cs_3, kernelContext_40);

#line 1361
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_2;
                        if(_S352)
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
                        float3 _S363 = float3(cosi_6) ;
                        float3 _S364 = cd_3 / _S363;

#line 1368
                        float3 _S365 = cs_3 / _S363;

#line 1368
                        if(_S352)
                        {

#line 1368
                            _S226 = 0.0f;

#line 1368
                        }
                        else
                        {

#line 1368
                            _S226 = 1.0f;

#line 1368
                        }

#line 1368
                        if(_S352)
                        {

#line 1368
                            _S227 = 0.0f;

#line 1368
                        }
                        else
                        {

#line 1368
                            _S227 = cosi_6;

#line 1368
                        }

#line 1368
                        addSlot_0(pixel_8, 3U, _S364, _S365, wi_9, _S226, _S227, kernelContext_40);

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
            float3 _S366 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_40);

            float cosi_7 = dot(n_11, _S366);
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
                bool _S367 = occluded_0(p_9, _S366, 1.00000001504746622e+30f, kernelContext_40);


                if(_S235)
                {

#line 1387
                    track_0 = depth_4 == 0U;

#line 1387
                }
                else
                {

#line 1387
                    track_0 = false;

#line 1387
                }
                bool _S368 = !_S367;

#line 1388
                if(_S368)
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
                    float3 wiL_8 = float3(dot(_S366, T_2), dot(_S366, B_2), cosi_7);

#line 1391
                    thread Surface_0 _S369 = surf_3;

#line 1391
                    float _S370 = reflectivePdf_0(&_S369, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1393
                        vv_0 = 1.0f;

#line 1393
                    }
                    else
                    {

#line 1393
                        float _S371 = pl_3 * pl_3;

#line 1393
                        vv_0 = _S371 / (_S371 + _S370 * _S370);

#line 1393
                    }

#line 1393
                    thread Surface_0 _S372 = surf_3;

#line 1393
                    Lobes_0 _S373 = evalLobes_0(&_S372, woL_6, wiL_8, kernelContext_40);

#line 1393
                    float3 _S374 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S373.diffuse_0 * leE_0 / _S374 * float3(vv_0) ;
                    float3 cs_4 = thr_2 * _S373.specular_1 * leE_0 / _S374 * float3(vv_0) ;
                    if(_S368)
                    {

#line 1397
                        thread Surface_0 _S375 = surf_3;

#line 1397
                        float3 _S376 = evalReflective_0(&_S375, woL_6, wiL_8, kernelContext_40);

#line 1397
                        Parts_addLight_0(&st_1->parts_0, depth_4, cls_4, thr_2 * _S376 * leE_0 / _S374 * float3(vv_0) , cd_4, cs_4, kernelContext_40);

#line 1397
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_1->visTotal_0 = st_1->visTotal_0 + vv_3;
                        if(_S367)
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
                        if(kernelContext_40->params_0[int(41)] == 0U)
                        {

#line 1404
                            float3 _S377 = float3(cosi_7) ;
                            float3 _S378 = cd_4 / _S377;

#line 1405
                            float3 _S379 = cs_4 / _S377;

#line 1405
                            if(_S367)
                            {

#line 1405
                                _S226 = 0.0f;

#line 1405
                            }
                            else
                            {

#line 1405
                                _S226 = 1.0f;

#line 1405
                            }

#line 1405
                            if(_S367)
                            {

#line 1405
                                _S227 = 0.0f;

#line 1405
                            }
                            else
                            {

#line 1405
                                _S227 = cosi_7;

#line 1405
                            }

#line 1405
                            addSlot_0(pixel_8, 3U, _S378, _S379, _S366, _S226, _S227, kernelContext_40);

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

            float3 _S380 = thr_2 * albedo_2 * float3((1.0f - fSel_1)) ;

#line 1414
            float3 _S381 = nrcQuery_0(p_9, n_11, kernelContext_40);

#line 1414
            Parts_add_0(&st_1->parts_0, depth_4, cls_4, _S380 * _S381, kernelContext_40);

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
            float _S382 = Rng_next_0(&rng_4);

#line 1430
            vv_0 = _S382;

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
            float _S383 = Rng_next_0(&rng_4);

#line 1431
            us_0 = _S383;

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
            float3 h_7 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_7);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_7 - woL_6;
            float _S384 = wiL_9.z;
            float3 _S385 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S384, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1438
            ok_0 = _S384 > 0.0f;

#line 1438
            lobeCls_0 = 1U;

#line 1438
            refracted_0 = false;

#line 1438
            wi_6 = wiL_9;

#line 1438
            li_0 = _S385;

#line 1432
        }
        else
        {

#line 1440
            if(us_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S386 = wiL_10.z;

#line 1445
                float3 _S387 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S301, _S386, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S386 * (&surf_3)->sheenP_0)) ;

#line 1445
                ok_0 = true;

#line 1445
                lobeCls_0 = 1U;

#line 1445
                refracted_0 = false;

#line 1445
                wi_6 = wiL_10;

#line 1445
                li_0 = _S387;

#line 1440
            }
            else
            {

#line 1447
                if(lobe_0 < metallic_1)
                {
                    float3 h_8 = sampleVndf_0(woL_6, _S300, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_8);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_8 - woL_6;
                    float _S388 = wiL_11.z;

#line 1452
                    bool _S389 = _S388 > 0.0f;
                    float3 _S390 = schlick_0(albedo_2, woh_1);

#line 1453
                    thread Surface_0 _S391 = surf_3;

#line 1453
                    float3 _S392 = multiscatterFactor_0(&_S391, _S301, kernelContext_40);

#line 1453
                    float3 _S393 = _S390 * _S392 * float3(G1_0(max(_S388, 0.0f), _S300)) ;

#line 1453
                    ok_0 = _S389;

#line 1453
                    lobeCls_0 = 1U;

#line 1453
                    refracted_0 = false;

#line 1453
                    wi_6 = wiL_11;

#line 1453
                    li_0 = _S393;

#line 1447
                }
                else
                {

#line 1455
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_9 = sampleVndf_0(woL_6, _S300, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_9);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_9 - woL_6;
                            float _S394 = wiL_12.z;
                            float3 _S395 = float3((G1_0(max(_S394, 0.0f), _S300) * (&surf_3)->tComp_0)) ;

#line 1463
                            ok_0 = _S394 > 0.0f;

#line 1463
                            lobeCls_0 = 1U;

#line 1463
                            refracted_0 = false;

#line 1463
                            wi_6 = wiL_12;

#line 1463
                            li_0 = _S395;

#line 1459
                        }
                        else
                        {

#line 1467
                            float r_7 = 1.0f / eta_2;
                            float k_6 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1468
                            float3 _S396 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S396 + float3((r_7 * woh_2 - sqrt(max(k_6, 0.0f))))  * h_9;
                            float _S397 = wiL_13.z;

#line 1470
                            if(_S397 < 0.0f)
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



                            float3 _S398 = albedo_2 * float3(G1_0(max(- _S397, 0.0f), _S300))  * _S396 * _S396 * float3((&surf_3)->tComp_0) ;

#line 1474
                            lobeCls_0 = 2U;

#line 1474
                            refracted_0 = true;

#line 1474
                            wi_6 = wiL_13;

#line 1474
                            li_0 = _S398;

#line 1459
                        }

#line 1455
                    }
                    else
                    {

#line 1477
                        if(u3_1 < fSel_1)
                        {
                            float3 h_10 = sampleVndf_0(woL_6, _S300, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_10);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_10 - woL_6;
                            float _S399 = wiL_14.z;
                            float3 _S400 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S399, 0.0f), _S300))) ;

#line 1483
                            ok_0 = _S399 > 0.0f;

#line 1483
                            lobeCls_0 = 1U;

#line 1483
                            wi_6 = wiL_14;

#line 1483
                            li_0 = _S400;

#line 1477
                        }
                        else
                        {

#line 1487
                            float3 _S401 = cosineLocal_0(u1_3, u2_3);

#line 1487
                            ok_0 = true;

#line 1487
                            lobeCls_0 = 0U;

#line 1487
                            wi_6 = _S401;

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
        if(depth_4 == 0U)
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
            _S226 = 0.0f;

#line 1496
        }
        else
        {

#line 1496
            thread Surface_0 _S402 = surf_3;

#line 1496
            float _S403 = reflectivePdf_0(&_S402, woL_6, wi_6);

#line 1496
            _S226 = _S403;

#line 1496
        }

#line 1496
        st_1->qPrev_0 = _S226;
        st_1->prevInst_0 = _S240 + 1U;

        float3 dir_3 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_11);

        float side_0 = dot(dir_3, ng_0);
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
            dir_2 = dir_3;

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
            _S227 = 9.9999997473787516e-05f;

#line 1504
        }
        else
        {

#line 1504
            _S227 = -9.9999997473787516e-05f;

#line 1504
        }

#line 1504
        float3 _S404 = hit_1 + ng_0 * float3(_S227) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_4 >= (kernelContext_40->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S405 = Rng_next_0(&rng_4);

#line 1510
            if(_S405 > pr_0)
            {

#line 1510
                org_2 = _S404;

#line 1510
                dir_2 = dir_3;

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
        uint _S406 = once_0 + 1U;

#line 992
        cls_4 = cls_5;

#line 992
        dir_2 = dir_3;

#line 992
        org_2 = _S404;

#line 992
        chan_2 = chan_1;

#line 992
        once_0 = _S406;

#line 992
    }

#line 1515
    st_1->rng_0 = (&rng_4)->state_0;
    st_1->org_0 = org_2;
    st_1->dir_0 = dir_2;
    st_1->thr_0 = thr_1;
    st_1->cls_0 = cls_4;
    st_1->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 1521
        _S225 = st_1->gi_0;

#line 1521
    }
    else
    {

#line 1521
        _S225 = false;

#line 1521
    }

#line 1521
    if(_S225)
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
            *(kernelContext_40->restir_0+(so_1 + 15U + k_5)) = thr_1[k_5];
            *(kernelContext_40->restir_0+(so_1 + 18U + k_5)) = (&st_1->parts_0)->total_0[k_5];

#line 1525
            k_5 = k_5 + 1U;

#line 1525
        }

#line 1530
        *(kernelContext_40->restir_0+(so_1 + 21U)) = st_1->qPrev_0;

#line 1521
    }

#line 1532
    return alive_0;
}


#line 1556
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_41)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_41->params_0[int(6)] & 1U);
    uint so_2 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_41->restir_0+so_2);
    float m_1 = *(kernelContext_41->restir_0+(so_2 + 1U)) + 1.0f;
    float _S407 = *(kernelContext_41->restir_0+(so_2 + 2U));
    float3 _S408 = float3(*(kernelContext_41->restir_0+(so_2 + 3U)), *(kernelContext_41->restir_0+(so_2 + 4U)), *(kernelContext_41->restir_0+(so_2 + 5U)));
    float3 _S409 = float3(*(kernelContext_41->restir_0+(so_2 + 6U)), *(kernelContext_41->restir_0+(so_2 + 7U)), *(kernelContext_41->restir_0+(so_2 + 8U)));
    float3 _S410 = float3(*(kernelContext_41->restir_0+(so_2 + 9U)), *(kernelContext_41->restir_0+(so_2 + 10U)), *(kernelContext_41->restir_0+(so_2 + 11U)));
    float3 _S411 = float3(*(kernelContext_41->restir_0+(so_2 + 12U)), *(kernelContext_41->restir_0+(so_2 + 13U)), *(kernelContext_41->restir_0+(so_2 + 14U)));
    float _S412 = *(kernelContext_41->restir_0+(so_2 + 15U));

#line 1567
    float _S413 = *(kernelContext_41->restir_0+(so_2 + 16U));

#line 1567
    float _S414 = *(kernelContext_41->restir_0+(so_2 + 17U));
    float3 d0_0 = float3(*(kernelContext_41->restir_0+(so_2 + 18U)), *(kernelContext_41->restir_0+(so_2 + 19U)), *(kernelContext_41->restir_0+(so_2 + 20U)));
    float qPrev_1 = *(kernelContext_41->restir_0+(so_2 + 21U));

#line 1569
    bool own_0;
    if((as_type<uint>((*(kernelContext_41->restir_0+(so_2 + 22U))))) != 0U)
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
            (&r_8)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2246822507U + 4660U + kernelContext_41->params_0[int(43)] * 1759714724U)));
            float _S415 = Rng_next_0(&r_8);

#line 1583
            if((_S415 * wsum_7) < wOwn_0)
            {


                float3 _S416 = float3(*(kernelContext_41->restir_0+(co_3 + 16U)), *(kernelContext_41->restir_0+(co_3 + 17U)), *(kernelContext_41->restir_0+(co_3 + 18U)));
                float3 _S417 = float3(*(kernelContext_41->restir_0+(co_3 + 19U)), *(kernelContext_41->restir_0+(co_3 + 20U)), *(kernelContext_41->restir_0+(co_3 + 21U)));
                if(_S412 > 9.99999997475242708e-07f)
                {

#line 1589
                    pSel_2 = giTotal_0.x / _S412;

#line 1589
                }
                else
                {

#line 1589
                    pSel_2 = 0.0f;

#line 1589
                }

#line 1589
                if(_S413 > 9.99999997475242708e-07f)
                {

#line 1589
                    wsum_6 = giTotal_0.y / _S413;

#line 1589
                }
                else
                {

#line 1589
                    wsum_6 = 0.0f;

#line 1589
                }

#line 1589
                if(_S414 > 9.99999997475242708e-07f)
                {

#line 1589
                    W_1 = giTotal_0.z / _S414;

#line 1589
                }
                else
                {

#line 1589
                    W_1 = 0.0f;

#line 1589
                }

#line 1589
                float3 _S418 = float3(pSel_2, wsum_6, W_1);

#line 1589
                pSel_2 = pOwn_0;

#line 1589
                cSel_2 = cOwn_0;

#line 1589
                xSel_2 = _S416;

#line 1589
                nSel_2 = _S417;

#line 1589
                lSel_2 = _S418;

#line 1583
            }
            else
            {

#line 1583
                pSel_2 = _S407;

#line 1583
                cSel_2 = _S408;

#line 1583
                xSel_2 = _S409;

#line 1583
                nSel_2 = _S410;

#line 1583
                lSel_2 = _S411;

#line 1583
            }

#line 1583
            wsum_6 = wsum_7;

#line 1577
        }
        else
        {

#line 1577
            pSel_2 = _S407;

#line 1577
            cSel_2 = _S408;

#line 1577
            xSel_2 = _S409;

#line 1577
            nSel_2 = _S410;

#line 1577
            lSel_2 = _S411;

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
        pSel_2 = _S407;

#line 1594
        cSel_2 = _S408;

#line 1594
        xSel_2 = _S409;

#line 1594
        nSel_2 = _S410;

#line 1594
        lSel_2 = _S411;

#line 1594
        wsum_6 = wsum_5;

#line 1594
        result_0 = result_1;

#line 1573
    }

#line 1595
    bool _S419 = pSel_2 > 0.0f;

#line 1595
    if(_S419)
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
        *(kernelContext_41->restir_0+(co_3 + 16U + k_7)) = xSel_2[k_7];
        *(kernelContext_41->restir_0+(co_3 + 19U + k_7)) = nSel_2[k_7];
        *(kernelContext_41->restir_0+(co_3 + 22U + k_7)) = lSel_2[k_7];

#line 1597
        k_7 = k_7 + 1U;

#line 1597
    }

#line 1603
    *(kernelContext_41->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_41->restir_0+(co_3 + 26U)) = m_1;
    float device* _S420 = kernelContext_41->restir_0+(co_3 + 27U);

#line 1605
    if(_S419)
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
    *_S420 = (as_type<float>((k_7)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_2, uint pixel_10, KernelContext_0 thread* kernelContext_42)
{

#line 1610
    Parts_0 _S421 = st_2->parts_0;

#line 1610
    float _S422 = st_2->visLit_0;

#line 1610
    float _S423 = st_2->visTotal_0;

#line 1610
    float3 _S424 = (&st_2->parts_0)->total_0;

#line 1610
    float3 radiance_0;

#line 1616
    if(st_2->gi_0)
    {


        if((st_2->chan_0) >= int(0))
        {

#line 1621
            *(kernelContext_42->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1620
        }

#line 1620
        float3 _S425 = giFinish_0(_S424, pixel_10, kernelContext_42);

#line 1620
        radiance_0 = _S425;

#line 1616
    }
    else
    {

#line 1616
        radiance_0 = _S424;

#line 1616
    }

#line 1616
    bool _S426;

#line 1624
    if(any(isnan(radiance_0)))
    {

#line 1624
        _S426 = true;

#line 1624
    }
    else
    {

#line 1624
        _S426 = any(isinf(radiance_0));

#line 1624
    }

#line 1624
    Parts_0 parts_1;

#line 1624
    float visLit_1;

#line 1624
    float visTotal_1;

#line 1624
    if(_S426)
    {
        float3 _S427 = float3(0.0f) ;

#line 1626
        radiance_0 = _S427;

#line 1626
        (&parts_1)->total_0 = _S427;

#line 1626
        (&parts_1)->directDiffuse_0 = _S427;

#line 1626
        (&parts_1)->indirectDiffuse_0 = _S427;

#line 1626
        (&parts_1)->specular_0 = _S427;

#line 1626
        (&parts_1)->transmission_0 = _S427;

#line 1626
        (&parts_1)->emission_0 = _S427;

#line 1626
        visLit_1 = 0.0f;

#line 1626
        visTotal_1 = 0.0f;

#line 1624
    }
    else
    {

#line 1624
        parts_1 = _S421;

#line 1624
        visLit_1 = _S422;

#line 1624
        visTotal_1 = _S423;

#line 1624
    }

#line 1632
    uint o_8 = 3U * pixel_10;
    float device* _S428 = kernelContext_42->accum_0+o_8;

#line 1633
    *_S428 = *_S428 + radiance_0.x;
    uint _S429 = o_8 + 1U;

#line 1634
    float device* _S430 = kernelContext_42->accum_0+_S429;

#line 1634
    *_S430 = *_S430 + radiance_0.y;
    uint _S431 = o_8 + 2U;

#line 1635
    float device* _S432 = kernelContext_42->accum_0+_S431;

#line 1635
    *_S432 = *_S432 + radiance_0.z;
    if(kernelContext_42->params_0[int(32)] != 0U)
    {
        float l_3 = lum_0(radiance_0);
        float device* _S433 = kernelContext_42->pixelStats_0+o_8;

#line 1639
        *_S433 = *_S433 + 1.0f;
        float device* _S434 = kernelContext_42->pixelStats_0+_S429;

#line 1640
        *_S434 = *_S434 + l_3;
        float device* _S435 = kernelContext_42->pixelStats_0+_S431;

#line 1641
        *_S435 = *_S435 + l_3 * l_3;

#line 1636
    }

#line 1644
    if(kernelContext_42->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S436 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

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
            uint _S437 = lo_1 + 3U * k_8;

#line 1650
            float device* _S438 = kernelContext_42->lighting_0+_S437;

#line 1650
            *_S438 = *_S438 + _S436[k_8].x;
            float device* _S439 = kernelContext_42->lighting_0+(_S437 + 1U);

#line 1651
            *_S439 = *_S439 + _S436[k_8].y;
            float device* _S440 = kernelContext_42->lighting_0+(_S437 + 2U);

#line 1652
            *_S440 = *_S440 + _S436[k_8].z;

#line 1648
            k_8 = k_8 + 1U;

#line 1648
        }

#line 1654
        float device* _S441 = kernelContext_42->lighting_0+(lo_1 + 15U);

#line 1654
        *_S441 = *_S441 + visLit_1;
        float device* _S442 = kernelContext_42->lighting_0+(lo_1 + 16U);

#line 1655
        *_S442 = *_S442 + visTotal_1;

#line 1644
    }

#line 1657
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* accum_1 [[buffer(8)]])
{

#line 9
    thread KernelContext_0 kernelContext_43;

#line 9
    (&kernelContext_43)->params_0 = params_1;

#line 9
    (&kernelContext_43)->pixelStats_0 = pixelStats_1;

#line 9
    (&kernelContext_43)->scene_0 = scene_1;

#line 9
    (&kernelContext_43)->restir_0 = restir_2;

#line 9
    (&kernelContext_43)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_43)->instances_0 = instances_1;

#line 9
    (&kernelContext_43)->indices_0 = indices_1;

#line 9
    (&kernelContext_43)->positions_0 = positions_1;

#line 9
    (&kernelContext_43)->materials_0 = materials_1;

#line 9
    (&kernelContext_43)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_43)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_43)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_43)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_43)->lights_0 = lights_1;

#line 9
    (&kernelContext_43)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_43)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_43)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_43)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_43)->envCond_0 = envCond_1;

#line 9
    (&kernelContext_43)->accum_0 = accum_1;

    uint _S443 = tid_0.x;

#line 11
    bool _S444;

#line 11
    if(_S443 >= params_1[int(0)])
    {

#line 11
        _S444 = true;

#line 11
    }
    else
    {

#line 11
        _S444 = (tid_0.y) >= ((&kernelContext_43)->params_0)[int(1)];

#line 11
    }

#line 11
    if(_S444)
    {

#line 12
        return;
    }

#line 13
    uint _S445 = tid_0.y;

#line 13
    uint _S446 = _S445 * (&kernelContext_43)->params_0[int(0)] + _S443;

#line 13
    uint k_9 = 0U;
    for(;;)
    {

#line 14
        if(k_9 < ((&kernelContext_43)->params_0)[int(35)])
        {
        }
        else
        {

#line 14
            break;
        }
        if((&kernelContext_43)->params_0[int(32)] != 0U)
        {

#line 16
            bool _S447 = pixelActive_0(_S446, &kernelContext_43);

#line 16
            _S444 = !_S447;

#line 16
        }
        else
        {

#line 16
            _S444 = false;

#line 16
        }

#line 16
        if(_S444)
        {

#line 17
            return;
        }

#line 17
        PathState_0 _S448 = generatePathFor_0(_S443, _S445, (&kernelContext_43)->params_0[int(6)] + k_9, &kernelContext_43);
        thread PathState_0 st_3 = _S448;

#line 18
        uint depth_5 = 0U;
        for(;;)
        {

#line 19
            if(depth_5 < ((&kernelContext_43)->params_0)[int(7)])
            {
            }
            else
            {

#line 19
                break;
            }

#line 19
            Hit_0 _S449 = traceClosest_0((&st_3)->org_0, (&st_3)->dir_0, &kernelContext_43);

#line 19
            thread Hit_0 _S450 = _S449;

#line 19
            bool _S451 = shadePath_0(&st_3, &_S450, depth_5, _S446, &kernelContext_43);

            if(!_S451)
            {

#line 22
                break;
            }

#line 19
            depth_5 = depth_5 + 1U;

#line 19
        }

#line 19
        thread PathState_0 _S452 = st_3;

#line 19
        finishPath_0(&_S452, _S446, &kernelContext_43);

#line 14
        k_9 = k_9 + 1U;

#line 14
    }

#line 26
    return;
}

