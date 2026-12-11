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
    uint device* lights_0;
    float device* vnormals_0;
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


#line 1795
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S1 = 3U * p_0;

#line 1797
    float device* _S2 = kernelContext_1->pixelStats_0+_S1;

#line 1797
    float n_0 = *_S2;
    if((*_S2) < float(kernelContext_1->params_0[int(34)]))
    {

#line 1799
        return true;
    }

#line 1800
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S1 + 1U)) / n_0;

    float _S3 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S1 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 1802
    float _S4 = pf_0(33U, kernelContext_1);

#line 1802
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

#line 736
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 736
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1123
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_4)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_4->params_0[int(6)] & 1U);
    float _S61 = (as_type<float>((0U)));

#line 1126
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
    uint mi_0 = kernelContext_14->instances_0[_S71 + 2U] * 32U;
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



bool occluded_0(float3 o_2, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_15)
{
    bool _S76 = kernelContext_15->params_0[int(81)] == 0U;

#line 570
    uint layer_0 = 0U;

#line 570
    float3 _S77 = o_2;

#line 570
    float _S78 = tmax_0;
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
        (&ray_1)->Origin_0 = _S77;
        (&ray_1)->Direction_0 = d_3;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S78;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_15->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 580
            bool _S79 = ((&q_1)->next());

#line 580
            if(_S79)
            {
            }
            else
            {

#line 580
                break;
            }

#line 580
        }
        uint _S80 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 581
        if(_S80 != 1U)
        {

#line 582
            return false;
        }

#line 583
        if(_S76)
        {

#line 584
            return true;
        }

#line 585
        uint _S81 = ((&q_1)->get_committed_instance_id());

#line 585
        uint _S82 = ((&q_1)->get_committed_primitive_id());

#line 585
        float2 _S83 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 585
        float _S84 = opacityAt_0(_S81, _S82, _S83, kernelContext_15);
        if(_S84 >= 1.0f)
        {

#line 587
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S77.x))) * 73856093U) ^ ((as_type<uint>((_S77.y))) * 19349663U)) ^ ((as_type<uint>((_S77.z))) * 83492791U)) ^ ((as_type<uint>((d_3.x))) * 2654435761U)) ^ ((as_type<uint>((d_3.y))) * 40503U)) ^ ((as_type<uint>((d_3.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S84)
        {

#line 596
            return true;
        }

#line 597
        float _S85 = ((&q_1)->get_committed_distance());

#line 597
        float adv_0 = _S85 + 9.9999997473787516e-05f;
        float3 _S86 = _S77 + d_3 * float3(adv_0) ;
        float _S87 = _S78 - adv_0;
        if(_S87 <= 0.0f)
        {

#line 601
            return false;
        }

#line 571
        layer_0 = layer_0 + 1U;

#line 571
        _S77 = _S86;

#line 571
        _S78 = _S87;

#line 571
    }

#line 603
    return true;
}


#line 737
uint restirScratch_0(uint pixel_2)
{

#line 737
    return pixel_2 * 80U + 56U;
}


#line 146
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_16)
{

#line 146
    uint _S88 = 3U * v_3;

#line 146
    return float3(kernelContext_16->vnormals_0[_S88], kernelContext_16->vnormals_0[_S88 + 1U], kernelContext_16->vnormals_0[_S88 + 2U]);
}


#line 136
float3 transformNormal_0(uint base_1, float3 n_1, KernelContext_0 thread* kernelContext_17)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 10U]))));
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
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_18)
{

#line 228
    return kernelContext_18->lights_0[kernelContext_18->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 227
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_19)
{

#line 227
    return kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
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
    float3 _S89 = normalize(cross(n_2, a_0));

#line 191
    *b_0 = _S89;
    *t_1 = cross(_S89, n_2);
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
    float _S90 = eta_0 * cost_0;

#line 183
    float rs_0 = (cosi_0 - _S90) / (cosi_0 + _S90);
    float _S91 = eta_0 * cosi_0;

#line 184
    float rp_0 = (_S91 - cost_0) / (_S91 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 225
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_20)
{

#line 225
    return (as_type<float>((kernelContext_20->lights_0[kernelContext_20->params_0[int(5)] * 16U + i_5])));
}


#line 393
float dielectricAlbedo_0(float cosO_0, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_21)
{
    float x_1 = saturate(cosO_0) * 15.0f;
    float y_0 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S92 = min(uint(x_1), 14U);
    uint _S93 = min(uint(y_0), 14U);
    uint z0_0 = uint(z_0);
    float _S94 = x_1 - float(_S92);
    float _S95 = y_0 - float(_S93);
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
    uint _S96 = k_0 * 16U * 16U;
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

        uint _S97 = 1280U + (_S96 + ((z0_0 + k_0) * 16U + _S93) * 16U + _S92);

#line 409
        float _S98 = albedoAt_0(_S97, kernelContext_21);

#line 409
        float _S99 = albedoAt_0(_S97 + 1U, kernelContext_21);

#line 409
        float a_1 = mix(_S98, _S99, _S94);
        uint _S100 = _S97 + 16U;

#line 410
        float _S101 = albedoAt_0(_S100, kernelContext_21);

#line 410
        float _S102 = albedoAt_0(_S100 + 1U, kernelContext_21);
        c_4[k_0] = mix(a_1, mix(_S101, _S102, _S94), _S95);

#line 406
        k_0 = k_0 + 1U;

#line 406
    }

#line 413
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_1, float r_2, KernelContext_0 thread* kernelContext_22)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(r_2) * 15.0f;
    uint _S103 = min(uint(x_2), 14U);
    uint _S104 = min(uint(y_1), 14U);
    float fx_0 = x_2 - float(_S103);
    float fy_0 = y_1 - float(_S104);
    uint _S105 = 1024U + _S104 * 16U + _S103;

#line 425
    float _S106 = albedoAt_0(_S105, kernelContext_22);

#line 425
    float _S107 = albedoAt_0(_S105 + 1U, kernelContext_22);

#line 425
    float a_2 = mix(_S106, _S107, fx_0);
    uint _S108 = 1024U + (_S104 + 1U) * 16U + _S103;

#line 426
    float _S109 = albedoAt_0(_S108, kernelContext_22);

#line 426
    float _S110 = albedoAt_0(_S108 + 1U, kernelContext_22);
    return mix(a_2, mix(_S109, _S110, fx_0), fy_0);
}


#line 59
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 113
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_23)
{
    uint w_3 = kernelContext_23->params_0[int(0)];
    uint _S111 = pixel_3 / w_3;

#line 116
    uint _S112 = _S111 * 32U / kernelContext_23->params_0[int(1)];

#line 116
    uint _S113 = _S112 * 32U;

#line 116
    uint _S114 = pixel_3 % w_3;

#line 116
    uint _S115 = _S114 * 32U / w_3;

#line 116
    uint tile_0 = _S113 + _S115;
    return ((kernelContext_23->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 232
float iesFactor_0(uint po_0, float3 d_4, KernelContext_0 thread* kernelContext_24)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_4, float3((as_type<float>((kernelContext_24->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_24->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_24->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_4, float3((as_type<float>((kernelContext_24->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_24->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_24->lights_0[po_0 + 5U]))))), dot(d_4, float3((as_type<float>((kernelContext_24->lights_0[po_0]))), (as_type<float>((kernelContext_24->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_24->lights_0[po_0 + 2U])))))));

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

    uint _S116 = min(uint(th_0), 179U);
    uint _S117 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S116);

    uint t_2 = po_0 + 9U;
    uint _S118 = t_2 + _S117 * 181U + _S116;
    uint _S119 = t_2 + (_S117 + 1U) * 181U + _S116;
    return mix(mix((as_type<float>((kernelContext_24->lights_0[_S118]))), (as_type<float>((kernelContext_24->lights_0[_S118 + 1U]))), ft_0), mix((as_type<float>((kernelContext_24->lights_0[_S119]))), (as_type<float>((kernelContext_24->lights_0[_S119 + 1U]))), ft_0), ph_1 - float(_S117));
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


#line 739
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 739
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1008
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


#line 762
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_2, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S160 = Rng_next_0(rng_2);

#line 770
    float angle_0 = _S160 * 6.2831854820251465f;
    float _S161 = Rng_next_0(rng_2);

#line 771
    float rad_0 = sqrt(_S161) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 773
    bool _S162;
    if((*dx_0) != int(0))
    {

#line 774
        _S162 = true;

#line 774
    }
    else
    {

#line 774
        _S162 = (*dy_0) != int(0);

#line 774
    }

#line 774
    return _S162;
}


#line 742
bool restirCompatible_0(uint ro_0, float3 p_3, float3 n_4, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_31)
{
    if((as_type<uint>((*(kernelContext_31->restir_0+(ro_0 + 14U))))) == 0U)
    {

#line 745
        return false;
    }
    if((dot(float3(*(kernelContext_31->restir_0+(ro_0 + 11U)), *(kernelContext_31->restir_0+(ro_0 + 12U)), *(kernelContext_31->restir_0+(ro_0 + 13U))), n_4)) < 0.89999997615814209f)
    {

#line 748
        return false;
    }

#line 749
    if((abs(*(kernelContext_31->restir_0+(ro_0 + 6U)) - alpha_6)) > 0.25f)
    {

#line 750
        return false;
    }

#line 751
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_31->restir_0+(ro_0 + 15U));

#line 753
        bool _S163;

        if((as_type<uint>((*(kernelContext_31->restir_0+(ro_0 + 7U))))) == objMat_1)
        {

#line 755
            _S163 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 755
        }
        else
        {

#line 755
            _S163 = false;

#line 755
        }

#line 754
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


#line 1027
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_4, float3 n_5, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_33)
{
    uint w_5 = kernelContext_33->params_0[int(0)];
    uint _S165 = kernelContext_33->params_0[int(6)] & 1U;
    float _S166 = float(max(kernelContext_33->params_0[int(38)], 1U));



    float3 _S167 = float3(0.0f) ;

#line 1035
    bool hasHistory_0;



    if(kernelContext_33->params_0[int(6)] > 0U)
    {

#line 1039
        hasHistory_0 = true;

#line 1039
    }
    else
    {

#line 1039
        hasHistory_0 = kernelContext_33->params_0[int(99)] != 0U;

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

        if(kernelContext_33->params_0[int(6)] == 0U)
        {

#line 1042
            crossFrame_0 = kernelContext_33->params_0[int(99)] != 0U;

#line 1042
        }
        else
        {

#line 1042
            crossFrame_0 = false;

#line 1042
        }
        uint _S168 = pixel_6 % w_5;

#line 1043
        int nx_0 = int(_S168);
        uint _S169 = pixel_6 / w_5;

#line 1044
        int ny_0 = int(_S169);

#line 1044
        uint _S170;

        if(crossFrame_0)
        {

#line 1046
            _S170 = 0U;

#line 1046
        }
        else
        {

#line 1046
            _S170 = kernelContext_33->params_0[int(85)];

#line 1046
        }
        int _S171 = int(kernelContext_33->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_33->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_33->params_0[int(43)] * 1759714724U)));

#line 1050
        pSel_0 = 0.0f;

#line 1050
        cSel_0 = _S167;

#line 1050
        xSel_0 = _S167;

#line 1050
        nSel_0 = _S167;

#line 1050
        lSel_0 = _S167;

#line 1050
        k_1 = 0U;

#line 1050
        mTotal_0 = 0.0f;

#line 1050
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1051
            if(k_1 < (1U + _S170))
            {
            }
            else
            {

#line 1051
                break;
            }

#line 1051
            bool _S172;

#line 1051
            bool _S173;

#line 1051
            int ny_1;

#line 1051
            int nx_1;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1057
                thread int dy_1;
                bool _S174 = sampleDiskOffset_0(_S171, &nrng_0, &dx_1, &dy_1);

#line 1058
                if(!_S174)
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
                    _S172 = true;

#line 1062
                }
                else
                {

#line 1062
                    _S172 = nx_2 >= int(w_5);

#line 1062
                }

#line 1062
                if(_S172)
                {

#line 1062
                    _S173 = true;

#line 1062
                }
                else
                {

#line 1062
                    _S173 = ny_2 >= int(kernelContext_33->params_0[int(1)]);

#line 1062
                }

#line 1062
                if(_S173)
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
            uint ro_1 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S165 ^ 1U);

#line 1065
            float _S175 = surf_0->alpha_3;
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
            bool _S176 = restirCompatible_0(ro_1, p_4, n_5, pHitT_2, _S175, objMat_2, hasHistory_0, kernelContext_33);

#line 1066
            if(!_S176)
            {

#line 1067
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1068
            float _S177 = min(*(kernelContext_33->restir_0+(ro_1 + 26U)), _S166);
            if(_S177 <= 0.0f)
            {

#line 1070
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1071
            float mTotal_1 = mTotal_0 + _S177;
            if((as_type<uint>((*(kernelContext_33->restir_0+(ro_1 + 27U))))) == 0U)
            {

#line 1072
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1074
            float3 pq_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 8U)), *(kernelContext_33->restir_0+(ro_1 + 9U)), *(kernelContext_33->restir_0+(ro_1 + 10U)));
            float3 x2_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 16U)), *(kernelContext_33->restir_0+(ro_1 + 17U)), *(kernelContext_33->restir_0+(ro_1 + 18U)));
            float3 n2_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 19U)), *(kernelContext_33->restir_0+(ro_1 + 20U)), *(kernelContext_33->restir_0+(ro_1 + 21U)));
            float3 l2_0 = float3(*(kernelContext_33->restir_0+(ro_1 + 22U)), *(kernelContext_33->restir_0+(ro_1 + 23U)), *(kernelContext_33->restir_0+(ro_1 + 24U)));
            float3 toX_0 = x2_0 - p_4;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_5, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 1085
                _S172 = true;

#line 1085
            }
            else
            {

#line 1085
                _S172 = dR_0 < 0.0010000000474974513f;

#line 1085
            }

#line 1085
            if(_S172)
            {

#line 1085
                _S173 = true;

#line 1085
            }
            else
            {

#line 1085
                _S173 = dQ_0 < 0.0010000000474974513f;

#line 1085
            }

#line 1085
            bool _S178;

#line 1085
            if(_S173)
            {

#line 1085
                _S178 = true;

#line 1085
            }
            else
            {

#line 1085
                _S178 = cosR_0 < 0.05000000074505806f;

#line 1085
            }

#line 1085
            bool _S179;

#line 1085
            if(_S178)
            {

#line 1085
                _S179 = true;

#line 1085
            }
            else
            {

#line 1085
                _S179 = cosQ_0 < 0.05000000074505806f;

#line 1085
            }

#line 1085
            if(_S179)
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
            bool _S180;
            if(jac_0 > 5.0f)
            {

#line 1088
                _S180 = true;

#line 1088
            }
            else
            {

#line 1088
                _S180 = jac_0 < 0.20000000298023224f;

#line 1088
            }

#line 1088
            if(_S180)
            {

#line 1088
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1051
            float3 _S181 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_33);

#line 1090
            float3 c_7 = _S181 * l2_0;
            float phat_0 = lum_0(c_7);

#line 1091
            bool _S182;
            if(phat_0 <= 0.0f)
            {

#line 1092
                _S182 = true;

#line 1092
            }
            else
            {

#line 1092
                _S182 = !isfinite(phat_0);

#line 1092
            }

#line 1092
            bool _S183;

#line 1092
            if(_S182)
            {

#line 1092
                _S183 = true;

#line 1092
            }
            else
            {

#line 1092
                bool _S184 = occluded_0(p_4, wi_1, dR_0 * 0.99900001287460327f, kernelContext_33);

#line 1092
                _S183 = _S184;

#line 1092
            }

#line 1092
            if(_S183)
            {

#line 1092
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1094
            float wgt_0 = phat_0 * *(kernelContext_33->restir_0+(ro_1 + 25U)) * _S177 * jac_0;

#line 1094
            bool _S185;
            if(!isfinite(wgt_0))
            {

#line 1095
                _S185 = true;

#line 1095
            }
            else
            {

#line 1095
                _S185 = wgt_0 <= 0.0f;

#line 1095
            }

#line 1095
            if(_S185)
            {

#line 1095
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1051
                continue;
            }

#line 1097
            float wsum_1 = wsum_0 + wgt_0;
            float _S186 = Rng_next_0(rng_3);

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
            if((_S186 * wsum_1) < wgt_0)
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
        cSel_0 = _S167;

#line 1040
        xSel_0 = _S167;

#line 1040
        nSel_0 = _S167;

#line 1040
        lSel_0 = _S167;

#line 1040
        wsum_0 = 0.0f;

#line 1040
        mTotal_0 = 0.0f;

#line 1040
    }

#line 1108
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_33->restir_0+so_0) = wsum_0;
    *(kernelContext_33->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_33->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_33->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_33->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1112
        k_1 = k_1 + 1U;

#line 1112
    }

#line 1119
    *(kernelContext_33->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 307
uint sampleAlias_0(float device* table_0, uint base_2, uint n_6, float u_2)
{
    float x_4 = u_2 * float(n_6);
    uint _S187 = min(uint(x_4), n_6 - 1U);

    uint _S188 = base_2 + 2U * _S187;

#line 312
    uint _S189;

#line 312
    if((x_4 - float(_S187)) < table_0[_S188])
    {

#line 312
        _S189 = _S187;

#line 312
    }
    else
    {

#line 312
        _S189 = (as_type<uint>((table_0[_S188 + 1U])));

#line 312
    }

#line 312
    return _S189;
}


#line 780
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_5, float3 n_7, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_34)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_34->emitters_0[o_4], kernelContext_34->emitters_0[o_4 + 1U], kernelContext_34->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_34->emitters_0[o_4 + 3U], kernelContext_34->emitters_0[o_4 + 4U], kernelContext_34->emitters_0[o_4 + 5U]);
    float3 c_8 = float3(kernelContext_34->emitters_0[o_4 + 6U], kernelContext_34->emitters_0[o_4 + 7U], kernelContext_34->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_5;
    float d2_0 = dot(toL_0, toL_0);
    float _S190 = sqrt(d2_0);

#line 788
    *dist_0 = _S190;
    float3 _S191 = toL_0 / float3(max(_S190, 9.99999997475242708e-07f)) ;

#line 789
    *wi_2 = _S191;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_8 - a_4)), _S191));
    *cosi_1 = dot(n_7, _S191);
    *g_0 = float3(kernelContext_34->emitters_0[o_4 + 9U], kernelContext_34->emitters_0[o_4 + 10U], kernelContext_34->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_34->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_34->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 795
    bool _S192;

    if((*cosi_1) > 0.0f)
    {

#line 797
        _S192 = cosl_0 > 9.9999997473787516e-06f;

#line 797
    }
    else
    {

#line 797
        _S192 = false;

#line 797
    }

#line 797
    if(_S192)
    {

#line 797
        _S192 = d2_0 > 9.999999960041972e-13f;

#line 797
    }
    else
    {

#line 797
        _S192 = false;

#line 797
    }

#line 797
    if(_S192)
    {

#line 797
        _S192 = ((as_type<uint>((kernelContext_34->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 797
    }
    else
    {

#line 797
        _S192 = false;

#line 797
    }

#line 797
    return _S192;
}


#line 528
float reflectivePdf_0(const Surface_0 thread* s_7, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S193 = woL_3.z;

#line 532
    float _S194 = hh_1.z;

#line 532
    float _S195 = 4.0f * _S193;

    float _S196 = 1.0f - s_7->metallic_0;

#line 534
    float _S197 = 1.0f - s_7->transmission_1;
    float _S198 = wiL_2.z;
    float q_2 = (s_7->metallic_0 + _S196 * (s_7->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_7->eta_1) + _S197 * s_7->fSel_0)) * (G1_0(_S193, s_7->alpha_3) * D_0(_S194, s_7->alpha_3) / _S195) + _S196 * _S197 * (1.0f - s_7->fSel_0) * _S198 / 3.1415927410125732f;

#line 536
    float _S199 = s_7->sheenP_0;

#line 536
    float q_3;
    if((s_7->sheenP_0) > 0.0f)
    {

#line 537
        q_3 = (1.0f - _S199) * q_2 + _S199 * _S198 / 3.1415927410125732f;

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
        q_3 = (1.0f - s_7->coatP_0) * q_3 + s_7->coatP_0 * (G1_0(_S193, s_7->coatAlpha_0) * D_0(_S194, s_7->coatAlpha_0) / _S195);

#line 539
    }

#line 544
    return q_3;
}


#line 801
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 801
    float _S200 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S201 = plsa_1 * plsa_1;

#line 804
    return _S201 / max(_S201 + _S200 * _S200, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_6, float3 n_8, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_35)
{

#line 821
    uint selE_0;

#line 821
    float q_4;

#line 821
    float phat_1;

#line 821
    float selPhat_0;

#line 821
    float3 selX_0;

#line 821
    bool hasHistory_1;

    uint w_6 = kernelContext_35->params_0[int(0)];
    uint cur_0 = kernelContext_35->params_0[int(6)] & 1U;
    uint _S202 = kernelContext_35->params_0[int(23)];
    float _S203 = float(max(kernelContext_35->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_35->params_0[int(37)], 1U));



    float3 _S204 = float3(0.0f) ;

#line 831
    uint selE_1 = 0U;

#line 831
    float selPhat_1 = 0.0f;

#line 831
    float3 selX_1 = _S204;

#line 831
    uint k_2 = 0U;

#line 831
    float mTotal_2 = 0.0f;

#line 831
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 833
        if(k_2 < (max(kernelContext_35->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_35->emitCdf_0, 0U, _S202, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_35->emitters_0[o_5], kernelContext_35->emitters_0[o_5 + 1U], kernelContext_35->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_35->emitters_0[o_5 + 3U], kernelContext_35->emitters_0[o_5 + 4U], kernelContext_35->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_35->emitters_0[o_5 + 6U], kernelContext_35->emitters_0[o_5 + 7U], kernelContext_35->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_35->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 846
            q_4 = kernelContext_35->emitters_0[o_5 + 13U] / area_0;

#line 846
        }
        else
        {

#line 846
            q_4 = 0.0f;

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

        if(q_4 > 0.0f)
        {

#line 850
            bool _S205 = restirLight_0(lo_0, recv_1, x_7, p_6, n_8, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_35);

#line 850
            hasHistory_1 = _S205;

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
            float3 _S206 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_35);
            float _S207 = lum_0(_S206 * g_1);

#line 853
            float _S208 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 853
            phat_1 = _S207 * _S208;

#line 850
        }
        else
        {

#line 850
            phat_1 = 0.0f;

#line 850
        }

#line 855
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S209 = Rng_next_0(rng_4);

#line 860
            if((_S209 * wsum_3) < wgt_1)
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
    if(kernelContext_35->params_0[int(6)] > 0U)
    {

#line 869
        hasHistory_1 = true;

#line 869
    }
    else
    {

#line 869
        hasHistory_1 = kernelContext_35->params_0[int(99)] != 0U;

#line 869
    }

#line 869
    uint k_3;

#line 869
    bool crossFrame_1;

#line 869
    bool _S210;

#line 869
    bool _S211;

#line 869
    bool _S212;

#line 869
    int ny_3;

#line 869
    int nx_3;
    if(hasHistory_1)
    {
        if(kernelContext_35->params_0[int(6)] == 0U)
        {

#line 872
            crossFrame_1 = kernelContext_35->params_0[int(99)] != 0U;

#line 872
        }
        else
        {

#line 872
            crossFrame_1 = false;

#line 872
        }
        uint _S213 = pixel_7 % w_6;

#line 873
        int nx_4 = int(_S213);
        uint _S214 = pixel_7 / w_6;

#line 874
        int ny_4 = int(_S214);



        if(crossFrame_1)
        {

#line 878
            k_2 = 0U;

#line 878
        }
        else
        {

#line 878
            k_2 = kernelContext_35->params_0[int(85)];

#line 878
        }
        int _S215 = int(kernelContext_35->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_35->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_35->params_0[int(43)] * 1759714724U)));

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
                bool _S216 = sampleDiskOffset_0(_S215, &nrng_1, &dx_2, &dy_2);

#line 891
                if(!_S216)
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
                    _S210 = true;

#line 895
                }
                else
                {

#line 895
                    _S210 = ny_5 < int(0);

#line 895
                }

#line 895
                if(_S210)
                {

#line 895
                    _S211 = true;

#line 895
                }
                else
                {

#line 895
                    _S211 = nx_5 >= int(w_6);

#line 895
                }

#line 895
                if(_S211)
                {

#line 895
                    _S212 = true;

#line 895
                }
                else
                {

#line 895
                    _S212 = ny_5 >= int(kernelContext_35->params_0[int(1)]);

#line 895
                }

#line 895
                if(_S212)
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
            float _S217 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 899
                _S210 = k_3 == 0U;

#line 899
            }
            else
            {

#line 899
                _S210 = false;

#line 899
            }

#line 899
            bool _S218 = restirCompatible_0(ro_2, p_6, n_8, pHitT_3, _S217, objMat_3, _S210, kernelContext_35);

#line 899
            if(!_S218)
            {

#line 900
                k_3 = k_3 + 1U;

#line 884
                continue;
            }

#line 901
            float _S219 = min(*(kernelContext_35->restir_0+(ro_2 + 5U)), _S203);
            if(_S219 <= 0.0f)
            {

#line 903
                k_3 = k_3 + 1U;

#line 884
                continue;
            }

#line 904
            uint ei_0 = (as_type<uint>((*(kernelContext_35->restir_0+ro_2))));
            float mTotal_4 = mTotal_2 + _S219;
            if(ei_0 == 0U)
            {

#line 906
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 884
                continue;
            }

#line 908
            float3 xc_0 = float3(*(kernelContext_35->restir_0+(ro_2 + 1U)), *(kernelContext_35->restir_0+(ro_2 + 2U)), *(kernelContext_35->restir_0+(ro_2 + 3U)));
            thread float3 wi_4;

#line 909
            thread float3 g_2;
            thread float dist_2;

#line 910
            thread float cosi_3;

#line 910
            thread float plsa_3;

#line 910
            bool _S220 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_6, n_8, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_35);

            if(_S220)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 914
                float3 _S221 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_35);
                float _S222 = lum_0(_S221 * g_2);

#line 915
                float _S223 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 915
                q_4 = _S222 * _S223;

#line 912
            }
            else
            {

#line 912
                q_4 = 0.0f;

#line 912
            }

#line 917
            float wgt_2 = q_4 * *(kernelContext_35->restir_0+(ro_2 + 4U)) * _S219;
            if(wgt_2 > 0.0f)
            {

#line 918
                _S211 = isfinite(wgt_2);

#line 918
            }
            else
            {

#line 918
                _S211 = false;

#line 918
            }

#line 918
            if(_S211)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S224 = Rng_next_0(rng_4);

#line 921
                if((_S224 * wsum_4) < wgt_2)
                {

#line 921
                    selE_0 = ei_0;

#line 921
                    phat_1 = q_4;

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


        uint _S225 = selE_1 - 1U;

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
        bool _S226 = restirLight_0(_S225, recv_1, selX_1, p_6, n_8, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_35);

#line 939
        bool _S227 = occluded_0(p_6, wi_5, dist_3 * 0.99900001287460327f, kernelContext_35);

        (&r_4)->occ_0 = _S227;
        if(!_S227)
        {

#line 948
            if(hasHistory_1)
            {
                if(kernelContext_35->params_0[int(6)] == 0U)
                {

#line 950
                    crossFrame_1 = kernelContext_35->params_0[int(99)] != 0U;

#line 950
                }
                else
                {

#line 950
                    crossFrame_1 = false;

#line 950
                }
                uint _S228 = pixel_7 % w_6;

#line 951
                int nx_6 = int(_S228);
                uint _S229 = pixel_7 / w_6;

#line 952
                int ny_6 = int(_S229);
                if(crossFrame_1)
                {

#line 953
                    k_2 = 0U;

#line 953
                }
                else
                {

#line 953
                    k_2 = kernelContext_35->params_0[int(85)];

#line 953
                }
                int _S230 = int(kernelContext_35->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_35->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_35->params_0[int(43)] * 1759714724U)));

#line 956
                k_3 = 0U;

#line 956
                q_4 = mInit_0;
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
                        bool _S231 = sampleDiskOffset_0(_S230, &nrng_2, &dx_3, &dy_3);

#line 964
                        if(!_S231)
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
                            _S210 = true;

#line 968
                        }
                        else
                        {

#line 968
                            _S210 = nx_7 >= int(w_6);

#line 968
                        }

#line 968
                        if(_S210)
                        {

#line 968
                            _S211 = true;

#line 968
                        }
                        else
                        {

#line 968
                            _S211 = ny_7 >= int(kernelContext_35->params_0[int(1)]);

#line 968
                        }

#line 968
                        if(_S211)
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
                    float _S232 = surf_2->alpha_3;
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
                    bool _S233 = restirCompatible_0(ro_3, p_6, n_8, pHitT_3, _S232, objMat_3, hasHistory_1, kernelContext_35);

#line 972
                    if(!_S233)
                    {

#line 973
                        k_3 = k_3 + 1U;

#line 957
                        continue;
                    }

#line 974
                    float _S234 = min(*(kernelContext_35->restir_0+(ro_3 + 5U)), _S203);
                    if(_S234 <= 0.0f)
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
                        _S210 = k_3 == 0U;

#line 977
                    }
                    else
                    {

#line 977
                        _S210 = false;

#line 977
                    }

#line 977
                    if(_S210)
                    {

#line 977
                        selX_0 = p_6;

#line 977
                    }
                    else
                    {

#line 977
                        selX_0 = float3(*(kernelContext_35->restir_0+(ro_3 + 8U)), *(kernelContext_35->restir_0+(ro_3 + 9U)), *(kernelContext_35->restir_0+(ro_3 + 10U)));

#line 977
                    }
                    if(crossFrame_1)
                    {

#line 978
                        _S211 = k_3 == 0U;

#line 978
                    }
                    else
                    {

#line 978
                        _S211 = false;

#line 978
                    }

#line 978
                    float3 qn_0;

#line 978
                    if(_S211)
                    {

#line 978
                        qn_0 = n_8;

#line 978
                    }
                    else
                    {

#line 978
                        qn_0 = float3(*(kernelContext_35->restir_0+(ro_3 + 11U)), *(kernelContext_35->restir_0+(ro_3 + 12U)), *(kernelContext_35->restir_0+(ro_3 + 13U)));

#line 978
                    }
                    if((length(selX_0 - p_6)) < 9.9999997473787516e-05f)
                    {

#line 979
                        q_4 = q_4 + _S234;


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
                    bool _S235 = restirLight_0(_S225, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_35);

                    if(_S235)
                    {

#line 987
                        bool _S236 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_35);

#line 987
                        _S212 = !_S236;

#line 987
                    }
                    else
                    {

#line 987
                        _S212 = false;

#line 987
                    }

#line 986
                    if(_S212)
                    {

#line 986
                        phat_1 = q_4 + _S234;

#line 986
                    }
                    else
                    {

#line 986
                        phat_1 = q_4;

#line 986
                    }

#line 986
                    q_4 = phat_1;

#line 957
                    k_3 = k_3 + 1U;

#line 957
                }

#line 948
            }
            else
            {

#line 948
                q_4 = mInit_0;

#line 948
            }

#line 993
            float wOut_0 = wsum_2 / max(q_4 * selPhat_1, 1.00000000317107685e-30f);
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
    *(kernelContext_35->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_35->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_35->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_35->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S237 = kernelContext_35->restir_0+(co_2 + 4U);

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
    *_S237 = selPhat_1;
    *(kernelContext_35->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 315
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_36)
{
    uint w_7 = kernelContext_36->params_0[int(24)];
    uint h_6 = kernelContext_36->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_36->envMarginal_0, 0U, h_6, u1_0);
    uint i_6 = sampleAlias_0(kernelContext_36->envCond_0, j_4 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_6) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_6) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 323
    float3 _S238 = envTexel_0(i_6, j_4, kernelContext_36);
    *le_0 = _S238;
    float _S239 = lum_0(_S238);

#line 325
    float _S240 = pf_0(26U, kernelContext_36);

#line 325
    *pdf_0 = _S239 * _S240;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 110
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_37)
{

#line 110
    float _S241 = pf_0(45U, kernelContext_37);

#line 110
    float _S242 = pf_0(46U, kernelContext_37);

#line 110
    float _S243 = pf_0(47U, kernelContext_37);

#line 110
    float _S244 = pf_0(48U, kernelContext_37);

#line 110
    return float4(_S241, _S242, _S243, _S244);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_7, KernelContext_0 thread* kernelContext_38)
{

#line 53
    float4 _S245 = nrcBounds_0(kernelContext_38);

#line 53
    return saturate((p_7 - _S245.xyz) * float3(_S245.w) );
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

    float3 s_8 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_8);
    float3 t_3 = s_8 - f_0;
    uint _S246 = k_4 & 1U;

#line 47
    uint _S247 = (k_4 >> 1U) & 1U;

#line 47
    uint _S248 = (k_4 >> 2U) & 1U;
    uint3 c_10 = uint3(f_0) + uint3(_S246, _S247, _S248);

#line 48
    float _S249;
    if(_S246 != 0U)
    {

#line 49
        _S249 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S249 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S250;

#line 49
    if(_S247 != 0U)
    {

#line 49
        _S250 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S250 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S251 = _S249 * _S250;

#line 49
    if(_S248 != 0U)
    {

#line 49
        _S249 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S249 = 1.0f - t_3.z;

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
NrcAct_0 nrcForward_0(float3 p_8, float3 n_9, KernelContext_0 thread* kernelContext_39)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_5;

#line 59
    float3 _S253 = nrcUnit_0(p_8, kernelContext_39);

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
            nrcCorner_0(_S253, l_2, k_5, &slot_2, &w_9);
            float f0_2 = f0_1 + w_9 * *(kernelContext_39->restir_0+slot_2);
            float f1_1 = f1_0 + w_9 * *(kernelContext_39->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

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
        (&a_5)->x_9[16U + k_5] = n_9[k_5];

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
        float device* _S255 = kernelContext_39->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S255;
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
            float s_9 = f0_1 + *(kernelContext_39->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_5)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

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
        float device* _S256 = kernelContext_39->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S256;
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
            float s_10 = f0_1 + *(kernelContext_39->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_5)->a1_0[k_5];

#line 87
            k_5 = k_5 + 1U;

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
        float device* _S257 = kernelContext_39->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S257;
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
            float s_11 = f0_1 + *(kernelContext_39->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_5)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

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
    NrcAct_0 _S258 = nrcForward_0(p_9, n_10, kernelContext_40);

#line 102
    return _S258.y_3;
}


#line 196 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S259 = vh_0.x;

#line 199
    float _S260 = vh_0.y;

#line 199
    float lensq_0 = _S259 * _S259 + _S260 * _S260;

#line 199
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 200
        t1_0 = float3(- _S260, _S259, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S261 = 1.0f - a_6 * a_6;

#line 207
    float b_2 = (1.0f - s_12) * sqrt(_S261) + s_12 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S261 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 148
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 1132
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_8, KernelContext_0 thread* kernelContext_41)
{

#line 1132
    uint k_6;

#line 1132
    int chan_1;

#line 1132
    bool alive_0;

#line 1132
    bool _S262;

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
    bool _S263;

#line 1132
    bool _S264;

#line 1132
    bool chooseEnv_0;

#line 1132
    bool _S265;

#line 1132
    bool suits_0;

#line 1132
    bool ok_0;

#line 1132
    bool reDI_0;

#line 1132
    bool track_0;

#line 1132
    float _S266 = pf_0(20U, kernelContext_41);

#line 1132
    float _S267 = pf_0(21U, kernelContext_41);

#line 1132
    float _S268 = pf_0(22U, kernelContext_41);

    float3 _S269 = float3(_S266, _S267, _S268);
    bool _S270 = kernelContext_41->params_0[int(28)] != 0U;
    uint _S271 = kernelContext_41->params_0[int(5)];
    uint emitterCount_0 = kernelContext_41->params_0[int(23)];
    bool hasEnv_0 = kernelContext_41->params_0[int(24)] > 0U;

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
    (&rng_5)->state_0 = st_2->rng_0;

#line 1142
    uint cls_4 = st_2->cls_0;

#line 1142
    float3 dir_2 = st_2->dir_0;

#line 1142
    float3 org_2 = st_2->org_0;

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
                alive_0 = depth_4 == 0U;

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
                alive_0 = kernelContext_41->params_0[int(36)] != 0U;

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
                restirClear_0(pixel_8, kernelContext_41);

#line 1153
            }


            if(depth_4 == 0U)
            {

#line 1156
                alive_0 = kernelContext_41->params_0[int(42)] != 0U;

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
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S269, kernelContext_41);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1168
                        alive_0 = depth_4 == 1U;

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
                    float _S272 = envPdf_0(dir_2, kernelContext_41);

#line 1168
                    float pl_0 = wDist_0 * _S272;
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
                float3 _S273 = envRadiance_0(dir_2, kernelContext_41);

#line 1166
                Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S273 * float3(wB_0) , kernelContext_41);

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
        uint _S274 = hq_0->inst_0;


        uint inst_3 = hq_0->inst_0 * 16U;

#line 1177
        uint _S275 = hq_0->prim_0;
        uint tri_1 = kernelContext_41->instances_0[inst_3 + 1U] + 3U * hq_0->prim_0;
        uint vo_1 = kernelContext_41->instances_0[inst_3];
        uint _S276 = inst_3 + 4U;

#line 1180
        float3 _S277 = vertexPos_0(kernelContext_41->indices_0[tri_1] + vo_1, kernelContext_41);

#line 1180
        float3 _S278 = transformPoint_0(_S276, _S277, kernelContext_41);
        uint _S279 = tri_1 + 1U;

#line 1181
        float3 _S280 = vertexPos_0(kernelContext_41->indices_0[_S279] + vo_1, kernelContext_41);

#line 1181
        float3 _S281 = transformPoint_0(_S276, _S280, kernelContext_41);
        uint _S282 = tri_1 + 2U;

#line 1182
        float3 _S283 = vertexPos_0(kernelContext_41->indices_0[_S282] + vo_1, kernelContext_41);

#line 1182
        float3 _S284 = transformPoint_0(_S276, _S283, kernelContext_41);

        float3 _S285 = _S281 - _S278;

#line 1184
        float3 _S286 = _S284 - _S278;

#line 1184
        float3 _S287 = cross(_S285, _S286);

#line 1184
        float3 nOut_0 = normalize(_S287);
        float3 wo_1 = - dir_2;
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
        float _S288 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_2 + dir_2 * float3(_S288) ;

#line 1196
        float3 e3_0 = hit_1 - _S278;
        float d11_0 = dot(_S285, _S285);
        float d12_0 = dot(_S285, _S286);
        float d22_0 = dot(_S286, _S286);
        float _S289 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S290 = dot(e3_0, _S285);

#line 1201
        float _S291 = dot(e3_0, _S286);

#line 1201
        float b1_0 = (d22_0 * _S290 - d12_0 * _S291) / _S289;
        float b2_0 = (d11_0 * _S291 - d12_0 * _S290) / _S289;

#line 1202
        uint lobeCls_0;

#line 1202
        float3 ns_0;

#line 1202
        float3 n_11;

#line 1202
        float3 albedo_1;

#line 1202
        float3 texEmission_0;

        if(kernelContext_41->params_0[int(81)] != 0U)
        {

#line 1204
            float _S292 = opacityAt_0(_S274, _S275, float2(b1_0, b2_0), kernelContext_41);


            if(_S292 < 1.0f)
            {

#line 1207
                float _S293 = Rng_next_0(&rng_5);

#line 1207
                alive_0 = _S293 >= _S292;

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
                uint miPass_0 = kernelContext_41->instances_0[inst_3 + 2U] * 32U;
                float volDens_0 = kernelContext_41->materials_0[miPass_0 + 31U];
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
                    float3 volAbs_0 = float3(kernelContext_41->materials_0[miPass_0 + 28U], kernelContext_41->materials_0[miPass_0 + 29U], kernelContext_41->materials_0[miPass_0 + 30U]);
                    float3 _S294 = float3(1.0f) ;

#line 1214
                    float3 sigmaA_0 = ((_S294 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S295 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1215
                    k_6 = 0U;

#line 1215
                    ns_0 = _S295;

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
                        (&wRay_0)->Direction_0 = dir_2;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_41->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1227
                            bool _S296 = ((&wq_0)->next());

#line 1227
                            if(_S296)
                            {
                            }
                            else
                            {

#line 1227
                                break;
                            }

#line 1227
                        }
                        uint _S297 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1228
                        if(_S297 != 1U)
                        {

#line 1228
                            alive_0 = false;
                            break;
                        }

#line 1230
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S298 = ((&wq_0)->get_committed_instance_id());

#line 1232
                        uint _S299 = ((&wq_0)->get_committed_primitive_id());

#line 1232
                        float2 _S300 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1232
                        float _S301 = opacityAt_0(_S298, _S299, _S300, kernelContext_41);
                        if(_S301 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_0 + dir_2 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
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
                        n_11 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1241
                    }
                    else
                    {

#line 1241
                        n_11 = float3(0.0f) ;

#line 1241
                    }
                    if(hasEnv_0)
                    {

#line 1242
                        float3 _S302 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_41);

#line 1242
                        albedo_1 = _S302;

#line 1242
                    }
                    else
                    {

#line 1242
                        albedo_1 = _S269;

#line 1242
                    }

                    float3 _S303 = float3(0.0f) ;

#line 1244
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1245
                        if(lobeCls_0 < _S271)
                        {
                        }
                        else
                        {

#line 1245
                            texEmission_0 = _S303;

#line 1245
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_41->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_41->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_41->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_41->lights_0[so_1 + 7U])))));
                            float _S304 = sWi_0.y;

#line 1251
                            if(_S304 > 0.0f)
                            {

#line 1251
                                bool _S305 = occluded_0(hit_1 + ng_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_41);

#line 1251
                                _S262 = !_S305;

#line 1251
                            }
                            else
                            {

#line 1251
                                _S262 = false;

#line 1251
                            }

#line 1251
                            if(_S262)
                            {

#line 1251
                                texEmission_0 = clamp(float3((as_type<float>((kernelContext_41->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_41->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_41->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_41->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S304)) , _S303, float3(0.2800000011920929f) );

#line 1251
                            }
                            else
                            {

#line 1251
                                texEmission_0 = _S303;

#line 1251
                            }

#line 1256
                            break;
                        }

#line 1245
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1245
                    }

#line 1245
                    Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * (_S294 - n_11) * (volAbs_0 * (float3(0.045000001788139343f)  * albedo_1 + texEmission_0 + float3(0.045000001788139343f) )), kernelContext_41);

#line 1261
                    if(!alive_0)
                    {

#line 1261
                        chan_1 = chan_2;

#line 1261
                        alive_0 = false;


                        break;
                    }

#line 1264
                    thr_1 = thr_1 * n_11;

#line 1211
                }

#line 1211
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1211
                chan_1 = chan_2;

#line 1211
                alive_0 = true;

#line 1269
                break;
            }

#line 1204
        }

#line 1273
        float3 p_10 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S306 = depth_4 == 1U;

#line 1274
        if(_S306)
        {

#line 1274
            alive_0 = st_2->gi_0;

#line 1274
        }
        else
        {

#line 1274
            alive_0 = false;

#line 1274
        }

#line 1274
        if(alive_0)
        {

            uint _S307 = restirBase_0(pixel_8, kernelContext_41->params_0[int(6)] & 1U);

#line 1277
            k_6 = 0U;
            for(;;)
            {

#line 1278
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1278
                    break;
                }
                *(kernelContext_41->restir_0+(_S307 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_41->restir_0+(_S307 + 19U + k_6)) = ng_0[k_6];

#line 1278
                k_6 = k_6 + 1U;

#line 1278
            }

#line 1283
            *(kernelContext_41->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1274
        }

#line 1288
        float _S308 = 1.0f - b1_0 - b2_0;

#line 1288
        float3 _S309 = vertexNormal_0(kernelContext_41->indices_0[tri_1] + vo_1, kernelContext_41);

#line 1288
        float3 _S310 = float3(_S308)  * _S309;

#line 1288
        float3 _S311 = vertexNormal_0(kernelContext_41->indices_0[_S279] + vo_1, kernelContext_41);

#line 1288
        float3 _S312 = _S310 + float3(b1_0)  * _S311;

#line 1288
        float3 _S313 = vertexNormal_0(kernelContext_41->indices_0[_S282] + vo_1, kernelContext_41);

#line 1288
        float3 nsObj_0 = _S312 + float3(b2_0)  * _S313;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1290
            float3 _S314 = transformNormal_0(_S276, nsObj_0, kernelContext_41);

            float3 ns_1 = normalize(_S314);
            if((dot(ns_1, nOut_0)) < 0.0f)
            {

#line 1293
                ns_0 = - ns_1;

#line 1293
            }
            else
            {

#line 1293
                ns_0 = ns_1;

#line 1293
            }

#line 1290
        }
        else
        {

#line 1290
            ns_0 = nOut_0;

#line 1290
        }

#line 1296
        if(outside_1)
        {

#line 1296
            n_11 = ns_0;

#line 1296
        }
        else
        {

#line 1296
            n_11 = - ns_0;

#line 1296
        }


        uint _S315 = inst_3 + 2U;

#line 1299
        uint mi_1 = kernelContext_41->instances_0[_S315] * 32U;
        float3 albedo_2 = float3(kernelContext_41->materials_0[mi_1], kernelContext_41->materials_0[mi_1 + 1U], kernelContext_41->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_41->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_41->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_41->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_41->materials_0[mi_1 + 13U]);
        float2 _S316 = float2(1.0f) ;
        float3 _S317 = float3(1.0f) ;

#line 1307
        float3 n_12;

#line 1307
        float3 n_13;

#line 1307
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[tri_1] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S318 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S279] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S279] + vo_1) + 1U]) - uv0_1;

#line 1313
            float2 _S319 = float2(kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S282] + vo_1)], kernelContext_41->uvs_0[2U * (kernelContext_41->indices_0[_S282] + vo_1) + 1U]) - uv0_1;

#line 1313
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S318 + float2(b2_0)  * _S319;


            float _S320 = _S318.x;

#line 1316
            float _S321 = _S319.y;

#line 1316
            float _S322 = _S320 * _S321;

#line 1316
            float _S323 = _S318.y;

#line 1316
            float _S324 = _S319.x;

#line 1316
            float uvPerWorld_0 = sqrt(abs(_S322 - _S323 * _S324) / max(length(_S287), 9.99999968265522539e-21f));
            float _S325 = st_2->pathLen_0;

#line 1317
            float _S326 = pf_0(27U, kernelContext_41);

#line 1317
            float footprint_1 = _S325 * _S326 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1318
                float3 _S327 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1318
                albedo_1 = albedo_2 * _S327;

#line 1318
            }
            else
            {

#line 1318
                albedo_1 = albedo_2;

#line 1318
            }

            if(texMR_0 > 0U)
            {

#line 1320
                float3 _S328 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1320
                texRM_0 = _S328.yz;

#line 1320
            }
            else
            {

#line 1320
                texRM_0 = _S316;

#line 1320
            }

            if(texEm_0 > 0U)
            {

#line 1322
                float3 _S329 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_41);

#line 1322
                texEmission_0 = _S329;

#line 1322
            }
            else
            {

#line 1322
                texEmission_0 = _S317;

#line 1322
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S322 - _S324 * _S323;

#line 1327
                float3 _S330 = float3(det_0) ;
                float3 dPdu_0 = (_S285 * float3(_S321)  - _S286 * float3(_S323) ) / _S330;
                float3 dPdv_0 = (_S286 * float3(_S320)  - _S285 * float3(_S324) ) / _S330;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1331
                    _S262 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1331
                }
                else
                {

#line 1331
                    _S262 = false;

#line 1331
                }

#line 1331
                if(_S262)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1335
                        n_12 = - bt_0;

#line 1335
                    }
                    else
                    {

#line 1335
                        n_12 = bt_0;

#line 1335
                    }

#line 1335
                    float3 _S331 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_41);

                    float3 nt_0 = _S331 * float3(2.0f)  - float3(1.0f) ;
                    uint _S332 = mi_1 + 14U;

#line 1338
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_41->materials_0[_S332]))  * tg_1 + float3((nt_0.y * kernelContext_41->materials_0[_S332]))  * n_12 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1339
                        n_13 = ns_2;

#line 1339
                    }
                    else
                    {

#line 1339
                        n_13 = - ns_2;

#line 1339
                    }

#line 1339
                    n_12 = n_13;

#line 1331
                }
                else
                {

#line 1331
                    n_12 = n_11;

#line 1331
                }

#line 1324
            }
            else
            {

#line 1324
                n_12 = n_11;

#line 1324
            }

#line 1308
        }
        else
        {

#line 1308
            n_12 = n_11;

#line 1308
            texEmission_0 = _S317;

#line 1308
            texRM_0 = _S316;

#line 1308
            albedo_1 = albedo_2;

#line 1308
        }

#line 1345
        float woN_0 = dot(n_12, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1346
            n_13 = normalize(n_12 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1346
        }
        else
        {

#line 1346
            n_13 = n_12;

#line 1346
        }


        float3 _S333 = float3(kernelContext_41->materials_0[mi_1 + 3U], kernelContext_41->materials_0[mi_1 + 4U], kernelContext_41->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1351
            uint _S334 = emitMask_0(_S274, kernelContext_41);

#line 1351
            uint _S335 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_41);

#line 1351
            _S262 = (_S334 & _S335) == 0U;

#line 1351
        }
        else
        {

#line 1351
            _S262 = false;

#line 1351
        }

#line 1351
        float3 le_1;

#line 1351
        if(_S262)
        {

#line 1351
            le_1 = float3(0.0f) ;

#line 1351
        }
        else
        {

#line 1351
            le_1 = _S333;

#line 1351
        }

#line 1351
        float3 _S336 = float3(0.0f) ;

#line 1351
        bool _S337;

#line 1351
        bool _S338;

        if(any(le_1 > _S336))
        {

            uint eb_0 = kernelContext_41->instances_0[inst_3 + 3U];
            if(st_2->misPrev_0)
            {

#line 1357
                _S337 = eb_0 != 0U;

#line 1357
            }
            else
            {

#line 1357
                _S337 = false;

#line 1357
            }

#line 1357
            if(_S337)
            {
                uint e_2 = (eb_0 - 1U + _S275) * 16U;
                float _S339 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1361
                    _S338 = _S306;

#line 1361
                }
                else
                {

#line 1361
                    _S338 = false;

#line 1361
                }

#line 1361
                if(_S338)
                {

#line 1361
                    wB_0 = 1.0f;

#line 1361
                }
                else
                {

#line 1361
                    wB_0 = 1.0f - wDist_0;

#line 1361
                }

#line 1361
                float pl_1 = wB_0 * kernelContext_41->emitters_0[e_2 + 13U] * _S288 * _S288 / (kernelContext_41->emitters_0[e_2 + 12U] * _S339);

#line 1361
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1357
            }
            else
            {

#line 1357
                wB_0 = 1.0f;

#line 1357
            }

#line 1364
            float3 _S340 = thr_1 * le_1 * float3(wB_0) ;

#line 1364
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S340, kernelContext_41);
            if(_S306)
            {

#line 1365
                _S338 = st_2->gi_0;

#line 1365
            }
            else
            {

#line 1365
                _S338 = false;

#line 1365
            }

#line 1365
            if(_S338)
            {


                uint _S341 = restirScratch_0(pixel_8) + 18U;

#line 1369
                k_6 = 0U;
                for(;;)
                {

#line 1370
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1370
                        break;
                    }

#line 1371
                    float device* _S342 = kernelContext_41->restir_0+(_S341 + k_6);

#line 1371
                    *_S342 = *_S342 + _S340[k_6];

#line 1370
                    k_6 = k_6 + 1U;

#line 1370
                }

#line 1365
            }

#line 1353
        }

#line 1374
        float metallic_1 = kernelContext_41->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_41->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_41->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_41->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_41->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1379
            _S337 = transmission_2 > 0.0f;

#line 1379
        }
        else
        {

#line 1379
            _S337 = false;

#line 1379
        }

#line 1379
        float eta_2;

#line 1379
        float _S343;

#line 1379
        float3 thr_2;

#line 1379
        if(_S337)
        {


            if(chan_2 < int(0))
            {
                float _S344 = Rng_next_0(&rng_5);

#line 1385
                int _S345 = min(int(_S344 * 3.0f), int(2));
                if(_S345 == int(0))
                {

#line 1386
                    wB_0 = 1.0f;

#line 1386
                }
                else
                {

#line 1386
                    wB_0 = 0.0f;

#line 1386
                }

#line 1386
                if(_S345 == int(1))
                {

#line 1386
                    eta_2 = 1.0f;

#line 1386
                }
                else
                {

#line 1386
                    eta_2 = 0.0f;

#line 1386
                }

#line 1386
                if(_S345 == int(2))
                {

#line 1386
                    _S343 = 1.0f;

#line 1386
                }
                else
                {

#line 1386
                    _S343 = 0.0f;

#line 1386
                }

#line 1386
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S343));

#line 1386
                chan_1 = _S345;

#line 1386
                thr_2 = thr_3;

#line 1383
            }
            else
            {

#line 1383
                chan_1 = chan_2;

#line 1383
                thr_2 = thr_1;

#line 1383
            }

#line 1383
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1379
        }
        else
        {

#line 1379
            wB_0 = ior_2;

#line 1379
            chan_1 = chan_2;

#line 1379
            thr_2 = thr_1;

#line 1379
        }

#line 1392
        if(_S306)
        {

#line 1392
            _S338 = st_2->gi_0;

#line 1392
        }
        else
        {

#line 1392
            _S338 = false;

#line 1392
        }

#line 1392
        bool _S346;

#line 1392
        if(_S338)
        {

#line 1392
            _S346 = transmission_2 > 0.0f;

#line 1392
        }
        else
        {

#line 1392
            _S346 = false;

#line 1392
        }

#line 1392
        if(_S346)
        {

#line 1393
            *(kernelContext_41->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1392
        }

        float _S347 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1395
            eta_2 = wB_0;

#line 1395
        }
        else
        {

#line 1395
            eta_2 = 1.0f / wB_0;

#line 1395
        }

        float sss_0 = kernelContext_41->materials_0[mi_1 + 24U];
        float _S348 = kernelContext_41->materials_0[mi_1 + 25U];

#line 1398
        float _S349 = kernelContext_41->materials_0[mi_1 + 26U];

#line 1398
        float _S350 = kernelContext_41->materials_0[mi_1 + 27U];

#line 1398
        float3 sssRad_0 = float3(_S348, _S349, _S350);
        float sssAvgR_0 = (_S348 + _S349 + _S350) * 0.3333333432674408f;
        float sssSoft_0 = clamp(sss_0 * sssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
        bool _S351 = sss_0 > 0.0010000000474974513f;

#line 1401
        float3 nSss_0;

#line 1401
        if(_S351)
        {

#line 1401
            nSss_0 = normalize(mix(n_13, n_11, float3(sssSoft_0) ));

#line 1401
        }
        else
        {

#line 1401
            nSss_0 = n_13;

#line 1401
        }
        float _S352 = dot(nSss_0, wo_1);

#line 1402
        float3 nSss_1;

#line 1402
        if(_S352 < 0.05000000074505806f)
        {

#line 1402
            nSss_1 = normalize(nSss_0 + wo_1 * float3((0.05000000074505806f - _S352)) );

#line 1402
        }
        else
        {

#line 1402
            nSss_1 = nSss_0;

#line 1402
        }

        float _S353 = clamp(sss_0 * (0.2800000011920929f + 4.8000001907348633f * sssAvgR_0), 0.0f, 0.72000002861022949f);
        float _S354 = max(_S348, max(_S349, _S350));

#line 1405
        float3 _S355;
        if(_S354 > 9.9999997473787516e-06f)
        {

#line 1406
            _S355 = sssRad_0 / float3(_S354) ;

#line 1406
        }
        else
        {

#line 1406
            _S355 = _S317;

#line 1406
        }

#line 1406
        float3 n_14;
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 1407
            n_14 = normalize(mix(n_13, n_11, float3((sssSoft_0 * 0.64999997615814209f)) ));

#line 1407
        }
        else
        {

#line 1407
            n_14 = n_13;

#line 1407
        }


        thread float3 T_2;

#line 1410
        thread float3 B_2;
        basis_0(n_14, &T_2, &B_2);
        float _S356 = max(dot(wo_1, n_14), 9.9999997473787516e-05f);

#line 1412
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S356);
        float fSel_1 = fresnelDielectric_0(_S356, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_1;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S347;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1424
        bool _S357;
        if(kernelContext_41->params_0[int(29)] != 0U)
        {

#line 1425
            _S357 = transmission_2 > 0.0f;

#line 1425
        }
        else
        {

#line 1425
            _S357 = false;

#line 1425
        }

#line 1425
        bool _S358;

#line 1425
        if(_S357)
        {

#line 1425
            _S358 = rough_1 > 0.0f;

#line 1425
        }
        else
        {

#line 1425
            _S358 = false;

#line 1425
        }

#line 1425
        if(_S358)
        {

#line 1425
            float _S359 = dielectricAlbedo_0(_S356, rough_1, wB_0, outside_1, kernelContext_41);
            (&surf_3)->tComp_0 = 1.0f / max(_S359, 0.10000000149011612f);

#line 1425
        }


        if(outside_1)
        {

#line 1428
            _S343 = kernelContext_41->materials_0[mi_1 + 15U];

#line 1428
        }
        else
        {

#line 1428
            _S343 = 0.0f;

#line 1428
        }

#line 1428
        (&surf_3)->coat_0 = _S343;
        uint _S360 = mi_1 + 16U;

#line 1429
        (&surf_3)->coatAlpha_0 = max(kernelContext_41->materials_0[_S360] * kernelContext_41->materials_0[_S360], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S356, 1.5f);
        (&surf_3)->coatP_0 = _S343 * coatF_0;

#line 1431
        float3 _S361;
        if(outside_1)
        {

#line 1432
            _S361 = float3(kernelContext_41->materials_0[mi_1 + 18U], kernelContext_41->materials_0[mi_1 + 19U], kernelContext_41->materials_0[mi_1 + 20U]);

#line 1432
        }
        else
        {

#line 1432
            _S361 = float3(0.0f) ;

#line 1432
        }

#line 1432
        (&surf_3)->sheenColor_0 = _S361;
        float _S362 = max(_S361.x, max(_S361.y, _S361.z));
        float _S363 = max(kernelContext_41->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S363 * _S363;

#line 1435
        float _S364;
        if(_S362 > 0.0f)
        {

#line 1436
            float _S365 = sheenAlbedo_0(_S356, _S363, kernelContext_41);

#line 1436
            _S364 = _S362 * _S365;

#line 1436
        }
        else
        {

#line 1436
            _S364 = 0.0f;

#line 1436
        }

#line 1436
        (&surf_3)->sheenP_0 = _S364;

#line 1436
        bool _S366;



        if(nrcCompiled_0)
        {

#line 1440
            _S366 = kernelContext_41->params_0[int(44)] != 0U;

#line 1440
        }
        else
        {

#line 1440
            _S366 = false;

#line 1440
        }

#line 1440
        bool _S367;

#line 1440
        if(_S366)
        {

#line 1440
            _S367 = _S306;

#line 1440
        }
        else
        {

#line 1440
            _S367 = false;

#line 1440
        }

#line 1440
        bool _S368;

#line 1440
        if(_S367)
        {

#line 1440
            _S368 = cls_4 == 0U;

#line 1440
        }
        else
        {

#line 1440
            _S368 = false;

#line 1440
        }

#line 1440
        bool _S369;

#line 1440
        if(_S368)
        {

#line 1440
            _S369 = !st_2->gi_0;

#line 1440
        }
        else
        {

#line 1440
            _S369 = false;

#line 1440
        }

#line 1440
        bool _S370;

#line 1440
        if(_S369)
        {

#line 1440
            bool _S371 = nrcFallback_0(pixel_8, kernelContext_41);

#line 1440
            _S370 = !_S371;

#line 1440
        }
        else
        {

#line 1440
            _S370 = false;

#line 1440
        }

#line 1440
        bool _S372;
        if(_S370)
        {

#line 1441
            _S372 = metallic_1 == 0.0f;

#line 1441
        }
        else
        {

#line 1441
            _S372 = false;

#line 1441
        }

#line 1441
        bool _S373;

#line 1441
        if(_S372)
        {

#line 1441
            _S373 = transmission_2 == 0.0f;

#line 1441
        }
        else
        {

#line 1441
            _S373 = false;

#line 1441
        }

#line 1441
        bool _S374;

#line 1441
        if(_S373)
        {

#line 1441
            _S374 = ((&surf_3)->coat_0) == 0.0f;

#line 1441
        }
        else
        {

#line 1441
            _S374 = false;

#line 1441
        }

#line 1441
        bool nrcCut_0;

#line 1441
        if(_S374)
        {

#line 1441
            nrcCut_0 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1441
        }
        else
        {

#line 1441
            nrcCut_0 = false;

#line 1441
        }

#line 1441
        k_6 = 0U;



        for(;;)
        {

#line 1445
            if(k_6 < _S271)
            {
            }
            else
            {

#line 1445
                break;
            }
            uint o_7 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_41->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_41->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_41->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_41->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1452
                if(_S270)
                {

#line 1452
                    _S263 = depth_4 == 0U;

#line 1452
                }
                else
                {

#line 1452
                    _S263 = false;

#line 1452
                }

#line 1452
                _S263 = !_S263;

#line 1452
            }
            else
            {

#line 1452
                _S263 = false;

#line 1452
            }

#line 1452
            if(_S263)
            {

#line 1453
                k_6 = k_6 + 1U;

#line 1445
                continue;
            }

#line 1455
            uint _S375 = kernelContext_41->lights_0[o_7 + 14U];

#line 1455
            uint _S376 = recvMask_0(_S274, kernelContext_41);

#line 1455
            if((_S375 & _S376) == 0U)
            {

#line 1456
                k_6 = k_6 + 1U;

#line 1445
                continue;
            }

#line 1460
            if(kernelContext_41->lights_0[o_7] == 1U)
            {

#line 1460
                _S264 = true;

#line 1460
            }
            else
            {

#line 1460
                _S264 = virt_0;

#line 1460
            }

#line 1460
            if(_S264)
            {

#line 1460
                wi_6 = - normalize(vec_0);

#line 1460
                dist_4 = 1.00000001504746622e+30f;

#line 1460
                li_0 = col_0;

#line 1460
            }
            else
            {

#line 1468
                float3 toL_1 = vec_0 - p_10;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S377 = o_7 + 15U;

#line 1473
                if(kernelContext_41->lights_0[_S377] != 0U)
                {

#line 1473
                    float _S378 = iesFactor_0(kernelContext_41->lights_0[_S377] - 1U, - wi_7, kernelContext_41);

#line 1473
                    wi_6 = li_1 * float3(_S378) ;

#line 1473
                }
                else
                {

#line 1473
                    wi_6 = li_1;

#line 1473
                }

                if(kernelContext_41->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_41->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_41->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_41->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_41->lights_0[o_7 + 12U]))));

#line 1478
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1475
                }
                else
                {

#line 1475
                    li_0 = wi_6;

#line 1475
                }

#line 1475
                wi_6 = wi_7;

#line 1475
                dist_4 = dist_5;

#line 1460
            }

#line 1482
            float c_11 = dot(n_14, wi_6);
            float cSssRaw_0 = dot(nSss_1, wi_6);
            if(_S351)
            {

#line 1484
                float _S379 = 1.0f + _S353;

#line 1484
                cWrap_0 = max(0.0f, (cSssRaw_0 + _S353) / (_S379 * _S379));

#line 1484
            }
            else
            {

#line 1484
                cWrap_0 = max(c_11, 0.0f);

#line 1484
            }
            bool _S380 = c_11 > 0.0f;

#line 1485
            if(_S380)
            {

#line 1485
                chooseEnv_0 = true;

#line 1485
            }
            else
            {

#line 1485
                if(_S351)
                {

#line 1485
                    chooseEnv_0 = cWrap_0 > 0.0f;

#line 1485
                }
                else
                {

#line 1485
                    chooseEnv_0 = false;

#line 1485
                }

#line 1485
            }

#line 1485
            if(chooseEnv_0)
            {

#line 1485
                bool _S381 = occluded_0(p_10, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_41);


                if(_S270)
                {

#line 1488
                    track_0 = depth_4 == 0U;

#line 1488
                }
                else
                {

#line 1488
                    track_0 = false;

#line 1488
                }
                if(_S351)
                {

#line 1489
                    sssLift_0 = sss_0 * clamp(sssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1489
                }
                else
                {

#line 1489
                    sssLift_0 = 0.0f;

#line 1489
                }
                if(_S381)
                {

#line 1490
                    if(_S351)
                    {

#line 1490
                        diffVis_0 = sssLift_0 * sss_0;

#line 1490
                    }
                    else
                    {

#line 1490
                        diffVis_0 = 0.0f;

#line 1490
                    }

#line 1490
                }
                else
                {

#line 1490
                    diffVis_0 = 1.0f;

#line 1490
                }
                if(!_S381)
                {

#line 1491
                    _S265 = true;

#line 1491
                }
                else
                {

#line 1491
                    _S265 = track_0;

#line 1491
                }

#line 1491
                if(_S265)
                {

#line 1491
                    suits_0 = true;

#line 1491
                }
                else
                {

#line 1491
                    suits_0 = diffVis_0 > 0.0f;

#line 1491
                }

#line 1491
                if(suits_0)
                {
                    thread Lobes_0 l_3;
                    float3 _S382 = float3(0.0f) ;

#line 1494
                    (&l_3)->diffuse_0 = _S382;
                    (&l_3)->specular_1 = _S382;
                    if(_S380)
                    {

#line 1497
                        float3 _S383 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_11);

#line 1497
                        thread Surface_0 _S384 = surf_3;

#line 1497
                        Lobes_0 _S385 = evalLobes_0(&_S384, woL_6, _S383, kernelContext_41);

#line 1497
                        l_3 = _S385;

#line 1496
                    }

                    if(_S351)
                    {

#line 1498
                        ok_0 = cWrap_0 > 0.0f;

#line 1498
                    }
                    else
                    {

#line 1498
                        ok_0 = false;

#line 1498
                    }

#line 1498
                    if(ok_0)
                    {



                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, (&surf_3)->albedo_0 * float3(((1.0f - (&surf_3)->metallic_0) * (1.0f - (&surf_3)->transmission_1) * (1.0f - (&surf_3)->fSel_0) * (1.0f - (&surf_3)->coatP_0) / 3.1415927410125732f))  * float3(cWrap_0)  * mix(_S317, float3(0.69999998807907104f)  + float3(0.30000001192092896f)  * _S355, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 1498
                    }

#line 1505
                    float3 cd_1 = thr_2 * (&l_3)->diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * (&l_3)->specular_1 * li_0;
                    if(!virt_0)
                    {
                        float3 addD_0 = cd_1 * float3(diffVis_0) ;

#line 1509
                        float3 addS_0;
                        if(_S381)
                        {

#line 1510
                            addS_0 = _S382;

#line 1510
                        }
                        else
                        {

#line 1510
                            addS_0 = cs_1;

#line 1510
                        }
                        if(any(addD_0 > _S336))
                        {

#line 1511
                            reDI_0 = true;

#line 1511
                        }
                        else
                        {

#line 1511
                            reDI_0 = any(addS_0 > _S336);

#line 1511
                        }

#line 1511
                        if(reDI_0)
                        {

#line 1511
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, addD_0 + addS_0, addD_0, addS_0, kernelContext_41);

#line 1511
                        }

#line 1507
                    }

#line 1514
                    if(track_0)
                    {

#line 1514
                        reDI_0 = _S380;

#line 1514
                    }
                    else
                    {

#line 1514
                        reDI_0 = false;

#line 1514
                    }

#line 1514
                    if(reDI_0)
                    {
                        if(virt_0)
                        {

#line 1516
                            vv_0 = 0.0f;

#line 1516
                        }
                        else
                        {

#line 1516
                            vv_0 = lum_0(cd_1 + cs_1);

#line 1516
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;

#line 1517
                        float _S386;
                        if(_S381)
                        {

#line 1518
                            _S386 = 0.0f;

#line 1518
                        }
                        else
                        {

#line 1518
                            _S386 = vv_0;

#line 1518
                        }

#line 1518
                        st_2->visLit_0 = st_2->visLit_0 + _S386;
                        uint _S387 = kernelContext_41->lights_0[o_7 + 13U];

#line 1519
                        float3 _S388 = float3(c_11) ;

#line 1519
                        float3 _S389 = cd_1 / _S388;

#line 1519
                        float3 _S390 = cs_1 / _S388;

#line 1519
                        float _S391;

#line 1519
                        if(_S381)
                        {

#line 1519
                            _S391 = 0.0f;

#line 1519
                        }
                        else
                        {

#line 1519
                            _S391 = 1.0f;

#line 1519
                        }

#line 1519
                        float _S392;

#line 1519
                        if(_S381)
                        {

#line 1519
                            _S392 = 0.0f;

#line 1519
                        }
                        else
                        {

#line 1519
                            _S392 = c_11;

#line 1519
                        }

#line 1519
                        addSlot_0(pixel_8, _S387, _S389, _S390, wi_6, _S391, _S392, kernelContext_41);

#line 1514
                    }

#line 1491
                }

#line 1485
            }

#line 1445
            k_6 = k_6 + 1U;

#line 1445
        }

#line 1528
        uint _S393 = _S274 + 1U;

#line 1528
        uint objMat_4 = packObjMat_0(_S393, kernelContext_41->instances_0[_S315] + 1U);

#line 1528
        float _S394 = pf_0(11U, kernelContext_41);

#line 1528
        float _S395 = pf_0(15U, kernelContext_41);

#line 1528
        float _S396 = pf_0(19U, kernelContext_41);
        float3 camOrg_0 = float3(_S394, _S395, _S396);

#line 1529
        float _S397 = pf_0(10U, kernelContext_41);

#line 1529
        float _S398 = pf_0(14U, kernelContext_41);

#line 1529
        float _S399 = pf_0(18U, kernelContext_41);

        float _S400 = max(dot(p_10 - camOrg_0, - float3(_S397, _S398, _S399)), 0.0f);
        if(restirCompiled_0)
        {

#line 1532
            _S263 = depth_4 == 0U;

#line 1532
        }
        else
        {

#line 1532
            _S263 = false;

#line 1532
        }

#line 1532
        if(_S263)
        {

#line 1532
            _S264 = kernelContext_41->params_0[int(36)] != 0U;

#line 1532
        }
        else
        {

#line 1532
            _S264 = false;

#line 1532
        }

#line 1532
        bool refracted_0;

#line 1532
        if(_S264)
        {

#line 1532
            float _S401 = pf_0(3U, kernelContext_41);

            if(_S401 == 0.0f)
            {

#line 1534
                chooseEnv_0 = transmission_2 == 0.0f;

#line 1534
            }
            else
            {

#line 1534
                chooseEnv_0 = false;

#line 1534
            }

#line 1534
            if(chooseEnv_0)
            {

#line 1534
                _S265 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1534
            }
            else
            {

#line 1534
                _S265 = false;

#line 1534
            }
            if(_S265)
            {

#line 1535
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 1535
                    suits_0 = true;

#line 1535
                }
                else
                {

#line 1535
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 1535
                }

#line 1535
            }
            else
            {

#line 1535
                suits_0 = false;

#line 1535
            }
            if(suits_0)
            {

#line 1536
                ok_0 = (kernelContext_41->params_0[int(36)] & 1U) != 0U;

#line 1536
            }
            else
            {

#line 1536
                ok_0 = false;

#line 1536
            }

#line 1536
            if(ok_0)
            {

#line 1536
                reDI_0 = emitterCount_0 > 0U;

#line 1536
            }
            else
            {

#line 1536
                reDI_0 = false;

#line 1536
            }

            if(suits_0)
            {

#line 1538
                refracted_0 = (kernelContext_41->params_0[int(36)] & 2U) != 0U;

#line 1538
            }
            else
            {

#line 1538
                refracted_0 = false;

#line 1538
            }

#line 1538
            if(refracted_0)
            {

#line 1538
                track_0 = !_S270;

#line 1538
            }
            else
            {

#line 1538
                track_0 = false;

#line 1538
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 1541
                restirGbuffer_0(pixel_8, p_10, n_14, _S400, (&surf_3)->alpha_3, objMat_4, kernelContext_41);


                if(track_0)
                {

#line 1544
                    thread Surface_0 _S402 = surf_3;

#line 1544
                    restirGIPrepare_0(pixel_8, objMat_4, p_10, n_14, _S400, &_S402, T_2, B_2, woL_6, &rng_5, kernelContext_41);

#line 1544
                }

#line 1541
            }
            else
            {

#line 1541
                restirClear_0(pixel_8, kernelContext_41);

#line 1541
            }

#line 1532
        }
        else
        {

#line 1532
            reDI_0 = false;

#line 1532
        }

#line 1550
        if(reDI_0)
        {

#line 1550
            uint _S403 = recvMask_0(_S274, kernelContext_41);

#line 1550
            thread Surface_0 _S404 = surf_3;

#line 1550
            RestirPick_0 _S405 = restirDI_0(pixel_8, _S403, objMat_4, p_10, n_14, _S400, &_S404, T_2, B_2, woL_6, &rng_5, kernelContext_41);


            if(_S405.valid_0)
            {


                uint _S406 = _S405.e_1 - 1U;

#line 1557
                uint _S407 = recvMask_0(_S274, kernelContext_41);

#line 1555
                thread float3 wi_8;

#line 1555
                thread float3 g_4;
                thread float dist_6;

#line 1556
                thread float cosi_5;

#line 1556
                thread float plsa_5;

#line 1556
                bool _S408 = restirLight_0(_S406, _S407, _S405.x_6, p_10, n_14, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_41);


                bool _S409 = !_S405.occ_0;

#line 1559
                if(_S409)
                {

#line 1559
                    chooseEnv_0 = true;

#line 1559
                }
                else
                {

#line 1559
                    chooseEnv_0 = _S270;

#line 1559
                }

#line 1559
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1561
                    thread Surface_0 _S410 = surf_3;

#line 1561
                    float _S411 = restirMis_0(&_S410, woL_6, wiL_6, plsa_5);

#line 1561
                    thread Surface_0 _S412 = surf_3;

#line 1561
                    Lobes_0 _S413 = evalLobes_0(&_S412, woL_6, wiL_6, kernelContext_41);

#line 1561
                    float3 _S414 = float3((_S411 * _S405.W_0)) ;


                    float3 cd_2 = thr_2 * _S413.diffuse_0 * g_4 * _S414;
                    float3 cs_2 = thr_2 * _S413.specular_1 * g_4 * _S414;
                    if(_S409)
                    {

#line 1566
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_41);

#line 1566
                    }

                    if(_S270)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S405.occ_0)
                        {

#line 1572
                            dist_4 = 0.0f;

#line 1572
                        }
                        else
                        {

#line 1572
                            dist_4 = vv_1;

#line 1572
                        }

#line 1572
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S415 = cd_2 / float3(cosi_5) ;

#line 1573
                        float3 _S416 = cs_2 / float3(cosi_5) ;

#line 1573
                        float3 _S417 = wi_8;

#line 1573
                        if(_S405.occ_0)
                        {

#line 1573
                            cWrap_0 = 0.0f;

#line 1573
                        }
                        else
                        {

#line 1573
                            cWrap_0 = 1.0f;

#line 1573
                        }

#line 1573
                        if(_S405.occ_0)
                        {

#line 1573
                            sssLift_0 = 0.0f;

#line 1573
                        }
                        else
                        {

#line 1573
                            sssLift_0 = cosi_5;

#line 1573
                        }

#line 1573
                        addSlot_0(pixel_8, 3U, _S415, _S416, _S417, cWrap_0, sssLift_0, kernelContext_41);

#line 1568
                    }

#line 1559
                }

#line 1553
            }

#line 1550
        }

#line 1580
        float chooseLight_0 = Rng_next_0(&rng_5);
        if(reDI_0)
        {

#line 1581
            if(hasEnv_0)
            {

#line 1581
                dist_4 = 1.0f;

#line 1581
            }
            else
            {

#line 1581
                dist_4 = 0.0f;

#line 1581
            }

#line 1581
        }
        else
        {

#line 1581
            dist_4 = wDist_0;

#line 1581
        }
        if(hasEnv_0)
        {

#line 1582
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 1582
        }
        else
        {

#line 1582
            chooseEnv_0 = false;

#line 1582
        }
        if(emitterCount_0 > 0U)
        {

#line 1583
            _S265 = !chooseEnv_0;

#line 1583
        }
        else
        {

#line 1583
            _S265 = false;

#line 1583
        }

#line 1583
        if(_S265)
        {

#line 1583
            suits_0 = !reDI_0;

#line 1583
        }
        else
        {

#line 1583
            suits_0 = false;

#line 1583
        }

#line 1583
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
            float cosi_6 = dot(n_14, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 1601
                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1601
            }
            else
            {

#line 1601
                ok_0 = false;

#line 1601
            }

#line 1601
            if(ok_0)
            {

#line 1601
                uint _S418 = (as_type<uint>((kernelContext_41->emitters_0[e_3 + 14U])));

#line 1601
                uint _S419 = recvMask_0(_S274, kernelContext_41);

#line 1601
                refracted_0 = (_S418 & _S419) != 0U;

#line 1601
            }
            else
            {

#line 1601
                refracted_0 = false;

#line 1601
            }

#line 1601
            if(refracted_0)
            {

#line 1601
                bool _S420 = occluded_0(p_10, wi_9, dist_7 * 0.99900001287460327f, kernelContext_41);


                if(_S270)
                {

#line 1604
                    track_0 = depth_4 == 0U;

#line 1604
                }
                else
                {

#line 1604
                    track_0 = false;

#line 1604
                }
                bool _S421 = !_S420;

#line 1605
                bool _S422;

#line 1605
                if(_S421)
                {

#line 1605
                    _S422 = true;

#line 1605
                }
                else
                {

#line 1605
                    _S422 = track_0;

#line 1605
                }

#line 1605
                if(_S422)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_41->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_41->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1608
                    thread Surface_0 _S423 = surf_3;

#line 1608
                    float _S424 = reflectivePdf_0(&_S423, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1610
                        cWrap_0 = 1.0f;

#line 1610
                    }
                    else
                    {

#line 1610
                        float _S425 = pl_2 * pl_2;

#line 1610
                        cWrap_0 = _S425 / (_S425 + _S424 * _S424);

#line 1610
                    }
                    float3 le_2 = float3(kernelContext_41->emitters_0[e_3 + 9U], kernelContext_41->emitters_0[e_3 + 10U], kernelContext_41->emitters_0[e_3 + 11U]);

#line 1611
                    thread Surface_0 _S426 = surf_3;

#line 1611
                    Lobes_0 _S427 = evalLobes_0(&_S426, woL_6, wiL_7, kernelContext_41);

#line 1611
                    float3 _S428 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S427.diffuse_0 * le_2 / _S428 * float3(cWrap_0) ;
                    float3 cs_3 = thr_2 * _S427.specular_1 * le_2 / _S428 * float3(cWrap_0) ;
                    if(_S421)
                    {

#line 1615
                        thread Surface_0 _S429 = surf_3;

#line 1615
                        float3 _S430 = evalReflective_0(&_S429, woL_6, wiL_7, kernelContext_41);

#line 1615
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * _S430 * le_2 / _S428 * float3(cWrap_0) , cd_3, cs_3, kernelContext_41);

#line 1615
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S420)
                        {

#line 1621
                            sssLift_0 = 0.0f;

#line 1621
                        }
                        else
                        {

#line 1621
                            sssLift_0 = vv_2;

#line 1621
                        }

#line 1621
                        st_2->visLit_0 = st_2->visLit_0 + sssLift_0;

#line 1621
                        float3 _S431 = float3(cosi_6) ;
                        float3 _S432 = cd_3 / _S431;

#line 1622
                        float3 _S433 = cs_3 / _S431;

#line 1622
                        if(_S420)
                        {

#line 1622
                            diffVis_0 = 0.0f;

#line 1622
                        }
                        else
                        {

#line 1622
                            diffVis_0 = 1.0f;

#line 1622
                        }

#line 1622
                        if(_S420)
                        {

#line 1622
                            vv_0 = 0.0f;

#line 1622
                        }
                        else
                        {

#line 1622
                            vv_0 = cosi_6;

#line 1622
                        }

#line 1622
                        addSlot_0(pixel_8, 3U, _S432, _S433, wi_9, diffVis_0, vv_0, kernelContext_41);

#line 1617
                    }

#line 1605
                }

#line 1601
            }

#line 1583
        }

#line 1628
        if(chooseEnv_0)
        {
            float e1_0 = Rng_next_0(&rng_5);
            float e2_0 = Rng_next_0(&rng_5);
            float e3_1 = Rng_next_0(&rng_5);
            float e4_0 = Rng_next_0(&rng_5);
            thread float pdfE_0;
            thread float3 leE_0;

#line 1635
            float3 _S434 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_41);

            float cosi_7 = dot(n_14, _S434);
            if(pdfE_0 > 0.0f)
            {

#line 1638
                ok_0 = cosi_7 > 0.0f;

#line 1638
            }
            else
            {

#line 1638
                ok_0 = false;

#line 1638
            }

#line 1638
            if(ok_0)
            {

#line 1638
                bool _S435 = occluded_0(p_10, _S434, 1.00000001504746622e+30f, kernelContext_41);


                if(_S270)
                {

#line 1641
                    track_0 = depth_4 == 0U;

#line 1641
                }
                else
                {

#line 1641
                    track_0 = false;

#line 1641
                }
                bool _S436 = !_S435;

#line 1642
                if(_S436)
                {

#line 1642
                    refracted_0 = true;

#line 1642
                }
                else
                {

#line 1642
                    refracted_0 = track_0;

#line 1642
                }

#line 1642
                if(refracted_0)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_8 = float3(dot(_S434, T_2), dot(_S434, B_2), cosi_7);

#line 1645
                    thread Surface_0 _S437 = surf_3;

#line 1645
                    float _S438 = reflectivePdf_0(&_S437, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1647
                        cWrap_0 = 1.0f;

#line 1647
                    }
                    else
                    {

#line 1647
                        float _S439 = pl_3 * pl_3;

#line 1647
                        cWrap_0 = _S439 / (_S439 + _S438 * _S438);

#line 1647
                    }

#line 1647
                    thread Surface_0 _S440 = surf_3;

#line 1647
                    Lobes_0 _S441 = evalLobes_0(&_S440, woL_6, wiL_8, kernelContext_41);

#line 1647
                    float3 _S442 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S441.diffuse_0 * leE_0 / _S442 * float3(cWrap_0) ;
                    float3 cs_4 = thr_2 * _S441.specular_1 * leE_0 / _S442 * float3(cWrap_0) ;
                    if(_S436)
                    {

#line 1651
                        thread Surface_0 _S443 = surf_3;

#line 1651
                        float3 _S444 = evalReflective_0(&_S443, woL_6, wiL_8, kernelContext_41);

#line 1651
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * _S444 * leE_0 / _S442 * float3(cWrap_0) , cd_4, cs_4, kernelContext_41);

#line 1651
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S435)
                        {

#line 1657
                            sssLift_0 = 0.0f;

#line 1657
                        }
                        else
                        {

#line 1657
                            sssLift_0 = vv_3;

#line 1657
                        }

#line 1657
                        st_2->visLit_0 = st_2->visLit_0 + sssLift_0;
                        if(kernelContext_41->params_0[int(41)] == 0U)
                        {

#line 1658
                            float3 _S445 = float3(cosi_7) ;
                            float3 _S446 = cd_4 / _S445;

#line 1659
                            float3 _S447 = cs_4 / _S445;

#line 1659
                            if(_S435)
                            {

#line 1659
                                diffVis_0 = 0.0f;

#line 1659
                            }
                            else
                            {

#line 1659
                                diffVis_0 = 1.0f;

#line 1659
                            }

#line 1659
                            if(_S435)
                            {

#line 1659
                                vv_0 = 0.0f;

#line 1659
                            }
                            else
                            {

#line 1659
                                vv_0 = cosi_7;

#line 1659
                            }

#line 1659
                            addSlot_0(pixel_8, 3U, _S446, _S447, _S434, diffVis_0, vv_0, kernelContext_41);

#line 1658
                        }

#line 1653
                    }

#line 1642
                }

#line 1638
            }

#line 1628
        }

#line 1665
        if(nrcCut_0)
        {

            float3 _S448 = thr_2 * albedo_1 * float3((1.0f - fSel_1)) ;

#line 1668
            float3 _S449 = nrcQuery_0(p_10, n_14, kernelContext_41);

#line 1668
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S448 * _S449, kernelContext_41);

#line 1668
            alive_0 = false;

#line 1668
            thr_1 = thr_2;

            break;
        }



        float lobe_0 = Rng_next_0(&rng_5);
        float u1_3 = Rng_next_0(&rng_5);
        float u2_3 = Rng_next_0(&rng_5);
        float u3_1 = Rng_next_0(&rng_5);

#line 1684
        if(((&surf_3)->coat_0) > 0.0f)
        {

#line 1684
            float _S450 = Rng_next_0(&rng_5);

#line 1684
            cWrap_0 = _S450;

#line 1684
        }
        else
        {

#line 1684
            cWrap_0 = 1.0f;

#line 1684
        }
        if(((&surf_3)->sheenP_0) > 0.0f)
        {

#line 1685
            float _S451 = Rng_next_0(&rng_5);

#line 1685
            sssLift_0 = _S451;

#line 1685
        }
        else
        {

#line 1685
            sssLift_0 = 1.0f;

#line 1685
        }
        if(cWrap_0 < ((&surf_3)->coatP_0))
        {
            float3 h_7 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_7);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_7 - woL_6;
            float _S452 = wiL_9.z;
            float3 _S453 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S452, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1692
            ok_0 = _S452 > 0.0f;

#line 1692
            lobeCls_0 = 1U;

#line 1692
            refracted_0 = false;

#line 1692
            wi_6 = wiL_9;

#line 1692
            li_0 = _S453;

#line 1686
        }
        else
        {

#line 1694
            if(sssLift_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S454 = wiL_10.z;

#line 1699
                float3 _S455 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S356, _S454, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S454 * (&surf_3)->sheenP_0)) ;

#line 1699
                ok_0 = true;

#line 1699
                lobeCls_0 = 1U;

#line 1699
                refracted_0 = false;

#line 1699
                wi_6 = wiL_10;

#line 1699
                li_0 = _S455;

#line 1694
            }
            else
            {

#line 1701
                if(lobe_0 < metallic_1)
                {
                    float3 h_8 = sampleVndf_0(woL_6, _S347, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_8);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_8 - woL_6;
                    float _S456 = wiL_11.z;

#line 1706
                    bool _S457 = _S456 > 0.0f;
                    float3 _S458 = schlick_0(albedo_1, woh_1);

#line 1707
                    thread Surface_0 _S459 = surf_3;

#line 1707
                    float3 _S460 = multiscatterFactor_0(&_S459, _S356, kernelContext_41);

#line 1707
                    float3 _S461 = _S458 * _S460 * float3(G1_0(max(_S456, 0.0f), _S347)) ;

#line 1707
                    ok_0 = _S457;

#line 1707
                    lobeCls_0 = 1U;

#line 1707
                    refracted_0 = false;

#line 1707
                    wi_6 = wiL_11;

#line 1707
                    li_0 = _S461;

#line 1701
                }
                else
                {

#line 1709
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_9 = sampleVndf_0(woL_6, _S347, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_9);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_9 - woL_6;
                            float _S462 = wiL_12.z;
                            float3 _S463 = float3((G1_0(max(_S462, 0.0f), _S347) * (&surf_3)->tComp_0)) ;

#line 1717
                            ok_0 = _S462 > 0.0f;

#line 1717
                            lobeCls_0 = 1U;

#line 1717
                            refracted_0 = false;

#line 1717
                            wi_6 = wiL_12;

#line 1717
                            li_0 = _S463;

#line 1713
                        }
                        else
                        {

#line 1721
                            float r_7 = 1.0f / eta_2;
                            float k_7 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1722
                            float3 _S464 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S464 + float3((r_7 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_9;
                            float _S465 = wiL_13.z;

#line 1724
                            if(_S465 < 0.0f)
                            {

#line 1724
                                ok_0 = k_7 > 0.0f;

#line 1724
                            }
                            else
                            {

#line 1724
                                ok_0 = false;

#line 1724
                            }



                            float3 _S466 = albedo_1 * float3(G1_0(max(- _S465, 0.0f), _S347))  * _S464 * _S464 * float3((&surf_3)->tComp_0) ;

#line 1728
                            lobeCls_0 = 2U;

#line 1728
                            refracted_0 = true;

#line 1728
                            wi_6 = wiL_13;

#line 1728
                            li_0 = _S466;

#line 1713
                        }

#line 1709
                    }
                    else
                    {

#line 1731
                        if(u3_1 < fSel_1)
                        {
                            float3 h_10 = sampleVndf_0(woL_6, _S347, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_10);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_10 - woL_6;
                            float _S467 = wiL_14.z;
                            float3 _S468 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S467, 0.0f), _S347))) ;

#line 1737
                            ok_0 = _S467 > 0.0f;

#line 1737
                            lobeCls_0 = 1U;

#line 1737
                            wi_6 = wiL_14;

#line 1737
                            li_0 = _S468;

#line 1731
                        }
                        else
                        {

#line 1741
                            float3 _S469 = cosineLocal_0(u1_3, u2_3);

#line 1741
                            ok_0 = true;

#line 1741
                            lobeCls_0 = 0U;

#line 1741
                            wi_6 = _S469;

#line 1741
                            li_0 = albedo_1;

#line 1731
                        }

#line 1731
                        refracted_0 = false;

#line 1709
                    }

#line 1701
                }

#line 1694
            }

#line 1686
        }

#line 1745
        if(!ok_0)
        {

#line 1745
            alive_0 = false;

#line 1745
            thr_1 = thr_2;
            break;
        }

#line 1746
        uint cls_5;
        if(depth_4 == 0U)
        {

#line 1747
            cls_5 = lobeCls_0;

#line 1747
        }
        else
        {

#line 1747
            cls_5 = cls_4;

#line 1747
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 1750
            diffVis_0 = 0.0f;

#line 1750
        }
        else
        {

#line 1750
            thread Surface_0 _S470 = surf_3;

#line 1750
            float _S471 = reflectivePdf_0(&_S470, woL_6, wi_6);

#line 1750
            diffVis_0 = _S471;

#line 1750
        }

#line 1750
        st_2->qPrev_0 = diffVis_0;
        st_2->prevInst_0 = _S393;

        float3 dir_3 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_14);

        float side_0 = dot(dir_3, ng_0);
        if(refracted_0)
        {

#line 1756
            track_0 = side_0 >= 0.0f;

#line 1756
        }
        else
        {

#line 1756
            track_0 = side_0 <= 0.0f;

#line 1756
        }

#line 1756
        if(track_0)
        {

#line 1756
            dir_2 = dir_3;

#line 1756
            cls_4 = cls_5;

#line 1756
            alive_0 = false;

#line 1756
            thr_1 = thr_2;
            break;
        }

#line 1758
        if(side_0 > 0.0f)
        {

#line 1758
            vv_0 = 9.9999997473787516e-05f;

#line 1758
        }
        else
        {

#line 1758
            vv_0 = -9.9999997473787516e-05f;

#line 1758
        }

#line 1758
        float3 _S472 = hit_1 + ng_0 * float3(vv_0) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_4 >= (kernelContext_41->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S473 = Rng_next_0(&rng_5);

#line 1764
            if(_S473 > pr_0)
            {

#line 1764
                org_2 = _S472;

#line 1764
                dir_2 = dir_3;

#line 1764
                cls_4 = cls_5;

#line 1764
                alive_0 = false;

#line 1764
                thr_1 = thr_4;
                break;
            }

#line 1765
            thr_1 = thr_4 / float3(pr_0) ;

#line 1761
        }
        else
        {

#line 1761
            thr_1 = thr_4;

#line 1761
        }

#line 1149
        uint _S474 = once_0 + 1U;

#line 1149
        cls_4 = cls_5;

#line 1149
        dir_2 = dir_3;

#line 1149
        org_2 = _S472;

#line 1149
        chan_2 = chan_1;

#line 1149
        once_0 = _S474;

#line 1149
    }

#line 1769
    st_2->rng_0 = (&rng_5)->state_0;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 1775
        _S262 = st_2->gi_0;

#line 1775
    }
    else
    {

#line 1775
        _S262 = false;

#line 1775
    }

#line 1775
    if(_S262)
    {

        uint so_2 = restirScratch_0(pixel_8);

#line 1778
        k_6 = 0U;
        for(;;)
        {

#line 1779
            if(k_6 < 3U)
            {
            }
            else
            {

#line 1779
                break;
            }
            *(kernelContext_41->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_41->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 1779
            k_6 = k_6 + 1U;

#line 1779
        }

#line 1784
        *(kernelContext_41->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 1775
    }

#line 1786
    return alive_0;
}


#line 1810
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_42)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_42->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_42->restir_0+so_3);
    float m_1 = *(kernelContext_42->restir_0+(so_3 + 1U)) + 1.0f;
    float _S475 = *(kernelContext_42->restir_0+(so_3 + 2U));
    float3 _S476 = float3(*(kernelContext_42->restir_0+(so_3 + 3U)), *(kernelContext_42->restir_0+(so_3 + 4U)), *(kernelContext_42->restir_0+(so_3 + 5U)));
    float3 _S477 = float3(*(kernelContext_42->restir_0+(so_3 + 6U)), *(kernelContext_42->restir_0+(so_3 + 7U)), *(kernelContext_42->restir_0+(so_3 + 8U)));
    float3 _S478 = float3(*(kernelContext_42->restir_0+(so_3 + 9U)), *(kernelContext_42->restir_0+(so_3 + 10U)), *(kernelContext_42->restir_0+(so_3 + 11U)));
    float3 _S479 = float3(*(kernelContext_42->restir_0+(so_3 + 12U)), *(kernelContext_42->restir_0+(so_3 + 13U)), *(kernelContext_42->restir_0+(so_3 + 14U)));
    float _S480 = *(kernelContext_42->restir_0+(so_3 + 15U));

#line 1821
    float _S481 = *(kernelContext_42->restir_0+(so_3 + 16U));

#line 1821
    float _S482 = *(kernelContext_42->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_42->restir_0+(so_3 + 18U)), *(kernelContext_42->restir_0+(so_3 + 19U)), *(kernelContext_42->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_42->restir_0+(so_3 + 21U));

#line 1823
    bool own_0;
    if((as_type<uint>((*(kernelContext_42->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 1824
        own_0 = qPrev_1 > 0.0f;

#line 1824
    }
    else
    {

#line 1824
        own_0 = false;

#line 1824
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 1825
    float pSel_2;

#line 1825
    float wsum_6;

#line 1825
    float W_1;

#line 1825
    float3 lSel_2;

#line 1825
    float3 cSel_2;

#line 1825
    float3 xSel_2;

#line 1825
    float3 nSel_2;

#line 1825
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
            float _S483 = Rng_next_0(&r_8);

#line 1837
            if((_S483 * wsum_7) < wOwn_0)
            {


                float3 _S484 = float3(*(kernelContext_42->restir_0+(co_3 + 16U)), *(kernelContext_42->restir_0+(co_3 + 17U)), *(kernelContext_42->restir_0+(co_3 + 18U)));
                float3 _S485 = float3(*(kernelContext_42->restir_0+(co_3 + 19U)), *(kernelContext_42->restir_0+(co_3 + 20U)), *(kernelContext_42->restir_0+(co_3 + 21U)));
                if(_S480 > 9.9999997473787516e-05f)
                {

#line 1843
                    pSel_2 = giTotal_0.x / _S480;

#line 1843
                }
                else
                {

#line 1843
                    pSel_2 = 0.0f;

#line 1843
                }

#line 1843
                if(_S481 > 9.9999997473787516e-05f)
                {

#line 1843
                    wsum_6 = giTotal_0.y / _S481;

#line 1843
                }
                else
                {

#line 1843
                    wsum_6 = 0.0f;

#line 1843
                }

#line 1843
                if(_S482 > 9.9999997473787516e-05f)
                {

#line 1843
                    W_1 = giTotal_0.z / _S482;

#line 1843
                }
                else
                {

#line 1843
                    W_1 = 0.0f;

#line 1843
                }

#line 1843
                float3 _S486 = float3(pSel_2, wsum_6, W_1);

#line 1843
                pSel_2 = pOwn_0;

#line 1843
                lSel_2 = _S486;

#line 1843
                cSel_2 = cOwn_0;

#line 1843
                xSel_2 = _S484;

#line 1843
                nSel_2 = _S485;

#line 1837
            }
            else
            {

#line 1837
                pSel_2 = _S475;

#line 1837
                lSel_2 = _S479;

#line 1837
                cSel_2 = _S476;

#line 1837
                xSel_2 = _S477;

#line 1837
                nSel_2 = _S478;

#line 1837
            }

#line 1837
            wsum_6 = wsum_7;

#line 1831
        }
        else
        {

#line 1831
            pSel_2 = _S475;

#line 1831
            lSel_2 = _S479;

#line 1831
            cSel_2 = _S476;

#line 1831
            xSel_2 = _S477;

#line 1831
            nSel_2 = _S478;

#line 1831
            wsum_6 = wsum_5;

#line 1831
        }

#line 1831
        result_0 = d0_0;

#line 1827
    }
    else
    {

#line 1848
        float3 result_1 = d0_0 + giTotal_0;

#line 1848
        pSel_2 = _S475;

#line 1848
        lSel_2 = _S479;

#line 1848
        cSel_2 = _S476;

#line 1848
        xSel_2 = _S477;

#line 1848
        nSel_2 = _S478;

#line 1848
        wsum_6 = wsum_5;

#line 1848
        result_0 = result_1;

#line 1827
    }

#line 1853
    if(pSel_2 > 0.0f)
    {

#line 1853
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 1853
    }
    else
    {

#line 1853
        W_1 = 0.0f;

#line 1853
    }
    if(!isfinite(W_1))
    {

#line 1854
        own_0 = true;

#line 1854
    }
    else
    {

#line 1854
        own_0 = W_1 < 0.0f;

#line 1854
    }

#line 1854
    if(own_0)
    {

#line 1854
        own_0 = true;

#line 1854
    }
    else
    {

#line 1854
        own_0 = any(isnan(lSel_2));

#line 1854
    }

#line 1854
    if(own_0)
    {

#line 1854
        own_0 = true;

#line 1854
    }
    else
    {

#line 1854
        own_0 = any(isinf(lSel_2));

#line 1854
    }

#line 1854
    if(own_0)
    {


        float3 _S487 = float3(0.0f) ;

#line 1858
        W_1 = 0.0f;

#line 1858
        lSel_2 = _S487;

#line 1858
        pSel_2 = 0.0f;

#line 1854
    }

#line 1860
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 1860
    uint k_8 = 0U;
    for(;;)
    {

#line 1861
        if(k_8 < 3U)
        {
        }
        else
        {

#line 1861
            break;
        }
        *(kernelContext_42->restir_0+(co_3 + 16U + k_8)) = xSel_2[k_8];
        *(kernelContext_42->restir_0+(co_3 + 19U + k_8)) = nSel_2[k_8];
        *(kernelContext_42->restir_0+(co_3 + 22U + k_8)) = lSel_2[k_8];

#line 1861
        k_8 = k_8 + 1U;

#line 1861
    }

#line 1867
    *(kernelContext_42->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_42->restir_0+(co_3 + 26U)) = m_1;
    float device* _S488 = kernelContext_42->restir_0+(co_3 + 27U);

#line 1869
    if(pSel_2 > 0.0f)
    {

#line 1869
        k_8 = 1U;

#line 1869
    }
    else
    {

#line 1869
        k_8 = 0U;

#line 1869
    }

#line 1869
    *_S488 = (as_type<float>((k_8)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_43)
{

#line 1874
    Parts_0 _S489 = st_3->parts_0;

#line 1874
    float _S490 = st_3->visLit_0;

#line 1874
    float _S491 = st_3->visTotal_0;

#line 1874
    float3 _S492 = (&st_3->parts_0)->total_0;

#line 1874
    float3 radiance_0;

#line 1880
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 1885
            *(kernelContext_43->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1884
        }

#line 1884
        float3 _S493 = giFinish_0(_S492, pixel_10, kernelContext_43);

#line 1884
        radiance_0 = _S493;

#line 1880
    }
    else
    {

#line 1880
        radiance_0 = _S492;

#line 1880
    }

#line 1880
    bool _S494;

#line 1888
    if(any(isnan(radiance_0)))
    {

#line 1888
        _S494 = true;

#line 1888
    }
    else
    {

#line 1888
        _S494 = any(isinf(radiance_0));

#line 1888
    }

#line 1888
    Parts_0 parts_1;

#line 1888
    float visLit_1;

#line 1888
    float visTotal_1;

#line 1888
    if(_S494)
    {
        float3 _S495 = float3(0.0f) ;

#line 1890
        radiance_0 = _S495;

#line 1890
        (&parts_1)->total_0 = _S495;

#line 1890
        (&parts_1)->directDiffuse_0 = _S495;

#line 1890
        (&parts_1)->indirectDiffuse_0 = _S495;

#line 1890
        (&parts_1)->specular_0 = _S495;

#line 1890
        (&parts_1)->transmission_0 = _S495;

#line 1890
        (&parts_1)->emission_0 = _S495;

#line 1890
        visLit_1 = 0.0f;

#line 1890
        visTotal_1 = 0.0f;

#line 1888
    }
    else
    {

#line 1888
        parts_1 = _S489;

#line 1888
        visLit_1 = _S490;

#line 1888
        visTotal_1 = _S491;

#line 1888
    }

#line 1896
    uint o_8 = 3U * pixel_10;
    float device* _S496 = kernelContext_43->accum_0+o_8;

#line 1897
    *_S496 = *_S496 + radiance_0.x;
    uint _S497 = o_8 + 1U;

#line 1898
    float device* _S498 = kernelContext_43->accum_0+_S497;

#line 1898
    *_S498 = *_S498 + radiance_0.y;
    uint _S499 = o_8 + 2U;

#line 1899
    float device* _S500 = kernelContext_43->accum_0+_S499;

#line 1899
    *_S500 = *_S500 + radiance_0.z;
    if(kernelContext_43->params_0[int(32)] != 0U)
    {
        float l_4 = lum_0(radiance_0);
        float device* _S501 = kernelContext_43->pixelStats_0+o_8;

#line 1903
        *_S501 = *_S501 + 1.0f;
        float device* _S502 = kernelContext_43->pixelStats_0+_S497;

#line 1904
        *_S502 = *_S502 + l_4;
        float device* _S503 = kernelContext_43->pixelStats_0+_S499;

#line 1905
        *_S503 = *_S503 + l_4 * l_4;

#line 1900
    }

#line 1908
    if(kernelContext_43->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S504 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

#line 1911
        uint k_9 = 0U;
        for(;;)
        {

#line 1912
            if(k_9 < 5U)
            {
            }
            else
            {

#line 1912
                break;
            }
            uint _S505 = lo_1 + 3U * k_9;

#line 1914
            float device* _S506 = kernelContext_43->lighting_0+_S505;

#line 1914
            *_S506 = *_S506 + _S504[k_9].x;
            float device* _S507 = kernelContext_43->lighting_0+(_S505 + 1U);

#line 1915
            *_S507 = *_S507 + _S504[k_9].y;
            float device* _S508 = kernelContext_43->lighting_0+(_S505 + 2U);

#line 1916
            *_S508 = *_S508 + _S504[k_9].z;

#line 1912
            k_9 = k_9 + 1U;

#line 1912
        }

#line 1918
        float device* _S509 = kernelContext_43->lighting_0+(lo_1 + 15U);

#line 1918
        *_S509 = *_S509 + visLit_1;
        float device* _S510 = kernelContext_43->lighting_0+(lo_1 + 16U);

#line 1919
        *_S510 = *_S510 + visTotal_1;

#line 1908
    }

#line 1921
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* accum_1 [[buffer(8)]])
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
    (&kernelContext_44)->lights_0 = lights_1;

#line 9
    (&kernelContext_44)->vnormals_0 = vnormals_1;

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

    uint _S511 = tid_0.x;

#line 11
    bool _S512;

#line 11
    if(_S511 >= params_1[int(0)])
    {

#line 11
        _S512 = true;

#line 11
    }
    else
    {

#line 11
        _S512 = (tid_0.y) >= ((&kernelContext_44)->params_0)[int(1)];

#line 11
    }

#line 11
    if(_S512)
    {

#line 12
        return;
    }

#line 13
    uint _S513 = tid_0.y;

#line 13
    uint _S514 = _S513 * (&kernelContext_44)->params_0[int(0)] + _S511;

#line 13
    uint k_10 = 0U;
    for(;;)
    {

#line 14
        if(k_10 < ((&kernelContext_44)->params_0)[int(35)])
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
            bool _S515 = pixelActive_0(_S514, &kernelContext_44);

#line 16
            _S512 = !_S515;

#line 16
        }
        else
        {

#line 16
            _S512 = false;

#line 16
        }

#line 16
        if(_S512)
        {

#line 17
            return;
        }

#line 17
        PathState_0 _S516 = generatePathFor_0(_S511, _S513, (&kernelContext_44)->params_0[int(6)] + k_10, &kernelContext_44);
        thread PathState_0 st_4 = _S516;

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
            Hit_0 _S517 = traceClosest_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_44);

#line 19
            thread Hit_0 _S518 = _S517;

#line 19
            bool _S519 = shadePath_0(&st_4, &_S518, depth_5, _S514, &kernelContext_44);

            if(!_S519)
            {

#line 22
                break;
            }

#line 19
            depth_5 = depth_5 + 1U;

#line 19
        }

#line 19
        thread PathState_0 _S520 = st_4;

#line 19
        finishPath_0(&_S520, _S514, &kernelContext_44);

#line 14
        k_10 = k_10 + 1U;

#line 14
    }

#line 26
    return;
}

