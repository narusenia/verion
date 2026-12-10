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


#line 34 "shaders/include/pt_core.slang"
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


#line 93
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 93
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 1684
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S1 = 3U * p_0;

#line 1686
    float device* _S2 = kernelContext_1->pixelStats_0+_S1;

#line 1686
    float n_0 = *_S2;
    if((*_S2) < float(kernelContext_1->params_0[int(34)]))
    {

#line 1688
        return true;
    }

#line 1689
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S1 + 1U)) / n_0;

    float _S3 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S1 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 1691
    float _S4 = pf_0(33U, kernelContext_1);

#line 1691
    return _S3 > (_S4 * max(mean_0, 0.05000000074505806f));
}


#line 76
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


#line 86
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S5 = pcg_0(this_0->state_0);

#line 88
    this_0->state_0 = _S5;
    return float(_S5 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 642
    float _S6 = pf_0(2U, kernelContext_2);

    float _S7 = float(w_1);

#line 644
    float _S8 = float(h_0);

#line 644
    float aspect_0 = _S7 / _S8;
    float _S9 = float(px_0);

#line 645
    float _S10 = Rng_next_0(&rng_1);

#line 645
    float _S11 = 2.0f * (_S9 + _S10) / _S7 - 1.0f;

#line 645
    float _S12 = pf_0(39U, kernelContext_2);

#line 645
    float u_0 = (_S11 + _S12) * aspect_0 * _S6;
    float _S13 = float(py_0);

#line 646
    float _S14 = Rng_next_0(&rng_1);

#line 646
    float _S15 = 1.0f - 2.0f * (_S13 + _S14) / _S8;

#line 646
    float _S16 = pf_0(40U, kernelContext_2);
    float3 _S17 = float3(u_0, (_S15 + _S16) * _S6, -1.0f);

#line 647
    float _S18 = pf_0(4U, kernelContext_2);

#line 647
    float3 focal_0 = _S17 * float3(_S18) ;

#line 647
    float _S19 = pf_0(3U, kernelContext_2);
    float _S20 = Rng_next_0(&rng_1);

#line 648
    float lensR_0 = _S19 * sqrt(_S20);
    float _S21 = Rng_next_0(&rng_1);

#line 649
    float lensA_0 = 6.2831854820251465f * _S21;
    float _S22 = lensR_0 * cos(lensA_0);

#line 650
    float _S23 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S22, _S23, 0.0f));
    thread PathState_0 s_1;

#line 652
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 656
        float st_0 = _S25 * _S24;

#line 656
        float _S26 = pf_0(9U, kernelContext_2);

#line 656
        float _S27 = pf_0(13U, kernelContext_2);

#line 656
        float _S28 = pf_0(17U, kernelContext_2);

#line 663
        float3 _S29 = float3(_S26, _S27, _S28);

#line 663
        float _S30 = pf_0(87U, kernelContext_2);

#line 663
        float _S31 = pf_0(91U, kernelContext_2);

#line 663
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 662
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 662
        float _S34 = pf_0(10U, kernelContext_2);

#line 662
        float _S35 = pf_0(14U, kernelContext_2);

#line 662
        float _S36 = pf_0(18U, kernelContext_2);

#line 668
        float3 _S37 = float3(_S34, _S35, _S36);

#line 668
        float _S38 = pf_0(88U, kernelContext_2);

#line 668
        float _S39 = pf_0(92U, kernelContext_2);

#line 668
        float _S40 = pf_0(96U, kernelContext_2);

#line 667
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 667
        float _S41 = pf_0(11U, kernelContext_2);

#line 667
        float _S42 = pf_0(15U, kernelContext_2);

#line 667
        float _S43 = pf_0(19U, kernelContext_2);

#line 673
        float3 _S44 = float3(_S41, _S42, _S43);

#line 673
        float _S45 = pf_0(89U, kernelContext_2);

#line 673
        float _S46 = pf_0(93U, kernelContext_2);

#line 673
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S22)  + cy_1 * float3(_S23)  + cz_1 * float3(0.0f)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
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
            uint _S48 = 4U * r_0;

#line 687
            uint _S49 = 8U + _S48;

#line 687
            uint _S50 = 9U + _S48;

#line 687
            uint _S51 = 10U + _S48;

#line 687
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * _S22 + (as_type<float>((kernelContext_2->params_0[_S50]))) * _S23 + (as_type<float>((kernelContext_2->params_0[_S51]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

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

#line 704
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 704
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 704
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 704
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 704
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 704
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 627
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


#line 708 "shaders/include/pt_core.slang"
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

#line 717
        bool _S53 = ((&q_0)->next());

#line 717
        if(_S53)
        {
        }
        else
        {

#line 717
            break;
        }

#line 717
    }
    thread Hit_0 h_1;
    uint _S54 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 719
    bool _S55 = _S54 == 1U;

#line 719
    (&h_1)->hit_0 = _S55;

#line 719
    uint _S56;
    if(_S55)
    {

#line 720
        uint _S57 = ((&q_0)->get_committed_instance_id());

#line 720
        _S56 = _S57;

#line 720
    }
    else
    {

#line 720
        _S56 = 0U;

#line 720
    }

#line 720
    (&h_1)->inst_0 = _S56;
    if((&h_1)->hit_0)
    {

#line 721
        uint _S58 = ((&q_0)->get_committed_primitive_id());

#line 721
        _S56 = _S58;

#line 721
    }
    else
    {

#line 721
        _S56 = 0U;

#line 721
    }

#line 721
    (&h_1)->prim_0 = _S56;

#line 721
    float _S59;
    if((&h_1)->hit_0)
    {

#line 722
        float _S60 = ((&q_0)->get_committed_distance());

#line 722
        _S59 = _S60;

#line 722
    }
    else
    {

#line 722
        _S59 = 0.0f;

#line 722
    }

#line 722
    (&h_1)->t_0 = _S59;
    return h_1;
}


#line 57
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 737
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 737
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1105
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_4)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_4->params_0[int(6)] & 1U);
    float _S61 = (as_type<float>((0U)));

#line 1108
    *(kernelContext_4->restir_0+(co_0 + 14U)) = _S61;
    *(kernelContext_4->restir_0+(co_0 + 27U)) = _S61;
    return;
}


#line 95
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_5)
{
    float limit_0 = (as_type<float>((kernelContext_5->params_0[int(83)])));

#line 97
    bool _S62;
    if(depth_0 > 0U)
    {

#line 98
        _S62 = limit_0 > 0.0f;

#line 98
    }
    else
    {

#line 98
        _S62 = false;

#line 98
    }

#line 98
    float3 _S63;

#line 98
    if(_S62)
    {
        float _S64 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S64 > limit_0)
        {

#line 101
            _S63 = c_0 * float3((limit_0 / _S64)) ;

#line 101
        }
        else
        {

#line 101
            _S63 = c_0;

#line 101
        }

#line 98
    }
    else
    {

#line 98
        _S63 = c_0;

#line 98
    }

#line 104
    return _S63;
}


#line 513
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_1, float3 c_1)
{
    if(depth_1 == 0U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_6)
{

#line 489
    float3 _S65 = clampIndirect_0(depth_2, c_2, kernelContext_6);


    this_2->total_0 = this_2->total_0 + _S65;
    Parts_file_0(this_2, depth_2, cls_2, _S65);
    return;
}


#line 281
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_7)
{
    uint w_2 = kernelContext_7->params_0[int(24)];
    uint h_2 = kernelContext_7->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_2)), h_2 - 1U);
    return;
}


#line 274
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_8)
{
    uint o_0 = 3U * (j_1 * kernelContext_8->params_0[int(24)] + i_2);
    return float3(kernelContext_8->envPixels_0[o_0], kernelContext_8->envPixels_0[o_0 + 1U], kernelContext_8->envPixels_0[o_0 + 2U]);
}


#line 214
float lum_0(float3 c_3)
{

#line 214
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 300
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint i_3;

#line 302
    thread uint j_2;

#line 302
    envCoords_0(d_1, &i_3, &j_2, kernelContext_9);

#line 302
    float3 _S66 = envTexel_0(i_3, j_2, kernelContext_9);

    float _S67 = lum_0(_S66);

#line 304
    float _S68 = pf_0(26U, kernelContext_9);

#line 304
    return _S67 * _S68;
}


#line 291
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_10)
{
    thread uint i_4;

#line 293
    thread uint j_3;

#line 293
    envCoords_0(d_2, &i_4, &j_3, kernelContext_10);

#line 293
    float3 _S69 = envTexel_0(i_4, j_3, kernelContext_10);

    return _S69;
}


#line 121
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_11)
{

#line 121
    uint _S70 = 3U * v_2;

#line 121
    return float3(kernelContext_11->positions_0[_S70], kernelContext_11->positions_0[_S70 + 1U], kernelContext_11->positions_0[_S70 + 2U]);
}


#line 123
float3 transformPoint_0(uint base_0, float3 p_1, KernelContext_0 thread* kernelContext_12)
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
        r_1[row_0] = (as_type<float>((kernelContext_12->instances_0[o_1]))) * p_1.x + (as_type<float>((kernelContext_12->instances_0[o_1 + 1U]))) * p_1.y + (as_type<float>((kernelContext_12->instances_0[o_1 + 2U]))) * p_1.z + (as_type<float>((kernelContext_12->instances_0[o_1 + 3U])));

#line 126
        row_0 = row_0 + 1U;

#line 126
    }

#line 131
    return r_1;
}


#line 331
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_13)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_13->texInfo_0[ti_0 + 1U], kernelContext_13->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_13->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_13->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_13->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 549
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_0, KernelContext_0 thread* kernelContext_14)
{
    uint _S71 = instIdx_0 * 16U;

#line 551
    uint mi_0 = kernelContext_14->instances_0[_S71 + 2U] * 24U;
    float op_0 = kernelContext_14->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_14->materials_0[mi_0 + 23U]);

#line 553
    bool _S72;
    if(tex_1 > 0U)
    {

#line 554
        _S72 = op_0 > 0.0f;

#line 554
    }
    else
    {

#line 554
        _S72 = false;

#line 554
    }

#line 554
    float op_1;

#line 554
    if(_S72)
    {
        uint tri_0 = kernelContext_14->instances_0[_S71 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_14->instances_0[_S71];
        float2 uv0_0 = float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0) + 1U]);
        uint _S73 = tri_0 + 1U;
        uint _S74 = tri_0 + 2U;

#line 560
        float3 _S75 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_14);

#line 560
        op_1 = op_0 * _S75.x;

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


#line 738
uint restirScratch_0(uint pixel_2)
{

#line 738
    return pixel_2 * 80U + 56U;
}


#line 146
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_15)
{

#line 146
    uint _S76 = 3U * v_3;

#line 146
    return float3(kernelContext_15->vnormals_0[_S76], kernelContext_15->vnormals_0[_S76 + 1U], kernelContext_15->vnormals_0[_S76 + 2U]);
}


#line 136
float3 transformNormal_0(uint base_1, float3 n_1, KernelContext_0 thread* kernelContext_16)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 141
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 142
        s_2 = -1.0f;

#line 142
    }
    else
    {

#line 142
        s_2 = 1.0f;

#line 142
    }
    return float3(s_2)  * float3(dot(c0_0, n_1), dot(cross(r2_0, r0_0), n_1), dot(cross(r0_0, r1_0), n_1));
}


#line 228
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_17)
{

#line 228
    return kernelContext_17->lights_0[kernelContext_17->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 227
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_18)
{

#line 227
    return kernelContext_18->lights_0[kernelContext_18->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
}


#line 188
void basis_0(float3 n_2, float3 thread* t_1, float3 thread* b_0)
{

#line 188
    float3 a_0;

    if((abs(n_2.x)) > 0.89999997615814209f)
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
    float3 _S77 = normalize(cross(n_2, a_0));

#line 191
    *b_0 = _S77;
    *t_1 = cross(_S77, n_2);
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
    float _S78 = eta_0 * cost_0;

#line 183
    float rs_0 = (cosi_0 - _S78) / (cosi_0 + _S78);
    float _S79 = eta_0 * cosi_0;

#line 184
    float rp_0 = (_S79 - cost_0) / (_S79 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 225
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_19)
{

#line 225
    return (as_type<float>((kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + i_5])));
}


#line 393
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_20)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S80 = min(uint(x_1), 14U);
    uint _S81 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S82 = x_1 - float(_S80);
    float _S83 = y_0 - float(_S81);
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
    uint _S84 = k_0 * 16U * 16U;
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

        uint _S85 = 1280U + (_S84 + ((z0_0 + k_0) * 16U + _S81) * 16U + _S80);

#line 409
        float _S86 = albedoAt_0(_S85, kernelContext_20);

#line 409
        float _S87 = albedoAt_0(_S85 + 1U, kernelContext_20);

#line 409
        float a_1 = mix(_S86, _S87, _S82);
        uint _S88 = _S85 + 16U;

#line 410
        float _S89 = albedoAt_0(_S88, kernelContext_20);

#line 410
        float _S90 = albedoAt_0(_S88 + 1U, kernelContext_20);
        c_4[k_0] = mix(a_1, mix(_S89, _S90, _S82), _S83);

#line 406
        k_0 = k_0 + 1U;

#line 406
    }

#line 413
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_21)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S91 = min(uint(x_2), 14U);
    uint _S92 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S91);
    float fy_0 = y_1 - float(_S92);
    uint _S93 = 1024U + _S92 * 16U + _S91;

#line 425
    float _S94 = albedoAt_0(_S93, kernelContext_21);

#line 425
    float _S95 = albedoAt_0(_S93 + 1U, kernelContext_21);

#line 425
    float a_2 = mix(_S94, _S95, fx_0);
    uint _S96 = 1024U + (_S92 + 1U) * 16U + _S91;

#line 426
    float _S97 = albedoAt_0(_S96, kernelContext_21);

#line 426
    float _S98 = albedoAt_0(_S96 + 1U, kernelContext_21);
    return mix(a_2, mix(_S97, _S98, fx_0), fy_0);
}


#line 59
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 113
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_22)
{
    uint w_3 = kernelContext_22->params_0[int(0)];
    uint _S99 = pixel_3 / w_3;

#line 116
    uint _S100 = _S99 * 32U / kernelContext_22->params_0[int(1)];

#line 116
    uint _S101 = _S100 * 32U;

#line 116
    uint _S102 = pixel_3 % w_3;

#line 116
    uint _S103 = _S102 * 32U / w_3;

#line 116
    uint tile_0 = _S101 + _S103;
    return ((kernelContext_22->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 232
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_23)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 2U])))))));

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

    uint _S104 = min(uint(th_0), 179U);
    uint _S105 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S104);

    uint t_2 = po_0 + 9U;
    uint _S106 = t_2 + _S105 * 181U + _S104;
    uint _S107 = t_2 + (_S105 + 1U) * 181U + _S104;
    return mix(mix((as_type<float>((kernelContext_23->lights_0[_S106]))), (as_type<float>((kernelContext_23->lights_0[_S106 + 1U]))), ft_0), mix((as_type<float>((kernelContext_23->lights_0[_S107]))), (as_type<float>((kernelContext_23->lights_0[_S107 + 1U]))), ft_0), ph_1 - float(_S105));
}


#line 568
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_24)
{
    bool _S108 = kernelContext_24->params_0[int(81)] == 0U;

#line 570
    uint layer_0 = 0U;

#line 570
    float3 _S109 = o_2;

#line 570
    float _S110 = tmax_0;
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
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S109;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S110;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_24->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 580
            bool _S111 = ((&q_1)->next());

#line 580
            if(_S111)
            {
            }
            else
            {

#line 580
                break;
            }

#line 580
        }
        uint _S112 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 581
        if(_S112 != 1U)
        {

#line 582
            return false;
        }

#line 583
        if(_S108)
        {

#line 584
            return true;
        }

#line 585
        uint _S113 = ((&q_1)->get_committed_instance_id());

#line 585
        uint _S114 = ((&q_1)->get_committed_primitive_id());

#line 585
        float2 _S115 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 585
        float _S116 = opacityAt_0(_S113, _S114, _S115, kernelContext_24);
        if(_S116 >= 1.0f)
        {

#line 587
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S109.x))) * 73856093U) ^ ((as_type<uint>((_S109.y))) * 19349663U)) ^ ((as_type<uint>((_S109.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S116)
        {

#line 596
            return true;
        }

#line 597
        float _S117 = ((&q_1)->get_committed_distance());

#line 597
        float adv_0 = _S117 + 9.9999997473787516e-05f;
        float3 _S118 = _S109 + d_4 * float3(adv_0) ;
        float _S119 = _S110 - adv_0;
        if(_S119 <= 0.0f)
        {

#line 601
            return false;
        }

#line 571
        layer_0 = layer_0 + 1U;

#line 571
        _S109 = _S118;

#line 571
        _S110 = _S119;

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
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_25)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S120 = min(uint(x_3), 30U);
    uint _S121 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S120);
    float fy_1 = y_2 - float(_S121);
    uint _S122 = _S121 * 32U + _S120;

#line 375
    float _S123 = albedoAt_0(_S122, kernelContext_25);

#line 375
    float _S124 = albedoAt_0(_S122 + 1U, kernelContext_25);

#line 375
    float a_3 = mix(_S123, _S124, fx_1);
    uint _S125 = (_S121 + 1U) * 32U + _S120;

#line 376
    float _S126 = albedoAt_0(_S125, kernelContext_25);

#line 376
    float _S127 = albedoAt_0(_S125 + 1U, kernelContext_25);
    return mix(a_3, mix(_S126, _S127, fx_1), fy_1);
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
float3 multiscatterFactor_0(const Surface_0 thread* s_3, float cosO_3, KernelContext_0 thread* kernelContext_26)
{
    if(kernelContext_26->params_0[int(29)] == 0U)
    {

#line 387
        return float3(1.0f) ;
    }

#line 387
    float3 _S128 = s_3->albedo_0;

#line 387
    float _S129 = ggxAlbedo_0(cosO_3, s_3->alpha_3, kernelContext_26);
    return float3(1.0f)  + _S128 * float3((1.0f / max(_S129, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_4, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_27)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S130 = max(dot(woL_0, hh_0), 0.0f);

    float _S131 = hh_0.z;

#line 447
    float _S132 = woL_0.z;

#line 447
    float _S133 = wiL_0.z;

#line 447
    float _S134 = 4.0f * _S132;

#line 447
    float core_0 = D_0(_S131, s_4->alpha_3) * G1_0(_S132, s_4->alpha_3) * G1_0(_S133, s_4->alpha_3) / _S134;

#line 447
    float _S135 = s_4->transmission_1;

    thread Lobes_0 l_0;

#line 449
    float _S136 = s_4->metallic_0;

#line 449
    float3 _S137 = s_4->albedo_0;
    float3 _S138 = float3(s_4->metallic_0)  * schlick_0(s_4->albedo_0, _S130);

#line 450
    float3 _S139 = multiscatterFactor_0(s_4, _S132, kernelContext_27);
    float _S140 = 1.0f - _S136;

#line 451
    float _S141 = 1.0f - _S135;

#line 450
    (&l_0)->specular_1 = _S138 * _S139 * float3(core_0)  + float3((_S140 * (_S135 * fresnelDielectric_0(_S130, s_4->eta_1) * s_4->tComp_0 + _S141 * fresnelDielectric_0(_S130, s_4->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S140 * _S141 * (1.0f - s_4->fSel_0)))  * _S137 * float3((_S133 / 3.1415927410125732f)) ;

#line 452
    float _S142 = s_4->sheenP_0;

    if((s_4->sheenP_0) > 0.0f)
    {

#line 454
        float3 _S143 = float3((1.0f - _S142)) ;

        (&l_0)->specular_1 = _S143 * (&l_0)->specular_1 + s_4->sheenColor_0 * float3(sheenCore_0(_S132, _S133, _S131, s_4->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S143;

#line 454
    }

#line 454
    float _S144 = s_4->coat_0;

#line 459
    if((s_4->coat_0) > 0.0f)
    {

#line 459
        float3 _S145 = float3((1.0f - s_4->coatP_0)) ;

#line 465
        (&l_0)->specular_1 = _S145 * (&l_0)->specular_1 + float3((_S144 * fresnelDielectric_0(_S130, 1.5f) * (D_0(_S131, s_4->coatAlpha_0) * G1_0(_S132, s_4->coatAlpha_0) * G1_0(_S133, s_4->coatAlpha_0) / _S134))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S145;

#line 459
    }

#line 468
    return l_0;
}


#line 497
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_3, float3 c_6, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_28)
{
    if(depth_3 > 0U)
    {

#line 499
        float3 _S146 = clampIndirect_0(depth_3, c_6, kernelContext_28);


        this_3->total_0 = this_3->total_0 + _S146;
        Parts_file_0(this_3, depth_3, cls_3, _S146);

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
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_5, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_29)
{

#line 253
    bool _S147;

    if(any(isnan(u_1)))
    {

#line 255
        _S147 = true;

#line 255
    }
    else
    {

#line 255
        _S147 = any(isinf(u_1));

#line 255
    }

#line 255
    if(_S147)
    {

#line 255
        _S147 = true;

#line 255
    }
    else
    {

#line 255
        _S147 = any(isnan(s_5));

#line 255
    }

#line 255
    if(_S147)
    {

#line 255
        _S147 = true;

#line 255
    }
    else
    {

#line 255
        _S147 = any(isinf(s_5));

#line 255
    }

#line 255
    if(_S147)
    {

#line 256
        return;
    }

#line 257
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_5);
    float device* _S148 = kernelContext_29->lighting_0+o_3;

#line 260
    *_S148 = *_S148 + u_1.x;
    float device* _S149 = kernelContext_29->lighting_0+(o_3 + 1U);

#line 261
    *_S149 = *_S149 + u_1.y;
    float device* _S150 = kernelContext_29->lighting_0+(o_3 + 2U);

#line 262
    *_S150 = *_S150 + u_1.z;
    float device* _S151 = kernelContext_29->lighting_0+(o_3 + 3U);

#line 263
    *_S151 = *_S151 + w_4;
    float device* _S152 = kernelContext_29->lighting_0+(o_3 + 4U);

#line 264
    *_S152 = *_S152 + w_4 * r_3;
    float device* _S153 = kernelContext_29->lighting_0+(o_3 + 5U);

#line 265
    *_S153 = *_S153 + s_5.x;
    float device* _S154 = kernelContext_29->lighting_0+(o_3 + 6U);

#line 266
    *_S154 = *_S154 + s_5.y;
    float device* _S155 = kernelContext_29->lighting_0+(o_3 + 7U);

#line 267
    *_S155 = *_S155 + s_5.z;
    float device* _S156 = kernelContext_29->lighting_0+(o_3 + 8U);

#line 268
    *_S156 = *_S156 + wd_0 * wi_0.x;
    float device* _S157 = kernelContext_29->lighting_0+(o_3 + 9U);

#line 269
    *_S157 = *_S157 + wd_0 * wi_0.y;
    float device* _S158 = kernelContext_29->lighting_0+(o_3 + 10U);

#line 270
    *_S158 = *_S158 + wd_0 * wi_0.z;
    float device* _S159 = kernelContext_29->lighting_0+(o_3 + 11U);

#line 271
    *_S159 = *_S159 + wd_0 * lit_0;
    return;
}


#line 740
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 740
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 993
void restirGbuffer_0(uint pixel_5, float3 p_2, float3 n_3, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_30)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_30->params_0[int(6)] & 1U);
    *(kernelContext_30->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_30->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_30->restir_0+(co_1 + 8U)) = p_2.x;
    *(kernelContext_30->restir_0+(co_1 + 9U)) = p_2.y;
    *(kernelContext_30->restir_0+(co_1 + 10U)) = p_2.z;
    *(kernelContext_30->restir_0+(co_1 + 11U)) = n_3.x;
    *(kernelContext_30->restir_0+(co_1 + 12U)) = n_3.y;
    *(kernelContext_30->restir_0+(co_1 + 13U)) = n_3.z;
    *(kernelContext_30->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_30->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 763
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_2, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S160 = Rng_next_0(rng_2);

#line 771
    float angle_0 = _S160 * 6.2831854820251465f;
    float _S161 = Rng_next_0(rng_2);

#line 772
    float rad_0 = sqrt(_S161) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 774
    bool _S162;
    if((*dx_0) != int(0))
    {

#line 775
        _S162 = true;

#line 775
    }
    else
    {

#line 775
        _S162 = (*dy_0) != int(0);

#line 775
    }

#line 775
    return _S162;
}


#line 743
bool restirCompatible_0(uint ro_0, float3 p_3, float3 n_4, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_31)
{
    if((as_type<uint>((*(kernelContext_31->restir_0+(ro_0 + 14U))))) == 0U)
    {

#line 746
        return false;
    }
    if((dot(float3(*(kernelContext_31->restir_0+(ro_0 + 11U)), *(kernelContext_31->restir_0+(ro_0 + 12U)), *(kernelContext_31->restir_0+(ro_0 + 13U))), n_4)) < 0.89999997615814209f)
    {

#line 749
        return false;
    }

#line 750
    if((abs(*(kernelContext_31->restir_0+(ro_0 + 6U)) - alpha_6)) > 0.25f)
    {

#line 751
        return false;
    }

#line 752
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_31->restir_0+(ro_0 + 15U));

#line 754
        bool _S163;

        if((as_type<uint>((*(kernelContext_31->restir_0+(ro_0 + 7U))))) == objMat_1)
        {

#line 756
            _S163 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 756
        }
        else
        {

#line 756
            _S163 = false;

#line 756
        }

#line 755
        return _S163;
    }


    return (length(float3(*(kernelContext_31->restir_0+(ro_0 + 8U)), *(kernelContext_31->restir_0+(ro_0 + 9U)), *(kernelContext_31->restir_0+(ro_0 + 10U))) - p_3)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 471
float3 evalReflective_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_32)
{

#line 471
    Lobes_0 _S164 = evalLobes_0(s_6, woL_1, wiL_1, kernelContext_32);


    return _S164.specular_1 + _S164.diffuse_0;
}


#line 1012
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_4, float3 n_5, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_33)
{
    uint w_5 = kernelContext_33->params_0[int(0)];
    uint _S165 = kernelContext_33->params_0[int(6)] & 1U;
    float _S166 = float(max(kernelContext_33->params_0[int(38)], 1U));



    float3 _S167 = float3(0.0f) ;

#line 1020
    bool hasHistory_0;



    if(kernelContext_33->params_0[int(6)] > 0U)
    {

#line 1024
        hasHistory_0 = true;

#line 1024
    }
    else
    {

#line 1024
        hasHistory_0 = kernelContext_33->params_0[int(99)] != 0U;

#line 1024
    }

#line 1024
    float pSel_0;

#line 1024
    float mTotal_0;

#line 1024
    float wsum_0;

#line 1024
    float3 cSel_0;

#line 1024
    float3 xSel_0;

#line 1024
    float3 nSel_0;

#line 1024
    float3 lSel_0;

#line 1024
    uint k_1;
    if(hasHistory_0)
    {
        if(kernelContext_33->params_0[int(6)] == 0U)
        {

#line 1027
            hasHistory_0 = kernelContext_33->params_0[int(99)] != 0U;

#line 1027
        }
        else
        {

#line 1027
            hasHistory_0 = false;

#line 1027
        }
        uint _S168 = pixel_6 % w_5;

#line 1028
        int nx_0 = int(_S168);
        uint _S169 = pixel_6 / w_5;

#line 1029
        int ny_0 = int(_S169);
        uint _S170 = kernelContext_33->params_0[int(85)];
        int _S171 = int(kernelContext_33->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_33->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_33->params_0[int(43)] * 1759714724U)));

#line 1034
        pSel_0 = 0.0f;

#line 1034
        cSel_0 = _S167;

#line 1034
        xSel_0 = _S167;

#line 1034
        nSel_0 = _S167;

#line 1034
        lSel_0 = _S167;

#line 1034
        k_1 = 0U;

#line 1034
        mTotal_0 = 0.0f;

#line 1034
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1035
            if(k_1 < (1U + _S170))
            {
            }
            else
            {

#line 1035
                break;
            }

#line 1035
            bool _S172;

#line 1035
            bool _S173;

#line 1035
            bool _S174;

#line 1035
            int ny_1;

#line 1035
            int nx_1;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1041
                thread int dy_1;
                bool _S175 = sampleDiskOffset_0(_S171, &nrng_0, &dx_1, &dy_1);

#line 1042
                if(!_S175)
                {

#line 1043
                    k_1 = k_1 + 1U;

#line 1035
                    continue;
                }

#line 1044
                int nx_2 = nx_0 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_2 < int(0))
                {

#line 1046
                    _S172 = true;

#line 1046
                }
                else
                {

#line 1046
                    _S172 = ny_2 < int(0);

#line 1046
                }

#line 1046
                if(_S172)
                {

#line 1046
                    _S173 = true;

#line 1046
                }
                else
                {

#line 1046
                    _S173 = nx_2 >= int(w_5);

#line 1046
                }

#line 1046
                if(_S173)
                {

#line 1046
                    _S174 = true;

#line 1046
                }
                else
                {

#line 1046
                    _S174 = ny_2 >= int(kernelContext_33->params_0[int(1)]);

#line 1046
                }

#line 1046
                if(_S174)
                {

#line 1047
                    k_1 = k_1 + 1U;

#line 1035
                    continue;
                }

#line 1035
                ny_1 = ny_2;

#line 1035
                nx_1 = nx_2;



            }
            else
            {

#line 1039
                ny_1 = ny_0;

#line 1039
                nx_1 = nx_0;

#line 1039
            }

#line 1049
            uint ro_1 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S165 ^ 1U);
            if((as_type<uint>((*(kernelContext_33->restir_0+(ro_1 + 27U))))) == 0U)
            {

#line 1051
                k_1 = k_1 + 1U;

#line 1035
                continue;
            }

#line 1035
            float _S176 = surf_0->alpha_3;

#line 1052
            if(hasHistory_0)
            {

#line 1052
                _S172 = k_1 == 0U;

#line 1052
            }
            else
            {

#line 1052
                _S172 = false;

#line 1052
            }

#line 1052
            bool _S177 = restirCompatible_0(ro_1, p_4, n_5, pHitT_2, _S176, objMat_2, _S172, kernelContext_33);

#line 1052
            if(!_S177)
            {

#line 1053
                k_1 = k_1 + 1U;

#line 1035
                continue;
            }

#line 1054
            float3 pq_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 8U)), *(kernelContext_33->restir_0+(ro_1 + 9U)), *(kernelContext_33->restir_0+(ro_1 + 10U)));
            float3 x2_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 16U)), *(kernelContext_33->restir_0+(ro_1 + 17U)), *(kernelContext_33->restir_0+(ro_1 + 18U)));
            float3 n2_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 19U)), *(kernelContext_33->restir_0+(ro_1 + 20U)), *(kernelContext_33->restir_0+(ro_1 + 21U)));
            float3 l2_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 22U)), *(kernelContext_33->restir_0+(ro_1 + 23U)), *(kernelContext_33->restir_0+(ro_1 + 24U)));
            float _S178 = min(*(kernelContext_33->restir_0+(ro_1 + 26U)), _S166);
            float mTotal_1 = mTotal_0 + _S178;
            float3 toX_0 = x2_0 - p_4;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_5, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 1067
                _S173 = true;

#line 1067
            }
            else
            {

#line 1067
                _S173 = dR_0 < 0.0010000000474974513f;

#line 1067
            }

#line 1067
            if(_S173)
            {

#line 1067
                _S174 = true;

#line 1067
            }
            else
            {

#line 1067
                _S174 = dQ_0 < 0.0010000000474974513f;

#line 1067
            }

#line 1067
            bool _S179;

#line 1067
            if(_S174)
            {

#line 1067
                _S179 = true;

#line 1067
            }
            else
            {

#line 1067
                _S179 = cosR_0 < 0.05000000074505806f;

#line 1067
            }

#line 1067
            bool _S180;

#line 1067
            if(_S179)
            {

#line 1067
                _S180 = true;

#line 1067
            }
            else
            {

#line 1067
                _S180 = cosQ_0 < 0.05000000074505806f;

#line 1067
            }

#line 1067
            if(_S180)
            {

#line 1067
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1035
                continue;
            }

#line 1069
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1069
            bool _S181;
            if(jac_0 > 5.0f)
            {

#line 1070
                _S181 = true;

#line 1070
            }
            else
            {

#line 1070
                _S181 = jac_0 < 0.20000000298023224f;

#line 1070
            }

#line 1070
            if(_S181)
            {

#line 1070
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1035
                continue;
            }

#line 1035
            float3 _S182 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_33);

#line 1072
            float3 c_7 = _S182 * l2_0;
            float phat_0 = lum_0(c_7);

#line 1073
            bool _S183;
            if(phat_0 <= 0.0f)
            {

#line 1074
                _S183 = true;

#line 1074
            }
            else
            {

#line 1074
                _S183 = !isfinite(phat_0);

#line 1074
            }

#line 1074
            bool _S184;

#line 1074
            if(_S183)
            {

#line 1074
                _S184 = true;

#line 1074
            }
            else
            {

#line 1074
                bool _S185 = occluded_0(p_4, wi_1, dR_0 * 0.99900001287460327f, kernelContext_33);

#line 1074
                _S184 = _S185;

#line 1074
            }

#line 1074
            if(_S184)
            {

#line 1074
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1035
                continue;
            }

#line 1076
            float wgt_0 = phat_0 * *(kernelContext_33->restir_0+(ro_1 + 25U)) * _S178 * jac_0;

#line 1076
            bool _S186;
            if(!isfinite(wgt_0))
            {

#line 1077
                _S186 = true;

#line 1077
            }
            else
            {

#line 1077
                _S186 = wgt_0 <= 0.0f;

#line 1077
            }

#line 1077
            if(_S186)
            {

#line 1077
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1035
                continue;
            }

#line 1079
            float wsum_1 = wsum_0 + wgt_0;
            float _S187 = Rng_next_0(rng_3);

#line 1080
            float pSel_1;

#line 1080
            float3 cSel_1;

#line 1080
            float3 xSel_1;

#line 1080
            float3 nSel_1;

#line 1080
            float3 lSel_1;

#line 1080
            if((_S187 * wsum_1) < wgt_0)
            {

#line 1080
                pSel_1 = phat_0;

#line 1080
                cSel_1 = c_7;

#line 1080
                xSel_1 = x2_0;

#line 1080
                nSel_1 = n2_0;

#line 1080
                lSel_1 = l2_0;

#line 1080
            }
            else
            {

#line 1080
                pSel_1 = pSel_0;

#line 1080
                cSel_1 = cSel_0;

#line 1080
                xSel_1 = xSel_0;

#line 1080
                nSel_1 = nSel_0;

#line 1080
                lSel_1 = lSel_0;

#line 1080
            }

#line 1080
            pSel_0 = pSel_1;

#line 1080
            cSel_0 = cSel_1;

#line 1080
            xSel_0 = xSel_1;

#line 1080
            nSel_0 = nSel_1;

#line 1080
            lSel_0 = lSel_1;

#line 1080
            mTotal_0 = mTotal_1;

#line 1080
            wsum_0 = wsum_1;

#line 1035
            k_1 = k_1 + 1U;

#line 1035
        }

#line 1025
    }
    else
    {

#line 1025
        pSel_0 = 0.0f;

#line 1025
        cSel_0 = _S167;

#line 1025
        xSel_0 = _S167;

#line 1025
        nSel_0 = _S167;

#line 1025
        lSel_0 = _S167;

#line 1025
        wsum_0 = 0.0f;

#line 1025
        mTotal_0 = 0.0f;

#line 1025
    }

#line 1090
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_33->restir_0+so_0) = wsum_0;
    *(kernelContext_33->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_33->restir_0+(so_0 + 2U)) = pSel_0;

#line 1093
    k_1 = 0U;
    for(;;)
    {

#line 1094
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1094
            break;
        }
        *(kernelContext_33->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1094
        k_1 = k_1 + 1U;

#line 1094
    }

#line 1101
    *(kernelContext_33->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 307
uint sampleAlias_0(float device* table_0, uint base_2, uint n_6, float u_2)
{
    float x_4 = u_2 * float(n_6);
    uint _S188 = min(uint(x_4), n_6 - 1U);

    uint _S189 = base_2 + 2U * _S188;

#line 312
    uint _S190;

#line 312
    if((x_4 - float(_S188)) < table_0[_S189])
    {

#line 312
        _S190 = _S188;

#line 312
    }
    else
    {

#line 312
        _S190 = (as_type<uint>((table_0[_S189 + 1U])));

#line 312
    }

#line 312
    return _S190;
}


#line 781
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_5, float3 n_7, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_34)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_34->emitters_0[o_4], kernelContext_34->emitters_0[o_4 + 1U], kernelContext_34->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_34->emitters_0[o_4 + 3U], kernelContext_34->emitters_0[o_4 + 4U], kernelContext_34->emitters_0[o_4 + 5U]);
    float3 c_8 = float3(kernelContext_34->emitters_0[o_4 + 6U], kernelContext_34->emitters_0[o_4 + 7U], kernelContext_34->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_5;
    float d2_0 = dot(toL_0, toL_0);
    float _S191 = sqrt(d2_0);

#line 789
    *dist_0 = _S191;
    float3 _S192 = toL_0 / float3(max(_S191, 9.99999997475242708e-07f)) ;

#line 790
    *wi_2 = _S192;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_8 - a_4)), _S192));
    *cosi_1 = dot(n_7, _S192);
    *g_0 = float3(kernelContext_34->emitters_0[o_4 + 9U], kernelContext_34->emitters_0[o_4 + 10U], kernelContext_34->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_34->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_34->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 796
    bool _S193;

    if((*cosi_1) > 0.0f)
    {

#line 798
        _S193 = cosl_0 > 9.9999997473787516e-06f;

#line 798
    }
    else
    {

#line 798
        _S193 = false;

#line 798
    }

#line 798
    if(_S193)
    {

#line 798
        _S193 = d2_0 > 9.999999960041972e-13f;

#line 798
    }
    else
    {

#line 798
        _S193 = false;

#line 798
    }

#line 798
    if(_S193)
    {

#line 798
        _S193 = ((as_type<uint>((kernelContext_34->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 798
    }
    else
    {

#line 798
        _S193 = false;

#line 798
    }

#line 798
    return _S193;
}


#line 528
float reflectivePdf_0(const Surface_0 thread* s_7, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S194 = woL_3.z;

#line 532
    float _S195 = hh_1.z;

#line 532
    float _S196 = 4.0f * _S194;

    float _S197 = 1.0f - s_7->metallic_0;

#line 534
    float _S198 = 1.0f - s_7->transmission_1;
    float _S199 = wiL_2.z;
    float q_2 = (s_7->metallic_0 + _S197 * (s_7->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_7->eta_1) + _S198 * s_7->fSel_0)) * (G1_0(_S194, s_7->alpha_3) * D_0(_S195, s_7->alpha_3) / _S196) + _S197 * _S198 * (1.0f - s_7->fSel_0) * _S199 / 3.1415927410125732f;

#line 536
    float _S200 = s_7->sheenP_0;

#line 536
    float q_3;
    if((s_7->sheenP_0) > 0.0f)
    {

#line 537
        q_3 = (1.0f - _S200) * q_2 + _S200 * _S199 / 3.1415927410125732f;

#line 537
    }
    else
    {

#line 537
        q_3 = q_2;

#line 537
    }

    if((s_7->coat_0) > 0.0f)
    {

#line 539
        q_3 = (1.0f - s_7->coatP_0) * q_3 + s_7->coatP_0 * (G1_0(_S194, s_7->coatAlpha_0) * D_0(_S195, s_7->coatAlpha_0) / _S196);

#line 539
    }

#line 544
    return q_3;
}


#line 802
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 802
    float _S201 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S202 = plsa_1 * plsa_1;

#line 805
    return _S202 / max(_S202 + _S201 * _S201, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 822
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_6, float3 n_8, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_35)
{

#line 822
    uint selE_0;

#line 822
    float q_4;

#line 822
    float phat_1;

#line 822
    float selPhat_0;

#line 822
    float3 selX_0;

#line 822
    bool hasHistory_1;

    uint w_6 = kernelContext_35->params_0[int(0)];
    uint cur_0 = kernelContext_35->params_0[int(6)] & 1U;
    uint _S203 = kernelContext_35->params_0[int(23)];
    float _S204 = float(max(kernelContext_35->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_35->params_0[int(37)], 1U));



    float3 _S205 = float3(0.0f) ;

#line 832
    uint selE_1 = 0U;

#line 832
    float selPhat_1 = 0.0f;

#line 832
    float3 selX_1 = _S205;

#line 832
    uint k_2 = 0U;

#line 832
    float mTotal_2 = 0.0f;

#line 832
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 834
        if(k_2 < (max(kernelContext_35->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 834
            break;
        }
        float ue_0 = Rng_next_0(rng_4);
        float ua_0 = Rng_next_0(rng_4);
        float ub_0 = Rng_next_0(rng_4);
        uint lo_0 = sampleAlias_0(kernelContext_35->emitCdf_0, 0U, _S203, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_35->emitters_0[o_5], kernelContext_35->emitters_0[o_5 + 1U], kernelContext_35->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_35->emitters_0[o_5 + 3U], kernelContext_35->emitters_0[o_5 + 4U], kernelContext_35->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_35->emitters_0[o_5 + 6U], kernelContext_35->emitters_0[o_5 + 7U], kernelContext_35->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_35->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 847
            q_4 = kernelContext_35->emitters_0[o_5 + 13U] / area_0;

#line 847
        }
        else
        {

#line 847
            q_4 = 0.0f;

#line 847
        }
        thread float3 wi_3;

#line 848
        thread float3 g_1;
        thread float dist_1;

#line 849
        thread float cosi_2;

#line 849
        thread float plsa_2;

        if(q_4 > 0.0f)
        {

#line 851
            bool _S206 = restirLight_0(lo_0, recv_1, x_7, p_6, n_8, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_35);

#line 851
            hasHistory_1 = _S206;

#line 851
        }
        else
        {

#line 851
            hasHistory_1 = false;

#line 851
        }

#line 851
        if(hasHistory_1)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 853
            float3 _S207 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_35);
            float _S208 = lum_0(_S207 * g_1);

#line 854
            float _S209 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 854
            phat_1 = _S208 * _S209;

#line 851
        }
        else
        {

#line 851
            phat_1 = 0.0f;

#line 851
        }

#line 856
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S210 = Rng_next_0(rng_4);

#line 861
            if((_S210 * wsum_3) < wgt_1)
            {

#line 861
                selE_0 = lo_0 + 1U;

#line 861
                selPhat_0 = phat_1;

#line 861
                selX_0 = x_7;

#line 861
            }
            else
            {

#line 861
                selE_0 = selE_1;

#line 861
                selPhat_0 = selPhat_1;

#line 861
                selX_0 = selX_1;

#line 861
            }

#line 861
            selE_1 = selE_0;

#line 861
            selPhat_1 = selPhat_0;

#line 861
            selX_1 = selX_0;

#line 861
            wsum_2 = wsum_3;

#line 858
        }

#line 834
        k_2 = k_2 + 1U;

#line 834
        mTotal_2 = mTotal_3;

#line 834
    }

#line 870
    thread array<float3, int(9)> reuseP_0;
    thread array<float3, int(9)> reuseN_0;
    thread array<float, int(9)> reuseM_0;

#line 872
    uint j_4 = 0U;
    for(;;)
    {

#line 873
        if(j_4 < 9U)
        {
        }
        else
        {

#line 873
            break;
        }
        reuseP_0[j_4] = _S205;
        reuseN_0[j_4] = _S205;
        reuseM_0[j_4] = 0.0f;

#line 873
        j_4 = j_4 + 1U;

#line 873
    }

#line 880
    if(kernelContext_35->params_0[int(6)] > 0U)
    {

#line 880
        hasHistory_1 = true;

#line 880
    }
    else
    {

#line 880
        hasHistory_1 = kernelContext_35->params_0[int(99)] != 0U;

#line 880
    }

#line 880
    uint reuseCount_0;
    if(hasHistory_1)
    {
        if(kernelContext_35->params_0[int(6)] == 0U)
        {

#line 883
            hasHistory_1 = kernelContext_35->params_0[int(99)] != 0U;

#line 883
        }
        else
        {

#line 883
            hasHistory_1 = false;

#line 883
        }
        uint _S211 = pixel_7 % w_6;

#line 884
        int nx_3 = int(_S211);
        uint _S212 = pixel_7 / w_6;

#line 885
        int ny_3 = int(_S212);
        uint _S213 = kernelContext_35->params_0[int(85)];
        int _S214 = int(kernelContext_35->params_0[int(84)]);

#line 887
        k_2 = 0U;

#line 887
        reuseCount_0 = 0U;
        for(;;)
        {

#line 888
            if(k_2 < (1U + _S213))
            {
            }
            else
            {

#line 888
                break;
            }

#line 888
            bool _S215;

#line 888
            bool _S216;

#line 888
            bool _S217;

#line 888
            int ny_4;

#line 888
            int nx_4;



            if(k_2 > 0U)
            {
                thread int dx_2;

#line 894
                thread int dy_2;
                bool _S218 = sampleDiskOffset_0(_S214, rng_4, &dx_2, &dy_2);

#line 895
                if(!_S218)
                {

#line 896
                    k_2 = k_2 + 1U;

#line 888
                    continue;
                }

#line 897
                int nx_5 = nx_3 + dx_2;
                int ny_5 = ny_3 + dy_2;
                if(nx_5 < int(0))
                {

#line 899
                    _S215 = true;

#line 899
                }
                else
                {

#line 899
                    _S215 = ny_5 < int(0);

#line 899
                }

#line 899
                if(_S215)
                {

#line 899
                    _S216 = true;

#line 899
                }
                else
                {

#line 899
                    _S216 = nx_5 >= int(w_6);

#line 899
                }

#line 899
                if(_S216)
                {

#line 899
                    _S217 = true;

#line 899
                }
                else
                {

#line 899
                    _S217 = ny_5 >= int(kernelContext_35->params_0[int(1)]);

#line 899
                }

#line 899
                if(_S217)
                {

#line 900
                    k_2 = k_2 + 1U;

#line 888
                    continue;
                }

#line 888
                ny_4 = ny_5;

#line 888
                nx_4 = nx_5;



            }
            else
            {

#line 892
                ny_4 = ny_3;

#line 892
                nx_4 = nx_3;

#line 892
            }

#line 902
            uint ro_2 = restirBase_0(uint(ny_4) * w_6 + uint(nx_4), cur_0 ^ 1U);

#line 902
            float _S219 = surf_2->alpha_3;
            if(hasHistory_1)
            {

#line 903
                _S215 = k_2 == 0U;

#line 903
            }
            else
            {

#line 903
                _S215 = false;

#line 903
            }

#line 903
            bool _S220 = restirCompatible_0(ro_2, p_6, n_8, pHitT_3, _S219, objMat_3, _S215, kernelContext_35);

#line 903
            if(!_S220)
            {

#line 904
                k_2 = k_2 + 1U;

#line 888
                continue;
            }

#line 905
            float _S221 = min(*(kernelContext_35->restir_0+(ro_2 + 5U)), _S204);
            if(_S221 <= 0.0f)
            {

#line 907
                k_2 = k_2 + 1U;

#line 888
                continue;
            }

#line 908
            float3 pp_0 = float3(*(kernelContext_35->restir_0+(ro_2 + 8U)), *(kernelContext_35->restir_0+(ro_2 + 9U)), *(kernelContext_35->restir_0+(ro_2 + 10U)));
            float3 pn_0 = float3(*(kernelContext_35->restir_0+(ro_2 + 11U)), *(kernelContext_35->restir_0+(ro_2 + 12U)), *(kernelContext_35->restir_0+(ro_2 + 13U)));

#line 909
            uint reuseCount_1;
            if(reuseCount_0 < 9U)
            {

#line 910
                uint _S222 = reuseCount_0;



                if(hasHistory_1)
                {

#line 914
                    _S216 = k_2 == 0U;

#line 914
                }
                else
                {

#line 914
                    _S216 = false;

#line 914
                }

#line 914
                if(_S216)
                {

#line 914
                    selX_0 = p_6;

#line 914
                }
                else
                {

#line 914
                    selX_0 = pp_0;

#line 914
                }

#line 914
                reuseP_0[_S222] = selX_0;

#line 914
                uint _S223 = reuseCount_0;
                if(hasHistory_1)
                {

#line 915
                    _S217 = k_2 == 0U;

#line 915
                }
                else
                {

#line 915
                    _S217 = false;

#line 915
                }

#line 915
                float3 _S224;

#line 915
                if(_S217)
                {

#line 915
                    _S224 = n_8;

#line 915
                }
                else
                {

#line 915
                    _S224 = pn_0;

#line 915
                }

#line 915
                reuseN_0[_S223] = _S224;
                reuseM_0[reuseCount_0] = _S221;

#line 916
                reuseCount_1 = reuseCount_0 + 1U;

#line 910
            }
            else
            {

#line 910
                reuseCount_1 = reuseCount_0;

#line 910
            }

#line 919
            uint ei_0 = (as_type<uint>((*(kernelContext_35->restir_0+ro_2))));
            float mTotal_4 = mTotal_2 + _S221;
            if(ei_0 == 0U)
            {

#line 921
                reuseCount_0 = reuseCount_1;

#line 921
                mTotal_2 = mTotal_4;
                k_2 = k_2 + 1U;

#line 888
                continue;
            }

#line 923
            float3 xc_0 = float3(*(kernelContext_35->restir_0+(ro_2 + 1U)), *(kernelContext_35->restir_0+(ro_2 + 2U)), *(kernelContext_35->restir_0+(ro_2 + 3U)));
            thread float3 wi_4;

#line 924
            thread float3 g_2;
            thread float dist_2;

#line 925
            thread float cosi_3;

#line 925
            thread float plsa_3;

#line 925
            bool _S225 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_6, n_8, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_35);

            if(_S225)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 929
                float3 _S226 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_35);
                float _S227 = lum_0(_S226 * g_2);

#line 930
                float _S228 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 930
                q_4 = _S227 * _S228;

#line 927
            }
            else
            {

#line 927
                q_4 = 0.0f;

#line 927
            }

#line 932
            float wgt_2 = q_4 * *(kernelContext_35->restir_0+(ro_2 + 4U)) * _S221;
            if(wgt_2 > 0.0f)
            {

#line 933
                _S216 = isfinite(wgt_2);

#line 933
            }
            else
            {

#line 933
                _S216 = false;

#line 933
            }

#line 933
            if(_S216)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S229 = Rng_next_0(rng_4);

#line 936
                if((_S229 * wsum_4) < wgt_2)
                {

#line 936
                    selE_0 = ei_0;

#line 936
                    phat_1 = q_4;

#line 936
                    selX_0 = xc_0;

#line 936
                }
                else
                {

#line 936
                    selE_0 = selE_1;

#line 936
                    phat_1 = selPhat_1;

#line 936
                    selX_0 = selX_1;

#line 936
                }

#line 936
                selPhat_0 = wsum_4;

#line 933
            }
            else
            {

#line 933
                selE_0 = selE_1;

#line 933
                phat_1 = selPhat_1;

#line 933
                selX_0 = selX_1;

#line 933
                selPhat_0 = wsum_2;

#line 933
            }

#line 933
            selE_1 = selE_0;

#line 933
            selPhat_1 = phat_1;

#line 933
            selX_1 = selX_0;

#line 933
            reuseCount_0 = reuseCount_1;

#line 933
            mTotal_2 = mTotal_4;

#line 933
            wsum_2 = selPhat_0;

#line 888
            k_2 = k_2 + 1U;

#line 888
        }

#line 881
    }
    else
    {

#line 881
        reuseCount_0 = 0U;

#line 881
    }

#line 945
    thread RestirPick_0 r_4;
    if(selE_1 != 0U)
    {

#line 946
        hasHistory_1 = selPhat_1 > 0.0f;

#line 946
    }
    else
    {

#line 946
        hasHistory_1 = false;

#line 946
    }

#line 946
    (&r_4)->valid_0 = hasHistory_1;
    (&r_4)->e_1 = selE_1;
    (&r_4)->x_6 = selX_1;
    (&r_4)->W_0 = 0.0f;
    (&r_4)->occ_0 = false;
    if(hasHistory_1)
    {


        uint _S230 = selE_1 - 1U;

#line 953
        thread float3 wi_5;

#line 953
        thread float3 g_3;
        thread float dist_3;

#line 954
        thread float cosi_4;

#line 954
        thread float plsa_4;

#line 954
        bool _S231 = restirLight_0(_S230, recv_1, selX_1, p_6, n_8, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_35);

#line 954
        bool _S232 = occluded_0(p_6, wi_5, dist_3 * 0.99900001287460327f, kernelContext_35);

        (&r_4)->occ_0 = _S232;
        if(!_S232)
        {

#line 957
            j_4 = 0U;

#line 957
            q_4 = mInit_0;



            for(;;)
            {

#line 961
                if(j_4 < reuseCount_0)
                {
                }
                else
                {

#line 961
                    break;
                }
                float3 qp_0 = reuseP_0[j_4];
                float3 qn_0 = reuseN_0[j_4];
                if((length(reuseP_0[j_4] - p_6)) < 9.9999997473787516e-05f)
                {

#line 965
                    q_4 = q_4 + reuseM_0[j_4];


                    j_4 = j_4 + 1U;

#line 961
                    continue;
                }

#line 970
                thread float3 qwi_0;

#line 970
                thread float3 qg_0;
                thread float qdist_0;

#line 971
                thread float qcosi_0;

#line 971
                thread float qplsa_0;

#line 971
                bool _S233 = restirLight_0(_S230, recv_1, selX_1, qp_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_35);

                if(_S233)
                {

#line 973
                    bool _S234 = occluded_0(qp_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_35);

#line 973
                    hasHistory_1 = !_S234;

#line 973
                }
                else
                {

#line 973
                    hasHistory_1 = false;

#line 973
                }

#line 972
                if(hasHistory_1)
                {

#line 972
                    phat_1 = q_4 + reuseM_0[j_4];

#line 972
                }
                else
                {

#line 972
                    phat_1 = q_4;

#line 972
                }

#line 972
                q_4 = phat_1;

#line 961
                j_4 = j_4 + 1U;

#line 961
            }

#line 978
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 979
                hasHistory_1 = wOut_0 >= 0.0f;

#line 979
            }
            else
            {

#line 979
                hasHistory_1 = false;

#line 979
            }

#line 979
            if(hasHistory_1)
            {

#line 979
                selPhat_1 = wOut_0;

#line 979
            }
            else
            {

#line 979
                selPhat_1 = 0.0f;

#line 979
            }

#line 979
            (&r_4)->W_0 = selPhat_1;

#line 957
        }

#line 951
    }

#line 982
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_35->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_35->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_35->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_35->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S235 = kernelContext_35->restir_0+(co_2 + 4U);

#line 987
    if((&r_4)->occ_0)
    {

#line 987
        selPhat_1 = 0.0f;

#line 987
    }
    else
    {

#line 987
        selPhat_1 = (&r_4)->W_0;

#line 987
    }

#line 987
    *_S235 = selPhat_1;
    *(kernelContext_35->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 315
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_36)
{
    uint w_7 = kernelContext_36->params_0[int(24)];
    uint h_6 = kernelContext_36->params_0[int(25)];
    uint j_5 = sampleAlias_0(kernelContext_36->envMarginal_0, 0U, h_6, u1_0);
    uint i_6 = sampleAlias_0(kernelContext_36->envCond_0, j_5 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_6) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_5) + u4_0) / float(h_6) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 323
    float3 _S236 = envTexel_0(i_6, j_5, kernelContext_36);
    *le_0 = _S236;
    float _S237 = lum_0(_S236);

#line 325
    float _S238 = pf_0(26U, kernelContext_36);

#line 325
    *pdf_0 = _S237 * _S238;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 110
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_37)
{

#line 110
    float _S239 = pf_0(45U, kernelContext_37);

#line 110
    float _S240 = pf_0(46U, kernelContext_37);

#line 110
    float _S241 = pf_0(47U, kernelContext_37);

#line 110
    float _S242 = pf_0(48U, kernelContext_37);

#line 110
    return float4(_S239, _S240, _S241, _S242);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_7, KernelContext_0 thread* kernelContext_38)
{

#line 53
    float4 _S243 = nrcBounds_0(kernelContext_38);

#line 53
    return saturate((p_7 - _S243.xyz) * float3(_S243.w) );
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
    uint _S244 = k_3 & 1U;

#line 47
    uint _S245 = (k_3 >> 1U) & 1U;

#line 47
    uint _S246 = (k_3 >> 2U) & 1U;
    uint3 c_10 = uint3(f_0) + uint3(_S244, _S245, _S246);

#line 48
    float _S247;
    if(_S244 != 0U)
    {

#line 49
        _S247 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S247 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S248;

#line 49
    if(_S245 != 0U)
    {

#line 49
        _S248 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S248 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S249 = _S247 * _S248;

#line 49
    if(_S246 != 0U)
    {

#line 49
        _S247 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S247 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_8 = _S249 * _S247;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_10, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S250;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S250 = x_8;

#line 55
    }
    else
    {

#line 55
        _S250 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S250;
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
NrcAct_0 nrcForward_0(float3 p_8, float3 n_9, KernelContext_0 thread* kernelContext_39)
{

#line 57
    uint k_4;

#line 57
    float f0_1;

    thread NrcAct_0 a_5;

#line 59
    float3 _S251 = nrcUnit_0(p_8, kernelContext_39);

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
            nrcCorner_0(_S251, l_2, k_4, &slot_2, &w_9);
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
        uint _S252 = 2U * l_2;

#line 72
        (&a_5)->x_9[_S252] = f0_1;
        (&a_5)->x_9[_S252 + 1U] = f1_0;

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
        (&a_5)->x_9[16U + k_4] = n_9[k_4];

#line 75
        k_4 = k_4 + 1U;

#line 75
    }

#line 75
    uint j_6 = 0U;

    for(;;)
    {

#line 77
        if(j_6 < 32U)
        {
        }
        else
        {

#line 77
            break;
        }
        float device* _S253 = kernelContext_39->restir_0+(524896U + j_6);

#line 79
        k_4 = 0U;

#line 79
        f0_1 = *_S253;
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
            float s_9 = f0_1 + *(kernelContext_39->restir_0+(524288U + j_6 * 19U + k_4)) * (&a_5)->x_9[k_4];

#line 80
            k_4 = k_4 + 1U;

#line 80
            f0_1 = s_9;

#line 80
        }

        (&a_5)->a1_0[j_6] = max(f0_1, 0.0f);

#line 77
        j_6 = j_6 + 1U;

#line 77
    }

#line 77
    j_6 = 0U;

#line 84
    for(;;)
    {

#line 84
        if(j_6 < 32U)
        {
        }
        else
        {

#line 84
            break;
        }
        float device* _S254 = kernelContext_39->restir_0+(525952U + j_6);

#line 86
        k_4 = 0U;

#line 86
        f0_1 = *_S254;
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
            float s_10 = f0_1 + *(kernelContext_39->restir_0+(524928U + j_6 * 32U + k_4)) * (&a_5)->a1_0[k_4];

#line 87
            k_4 = k_4 + 1U;

#line 87
            f0_1 = s_10;

#line 87
        }

        (&a_5)->a2_1[j_6] = max(f0_1, 0.0f);

#line 84
        j_6 = j_6 + 1U;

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
        float device* _S255 = kernelContext_39->restir_0+(526080U + o_6);

#line 93
        k_4 = 0U;

#line 93
        f0_1 = *_S255;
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
            float s_11 = f0_1 + *(kernelContext_39->restir_0+(525984U + o_6 * 32U + k_4)) * (&a_5)->a2_1[k_4];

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

float3 nrcQuery_0(float3 p_9, float3 n_10, KernelContext_0 thread* kernelContext_40)
{

#line 102
    NrcAct_0 _S256 = nrcForward_0(p_9, n_10, kernelContext_40);

#line 102
    return _S256.y_3;
}


#line 196 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S257 = vh_0.x;

#line 199
    float _S258 = vh_0.y;

#line 199
    float lensq_0 = _S257 * _S257 + _S258 * _S258;

#line 199
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 200
        t1_0 = float3(- _S258, _S257, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_12 = 0.5f * (1.0f + vh_0.z);
    float _S259 = 1.0f - a_6 * a_6;

#line 207
    float b_2 = (1.0f - s_12) * sqrt(_S259) + s_12 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S259 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 148
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 1114
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_8, KernelContext_0 thread* kernelContext_41)
{

#line 1114
    uint k_5;

#line 1114
    int chan_1;

#line 1114
    bool alive_0;

#line 1114
    bool _S260;

#line 1114
    float dist_4;

#line 1114
    float vv_0;

#line 1114
    float us_0;

#line 1114
    float _S261;

#line 1114
    float _S262;

#line 1114
    float3 wi_6;

#line 1114
    float3 li_0;

#line 1114
    bool _S263;

#line 1114
    bool _S264;

#line 1114
    bool chooseEnv_0;

#line 1114
    bool _S265;

#line 1114
    bool track_0;

#line 1114
    float _S266 = pf_0(20U, kernelContext_41);

#line 1114
    float _S267 = pf_0(21U, kernelContext_41);

#line 1114
    float _S268 = pf_0(22U, kernelContext_41);

    float3 _S269 = float3(_S266, _S267, _S268);
    bool _S270 = kernelContext_41->params_0[int(28)] != 0U;
    uint _S271 = kernelContext_41->params_0[int(5)];
    uint emitterCount_0 = kernelContext_41->params_0[int(23)];
    bool hasEnv_0 = kernelContext_41->params_0[int(24)] > 0U;

#line 1120
    float _S272;

    if(hasEnv_0)
    {

#line 1122
        if(emitterCount_0 > 0U)
        {

#line 1122
            _S272 = 0.5f;

#line 1122
        }
        else
        {

#line 1122
            _S272 = 1.0f;

#line 1122
        }

#line 1122
    }
    else
    {

#line 1122
        _S272 = 0.0f;

#line 1122
    }
    thread Rng_0 rng_5;
    (&rng_5)->state_0 = st_2->rng_0;

#line 1124
    uint cls_4 = st_2->cls_0;

#line 1124
    float3 dir_2 = st_2->dir_0;

#line 1124
    float3 org_2 = st_2->org_0;

#line 1124
    int chan_2 = st_2->chan_0;

#line 1124
    uint once_0 = 0U;

#line 1124
    float3 thr_1 = st_2->thr_0;

#line 1131
    for(;;)
    {

#line 1131
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1131
            chan_1 = chan_2;

#line 1131
            alive_0 = true;

#line 1131
            break;
        }

#line 1131
        float wB_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1135
                alive_0 = depth_4 == 0U;

#line 1135
            }
            else
            {

#line 1135
                alive_0 = false;

#line 1135
            }

#line 1135
            if(alive_0)
            {

#line 1135
                alive_0 = kernelContext_41->params_0[int(36)] != 0U;

#line 1135
            }
            else
            {

#line 1135
                alive_0 = false;

#line 1135
            }

#line 1135
            if(alive_0)
            {

#line 1135
                restirClear_0(pixel_8, kernelContext_41);

#line 1135
            }


            if(depth_4 == 0U)
            {

#line 1138
                alive_0 = kernelContext_41->params_0[int(42)] != 0U;

#line 1138
            }
            else
            {

#line 1138
                alive_0 = false;

#line 1138
            }

#line 1138
            if(alive_0)
            {

#line 1138
                chan_1 = chan_2;

#line 1138
                alive_0 = false;


                break;
            }

#line 1141
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S269, kernelContext_41);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1150
                        alive_0 = depth_4 == 1U;

#line 1150
                    }
                    else
                    {

#line 1150
                        alive_0 = false;

#line 1150
                    }

#line 1150
                    if(alive_0)
                    {

#line 1150
                        _S272 = 1.0f;

#line 1150
                    }

#line 1150
                    float _S273 = envPdf_0(dir_2, kernelContext_41);

#line 1150
                    float pl_0 = _S272 * _S273;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1152
                        _S272 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1152
                    }
                    else
                    {

#line 1152
                        _S272 = 1.0f;

#line 1152
                    }

#line 1152
                    wB_0 = _S272;

#line 1148
                }
                else
                {

#line 1148
                    wB_0 = 1.0f;

#line 1148
                }

#line 1148
                float3 _S274 = envRadiance_0(dir_2, kernelContext_41);

#line 1148
                Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S274 * float3(wB_0) , kernelContext_41);

#line 1145
            }

#line 1145
            chan_1 = chan_2;

#line 1145
            alive_0 = false;

#line 1156
            break;
        }

#line 1156
        uint _S275 = hq_0->inst_0;


        uint inst_3 = hq_0->inst_0 * 16U;

#line 1159
        uint _S276 = hq_0->prim_0;
        uint tri_1 = kernelContext_41->instances_0[inst_3 + 1U] + 3U * hq_0->prim_0;
        uint vo_1 = kernelContext_41->instances_0[inst_3];
        uint _S277 = inst_3 + 4U;

#line 1162
        float3 _S278 = vertexPos_0(kernelContext_41->indices_0[tri_1] + vo_1, kernelContext_41);

#line 1162
        float3 _S279 = transformPoint_0(_S277, _S278, kernelContext_41);
        uint _S280 = tri_1 + 1U;

#line 1163
        float3 _S281 = vertexPos_0(kernelContext_41->indices_0[_S280] + vo_1, kernelContext_41);

#line 1163
        float3 _S282 = transformPoint_0(_S277, _S281, kernelContext_41);
        uint _S283 = tri_1 + 2U;

#line 1164
        float3 _S284 = vertexPos_0(kernelContext_41->indices_0[_S283] + vo_1, kernelContext_41);

#line 1164
        float3 _S285 = transformPoint_0(_S277, _S284, kernelContext_41);

        float3 _S286 = _S282 - _S279;

#line 1166
        float3 _S287 = _S285 - _S279;

#line 1166
        float3 _S288 = cross(_S286, _S287);

#line 1166
        float3 nOut_0 = normalize(_S288);
        float3 wo_1 = - dir_2;
        bool outside_1 = (dot(nOut_0, wo_1)) > 0.0f;

#line 1168
        float3 ng_0;
        if(outside_1)
        {

#line 1169
            ng_0 = nOut_0;

#line 1169
        }
        else
        {

#line 1169
            ng_0 = - nOut_0;

#line 1169
        }

#line 1169
        float _S289 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_2 + dir_2 * float3(_S289) ;

#line 1178
        float3 e3_0 = hit_1 - _S279;
        float d11_0 = dot(_S286, _S286);
        float d12_0 = dot(_S286, _S287);
        float d22_0 = dot(_S287, _S287);
        float _S290 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S291 = dot(e3_0, _S286);

#line 1183
        float _S292 = dot(e3_0, _S287);

#line 1183
        float b1_0 = (d22_0 * _S291 - d12_0 * _S292) / _S290;
        float b2_0 = (d11_0 * _S292 - d12_0 * _S291) / _S290;

        if(kernelContext_41->params_0[int(81)] != 0U)
        {

#line 1186
            float _S293 = opacityAt_0(_S275, _S276, float2(b1_0, b2_0), kernelContext_41);


            if(_S293 < 1.0f)
            {

#line 1189
                float _S294 = Rng_next_0(&rng_5);

#line 1189
                alive_0 = _S294 >= _S293;

#line 1189
            }
            else
            {

#line 1189
                alive_0 = false;

#line 1189
            }

#line 1189
            if(alive_0)
            {

#line 1189
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1189
                chan_1 = chan_2;

#line 1189
                alive_0 = true;


                break;
            }

#line 1186
        }

#line 1196
        float3 p_10 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S295 = depth_4 == 1U;

#line 1197
        if(_S295)
        {

#line 1197
            alive_0 = st_2->gi_0;

#line 1197
        }
        else
        {

#line 1197
            alive_0 = false;

#line 1197
        }

#line 1197
        if(alive_0)
        {

            uint _S296 = restirBase_0(pixel_8, kernelContext_41->params_0[int(6)] & 1U);

#line 1200
            k_5 = 0U;
            for(;;)
            {

#line 1201
                if(k_5 < 3U)
                {
                }
                else
                {

#line 1201
                    break;
                }
                *(kernelContext_41->restir_0+(_S296 + 16U + k_5)) = hit_1[k_5];
                *(kernelContext_41->restir_0+(_S296 + 19U + k_5)) = ng_0[k_5];

#line 1201
                k_5 = k_5 + 1U;

#line 1201
            }

#line 1206
            *(kernelContext_41->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1197
        }

#line 1211
        float _S297 = 1.0f - b1_0 - b2_0;

#line 1211
        float3 _S298 = vertexNormal_0(kernelContext_41->indices_0[tri_1] + vo_1, kernelContext_41);

#line 1211
        float3 _S299 = float3(_S297)  * _S298;

#line 1211
        float3 _S300 = vertexNormal_0(kernelContext_41->indices_0[_S280] + vo_1, kernelContext_41);

#line 1211
        float3 _S301 = _S299 + float3(b1_0)  * _S300;

#line 1211
        float3 _S302 = vertexNormal_0(kernelContext_41->indices_0[_S283] + vo_1, kernelContext_41);

#line 1211
        float3 nsObj_0 = _S301 + float3(b2_0)  * _S302;

#line 1211
        float3 ns_0;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1213
            float3 _S303 = transformNormal_0(_S277, nsObj_0, kernelContext_41);

            float3 ns_1 = normalize(_S303);
            if((dot(ns_1, nOut_0)) < 0.0f)
            {

#line 1216
                ns_0 = - ns_1;

#line 1216
            }
            else
            {

#line 1216
                ns_0 = ns_1;

#line 1216
            }

#line 1213
        }
        else
        {

#line 1213
            ns_0 = nOut_0;

#line 1213
        }

#line 1213
        float3 _S304;

#line 1219
        if(outside_1)
        {

#line 1219
            _S304 = ns_0;

#line 1219
        }
        else
        {

#line 1219
            _S304 = - ns_0;

#line 1219
        }

        uint _S305 = inst_3 + 2U;

#line 1221
        uint mi_1 = kernelContext_41->instances_0[_S305] * 24U;
        float3 albedo_1 = float3(kernelContext_41->materials_0[mi_1], kernelContext_41->materials_0[mi_1 + 1U], kernelContext_41->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_41->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_41->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_41->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_41->materials_0[mi_1 + 13U]);
        float2 _S306 = float2(1.0f) ;
        float3 _S307 = float3(1.0f) ;

#line 1229
        float3 albedo_2;

#line 1229
        float3 texEmission_0;

#line 1229
        float3 n_11;

#line 1229
        float3 n_12;

#line 1229
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[tri_1] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S308 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S280] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S280] + vo_1) + 1U]) - uv0_1;

#line 1235
            float2 _S309 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S283] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S283] + vo_1) + 1U]) - uv0_1;

#line 1235
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S308 + float2(b2_0)  * _S309;


            float _S310 = _S308.x;

#line 1238
            float _S311 = _S309.y;

#line 1238
            float _S312 = _S310 * _S311;

#line 1238
            float _S313 = _S308.y;

#line 1238
            float _S314 = _S309.x;

#line 1238
            float uvPerWorld_0 = sqrt(abs(_S312 - _S313 * _S314) / max(length(_S288), 9.99999968265522539e-21f));
            float _S315 = st_2->pathLen_0;

#line 1239
            float _S316 = pf_0(27U, kernelContext_41);

#line 1239
            float footprint_1 = _S315 * _S316 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1240
                float3 _S317 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1240
                albedo_2 = albedo_1 * _S317;

#line 1240
            }
            else
            {

#line 1240
                albedo_2 = albedo_1;

#line 1240
            }

            if(texMR_0 > 0U)
            {

#line 1242
                float3 _S318 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1242
                texRM_0 = _S318.yz;

#line 1242
            }
            else
            {

#line 1242
                texRM_0 = _S306;

#line 1242
            }

            if(texEm_0 > 0U)
            {

#line 1244
                float3 _S319 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1244
                texEmission_0 = _S319;

#line 1244
            }
            else
            {

#line 1244
                texEmission_0 = _S307;

#line 1244
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S312 - _S314 * _S313;

#line 1249
                float3 _S320 = float3(det_0) ;
                float3 dPdu_0 = (_S286 * float3(_S311)  - _S287 * float3(_S313) ) / _S320;
                float3 dPdv_0 = (_S287 * float3(_S310)  - _S286 * float3(_S314) ) / _S320;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1253
                    _S260 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1253
                }
                else
                {

#line 1253
                    _S260 = false;

#line 1253
                }

#line 1253
                if(_S260)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1257
                        n_11 = - bt_0;

#line 1257
                    }
                    else
                    {

#line 1257
                        n_11 = bt_0;

#line 1257
                    }

#line 1257
                    float3 _S321 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_41);

                    float3 nt_0 = _S321 * float3(2.0f)  - float3(1.0f) ;
                    uint _S322 = mi_1 + 14U;

#line 1260
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_41->materials_0[_S322]))  * tg_1 + float3((nt_0.y * kernelContext_41->materials_0[_S322]))  * n_11 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1261
                        n_12 = ns_2;

#line 1261
                    }
                    else
                    {

#line 1261
                        n_12 = - ns_2;

#line 1261
                    }

#line 1261
                    n_11 = n_12;

#line 1253
                }
                else
                {

#line 1253
                    n_11 = _S304;

#line 1253
                }

#line 1246
            }
            else
            {

#line 1246
                n_11 = _S304;

#line 1246
            }

#line 1230
        }
        else
        {

#line 1230
            n_11 = _S304;

#line 1230
            texEmission_0 = _S307;

#line 1230
            texRM_0 = _S306;

#line 1230
            albedo_2 = albedo_1;

#line 1230
        }

#line 1267
        float woN_0 = dot(n_11, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1268
            n_12 = normalize(n_11 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1268
        }
        else
        {

#line 1268
            n_12 = n_11;

#line 1268
        }


        float3 _S323 = float3(kernelContext_41->materials_0[mi_1 + 3U], kernelContext_41->materials_0[mi_1 + 4U], kernelContext_41->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1273
            uint _S324 = emitMask_0(_S275, kernelContext_41);

#line 1273
            uint _S325 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_41);

#line 1273
            _S260 = (_S324 & _S325) == 0U;

#line 1273
        }
        else
        {

#line 1273
            _S260 = false;

#line 1273
        }

#line 1273
        float3 le_1;

#line 1273
        if(_S260)
        {

#line 1273
            le_1 = float3(0.0f) ;

#line 1273
        }
        else
        {

#line 1273
            le_1 = _S323;

#line 1273
        }

#line 1273
        bool _S326;

#line 1273
        bool _S327;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_41->instances_0[inst_3 + 3U];
            if(st_2->misPrev_0)
            {

#line 1279
                _S326 = eb_0 != 0U;

#line 1279
            }
            else
            {

#line 1279
                _S326 = false;

#line 1279
            }

#line 1279
            if(_S326)
            {
                uint e_2 = (eb_0 - 1U + _S276) * 16U;
                float _S328 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1283
                    _S327 = _S295;

#line 1283
                }
                else
                {

#line 1283
                    _S327 = false;

#line 1283
                }

#line 1283
                if(_S327)
                {

#line 1283
                    wB_0 = 1.0f;

#line 1283
                }
                else
                {

#line 1283
                    wB_0 = 1.0f - _S272;

#line 1283
                }

#line 1283
                float pl_1 = wB_0 * kernelContext_41->emitters_0[e_2 + 13U] * _S289 * _S289 / (kernelContext_41->emitters_0[e_2 + 12U] * _S328);

#line 1283
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1279
            }
            else
            {

#line 1279
                wB_0 = 1.0f;

#line 1279
            }

#line 1286
            float3 _S329 = thr_1 * le_1 * float3(wB_0) ;

#line 1286
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S329, kernelContext_41);
            if(_S295)
            {

#line 1287
                _S327 = st_2->gi_0;

#line 1287
            }
            else
            {

#line 1287
                _S327 = false;

#line 1287
            }

#line 1287
            if(_S327)
            {


                uint _S330 = restirScratch_0(pixel_8) + 18U;

#line 1291
                k_5 = 0U;
                for(;;)
                {

#line 1292
                    if(k_5 < 3U)
                    {
                    }
                    else
                    {

#line 1292
                        break;
                    }

#line 1293
                    float device* _S331 = kernelContext_41->restir_0+(_S330 + k_5);

#line 1293
                    *_S331 = *_S331 + _S329[k_5];

#line 1292
                    k_5 = k_5 + 1U;

#line 1292
                }

#line 1287
            }

#line 1275
        }

#line 1296
        float metallic_1 = kernelContext_41->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_41->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_41->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_41->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_41->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1301
            _S326 = transmission_2 > 0.0f;

#line 1301
        }
        else
        {

#line 1301
            _S326 = false;

#line 1301
        }

#line 1301
        float eta_2;

#line 1301
        float _S332;

#line 1301
        float3 thr_2;

#line 1301
        if(_S326)
        {


            if(chan_2 < int(0))
            {
                float _S333 = Rng_next_0(&rng_5);

#line 1307
                int _S334 = min(int(_S333 * 3.0f), int(2));
                if(_S334 == int(0))
                {

#line 1308
                    wB_0 = 1.0f;

#line 1308
                }
                else
                {

#line 1308
                    wB_0 = 0.0f;

#line 1308
                }

#line 1308
                if(_S334 == int(1))
                {

#line 1308
                    eta_2 = 1.0f;

#line 1308
                }
                else
                {

#line 1308
                    eta_2 = 0.0f;

#line 1308
                }

#line 1308
                if(_S334 == int(2))
                {

#line 1308
                    _S332 = 1.0f;

#line 1308
                }
                else
                {

#line 1308
                    _S332 = 0.0f;

#line 1308
                }

#line 1308
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S332));

#line 1308
                chan_1 = _S334;

#line 1308
                thr_2 = thr_3;

#line 1305
            }
            else
            {

#line 1305
                chan_1 = chan_2;

#line 1305
                thr_2 = thr_1;

#line 1305
            }

#line 1305
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1301
        }
        else
        {

#line 1301
            wB_0 = ior_2;

#line 1301
            chan_1 = chan_2;

#line 1301
            thr_2 = thr_1;

#line 1301
        }

#line 1314
        if(_S295)
        {

#line 1314
            _S327 = st_2->gi_0;

#line 1314
        }
        else
        {

#line 1314
            _S327 = false;

#line 1314
        }

#line 1314
        bool _S335;

#line 1314
        if(_S327)
        {

#line 1314
            _S335 = transmission_2 > 0.0f;

#line 1314
        }
        else
        {

#line 1314
            _S335 = false;

#line 1314
        }

#line 1314
        if(_S335)
        {

#line 1315
            *(kernelContext_41->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1314
        }

        float _S336 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1317
            eta_2 = wB_0;

#line 1317
        }
        else
        {

#line 1317
            eta_2 = 1.0f / wB_0;

#line 1317
        }

        thread float3 T_2;

#line 1319
        thread float3 B_2;
        basis_0(n_12, &T_2, &B_2);
        float _S337 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);

#line 1321
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S337);
        float fSel_1 = fresnelDielectric_0(_S337, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S336;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1333
        bool _S338;
        if(kernelContext_41->params_0[int(29)] != 0U)
        {

#line 1334
            _S338 = transmission_2 > 0.0f;

#line 1334
        }
        else
        {

#line 1334
            _S338 = false;

#line 1334
        }

#line 1334
        bool _S339;

#line 1334
        if(_S338)
        {

#line 1334
            _S339 = rough_1 > 0.0f;

#line 1334
        }
        else
        {

#line 1334
            _S339 = false;

#line 1334
        }

#line 1334
        if(_S339)
        {

#line 1334
            float _S340 = dielectricAlbedo_0(_S337, rough_1, wB_0, outside_1, kernelContext_41);
            (&surf_3)->tComp_0 = 1.0f / max(_S340, 0.10000000149011612f);

#line 1334
        }


        if(outside_1)
        {

#line 1337
            _S332 = kernelContext_41->materials_0[mi_1 + 15U];

#line 1337
        }
        else
        {

#line 1337
            _S332 = 0.0f;

#line 1337
        }

#line 1337
        (&surf_3)->coat_0 = _S332;
        uint _S341 = mi_1 + 16U;

#line 1338
        (&surf_3)->coatAlpha_0 = max(kernelContext_41->materials_0[_S341] * kernelContext_41->materials_0[_S341], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S337, 1.5f);
        (&surf_3)->coatP_0 = _S332 * coatF_0;

#line 1340
        float3 _S342;
        if(outside_1)
        {

#line 1341
            _S342 = float3(kernelContext_41->materials_0[mi_1 + 18U], kernelContext_41->materials_0[mi_1 + 19U], kernelContext_41->materials_0[mi_1 + 20U]);

#line 1341
        }
        else
        {

#line 1341
            _S342 = float3(0.0f) ;

#line 1341
        }

#line 1341
        (&surf_3)->sheenColor_0 = _S342;
        float _S343 = max(_S342.x, max(_S342.y, _S342.z));
        float _S344 = max(kernelContext_41->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S344 * _S344;

#line 1344
        float _S345;
        if(_S343 > 0.0f)
        {

#line 1345
            float _S346 = sheenAlbedo_0(_S337, _S344, kernelContext_41);

#line 1345
            _S345 = _S343 * _S346;

#line 1345
        }
        else
        {

#line 1345
            _S345 = 0.0f;

#line 1345
        }

#line 1345
        (&surf_3)->sheenP_0 = _S345;

#line 1345
        bool _S347;



        if(nrcCompiled_0)
        {

#line 1349
            _S347 = kernelContext_41->params_0[int(44)] != 0U;

#line 1349
        }
        else
        {

#line 1349
            _S347 = false;

#line 1349
        }

#line 1349
        bool _S348;

#line 1349
        if(_S347)
        {

#line 1349
            _S348 = _S295;

#line 1349
        }
        else
        {

#line 1349
            _S348 = false;

#line 1349
        }

#line 1349
        bool _S349;

#line 1349
        if(_S348)
        {

#line 1349
            _S349 = cls_4 == 0U;

#line 1349
        }
        else
        {

#line 1349
            _S349 = false;

#line 1349
        }

#line 1349
        bool _S350;

#line 1349
        if(_S349)
        {

#line 1349
            _S350 = !st_2->gi_0;

#line 1349
        }
        else
        {

#line 1349
            _S350 = false;

#line 1349
        }

#line 1349
        bool _S351;

#line 1349
        if(_S350)
        {

#line 1349
            bool _S352 = nrcFallback_0(pixel_8, kernelContext_41);

#line 1349
            _S351 = !_S352;

#line 1349
        }
        else
        {

#line 1349
            _S351 = false;

#line 1349
        }

#line 1349
        bool _S353;
        if(_S351)
        {

#line 1350
            _S353 = metallic_1 == 0.0f;

#line 1350
        }
        else
        {

#line 1350
            _S353 = false;

#line 1350
        }

#line 1350
        bool _S354;

#line 1350
        if(_S353)
        {

#line 1350
            _S354 = transmission_2 == 0.0f;

#line 1350
        }
        else
        {

#line 1350
            _S354 = false;

#line 1350
        }

#line 1350
        bool _S355;

#line 1350
        if(_S354)
        {

#line 1350
            _S355 = ((&surf_3)->coat_0) == 0.0f;

#line 1350
        }
        else
        {

#line 1350
            _S355 = false;

#line 1350
        }

#line 1350
        bool nrcCut_0;

#line 1350
        if(_S355)
        {

#line 1350
            nrcCut_0 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1350
        }
        else
        {

#line 1350
            nrcCut_0 = false;

#line 1350
        }

#line 1350
        k_5 = 0U;



        for(;;)
        {

#line 1354
            if(k_5 < _S271)
            {
            }
            else
            {

#line 1354
                break;
            }
            uint o_7 = k_5 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_41->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_41->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_41->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_41->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1361
                if(_S270)
                {

#line 1361
                    _S263 = depth_4 == 0U;

#line 1361
                }
                else
                {

#line 1361
                    _S263 = false;

#line 1361
                }

#line 1361
                _S263 = !_S263;

#line 1361
            }
            else
            {

#line 1361
                _S263 = false;

#line 1361
            }

#line 1361
            if(_S263)
            {

#line 1362
                k_5 = k_5 + 1U;

#line 1354
                continue;
            }

#line 1364
            uint _S356 = kernelContext_41->lights_0[o_7 + 14U];

#line 1364
            uint _S357 = recvMask_0(_S275, kernelContext_41);

#line 1364
            if((_S356 & _S357) == 0U)
            {

#line 1365
                k_5 = k_5 + 1U;

#line 1354
                continue;
            }

#line 1369
            if(kernelContext_41->lights_0[o_7] == 1U)
            {

#line 1369
                _S264 = true;

#line 1369
            }
            else
            {

#line 1369
                _S264 = virt_0;

#line 1369
            }

#line 1369
            if(_S264)
            {

#line 1369
                wi_6 = - normalize(vec_0);

#line 1369
                dist_4 = 1.00000001504746622e+30f;

#line 1369
                li_0 = col_0;

#line 1369
            }
            else
            {

#line 1377
                float3 toL_1 = vec_0 - p_10;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S358 = o_7 + 15U;

#line 1382
                if(kernelContext_41->lights_0[_S358] != 0U)
                {

#line 1382
                    float _S359 = iesFactor_0(kernelContext_41->lights_0[_S358] - 1U, - wi_7, kernelContext_41);

#line 1382
                    wi_6 = li_1 * float3(_S359) ;

#line 1382
                }
                else
                {

#line 1382
                    wi_6 = li_1;

#line 1382
                }

                if(kernelContext_41->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_41->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_41->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_41->lights_0[o_7 + 12U]))));

#line 1387
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1384
                }
                else
                {

#line 1384
                    li_0 = wi_6;

#line 1384
                }

#line 1384
                wi_6 = wi_7;

#line 1384
                dist_4 = dist_5;

#line 1369
            }

#line 1391
            float c_11 = dot(n_12, wi_6);
            if(c_11 > 0.0f)
            {

#line 1392
                bool _S360 = occluded_0(p_10, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_41);


                if(_S270)
                {

#line 1395
                    track_0 = depth_4 == 0U;

#line 1395
                }
                else
                {

#line 1395
                    track_0 = false;

#line 1395
                }
                bool _S361 = !_S360;

#line 1396
                if(_S361)
                {

#line 1396
                    chooseEnv_0 = true;

#line 1396
                }
                else
                {

#line 1396
                    chooseEnv_0 = track_0;

#line 1396
                }

#line 1396
                if(chooseEnv_0)
                {
                    float3 _S362 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_11);

#line 1398
                    thread Surface_0 _S363 = surf_3;

#line 1398
                    Lobes_0 _S364 = evalLobes_0(&_S363, woL_6, _S362, kernelContext_41);
                    float3 cd_1 = thr_2 * _S364.diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * _S364.specular_1 * li_0;
                    if(_S361)
                    {

#line 1401
                        _S265 = !virt_0;

#line 1401
                    }
                    else
                    {

#line 1401
                        _S265 = false;

#line 1401
                    }

#line 1401
                    if(_S265)
                    {

#line 1401
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * (_S364.diffuse_0 + _S364.specular_1) * li_0, cd_1, cs_1, kernelContext_41);

#line 1401
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 1405
                            vv_0 = 0.0f;

#line 1405
                        }
                        else
                        {

#line 1405
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1405
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S360)
                        {

#line 1407
                            us_0 = 0.0f;

#line 1407
                        }
                        else
                        {

#line 1407
                            us_0 = vv_0;

#line 1407
                        }

#line 1407
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S365 = kernelContext_41->lights_0[o_7 + 13U];

#line 1408
                        float3 _S366 = float3(c_11) ;

#line 1408
                        float3 _S367 = cd_1 / _S366;

#line 1408
                        float3 _S368 = cs_1 / _S366;

#line 1408
                        if(_S360)
                        {

#line 1408
                            _S261 = 0.0f;

#line 1408
                        }
                        else
                        {

#line 1408
                            _S261 = 1.0f;

#line 1408
                        }

#line 1408
                        if(_S360)
                        {

#line 1408
                            _S262 = 0.0f;

#line 1408
                        }
                        else
                        {

#line 1408
                            _S262 = c_11;

#line 1408
                        }

#line 1408
                        addSlot_0(pixel_8, _S365, _S367, _S368, wi_6, _S261, _S262, kernelContext_41);

#line 1403
                    }

#line 1396
                }

#line 1392
            }

#line 1354
            k_5 = k_5 + 1U;

#line 1354
        }

#line 1417
        uint _S369 = _S275 + 1U;

#line 1417
        uint objMat_4 = packObjMat_0(_S369, kernelContext_41->instances_0[_S305] + 1U);

#line 1417
        float _S370 = pf_0(11U, kernelContext_41);

#line 1417
        float _S371 = pf_0(15U, kernelContext_41);

#line 1417
        float _S372 = pf_0(19U, kernelContext_41);
        float3 camOrg_0 = float3(_S370, _S371, _S372);

#line 1418
        float _S373 = pf_0(10U, kernelContext_41);

#line 1418
        float _S374 = pf_0(14U, kernelContext_41);

#line 1418
        float _S375 = pf_0(18U, kernelContext_41);

        float _S376 = max(dot(p_10 - camOrg_0, - float3(_S373, _S374, _S375)), 0.0f);
        if(restirCompiled_0)
        {

#line 1421
            _S263 = depth_4 == 0U;

#line 1421
        }
        else
        {

#line 1421
            _S263 = false;

#line 1421
        }

#line 1421
        if(_S263)
        {

#line 1421
            _S264 = kernelContext_41->params_0[int(36)] != 0U;

#line 1421
        }
        else
        {

#line 1421
            _S264 = false;

#line 1421
        }

#line 1421
        bool suits_0;

#line 1421
        bool ok_0;

#line 1421
        bool reDI_0;

#line 1421
        bool refracted_0;

#line 1421
        if(_S264)
        {

#line 1421
            float _S377 = pf_0(3U, kernelContext_41);

            if(_S377 == 0.0f)
            {

#line 1423
                chooseEnv_0 = transmission_2 == 0.0f;

#line 1423
            }
            else
            {

#line 1423
                chooseEnv_0 = false;

#line 1423
            }

#line 1423
            if(chooseEnv_0)
            {

#line 1423
                _S265 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1423
            }
            else
            {

#line 1423
                _S265 = false;

#line 1423
            }
            if(_S265)
            {

#line 1424
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1424
                    suits_0 = true;

#line 1424
                }
                else
                {

#line 1424
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1424
                }

#line 1424
            }
            else
            {

#line 1424
                suits_0 = false;

#line 1424
            }
            if(suits_0)
            {

#line 1425
                ok_0 = (kernelContext_41->params_0[int(36)] & 1U) != 0U;

#line 1425
            }
            else
            {

#line 1425
                ok_0 = false;

#line 1425
            }

#line 1425
            if(ok_0)
            {

#line 1425
                reDI_0 = emitterCount_0 > 0U;

#line 1425
            }
            else
            {

#line 1425
                reDI_0 = false;

#line 1425
            }

            if(suits_0)
            {

#line 1427
                refracted_0 = (kernelContext_41->params_0[int(36)] & 2U) != 0U;

#line 1427
            }
            else
            {

#line 1427
                refracted_0 = false;

#line 1427
            }

#line 1427
            if(refracted_0)
            {

#line 1427
                track_0 = !_S270;

#line 1427
            }
            else
            {

#line 1427
                track_0 = false;

#line 1427
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 1430
                restirGbuffer_0(pixel_8, p_10, n_12, _S376, (&surf_3)->alpha_3, objMat_4, kernelContext_41);


                if(track_0)
                {

#line 1433
                    thread Surface_0 _S378 = surf_3;

#line 1433
                    restirGIPrepare_0(pixel_8, objMat_4, p_10, n_12, _S376, &_S378, T_2, B_2, woL_6, &rng_5, kernelContext_41);

#line 1433
                }

#line 1430
            }
            else
            {

#line 1430
                restirClear_0(pixel_8, kernelContext_41);

#line 1430
            }

#line 1421
        }
        else
        {

#line 1421
            reDI_0 = false;

#line 1421
        }

#line 1439
        if(reDI_0)
        {

#line 1439
            uint _S379 = recvMask_0(_S275, kernelContext_41);

#line 1439
            thread Surface_0 _S380 = surf_3;

#line 1439
            RestirPick_0 _S381 = restirDI_0(pixel_8, _S379, objMat_4, p_10, n_12, _S376, &_S380, T_2, B_2, woL_6, &rng_5, kernelContext_41);


            if(_S381.valid_0)
            {


                uint _S382 = _S381.e_1 - 1U;

#line 1446
                uint _S383 = recvMask_0(_S275, kernelContext_41);

#line 1444
                thread float3 wi_8;

#line 1444
                thread float3 g_4;
                thread float dist_6;

#line 1445
                thread float cosi_5;

#line 1445
                thread float plsa_5;

#line 1445
                bool _S384 = restirLight_0(_S382, _S383, _S381.x_6, p_10, n_12, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_41);


                bool _S385 = !_S381.occ_0;

#line 1448
                if(_S385)
                {

#line 1448
                    chooseEnv_0 = true;

#line 1448
                }
                else
                {

#line 1448
                    chooseEnv_0 = _S270;

#line 1448
                }

#line 1448
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1450
                    thread Surface_0 _S386 = surf_3;

#line 1450
                    float _S387 = restirMis_0(&_S386, woL_6, wiL_6, plsa_5);

#line 1450
                    thread Surface_0 _S388 = surf_3;

#line 1450
                    Lobes_0 _S389 = evalLobes_0(&_S388, woL_6, wiL_6, kernelContext_41);

#line 1450
                    float3 _S390 = float3((_S387 * _S381.W_0)) ;


                    float3 cd_2 = thr_2 * _S389.diffuse_0 * g_4 * _S390;
                    float3 cs_2 = thr_2 * _S389.specular_1 * g_4 * _S390;
                    if(_S385)
                    {

#line 1455
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_41);

#line 1455
                    }

                    if(_S270)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S381.occ_0)
                        {

#line 1461
                            dist_4 = 0.0f;

#line 1461
                        }
                        else
                        {

#line 1461
                            dist_4 = vv_1;

#line 1461
                        }

#line 1461
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S391 = cd_2 / float3(cosi_5) ;

#line 1462
                        float3 _S392 = cs_2 / float3(cosi_5) ;

#line 1462
                        float3 _S393 = wi_8;

#line 1462
                        if(_S381.occ_0)
                        {

#line 1462
                            vv_0 = 0.0f;

#line 1462
                        }
                        else
                        {

#line 1462
                            vv_0 = 1.0f;

#line 1462
                        }

#line 1462
                        if(_S381.occ_0)
                        {

#line 1462
                            us_0 = 0.0f;

#line 1462
                        }
                        else
                        {

#line 1462
                            us_0 = cosi_5;

#line 1462
                        }

#line 1462
                        addSlot_0(pixel_8, 3U, _S391, _S392, _S393, vv_0, us_0, kernelContext_41);

#line 1457
                    }

#line 1448
                }

#line 1442
            }

#line 1439
        }

#line 1469
        float chooseLight_0 = Rng_next_0(&rng_5);
        if(reDI_0)
        {

#line 1470
            if(hasEnv_0)
            {

#line 1470
                dist_4 = 1.0f;

#line 1470
            }
            else
            {

#line 1470
                dist_4 = 0.0f;

#line 1470
            }

#line 1470
        }
        else
        {

#line 1470
            dist_4 = _S272;

#line 1470
        }
        if(hasEnv_0)
        {

#line 1471
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1471
        }
        else
        {

#line 1471
            chooseEnv_0 = false;

#line 1471
        }
        if(emitterCount_0 > 0U)
        {

#line 1472
            _S265 = !chooseEnv_0;

#line 1472
        }
        else
        {

#line 1472
            _S265 = false;

#line 1472
        }

#line 1472
        if(_S265)
        {

#line 1472
            suits_0 = !reDI_0;

#line 1472
        }
        else
        {

#line 1472
            suits_0 = false;

#line 1472
        }

#line 1472
        if(suits_0)
        {
            float ue_1 = Rng_next_0(&rng_5);
            float ua_1 = Rng_next_0(&rng_5);
            float ub_1 = Rng_next_0(&rng_5);

            uint e_3 = sampleAlias_0(kernelContext_41->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_7 = float3(kernelContext_41->emitters_0[e_3], kernelContext_41->emitters_0[e_3 + 1U], kernelContext_41->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_41->emitters_0[e_3 + 3U], kernelContext_41->emitters_0[e_3 + 4U], kernelContext_41->emitters_0[e_3 + 5U]);
            float3 c_12 = float3(kernelContext_41->emitters_0[e_3 + 6U], kernelContext_41->emitters_0[e_3 + 7U], kernelContext_41->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_7 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_12 * float3((su_1 * ub_1))  - p_10;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_7, c_12 - a_7)), wi_9));
            float cosi_6 = dot(n_12, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1490
                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1490
            }
            else
            {

#line 1490
                ok_0 = false;

#line 1490
            }

#line 1490
            if(ok_0)
            {

#line 1490
                uint _S394 = (as_type<uint>((kernelContext_41->emitters_0[e_3 + 14U])));

#line 1490
                uint _S395 = recvMask_0(_S275, kernelContext_41);

#line 1490
                refracted_0 = (_S394 & _S395) != 0U;

#line 1490
            }
            else
            {

#line 1490
                refracted_0 = false;

#line 1490
            }

#line 1490
            if(refracted_0)
            {

#line 1490
                bool _S396 = occluded_0(p_10, wi_9, dist_7 * 0.99900001287460327f, kernelContext_41);


                if(_S270)
                {

#line 1493
                    track_0 = depth_4 == 0U;

#line 1493
                }
                else
                {

#line 1493
                    track_0 = false;

#line 1493
                }
                bool _S397 = !_S396;

#line 1494
                bool _S398;

#line 1494
                if(_S397)
                {

#line 1494
                    _S398 = true;

#line 1494
                }
                else
                {

#line 1494
                    _S398 = track_0;

#line 1494
                }

#line 1494
                if(_S398)
                {
                    float pl_2 = (1.0f - _S272) * kernelContext_41->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_41->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1497
                    thread Surface_0 _S399 = surf_3;

#line 1497
                    float _S400 = reflectivePdf_0(&_S399, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1499
                        vv_0 = 1.0f;

#line 1499
                    }
                    else
                    {

#line 1499
                        float _S401 = pl_2 * pl_2;

#line 1499
                        vv_0 = _S401 / (_S401 + _S400 * _S400);

#line 1499
                    }
                    float3 le_2 = float3(kernelContext_41->emitters_0[e_3 + 9U], kernelContext_41->emitters_0[e_3 + 10U], kernelContext_41->emitters_0[e_3 + 11U]);

#line 1500
                    thread Surface_0 _S402 = surf_3;

#line 1500
                    Lobes_0 _S403 = evalLobes_0(&_S402, woL_6, wiL_7, kernelContext_41);

#line 1500
                    float3 _S404 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S403.diffuse_0 * le_2 / _S404 * float3(vv_0) ;
                    float3 cs_3 = thr_2 * _S403.specular_1 * le_2 / _S404 * float3(vv_0) ;
                    if(_S397)
                    {

#line 1504
                        thread Surface_0 _S405 = surf_3;

#line 1504
                        float3 _S406 = evalReflective_0(&_S405, woL_6, wiL_7, kernelContext_41);

#line 1504
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * _S406 * le_2 / _S404 * float3(vv_0) , cd_3, cs_3, kernelContext_41);

#line 1504
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S396)
                        {

#line 1510
                            us_0 = 0.0f;

#line 1510
                        }
                        else
                        {

#line 1510
                            us_0 = vv_2;

#line 1510
                        }

#line 1510
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 1510
                        float3 _S407 = float3(cosi_6) ;
                        float3 _S408 = cd_3 / _S407;

#line 1511
                        float3 _S409 = cs_3 / _S407;

#line 1511
                        if(_S396)
                        {

#line 1511
                            _S261 = 0.0f;

#line 1511
                        }
                        else
                        {

#line 1511
                            _S261 = 1.0f;

#line 1511
                        }

#line 1511
                        if(_S396)
                        {

#line 1511
                            _S262 = 0.0f;

#line 1511
                        }
                        else
                        {

#line 1511
                            _S262 = cosi_6;

#line 1511
                        }

#line 1511
                        addSlot_0(pixel_8, 3U, _S408, _S409, wi_9, _S261, _S262, kernelContext_41);

#line 1506
                    }

#line 1494
                }

#line 1490
            }

#line 1472
        }

#line 1517
        if(chooseEnv_0)
        {
            float e1_0 = Rng_next_0(&rng_5);
            float e2_0 = Rng_next_0(&rng_5);
            float e3_1 = Rng_next_0(&rng_5);
            float e4_0 = Rng_next_0(&rng_5);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1524
            float3 _S410 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_41);

            float cosi_7 = dot(n_12, _S410);
            if(pdfE_0 > 0.0f)
            {

#line 1527
                ok_0 = cosi_7 > 0.0f;

#line 1527
            }
            else
            {

#line 1527
                ok_0 = false;

#line 1527
            }

#line 1527
            if(ok_0)
            {

#line 1527
                bool _S411 = occluded_0(p_10, _S410, 1.00000001504746622e+30f, kernelContext_41);


                if(_S270)
                {

#line 1530
                    track_0 = depth_4 == 0U;

#line 1530
                }
                else
                {

#line 1530
                    track_0 = false;

#line 1530
                }
                bool _S412 = !_S411;

#line 1531
                if(_S412)
                {

#line 1531
                    refracted_0 = true;

#line 1531
                }
                else
                {

#line 1531
                    refracted_0 = track_0;

#line 1531
                }

#line 1531
                if(refracted_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S410, T_2), dot(_S410, B_2), cosi_7);

#line 1534
                    thread Surface_0 _S413 = surf_3;

#line 1534
                    float _S414 = reflectivePdf_0(&_S413, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1536
                        vv_0 = 1.0f;

#line 1536
                    }
                    else
                    {

#line 1536
                        float _S415 = pl_3 * pl_3;

#line 1536
                        vv_0 = _S415 / (_S415 + _S414 * _S414);

#line 1536
                    }

#line 1536
                    thread Surface_0 _S416 = surf_3;

#line 1536
                    Lobes_0 _S417 = evalLobes_0(&_S416, woL_6, wiL_8, kernelContext_41);

#line 1536
                    float3 _S418 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S417.diffuse_0 * leE_0 / _S418 * float3(vv_0) ;
                    float3 cs_4 = thr_2 * _S417.specular_1 * leE_0 / _S418 * float3(vv_0) ;
                    if(_S412)
                    {

#line 1540
                        thread Surface_0 _S419 = surf_3;

#line 1540
                        float3 _S420 = evalReflective_0(&_S419, woL_6, wiL_8, kernelContext_41);

#line 1540
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * _S420 * leE_0 / _S418 * float3(vv_0) , cd_4, cs_4, kernelContext_41);

#line 1540
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S411)
                        {

#line 1546
                            us_0 = 0.0f;

#line 1546
                        }
                        else
                        {

#line 1546
                            us_0 = vv_3;

#line 1546
                        }

#line 1546
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_41->params_0[int(41)] == 0U)
                        {

#line 1547
                            float3 _S421 = float3(cosi_7) ;
                            float3 _S422 = cd_4 / _S421;

#line 1548
                            float3 _S423 = cs_4 / _S421;

#line 1548
                            if(_S411)
                            {

#line 1548
                                _S261 = 0.0f;

#line 1548
                            }
                            else
                            {

#line 1548
                                _S261 = 1.0f;

#line 1548
                            }

#line 1548
                            if(_S411)
                            {

#line 1548
                                _S262 = 0.0f;

#line 1548
                            }
                            else
                            {

#line 1548
                                _S262 = cosi_7;

#line 1548
                            }

#line 1548
                            addSlot_0(pixel_8, 3U, _S422, _S423, _S410, _S261, _S262, kernelContext_41);

#line 1547
                        }

#line 1542
                    }

#line 1531
                }

#line 1527
            }

#line 1517
        }

#line 1554
        if(nrcCut_0)
        {

            float3 _S424 = thr_2 * albedo_2 * float3((1.0f - fSel_1)) ;

#line 1557
            float3 _S425 = nrcQuery_0(p_10, n_12, kernelContext_41);

#line 1557
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S424 * _S425, kernelContext_41);

#line 1557
            alive_0 = false;

#line 1557
            thr_1 = thr_2;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_5);
        float u1_3 = Rng_next_0(&rng_5);
        float u2_3 = Rng_next_0(&rng_5);
        float u3_1 = Rng_next_0(&rng_5);

#line 1573
        if(((&surf_3)->coat_0) > 0.0f)
        {

#line 1573
            float _S426 = Rng_next_0(&rng_5);

#line 1573
            vv_0 = _S426;

#line 1573
        }
        else
        {

#line 1573
            vv_0 = 1.0f;

#line 1573
        }
        if(((&surf_3)->sheenP_0) > 0.0f)
        {

#line 1574
            float _S427 = Rng_next_0(&rng_5);

#line 1574
            us_0 = _S427;

#line 1574
        }
        else
        {

#line 1574
            us_0 = 1.0f;

#line 1574
        }

#line 1574
        uint lobeCls_0;
        if(vv_0 < ((&surf_3)->coatP_0))
        {
            float3 h_7 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_7);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_7 - woL_6;
            float _S428 = wiL_9.z;
            float3 _S429 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S428, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1581
            ok_0 = _S428 > 0.0f;

#line 1581
            lobeCls_0 = 1U;

#line 1581
            refracted_0 = false;

#line 1581
            wi_6 = wiL_9;

#line 1581
            li_0 = _S429;

#line 1575
        }
        else
        {

#line 1583
            if(us_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S430 = wiL_10.z;

#line 1588
                float3 _S431 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S337, _S430, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S430 * (&surf_3)->sheenP_0)) ;

#line 1588
                ok_0 = true;

#line 1588
                lobeCls_0 = 1U;

#line 1588
                refracted_0 = false;

#line 1588
                wi_6 = wiL_10;

#line 1588
                li_0 = _S431;

#line 1583
            }
            else
            {

#line 1590
                if(lobe_0 < metallic_1)
                {
                    float3 h_8 = sampleVndf_0(woL_6, _S336, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_8);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_8 - woL_6;
                    float _S432 = wiL_11.z;

#line 1595
                    bool _S433 = _S432 > 0.0f;
                    float3 _S434 = schlick_0(albedo_2, woh_1);

#line 1596
                    thread Surface_0 _S435 = surf_3;

#line 1596
                    float3 _S436 = multiscatterFactor_0(&_S435, _S337, kernelContext_41);

#line 1596
                    float3 _S437 = _S434 * _S436 * float3(G1_0(max(_S432, 0.0f), _S336)) ;

#line 1596
                    ok_0 = _S433;

#line 1596
                    lobeCls_0 = 1U;

#line 1596
                    refracted_0 = false;

#line 1596
                    wi_6 = wiL_11;

#line 1596
                    li_0 = _S437;

#line 1590
                }
                else
                {

#line 1598
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_9 = sampleVndf_0(woL_6, _S336, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_9);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_9 - woL_6;
                            float _S438 = wiL_12.z;
                            float3 _S439 = float3((G1_0(max(_S438, 0.0f), _S336) * (&surf_3)->tComp_0)) ;

#line 1606
                            ok_0 = _S438 > 0.0f;

#line 1606
                            lobeCls_0 = 1U;

#line 1606
                            refracted_0 = false;

#line 1606
                            wi_6 = wiL_12;

#line 1606
                            li_0 = _S439;

#line 1602
                        }
                        else
                        {

#line 1610
                            float r_7 = 1.0f / eta_2;
                            float k_6 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1611
                            float3 _S440 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S440 + float3((r_7 * woh_2 - sqrt(max(k_6, 0.0f))))  * h_9;
                            float _S441 = wiL_13.z;

#line 1613
                            if(_S441 < 0.0f)
                            {

#line 1613
                                ok_0 = k_6 > 0.0f;

#line 1613
                            }
                            else
                            {

#line 1613
                                ok_0 = false;

#line 1613
                            }



                            float3 _S442 = albedo_2 * float3(G1_0(max(- _S441, 0.0f), _S336))  * _S440 * _S440 * float3((&surf_3)->tComp_0) ;

#line 1617
                            lobeCls_0 = 2U;

#line 1617
                            refracted_0 = true;

#line 1617
                            wi_6 = wiL_13;

#line 1617
                            li_0 = _S442;

#line 1602
                        }

#line 1598
                    }
                    else
                    {

#line 1620
                        if(u3_1 < fSel_1)
                        {
                            float3 h_10 = sampleVndf_0(woL_6, _S336, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_10);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_10 - woL_6;
                            float _S443 = wiL_14.z;
                            float3 _S444 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S443, 0.0f), _S336))) ;

#line 1626
                            ok_0 = _S443 > 0.0f;

#line 1626
                            lobeCls_0 = 1U;

#line 1626
                            wi_6 = wiL_14;

#line 1626
                            li_0 = _S444;

#line 1620
                        }
                        else
                        {

#line 1630
                            float3 _S445 = cosineLocal_0(u1_3, u2_3);

#line 1630
                            ok_0 = true;

#line 1630
                            lobeCls_0 = 0U;

#line 1630
                            wi_6 = _S445;

#line 1630
                            li_0 = albedo_2;

#line 1620
                        }

#line 1620
                        refracted_0 = false;

#line 1598
                    }

#line 1590
                }

#line 1583
            }

#line 1575
        }

#line 1634
        if(!ok_0)
        {

#line 1634
            alive_0 = false;

#line 1634
            thr_1 = thr_2;
            break;
        }

#line 1635
        uint cls_5;
        if(depth_4 == 0U)
        {

#line 1636
            cls_5 = lobeCls_0;

#line 1636
        }
        else
        {

#line 1636
            cls_5 = cls_4;

#line 1636
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 1639
            _S261 = 0.0f;

#line 1639
        }
        else
        {

#line 1639
            thread Surface_0 _S446 = surf_3;

#line 1639
            float _S447 = reflectivePdf_0(&_S446, woL_6, wi_6);

#line 1639
            _S261 = _S447;

#line 1639
        }

#line 1639
        st_2->qPrev_0 = _S261;
        st_2->prevInst_0 = _S369;

        float3 dir_3 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_12);

        float side_0 = dot(dir_3, ng_0);
        if(refracted_0)
        {

#line 1645
            track_0 = side_0 >= 0.0f;

#line 1645
        }
        else
        {

#line 1645
            track_0 = side_0 <= 0.0f;

#line 1645
        }

#line 1645
        if(track_0)
        {

#line 1645
            dir_2 = dir_3;

#line 1645
            cls_4 = cls_5;

#line 1645
            alive_0 = false;

#line 1645
            thr_1 = thr_2;
            break;
        }

#line 1647
        if(side_0 > 0.0f)
        {

#line 1647
            _S262 = 9.9999997473787516e-05f;

#line 1647
        }
        else
        {

#line 1647
            _S262 = -9.9999997473787516e-05f;

#line 1647
        }

#line 1647
        float3 _S448 = hit_1 + ng_0 * float3(_S262) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_4 >= (kernelContext_41->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S449 = Rng_next_0(&rng_5);

#line 1653
            if(_S449 > pr_0)
            {

#line 1653
                org_2 = _S448;

#line 1653
                dir_2 = dir_3;

#line 1653
                cls_4 = cls_5;

#line 1653
                alive_0 = false;

#line 1653
                thr_1 = thr_4;
                break;
            }

#line 1654
            thr_1 = thr_4 / float3(pr_0) ;

#line 1650
        }
        else
        {

#line 1650
            thr_1 = thr_4;

#line 1650
        }

#line 1131
        uint _S450 = once_0 + 1U;

#line 1131
        cls_4 = cls_5;

#line 1131
        dir_2 = dir_3;

#line 1131
        org_2 = _S448;

#line 1131
        chan_2 = chan_1;

#line 1131
        once_0 = _S450;

#line 1131
    }

#line 1658
    st_2->rng_0 = (&rng_5)->state_0;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 1664
        _S260 = st_2->gi_0;

#line 1664
    }
    else
    {

#line 1664
        _S260 = false;

#line 1664
    }

#line 1664
    if(_S260)
    {

        uint so_1 = restirScratch_0(pixel_8);

#line 1667
        k_5 = 0U;
        for(;;)
        {

#line 1668
            if(k_5 < 3U)
            {
            }
            else
            {

#line 1668
                break;
            }
            *(kernelContext_41->restir_0+(so_1 + 15U + k_5)) = thr_1[k_5];
            *(kernelContext_41->restir_0+(so_1 + 18U + k_5)) = (&st_2->parts_0)->total_0[k_5];

#line 1668
            k_5 = k_5 + 1U;

#line 1668
        }

#line 1673
        *(kernelContext_41->restir_0+(so_1 + 21U)) = st_2->qPrev_0;

#line 1664
    }

#line 1675
    return alive_0;
}


#line 1699
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_42)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_42->params_0[int(6)] & 1U);
    uint so_2 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_42->restir_0+so_2);
    float m_1 = *(kernelContext_42->restir_0+(so_2 + 1U)) + 1.0f;
    float _S451 = *(kernelContext_42->restir_0+(so_2 + 2U));
    float3 _S452 = float3(*(kernelContext_42->restir_0+(so_2 + 3U)), *(kernelContext_42->restir_0+(so_2 + 4U)), *(kernelContext_42->restir_0+(so_2 + 5U)));
    float3 _S453 = float3(*(kernelContext_42->restir_0+(so_2 + 6U)), *(kernelContext_42->restir_0+(so_2 + 7U)), *(kernelContext_42->restir_0+(so_2 + 8U)));
    float3 _S454 = float3(*(kernelContext_42->restir_0+(so_2 + 9U)), *(kernelContext_42->restir_0+(so_2 + 10U)), *(kernelContext_42->restir_0+(so_2 + 11U)));
    float3 _S455 = float3(*(kernelContext_42->restir_0+(so_2 + 12U)), *(kernelContext_42->restir_0+(so_2 + 13U)), *(kernelContext_42->restir_0+(so_2 + 14U)));
    float _S456 = *(kernelContext_42->restir_0+(so_2 + 15U));

#line 1710
    float _S457 = *(kernelContext_42->restir_0+(so_2 + 16U));

#line 1710
    float _S458 = *(kernelContext_42->restir_0+(so_2 + 17U));
    float3 d0_0 = float3(*(kernelContext_42->restir_0+(so_2 + 18U)), *(kernelContext_42->restir_0+(so_2 + 19U)), *(kernelContext_42->restir_0+(so_2 + 20U)));
    float qPrev_1 = *(kernelContext_42->restir_0+(so_2 + 21U));

#line 1712
    bool own_0;
    if((as_type<uint>((*(kernelContext_42->restir_0+(so_2 + 22U))))) != 0U)
    {

#line 1713
        own_0 = qPrev_1 > 0.0f;

#line 1713
    }
    else
    {

#line 1713
        own_0 = false;

#line 1713
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 1714
    float pSel_2;

#line 1714
    float wsum_6;

#line 1714
    float zNorm_0;

#line 1714
    float3 xSel_2;

#line 1714
    float3 nSel_2;

#line 1714
    float3 lSel_2;

#line 1714
    float3 cSel_2;

#line 1714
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
            (&r_8)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_42->params_0[int(6)] * 2246822507U + 4660U + kernelContext_42->params_0[int(43)] * 1759714724U)));
            float _S459 = Rng_next_0(&r_8);

#line 1726
            if((_S459 * wsum_7) < wOwn_0)
            {


                float3 _S460 = float3(*(kernelContext_42->restir_0+(co_3 + 16U)), *(kernelContext_42->restir_0+(co_3 + 17U)), *(kernelContext_42->restir_0+(co_3 + 18U)));
                float3 _S461 = float3(*(kernelContext_42->restir_0+(co_3 + 19U)), *(kernelContext_42->restir_0+(co_3 + 20U)), *(kernelContext_42->restir_0+(co_3 + 21U)));
                if(_S456 > 9.9999997473787516e-05f)
                {

#line 1732
                    pSel_2 = giTotal_0.x / _S456;

#line 1732
                }
                else
                {

#line 1732
                    pSel_2 = 0.0f;

#line 1732
                }

#line 1732
                if(_S457 > 9.9999997473787516e-05f)
                {

#line 1732
                    wsum_6 = giTotal_0.y / _S457;

#line 1732
                }
                else
                {

#line 1732
                    wsum_6 = 0.0f;

#line 1732
                }

#line 1732
                if(_S458 > 9.9999997473787516e-05f)
                {

#line 1732
                    zNorm_0 = giTotal_0.z / _S458;

#line 1732
                }
                else
                {

#line 1732
                    zNorm_0 = 0.0f;

#line 1732
                }

#line 1732
                float3 _S462 = float3(pSel_2, wsum_6, zNorm_0);

#line 1732
                pSel_2 = pOwn_0;

#line 1732
                xSel_2 = _S460;

#line 1732
                nSel_2 = _S461;

#line 1732
                lSel_2 = _S462;

#line 1732
                cSel_2 = cOwn_0;

#line 1726
            }
            else
            {

#line 1726
                pSel_2 = _S451;

#line 1726
                xSel_2 = _S453;

#line 1726
                nSel_2 = _S454;

#line 1726
                lSel_2 = _S455;

#line 1726
                cSel_2 = _S452;

#line 1726
            }

#line 1726
            wsum_6 = wsum_7;

#line 1720
        }
        else
        {

#line 1720
            pSel_2 = _S451;

#line 1720
            xSel_2 = _S453;

#line 1720
            nSel_2 = _S454;

#line 1720
            lSel_2 = _S455;

#line 1720
            cSel_2 = _S452;

#line 1720
            wsum_6 = wsum_5;

#line 1720
        }

#line 1720
        result_0 = d0_0;

#line 1716
    }
    else
    {

#line 1737
        float3 result_1 = d0_0 + giTotal_0;

#line 1737
        pSel_2 = _S451;

#line 1737
        xSel_2 = _S453;

#line 1737
        nSel_2 = _S454;

#line 1737
        lSel_2 = _S455;

#line 1737
        cSel_2 = _S452;

#line 1737
        wsum_6 = wsum_5;

#line 1737
        result_0 = result_1;

#line 1716
    }

#line 1716
    bool hasHistory_2;

#line 1742
    if(kernelContext_42->params_0[int(6)] > 0U)
    {

#line 1742
        hasHistory_2 = true;

#line 1742
    }
    else
    {

#line 1742
        hasHistory_2 = kernelContext_42->params_0[int(99)] != 0U;

#line 1742
    }
    bool _S463 = pSel_2 > 0.0f;

#line 1743
    if(_S463)
    {

#line 1743
        own_0 = hasHistory_2;

#line 1743
    }
    else
    {

#line 1743
        own_0 = false;

#line 1743
    }

#line 1743
    float W_1;

#line 1743
    uint k_7;

#line 1743
    if(own_0)
    {
        uint w_10 = kernelContext_42->params_0[int(0)];
        uint _S464 = kernelContext_42->params_0[int(6)] & 1U;
        float _S465 = float(max(kernelContext_42->params_0[int(38)], 1U));
        if(kernelContext_42->params_0[int(6)] == 0U)
        {

#line 1748
            own_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1748
        }
        else
        {

#line 1748
            own_0 = false;

#line 1748
        }
        float _S466 = *(kernelContext_42->restir_0+(co_3 + 6U));
        uint _S467 = (as_type<uint>((*(kernelContext_42->restir_0+(co_3 + 7U)))));
        float3 p_11 = float3(*(kernelContext_42->restir_0+(co_3 + 8U)), *(kernelContext_42->restir_0+(co_3 + 9U)), *(kernelContext_42->restir_0+(co_3 + 10U)));
        float3 _S468 = float3(*(kernelContext_42->restir_0+(co_3 + 11U)), *(kernelContext_42->restir_0+(co_3 + 12U)), *(kernelContext_42->restir_0+(co_3 + 13U)));
        float _S469 = *(kernelContext_42->restir_0+(co_3 + 15U));
        float3 toXp_0 = xSel_2 - p_11;
        float dR_1 = length(toXp_0);

        float _S470 = abs(dot(nSel_2, toXp_0 / float3(max(dR_1, 9.99999997475242708e-07f)) ));
        uint _S471 = pixel_9 % w_10;

#line 1758
        int nx_6 = int(_S471);
        uint _S472 = pixel_9 / w_10;

#line 1759
        int ny_6 = int(_S472);
        uint _S473 = kernelContext_42->params_0[int(85)];
        int _S474 = int(kernelContext_42->params_0[int(84)]);
        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_42->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_42->params_0[int(43)] * 1759714724U)));

#line 1763
        k_7 = 0U;

#line 1763
        zNorm_0 = 1.0f;
        for(;;)
        {

#line 1764
            if(k_7 < (1U + _S473))
            {
            }
            else
            {

#line 1764
                break;
            }

#line 1764
            bool _S475;

#line 1764
            bool _S476;

#line 1764
            int ny_7;

#line 1764
            int nx_7;



            if(k_7 > 0U)
            {
                thread int dx_3;

#line 1770
                thread int dy_3;
                bool _S477 = sampleDiskOffset_0(_S474, &nrng_1, &dx_3, &dy_3);

#line 1771
                if(!_S477)
                {

#line 1772
                    k_7 = k_7 + 1U;

#line 1764
                    continue;
                }

#line 1773
                int nx_8 = nx_6 + dx_3;
                int ny_8 = ny_6 + dy_3;
                if(nx_8 < int(0))
                {

#line 1775
                    hasHistory_2 = true;

#line 1775
                }
                else
                {

#line 1775
                    hasHistory_2 = ny_8 < int(0);

#line 1775
                }

#line 1775
                if(hasHistory_2)
                {

#line 1775
                    _S475 = true;

#line 1775
                }
                else
                {

#line 1775
                    _S475 = nx_8 >= int(w_10);

#line 1775
                }

#line 1775
                if(_S475)
                {

#line 1775
                    _S476 = true;

#line 1775
                }
                else
                {

#line 1775
                    _S476 = ny_8 >= int(kernelContext_42->params_0[int(1)]);

#line 1775
                }

#line 1775
                if(_S476)
                {

#line 1776
                    k_7 = k_7 + 1U;

#line 1764
                    continue;
                }

#line 1764
                ny_7 = ny_8;

#line 1764
                nx_7 = nx_8;



            }
            else
            {

#line 1768
                ny_7 = ny_6;

#line 1768
                nx_7 = nx_6;

#line 1768
            }

#line 1778
            uint ro_3 = restirBase_0(uint(ny_7) * w_10 + uint(nx_7), _S464 ^ 1U);
            if((as_type<uint>((*(kernelContext_42->restir_0+(ro_3 + 27U))))) == 0U)
            {

#line 1780
                k_7 = k_7 + 1U;

#line 1764
                continue;
            }

#line 1781
            if(own_0)
            {

#line 1781
                hasHistory_2 = k_7 == 0U;

#line 1781
            }
            else
            {

#line 1781
                hasHistory_2 = false;

#line 1781
            }

#line 1781
            bool _S478 = restirCompatible_0(ro_3, p_11, _S468, _S469, _S466, _S467, hasHistory_2, kernelContext_42);

#line 1781
            if(!_S478)
            {

#line 1782
                k_7 = k_7 + 1U;

#line 1764
                continue;
            }

#line 1783
            float _S479 = min(*(kernelContext_42->restir_0+(ro_3 + 26U)), _S465);
            if(own_0)
            {

#line 1784
                _S475 = k_7 == 0U;

#line 1784
            }
            else
            {

#line 1784
                _S475 = false;

#line 1784
            }

#line 1784
            float3 pq_1;

#line 1784
            if(_S475)
            {

#line 1784
                pq_1 = p_11;

#line 1784
            }
            else
            {

#line 1784
                pq_1 = float3(*(kernelContext_42->restir_0+(ro_3 + 8U)), *(kernelContext_42->restir_0+(ro_3 + 9U)), *(kernelContext_42->restir_0+(ro_3 + 10U)));

#line 1784
            }
            if(own_0)
            {

#line 1785
                _S476 = k_7 == 0U;

#line 1785
            }
            else
            {

#line 1785
                _S476 = false;

#line 1785
            }

#line 1785
            float3 nq_0;

#line 1785
            if(_S476)
            {

#line 1785
                nq_0 = _S468;

#line 1785
            }
            else
            {

#line 1785
                nq_0 = float3(*(kernelContext_42->restir_0+(ro_3 + 11U)), *(kernelContext_42->restir_0+(ro_3 + 12U)), *(kernelContext_42->restir_0+(ro_3 + 13U)));

#line 1785
            }
            if((length(pq_1 - p_11)) < 9.9999997473787516e-05f)
            {

#line 1786
                zNorm_0 = zNorm_0 + _S479;


                k_7 = k_7 + 1U;

#line 1764
                continue;
            }

#line 1791
            float3 toXq_0 = xSel_2 - pq_1;
            float dQ_1 = length(toXq_0);
            float3 wiQ_0 = toXq_0 / float3(max(dQ_1, 9.99999997475242708e-07f)) ;

            float cosQ_1 = abs(dot(nSel_2, wiQ_0));

#line 1795
            bool _S480;
            if((dot(nq_0, wiQ_0)) <= 0.0f)
            {

#line 1796
                _S480 = true;

#line 1796
            }
            else
            {

#line 1796
                _S480 = dR_1 < 0.0010000000474974513f;

#line 1796
            }

#line 1796
            bool _S481;

#line 1796
            if(_S480)
            {

#line 1796
                _S481 = true;

#line 1796
            }
            else
            {

#line 1796
                _S481 = dQ_1 < 0.0010000000474974513f;

#line 1796
            }

#line 1796
            bool _S482;

#line 1796
            if(_S481)
            {

#line 1796
                _S482 = true;

#line 1796
            }
            else
            {

#line 1796
                _S482 = _S470 < 0.05000000074505806f;

#line 1796
            }

#line 1796
            bool _S483;

#line 1796
            if(_S482)
            {

#line 1796
                _S483 = true;

#line 1796
            }
            else
            {

#line 1796
                _S483 = cosQ_1 < 0.05000000074505806f;

#line 1796
            }

#line 1796
            if(_S483)
            {

#line 1797
                k_7 = k_7 + 1U;

#line 1764
                continue;
            }

#line 1798
            float jac_1 = _S470 / cosQ_1 * (dQ_1 * dQ_1) / (dR_1 * dR_1);

#line 1798
            bool _S484;
            if(jac_1 > 5.0f)
            {

#line 1799
                _S484 = true;

#line 1799
            }
            else
            {

#line 1799
                _S484 = jac_1 < 0.20000000298023224f;

#line 1799
            }

#line 1799
            if(_S484)
            {

#line 1800
                k_7 = k_7 + 1U;

#line 1764
                continue;
            }

#line 1764
            bool _S485 = occluded_0(pq_1, wiQ_0, dQ_1 * 0.99900001287460327f, kernelContext_42);

#line 1801
            if(!_S485)
            {

#line 1801
                W_1 = zNorm_0 + _S479;

#line 1801
            }
            else
            {

#line 1801
                W_1 = zNorm_0;

#line 1801
            }

#line 1801
            zNorm_0 = W_1;

#line 1764
            k_7 = k_7 + 1U;

#line 1764
        }

#line 1743
    }
    else
    {

#line 1743
        zNorm_0 = 1.0f;

#line 1743
    }

#line 1805
    if(_S463)
    {

#line 1805
        W_1 = wsum_6 / (zNorm_0 * pSel_2);

#line 1805
    }
    else
    {

#line 1805
        W_1 = 0.0f;

#line 1805
    }
    if(!isfinite(W_1))
    {

#line 1806
        own_0 = true;

#line 1806
    }
    else
    {

#line 1806
        own_0 = W_1 < 0.0f;

#line 1806
    }

#line 1806
    if(own_0)
    {

#line 1806
        own_0 = true;

#line 1806
    }
    else
    {

#line 1806
        own_0 = any(isnan(lSel_2));

#line 1806
    }

#line 1806
    if(own_0)
    {

#line 1806
        own_0 = true;

#line 1806
    }
    else
    {

#line 1806
        own_0 = any(isinf(lSel_2));

#line 1806
    }

#line 1806
    if(own_0)
    {


        float3 _S486 = float3(0.0f) ;

#line 1810
        W_1 = 0.0f;

#line 1810
        lSel_2 = _S486;

#line 1810
        pSel_2 = 0.0f;

#line 1806
    }

#line 1812
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 1812
    k_7 = 0U;
    for(;;)
    {

#line 1813
        if(k_7 < 3U)
        {
        }
        else
        {

#line 1813
            break;
        }
        *(kernelContext_42->restir_0+(co_3 + 16U + k_7)) = xSel_2[k_7];
        *(kernelContext_42->restir_0+(co_3 + 19U + k_7)) = nSel_2[k_7];
        *(kernelContext_42->restir_0+(co_3 + 22U + k_7)) = lSel_2[k_7];

#line 1813
        k_7 = k_7 + 1U;

#line 1813
    }

#line 1819
    *(kernelContext_42->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_42->restir_0+(co_3 + 26U)) = m_1;
    float device* _S487 = kernelContext_42->restir_0+(co_3 + 27U);

#line 1821
    if(pSel_2 > 0.0f)
    {

#line 1821
        k_7 = 1U;

#line 1821
    }
    else
    {

#line 1821
        k_7 = 0U;

#line 1821
    }

#line 1821
    *_S487 = (as_type<float>((k_7)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_43)
{

#line 1826
    Parts_0 _S488 = st_3->parts_0;

#line 1826
    float _S489 = st_3->visLit_0;

#line 1826
    float _S490 = st_3->visTotal_0;

#line 1826
    float3 _S491 = (&st_3->parts_0)->total_0;

#line 1826
    float3 radiance_0;

#line 1832
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 1837
            *(kernelContext_43->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1836
        }

#line 1836
        float3 _S492 = giFinish_0(_S491, pixel_10, kernelContext_43);

#line 1836
        radiance_0 = _S492;

#line 1832
    }
    else
    {

#line 1832
        radiance_0 = _S491;

#line 1832
    }

#line 1832
    bool _S493;

#line 1840
    if(any(isnan(radiance_0)))
    {

#line 1840
        _S493 = true;

#line 1840
    }
    else
    {

#line 1840
        _S493 = any(isinf(radiance_0));

#line 1840
    }

#line 1840
    Parts_0 parts_1;

#line 1840
    float visLit_1;

#line 1840
    float visTotal_1;

#line 1840
    if(_S493)
    {
        float3 _S494 = float3(0.0f) ;

#line 1842
        radiance_0 = _S494;

#line 1842
        (&parts_1)->total_0 = _S494;

#line 1842
        (&parts_1)->directDiffuse_0 = _S494;

#line 1842
        (&parts_1)->indirectDiffuse_0 = _S494;

#line 1842
        (&parts_1)->specular_0 = _S494;

#line 1842
        (&parts_1)->transmission_0 = _S494;

#line 1842
        (&parts_1)->emission_0 = _S494;

#line 1842
        visLit_1 = 0.0f;

#line 1842
        visTotal_1 = 0.0f;

#line 1840
    }
    else
    {

#line 1840
        parts_1 = _S488;

#line 1840
        visLit_1 = _S489;

#line 1840
        visTotal_1 = _S490;

#line 1840
    }

#line 1848
    uint o_8 = 3U * pixel_10;
    float device* _S495 = kernelContext_43->accum_0+o_8;

#line 1849
    *_S495 = *_S495 + radiance_0.x;
    uint _S496 = o_8 + 1U;

#line 1850
    float device* _S497 = kernelContext_43->accum_0+_S496;

#line 1850
    *_S497 = *_S497 + radiance_0.y;
    uint _S498 = o_8 + 2U;

#line 1851
    float device* _S499 = kernelContext_43->accum_0+_S498;

#line 1851
    *_S499 = *_S499 + radiance_0.z;
    if(kernelContext_43->params_0[int(32)] != 0U)
    {
        float l_3 = lum_0(radiance_0);
        float device* _S500 = kernelContext_43->pixelStats_0+o_8;

#line 1855
        *_S500 = *_S500 + 1.0f;
        float device* _S501 = kernelContext_43->pixelStats_0+_S496;

#line 1856
        *_S501 = *_S501 + l_3;
        float device* _S502 = kernelContext_43->pixelStats_0+_S498;

#line 1857
        *_S502 = *_S502 + l_3 * l_3;

#line 1852
    }

#line 1860
    if(kernelContext_43->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S503 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 1863
        uint k_8 = 0U;
        for(;;)
        {

#line 1864
            if(k_8 < 5U)
            {
            }
            else
            {

#line 1864
                break;
            }
            uint _S504 = lo_1 + 3U * k_8;

#line 1866
            float device* _S505 = kernelContext_43->lighting_0+_S504;

#line 1866
            *_S505 = *_S505 + _S503[k_8].x;
            float device* _S506 = kernelContext_43->lighting_0+(_S504 + 1U);

#line 1867
            *_S506 = *_S506 + _S503[k_8].y;
            float device* _S507 = kernelContext_43->lighting_0+(_S504 + 2U);

#line 1868
            *_S507 = *_S507 + _S503[k_8].z;

#line 1864
            k_8 = k_8 + 1U;

#line 1864
        }

#line 1870
        float device* _S508 = kernelContext_43->lighting_0+(lo_1 + 15U);

#line 1870
        *_S508 = *_S508 + visLit_1;
        float device* _S509 = kernelContext_43->lighting_0+(lo_1 + 16U);

#line 1871
        *_S509 = *_S509 + visTotal_1;

#line 1860
    }

#line 1873
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* accum_1 [[buffer(8)]])
{

#line 9
    thread KernelContext_0 kernelContext_44;

#line 9
    (&kernelContext_44)->params_0 = params_1;

#line 9
    (&kernelContext_44)->pixelStats_0 = pixelStats_1;

#line 9
    (&kernelContext_44)->scene_0 = scene_1;

#line 9
    (&kernelContext_44)->restir_0 = restir_2;

#line 9
    (&kernelContext_44)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_44)->instances_0 = instances_1;

#line 9
    (&kernelContext_44)->indices_0 = indices_1;

#line 9
    (&kernelContext_44)->positions_0 = positions_1;

#line 9
    (&kernelContext_44)->materials_0 = materials_1;

#line 9
    (&kernelContext_44)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_44)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_44)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_44)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_44)->lights_0 = lights_1;

#line 9
    (&kernelContext_44)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_44)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_44)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_44)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_44)->envCond_0 = envCond_1;

#line 9
    (&kernelContext_44)->accum_0 = accum_1;

    uint _S510 = tid_0.x;

#line 11
    bool _S511;

#line 11
    if(_S510 >= params_1[int(0)])
    {

#line 11
        _S511 = true;

#line 11
    }
    else
    {

#line 11
        _S511 = (tid_0.y) >= ((&kernelContext_44)->params_0)[int(1)];

#line 11
    }

#line 11
    if(_S511)
    {

#line 12
        return;
    }

#line 13
    uint _S512 = tid_0.y;

#line 13
    uint _S513 = _S512 * (&kernelContext_44)->params_0[int(0)] + _S510;

#line 13
    uint k_9 = 0U;
    for(;;)
    {

#line 14
        if(k_9 < ((&kernelContext_44)->params_0)[int(35)])
        {
        }
        else
        {

#line 14
            break;
        }
        if((&kernelContext_44)->params_0[int(32)] != 0U)
        {

#line 16
            bool _S514 = pixelActive_0(_S513, &kernelContext_44);

#line 16
            _S511 = !_S514;

#line 16
        }
        else
        {

#line 16
            _S511 = false;

#line 16
        }

#line 16
        if(_S511)
        {

#line 17
            return;
        }

#line 17
        PathState_0 _S515 = generatePathFor_0(_S510, _S512, (&kernelContext_44)->params_0[int(6)] + k_9, &kernelContext_44);
        thread PathState_0 st_4 = _S515;

#line 18
        uint depth_5 = 0U;
        for(;;)
        {

#line 19
            if(depth_5 < ((&kernelContext_44)->params_0)[int(7)])
            {
            }
            else
            {

#line 19
                break;
            }

#line 19
            Hit_0 _S516 = traceClosest_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_44);

#line 19
            thread Hit_0 _S517 = _S516;

#line 19
            bool _S518 = shadePath_0(&st_4, &_S517, depth_5, _S513, &kernelContext_44);

            if(!_S518)
            {

#line 22
                break;
            }

#line 19
            depth_5 = depth_5 + 1U;

#line 19
        }

#line 19
        thread PathState_0 _S519 = st_4;

#line 19
        finishPath_0(&_S519, _S513, &kernelContext_44);

#line 14
        k_9 = k_9 + 1U;

#line 14
    }

#line 26
    return;
}

