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
    uint device* lights_0;
    float device* vnormals_0;
    float device* emitters_0;
    float device* lighting_0;
    float device* emitCdf_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* accum_0;
};


#line 97
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 97
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 2107
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S1 = 3U * p_0;

#line 2109
    float device* _S2 = kernelContext_1->pixelStats_0+_S1;

#line 2109
    float n_0 = *_S2;
    if((*_S2) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2111
        return true;
    }

#line 2112
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S1 + 1U)) / n_0;

    float _S3 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S1 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2114
    float _S4 = pf_0(33U, kernelContext_1);

#line 2114
    return _S3 > (_S4 * max(mean_0, 0.05000000074505806f));
}


#line 80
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


#line 90
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S5 = pcg_0(this_0->state_0);

#line 92
    this_0->state_0 = _S5;
    return float(_S5 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 646
    float _S6 = pf_0(2U, kernelContext_2);

    float _S7 = float(w_1);

#line 648
    float _S8 = float(h_0);

#line 648
    float aspect_0 = _S7 / _S8;
    float _S9 = float(px_0);

#line 649
    float _S10 = Rng_next_0(&rng_1);

#line 649
    float _S11 = 2.0f * (_S9 + _S10) / _S7 - 1.0f;

#line 649
    float _S12 = pf_0(39U, kernelContext_2);

#line 649
    float u_0 = (_S11 + _S12) * aspect_0 * _S6;
    float _S13 = float(py_0);

#line 650
    float _S14 = Rng_next_0(&rng_1);

#line 650
    float _S15 = 1.0f - 2.0f * (_S13 + _S14) / _S8;

#line 650
    float _S16 = pf_0(40U, kernelContext_2);
    float3 _S17 = float3(u_0, (_S15 + _S16) * _S6, -1.0f);

#line 651
    float _S18 = pf_0(4U, kernelContext_2);

#line 651
    float3 focal_0 = _S17 * float3(_S18) ;

#line 651
    float _S19 = pf_0(3U, kernelContext_2);
    float _S20 = Rng_next_0(&rng_1);

#line 652
    float lensR_0 = _S19 * sqrt(_S20);
    float _S21 = Rng_next_0(&rng_1);

#line 653
    float lensA_0 = 6.2831854820251465f * _S21;
    float _S22 = lensR_0 * cos(lensA_0);

#line 654
    float _S23 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S22, _S23, 0.0f));
    thread PathState_0 s_1;

#line 656
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 660
        float st_0 = _S25 * _S24;

#line 660
        float _S26 = pf_0(9U, kernelContext_2);

#line 660
        float _S27 = pf_0(13U, kernelContext_2);

#line 660
        float _S28 = pf_0(17U, kernelContext_2);

#line 667
        float3 _S29 = float3(_S26, _S27, _S28);

#line 667
        float _S30 = pf_0(87U, kernelContext_2);

#line 667
        float _S31 = pf_0(91U, kernelContext_2);

#line 667
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 666
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 666
        float _S34 = pf_0(10U, kernelContext_2);

#line 666
        float _S35 = pf_0(14U, kernelContext_2);

#line 666
        float _S36 = pf_0(18U, kernelContext_2);

#line 672
        float3 _S37 = float3(_S34, _S35, _S36);

#line 672
        float _S38 = pf_0(88U, kernelContext_2);

#line 672
        float _S39 = pf_0(92U, kernelContext_2);

#line 672
        float _S40 = pf_0(96U, kernelContext_2);

#line 671
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 671
        float _S41 = pf_0(11U, kernelContext_2);

#line 671
        float _S42 = pf_0(15U, kernelContext_2);

#line 671
        float _S43 = pf_0(19U, kernelContext_2);

#line 677
        float3 _S44 = float3(_S41, _S42, _S43);

#line 677
        float _S45 = pf_0(89U, kernelContext_2);

#line 677
        float _S46 = pf_0(93U, kernelContext_2);

#line 677
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S22)  + cy_1 * float3(_S23)  + cz_1 * float3(0.0f)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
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
            uint _S48 = 4U * r_0;

#line 691
            uint _S49 = 8U + _S48;

#line 691
            uint _S50 = 9U + _S48;

#line 691
            uint _S51 = 10U + _S48;

#line 691
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * _S22 + (as_type<float>((kernelContext_2->params_0[_S50]))) * _S23 + (as_type<float>((kernelContext_2->params_0[_S51]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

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
    float3 _S52 = float3(0.0f) ;

#line 708
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 708
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 708
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 708
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 708
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 708
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 631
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


#line 712 "shaders/include/pt_core.slang"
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

#line 721
        bool _S53 = ((&q_0)->next());

#line 721
        if(_S53)
        {
        }
        else
        {

#line 721
            break;
        }

#line 721
    }
    thread Hit_0 h_1;
    uint _S54 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 723
    bool _S55 = _S54 == 1U;

#line 723
    (&h_1)->hit_0 = _S55;

#line 723
    uint _S56;
    if(_S55)
    {

#line 724
        uint _S57 = ((&q_0)->get_committed_instance_id());

#line 724
        _S56 = _S57;

#line 724
    }
    else
    {

#line 724
        _S56 = 0U;

#line 724
    }

#line 724
    (&h_1)->inst_0 = _S56;
    if((&h_1)->hit_0)
    {

#line 725
        uint _S58 = ((&q_0)->get_committed_primitive_id());

#line 725
        _S56 = _S58;

#line 725
    }
    else
    {

#line 725
        _S56 = 0U;

#line 725
    }

#line 725
    (&h_1)->prim_0 = _S56;

#line 725
    float _S59;
    if((&h_1)->hit_0)
    {

#line 726
        float _S60 = ((&q_0)->get_committed_distance());

#line 726
        _S59 = _S60;

#line 726
    }
    else
    {

#line 726
        _S59 = 0.0f;

#line 726
    }

#line 726
    (&h_1)->t_0 = _S59;
    return h_1;
}


#line 58
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 953
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 953
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1340
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_4)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_4->params_0[int(6)] & 1U);
    float _S61 = (as_type<float>((0U)));

#line 1343
    *(kernelContext_4->restir_0+(co_0 + 14U)) = _S61;
    *(kernelContext_4->restir_0+(co_0 + 27U)) = _S61;
    return;
}


#line 99
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_5)
{
    float limit_0 = (as_type<float>((kernelContext_5->params_0[int(83)])));

#line 101
    bool _S62;
    if(depth_0 > 0U)
    {

#line 102
        _S62 = limit_0 > 0.0f;

#line 102
    }
    else
    {

#line 102
        _S62 = false;

#line 102
    }

#line 102
    float3 _S63;

#line 102
    if(_S62)
    {
        float _S64 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S64 > limit_0)
        {

#line 105
            _S63 = c_0 * float3((limit_0 / _S64)) ;

#line 105
        }
        else
        {

#line 105
            _S63 = c_0;

#line 105
        }

#line 102
    }
    else
    {

#line 102
        _S63 = c_0;

#line 102
    }

#line 108
    return _S63;
}


#line 517
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_1, float3 c_1)
{
    if(depth_1 == 0U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_6)
{

#line 493
    float3 _S65 = clampIndirect_0(depth_2, c_2, kernelContext_6);


    this_2->total_0 = this_2->total_0 + _S65;
    Parts_file_0(this_2, depth_2, cls_2, _S65);
    return;
}


#line 285
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_7)
{
    uint w_2 = kernelContext_7->params_0[int(24)];
    uint h_2 = kernelContext_7->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_2)), h_2 - 1U);
    return;
}


#line 278
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_8)
{
    uint o_0 = 3U * (j_1 * kernelContext_8->params_0[int(24)] + i_2);
    return float3(kernelContext_8->envPixels_0[o_0], kernelContext_8->envPixels_0[o_0 + 1U], kernelContext_8->envPixels_0[o_0 + 2U]);
}


#line 218
float lum_0(float3 c_3)
{

#line 218
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 304
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint i_3;

#line 306
    thread uint j_2;

#line 306
    envCoords_0(d_1, &i_3, &j_2, kernelContext_9);

#line 306
    float3 _S66 = envTexel_0(i_3, j_2, kernelContext_9);

    float _S67 = lum_0(_S66);

#line 308
    float _S68 = pf_0(26U, kernelContext_9);

#line 308
    return _S67 * _S68;
}


#line 295
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_10)
{
    thread uint i_4;

#line 297
    thread uint j_3;

#line 297
    envCoords_0(d_2, &i_4, &j_3, kernelContext_10);

#line 297
    float3 _S69 = envTexel_0(i_4, j_3, kernelContext_10);

    return _S69;
}


#line 125
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_11)
{

#line 125
    uint _S70 = 3U * v_2;

#line 125
    return float3(kernelContext_11->positions_0[_S70], kernelContext_11->positions_0[_S70 + 1U], kernelContext_11->positions_0[_S70 + 2U]);
}


#line 127
float3 transformPoint_0(uint base_0, float3 p_1, KernelContext_0 thread* kernelContext_12)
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
        r_1[row_0] = (as_type<float>((kernelContext_12->instances_0[o_1]))) * p_1.x + (as_type<float>((kernelContext_12->instances_0[o_1 + 1U]))) * p_1.y + (as_type<float>((kernelContext_12->instances_0[o_1 + 2U]))) * p_1.z + (as_type<float>((kernelContext_12->instances_0[o_1 + 3U])));

#line 130
        row_0 = row_0 + 1U;

#line 130
    }

#line 135
    return r_1;
}


#line 335
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_13)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_13->texInfo_0[ti_0 + 1U], kernelContext_13->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_13->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_13->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_13->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 553
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_0, KernelContext_0 thread* kernelContext_14)
{
    uint _S71 = instIdx_0 * 16U;

#line 555
    uint mi_0 = kernelContext_14->instances_0[_S71 + 2U] * 32U;
    float op_0 = kernelContext_14->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_14->materials_0[mi_0 + 23U]);

#line 557
    bool _S72;
    if(tex_1 > 0U)
    {

#line 558
        _S72 = op_0 > 0.0f;

#line 558
    }
    else
    {

#line 558
        _S72 = false;

#line 558
    }

#line 558
    float op_1;

#line 558
    if(_S72)
    {
        uint tri_0 = kernelContext_14->instances_0[_S71 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_14->instances_0[_S71];
        float2 uv0_0 = float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0) + 1U]);
        uint _S73 = tri_0 + 1U;
        uint _S74 = tri_0 + 2U;

#line 564
        float3 _S75 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_14);

#line 564
        op_1 = op_0 * _S75.x;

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

#line 572
bool occluded_0(float3 o_2, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_15)
{
    bool _S76 = kernelContext_15->params_0[int(81)] == 0U;

#line 574
    uint layer_0 = 0U;

#line 574
    float3 _S77 = o_2;

#line 574
    float _S78 = tmax_0;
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
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S77;
        (&ray_1)->Direction_0 = d_3;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S78;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_15->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 584
            bool _S79 = ((&q_1)->next());

#line 584
            if(_S79)
            {
            }
            else
            {

#line 584
                break;
            }

#line 584
        }
        uint _S80 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 585
        if(_S80 != 1U)
        {

#line 586
            return false;
        }

#line 587
        if(_S76)
        {

#line 588
            return true;
        }

#line 589
        uint _S81 = ((&q_1)->get_committed_instance_id());

#line 589
        uint _S82 = ((&q_1)->get_committed_primitive_id());

#line 589
        float2 _S83 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 589
        float _S84 = opacityAt_0(_S81, _S82, _S83, kernelContext_15);
        if(_S84 >= 1.0f)
        {

#line 591
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S77.x))) * 73856093U) ^ ((as_type<uint>((_S77.y))) * 19349663U)) ^ ((as_type<uint>((_S77.z))) * 83492791U)) ^ ((as_type<uint>((d_3.x))) * 2654435761U)) ^ ((as_type<uint>((d_3.y))) * 40503U)) ^ ((as_type<uint>((d_3.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S84)
        {

#line 600
            return true;
        }

#line 601
        float _S85 = ((&q_1)->get_committed_distance());

#line 601
        float adv_0 = _S85 + 9.9999997473787516e-05f;
        float3 _S86 = _S77 + d_3 * float3(adv_0) ;
        float _S87 = _S78 - adv_0;
        if(_S87 <= 0.0f)
        {

#line 605
            return false;
        }

#line 575
        layer_0 = layer_0 + 1U;

#line 575
        _S77 = _S86;

#line 575
        _S78 = _S87;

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
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_16)
{

#line 150
    uint _S88 = 3U * v_3;

#line 150
    return float3(kernelContext_16->vnormals_0[_S88], kernelContext_16->vnormals_0[_S88 + 1U], kernelContext_16->vnormals_0[_S88 + 2U]);
}


#line 140
float3 transformNormal_0(uint base_1, float3 n_1, KernelContext_0 thread* kernelContext_17)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 145
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 146
        s_2 = -1.0f;

#line 146
    }
    else
    {

#line 146
        s_2 = 1.0f;

#line 146
    }
    return float3(s_2)  * float3(dot(c0_0, n_1), dot(cross(r2_0, r0_0), n_1), dot(cross(r0_0, r1_0), n_1));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_4, float3 n_2)
{
    float l_0 = dot(n_2, n_2);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S89 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_4, _S89), 0.0f))  * _S89;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S90 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S91 = float3(b1_0) ;

#line 20
    float3 _S92 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S90 * n0_0 + _S91 * n1_0 + _S92 * n2_0, ng_0)) < 0.0f)
    {

#line 24
        s_3 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_3 = 1.0f;

#line 24
    }
    return p_2 + _S90 * terminatorLift_0(p_2 - p0_0, float3(s_3)  * n0_0) + _S91 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S92 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 232 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_18)
{

#line 232
    return kernelContext_18->lights_0[kernelContext_18->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 231
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_19)
{

#line 231
    return kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
}


#line 192
void basis_0(float3 n_3, float3 thread* t_1, float3 thread* b_0)
{

#line 192
    float3 a_0;

    if((abs(n_3.x)) > 0.89999997615814209f)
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
    float3 _S93 = normalize(cross(n_3, a_0));

#line 195
    *b_0 = _S93;
    *t_1 = cross(_S93, n_3);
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
    float _S94 = eta_0 * cost_0;

#line 187
    float rs_0 = (cosi_0 - _S94) / (cosi_0 + _S94);
    float _S95 = eta_0 * cosi_0;

#line 188
    float rp_0 = (_S95 - cost_0) / (_S95 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 229
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_20)
{

#line 229
    return (as_type<float>((kernelContext_20->lights_0[kernelContext_20->params_0[int(5)] * 16U + i_5])));
}


#line 397
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_21)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S96 = min(uint(x_1), 14U);
    uint _S97 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S98 = x_1 - float(_S96);
    float _S99 = y_0 - float(_S97);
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
    uint _S100 = k_0 * 16U * 16U;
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

        uint _S101 = 1280U + (_S100 + ((z0_0 + k_0) * 16U + _S97) * 16U + _S96);

#line 413
        float _S102 = albedoAt_0(_S101, kernelContext_21);

#line 413
        float _S103 = albedoAt_0(_S101 + 1U, kernelContext_21);

#line 413
        float a_1 = mix(_S102, _S103, _S98);
        uint _S104 = _S101 + 16U;

#line 414
        float _S105 = albedoAt_0(_S104, kernelContext_21);

#line 414
        float _S106 = albedoAt_0(_S104 + 1U, kernelContext_21);
        c_4[k_0] = mix(a_1, mix(_S105, _S106, _S98), _S99);

#line 410
        k_0 = k_0 + 1U;

#line 410
    }

#line 417
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_22)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S107 = min(uint(x_2), 14U);
    uint _S108 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S107);
    float fy_0 = y_1 - float(_S108);
    uint _S109 = 1024U + _S108 * 16U + _S107;

#line 429
    float _S110 = albedoAt_0(_S109, kernelContext_22);

#line 429
    float _S111 = albedoAt_0(_S109 + 1U, kernelContext_22);

#line 429
    float a_2 = mix(_S110, _S111, fx_0);
    uint _S112 = 1024U + (_S108 + 1U) * 16U + _S107;

#line 430
    float _S113 = albedoAt_0(_S112, kernelContext_22);

#line 430
    float _S114 = albedoAt_0(_S112 + 1U, kernelContext_22);
    return mix(a_2, mix(_S113, _S114, fx_0), fy_0);
}


#line 152
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 730
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_23)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_23->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_23->instances_0[inst_3];
    uint _S115 = inst_3 + 4U;

#line 735
    float3 _S116 = vertexPos_0(kernelContext_23->indices_0[tri_1] + vo_1, kernelContext_23);

#line 735
    float3 _S117 = transformPoint_0(_S115, _S116, kernelContext_23);

#line 735
    float3 _S118 = vertexPos_0(kernelContext_23->indices_0[tri_1 + 1U] + vo_1, kernelContext_23);

#line 735
    float3 _S119 = transformPoint_0(_S115, _S118, kernelContext_23);

#line 735
    float3 _S120 = vertexPos_0(kernelContext_23->indices_0[tri_1 + 2U] + vo_1, kernelContext_23);

#line 735
    float3 _S121 = transformPoint_0(_S115, _S120, kernelContext_23);


    float3 c_5 = cross(_S119 - _S117, _S121 - _S117);
    float l2_0 = dot(c_5, c_5);

#line 739
    float3 _S122;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 740
        _S122 = c_5 * float3(rsqrt(l2_0)) ;

#line 740
    }
    else
    {

#line 740
        _S122 = float3(0.0f, 1.0f, 0.0f);

#line 740
    }

#line 740
    return _S122;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_24)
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
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_24->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 774
            bool _S123 = ((&q_2)->next());

#line 774
            if(_S123)
            {
            }
            else
            {

#line 774
                break;
            }

#line 774
        }
        uint _S124 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 775
        if(_S124 != 1U)
        {

#line 776
            return false;
        }

#line 777
        float dt_0 = ((&q_2)->get_committed_distance());
        uint _S125 = ((&q_2)->get_committed_instance_id());

#line 778
        if(_S125 == targetInst_0)
        {
            uint prim_2 = ((&q_2)->get_committed_primitive_id());

#line 780
            float3 _S126 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_24);

            if((dot(rd_0, _S126)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S126;
                *exitPrim_0 = prim_2;
                float2 _S127 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 787
                *exitBary_0 = _S127;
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



float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_25)
{
    uint inst_4 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_25->instances_0[inst_4 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_25->instances_0[inst_4];
    uint i0_0 = kernelContext_25->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_25->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_25->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 808
    float3 _S128 = vertexNormal_0(i0_0, kernelContext_25);
    float3 _S129 = float3(b0_0)  * _S128;

#line 809
    float3 _S130 = vertexNormal_0(i1_0, kernelContext_25);

#line 809
    float3 _S131 = _S129 + float3(b1_1)  * _S130;

#line 809
    float3 _S132 = vertexNormal_0(i2_0, kernelContext_25);

#line 809
    float3 nsObj_0 = _S131 + float3(b2_1)  * _S132;

#line 809
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 811
        float3 _S133 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_25);

        float3 ns_1 = normalize(_S133);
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
    uint mi_1 = kernelContext_25->instances_0[inst_4 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_25->materials_0[mi_1 + 13U]);

#line 818
    bool _S134;
    if(texNm_0 > 0U)
    {

#line 819
        _S134 = bumpWeight_0 > 0.0099999997764825821f;

#line 819
    }
    else
    {

#line 819
        _S134 = false;

#line 819
    }

#line 819
    if(_S134)
    {
        uint _S135 = inst_4 + 4U;

#line 821
        float3 _S136 = vertexPos_0(i0_0, kernelContext_25);

#line 821
        float3 _S137 = transformPoint_0(_S135, _S136, kernelContext_25);

#line 821
        float3 _S138 = vertexPos_0(i1_0, kernelContext_25);

#line 821
        float3 _S139 = transformPoint_0(_S135, _S138, kernelContext_25);

#line 821
        float3 _S140 = vertexPos_0(i2_0, kernelContext_25);

#line 821
        float3 _S141 = transformPoint_0(_S135, _S140, kernelContext_25);


        float3 e1_0 = _S139 - _S137;
        float3 e2_0 = _S141 - _S137;
        uint _S142 = 2U * i0_0;

#line 826
        float2 uv0_1 = float2(kernelContext_25->uvs_0[_S142], kernelContext_25->uvs_0[_S142 + 1U]);
        uint _S143 = 2U * i1_0;
        uint _S144 = 2U * i2_0;
        float2 _S145 = float2(kernelContext_25->uvs_0[_S143], kernelContext_25->uvs_0[_S143 + 1U]) - uv0_1;

#line 829
        float2 _S146 = float2(kernelContext_25->uvs_0[_S144], kernelContext_25->uvs_0[_S144 + 1U]) - uv0_1;

#line 829
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S145 + float2(b2_1)  * _S146;


        float _S147 = _S145.x;

#line 832
        float _S148 = _S146.y;

#line 832
        float _S149 = _S146.x;

#line 832
        float _S150 = _S145.y;

#line 832
        float det_0 = _S147 * _S148 - _S149 * _S150;

#line 832
        float3 _S151 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S148)  - e2_0 * float3(_S150) ) / _S151;
        float3 dPdv_0 = (e2_0 * float3(_S147)  - e1_0 * float3(_S149) ) / _S151;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 836
            _S134 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 836
        }
        else
        {

#line 836
            _S134 = false;

#line 836
        }

#line 836
        if(_S134)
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
            float3 _S152 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_25);

            float3 nt_0 = _S152 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_25->materials_0[mi_1 + 14U] * bumpWeight_0;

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



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_26)
{

#line 867
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S153 = float3(1.0f) ;

#line 870
    *rwThr_0 = _S153;
    float3 a_3 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 871
    float3 _S154 = float3(1.0f) ;

    float3 sssAlpha_0 = _S154 - exp(a_3 * (float3(-5.094059944152832f)  + a_3 * (float3(2.6118800640106201f)  - a_3 * float3(4.3180499076843262f) )));


    float3 _S155 = float3(9.9999997473787516e-05f) ;
    float3 _S156 = _S154 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S153 - sssAlpha_0), _S155)), float3(0.18000000715255737f) , _S153), _S155);


    float _S157 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S158 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S159 = - ngIn_0;

#line 884
    thread float3 tIn_0;

#line 884
    thread float3 bIn_0;
    basis_0(_S159, &tIn_0, &bIn_0);
    float _S160 = Rng_next_0(rng_2);

#line 886
    float _S161 = Rng_next_0(rng_2);

#line 886
    float3 dLoc_0 = cosineLocal_0(_S160, _S161);

#line 886
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S159);

#line 886
    uint step_0 = 0U;

#line 886
    float3 pos_0 = _S158;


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
        float3 _S162 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S162.x + _S162.y + _S162.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 894
            return false;
        }

#line 895
        float3 cpdf_0 = _S162 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S163 = cpdf_0.x;

#line 897
        uint ch_0;

#line 897
        if(uc_0 < _S163)
        {

#line 897
            ch_0 = 0U;

#line 897
        }
        else
        {

#line 897
            if(uc_0 < (_S163 + cpdf_0.y))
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

        float _S164 = Rng_next_0(rng_2);

#line 899
        float tStep_0 = - log(max(1.0f - _S164, 9.99999997475242708e-07f)) / _S156[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 904
        bool _S165 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_26);
        if(_S165)
        {
            float3 tr_0 = exp(- _S156 * float3(tHit_1) );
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
            float3 _S166 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S157, kernelContext_26);
            *nExitShade_0 = _S166;
            return true;
        }

#line 915
        float3 _S167 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S167;
        float3 tr_1 = exp(- _S156 * _S167);
        float pdfScat_0 = dot(cpdf_0, _S156 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 922
            return false;
        }

#line 923
        *rwThr_0 = *rwThr_0 * (_S156 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S168 = Rng_next_0(rng_2);

#line 926
        float cosT_0 = 1.0f - 2.0f * _S168;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S169 = Rng_next_0(rng_2);

#line 928
        float phi_1 = 6.2831854820251465f * _S169;
        float3 _S170 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S171 = Rng_next_0(rng_2);

#line 935
            if(_S171 > pr_0)
            {

#line 936
                return false;
            }

#line 937
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 932
        }

#line 889
        uint _S172 = step_0 + 1U;

#line 889
        rd_1 = _S170;

#line 889
        step_0 = _S172;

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
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_27)
{
    uint w_3 = kernelContext_27->params_0[int(0)];
    uint _S173 = pixel_3 / w_3;

#line 120
    uint _S174 = _S173 * 32U / kernelContext_27->params_0[int(1)];

#line 120
    uint _S175 = _S174 * 32U;

#line 120
    uint _S176 = pixel_3 % w_3;

#line 120
    uint _S177 = _S176 * 32U / w_3;

#line 120
    uint tile_0 = _S175 + _S177;
    return ((kernelContext_27->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 236
float iesFactor_0(uint po_0, float3 d_5, KernelContext_0 thread* kernelContext_28)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_5, float3((as_type<float>((kernelContext_28->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_5, float3((as_type<float>((kernelContext_28->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 5U]))))), dot(d_5, float3((as_type<float>((kernelContext_28->lights_0[po_0]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 2U])))))));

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

    uint _S178 = min(uint(th_0), 179U);
    uint _S179 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S178);

    uint t_2 = po_0 + 9U;
    uint _S180 = t_2 + _S179 * 181U + _S178;
    uint _S181 = t_2 + (_S179 + 1U) * 181U + _S178;
    return mix(mix((as_type<float>((kernelContext_28->lights_0[_S180]))), (as_type<float>((kernelContext_28->lights_0[_S180 + 1U]))), ft_0), mix((as_type<float>((kernelContext_28->lights_0[_S181]))), (as_type<float>((kernelContext_28->lights_0[_S181 + 1U]))), ft_0), ph_1 - float(_S179));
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
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_29)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S182 = min(uint(x_3), 30U);
    uint _S183 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S182);
    float fy_1 = y_2 - float(_S183);
    uint _S184 = _S183 * 32U + _S182;

#line 379
    float _S185 = albedoAt_0(_S184, kernelContext_29);

#line 379
    float _S186 = albedoAt_0(_S184 + 1U, kernelContext_29);

#line 379
    float a_4 = mix(_S185, _S186, fx_1);
    uint _S187 = (_S183 + 1U) * 32U + _S182;

#line 380
    float _S188 = albedoAt_0(_S187, kernelContext_29);

#line 380
    float _S189 = albedoAt_0(_S187 + 1U, kernelContext_29);
    return mix(a_4, mix(_S188, _S189, fx_1), fy_1);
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
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_30)
{
    if(kernelContext_30->params_0[int(29)] == 0U)
    {

#line 391
        return float3(1.0f) ;
    }

#line 391
    float3 _S190 = s_4->albedo_1;

#line 391
    float _S191 = ggxAlbedo_0(cosO_3, s_4->alpha_3, kernelContext_30);
    return float3(1.0f)  + _S190 * float3((1.0f / max(_S191, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_31)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S192 = max(dot(woL_0, hh_0), 0.0f);

    float _S193 = hh_0.z;

#line 451
    float _S194 = woL_0.z;

#line 451
    float _S195 = wiL_0.z;

#line 451
    float _S196 = 4.0f * _S194;

#line 451
    float core_0 = D_0(_S193, s_5->alpha_3) * G1_0(_S194, s_5->alpha_3) * G1_0(_S195, s_5->alpha_3) / _S196;

#line 451
    float _S197 = s_5->transmission_1;

    thread Lobes_0 l_1;

#line 453
    float _S198 = s_5->metallic_0;

#line 453
    float3 _S199 = s_5->albedo_1;
    float3 _S200 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_1, _S192);

#line 454
    float3 _S201 = multiscatterFactor_0(s_5, _S194, kernelContext_31);
    float _S202 = 1.0f - _S198;

#line 455
    float _S203 = 1.0f - _S197;

#line 454
    (&l_1)->specular_1 = _S200 * _S201 * float3(core_0)  + float3((_S202 * (_S197 * fresnelDielectric_0(_S192, s_5->eta_1) * s_5->tComp_0 + _S203 * fresnelDielectric_0(_S192, s_5->ior_1)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S202 * _S203 * (1.0f - s_5->fSel_0)))  * _S199 * float3((_S195 / 3.1415927410125732f)) ;

#line 456
    float _S204 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 458
        float3 _S205 = float3((1.0f - _S204)) ;

        (&l_1)->specular_1 = _S205 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S194, _S195, _S193, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S205;

#line 458
    }

#line 458
    float _S206 = s_5->coat_0;

#line 463
    if((s_5->coat_0) > 0.0f)
    {

#line 463
        float3 _S207 = float3((1.0f - s_5->coatP_0)) ;

#line 469
        (&l_1)->specular_1 = _S207 * (&l_1)->specular_1 + float3((_S206 * fresnelDielectric_0(_S192, 1.5f) * (D_0(_S193, s_5->coatAlpha_0) * G1_0(_S194, s_5->coatAlpha_0) * G1_0(_S195, s_5->coatAlpha_0) / _S196))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S207;

#line 463
    }

#line 472
    return l_1;
}


#line 501
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_32)
{
    if(depth_3 > 0U)
    {

#line 503
        float3 _S208 = clampIndirect_0(depth_3, c_7, kernelContext_32);


        this_3->total_0 = this_3->total_0 + _S208;
        Parts_file_0(this_3, depth_3, cls_3, _S208);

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
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_33)
{

#line 257
    bool _S209;

    if(any(isnan(u_1)))
    {

#line 259
        _S209 = true;

#line 259
    }
    else
    {

#line 259
        _S209 = any(isinf(u_1));

#line 259
    }

#line 259
    if(_S209)
    {

#line 259
        _S209 = true;

#line 259
    }
    else
    {

#line 259
        _S209 = any(isnan(s_6));

#line 259
    }

#line 259
    if(_S209)
    {

#line 259
        _S209 = true;

#line 259
    }
    else
    {

#line 259
        _S209 = any(isinf(s_6));

#line 259
    }

#line 259
    if(_S209)
    {

#line 260
        return;
    }

#line 261
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_6);
    float device* _S210 = kernelContext_33->lighting_0+o_3;

#line 264
    *_S210 = *_S210 + u_1.x;
    float device* _S211 = kernelContext_33->lighting_0+(o_3 + 1U);

#line 265
    *_S211 = *_S211 + u_1.y;
    float device* _S212 = kernelContext_33->lighting_0+(o_3 + 2U);

#line 266
    *_S212 = *_S212 + u_1.z;
    float device* _S213 = kernelContext_33->lighting_0+(o_3 + 3U);

#line 267
    *_S213 = *_S213 + w_4;
    float device* _S214 = kernelContext_33->lighting_0+(o_3 + 4U);

#line 268
    *_S214 = *_S214 + w_4 * r_5;
    float device* _S215 = kernelContext_33->lighting_0+(o_3 + 5U);

#line 269
    *_S215 = *_S215 + s_6.x;
    float device* _S216 = kernelContext_33->lighting_0+(o_3 + 6U);

#line 270
    *_S216 = *_S216 + s_6.y;
    float device* _S217 = kernelContext_33->lighting_0+(o_3 + 7U);

#line 271
    *_S217 = *_S217 + s_6.z;
    float device* _S218 = kernelContext_33->lighting_0+(o_3 + 8U);

#line 272
    *_S218 = *_S218 + wd_0 * wi_0.x;
    float device* _S219 = kernelContext_33->lighting_0+(o_3 + 9U);

#line 273
    *_S219 = *_S219 + wd_0 * wi_0.y;
    float device* _S220 = kernelContext_33->lighting_0+(o_3 + 10U);

#line 274
    *_S220 = *_S220 + wd_0 * wi_0.z;
    float device* _S221 = kernelContext_33->lighting_0+(o_3 + 11U);

#line 275
    *_S221 = *_S221 + wd_0 * lit_0;
    return;
}


#line 956
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 956
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1225
void restirGbuffer_0(uint pixel_5, float3 p_3, float3 n_4, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_34)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_34->params_0[int(6)] & 1U);
    *(kernelContext_34->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_34->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_34->restir_0+(co_1 + 8U)) = p_3.x;
    *(kernelContext_34->restir_0+(co_1 + 9U)) = p_3.y;
    *(kernelContext_34->restir_0+(co_1 + 10U)) = p_3.z;
    *(kernelContext_34->restir_0+(co_1 + 11U)) = n_4.x;
    *(kernelContext_34->restir_0+(co_1 + 12U)) = n_4.y;
    *(kernelContext_34->restir_0+(co_1 + 13U)) = n_4.z;
    *(kernelContext_34->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_34->restir_0+(co_1 + 15U)) = pHitT_0;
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
    float _S222 = Rng_next_0(rng_3);

#line 987
    float angle_0 = _S222 * 6.2831854820251465f;
    float _S223 = Rng_next_0(rng_3);

#line 988
    float rad_0 = sqrt(_S223) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 990
    bool _S224;
    if((*dx_0) != int(0))
    {

#line 991
        _S224 = true;

#line 991
    }
    else
    {

#line 991
        _S224 = (*dy_0) != int(0);

#line 991
    }

#line 991
    return _S224;
}


#line 959
bool restirCompatible_0(uint ro_1, float3 p_4, float3 n_5, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_35)
{
    if((as_type<uint>((*(kernelContext_35->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 962
        return false;
    }
    if((dot(float3(*(kernelContext_35->restir_0+(ro_1 + 11U)), *(kernelContext_35->restir_0+(ro_1 + 12U)), *(kernelContext_35->restir_0+(ro_1 + 13U))), n_5)) < 0.89999997615814209f)
    {

#line 965
        return false;
    }

#line 966
    if((abs(*(kernelContext_35->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 967
        return false;
    }

#line 968
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_35->restir_0+(ro_1 + 15U));

#line 970
        bool _S225;

        if((as_type<uint>((*(kernelContext_35->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 972
            _S225 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 972
        }
        else
        {

#line 972
            _S225 = false;

#line 972
        }

#line 971
        return _S225;
    }


    return (length(float3(*(kernelContext_35->restir_0+(ro_1 + 8U)), *(kernelContext_35->restir_0+(ro_1 + 9U)), *(kernelContext_35->restir_0+(ro_1 + 10U))) - p_4)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 475
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_36)
{

#line 475
    Lobes_0 _S226 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_36);


    return _S226.specular_1 + _S226.diffuse_0;
}


#line 1244
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_5, float3 n_6, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_37)
{
    uint w_5 = kernelContext_37->params_0[int(0)];
    uint _S227 = kernelContext_37->params_0[int(6)] & 1U;
    float _S228 = float(max(kernelContext_37->params_0[int(38)], 1U));



    float3 _S229 = float3(0.0f) ;

#line 1252
    bool hasHistory_0;



    if(kernelContext_37->params_0[int(6)] > 0U)
    {

#line 1256
        hasHistory_0 = true;

#line 1256
    }
    else
    {

#line 1256
        hasHistory_0 = kernelContext_37->params_0[int(99)] != 0U;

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

        if(kernelContext_37->params_0[int(6)] == 0U)
        {

#line 1259
            crossFrame_0 = kernelContext_37->params_0[int(99)] != 0U;

#line 1259
        }
        else
        {

#line 1259
            crossFrame_0 = false;

#line 1259
        }
        uint _S230 = pixel_6 % w_5;

#line 1260
        int nx_0 = int(_S230);
        uint _S231 = pixel_6 / w_5;

#line 1261
        int ny_0 = int(_S231);

#line 1261
        uint _S232;

        if(crossFrame_0)
        {

#line 1263
            _S232 = 0U;

#line 1263
        }
        else
        {

#line 1263
            _S232 = kernelContext_37->params_0[int(85)];

#line 1263
        }
        int _S233 = int(kernelContext_37->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_37->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_37->params_0[int(43)] * 1759714724U)));

#line 1267
        pSel_0 = 0.0f;

#line 1267
        cSel_0 = _S229;

#line 1267
        xSel_0 = _S229;

#line 1267
        nSel_0 = _S229;

#line 1267
        lSel_0 = _S229;

#line 1267
        k_1 = 0U;

#line 1267
        mTotal_0 = 0.0f;

#line 1267
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1268
            if(k_1 < (1U + _S232))
            {
            }
            else
            {

#line 1268
                break;
            }

#line 1268
            bool _S234;

#line 1268
            bool _S235;

#line 1268
            int ny_1;

#line 1268
            int nx_1;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1274
                thread int dy_1;
                bool _S236 = sampleDiskOffset_0(_S233, &nrng_0, &dx_1, &dy_1);

#line 1275
                if(!_S236)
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
                    _S234 = true;

#line 1279
                }
                else
                {

#line 1279
                    _S234 = nx_2 >= int(w_5);

#line 1279
                }

#line 1279
                if(_S234)
                {

#line 1279
                    _S235 = true;

#line 1279
                }
                else
                {

#line 1279
                    _S235 = ny_2 >= int(kernelContext_37->params_0[int(1)]);

#line 1279
                }

#line 1279
                if(_S235)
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
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S227 ^ 1U);

#line 1282
            float _S237 = surf_0->alpha_3;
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
            bool _S238 = restirCompatible_0(ro_2, p_5, n_6, pHitT_2, _S237, objMat_2, hasHistory_0, kernelContext_37);

#line 1283
            if(!_S238)
            {

#line 1284
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1285
            float _S239 = min(*(kernelContext_37->restir_0+(ro_2 + 26U)), _S228);
            if(_S239 <= 0.0f)
            {

#line 1287
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1288
            float mTotal_1 = mTotal_0 + _S239;
            if((as_type<uint>((*(kernelContext_37->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1289
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1291
            float3 pq_0 = float3(*(kernelContext_37->restir_0+(ro_2 + 8U)), *(kernelContext_37->restir_0+(ro_2 + 9U)), *(kernelContext_37->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_37->restir_0+(ro_2 + 16U)), *(kernelContext_37->restir_0+(ro_2 + 17U)), *(kernelContext_37->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_37->restir_0+(ro_2 + 19U)), *(kernelContext_37->restir_0+(ro_2 + 20U)), *(kernelContext_37->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_37->restir_0+(ro_2 + 22U)), *(kernelContext_37->restir_0+(ro_2 + 23U)), *(kernelContext_37->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_5;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_6, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1302
                _S234 = true;

#line 1302
            }
            else
            {

#line 1302
                _S234 = dR_0 < 0.0010000000474974513f;

#line 1302
            }

#line 1302
            if(_S234)
            {

#line 1302
                _S235 = true;

#line 1302
            }
            else
            {

#line 1302
                _S235 = dQ_0 < 0.0010000000474974513f;

#line 1302
            }

#line 1302
            bool _S240;

#line 1302
            if(_S235)
            {

#line 1302
                _S240 = true;

#line 1302
            }
            else
            {

#line 1302
                _S240 = cosR_0 < 0.05000000074505806f;

#line 1302
            }

#line 1302
            bool _S241;

#line 1302
            if(_S240)
            {

#line 1302
                _S241 = true;

#line 1302
            }
            else
            {

#line 1302
                _S241 = cosQ_0 < 0.05000000074505806f;

#line 1302
            }

#line 1302
            if(_S241)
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
            bool _S242;
            if(jac_0 > 5.0f)
            {

#line 1305
                _S242 = true;

#line 1305
            }
            else
            {

#line 1305
                _S242 = jac_0 < 0.20000000298023224f;

#line 1305
            }

#line 1305
            if(_S242)
            {

#line 1305
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1268
            float3 _S243 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_37);

#line 1307
            float3 c_8 = _S243 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1308
            bool _S244;
            if(phat_0 <= 0.0f)
            {

#line 1309
                _S244 = true;

#line 1309
            }
            else
            {

#line 1309
                _S244 = !isfinite(phat_0);

#line 1309
            }

#line 1309
            bool _S245;

#line 1309
            if(_S244)
            {

#line 1309
                _S245 = true;

#line 1309
            }
            else
            {

#line 1309
                bool _S246 = occluded_0(p_5, wi_1, dR_0 * 0.99900001287460327f, kernelContext_37);

#line 1309
                _S245 = _S246;

#line 1309
            }

#line 1309
            if(_S245)
            {

#line 1309
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1311
            float wgt_0 = phat_0 * *(kernelContext_37->restir_0+(ro_2 + 25U)) * _S239 * jac_0;

#line 1311
            bool _S247;
            if(!isfinite(wgt_0))
            {

#line 1312
                _S247 = true;

#line 1312
            }
            else
            {

#line 1312
                _S247 = wgt_0 <= 0.0f;

#line 1312
            }

#line 1312
            if(_S247)
            {

#line 1312
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1268
                continue;
            }

#line 1314
            float wsum_1 = wsum_0 + wgt_0;
            float _S248 = Rng_next_0(rng_4);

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
            if((_S248 * wsum_1) < wgt_0)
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
        cSel_0 = _S229;

#line 1257
        xSel_0 = _S229;

#line 1257
        nSel_0 = _S229;

#line 1257
        lSel_0 = _S229;

#line 1257
        wsum_0 = 0.0f;

#line 1257
        mTotal_0 = 0.0f;

#line 1257
    }

#line 1325
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_37->restir_0+so_0) = wsum_0;
    *(kernelContext_37->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_37->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_37->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1329
        k_1 = k_1 + 1U;

#line 1329
    }

#line 1336
    *(kernelContext_37->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 311
uint sampleAlias_0(float device* table_0, uint base_2, uint n_7, float u_2)
{
    float x_4 = u_2 * float(n_7);
    uint _S249 = min(uint(x_4), n_7 - 1U);

    uint _S250 = base_2 + 2U * _S249;

#line 316
    uint _S251;

#line 316
    if((x_4 - float(_S249)) < table_0[_S250])
    {

#line 316
        _S251 = _S249;

#line 316
    }
    else
    {

#line 316
        _S251 = (as_type<uint>((table_0[_S250 + 1U])));

#line 316
    }

#line 316
    return _S251;
}


#line 997
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_6, float3 n_8, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_38)
{
    uint o_4 = e_0 * 16U;
    float3 a_5 = float3(kernelContext_38->emitters_0[o_4], kernelContext_38->emitters_0[o_4 + 1U], kernelContext_38->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_38->emitters_0[o_4 + 3U], kernelContext_38->emitters_0[o_4 + 4U], kernelContext_38->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_38->emitters_0[o_4 + 6U], kernelContext_38->emitters_0[o_4 + 7U], kernelContext_38->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_6;
    float d2_0 = dot(toL_0, toL_0);
    float _S252 = sqrt(d2_0);

#line 1005
    *dist_0 = _S252;
    float3 _S253 = toL_0 / float3(max(_S252, 9.99999997475242708e-07f)) ;

#line 1006
    *wi_2 = _S253;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_5, c_9 - a_5)), _S253));
    *cosi_1 = dot(n_8, _S253);
    *g_0 = float3(kernelContext_38->emitters_0[o_4 + 9U], kernelContext_38->emitters_0[o_4 + 10U], kernelContext_38->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_38->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_38->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1012
    bool _S254;

    if((*cosi_1) > 0.0f)
    {

#line 1014
        _S254 = cosl_0 > 9.9999997473787516e-06f;

#line 1014
    }
    else
    {

#line 1014
        _S254 = false;

#line 1014
    }

#line 1014
    if(_S254)
    {

#line 1014
        _S254 = d2_0 > 9.999999960041972e-13f;

#line 1014
    }
    else
    {

#line 1014
        _S254 = false;

#line 1014
    }

#line 1014
    if(_S254)
    {

#line 1014
        _S254 = ((as_type<uint>((kernelContext_38->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1014
    }
    else
    {

#line 1014
        _S254 = false;

#line 1014
    }

#line 1014
    return _S254;
}


#line 532
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S255 = woL_3.z;

#line 536
    float _S256 = hh_1.z;

#line 536
    float _S257 = 4.0f * _S255;

    float _S258 = 1.0f - s_8->metallic_0;

#line 538
    float _S259 = 1.0f - s_8->transmission_1;
    float _S260 = wiL_2.z;
    float q_3 = (s_8->metallic_0 + _S258 * (s_8->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_8->eta_1) + _S259 * s_8->fSel_0)) * (G1_0(_S255, s_8->alpha_3) * D_0(_S256, s_8->alpha_3) / _S257) + _S258 * _S259 * (1.0f - s_8->fSel_0) * _S260 / 3.1415927410125732f;

#line 540
    float _S261 = s_8->sheenP_0;

#line 540
    float q_4;
    if((s_8->sheenP_0) > 0.0f)
    {

#line 541
        q_4 = (1.0f - _S261) * q_3 + _S261 * _S260 / 3.1415927410125732f;

#line 541
    }
    else
    {

#line 541
        q_4 = q_3;

#line 541
    }

    if((s_8->coat_0) > 0.0f)
    {

#line 543
        q_4 = (1.0f - s_8->coatP_0) * q_4 + s_8->coatP_0 * (G1_0(_S255, s_8->coatAlpha_0) * D_0(_S256, s_8->coatAlpha_0) / _S257);

#line 543
    }

#line 548
    return q_4;
}


#line 1018
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 1018
    float _S262 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S263 = plsa_1 * plsa_1;

#line 1021
    return _S263 / max(_S263 + _S262 * _S262, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_7, float3 n_9, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_39)
{

#line 1038
    uint selE_0;

#line 1038
    float q_5;

#line 1038
    float phat_1;

#line 1038
    float selPhat_0;

#line 1038
    float3 selX_0;

#line 1038
    bool hasHistory_1;

    uint w_6 = kernelContext_39->params_0[int(0)];
    uint cur_0 = kernelContext_39->params_0[int(6)] & 1U;
    uint _S264 = kernelContext_39->params_0[int(23)];
    float _S265 = float(max(kernelContext_39->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_39->params_0[int(37)], 1U));



    float3 _S266 = float3(0.0f) ;

#line 1048
    uint selE_1 = 0U;

#line 1048
    float selPhat_1 = 0.0f;

#line 1048
    float3 selX_1 = _S266;

#line 1048
    uint k_2 = 0U;

#line 1048
    float mTotal_2 = 0.0f;

#line 1048
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1050
        if(k_2 < (max(kernelContext_39->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_39->emitCdf_0, 0U, _S264, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_39->emitters_0[o_5], kernelContext_39->emitters_0[o_5 + 1U], kernelContext_39->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_39->emitters_0[o_5 + 3U], kernelContext_39->emitters_0[o_5 + 4U], kernelContext_39->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_39->emitters_0[o_5 + 6U], kernelContext_39->emitters_0[o_5 + 7U], kernelContext_39->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_39->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1063
            q_5 = kernelContext_39->emitters_0[o_5 + 13U] / area_0;

#line 1063
        }
        else
        {

#line 1063
            q_5 = 0.0f;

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

        if(q_5 > 0.0f)
        {

#line 1067
            bool _S267 = restirLight_0(lo_0, recv_1, x_7, p_7, n_9, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_39);

#line 1067
            hasHistory_1 = _S267;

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
            float3 _S268 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_39);
            float _S269 = lum_0(_S268 * g_1);

#line 1070
            float _S270 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 1070
            phat_1 = _S269 * _S270;

#line 1067
        }
        else
        {

#line 1067
            phat_1 = 0.0f;

#line 1067
        }

#line 1072
        float wgt_1 = phat_1 / max(q_5, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S271 = Rng_next_0(rng_5);

#line 1077
            if((_S271 * wsum_3) < wgt_1)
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
    if(kernelContext_39->params_0[int(6)] > 0U)
    {

#line 1086
        hasHistory_1 = true;

#line 1086
    }
    else
    {

#line 1086
        hasHistory_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 1086
    }

#line 1086
    uint k_3;

#line 1086
    bool crossFrame_1;

#line 1086
    bool _S272;

#line 1086
    bool _S273;

#line 1086
    bool _S274;

#line 1086
    int ny_3;

#line 1086
    int nx_3;
    if(hasHistory_1)
    {
        if(kernelContext_39->params_0[int(6)] == 0U)
        {

#line 1089
            crossFrame_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 1089
        }
        else
        {

#line 1089
            crossFrame_1 = false;

#line 1089
        }
        uint _S275 = pixel_7 % w_6;

#line 1090
        int nx_4 = int(_S275);
        uint _S276 = pixel_7 / w_6;

#line 1091
        int ny_4 = int(_S276);



        if(crossFrame_1)
        {

#line 1095
            k_2 = 0U;

#line 1095
        }
        else
        {

#line 1095
            k_2 = kernelContext_39->params_0[int(85)];

#line 1095
        }
        int _S277 = int(kernelContext_39->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_39->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_39->params_0[int(43)] * 1759714724U)));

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
                bool _S278 = sampleDiskOffset_0(_S277, &nrng_1, &dx_2, &dy_2);

#line 1108
                if(!_S278)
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
                    _S272 = true;

#line 1112
                }
                else
                {

#line 1112
                    _S272 = ny_5 < int(0);

#line 1112
                }

#line 1112
                if(_S272)
                {

#line 1112
                    _S273 = true;

#line 1112
                }
                else
                {

#line 1112
                    _S273 = nx_5 >= int(w_6);

#line 1112
                }

#line 1112
                if(_S273)
                {

#line 1112
                    _S274 = true;

#line 1112
                }
                else
                {

#line 1112
                    _S274 = ny_5 >= int(kernelContext_39->params_0[int(1)]);

#line 1112
                }

#line 1112
                if(_S274)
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
            float _S279 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1116
                _S272 = k_3 == 0U;

#line 1116
            }
            else
            {

#line 1116
                _S272 = false;

#line 1116
            }

#line 1116
            bool _S280 = restirCompatible_0(ro_3, p_7, n_9, pHitT_3, _S279, objMat_3, _S272, kernelContext_39);

#line 1116
            if(!_S280)
            {

#line 1117
                k_3 = k_3 + 1U;

#line 1101
                continue;
            }

#line 1118
            float _S281 = min(*(kernelContext_39->restir_0+(ro_3 + 5U)), _S265);
            if(_S281 <= 0.0f)
            {

#line 1120
                k_3 = k_3 + 1U;

#line 1101
                continue;
            }

#line 1121
            uint ei_0 = (as_type<uint>((*(kernelContext_39->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S281;
            if(ei_0 == 0U)
            {

#line 1123
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1101
                continue;
            }

#line 1125
            float3 xc_0 = float3(*(kernelContext_39->restir_0+(ro_3 + 1U)), *(kernelContext_39->restir_0+(ro_3 + 2U)), *(kernelContext_39->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1126
            thread float3 g_2;
            thread float dist_2;

#line 1127
            thread float cosi_3;

#line 1127
            thread float plsa_3;

#line 1127
            bool _S282 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_7, n_9, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_39);

            if(_S282)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1131
                float3 _S283 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_39);
                float _S284 = lum_0(_S283 * g_2);

#line 1132
                float _S285 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 1132
                q_5 = _S284 * _S285;

#line 1129
            }
            else
            {

#line 1129
                q_5 = 0.0f;

#line 1129
            }

#line 1134
            float wgt_2 = q_5 * *(kernelContext_39->restir_0+(ro_3 + 4U)) * _S281;
            if(wgt_2 > 0.0f)
            {

#line 1135
                _S273 = isfinite(wgt_2);

#line 1135
            }
            else
            {

#line 1135
                _S273 = false;

#line 1135
            }

#line 1135
            if(_S273)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S286 = Rng_next_0(rng_5);

#line 1138
                if((_S286 * wsum_4) < wgt_2)
                {

#line 1138
                    selE_0 = ei_0;

#line 1138
                    phat_1 = q_5;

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


        uint _S287 = selE_1 - 1U;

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
        bool _S288 = restirLight_0(_S287, recv_1, selX_1, p_7, n_9, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_39);

#line 1156
        bool _S289 = occluded_0(p_7, wi_5, dist_3 * 0.99900001287460327f, kernelContext_39);

        (&r_6)->occ_0 = _S289;
        if(!_S289)
        {

#line 1165
            if(hasHistory_1)
            {
                if(kernelContext_39->params_0[int(6)] == 0U)
                {

#line 1167
                    crossFrame_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 1167
                }
                else
                {

#line 1167
                    crossFrame_1 = false;

#line 1167
                }
                uint _S290 = pixel_7 % w_6;

#line 1168
                int nx_6 = int(_S290);
                uint _S291 = pixel_7 / w_6;

#line 1169
                int ny_6 = int(_S291);
                if(crossFrame_1)
                {

#line 1170
                    k_2 = 0U;

#line 1170
                }
                else
                {

#line 1170
                    k_2 = kernelContext_39->params_0[int(85)];

#line 1170
                }
                int _S292 = int(kernelContext_39->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_39->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_39->params_0[int(43)] * 1759714724U)));

#line 1173
                k_3 = 0U;

#line 1173
                q_5 = mInit_0;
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
                        bool _S293 = sampleDiskOffset_0(_S292, &nrng_2, &dx_3, &dy_3);

#line 1181
                        if(!_S293)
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
                            _S272 = true;

#line 1185
                        }
                        else
                        {

#line 1185
                            _S272 = nx_7 >= int(w_6);

#line 1185
                        }

#line 1185
                        if(_S272)
                        {

#line 1185
                            _S273 = true;

#line 1185
                        }
                        else
                        {

#line 1185
                            _S273 = ny_7 >= int(kernelContext_39->params_0[int(1)]);

#line 1185
                        }

#line 1185
                        if(_S273)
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
                    float _S294 = surf_2->alpha_3;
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
                    bool _S295 = restirCompatible_0(ro_4, p_7, n_9, pHitT_3, _S294, objMat_3, hasHistory_1, kernelContext_39);

#line 1189
                    if(!_S295)
                    {

#line 1190
                        k_3 = k_3 + 1U;

#line 1174
                        continue;
                    }

#line 1191
                    float _S296 = min(*(kernelContext_39->restir_0+(ro_4 + 5U)), _S265);
                    if(_S296 <= 0.0f)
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
                        _S272 = k_3 == 0U;

#line 1194
                    }
                    else
                    {

#line 1194
                        _S272 = false;

#line 1194
                    }

#line 1194
                    if(_S272)
                    {

#line 1194
                        selX_0 = p_7;

#line 1194
                    }
                    else
                    {

#line 1194
                        selX_0 = float3(*(kernelContext_39->restir_0+(ro_4 + 8U)), *(kernelContext_39->restir_0+(ro_4 + 9U)), *(kernelContext_39->restir_0+(ro_4 + 10U)));

#line 1194
                    }
                    if(crossFrame_1)
                    {

#line 1195
                        _S273 = k_3 == 0U;

#line 1195
                    }
                    else
                    {

#line 1195
                        _S273 = false;

#line 1195
                    }

#line 1195
                    float3 qn_0;

#line 1195
                    if(_S273)
                    {

#line 1195
                        qn_0 = n_9;

#line 1195
                    }
                    else
                    {

#line 1195
                        qn_0 = float3(*(kernelContext_39->restir_0+(ro_4 + 11U)), *(kernelContext_39->restir_0+(ro_4 + 12U)), *(kernelContext_39->restir_0+(ro_4 + 13U)));

#line 1195
                    }
                    if((length(selX_0 - p_7)) < 9.9999997473787516e-05f)
                    {

#line 1196
                        q_5 = q_5 + _S296;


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
                    bool _S297 = restirLight_0(_S287, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_39);

                    if(_S297)
                    {

#line 1204
                        bool _S298 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_39);

#line 1204
                        _S274 = !_S298;

#line 1204
                    }
                    else
                    {

#line 1204
                        _S274 = false;

#line 1204
                    }

#line 1203
                    if(_S274)
                    {

#line 1203
                        phat_1 = q_5 + _S296;

#line 1203
                    }
                    else
                    {

#line 1203
                        phat_1 = q_5;

#line 1203
                    }

#line 1203
                    q_5 = phat_1;

#line 1174
                    k_3 = k_3 + 1U;

#line 1174
                }

#line 1165
            }
            else
            {

#line 1165
                q_5 = mInit_0;

#line 1165
            }

#line 1210
            float wOut_0 = wsum_2 / max(q_5 * selPhat_1, 1.00000000317107685e-30f);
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
    *(kernelContext_39->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_39->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_39->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_39->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S299 = kernelContext_39->restir_0+(co_2 + 4U);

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
    *_S299 = selPhat_1;
    *(kernelContext_39->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 319
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_40)
{
    uint w_7 = kernelContext_40->params_0[int(24)];
    uint h_6 = kernelContext_40->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_40->envMarginal_0, 0U, h_6, u1_1);
    uint i_6 = sampleAlias_0(kernelContext_40->envCond_0, j_4 * w_7 * 2U, w_7, u2_1);
    float phi_2 = ((float(i_6) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_6) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 327
    float3 _S300 = envTexel_0(i_6, j_4, kernelContext_40);
    *le_0 = _S300;
    float _S301 = lum_0(_S300);

#line 329
    float _S302 = pf_0(26U, kernelContext_40);

#line 329
    *pdf_0 = _S301 * _S302;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 114
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_41)
{

#line 114
    float _S303 = pf_0(45U, kernelContext_41);

#line 114
    float _S304 = pf_0(46U, kernelContext_41);

#line 114
    float _S305 = pf_0(47U, kernelContext_41);

#line 114
    float _S306 = pf_0(48U, kernelContext_41);

#line 114
    return float4(_S303, _S304, _S305, _S306);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_8, KernelContext_0 thread* kernelContext_42)
{

#line 53
    float4 _S307 = nrcBounds_0(kernelContext_42);

#line 53
    return saturate((p_8 - _S307.xyz) * float3(_S307.w) );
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

    float3 s_9 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_9);
    float3 t_3 = s_9 - f_0;
    uint _S308 = k_4 & 1U;

#line 47
    uint _S309 = (k_4 >> 1U) & 1U;

#line 47
    uint _S310 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_0) + uint3(_S308, _S309, _S310);

#line 48
    float _S311;
    if(_S308 != 0U)
    {

#line 49
        _S311 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S311 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S312;

#line 49
    if(_S309 != 0U)
    {

#line 49
        _S312 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S312 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S313 = _S311 * _S312;

#line 49
    if(_S310 != 0U)
    {

#line 49
        _S311 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S311 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_8 = _S313 * _S311;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S314;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S314 = x_8;

#line 55
    }
    else
    {

#line 55
        _S314 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S314;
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
NrcAct_0 nrcForward_0(float3 p_9, float3 n_10, KernelContext_0 thread* kernelContext_43)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_6;

#line 59
    float3 _S315 = nrcUnit_0(p_9, kernelContext_43);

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
            nrcCorner_0(_S315, l_3, k_5, &slot_2, &w_9);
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
        uint _S316 = 2U * l_3;

#line 72
        (&a_6)->x_9[_S316] = f0_1;
        (&a_6)->x_9[_S316 + 1U] = f1_0;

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
        float device* _S317 = kernelContext_43->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S317;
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
            float s_10 = f0_1 + *(kernelContext_43->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_6)->x_9[k_5];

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
        float device* _S318 = kernelContext_43->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S318;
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
            float s_11 = f0_1 + *(kernelContext_43->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_6)->a1_0[k_5];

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
        float device* _S319 = kernelContext_43->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S319;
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
            float s_12 = f0_1 + *(kernelContext_43->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_6)->a2_1[k_5];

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

float3 nrcQuery_0(float3 p_10, float3 n_11, KernelContext_0 thread* kernelContext_44)
{

#line 102
    NrcAct_0 _S320 = nrcForward_0(p_10, n_11, kernelContext_44);

#line 102
    return _S320.y_3;
}


#line 200 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_2, float u2_2)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S321 = vh_0.x;

#line 203
    float _S322 = vh_0.y;

#line 203
    float lensq_0 = _S321 * _S321 + _S322 * _S322;

#line 203
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 204
        t1_0 = float3(- _S322, _S321, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_13 = 0.5f * (1.0f + vh_0.z);
    float _S323 = 1.0f - a_7 * a_7;

#line 211
    float b_2 = (1.0f - s_13) * sqrt(_S323) + s_13 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_7)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S323 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 1349
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_8, KernelContext_0 thread* kernelContext_45)
{

#line 1349
    uint k_6;

#line 1349
    int chan_1;

#line 1349
    bool alive_0;

#line 1349
    bool _S324;

#line 1349
    float dist_4;

#line 1349
    float vv_0;

#line 1349
    float us_0;

#line 1349
    float _S325;

#line 1349
    float _S326;

#line 1349
    float3 wi_6;

#line 1349
    float3 li_0;

#line 1349
    bool _S327;

#line 1349
    bool _S328;

#line 1349
    bool chooseEnv_0;

#line 1349
    bool _S329;

#line 1349
    bool track_0;

#line 1349
    float _S330 = pf_0(20U, kernelContext_45);

#line 1349
    float _S331 = pf_0(21U, kernelContext_45);

#line 1349
    float _S332 = pf_0(22U, kernelContext_45);

    float3 _S333 = float3(_S330, _S331, _S332);
    bool _S334 = kernelContext_45->params_0[int(28)] != 0U;
    uint _S335 = kernelContext_45->params_0[int(5)];
    uint emitterCount_0 = kernelContext_45->params_0[int(23)];
    bool hasEnv_0 = kernelContext_45->params_0[int(24)] > 0U;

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
    (&rng_6)->state_0 = st_2->rng_0;

#line 1359
    uint cls_4 = st_2->cls_0;

#line 1359
    float3 dir_2 = st_2->dir_0;

#line 1359
    float3 org_2 = st_2->org_0;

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
                alive_0 = depth_4 == 0U;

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
                alive_0 = kernelContext_45->params_0[int(36)] != 0U;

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
                restirClear_0(pixel_8, kernelContext_45);

#line 1370
            }


            if(depth_4 == 0U)
            {

#line 1373
                alive_0 = kernelContext_45->params_0[int(42)] != 0U;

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
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S333, kernelContext_45);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1385
                        alive_0 = depth_4 == 1U;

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
                    float _S336 = envPdf_0(dir_2, kernelContext_45);

#line 1385
                    float pl_0 = wDist_0 * _S336;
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
                float3 _S337 = envRadiance_0(dir_2, kernelContext_45);

#line 1383
                Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S337 * float3(wB_0) , kernelContext_45);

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
        uint _S338 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;

#line 1394
        uint _S339 = hq_0->prim_0;
        uint tri_3 = kernelContext_45->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_45->instances_0[inst_5];
        uint _S340 = inst_5 + 4U;

#line 1397
        float3 _S341 = vertexPos_0(kernelContext_45->indices_0[tri_3] + vo_3, kernelContext_45);

#line 1397
        float3 _S342 = transformPoint_0(_S340, _S341, kernelContext_45);
        uint _S343 = tri_3 + 1U;

#line 1398
        float3 _S344 = vertexPos_0(kernelContext_45->indices_0[_S343] + vo_3, kernelContext_45);

#line 1398
        float3 _S345 = transformPoint_0(_S340, _S344, kernelContext_45);
        uint _S346 = tri_3 + 2U;

#line 1399
        float3 _S347 = vertexPos_0(kernelContext_45->indices_0[_S346] + vo_3, kernelContext_45);

#line 1399
        float3 _S348 = transformPoint_0(_S340, _S347, kernelContext_45);

        float3 _S349 = _S345 - _S342;

#line 1401
        float3 _S350 = _S348 - _S342;

#line 1401
        float3 _S351 = cross(_S349, _S350);

#line 1401
        float3 nOut_0 = normalize(_S351);
        float3 wo_1 = - dir_2;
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
        float _S352 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_2 + dir_2 * float3(_S352) ;

#line 1413
        float3 e3_0 = hit_1 - _S342;
        float d11_0 = dot(_S349, _S349);
        float d12_0 = dot(_S349, _S350);
        float d22_0 = dot(_S350, _S350);
        float _S353 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S354 = dot(e3_0, _S349);

#line 1418
        float _S355 = dot(e3_0, _S350);

#line 1418
        float b1_2 = (d22_0 * _S354 - d12_0 * _S355) / _S353;
        float b2_2 = (d11_0 * _S355 - d12_0 * _S354) / _S353;

#line 1419
        uint lobeCls_0;

#line 1419
        float3 ns_2;

#line 1419
        float3 p_11;

#line 1419
        float3 n_12;

#line 1419
        float3 albedo_2;

        if(kernelContext_45->params_0[int(81)] != 0U)
        {

#line 1421
            float _S356 = opacityAt_0(_S338, _S339, float2(b1_2, b2_2), kernelContext_45);


            if(_S356 < 1.0f)
            {

#line 1424
                float _S357 = Rng_next_0(&rng_6);

#line 1424
                alive_0 = _S357 >= _S356;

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
                uint miPass_0 = kernelContext_45->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_45->materials_0[miPass_0 + 31U];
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
                    float3 volAbs_0 = float3(kernelContext_45->materials_0[miPass_0 + 28U], kernelContext_45->materials_0[miPass_0 + 29U], kernelContext_45->materials_0[miPass_0 + 30U]);
                    float3 _S358 = float3(1.0f) ;

#line 1431
                    float3 sigmaA_0 = ((_S358 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S359 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1432
                    k_6 = 0U;

#line 1432
                    ns_2 = _S359;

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
                        (&wRay_0)->Direction_0 = dir_2;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_45->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1444
                            bool _S360 = ((&wq_0)->next());

#line 1444
                            if(_S360)
                            {
                            }
                            else
                            {

#line 1444
                                break;
                            }

#line 1444
                        }
                        uint _S361 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1445
                        if(_S361 != 1U)
                        {

#line 1445
                            alive_0 = false;
                            break;
                        }

#line 1447
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S362 = ((&wq_0)->get_committed_instance_id());

#line 1449
                        uint _S363 = ((&wq_0)->get_committed_primitive_id());

#line 1449
                        float2 _S364 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1449
                        float _S365 = opacityAt_0(_S362, _S363, _S364, kernelContext_45);
                        if(_S365 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_2 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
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
                        p_11 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1458
                    }
                    else
                    {

#line 1458
                        p_11 = float3(0.0f) ;

#line 1458
                    }
                    if(hasEnv_0)
                    {

#line 1459
                        float3 _S366 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_45);

#line 1459
                        n_12 = _S366;

#line 1459
                    }
                    else
                    {

#line 1459
                        n_12 = _S333;

#line 1459
                    }

                    float3 _S367 = float3(0.0f) ;

#line 1461
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1462
                        if(lobeCls_0 < _S335)
                        {
                        }
                        else
                        {

#line 1462
                            albedo_2 = _S367;

#line 1462
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_45->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_45->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 7U])))));
                            float _S368 = sWi_0.y;

#line 1468
                            if(_S368 > 0.0f)
                            {

#line 1468
                                bool _S369 = occluded_0(hit_1 + ng_1 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_45);

#line 1468
                                _S324 = !_S369;

#line 1468
                            }
                            else
                            {

#line 1468
                                _S324 = false;

#line 1468
                            }

#line 1468
                            if(_S324)
                            {

#line 1468
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_45->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_45->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S368)) , _S367, float3(0.2800000011920929f) );

#line 1468
                            }
                            else
                            {

#line 1468
                                albedo_2 = _S367;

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
                    Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * (_S358 - p_11) * (volAbs_0 * (float3(0.045000001788139343f)  * n_12 + albedo_2 + float3(0.045000001788139343f) )), kernelContext_45);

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
                    thr_1 = thr_1 * p_11;

#line 1428
                }

#line 1428
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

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
        float3 _S370 = float3(9.9999997473787516e-05f) ;

#line 1490
        float3 _S371 = ng_1 * _S370;

#line 1490
        float3 _S372 = hit_1 + _S371;
        bool _S373 = depth_4 == 1U;

#line 1491
        if(_S373)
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

            uint _S374 = restirBase_0(pixel_8, kernelContext_45->params_0[int(6)] & 1U);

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
                *(kernelContext_45->restir_0+(_S374 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_45->restir_0+(_S374 + 19U + k_6)) = ng_1[k_6];

#line 1495
                k_6 = k_6 + 1U;

#line 1495
            }

#line 1500
            *(kernelContext_45->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1491
        }

#line 1505
        float _S375 = 1.0f - b1_2 - b2_2;

#line 1505
        float3 _S376 = vertexNormal_0(kernelContext_45->indices_0[tri_3] + vo_3, kernelContext_45);

#line 1505
        float3 _S377 = float3(_S375)  * _S376;

#line 1505
        float3 _S378 = vertexNormal_0(kernelContext_45->indices_0[_S343] + vo_3, kernelContext_45);

#line 1505
        float3 _S379 = _S377 + float3(b1_2)  * _S378;

#line 1505
        float3 _S380 = vertexNormal_0(kernelContext_45->indices_0[_S346] + vo_3, kernelContext_45);

#line 1505
        float3 nsObj_1 = _S379 + float3(b2_2)  * _S380;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1507
            float3 _S381 = transformNormal_0(_S340, nsObj_1, kernelContext_45);

            float3 ns_3 = normalize(_S381);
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
            float3 _S382 = vertexNormal_0(kernelContext_45->indices_0[tri_3] + vo_3, kernelContext_45);

#line 1510
            float3 _S383 = transformNormal_0(_S340, _S382, kernelContext_45);

#line 1510
            float3 _S384 = vertexNormal_0(kernelContext_45->indices_0[_S343] + vo_3, kernelContext_45);

#line 1510
            float3 _S385 = transformNormal_0(_S340, _S384, kernelContext_45);

#line 1510
            float3 _S386 = vertexNormal_0(kernelContext_45->indices_0[_S346] + vo_3, kernelContext_45);

#line 1510
            float3 _S387 = transformNormal_0(_S340, _S386, kernelContext_45);

#line 1510
            p_11 = shadingPointOffset_0(hit_1, _S342, _S345, _S348, _S383, _S385, _S387, b1_2, b2_2, ng_1) + _S371;

#line 1507
        }
        else
        {

#line 1507
            ns_2 = nOut_0;

#line 1507
            p_11 = _S372;

#line 1507
        }

#line 1518
        if(outside_1)
        {

#line 1518
            n_12 = ns_2;

#line 1518
        }
        else
        {

#line 1518
            n_12 = - ns_2;

#line 1518
        }


        uint _S388 = inst_5 + 2U;

#line 1521
        uint mi_2 = kernelContext_45->instances_0[_S388] * 32U;
        float3 albedo_3 = float3(kernelContext_45->materials_0[mi_2], kernelContext_45->materials_0[mi_2 + 1U], kernelContext_45->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_45->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_45->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_45->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_45->materials_0[mi_2 + 13U]);
        float2 _S389 = float2(1.0f) ;
        float3 _S390 = float3(1.0f) ;

#line 1529
        float3 texEmission_0;

#line 1529
        float3 n_13;

#line 1529
        float3 n_14;

#line 1529
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            float2 uv0_2 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[tri_3] + vo_3)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[tri_3] + vo_3) + 1U]);


            float2 _S391 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S343] + vo_3)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S343] + vo_3) + 1U]) - uv0_2;

#line 1535
            float2 _S392 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S346] + vo_3)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S346] + vo_3) + 1U]) - uv0_2;

#line 1535
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S391 + float2(b2_2)  * _S392;


            float _S393 = _S391.x;

#line 1538
            float _S394 = _S392.y;

#line 1538
            float _S395 = _S393 * _S394;

#line 1538
            float _S396 = _S391.y;

#line 1538
            float _S397 = _S392.x;

#line 1538
            float uvPerWorld_0 = sqrt(abs(_S395 - _S396 * _S397) / max(length(_S351), 9.99999968265522539e-21f));
            float _S398 = st_2->pathLen_0;

#line 1539
            float _S399 = pf_0(27U, kernelContext_45);

#line 1539
            float footprint_1 = _S398 * _S399 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1540
                float3 _S400 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_45);

#line 1540
                albedo_2 = albedo_3 * _S400;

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
                float3 _S401 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_45);

#line 1542
                texRM_0 = _S401.yz;

#line 1542
            }
            else
            {

#line 1542
                texRM_0 = _S389;

#line 1542
            }

            if(texEm_0 > 0U)
            {

#line 1544
                float3 _S402 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_45);

#line 1544
                texEmission_0 = _S402;

#line 1544
            }
            else
            {

#line 1544
                texEmission_0 = _S390;

#line 1544
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S395 - _S397 * _S396;

#line 1549
                float3 _S403 = float3(det_1) ;
                float3 dPdu_1 = (_S349 * float3(_S394)  - _S350 * float3(_S396) ) / _S403;
                float3 dPdv_1 = (_S350 * float3(_S393)  - _S349 * float3(_S397) ) / _S403;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1553
                    _S324 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1553
                }
                else
                {

#line 1553
                    _S324 = false;

#line 1553
                }

#line 1553
                if(_S324)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1557
                        n_13 = - bt_2;

#line 1557
                    }
                    else
                    {

#line 1557
                        n_13 = bt_2;

#line 1557
                    }

#line 1557
                    float3 _S404 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_45);

                    float3 nt_1 = _S404 * float3(2.0f)  - float3(1.0f) ;
                    uint _S405 = mi_2 + 14U;

#line 1560
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_45->materials_0[_S405]))  * tg_3 + float3((nt_1.y * kernelContext_45->materials_0[_S405]))  * n_13 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1561
                        n_14 = ns_4;

#line 1561
                    }
                    else
                    {

#line 1561
                        n_14 = - ns_4;

#line 1561
                    }

#line 1561
                    n_13 = n_14;

#line 1553
                }
                else
                {

#line 1553
                    n_13 = n_12;

#line 1553
                }

#line 1546
            }
            else
            {

#line 1546
                n_13 = n_12;

#line 1546
            }

#line 1530
        }
        else
        {

#line 1530
            n_13 = n_12;

#line 1530
            texEmission_0 = _S390;

#line 1530
            texRM_0 = _S389;

#line 1530
            albedo_2 = albedo_3;

#line 1530
        }

#line 1567
        float woN_0 = dot(n_13, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1568
            n_14 = normalize(n_13 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1568
        }
        else
        {

#line 1568
            n_14 = n_13;

#line 1568
        }


        float3 _S406 = float3(kernelContext_45->materials_0[mi_2 + 3U], kernelContext_45->materials_0[mi_2 + 4U], kernelContext_45->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1573
            uint _S407 = emitMask_0(_S338, kernelContext_45);

#line 1573
            uint _S408 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_45);

#line 1573
            _S324 = (_S407 & _S408) == 0U;

#line 1573
        }
        else
        {

#line 1573
            _S324 = false;

#line 1573
        }

#line 1573
        float3 le_1;

#line 1573
        if(_S324)
        {

#line 1573
            le_1 = float3(0.0f) ;

#line 1573
        }
        else
        {

#line 1573
            le_1 = _S406;

#line 1573
        }

#line 1573
        bool _S409;

#line 1573
        bool _S410;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_45->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1579
                _S409 = eb_0 != 0U;

#line 1579
            }
            else
            {

#line 1579
                _S409 = false;

#line 1579
            }

#line 1579
            if(_S409)
            {
                uint e_2 = (eb_0 - 1U + _S339) * 16U;
                float _S411 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1583
                    _S410 = _S373;

#line 1583
                }
                else
                {

#line 1583
                    _S410 = false;

#line 1583
                }

#line 1583
                if(_S410)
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
                float pl_1 = wB_0 * kernelContext_45->emitters_0[e_2 + 13U] * _S352 * _S352 / (kernelContext_45->emitters_0[e_2 + 12U] * _S411);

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
            float3 _S412 = thr_1 * le_1 * float3(wB_0) ;

#line 1586
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S412, kernelContext_45);
            if(_S373)
            {

#line 1587
                _S410 = st_2->gi_0;

#line 1587
            }
            else
            {

#line 1587
                _S410 = false;

#line 1587
            }

#line 1587
            if(_S410)
            {


                uint _S413 = restirScratch_0(pixel_8) + 18U;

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
                    float device* _S414 = kernelContext_45->restir_0+(_S413 + k_6);

#line 1593
                    *_S414 = *_S414 + _S412[k_6];

#line 1592
                    k_6 = k_6 + 1U;

#line 1592
                }

#line 1587
            }

#line 1575
        }

#line 1596
        float metallic_1 = kernelContext_45->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_45->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_45->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_45->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_45->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1601
            _S409 = transmission_2 > 0.0f;

#line 1601
        }
        else
        {

#line 1601
            _S409 = false;

#line 1601
        }

#line 1601
        float eta_2;

#line 1601
        float sss_0;

#line 1601
        float3 thr_2;

#line 1601
        if(_S409)
        {


            if(chan_2 < int(0))
            {
                float _S415 = Rng_next_0(&rng_6);

#line 1607
                int _S416 = min(int(_S415 * 3.0f), int(2));
                if(_S416 == int(0))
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
                if(_S416 == int(1))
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
                if(_S416 == int(2))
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
                chan_1 = _S416;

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
        if(_S373)
        {

#line 1614
            _S410 = st_2->gi_0;

#line 1614
        }
        else
        {

#line 1614
            _S410 = false;

#line 1614
        }

#line 1614
        bool _S417;

#line 1614
        if(_S410)
        {

#line 1614
            _S417 = transmission_2 > 0.0f;

#line 1614
        }
        else
        {

#line 1614
            _S417 = false;

#line 1614
        }

#line 1614
        if(_S417)
        {

#line 1615
            *(kernelContext_45->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1614
        }

        float _S418 = max(rough_1 * rough_1, 0.0010000000474974513f);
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
            sss_0 = kernelContext_45->materials_0[mi_2 + 24U];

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
            sssRad_1 = float3(kernelContext_45->materials_0[mi_2 + 25U], kernelContext_45->materials_0[mi_2 + 26U], kernelContext_45->materials_0[mi_2 + 27U]);

#line 1620
        }
        else
        {

#line 1620
            sssRad_1 = float3(0.0f) ;

#line 1620
        }
        float _S419 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1621
        bool _S420;
        if(sssCompiled_0)
        {

#line 1622
            _S420 = outside_1;

#line 1622
        }
        else
        {

#line 1622
            _S420 = false;

#line 1622
        }

#line 1622
        bool _S421;

#line 1622
        if(_S420)
        {

#line 1622
            _S421 = sss_0 > 0.0010000000474974513f;

#line 1622
        }
        else
        {

#line 1622
            _S421 = false;

#line 1622
        }

#line 1622
        bool _S422;

#line 1622
        if(_S421)
        {

#line 1622
            _S422 = _S419 > 9.9999997473787516e-06f;

#line 1622
        }
        else
        {

#line 1622
            _S422 = false;

#line 1622
        }

#line 1622
        bool _S423;

#line 1622
        if(_S422)
        {

#line 1622
            _S423 = metallic_1 < 0.99900001287460327f;

#line 1622
        }
        else
        {

#line 1622
            _S423 = false;

#line 1622
        }

#line 1622
        bool useRwSss_0;

#line 1622
        if(_S423)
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
        basis_0(n_14, &T_2, &B_2);
        float _S424 = max(dot(wo_1, n_14), 9.9999997473787516e-05f);

#line 1627
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S424);
        float fSel_1 = fresnelDielectric_0(_S424, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S418;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1639
        bool _S425;
        if(kernelContext_45->params_0[int(29)] != 0U)
        {

#line 1640
            _S425 = transmission_2 > 0.0f;

#line 1640
        }
        else
        {

#line 1640
            _S425 = false;

#line 1640
        }

#line 1640
        bool _S426;

#line 1640
        if(_S425)
        {

#line 1640
            _S426 = rough_1 > 0.0f;

#line 1640
        }
        else
        {

#line 1640
            _S426 = false;

#line 1640
        }

#line 1640
        if(_S426)
        {

#line 1640
            float _S427 = dielectricAlbedo_0(_S424, rough_1, wB_0, outside_1, kernelContext_45);
            (&surf_3)->tComp_0 = 1.0f / max(_S427, 0.10000000149011612f);

#line 1640
        }

#line 1640
        float _S428;


        if(outside_1)
        {

#line 1643
            _S428 = kernelContext_45->materials_0[mi_2 + 15U];

#line 1643
        }
        else
        {

#line 1643
            _S428 = 0.0f;

#line 1643
        }

#line 1643
        (&surf_3)->coat_0 = _S428;
        uint _S429 = mi_2 + 16U;

#line 1644
        (&surf_3)->coatAlpha_0 = max(kernelContext_45->materials_0[_S429] * kernelContext_45->materials_0[_S429], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S424, 1.5f);
        (&surf_3)->coatP_0 = _S428 * coatF_0;

#line 1646
        float3 _S430;
        if(outside_1)
        {

#line 1647
            _S430 = float3(kernelContext_45->materials_0[mi_2 + 18U], kernelContext_45->materials_0[mi_2 + 19U], kernelContext_45->materials_0[mi_2 + 20U]);

#line 1647
        }
        else
        {

#line 1647
            _S430 = float3(0.0f) ;

#line 1647
        }

#line 1647
        (&surf_3)->sheenColor_0 = _S430;
        float _S431 = max(_S430.x, max(_S430.y, _S430.z));
        float _S432 = max(kernelContext_45->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S432 * _S432;

#line 1650
        float _S433;
        if(_S431 > 0.0f)
        {

#line 1651
            float _S434 = sheenAlbedo_0(_S424, _S432, kernelContext_45);

#line 1651
            _S433 = _S431 * _S434;

#line 1651
        }
        else
        {

#line 1651
            _S433 = 0.0f;

#line 1651
        }

#line 1651
        (&surf_3)->sheenP_0 = _S433;

#line 1651
        bool _S435;

#line 1658
        if(sssCompiled_0)
        {

#line 1658
            _S435 = sssEff_0 > 0.0f;

#line 1658
        }
        else
        {

#line 1658
            _S435 = false;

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
        float3 p_12;

#line 1658
        float3 n_15;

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
        if(_S435)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S436 = Rng_next_0(&rng_6);

#line 1662
            if(_S436 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1664
                thread float3 ngExit_1;

#line 1664
                thread float3 nExit_1;

#line 1664
                thread float3 rwThr_1;

#line 1664
                bool _S437 = randomWalkSss_0(_S338, hit_1, ng_1, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_45);
                if(!_S437)
                {

#line 1665
                    alive_0 = false;

#line 1665
                    thr_1 = thr_2;
                    break;
                }


                float3 _S438 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S439 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1678
                (&surf_3)->albedo_1 = _S390;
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
                p_12 = _S438;

#line 1685
                n_15 = nExit_1;

#line 1685
                woL_7 = _S439;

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
                albedo_4 = _S390;

#line 1662
            }
            else
            {

#line 1690
                float _S440 = 1.0f - sssEff_0;
                float _S441 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1691
                metallic_2 = metallic_1;

#line 1691
                transmission_3 = transmission_2;

#line 1691
                p_12 = p_11;

#line 1691
                n_15 = n_14;

#line 1691
                woL_7 = woL_6;

#line 1691
                diffSurfaceShare_0 = _S440;

#line 1691
                neeSurfaceScale_0 = _S441;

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
            p_12 = p_11;

#line 1658
            n_15 = n_14;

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
        bool _S442;

#line 1697
        if(nrcCompiled_0)
        {

#line 1697
            _S442 = kernelContext_45->params_0[int(44)] != 0U;

#line 1697
        }
        else
        {

#line 1697
            _S442 = false;

#line 1697
        }

#line 1697
        bool _S443;

#line 1697
        if(_S442)
        {

#line 1697
            _S443 = _S373;

#line 1697
        }
        else
        {

#line 1697
            _S443 = false;

#line 1697
        }

#line 1697
        bool _S444;

#line 1697
        if(_S443)
        {

#line 1697
            _S444 = cls_4 == 0U;

#line 1697
        }
        else
        {

#line 1697
            _S444 = false;

#line 1697
        }

#line 1697
        bool _S445;

#line 1697
        if(_S444)
        {

#line 1697
            _S445 = !st_2->gi_0;

#line 1697
        }
        else
        {

#line 1697
            _S445 = false;

#line 1697
        }

#line 1697
        bool _S446;

#line 1697
        if(_S445)
        {

#line 1697
            bool _S447 = nrcFallback_0(pixel_8, kernelContext_45);

#line 1697
            _S446 = !_S447;

#line 1697
        }
        else
        {

#line 1697
            _S446 = false;

#line 1697
        }

#line 1697
        bool _S448;
        if(_S446)
        {

#line 1698
            _S448 = metallic_2 == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S448 = false;

#line 1698
        }

#line 1698
        bool _S449;

#line 1698
        if(_S448)
        {

#line 1698
            _S449 = transmission_3 == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S449 = false;

#line 1698
        }

#line 1698
        bool _S450;

#line 1698
        if(_S449)
        {

#line 1698
            _S450 = ((&surf_3)->coat_0) == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S450 = false;

#line 1698
        }

#line 1698
        bool _S451;

#line 1698
        if(_S450)
        {

#line 1698
            _S451 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1698
        }
        else
        {

#line 1698
            _S451 = false;

#line 1698
        }

#line 1698
        bool nrcCut_0;

#line 1698
        if(_S451)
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
            if(k_6 < _S335)
            {
            }
            else
            {

#line 1702
                break;
            }
            uint o_7 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_45->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_45->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_45->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_45->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1709
                if(_S334)
                {

#line 1709
                    _S327 = depth_4 == 0U;

#line 1709
                }
                else
                {

#line 1709
                    _S327 = false;

#line 1709
                }

#line 1709
                _S327 = !_S327;

#line 1709
            }
            else
            {

#line 1709
                _S327 = false;

#line 1709
            }

#line 1709
            if(_S327)
            {

#line 1710
                k_6 = k_6 + 1U;

#line 1702
                continue;
            }

#line 1712
            uint _S452 = kernelContext_45->lights_0[o_7 + 14U];

#line 1712
            uint _S453 = recvMask_0(_S338, kernelContext_45);

#line 1712
            if((_S452 & _S453) == 0U)
            {

#line 1713
                k_6 = k_6 + 1U;

#line 1702
                continue;
            }

#line 1717
            if(kernelContext_45->lights_0[o_7] == 1U)
            {

#line 1717
                _S328 = true;

#line 1717
            }
            else
            {

#line 1717
                _S328 = virt_0;

#line 1717
            }

#line 1717
            if(_S328)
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
                float3 toL_1 = vec_0 - p_12;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S454 = o_7 + 15U;

#line 1730
                if(kernelContext_45->lights_0[_S454] != 0U)
                {

#line 1730
                    float _S455 = iesFactor_0(kernelContext_45->lights_0[_S454] - 1U, - wi_7, kernelContext_45);

#line 1730
                    wi_6 = li_1 * float3(_S455) ;

#line 1730
                }
                else
                {

#line 1730
                    wi_6 = li_1;

#line 1730
                }

                if(kernelContext_45->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_45->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_45->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_45->lights_0[o_7 + 12U]))));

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
            float c_12 = dot(n_15, wi_6);
            if(c_12 > 0.0f)
            {

#line 1740
                bool _S456 = occluded_0(p_12, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_45);


                if(_S334)
                {

#line 1743
                    track_0 = depth_4 == 0U;

#line 1743
                }
                else
                {

#line 1743
                    track_0 = false;

#line 1743
                }
                bool _S457 = !_S456;

#line 1744
                if(_S457)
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
                    float3 _S458 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1746
                    thread Surface_0 _S459 = surf_3;

#line 1746
                    Lobes_0 _S460 = evalLobes_0(&_S459, woL_7, _S458, kernelContext_45);

#line 1746
                    thread Lobes_0 l_4 = _S460;
                    float3 _S461 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1747
                    (&l_4)->diffuse_0 = _S461;
                    float3 cd_1 = thr_4 * _S461 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S457)
                    {

#line 1750
                        _S329 = !virt_0;

#line 1750
                    }
                    else
                    {

#line 1750
                        _S329 = false;

#line 1750
                    }

#line 1750
                    if(_S329)
                    {

#line 1750
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_1 + cs_1, cd_1, cs_1, kernelContext_45);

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
                        if(_S456)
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
                        uint _S462 = kernelContext_45->lights_0[o_7 + 13U];

#line 1757
                        float3 _S463 = float3(c_12) ;

#line 1757
                        float3 _S464 = cd_1 / _S463;

#line 1757
                        float3 _S465 = cs_1 / _S463;

#line 1757
                        if(_S456)
                        {

#line 1757
                            _S325 = 0.0f;

#line 1757
                        }
                        else
                        {

#line 1757
                            _S325 = 1.0f;

#line 1757
                        }

#line 1757
                        if(_S456)
                        {

#line 1757
                            _S326 = 0.0f;

#line 1757
                        }
                        else
                        {

#line 1757
                            _S326 = c_12;

#line 1757
                        }

#line 1757
                        addSlot_0(pixel_8, _S462, _S464, _S465, wi_6, _S325, _S326, kernelContext_45);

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
        uint _S466 = _S338 + 1U;

#line 1766
        uint objMat_4 = packObjMat_0(_S466, kernelContext_45->instances_0[_S388] + 1U);

#line 1766
        float _S467 = pf_0(11U, kernelContext_45);

#line 1766
        float _S468 = pf_0(15U, kernelContext_45);

#line 1766
        float _S469 = pf_0(19U, kernelContext_45);
        float3 camOrg_0 = float3(_S467, _S468, _S469);

#line 1767
        float _S470 = pf_0(10U, kernelContext_45);

#line 1767
        float _S471 = pf_0(14U, kernelContext_45);

#line 1767
        float _S472 = pf_0(18U, kernelContext_45);

        float _S473 = max(dot(p_12 - camOrg_0, - float3(_S470, _S471, _S472)), 0.0f);
        if(restirCompiled_0)
        {

#line 1770
            _S327 = depth_4 == 0U;

#line 1770
        }
        else
        {

#line 1770
            _S327 = false;

#line 1770
        }

#line 1770
        if(_S327)
        {

#line 1770
            _S328 = kernelContext_45->params_0[int(36)] != 0U;

#line 1770
        }
        else
        {

#line 1770
            _S328 = false;

#line 1770
        }

#line 1770
        bool _S474;

#line 1770
        bool suits_0;

#line 1770
        bool ok_0;

#line 1770
        bool reDI_0;

#line 1770
        bool reGI_0;

#line 1770
        if(_S328)
        {

#line 1770
            float _S475 = pf_0(3U, kernelContext_45);

            if(_S475 == 0.0f)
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
                _S329 = sssEff_0 <= 0.0099999997764825821f;

#line 1772
            }
            else
            {

#line 1772
                _S329 = false;

#line 1772
            }

#line 1772
            if(_S329)
            {

#line 1772
                _S474 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1772
            }
            else
            {

#line 1772
                _S474 = false;

#line 1772
            }
            if(_S474)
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
                ok_0 = (kernelContext_45->params_0[int(36)] & 1U) != 0U;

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
                track_0 = (kernelContext_45->params_0[int(36)] & 2U) != 0U;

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
                reGI_0 = !_S334;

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
                restirGbuffer_0(pixel_8, p_12, n_15, _S473, (&surf_3)->alpha_3, objMat_4, kernelContext_45);


                if(reGI_0)
                {

#line 1782
                    thread Surface_0 _S476 = surf_3;

#line 1782
                    restirGIPrepare_0(pixel_8, objMat_4, p_12, n_15, _S473, &_S476, T_2, B_2, woL_7, &rng_6, kernelContext_45);

#line 1782
                }

#line 1779
            }
            else
            {

#line 1779
                restirClear_0(pixel_8, kernelContext_45);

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
            uint _S477 = recvMask_0(_S338, kernelContext_45);

#line 1788
            thread Surface_0 _S478 = surf_3;

#line 1788
            RestirPick_0 _S479 = restirDI_0(pixel_8, _S477, objMat_4, p_12, n_15, _S473, &_S478, T_2, B_2, woL_7, &rng_6, kernelContext_45);


            if(_S479.valid_0)
            {


                uint _S480 = _S479.e_1 - 1U;

#line 1795
                uint _S481 = recvMask_0(_S338, kernelContext_45);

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
                bool _S482 = restirLight_0(_S480, _S481, _S479.x_6, p_12, n_15, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_45);


                bool _S483 = !_S479.occ_0;

#line 1797
                if(_S483)
                {

#line 1797
                    chooseEnv_0 = true;

#line 1797
                }
                else
                {

#line 1797
                    chooseEnv_0 = _S334;

#line 1797
                }

#line 1797
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1799
                    thread Surface_0 _S484 = surf_3;

#line 1799
                    float _S485 = restirMis_0(&_S484, woL_7, wiL_6, plsa_5);

#line 1799
                    thread Surface_0 _S486 = surf_3;

#line 1799
                    Lobes_0 _S487 = evalLobes_0(&_S486, woL_7, wiL_6, kernelContext_45);

#line 1799
                    float3 _S488 = float3((_S485 * _S479.W_0)) ;


                    float3 cd_2 = thr_4 * _S487.diffuse_0 * g_4 * _S488;
                    float3 cs_2 = thr_4 * _S487.specular_1 * g_4 * _S488;
                    if(_S483)
                    {

#line 1804
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_45);

#line 1804
                    }

                    if(_S334)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S479.occ_0)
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
                        float3 _S489 = cd_2 / float3(cosi_5) ;

#line 1811
                        float3 _S490 = cs_2 / float3(cosi_5) ;

#line 1811
                        float3 _S491 = wi_8;

#line 1811
                        if(_S479.occ_0)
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
                        if(_S479.occ_0)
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
                        addSlot_0(pixel_8, 3U, _S489, _S490, _S491, vv_0, us_0, kernelContext_45);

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
            _S329 = !chooseEnv_0;

#line 1821
        }
        else
        {

#line 1821
            _S329 = false;

#line 1821
        }

#line 1821
        if(_S329)
        {

#line 1821
            _S474 = !reDI_0;

#line 1821
        }
        else
        {

#line 1821
            _S474 = false;

#line 1821
        }

#line 1821
        if(_S474)
        {
            float ue_1 = Rng_next_0(&rng_6);
            float ua_1 = Rng_next_0(&rng_6);
            float ub_1 = Rng_next_0(&rng_6);

            uint e_3 = sampleAlias_0(kernelContext_45->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_8 = float3(kernelContext_45->emitters_0[e_3], kernelContext_45->emitters_0[e_3 + 1U], kernelContext_45->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_45->emitters_0[e_3 + 3U], kernelContext_45->emitters_0[e_3 + 4U], kernelContext_45->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_45->emitters_0[e_3 + 6U], kernelContext_45->emitters_0[e_3 + 7U], kernelContext_45->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_8 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_12;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_8, c_13 - a_8)), wi_9));
            float cosi_6 = dot(n_15, wi_9);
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
                uint _S492 = (as_type<uint>((kernelContext_45->emitters_0[e_3 + 14U])));

#line 1839
                uint _S493 = recvMask_0(_S338, kernelContext_45);

#line 1839
                ok_0 = (_S492 & _S493) != 0U;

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
                bool _S494 = occluded_0(p_12, wi_9, dist_7 * 0.99900001287460327f, kernelContext_45);


                if(_S334)
                {

#line 1842
                    track_0 = depth_4 == 0U;

#line 1842
                }
                else
                {

#line 1842
                    track_0 = false;

#line 1842
                }
                bool _S495 = !_S494;

#line 1843
                if(_S495)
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
                    float pl_2 = (1.0f - wDist_0) * kernelContext_45->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_45->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1846
                    thread Surface_0 _S496 = surf_3;

#line 1846
                    float _S497 = reflectivePdf_0(&_S496, woL_7, wiL_7);

                    if(nrcCut_0)
                    {

#line 1848
                        vv_0 = 1.0f;

#line 1848
                    }
                    else
                    {

#line 1848
                        float _S498 = pl_2 * pl_2;

#line 1848
                        vv_0 = _S498 / (_S498 + _S497 * _S497);

#line 1848
                    }
                    float3 le_2 = float3(kernelContext_45->emitters_0[e_3 + 9U], kernelContext_45->emitters_0[e_3 + 10U], kernelContext_45->emitters_0[e_3 + 11U]);

#line 1849
                    thread Surface_0 _S499 = surf_3;

#line 1849
                    Lobes_0 _S500 = evalLobes_0(&_S499, woL_7, wiL_7, kernelContext_45);
                    thread Lobes_0 l_5 = _S500;
                    float3 _S501 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1851
                    (&l_5)->diffuse_0 = _S501;

#line 1851
                    float3 _S502 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S501 * le_2 / _S502 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_4 * (&l_5)->specular_1 * le_2 / _S502 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S495)
                    {

#line 1854
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_3 + cs_3, cd_3, cs_3, kernelContext_45);

#line 1854
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S494)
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
                        float3 _S503 = float3(cosi_6) ;
                        float3 _S504 = cd_3 / _S503;

#line 1861
                        float3 _S505 = cs_3 / _S503;

#line 1861
                        if(_S494)
                        {

#line 1861
                            _S325 = 0.0f;

#line 1861
                        }
                        else
                        {

#line 1861
                            _S325 = 1.0f;

#line 1861
                        }

#line 1861
                        if(_S494)
                        {

#line 1861
                            _S326 = 0.0f;

#line 1861
                        }
                        else
                        {

#line 1861
                            _S326 = cosi_6;

#line 1861
                        }

#line 1861
                        addSlot_0(pixel_8, 3U, _S504, _S505, wi_9, _S325, _S326, kernelContext_45);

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
            float3 _S506 = envSample_0(e1_1, e2_1, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_45);

            float cosi_7 = dot(n_15, _S506);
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
                bool _S507 = occluded_0(p_12, _S506, 1.00000001504746622e+30f, kernelContext_45);


                if(_S334)
                {

#line 1880
                    track_0 = depth_4 == 0U;

#line 1880
                }
                else
                {

#line 1880
                    track_0 = false;

#line 1880
                }
                bool _S508 = !_S507;

#line 1881
                if(_S508)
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
                    float3 wiL_8 = float3(dot(_S506, T_2), dot(_S506, B_2), cosi_7);

#line 1884
                    thread Surface_0 _S509 = surf_3;

#line 1884
                    float _S510 = reflectivePdf_0(&_S509, woL_7, wiL_8);

                    if(nrcCut_0)
                    {

#line 1886
                        vv_0 = 1.0f;

#line 1886
                    }
                    else
                    {

#line 1886
                        float _S511 = pl_3 * pl_3;

#line 1886
                        vv_0 = _S511 / (_S511 + _S510 * _S510);

#line 1886
                    }

#line 1886
                    thread Surface_0 _S512 = surf_3;

#line 1886
                    Lobes_0 _S513 = evalLobes_0(&_S512, woL_7, wiL_8, kernelContext_45);
                    thread Lobes_0 l_6 = _S513;
                    float3 _S514 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1888
                    (&l_6)->diffuse_0 = _S514;

#line 1888
                    float3 _S515 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S514 * leE_0 / _S515 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_6)->specular_1 * leE_0 / _S515 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S508)
                    {

#line 1891
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_4 + cs_4, cd_4, cs_4, kernelContext_45);

#line 1891
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S507)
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
                        if(kernelContext_45->params_0[int(41)] == 0U)
                        {

#line 1898
                            float3 _S516 = float3(cosi_7) ;
                            float3 _S517 = cd_4 / _S516;

#line 1899
                            float3 _S518 = cs_4 / _S516;

#line 1899
                            if(_S507)
                            {

#line 1899
                                _S325 = 0.0f;

#line 1899
                            }
                            else
                            {

#line 1899
                                _S325 = 1.0f;

#line 1899
                            }

#line 1899
                            if(_S507)
                            {

#line 1899
                                _S326 = 0.0f;

#line 1899
                            }
                            else
                            {

#line 1899
                                _S326 = cosi_7;

#line 1899
                            }

#line 1899
                            addSlot_0(pixel_8, 3U, _S517, _S518, _S506, _S325, _S326, kernelContext_45);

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

            float3 _S519 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 1908
            float3 _S520 = nrcQuery_0(p_12, n_15, kernelContext_45);

#line 1908
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S519 * _S520, kernelContext_45);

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
            float _S521 = pBase_0 * (1.0f - metallic_2);

#line 1932
            float pTrans_0 = _S521 * transmission_3;
            float pSpec_0 = _S521 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_7 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_0 = dot(woL_7, h_7);
                float3 wiL_9 = float3((2.0f * woh_0))  * h_7 - woL_7;
                float _S522 = wiL_9.z;
                float3 _S523 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S522, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1941
                ok_0 = _S522 > 0.0f;

#line 1941
                lobeCls_0 = 1U;

#line 1941
                track_0 = false;

#line 1941
                wi_6 = wiL_9;

#line 1941
                li_0 = _S523;

#line 1935
            }
            else
            {

#line 1943
                float _S524 = pCoat_0 + pSheen_0;

#line 1943
                if(uLobe_0 < _S524)
                {
                    float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                    float _S525 = wiL_10.z;

#line 1947
                    float3 _S526 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S525, normalize(woL_7 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S525 * (&surf_3)->sheenP_0)) ;

#line 1947
                    ok_0 = true;

#line 1947
                    lobeCls_0 = 1U;

#line 1947
                    track_0 = false;

#line 1947
                    wi_6 = wiL_10;

#line 1947
                    li_0 = _S526;

#line 1943
                }
                else
                {



                    float _S527 = _S524 + pMetal_0;

#line 1949
                    if(uLobe_0 < _S527)
                    {
                        float3 h_8 = sampleVndf_0(woL_7, _S418, u1_3, u2_3);
                        float woh_1 = dot(woL_7, h_8);
                        float3 wiL_11 = float3((2.0f * woh_1))  * h_8 - woL_7;
                        float _S528 = wiL_11.z;

#line 1954
                        bool _S529 = _S528 > 0.0f;
                        float3 _S530 = schlick_0(albedo_4, woh_1);

#line 1955
                        float _S531 = woL_7.z;

#line 1955
                        thread Surface_0 _S532 = surf_3;

#line 1955
                        float3 _S533 = multiscatterFactor_0(&_S532, _S531, kernelContext_45);

#line 1955
                        float3 _S534 = _S530 * _S533 * float3(G1_0(max(_S528, 0.0f), _S418)) ;

#line 1955
                        ok_0 = _S529;

#line 1955
                        lobeCls_0 = 1U;

#line 1955
                        track_0 = false;

#line 1955
                        wi_6 = wiL_11;

#line 1955
                        li_0 = _S534;

#line 1949
                    }
                    else
                    {

#line 1957
                        float _S535 = _S527 + pTrans_0;

#line 1957
                        if(uLobe_0 < _S535)
                        {
                            float3 h_9 = sampleVndf_0(woL_7, _S418, u1_3, u2_3);
                            float woh_2 = dot(woL_7, h_9);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_12 = float3((2.0f * woh_2))  * h_9 - woL_7;
                                float _S536 = wiL_12.z;
                                float3 _S537 = float3((G1_0(max(_S536, 0.0f), _S418) * (&surf_3)->tComp_0)) ;

#line 1965
                                ok_0 = _S536 > 0.0f;

#line 1965
                                lobeCls_0 = 1U;

#line 1965
                                track_0 = false;

#line 1965
                                wi_6 = wiL_12;

#line 1965
                                li_0 = _S537;

#line 1961
                            }
                            else
                            {

#line 1969
                                float r_8 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 1970
                                float3 _S538 = float3(r_8) ;
                                float3 wiL_13 = - woL_7 * _S538 + float3((r_8 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_9;
                                float _S539 = wiL_13.z;

#line 1972
                                if(_S539 < 0.0f)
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


                                float3 _S540 = albedo_4 * float3(G1_0(max(- _S539, 0.0f), _S418))  * _S538 * _S538 * float3((&surf_3)->tComp_0) ;

#line 1975
                                lobeCls_0 = 2U;

#line 1975
                                track_0 = true;

#line 1975
                                wi_6 = wiL_13;

#line 1975
                                li_0 = _S540;

#line 1961
                            }

#line 1957
                        }
                        else
                        {

#line 1978
                            if(uLobe_0 < (_S535 + pSpec_0))
                            {
                                float3 h_10 = sampleVndf_0(woL_7, _S418, u1_3, u2_3);
                                float woh_3 = dot(woL_7, h_10);
                                float3 wiL_14 = float3((2.0f * woh_3))  * h_10 - woL_7;
                                float _S541 = wiL_14.z;
                                float3 _S542 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S541, 0.0f), _S418))) ;

#line 1984
                                ok_0 = _S541 > 0.0f;

#line 1984
                                lobeCls_0 = 1U;

#line 1984
                                wi_6 = wiL_14;

#line 1984
                                li_0 = _S542;

#line 1978
                            }
                            else
                            {

#line 1988
                                float3 _S543 = cosineLocal_0(u1_3, u2_3);

#line 1988
                                ok_0 = true;

#line 1988
                                lobeCls_0 = 0U;

#line 1988
                                wi_6 = _S543;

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
                float _S544 = Rng_next_0(&rng_6);

#line 1995
                vv_0 = _S544;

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
                float _S545 = Rng_next_0(&rng_6);

#line 1996
                us_0 = _S545;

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
                float3 h_11 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_4 = dot(woL_7, h_11);
                float3 wiL_15 = float3((2.0f * woh_4))  * h_11 - woL_7;
                float _S546 = wiL_15.z;
                float3 _S547 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S546, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2003
                ok_0 = _S546 > 0.0f;

#line 2003
                lobeCls_0 = 1U;

#line 2003
                track_0 = false;

#line 2003
                wi_6 = wiL_15;

#line 2003
                li_0 = _S547;

#line 1997
            }
            else
            {

#line 2005
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_16 = cosineLocal_0(u1_3, u2_3);

                    float _S548 = wiL_16.z;

#line 2010
                    float3 _S549 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S548, normalize(woL_7 + wiL_16).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S548 * (&surf_3)->sheenP_0)) ;

#line 2010
                    ok_0 = true;

#line 2010
                    lobeCls_0 = 1U;

#line 2010
                    track_0 = false;

#line 2010
                    wi_6 = wiL_16;

#line 2010
                    li_0 = _S549;

#line 2005
                }
                else
                {

#line 2012
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_12 = sampleVndf_0(woL_7, _S418, u1_3, u2_3);
                        float woh_5 = dot(woL_7, h_12);
                        float3 wiL_17 = float3((2.0f * woh_5))  * h_12 - woL_7;
                        float _S550 = wiL_17.z;

#line 2017
                        bool _S551 = _S550 > 0.0f;
                        float3 _S552 = schlick_0(albedo_4, woh_5);

#line 2018
                        float _S553 = woL_7.z;

#line 2018
                        thread Surface_0 _S554 = surf_3;

#line 2018
                        float3 _S555 = multiscatterFactor_0(&_S554, _S553, kernelContext_45);

#line 2018
                        float3 _S556 = _S552 * _S555 * float3(G1_0(max(_S550, 0.0f), _S418)) ;

#line 2018
                        ok_0 = _S551;

#line 2018
                        lobeCls_0 = 1U;

#line 2018
                        track_0 = false;

#line 2018
                        wi_6 = wiL_17;

#line 2018
                        li_0 = _S556;

#line 2012
                    }
                    else
                    {

#line 2020
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_13 = sampleVndf_0(woL_7, _S418, u1_3, u2_3);
                            float woh_6 = dot(woL_7, h_13);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_18 = float3((2.0f * woh_6))  * h_13 - woL_7;
                                float _S557 = wiL_18.z;
                                float3 _S558 = float3((G1_0(max(_S557, 0.0f), _S418) * (&surf_3)->tComp_0)) ;

#line 2028
                                ok_0 = _S557 > 0.0f;

#line 2028
                                lobeCls_0 = 1U;

#line 2028
                                track_0 = false;

#line 2028
                                wi_6 = wiL_18;

#line 2028
                                li_0 = _S558;

#line 2024
                            }
                            else
                            {

#line 2032
                                float r_9 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2033
                                float3 _S559 = float3(r_9) ;
                                float3 wiL_19 = - woL_7 * _S559 + float3((r_9 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_13;
                                float _S560 = wiL_19.z;

#line 2035
                                if(_S560 < 0.0f)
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



                                float3 _S561 = albedo_4 * float3(G1_0(max(- _S560, 0.0f), _S418))  * _S559 * _S559 * float3((&surf_3)->tComp_0) ;

#line 2039
                                lobeCls_0 = 2U;

#line 2039
                                track_0 = true;

#line 2039
                                wi_6 = wiL_19;

#line 2039
                                li_0 = _S561;

#line 2024
                            }

#line 2020
                        }
                        else
                        {

#line 2042
                            if(u3_1 < fSel_2)
                            {
                                float3 h_14 = sampleVndf_0(woL_7, _S418, u1_3, u2_3);
                                float woh_7 = dot(woL_7, h_14);
                                float3 wiL_20 = float3((2.0f * woh_7))  * h_14 - woL_7;
                                float _S562 = wiL_20.z;
                                float3 _S563 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S562, 0.0f), _S418))) ;

#line 2048
                                ok_0 = _S562 > 0.0f;

#line 2048
                                lobeCls_0 = 1U;

#line 2048
                                wi_6 = wiL_20;

#line 2048
                                li_0 = _S563;

#line 2042
                            }
                            else
                            {

#line 2052
                                float3 _S564 = cosineLocal_0(u1_3, u2_3);

#line 2052
                                ok_0 = true;

#line 2052
                                lobeCls_0 = 0U;

#line 2052
                                wi_6 = _S564;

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
        if(depth_4 == 0U)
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
            thread Surface_0 _S565 = surf_3;

#line 2062
            float _S566 = reflectivePdf_0(&_S565, woL_7, wi_6);

#line 2062
            vv_0 = _S566;

#line 2062
        }

#line 2062
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S466;

        float3 dir_3 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_15);

        float side_0 = dot(dir_3, ng_2);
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
            dir_2 = dir_3;

#line 2068
            cls_4 = cls_5;

#line 2068
            alive_0 = false;

#line 2068
            thr_1 = thr_4;
            break;
        }

#line 2069
        float3 _S567;
        if(side_0 > 0.0f)
        {

#line 2070
            _S567 = p_12;

#line 2070
        }
        else
        {

#line 2070
            _S567 = hit_2 - ng_2 * _S370;

#line 2070
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_45->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S568 = Rng_next_0(&rng_6);

#line 2076
            if(_S568 > pr_1)
            {

#line 2076
                org_2 = _S567;

#line 2076
                dir_2 = dir_3;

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
        uint _S569 = once_0 + 1U;

#line 1366
        cls_4 = cls_5;

#line 1366
        dir_2 = dir_3;

#line 1366
        org_2 = _S567;

#line 1366
        chan_2 = chan_1;

#line 1366
        once_0 = _S569;

#line 1366
    }

#line 2081
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 2087
        _S324 = st_2->gi_0;

#line 2087
    }
    else
    {

#line 2087
        _S324 = false;

#line 2087
    }

#line 2087
    if(_S324)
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
            *(kernelContext_45->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_45->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2091
            k_6 = k_6 + 1U;

#line 2091
        }

#line 2096
        *(kernelContext_45->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2087
    }

#line 2098
    return alive_0;
}


#line 2122
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_46)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_46->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_46->restir_0+so_3);
    float m_1 = *(kernelContext_46->restir_0+(so_3 + 1U)) + 1.0f;
    float _S570 = *(kernelContext_46->restir_0+(so_3 + 2U));
    float3 _S571 = float3(*(kernelContext_46->restir_0+(so_3 + 3U)), *(kernelContext_46->restir_0+(so_3 + 4U)), *(kernelContext_46->restir_0+(so_3 + 5U)));
    float3 _S572 = float3(*(kernelContext_46->restir_0+(so_3 + 6U)), *(kernelContext_46->restir_0+(so_3 + 7U)), *(kernelContext_46->restir_0+(so_3 + 8U)));
    float3 _S573 = float3(*(kernelContext_46->restir_0+(so_3 + 9U)), *(kernelContext_46->restir_0+(so_3 + 10U)), *(kernelContext_46->restir_0+(so_3 + 11U)));
    float3 _S574 = float3(*(kernelContext_46->restir_0+(so_3 + 12U)), *(kernelContext_46->restir_0+(so_3 + 13U)), *(kernelContext_46->restir_0+(so_3 + 14U)));
    float _S575 = *(kernelContext_46->restir_0+(so_3 + 15U));

#line 2133
    float _S576 = *(kernelContext_46->restir_0+(so_3 + 16U));

#line 2133
    float _S577 = *(kernelContext_46->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_46->restir_0+(so_3 + 18U)), *(kernelContext_46->restir_0+(so_3 + 19U)), *(kernelContext_46->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_46->restir_0+(so_3 + 21U));

#line 2135
    bool own_0;
    if((as_type<uint>((*(kernelContext_46->restir_0+(so_3 + 22U))))) != 0U)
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
            (&r_10)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_46->params_0[int(6)] * 2246822507U + 4660U + kernelContext_46->params_0[int(43)] * 1759714724U)));
            float _S578 = Rng_next_0(&r_10);

#line 2149
            if((_S578 * wsum_7) < wOwn_0)
            {


                float3 _S579 = float3(*(kernelContext_46->restir_0+(co_3 + 16U)), *(kernelContext_46->restir_0+(co_3 + 17U)), *(kernelContext_46->restir_0+(co_3 + 18U)));
                float3 _S580 = float3(*(kernelContext_46->restir_0+(co_3 + 19U)), *(kernelContext_46->restir_0+(co_3 + 20U)), *(kernelContext_46->restir_0+(co_3 + 21U)));
                if(_S575 > 9.9999997473787516e-05f)
                {

#line 2155
                    pSel_2 = giTotal_0.x / _S575;

#line 2155
                }
                else
                {

#line 2155
                    pSel_2 = 0.0f;

#line 2155
                }

#line 2155
                if(_S576 > 9.9999997473787516e-05f)
                {

#line 2155
                    wsum_6 = giTotal_0.y / _S576;

#line 2155
                }
                else
                {

#line 2155
                    wsum_6 = 0.0f;

#line 2155
                }

#line 2155
                if(_S577 > 9.9999997473787516e-05f)
                {

#line 2155
                    W_1 = giTotal_0.z / _S577;

#line 2155
                }
                else
                {

#line 2155
                    W_1 = 0.0f;

#line 2155
                }

#line 2155
                float3 _S581 = float3(pSel_2, wsum_6, W_1);

#line 2155
                pSel_2 = pOwn_0;

#line 2155
                lSel_2 = _S581;

#line 2155
                cSel_2 = cOwn_0;

#line 2155
                xSel_2 = _S579;

#line 2155
                nSel_2 = _S580;

#line 2149
            }
            else
            {

#line 2149
                pSel_2 = _S570;

#line 2149
                lSel_2 = _S574;

#line 2149
                cSel_2 = _S571;

#line 2149
                xSel_2 = _S572;

#line 2149
                nSel_2 = _S573;

#line 2149
            }

#line 2149
            wsum_6 = wsum_7;

#line 2143
        }
        else
        {

#line 2143
            pSel_2 = _S570;

#line 2143
            lSel_2 = _S574;

#line 2143
            cSel_2 = _S571;

#line 2143
            xSel_2 = _S572;

#line 2143
            nSel_2 = _S573;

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
        pSel_2 = _S570;

#line 2160
        lSel_2 = _S574;

#line 2160
        cSel_2 = _S571;

#line 2160
        xSel_2 = _S572;

#line 2160
        nSel_2 = _S573;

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


        float3 _S582 = float3(0.0f) ;

#line 2170
        W_1 = 0.0f;

#line 2170
        lSel_2 = _S582;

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
        *(kernelContext_46->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_46->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_46->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2173
        k_9 = k_9 + 1U;

#line 2173
    }

#line 2179
    *(kernelContext_46->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_46->restir_0+(co_3 + 26U)) = m_1;
    float device* _S583 = kernelContext_46->restir_0+(co_3 + 27U);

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
    *_S583 = (as_type<float>((k_9)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_47)
{

#line 2186
    Parts_0 _S584 = st_3->parts_0;

#line 2186
    float _S585 = st_3->visLit_0;

#line 2186
    float _S586 = st_3->visTotal_0;

#line 2186
    float3 _S587 = (&st_3->parts_0)->total_0;

#line 2186
    float3 radiance_0;

#line 2192
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2197
            *(kernelContext_47->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2196
        }

#line 2196
        float3 _S588 = giFinish_0(_S587, pixel_10, kernelContext_47);

#line 2196
        radiance_0 = _S588;

#line 2192
    }
    else
    {

#line 2192
        radiance_0 = _S587;

#line 2192
    }

#line 2192
    bool _S589;

#line 2200
    if(any(isnan(radiance_0)))
    {

#line 2200
        _S589 = true;

#line 2200
    }
    else
    {

#line 2200
        _S589 = any(isinf(radiance_0));

#line 2200
    }

#line 2200
    Parts_0 parts_1;

#line 2200
    float visLit_1;

#line 2200
    float visTotal_1;

#line 2200
    if(_S589)
    {
        float3 _S590 = float3(0.0f) ;

#line 2202
        radiance_0 = _S590;

#line 2202
        (&parts_1)->total_0 = _S590;

#line 2202
        (&parts_1)->directDiffuse_0 = _S590;

#line 2202
        (&parts_1)->indirectDiffuse_0 = _S590;

#line 2202
        (&parts_1)->specular_0 = _S590;

#line 2202
        (&parts_1)->transmission_0 = _S590;

#line 2202
        (&parts_1)->emission_0 = _S590;

#line 2202
        visLit_1 = 0.0f;

#line 2202
        visTotal_1 = 0.0f;

#line 2200
    }
    else
    {

#line 2200
        parts_1 = _S584;

#line 2200
        visLit_1 = _S585;

#line 2200
        visTotal_1 = _S586;

#line 2200
    }

#line 2208
    uint o_8 = 3U * pixel_10;
    float device* _S591 = kernelContext_47->accum_0+o_8;

#line 2209
    *_S591 = *_S591 + radiance_0.x;
    uint _S592 = o_8 + 1U;

#line 2210
    float device* _S593 = kernelContext_47->accum_0+_S592;

#line 2210
    *_S593 = *_S593 + radiance_0.y;
    uint _S594 = o_8 + 2U;

#line 2211
    float device* _S595 = kernelContext_47->accum_0+_S594;

#line 2211
    *_S595 = *_S595 + radiance_0.z;
    if(kernelContext_47->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        float device* _S596 = kernelContext_47->pixelStats_0+o_8;

#line 2215
        *_S596 = *_S596 + 1.0f;
        float device* _S597 = kernelContext_47->pixelStats_0+_S592;

#line 2216
        *_S597 = *_S597 + l_7;
        float device* _S598 = kernelContext_47->pixelStats_0+_S594;

#line 2217
        *_S598 = *_S598 + l_7 * l_7;

#line 2212
    }

#line 2220
    if(kernelContext_47->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S599 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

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
            uint _S600 = lo_1 + 3U * k_10;

#line 2226
            float device* _S601 = kernelContext_47->lighting_0+_S600;

#line 2226
            *_S601 = *_S601 + _S599[k_10].x;
            float device* _S602 = kernelContext_47->lighting_0+(_S600 + 1U);

#line 2227
            *_S602 = *_S602 + _S599[k_10].y;
            float device* _S603 = kernelContext_47->lighting_0+(_S600 + 2U);

#line 2228
            *_S603 = *_S603 + _S599[k_10].z;

#line 2224
            k_10 = k_10 + 1U;

#line 2224
        }

#line 2230
        float device* _S604 = kernelContext_47->lighting_0+(lo_1 + 15U);

#line 2230
        *_S604 = *_S604 + visLit_1;
        float device* _S605 = kernelContext_47->lighting_0+(lo_1 + 16U);

#line 2231
        *_S605 = *_S605 + visTotal_1;

#line 2220
    }

#line 2233
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* accum_1 [[buffer(8)]])
{

#line 9
    thread KernelContext_0 kernelContext_48;

#line 9
    (&kernelContext_48)->params_0 = params_1;

#line 9
    (&kernelContext_48)->pixelStats_0 = pixelStats_1;

#line 9
    (&kernelContext_48)->scene_0 = scene_1;

#line 9
    (&kernelContext_48)->restir_0 = restir_2;

#line 9
    (&kernelContext_48)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_48)->instances_0 = instances_1;

#line 9
    (&kernelContext_48)->indices_0 = indices_1;

#line 9
    (&kernelContext_48)->positions_0 = positions_1;

#line 9
    (&kernelContext_48)->materials_0 = materials_1;

#line 9
    (&kernelContext_48)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_48)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_48)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_48)->lights_0 = lights_1;

#line 9
    (&kernelContext_48)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_48)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_48)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_48)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_48)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_48)->envCond_0 = envCond_1;

#line 9
    (&kernelContext_48)->accum_0 = accum_1;

    uint _S606 = tid_0.x;

#line 11
    bool _S607;

#line 11
    if(_S606 >= params_1[int(0)])
    {

#line 11
        _S607 = true;

#line 11
    }
    else
    {

#line 11
        _S607 = (tid_0.y) >= ((&kernelContext_48)->params_0)[int(1)];

#line 11
    }

#line 11
    if(_S607)
    {

#line 12
        return;
    }

#line 13
    uint _S608 = tid_0.y;

#line 13
    uint _S609 = _S608 * (&kernelContext_48)->params_0[int(0)] + _S606;

#line 13
    uint k_11 = 0U;
    for(;;)
    {

#line 14
        if(k_11 < ((&kernelContext_48)->params_0)[int(35)])
        {
        }
        else
        {

#line 14
            break;
        }
        if((&kernelContext_48)->params_0[int(32)] != 0U)
        {

#line 16
            bool _S610 = pixelActive_0(_S609, &kernelContext_48);

#line 16
            _S607 = !_S610;

#line 16
        }
        else
        {

#line 16
            _S607 = false;

#line 16
        }

#line 16
        if(_S607)
        {

#line 17
            return;
        }

#line 17
        PathState_0 _S611 = generatePathFor_0(_S606, _S608, (&kernelContext_48)->params_0[int(6)] + k_11, &kernelContext_48);
        thread PathState_0 st_4 = _S611;

#line 18
        uint depth_5 = 0U;
        for(;;)
        {

#line 19
            if(depth_5 < ((&kernelContext_48)->params_0)[int(7)])
            {
            }
            else
            {

#line 19
                break;
            }

#line 19
            Hit_0 _S612 = traceClosest_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_48);

#line 19
            thread Hit_0 _S613 = _S612;

#line 19
            bool _S614 = shadePath_0(&st_4, &_S613, depth_5, _S609, &kernelContext_48);

            if(!_S614)
            {

#line 22
                break;
            }

#line 19
            depth_5 = depth_5 + 1U;

#line 19
        }

#line 19
        thread PathState_0 _S615 = st_4;

#line 19
        finishPath_0(&_S615, _S609, &kernelContext_48);

#line 14
        k_11 = k_11 + 1U;

#line 14
    }

#line 26
    return;
}

