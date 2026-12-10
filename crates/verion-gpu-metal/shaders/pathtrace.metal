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


#line 33 "shaders/include/pt_core.slang"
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


#line 91
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 91
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 1575
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S1 = 3U * p_0;

#line 1577
    float device* _S2 = kernelContext_1->pixelStats_0+_S1;

#line 1577
    float n_0 = *_S2;
    if((*_S2) < float(kernelContext_1->params_0[int(34)]))
    {

#line 1579
        return true;
    }

#line 1580
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S1 + 1U)) / n_0;

    float _S3 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S1 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 1582
    float _S4 = pf_0(33U, kernelContext_1);

#line 1582
    return _S3 > (_S4 * max(mean_0, 0.05000000074505806f));
}


#line 74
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


#line 84
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S5 = pcg_0(this_0->state_0);

#line 86
    this_0->state_0 = _S5;
    return float(_S5 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 640
    float _S6 = pf_0(2U, kernelContext_2);

    float _S7 = float(w_1);

#line 642
    float _S8 = float(h_0);

#line 642
    float aspect_0 = _S7 / _S8;
    float _S9 = float(px_0);

#line 643
    float _S10 = Rng_next_0(&rng_1);

#line 643
    float _S11 = 2.0f * (_S9 + _S10) / _S7 - 1.0f;

#line 643
    float _S12 = pf_0(39U, kernelContext_2);

#line 643
    float u_0 = (_S11 + _S12) * aspect_0 * _S6;
    float _S13 = float(py_0);

#line 644
    float _S14 = Rng_next_0(&rng_1);

#line 644
    float _S15 = 1.0f - 2.0f * (_S13 + _S14) / _S8;

#line 644
    float _S16 = pf_0(40U, kernelContext_2);
    float3 _S17 = float3(u_0, (_S15 + _S16) * _S6, -1.0f);

#line 645
    float _S18 = pf_0(4U, kernelContext_2);

#line 645
    float3 focal_0 = _S17 * float3(_S18) ;

#line 645
    float _S19 = pf_0(3U, kernelContext_2);
    float _S20 = Rng_next_0(&rng_1);

#line 646
    float lensR_0 = _S19 * sqrt(_S20);
    float _S21 = Rng_next_0(&rng_1);

#line 647
    float lensA_0 = 6.2831854820251465f * _S21;
    float _S22 = lensR_0 * cos(lensA_0);

#line 648
    float _S23 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S22, _S23, 0.0f));
    thread PathState_0 s_1;

#line 650
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 654
        float st_0 = _S25 * _S24;

#line 654
        float _S26 = pf_0(9U, kernelContext_2);

#line 654
        float _S27 = pf_0(13U, kernelContext_2);

#line 654
        float _S28 = pf_0(17U, kernelContext_2);

#line 661
        float3 _S29 = float3(_S26, _S27, _S28);

#line 661
        float _S30 = pf_0(87U, kernelContext_2);

#line 661
        float _S31 = pf_0(91U, kernelContext_2);

#line 661
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 660
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 660
        float _S34 = pf_0(10U, kernelContext_2);

#line 660
        float _S35 = pf_0(14U, kernelContext_2);

#line 660
        float _S36 = pf_0(18U, kernelContext_2);

#line 666
        float3 _S37 = float3(_S34, _S35, _S36);

#line 666
        float _S38 = pf_0(88U, kernelContext_2);

#line 666
        float _S39 = pf_0(92U, kernelContext_2);

#line 666
        float _S40 = pf_0(96U, kernelContext_2);

#line 665
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 665
        float _S41 = pf_0(11U, kernelContext_2);

#line 665
        float _S42 = pf_0(15U, kernelContext_2);

#line 665
        float _S43 = pf_0(19U, kernelContext_2);

#line 671
        float3 _S44 = float3(_S41, _S42, _S43);

#line 671
        float _S45 = pf_0(89U, kernelContext_2);

#line 671
        float _S46 = pf_0(93U, kernelContext_2);

#line 671
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S22)  + cy_1 * float3(_S23)  + cz_1 * float3(0.0f)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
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
            uint _S48 = 4U * r_0;

#line 685
            uint _S49 = 8U + _S48;

#line 685
            uint _S50 = 9U + _S48;

#line 685
            uint _S51 = 10U + _S48;

#line 685
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * _S22 + (as_type<float>((kernelContext_2->params_0[_S50]))) * _S23 + (as_type<float>((kernelContext_2->params_0[_S51]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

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

#line 702
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 702
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 702
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 702
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 702
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 702
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 625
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


#line 706 "shaders/include/pt_core.slang"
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

#line 715
        bool _S53 = ((&q_0)->next());

#line 715
        if(_S53)
        {
        }
        else
        {

#line 715
            break;
        }

#line 715
    }
    thread Hit_0 h_1;
    uint _S54 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 717
    bool _S55 = _S54 == 1U;

#line 717
    (&h_1)->hit_0 = _S55;

#line 717
    uint _S56;
    if(_S55)
    {

#line 718
        uint _S57 = ((&q_0)->get_committed_instance_id());

#line 718
        _S56 = _S57;

#line 718
    }
    else
    {

#line 718
        _S56 = 0U;

#line 718
    }

#line 718
    (&h_1)->inst_0 = _S56;
    if((&h_1)->hit_0)
    {

#line 719
        uint _S58 = ((&q_0)->get_committed_primitive_id());

#line 719
        _S56 = _S58;

#line 719
    }
    else
    {

#line 719
        _S56 = 0U;

#line 719
    }

#line 719
    (&h_1)->prim_0 = _S56;

#line 719
    float _S59;
    if((&h_1)->hit_0)
    {

#line 720
        float _S60 = ((&q_0)->get_committed_distance());

#line 720
        _S59 = _S60;

#line 720
    }
    else
    {

#line 720
        _S59 = 0.0f;

#line 720
    }

#line 720
    (&h_1)->t_0 = _S59;
    return h_1;
}


#line 56
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 734
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 734
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1000
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_4)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_4->params_0[int(6)] & 1U);
    float _S61 = (as_type<float>((0U)));

#line 1003
    *(kernelContext_4->restir_0+(co_0 + 14U)) = _S61;
    *(kernelContext_4->restir_0+(co_0 + 27U)) = _S61;
    return;
}


#line 93
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_5)
{
    float limit_0 = (as_type<float>((kernelContext_5->params_0[int(83)])));

#line 95
    bool _S62;
    if(depth_0 > 0U)
    {

#line 96
        _S62 = limit_0 > 0.0f;

#line 96
    }
    else
    {

#line 96
        _S62 = false;

#line 96
    }

#line 96
    float3 _S63;

#line 96
    if(_S62)
    {
        float _S64 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S64 > limit_0)
        {

#line 99
            _S63 = c_0 * float3((limit_0 / _S64)) ;

#line 99
        }
        else
        {

#line 99
            _S63 = c_0;

#line 99
        }

#line 96
    }
    else
    {

#line 96
        _S63 = c_0;

#line 96
    }

#line 102
    return _S63;
}


#line 511
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_1, float3 c_1)
{
    if(depth_1 == 0U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_6)
{

#line 487
    float3 _S65 = clampIndirect_0(depth_2, c_2, kernelContext_6);


    this_2->total_0 = this_2->total_0 + _S65;
    Parts_file_0(this_2, depth_2, cls_2, _S65);
    return;
}


#line 279
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_7)
{
    uint w_2 = kernelContext_7->params_0[int(24)];
    uint h_2 = kernelContext_7->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_2)), h_2 - 1U);
    return;
}


#line 272
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_8)
{
    uint o_0 = 3U * (j_1 * kernelContext_8->params_0[int(24)] + i_2);
    return float3(kernelContext_8->envPixels_0[o_0], kernelContext_8->envPixels_0[o_0 + 1U], kernelContext_8->envPixels_0[o_0 + 2U]);
}


#line 212
float lum_0(float3 c_3)
{

#line 212
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 298
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint i_3;

#line 300
    thread uint j_2;

#line 300
    envCoords_0(d_1, &i_3, &j_2, kernelContext_9);

#line 300
    float3 _S66 = envTexel_0(i_3, j_2, kernelContext_9);

    float _S67 = lum_0(_S66);

#line 302
    float _S68 = pf_0(26U, kernelContext_9);

#line 302
    return _S67 * _S68;
}


#line 289
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_10)
{
    thread uint i_4;

#line 291
    thread uint j_3;

#line 291
    envCoords_0(d_2, &i_4, &j_3, kernelContext_10);

#line 291
    float3 _S69 = envTexel_0(i_4, j_3, kernelContext_10);

    return _S69;
}


#line 119
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_11)
{

#line 119
    uint _S70 = 3U * v_2;

#line 119
    return float3(kernelContext_11->positions_0[_S70], kernelContext_11->positions_0[_S70 + 1U], kernelContext_11->positions_0[_S70 + 2U]);
}


#line 121
float3 transformPoint_0(uint base_0, float3 p_1, KernelContext_0 thread* kernelContext_12)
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
        r_1[row_0] = (as_type<float>((kernelContext_12->instances_0[o_1]))) * p_1.x + (as_type<float>((kernelContext_12->instances_0[o_1 + 1U]))) * p_1.y + (as_type<float>((kernelContext_12->instances_0[o_1 + 2U]))) * p_1.z + (as_type<float>((kernelContext_12->instances_0[o_1 + 3U])));

#line 124
        row_0 = row_0 + 1U;

#line 124
    }

#line 129
    return r_1;
}


#line 329
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_13)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_13->texInfo_0[ti_0 + 1U], kernelContext_13->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_13->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_13->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_13->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 547
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_0, KernelContext_0 thread* kernelContext_14)
{
    uint _S71 = instIdx_0 * 16U;

#line 549
    uint mi_0 = kernelContext_14->instances_0[_S71 + 2U] * 24U;
    float op_0 = kernelContext_14->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_14->materials_0[mi_0 + 23U]);

#line 551
    bool _S72;
    if(tex_1 > 0U)
    {

#line 552
        _S72 = op_0 > 0.0f;

#line 552
    }
    else
    {

#line 552
        _S72 = false;

#line 552
    }

#line 552
    float op_1;

#line 552
    if(_S72)
    {
        uint tri_0 = kernelContext_14->instances_0[_S71 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_14->instances_0[_S71];
        float2 uv0_0 = float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0) + 1U]);
        uint _S73 = tri_0 + 1U;
        uint _S74 = tri_0 + 2U;

#line 558
        float3 _S75 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_14);

#line 558
        op_1 = op_0 * _S75.x;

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
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_15)
{

#line 144
    uint _S76 = 3U * v_3;

#line 144
    return float3(kernelContext_15->vnormals_0[_S76], kernelContext_15->vnormals_0[_S76 + 1U], kernelContext_15->vnormals_0[_S76 + 2U]);
}


#line 134
float3 transformNormal_0(uint base_1, float3 n_1, KernelContext_0 thread* kernelContext_16)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_16->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_16->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 139
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 140
        s_2 = -1.0f;

#line 140
    }
    else
    {

#line 140
        s_2 = 1.0f;

#line 140
    }
    return float3(s_2)  * float3(dot(c0_0, n_1), dot(cross(r2_0, r0_0), n_1), dot(cross(r0_0, r1_0), n_1));
}


#line 226
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_17)
{

#line 226
    return kernelContext_17->lights_0[kernelContext_17->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 225
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_18)
{

#line 225
    return kernelContext_18->lights_0[kernelContext_18->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
}


#line 186
void basis_0(float3 n_2, float3 thread* t_1, float3 thread* b_0)
{

#line 186
    float3 a_0;

    if((abs(n_2.x)) > 0.89999997615814209f)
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
    float3 _S77 = normalize(cross(n_2, a_0));

#line 189
    *b_0 = _S77;
    *t_1 = cross(_S77, n_2);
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
    float _S78 = eta_0 * cost_0;

#line 181
    float rs_0 = (cosi_0 - _S78) / (cosi_0 + _S78);
    float _S79 = eta_0 * cosi_0;

#line 182
    float rp_0 = (_S79 - cost_0) / (_S79 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 223
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_19)
{

#line 223
    return (as_type<float>((kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + i_5])));
}


#line 391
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
    uint _S84 = k_0 * 16U * 16U;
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

        uint _S85 = 1280U + (_S84 + ((z0_0 + k_0) * 16U + _S81) * 16U + _S80);

#line 407
        float _S86 = albedoAt_0(_S85, kernelContext_20);

#line 407
        float _S87 = albedoAt_0(_S85 + 1U, kernelContext_20);

#line 407
        float a_1 = mix(_S86, _S87, _S82);
        uint _S88 = _S85 + 16U;

#line 408
        float _S89 = albedoAt_0(_S88, kernelContext_20);

#line 408
        float _S90 = albedoAt_0(_S88 + 1U, kernelContext_20);
        c_4[k_0] = mix(a_1, mix(_S89, _S90, _S82), _S83);

#line 404
        k_0 = k_0 + 1U;

#line 404
    }

#line 411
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

#line 423
    float _S94 = albedoAt_0(_S93, kernelContext_21);

#line 423
    float _S95 = albedoAt_0(_S93 + 1U, kernelContext_21);

#line 423
    float a_2 = mix(_S94, _S95, fx_0);
    uint _S96 = 1024U + (_S92 + 1U) * 16U + _S91;

#line 424
    float _S97 = albedoAt_0(_S96, kernelContext_21);

#line 424
    float _S98 = albedoAt_0(_S96 + 1U, kernelContext_21);
    return mix(a_2, mix(_S97, _S98, fx_0), fy_0);
}


#line 58
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 111
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_22)
{
    uint w_3 = kernelContext_22->params_0[int(0)];
    uint _S99 = pixel_3 / w_3;

#line 114
    uint _S100 = _S99 * 32U / kernelContext_22->params_0[int(1)];

#line 114
    uint _S101 = _S100 * 32U;

#line 114
    uint _S102 = pixel_3 % w_3;

#line 114
    uint _S103 = _S102 * 32U / w_3;

#line 114
    uint tile_0 = _S101 + _S103;
    return ((kernelContext_22->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 230
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_23)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 5U]))))), dot(d_3, float3((as_type<float>((kernelContext_23->lights_0[po_0]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_23->lights_0[po_0 + 2U])))))));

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

    uint _S104 = min(uint(th_0), 179U);
    uint _S105 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S104);

    uint t_2 = po_0 + 9U;
    uint _S106 = t_2 + _S105 * 181U + _S104;
    uint _S107 = t_2 + (_S105 + 1U) * 181U + _S104;
    return mix(mix((as_type<float>((kernelContext_23->lights_0[_S106]))), (as_type<float>((kernelContext_23->lights_0[_S106 + 1U]))), ft_0), mix((as_type<float>((kernelContext_23->lights_0[_S107]))), (as_type<float>((kernelContext_23->lights_0[_S107 + 1U]))), ft_0), ph_1 - float(_S105));
}


#line 566
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_24)
{
    bool _S108 = kernelContext_24->params_0[int(81)] == 0U;

#line 568
    uint layer_0 = 0U;

#line 568
    float3 _S109 = o_2;

#line 568
    float _S110 = tmax_0;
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
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S109;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S110;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_24->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 578
            bool _S111 = ((&q_1)->next());

#line 578
            if(_S111)
            {
            }
            else
            {

#line 578
                break;
            }

#line 578
        }
        uint _S112 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 579
        if(_S112 != 1U)
        {

#line 580
            return false;
        }

#line 581
        if(_S108)
        {

#line 582
            return true;
        }

#line 583
        uint _S113 = ((&q_1)->get_committed_instance_id());

#line 583
        uint _S114 = ((&q_1)->get_committed_primitive_id());

#line 583
        float2 _S115 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 583
        float _S116 = opacityAt_0(_S113, _S114, _S115, kernelContext_24);
        if(_S116 >= 1.0f)
        {

#line 585
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S109.x))) * 73856093U) ^ ((as_type<uint>((_S109.y))) * 19349663U)) ^ ((as_type<uint>((_S109.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S116)
        {

#line 594
            return true;
        }

#line 595
        float _S117 = ((&q_1)->get_committed_distance());

#line 595
        float adv_0 = _S117 + 9.9999997473787516e-05f;
        float3 _S118 = _S109 + d_4 * float3(adv_0) ;
        float _S119 = _S110 - adv_0;
        if(_S119 <= 0.0f)
        {

#line 599
            return false;
        }

#line 569
        layer_0 = layer_0 + 1U;

#line 569
        _S109 = _S118;

#line 569
        _S110 = _S119;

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
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_25)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S120 = min(uint(x_3), 30U);
    uint _S121 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S120);
    float fy_1 = y_2 - float(_S121);
    uint _S122 = _S121 * 32U + _S120;

#line 373
    float _S123 = albedoAt_0(_S122, kernelContext_25);

#line 373
    float _S124 = albedoAt_0(_S122 + 1U, kernelContext_25);

#line 373
    float a_3 = mix(_S123, _S124, fx_1);
    uint _S125 = (_S121 + 1U) * 32U + _S120;

#line 374
    float _S126 = albedoAt_0(_S125, kernelContext_25);

#line 374
    float _S127 = albedoAt_0(_S125 + 1U, kernelContext_25);
    return mix(a_3, mix(_S126, _S127, fx_1), fy_1);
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
float3 multiscatterFactor_0(const Surface_0 thread* s_3, float cosO_3, KernelContext_0 thread* kernelContext_26)
{
    if(kernelContext_26->params_0[int(29)] == 0U)
    {

#line 385
        return float3(1.0f) ;
    }

#line 385
    float3 _S128 = s_3->albedo_0;

#line 385
    float _S129 = ggxAlbedo_0(cosO_3, s_3->alpha_3, kernelContext_26);
    return float3(1.0f)  + _S128 * float3((1.0f / max(_S129, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_4, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_27)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S130 = max(dot(woL_0, hh_0), 0.0f);

    float _S131 = hh_0.z;

#line 445
    float _S132 = woL_0.z;

#line 445
    float _S133 = wiL_0.z;

#line 445
    float _S134 = 4.0f * _S132;

#line 445
    float core_0 = D_0(_S131, s_4->alpha_3) * G1_0(_S132, s_4->alpha_3) * G1_0(_S133, s_4->alpha_3) / _S134;

#line 445
    float _S135 = s_4->transmission_1;

    thread Lobes_0 l_0;

#line 447
    float _S136 = s_4->metallic_0;

#line 447
    float3 _S137 = s_4->albedo_0;
    float3 _S138 = float3(s_4->metallic_0)  * schlick_0(s_4->albedo_0, _S130);

#line 448
    float3 _S139 = multiscatterFactor_0(s_4, _S132, kernelContext_27);
    float _S140 = 1.0f - _S136;

#line 449
    float _S141 = 1.0f - _S135;

#line 448
    (&l_0)->specular_1 = _S138 * _S139 * float3(core_0)  + float3((_S140 * (_S135 * fresnelDielectric_0(_S130, s_4->eta_1) * s_4->tComp_0 + _S141 * fresnelDielectric_0(_S130, s_4->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S140 * _S141 * (1.0f - s_4->fSel_0)))  * _S137 * float3((_S133 / 3.1415927410125732f)) ;

#line 450
    float _S142 = s_4->sheenP_0;

    if((s_4->sheenP_0) > 0.0f)
    {

#line 452
        float3 _S143 = float3((1.0f - _S142)) ;

        (&l_0)->specular_1 = _S143 * (&l_0)->specular_1 + s_4->sheenColor_0 * float3(sheenCore_0(_S132, _S133, _S131, s_4->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S143;

#line 452
    }

#line 452
    float _S144 = s_4->coat_0;

#line 457
    if((s_4->coat_0) > 0.0f)
    {

#line 457
        float3 _S145 = float3((1.0f - s_4->coatP_0)) ;

#line 463
        (&l_0)->specular_1 = _S145 * (&l_0)->specular_1 + float3((_S144 * fresnelDielectric_0(_S130, 1.5f) * (D_0(_S131, s_4->coatAlpha_0) * G1_0(_S132, s_4->coatAlpha_0) * G1_0(_S133, s_4->coatAlpha_0) / _S134))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S145;

#line 457
    }

#line 466
    return l_0;
}


#line 495
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_3, float3 c_6, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_28)
{
    if(depth_3 > 0U)
    {

#line 497
        float3 _S146 = clampIndirect_0(depth_3, c_6, kernelContext_28);


        this_3->total_0 = this_3->total_0 + _S146;
        Parts_file_0(this_3, depth_3, cls_3, _S146);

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
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_5, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_29)
{

#line 251
    bool _S147;

    if(any(isnan(u_1)))
    {

#line 253
        _S147 = true;

#line 253
    }
    else
    {

#line 253
        _S147 = any(isinf(u_1));

#line 253
    }

#line 253
    if(_S147)
    {

#line 253
        _S147 = true;

#line 253
    }
    else
    {

#line 253
        _S147 = any(isnan(s_5));

#line 253
    }

#line 253
    if(_S147)
    {

#line 253
        _S147 = true;

#line 253
    }
    else
    {

#line 253
        _S147 = any(isinf(s_5));

#line 253
    }

#line 253
    if(_S147)
    {

#line 254
        return;
    }

#line 255
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_5);
    float device* _S148 = kernelContext_29->lighting_0+o_3;

#line 258
    *_S148 = *_S148 + u_1.x;
    float device* _S149 = kernelContext_29->lighting_0+(o_3 + 1U);

#line 259
    *_S149 = *_S149 + u_1.y;
    float device* _S150 = kernelContext_29->lighting_0+(o_3 + 2U);

#line 260
    *_S150 = *_S150 + u_1.z;
    float device* _S151 = kernelContext_29->lighting_0+(o_3 + 3U);

#line 261
    *_S151 = *_S151 + w_4;
    float device* _S152 = kernelContext_29->lighting_0+(o_3 + 4U);

#line 262
    *_S152 = *_S152 + w_4 * r_3;
    float device* _S153 = kernelContext_29->lighting_0+(o_3 + 5U);

#line 263
    *_S153 = *_S153 + s_5.x;
    float device* _S154 = kernelContext_29->lighting_0+(o_3 + 6U);

#line 264
    *_S154 = *_S154 + s_5.y;
    float device* _S155 = kernelContext_29->lighting_0+(o_3 + 7U);

#line 265
    *_S155 = *_S155 + s_5.z;
    float device* _S156 = kernelContext_29->lighting_0+(o_3 + 8U);

#line 266
    *_S156 = *_S156 + wd_0 * wi_0.x;
    float device* _S157 = kernelContext_29->lighting_0+(o_3 + 9U);

#line 267
    *_S157 = *_S157 + wd_0 * wi_0.y;
    float device* _S158 = kernelContext_29->lighting_0+(o_3 + 10U);

#line 268
    *_S158 = *_S158 + wd_0 * wi_0.z;
    float device* _S159 = kernelContext_29->lighting_0+(o_3 + 11U);

#line 269
    *_S159 = *_S159 + wd_0 * lit_0;
    return;
}


#line 900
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


#line 469
float3 evalReflective_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_31)
{

#line 469
    Lobes_0 _S160 = evalLobes_0(s_6, woL_1, wiL_1, kernelContext_31);


    return _S160.specular_1 + _S160.diffuse_0;
}


#line 916
void restirGIPrepare_0(uint pixel_6, float3 p_3, float3 n_4, float pHitT_0, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_32)
{
    uint w_5 = kernelContext_32->params_0[int(0)];
    uint _S161 = kernelContext_32->params_0[int(6)] & 1U;
    float _S162 = float(max(kernelContext_32->params_0[int(38)], 1U));



    float3 _S163 = float3(0.0f) ;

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



    if(kernelContext_32->params_0[int(6)] > 0U)
    {
        uint _S164 = pixel_6 % w_5;

#line 930
        int nx_0 = int(_S164);
        uint _S165 = pixel_6 / w_5;

#line 931
        int ny_0 = int(_S165);
        uint _S166 = kernelContext_32->params_0[int(85)];
        int _S167 = int(kernelContext_32->params_0[int(84)]);

#line 933
        pSel_0 = 0.0f;

#line 933
        cSel_0 = _S163;

#line 933
        xSel_0 = _S163;

#line 933
        nSel_0 = _S163;

#line 933
        lSel_0 = _S163;

#line 933
        k_1 = 0U;

#line 933
        mTotal_0 = 0.0f;

#line 933
        wsum_0 = 0.0f;
        for(;;)
        {

#line 934
            if(k_1 < (1U + _S166))
            {
            }
            else
            {

#line 934
                break;
            }

#line 934
            bool _S168;

#line 934
            bool _S169;

#line 934
            bool _S170;

#line 934
            int ny_1;

#line 934
            int nx_1;



            if(k_1 > 0U)
            {
                float _S171 = Rng_next_0(rng_2);

#line 940
                float _S172 = float(int(2) * _S167 + int(1));

#line 940
                int nx_2 = nx_0 + (int(_S171 * _S172) - _S167);
                float _S173 = Rng_next_0(rng_2);

#line 941
                int ny_2 = ny_0 + (int(_S173 * _S172) - _S167);
                if(nx_2 < int(0))
                {

#line 942
                    _S168 = true;

#line 942
                }
                else
                {

#line 942
                    _S168 = ny_2 < int(0);

#line 942
                }

#line 942
                if(_S168)
                {

#line 942
                    _S169 = true;

#line 942
                }
                else
                {

#line 942
                    _S169 = nx_2 >= int(w_5);

#line 942
                }

#line 942
                if(_S169)
                {

#line 942
                    _S170 = true;

#line 942
                }
                else
                {

#line 942
                    _S170 = ny_2 >= int(kernelContext_32->params_0[int(1)]);

#line 942
                }

#line 942
                if(_S170)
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
            uint ro_0 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S161 ^ 1U);
            if((as_type<uint>((*(kernelContext_32->restir_0+(ro_0 + 14U))))) == 0U)
            {

#line 946
                _S168 = true;

#line 946
            }
            else
            {

#line 946
                _S168 = (as_type<uint>((*(kernelContext_32->restir_0+(ro_0 + 27U))))) == 0U;

#line 946
            }

#line 946
            if(_S168)
            {

#line 947
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 948
            float3 pq_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 8U)), *(kernelContext_32->restir_0+(ro_0 + 9U)), *(kernelContext_32->restir_0+(ro_0 + 10U)));

            if((dot(float3(*(kernelContext_32->restir_0+(ro_0 + 11U)), *(kernelContext_32->restir_0+(ro_0 + 12U)), *(kernelContext_32->restir_0+(ro_0 + 13U))), n_4)) < 0.89999997615814209f)
            {

#line 950
                _S169 = true;

#line 950
            }
            else
            {

#line 950
                _S169 = (length(pq_0 - p_3)) > (0.05000000074505806f * max(pHitT_0, 0.0099999997764825821f));

#line 950
            }

#line 950
            if(_S169)
            {

#line 951
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 952
            float3 x2_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 16U)), *(kernelContext_32->restir_0+(ro_0 + 17U)), *(kernelContext_32->restir_0+(ro_0 + 18U)));
            float3 n2_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 19U)), *(kernelContext_32->restir_0+(ro_0 + 20U)), *(kernelContext_32->restir_0+(ro_0 + 21U)));
            float3 l2_0 = float3(*(kernelContext_32->restir_0+(ro_0 + 22U)), *(kernelContext_32->restir_0+(ro_0 + 23U)), *(kernelContext_32->restir_0+(ro_0 + 24U)));
            float _S174 = min(*(kernelContext_32->restir_0+(ro_0 + 26U)), _S162);
            float mTotal_1 = mTotal_0 + _S174;
            float3 toX_0 = x2_0 - p_3;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_1 = dot(n_4, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_1 <= 0.0f)
            {

#line 964
                _S170 = true;

#line 964
            }
            else
            {

#line 964
                _S170 = dR_0 < 0.0010000000474974513f;

#line 964
            }

#line 964
            bool _S175;

#line 964
            if(_S170)
            {

#line 964
                _S175 = true;

#line 964
            }
            else
            {

#line 964
                _S175 = cosR_0 < 0.0010000000474974513f;

#line 964
            }

#line 964
            bool _S176;

#line 964
            if(_S175)
            {

#line 964
                _S176 = true;

#line 964
            }
            else
            {

#line 964
                _S176 = cosQ_0 < 0.0010000000474974513f;

#line 964
            }

#line 964
            if(_S176)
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
            bool _S177;
            if(jac_0 > 10.0f)
            {

#line 967
                _S177 = true;

#line 967
            }
            else
            {

#line 967
                _S177 = jac_0 < 0.10000000149011612f;

#line 967
            }

#line 967
            if(_S177)
            {

#line 967
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 934
            float3 _S178 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_1), kernelContext_32);

#line 969
            float3 c_7 = _S178 * l2_0;
            float phat_0 = lum_0(c_7);

#line 970
            bool _S179;
            if(phat_0 <= 0.0f)
            {

#line 971
                _S179 = true;

#line 971
            }
            else
            {

#line 971
                bool _S180 = occluded_0(p_3, wi_1, dR_0 * 0.99900001287460327f, kernelContext_32);

#line 971
                _S179 = _S180;

#line 971
            }

#line 971
            if(_S179)
            {

#line 971
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 934
                continue;
            }

#line 973
            float wgt_0 = phat_0 * *(kernelContext_32->restir_0+(ro_0 + 25U)) * _S174 * jac_0;
            float wsum_1 = wsum_0 + wgt_0;
            float _S181 = Rng_next_0(rng_2);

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
            if((_S181 * wsum_1) < wgt_0)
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
        cSel_0 = _S163;

#line 928
        xSel_0 = _S163;

#line 928
        nSel_0 = _S163;

#line 928
        lSel_0 = _S163;

#line 928
        wsum_0 = 0.0f;

#line 928
        mTotal_0 = 0.0f;

#line 928
    }

#line 985
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_32->restir_0+so_0) = wsum_0;
    *(kernelContext_32->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_32->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_32->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_32->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_32->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_32->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 989
        k_1 = k_1 + 1U;

#line 989
    }

#line 996
    *(kernelContext_32->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 305
uint sampleAlias_0(float device* table_0, uint base_2, uint n_5, float u_2)
{
    float x_4 = u_2 * float(n_5);
    uint _S182 = min(uint(x_4), n_5 - 1U);

    uint _S183 = base_2 + 2U * _S182;

#line 310
    uint _S184;

#line 310
    if((x_4 - float(_S182)) < table_0[_S183])
    {

#line 310
        _S184 = _S182;

#line 310
    }
    else
    {

#line 310
        _S184 = (as_type<uint>((table_0[_S183 + 1U])));

#line 310
    }

#line 310
    return _S184;
}


#line 740
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_4, float3 n_6, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_33)
{
    uint o_4 = e_0 * 16U;
    float3 a_4 = float3(kernelContext_33->emitters_0[o_4], kernelContext_33->emitters_0[o_4 + 1U], kernelContext_33->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_33->emitters_0[o_4 + 3U], kernelContext_33->emitters_0[o_4 + 4U], kernelContext_33->emitters_0[o_4 + 5U]);
    float3 c_8 = float3(kernelContext_33->emitters_0[o_4 + 6U], kernelContext_33->emitters_0[o_4 + 7U], kernelContext_33->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_4;
    float d2_0 = dot(toL_0, toL_0);
    float _S185 = sqrt(d2_0);

#line 748
    *dist_0 = _S185;
    float3 _S186 = toL_0 / float3(max(_S185, 9.99999997475242708e-07f)) ;

#line 749
    *wi_2 = _S186;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_4, c_8 - a_4)), _S186));
    *cosi_1 = dot(n_6, _S186);
    *g_0 = float3(kernelContext_33->emitters_0[o_4 + 9U], kernelContext_33->emitters_0[o_4 + 10U], kernelContext_33->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_33->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_33->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 755
    bool _S187;

    if((*cosi_1) > 0.0f)
    {

#line 757
        _S187 = cosl_0 > 9.9999997473787516e-06f;

#line 757
    }
    else
    {

#line 757
        _S187 = false;

#line 757
    }

#line 757
    if(_S187)
    {

#line 757
        _S187 = d2_0 > 9.999999960041972e-13f;

#line 757
    }
    else
    {

#line 757
        _S187 = false;

#line 757
    }

#line 757
    if(_S187)
    {

#line 757
        _S187 = ((as_type<uint>((kernelContext_33->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 757
    }
    else
    {

#line 757
        _S187 = false;

#line 757
    }

#line 757
    return _S187;
}


#line 526
float reflectivePdf_0(const Surface_0 thread* s_7, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S188 = woL_3.z;

#line 530
    float _S189 = hh_1.z;

#line 530
    float _S190 = 4.0f * _S188;

    float _S191 = 1.0f - s_7->metallic_0;

#line 532
    float _S192 = 1.0f - s_7->transmission_1;
    float _S193 = wiL_2.z;
    float q_2 = (s_7->metallic_0 + _S191 * (s_7->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_7->eta_1) + _S192 * s_7->fSel_0)) * (G1_0(_S188, s_7->alpha_3) * D_0(_S189, s_7->alpha_3) / _S190) + _S191 * _S192 * (1.0f - s_7->fSel_0) * _S193 / 3.1415927410125732f;

#line 534
    float _S194 = s_7->sheenP_0;

#line 534
    float q_3;
    if((s_7->sheenP_0) > 0.0f)
    {

#line 535
        q_3 = (1.0f - _S194) * q_2 + _S194 * _S193 / 3.1415927410125732f;

#line 535
    }
    else
    {

#line 535
        q_3 = q_2;

#line 535
    }

    if((s_7->coat_0) > 0.0f)
    {

#line 537
        q_3 = (1.0f - s_7->coatP_0) * q_3 + s_7->coatP_0 * (G1_0(_S188, s_7->coatAlpha_0) * D_0(_S189, s_7->coatAlpha_0) / _S190);

#line 537
    }

#line 542
    return q_3;
}


#line 761
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 761
    float _S195 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S196 = plsa_1 * plsa_1;

#line 764
    return _S196 / max(_S196 + _S195 * _S195, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, float3 p_5, float3 n_7, float pHitT_1, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_34)
{

#line 781
    uint selE_0;

#line 781
    float q_4;

#line 781
    float phat_1;

#line 781
    float selPhat_0;

#line 781
    float3 selX_0;

#line 781
    bool _S197;

    uint w_6 = kernelContext_34->params_0[int(0)];
    uint cur_0 = kernelContext_34->params_0[int(6)] & 1U;
    uint _S198 = kernelContext_34->params_0[int(23)];
    float _S199 = float(max(kernelContext_34->params_0[int(38)], 1U));



    float3 _S200 = float3(0.0f) ;

#line 790
    uint selE_1 = 0U;

#line 790
    float selPhat_1 = 0.0f;

#line 790
    float3 selX_1 = _S200;

#line 790
    uint k_2 = 0U;

#line 790
    float mTotal_2 = 0.0f;

#line 790
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 792
        if(k_2 < (max(kernelContext_34->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_34->emitCdf_0, 0U, _S198, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_34->emitters_0[o_5], kernelContext_34->emitters_0[o_5 + 1U], kernelContext_34->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_34->emitters_0[o_5 + 3U], kernelContext_34->emitters_0[o_5 + 4U], kernelContext_34->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_34->emitters_0[o_5 + 6U], kernelContext_34->emitters_0[o_5 + 7U], kernelContext_34->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_34->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 805
            q_4 = kernelContext_34->emitters_0[o_5 + 13U] / area_0;

#line 805
        }
        else
        {

#line 805
            q_4 = 0.0f;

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

        if(q_4 > 0.0f)
        {

#line 809
            bool _S201 = restirLight_0(lo_0, recv_1, x_7, p_5, n_7, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_34);

#line 809
            _S197 = _S201;

#line 809
        }
        else
        {

#line 809
            _S197 = false;

#line 809
        }

#line 809
        if(_S197)
        {
            float3 wiL_4 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 811
            float3 _S202 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_34);
            float _S203 = lum_0(_S202 * g_1);

#line 812
            float _S204 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 812
            phat_1 = _S203 * _S204;

#line 809
        }
        else
        {

#line 809
            phat_1 = 0.0f;

#line 809
        }

#line 814
        float wgt_1 = phat_1 / max(q_4, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S205 = Rng_next_0(rng_3);

#line 819
            if((_S205 * wsum_3) < wgt_1)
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
    if(kernelContext_34->params_0[int(6)] > 0U)
    {
        uint _S206 = pixel_7 % w_6;

#line 829
        int nx_3 = int(_S206);
        uint _S207 = pixel_7 / w_6;

#line 830
        int ny_3 = int(_S207);
        uint _S208 = kernelContext_34->params_0[int(85)];
        int _S209 = int(kernelContext_34->params_0[int(84)]);

#line 832
        k_2 = 0U;
        for(;;)
        {

#line 833
            if(k_2 < (1U + _S208))
            {
            }
            else
            {

#line 833
                break;
            }

#line 833
            bool _S210;

#line 833
            int ny_4;

#line 833
            int nx_4;



            if(k_2 > 0U)
            {
                float _S211 = Rng_next_0(rng_3);

#line 839
                float _S212 = float(int(2) * _S209 + int(1));

#line 839
                int nx_5 = nx_3 + (int(_S211 * _S212) - _S209);
                float _S213 = Rng_next_0(rng_3);

#line 840
                int ny_5 = ny_3 + (int(_S213 * _S212) - _S209);
                if(nx_5 < int(0))
                {

#line 841
                    _S197 = true;

#line 841
                }
                else
                {

#line 841
                    _S197 = ny_5 < int(0);

#line 841
                }

#line 841
                if(_S197)
                {

#line 841
                    _S210 = true;

#line 841
                }
                else
                {

#line 841
                    _S210 = nx_5 >= int(w_6);

#line 841
                }

#line 841
                bool _S214;

#line 841
                if(_S210)
                {

#line 841
                    _S214 = true;

#line 841
                }
                else
                {

#line 841
                    _S214 = ny_5 >= int(kernelContext_34->params_0[int(1)]);

#line 841
                }

#line 841
                if(_S214)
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
            uint ei_0 = (as_type<uint>((*(kernelContext_34->restir_0+ro_1))));
            if((as_type<uint>((*(kernelContext_34->restir_0+(ro_1 + 14U))))) == 0U)
            {

#line 846
                _S197 = true;

#line 846
            }
            else
            {

#line 846
                _S197 = ei_0 == 0U;

#line 846
            }

#line 846
            if(_S197)
            {

#line 847
                k_2 = k_2 + 1U;

#line 833
                continue;
            }

#line 849
            float3 pp_0 = float3(*(kernelContext_34->restir_0+(ro_1 + 8U)), *(kernelContext_34->restir_0+(ro_1 + 9U)), *(kernelContext_34->restir_0+(ro_1 + 10U)));
            if((dot(float3(*(kernelContext_34->restir_0+(ro_1 + 11U)), *(kernelContext_34->restir_0+(ro_1 + 12U)), *(kernelContext_34->restir_0+(ro_1 + 13U))), n_7)) < 0.89999997615814209f)
            {

#line 850
                _S210 = true;

#line 850
            }
            else
            {

#line 850
                _S210 = (length(pp_0 - p_5)) > (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 850
            }

#line 850
            if(_S210)
            {

#line 851
                k_2 = k_2 + 1U;

#line 833
                continue;
            }

#line 852
            float3 xc_0 = float3(*(kernelContext_34->restir_0+(ro_1 + 1U)), *(kernelContext_34->restir_0+(ro_1 + 2U)), *(kernelContext_34->restir_0+(ro_1 + 3U)));
            float _S215 = min(*(kernelContext_34->restir_0+(ro_1 + 5U)), _S199);
            thread float3 wi_4;

#line 854
            thread float3 g_2;
            thread float dist_2;

#line 855
            thread float cosi_3;

#line 855
            thread float plsa_3;

#line 855
            bool _S216 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_5, n_7, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_34);

            if(_S216)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 859
                float3 _S217 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_34);
                float _S218 = lum_0(_S217 * g_2);

#line 860
                float _S219 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 860
                q_4 = _S218 * _S219;

#line 857
            }
            else
            {

#line 857
                q_4 = 0.0f;

#line 857
            }

#line 862
            float wgt_2 = q_4 * *(kernelContext_34->restir_0+(ro_1 + 4U)) * _S215;
            float mTotal_4 = mTotal_2 + _S215;
            if(wgt_2 > 0.0f)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S220 = Rng_next_0(rng_3);

#line 867
                if((_S220 * wsum_4) < wgt_2)
                {

#line 867
                    selE_0 = ei_0;

#line 867
                    phat_1 = q_4;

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
        _S197 = selPhat_1 > 0.0f;

#line 877
    }
    else
    {

#line 877
        _S197 = false;

#line 877
    }

#line 877
    (&r_4)->valid_0 = _S197;
    (&r_4)->e_1 = selE_1;
    (&r_4)->x_6 = selX_1;
    if(_S197)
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
        bool _S221 = restirLight_0(selE_1 - 1U, recv_1, selX_1, p_5, n_7, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_34);

#line 885
        bool _S222 = occluded_0(p_5, wi_5, dist_3 * 0.99900001287460327f, kernelContext_34);

        (&r_4)->occ_0 = _S222;

#line 882
    }

#line 889
    uint co_2 = restirBase_0(pixel_7, cur_0);
    *(kernelContext_34->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_34->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_34->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_34->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S223 = kernelContext_34->restir_0+(co_2 + 4U);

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
    *_S223 = selPhat_1;
    *(kernelContext_34->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_4;
}


#line 313
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_35)
{
    uint w_7 = kernelContext_35->params_0[int(24)];
    uint h_6 = kernelContext_35->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_35->envMarginal_0, 0U, h_6, u1_0);
    uint i_6 = sampleAlias_0(kernelContext_35->envCond_0, j_4 * w_7 * 2U, w_7, u2_0);
    float phi_0 = ((float(i_6) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_6) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 321
    float3 _S224 = envTexel_0(i_6, j_4, kernelContext_35);
    *le_0 = _S224;
    float _S225 = lum_0(_S224);

#line 323
    float _S226 = pf_0(26U, kernelContext_35);

#line 323
    *pdf_0 = _S225 * _S226;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 108
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_36)
{

#line 108
    float _S227 = pf_0(45U, kernelContext_36);

#line 108
    float _S228 = pf_0(46U, kernelContext_36);

#line 108
    float _S229 = pf_0(47U, kernelContext_36);

#line 108
    float _S230 = pf_0(48U, kernelContext_36);

#line 108
    return float4(_S227, _S228, _S229, _S230);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_6, KernelContext_0 thread* kernelContext_37)
{

#line 53
    float4 _S231 = nrcBounds_0(kernelContext_37);

#line 53
    return saturate((p_6 - _S231.xyz) * float3(_S231.w) );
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
    uint _S232 = k_3 & 1U;

#line 47
    uint _S233 = (k_3 >> 1U) & 1U;

#line 47
    uint _S234 = (k_3 >> 2U) & 1U;
    uint3 c_10 = uint3(f_0) + uint3(_S232, _S233, _S234);

#line 48
    float _S235;
    if(_S232 != 0U)
    {

#line 49
        _S235 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S235 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S236;

#line 49
    if(_S233 != 0U)
    {

#line 49
        _S236 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S236 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S237 = _S235 * _S236;

#line 49
    if(_S234 != 0U)
    {

#line 49
        _S235 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S235 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_8 = _S237 * _S235;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_10, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S238;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S238 = x_8;

#line 55
    }
    else
    {

#line 55
        _S238 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S238;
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
    float3 _S239 = nrcUnit_0(p_7, kernelContext_38);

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
            nrcCorner_0(_S239, l_2, k_4, &slot_2, &w_9);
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
        uint _S240 = 2U * l_2;

#line 72
        (&a_5)->x_9[_S240] = f0_1;
        (&a_5)->x_9[_S240 + 1U] = f1_0;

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
        float device* _S241 = kernelContext_38->restir_0+(524896U + j_5);

#line 79
        k_4 = 0U;

#line 79
        f0_1 = *_S241;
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
        float device* _S242 = kernelContext_38->restir_0+(525952U + j_5);

#line 86
        k_4 = 0U;

#line 86
        f0_1 = *_S242;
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
        float device* _S243 = kernelContext_38->restir_0+(526080U + o_6);

#line 93
        k_4 = 0U;

#line 93
        f0_1 = *_S243;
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
    NrcAct_0 _S244 = nrcForward_0(p_8, n_9, kernelContext_39);

#line 102
    return _S244.y_3;
}


#line 194 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_5, float u1_1, float u2_1)
{
    float3 vh_0 = normalize(float3(alpha_5 * wo_0.x, alpha_5 * wo_0.y, wo_0.z));
    float _S245 = vh_0.x;

#line 197
    float _S246 = vh_0.y;

#line 197
    float lensq_0 = _S245 * _S245 + _S246 * _S246;

#line 197
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 198
        t1_0 = float3(- _S246, _S245, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_12 = 0.5f * (1.0f + vh_0.z);
    float _S247 = 1.0f - a_6 * a_6;

#line 205
    float b_2 = (1.0f - s_12) * sqrt(_S247) + s_12 * (r_5 * sin(phi_1));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S247 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_5 * nh_0.x, alpha_5 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 146
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_6 = sqrt(u1_2);
    float phi_2 = 6.2831854820251465f * u2_2;
    return float3(r_6 * cos(phi_2), r_6 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 1009
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_8, KernelContext_0 thread* kernelContext_40)
{

#line 1009
    uint k_5;

#line 1009
    int chan_1;

#line 1009
    bool alive_0;

#line 1009
    bool _S248;

#line 1009
    float dist_4;

#line 1009
    float vv_0;

#line 1009
    float us_0;

#line 1009
    float _S249;

#line 1009
    float _S250;

#line 1009
    float3 wi_6;

#line 1009
    float3 li_0;

#line 1009
    bool _S251;

#line 1009
    bool _S252;

#line 1009
    bool chooseEnv_0;

#line 1009
    bool _S253;

#line 1009
    bool track_0;

#line 1009
    float _S254 = pf_0(20U, kernelContext_40);

#line 1009
    float _S255 = pf_0(21U, kernelContext_40);

#line 1009
    float _S256 = pf_0(22U, kernelContext_40);

    float3 _S257 = float3(_S254, _S255, _S256);
    bool _S258 = kernelContext_40->params_0[int(28)] != 0U;
    uint _S259 = kernelContext_40->params_0[int(5)];
    uint emitterCount_0 = kernelContext_40->params_0[int(23)];
    bool hasEnv_0 = kernelContext_40->params_0[int(24)] > 0U;

#line 1015
    float _S260;

    if(hasEnv_0)
    {

#line 1017
        if(emitterCount_0 > 0U)
        {

#line 1017
            _S260 = 0.5f;

#line 1017
        }
        else
        {

#line 1017
            _S260 = 1.0f;

#line 1017
        }

#line 1017
    }
    else
    {

#line 1017
        _S260 = 0.0f;

#line 1017
    }
    thread Rng_0 rng_4;
    (&rng_4)->state_0 = st_2->rng_0;

#line 1019
    uint cls_4 = st_2->cls_0;

#line 1019
    float3 dir_2 = st_2->dir_0;

#line 1019
    float3 org_2 = st_2->org_0;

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
                alive_0 = depth_4 == 0U;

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
                alive_0 = kernelContext_40->params_0[int(36)] != 0U;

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
                restirClear_0(pixel_8, kernelContext_40);

#line 1030
            }


            if(depth_4 == 0U)
            {

#line 1033
                alive_0 = kernelContext_40->params_0[int(42)] != 0U;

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
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S257, kernelContext_40);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1045
                        alive_0 = depth_4 == 1U;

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
                        _S260 = 1.0f;

#line 1045
                    }

#line 1045
                    float _S261 = envPdf_0(dir_2, kernelContext_40);

#line 1045
                    float pl_0 = _S260 * _S261;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1047
                        _S260 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1047
                    }
                    else
                    {

#line 1047
                        _S260 = 1.0f;

#line 1047
                    }

#line 1047
                    wB_0 = _S260;

#line 1043
                }
                else
                {

#line 1043
                    wB_0 = 1.0f;

#line 1043
                }

#line 1043
                float3 _S262 = envRadiance_0(dir_2, kernelContext_40);

#line 1043
                Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S262 * float3(wB_0) , kernelContext_40);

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
        uint _S263 = hq_0->inst_0;


        uint inst_3 = hq_0->inst_0 * 16U;

#line 1054
        uint _S264 = hq_0->prim_0;
        uint tri_1 = kernelContext_40->instances_0[inst_3 + 1U] + 3U * hq_0->prim_0;
        uint vo_1 = kernelContext_40->instances_0[inst_3];
        uint _S265 = inst_3 + 4U;

#line 1057
        float3 _S266 = vertexPos_0(kernelContext_40->indices_0[tri_1] + vo_1, kernelContext_40);

#line 1057
        float3 _S267 = transformPoint_0(_S265, _S266, kernelContext_40);
        uint _S268 = tri_1 + 1U;

#line 1058
        float3 _S269 = vertexPos_0(kernelContext_40->indices_0[_S268] + vo_1, kernelContext_40);

#line 1058
        float3 _S270 = transformPoint_0(_S265, _S269, kernelContext_40);
        uint _S271 = tri_1 + 2U;

#line 1059
        float3 _S272 = vertexPos_0(kernelContext_40->indices_0[_S271] + vo_1, kernelContext_40);

#line 1059
        float3 _S273 = transformPoint_0(_S265, _S272, kernelContext_40);

        float3 _S274 = _S270 - _S267;

#line 1061
        float3 _S275 = _S273 - _S267;

#line 1061
        float3 _S276 = cross(_S274, _S275);

#line 1061
        float3 nOut_0 = normalize(_S276);
        float3 wo_1 = - dir_2;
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
        float _S277 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_2 + dir_2 * float3(_S277) ;

#line 1073
        float3 e3_0 = hit_1 - _S267;
        float d11_0 = dot(_S274, _S274);
        float d12_0 = dot(_S274, _S275);
        float d22_0 = dot(_S275, _S275);
        float _S278 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S279 = dot(e3_0, _S274);

#line 1078
        float _S280 = dot(e3_0, _S275);

#line 1078
        float b1_0 = (d22_0 * _S279 - d12_0 * _S280) / _S278;
        float b2_0 = (d11_0 * _S280 - d12_0 * _S279) / _S278;

        if(kernelContext_40->params_0[int(81)] != 0U)
        {

#line 1081
            float _S281 = opacityAt_0(_S263, _S264, float2(b1_0, b2_0), kernelContext_40);


            if(_S281 < 1.0f)
            {

#line 1084
                float _S282 = Rng_next_0(&rng_4);

#line 1084
                alive_0 = _S282 >= _S281;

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
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1084
                chan_1 = chan_2;

#line 1084
                alive_0 = true;


                break;
            }

#line 1081
        }

#line 1091
        float3 p_9 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S283 = depth_4 == 1U;

#line 1092
        if(_S283)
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

            uint _S284 = restirBase_0(pixel_8, kernelContext_40->params_0[int(6)] & 1U);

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
                *(kernelContext_40->restir_0+(_S284 + 16U + k_5)) = hit_1[k_5];
                *(kernelContext_40->restir_0+(_S284 + 19U + k_5)) = ng_0[k_5];

#line 1096
                k_5 = k_5 + 1U;

#line 1096
            }

#line 1101
            *(kernelContext_40->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1092
        }

#line 1106
        float _S285 = 1.0f - b1_0 - b2_0;

#line 1106
        float3 _S286 = vertexNormal_0(kernelContext_40->indices_0[tri_1] + vo_1, kernelContext_40);

#line 1106
        float3 _S287 = float3(_S285)  * _S286;

#line 1106
        float3 _S288 = vertexNormal_0(kernelContext_40->indices_0[_S268] + vo_1, kernelContext_40);

#line 1106
        float3 _S289 = _S287 + float3(b1_0)  * _S288;

#line 1106
        float3 _S290 = vertexNormal_0(kernelContext_40->indices_0[_S271] + vo_1, kernelContext_40);

#line 1106
        float3 nsObj_0 = _S289 + float3(b2_0)  * _S290;

#line 1106
        float3 ns_0;

        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 1108
            float3 _S291 = transformNormal_0(_S265, nsObj_0, kernelContext_40);

            float3 ns_1 = normalize(_S291);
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
        float3 _S292;

#line 1114
        if(outside_1)
        {

#line 1114
            _S292 = ns_0;

#line 1114
        }
        else
        {

#line 1114
            _S292 = - ns_0;

#line 1114
        }

        uint mi_1 = kernelContext_40->instances_0[inst_3 + 2U] * 24U;
        float3 albedo_1 = float3(kernelContext_40->materials_0[mi_1], kernelContext_40->materials_0[mi_1 + 1U], kernelContext_40->materials_0[mi_1 + 2U]);

        uint texBase_0 = uint(kernelContext_40->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_40->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_40->materials_0[mi_1 + 12U]);
        uint texNm_0 = uint(kernelContext_40->materials_0[mi_1 + 13U]);
        float2 _S293 = float2(1.0f) ;
        float3 _S294 = float3(1.0f) ;

#line 1124
        float3 albedo_2;

#line 1124
        float3 texEmission_0;

#line 1124
        float3 n_10;

#line 1124
        float3 n_11;

#line 1124
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_0) > 0U)
        {
            float2 uv0_1 = float2(kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[tri_1] + vo_1)], kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[tri_1] + vo_1) + 1U]);


            float2 _S295 = float2(kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S268] + vo_1)], kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S268] + vo_1) + 1U]) - uv0_1;

#line 1130
            float2 _S296 = float2(kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S271] + vo_1)], kernelContext_40->uvs_0[2U * (kernelContext_40->indices_0[_S271] + vo_1) + 1U]) - uv0_1;

#line 1130
            float2 uv_1 = uv0_1 + float2(b1_0)  * _S295 + float2(b2_0)  * _S296;


            float _S297 = _S295.x;

#line 1133
            float _S298 = _S296.y;

#line 1133
            float _S299 = _S297 * _S298;

#line 1133
            float _S300 = _S295.y;

#line 1133
            float _S301 = _S296.x;

#line 1133
            float uvPerWorld_0 = sqrt(abs(_S299 - _S300 * _S301) / max(length(_S276), 9.99999968265522539e-21f));
            float _S302 = st_2->pathLen_0;

#line 1134
            float _S303 = pf_0(27U, kernelContext_40);

#line 1134
            float footprint_1 = _S302 * _S303 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1135
                float3 _S304 = sampleTexture_0(texBase_0 - 1U, uv_1, footprint_1, kernelContext_40);

#line 1135
                albedo_2 = albedo_1 * _S304;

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
                float3 _S305 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_40);

#line 1137
                texRM_0 = _S305.yz;

#line 1137
            }
            else
            {

#line 1137
                texRM_0 = _S293;

#line 1137
            }

            if(texEm_0 > 0U)
            {

#line 1139
                float3 _S306 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_40);

#line 1139
                texEmission_0 = _S306;

#line 1139
            }
            else
            {

#line 1139
                texEmission_0 = _S294;

#line 1139
            }

            if(texNm_0 > 0U)
            {

                float det_0 = _S299 - _S301 * _S300;

#line 1144
                float3 _S307 = float3(det_0) ;
                float3 dPdu_0 = (_S274 * float3(_S298)  - _S275 * float3(_S300) ) / _S307;
                float3 dPdv_0 = (_S275 * float3(_S297)  - _S274 * float3(_S301) ) / _S307;
                float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
                if((abs(det_0)) > 9.99999968265522539e-21f)
                {

#line 1148
                    _S248 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1148
                }
                else
                {

#line 1148
                    _S248 = false;

#line 1148
                }

#line 1148
                if(_S248)
                {
                    float3 tg_1 = normalize(tg_0);
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 1152
                        n_10 = - bt_0;

#line 1152
                    }
                    else
                    {

#line 1152
                        n_10 = bt_0;

#line 1152
                    }

#line 1152
                    float3 _S308 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_40);

                    float3 nt_0 = _S308 * float3(2.0f)  - float3(1.0f) ;
                    uint _S309 = mi_1 + 14U;

#line 1155
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_40->materials_0[_S309]))  * tg_1 + float3((nt_0.y * kernelContext_40->materials_0[_S309]))  * n_10 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 1156
                        n_11 = ns_2;

#line 1156
                    }
                    else
                    {

#line 1156
                        n_11 = - ns_2;

#line 1156
                    }

#line 1156
                    n_10 = n_11;

#line 1148
                }
                else
                {

#line 1148
                    n_10 = _S292;

#line 1148
                }

#line 1141
            }
            else
            {

#line 1141
                n_10 = _S292;

#line 1141
            }

#line 1125
        }
        else
        {

#line 1125
            n_10 = _S292;

#line 1125
            texEmission_0 = _S294;

#line 1125
            texRM_0 = _S293;

#line 1125
            albedo_2 = albedo_1;

#line 1125
        }

#line 1162
        float woN_0 = dot(n_10, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1163
            n_11 = normalize(n_10 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1163
        }
        else
        {

#line 1163
            n_11 = n_10;

#line 1163
        }


        float3 _S310 = float3(kernelContext_40->materials_0[mi_1 + 3U], kernelContext_40->materials_0[mi_1 + 4U], kernelContext_40->materials_0[mi_1 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1168
            uint _S311 = emitMask_0(_S263, kernelContext_40);

#line 1168
            uint _S312 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_40);

#line 1168
            _S248 = (_S311 & _S312) == 0U;

#line 1168
        }
        else
        {

#line 1168
            _S248 = false;

#line 1168
        }

#line 1168
        float3 le_1;

#line 1168
        if(_S248)
        {

#line 1168
            le_1 = float3(0.0f) ;

#line 1168
        }
        else
        {

#line 1168
            le_1 = _S310;

#line 1168
        }

#line 1168
        bool _S313;

#line 1168
        bool _S314;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_40->instances_0[inst_3 + 3U];
            if(st_2->misPrev_0)
            {

#line 1174
                _S313 = eb_0 != 0U;

#line 1174
            }
            else
            {

#line 1174
                _S313 = false;

#line 1174
            }

#line 1174
            if(_S313)
            {
                uint e_2 = (eb_0 - 1U + _S264) * 16U;
                float _S315 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1178
                    _S314 = _S283;

#line 1178
                }
                else
                {

#line 1178
                    _S314 = false;

#line 1178
                }

#line 1178
                if(_S314)
                {

#line 1178
                    wB_0 = 1.0f;

#line 1178
                }
                else
                {

#line 1178
                    wB_0 = 1.0f - _S260;

#line 1178
                }

#line 1178
                float pl_1 = wB_0 * kernelContext_40->emitters_0[e_2 + 13U] * _S277 * _S277 / (kernelContext_40->emitters_0[e_2 + 12U] * _S315);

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
            float3 _S316 = thr_1 * le_1 * float3(wB_0) ;

#line 1181
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S316, kernelContext_40);
            if(_S283)
            {

#line 1182
                _S314 = st_2->gi_0;

#line 1182
            }
            else
            {

#line 1182
                _S314 = false;

#line 1182
            }

#line 1182
            if(_S314)
            {


                uint _S317 = restirScratch_0(pixel_8) + 18U;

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
                    float device* _S318 = kernelContext_40->restir_0+(_S317 + k_5);

#line 1188
                    *_S318 = *_S318 + _S316[k_5];

#line 1187
                    k_5 = k_5 + 1U;

#line 1187
                }

#line 1182
            }

#line 1170
        }

#line 1191
        float metallic_1 = kernelContext_40->materials_0[mi_1 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_40->materials_0[mi_1 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_40->materials_0[mi_1 + 8U];
        float ior_2 = kernelContext_40->materials_0[mi_1 + 9U];
        float dispersion_0 = kernelContext_40->materials_0[mi_1 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1196
            _S313 = transmission_2 > 0.0f;

#line 1196
        }
        else
        {

#line 1196
            _S313 = false;

#line 1196
        }

#line 1196
        float eta_2;

#line 1196
        float _S319;

#line 1196
        float3 thr_2;

#line 1196
        if(_S313)
        {


            if(chan_2 < int(0))
            {
                float _S320 = Rng_next_0(&rng_4);

#line 1202
                int _S321 = min(int(_S320 * 3.0f), int(2));
                if(_S321 == int(0))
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
                if(_S321 == int(1))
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
                if(_S321 == int(2))
                {

#line 1203
                    _S319 = 1.0f;

#line 1203
                }
                else
                {

#line 1203
                    _S319 = 0.0f;

#line 1203
                }

#line 1203
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, _S319));

#line 1203
                chan_1 = _S321;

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
        if(_S283)
        {

#line 1209
            _S314 = st_2->gi_0;

#line 1209
        }
        else
        {

#line 1209
            _S314 = false;

#line 1209
        }

#line 1209
        bool _S322;

#line 1209
        if(_S314)
        {

#line 1209
            _S322 = transmission_2 > 0.0f;

#line 1209
        }
        else
        {

#line 1209
            _S322 = false;

#line 1209
        }

#line 1209
        if(_S322)
        {

#line 1210
            *(kernelContext_40->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1209
        }

        float _S323 = max(rough_1 * rough_1, 0.0010000000474974513f);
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
        basis_0(n_11, &T_2, &B_2);
        float _S324 = max(dot(wo_1, n_11), 9.9999997473787516e-05f);

#line 1216
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S324);
        float fSel_1 = fresnelDielectric_0(_S324, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_0 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S323;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1228
        bool _S325;
        if(kernelContext_40->params_0[int(29)] != 0U)
        {

#line 1229
            _S325 = transmission_2 > 0.0f;

#line 1229
        }
        else
        {

#line 1229
            _S325 = false;

#line 1229
        }

#line 1229
        bool _S326;

#line 1229
        if(_S325)
        {

#line 1229
            _S326 = rough_1 > 0.0f;

#line 1229
        }
        else
        {

#line 1229
            _S326 = false;

#line 1229
        }

#line 1229
        if(_S326)
        {

#line 1229
            float _S327 = dielectricAlbedo_0(_S324, rough_1, wB_0, outside_1, kernelContext_40);
            (&surf_3)->tComp_0 = 1.0f / max(_S327, 0.10000000149011612f);

#line 1229
        }


        if(outside_1)
        {

#line 1232
            _S319 = kernelContext_40->materials_0[mi_1 + 15U];

#line 1232
        }
        else
        {

#line 1232
            _S319 = 0.0f;

#line 1232
        }

#line 1232
        (&surf_3)->coat_0 = _S319;
        uint _S328 = mi_1 + 16U;

#line 1233
        (&surf_3)->coatAlpha_0 = max(kernelContext_40->materials_0[_S328] * kernelContext_40->materials_0[_S328], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S324, 1.5f);
        (&surf_3)->coatP_0 = _S319 * coatF_0;

#line 1235
        float3 _S329;
        if(outside_1)
        {

#line 1236
            _S329 = float3(kernelContext_40->materials_0[mi_1 + 18U], kernelContext_40->materials_0[mi_1 + 19U], kernelContext_40->materials_0[mi_1 + 20U]);

#line 1236
        }
        else
        {

#line 1236
            _S329 = float3(0.0f) ;

#line 1236
        }

#line 1236
        (&surf_3)->sheenColor_0 = _S329;
        float _S330 = max(_S329.x, max(_S329.y, _S329.z));
        float _S331 = max(kernelContext_40->materials_0[mi_1 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S331 * _S331;

#line 1239
        float _S332;
        if(_S330 > 0.0f)
        {

#line 1240
            float _S333 = sheenAlbedo_0(_S324, _S331, kernelContext_40);

#line 1240
            _S332 = _S330 * _S333;

#line 1240
        }
        else
        {

#line 1240
            _S332 = 0.0f;

#line 1240
        }

#line 1240
        (&surf_3)->sheenP_0 = _S332;

#line 1240
        bool _S334;



        if(nrcCompiled_0)
        {

#line 1244
            _S334 = kernelContext_40->params_0[int(44)] != 0U;

#line 1244
        }
        else
        {

#line 1244
            _S334 = false;

#line 1244
        }

#line 1244
        bool _S335;

#line 1244
        if(_S334)
        {

#line 1244
            _S335 = _S283;

#line 1244
        }
        else
        {

#line 1244
            _S335 = false;

#line 1244
        }

#line 1244
        bool _S336;

#line 1244
        if(_S335)
        {

#line 1244
            _S336 = cls_4 == 0U;

#line 1244
        }
        else
        {

#line 1244
            _S336 = false;

#line 1244
        }

#line 1244
        bool _S337;

#line 1244
        if(_S336)
        {

#line 1244
            _S337 = !st_2->gi_0;

#line 1244
        }
        else
        {

#line 1244
            _S337 = false;

#line 1244
        }

#line 1244
        bool _S338;

#line 1244
        if(_S337)
        {

#line 1244
            bool _S339 = nrcFallback_0(pixel_8, kernelContext_40);

#line 1244
            _S338 = !_S339;

#line 1244
        }
        else
        {

#line 1244
            _S338 = false;

#line 1244
        }

#line 1244
        bool _S340;
        if(_S338)
        {

#line 1245
            _S340 = metallic_1 == 0.0f;

#line 1245
        }
        else
        {

#line 1245
            _S340 = false;

#line 1245
        }

#line 1245
        bool _S341;

#line 1245
        if(_S340)
        {

#line 1245
            _S341 = transmission_2 == 0.0f;

#line 1245
        }
        else
        {

#line 1245
            _S341 = false;

#line 1245
        }

#line 1245
        bool _S342;

#line 1245
        if(_S341)
        {

#line 1245
            _S342 = ((&surf_3)->coat_0) == 0.0f;

#line 1245
        }
        else
        {

#line 1245
            _S342 = false;

#line 1245
        }

#line 1245
        bool nrcCut_0;

#line 1245
        if(_S342)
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
            if(k_5 < _S259)
            {
            }
            else
            {

#line 1249
                break;
            }
            uint o_7 = k_5 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_40->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_40->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_40->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_40->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1256
                if(_S258)
                {

#line 1256
                    _S251 = depth_4 == 0U;

#line 1256
                }
                else
                {

#line 1256
                    _S251 = false;

#line 1256
                }

#line 1256
                _S251 = !_S251;

#line 1256
            }
            else
            {

#line 1256
                _S251 = false;

#line 1256
            }

#line 1256
            if(_S251)
            {

#line 1257
                k_5 = k_5 + 1U;

#line 1249
                continue;
            }

#line 1259
            uint _S343 = kernelContext_40->lights_0[o_7 + 14U];

#line 1259
            uint _S344 = recvMask_0(_S263, kernelContext_40);

#line 1259
            if((_S343 & _S344) == 0U)
            {

#line 1260
                k_5 = k_5 + 1U;

#line 1249
                continue;
            }

#line 1264
            if(kernelContext_40->lights_0[o_7] == 1U)
            {

#line 1264
                _S252 = true;

#line 1264
            }
            else
            {

#line 1264
                _S252 = virt_0;

#line 1264
            }

#line 1264
            if(_S252)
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
                float3 toL_1 = vec_0 - p_9;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S345 = o_7 + 15U;

#line 1277
                if(kernelContext_40->lights_0[_S345] != 0U)
                {

#line 1277
                    float _S346 = iesFactor_0(kernelContext_40->lights_0[_S345] - 1U, - wi_7, kernelContext_40);

#line 1277
                    wi_6 = li_1 * float3(_S346) ;

#line 1277
                }
                else
                {

#line 1277
                    wi_6 = li_1;

#line 1277
                }

                if(kernelContext_40->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_40->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_40->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_40->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_40->lights_0[o_7 + 12U]))));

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
            float c_11 = dot(n_11, wi_6);
            if(c_11 > 0.0f)
            {

#line 1287
                bool _S347 = occluded_0(p_9, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_40);


                if(_S258)
                {

#line 1290
                    track_0 = depth_4 == 0U;

#line 1290
                }
                else
                {

#line 1290
                    track_0 = false;

#line 1290
                }
                bool _S348 = !_S347;

#line 1291
                if(_S348)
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
                    float3 _S349 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_11);

#line 1293
                    thread Surface_0 _S350 = surf_3;

#line 1293
                    Lobes_0 _S351 = evalLobes_0(&_S350, woL_6, _S349, kernelContext_40);
                    float3 cd_1 = thr_2 * _S351.diffuse_0 * li_0;
                    float3 cs_1 = thr_2 * _S351.specular_1 * li_0;
                    if(_S348)
                    {

#line 1296
                        _S253 = !virt_0;

#line 1296
                    }
                    else
                    {

#line 1296
                        _S253 = false;

#line 1296
                    }

#line 1296
                    if(_S253)
                    {

#line 1296
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * (_S351.diffuse_0 + _S351.specular_1) * li_0, cd_1, cs_1, kernelContext_40);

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
                        if(_S347)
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
                        uint _S352 = kernelContext_40->lights_0[o_7 + 13U];

#line 1303
                        float3 _S353 = float3(c_11) ;

#line 1303
                        float3 _S354 = cd_1 / _S353;

#line 1303
                        float3 _S355 = cs_1 / _S353;

#line 1303
                        if(_S347)
                        {

#line 1303
                            _S249 = 0.0f;

#line 1303
                        }
                        else
                        {

#line 1303
                            _S249 = 1.0f;

#line 1303
                        }

#line 1303
                        if(_S347)
                        {

#line 1303
                            _S250 = 0.0f;

#line 1303
                        }
                        else
                        {

#line 1303
                            _S250 = c_11;

#line 1303
                        }

#line 1303
                        addSlot_0(pixel_8, _S352, _S354, _S355, wi_6, _S249, _S250, kernelContext_40);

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
            _S251 = depth_4 == 0U;

#line 1312
        }
        else
        {

#line 1312
            _S251 = false;

#line 1312
        }

#line 1312
        if(_S251)
        {

#line 1312
            _S252 = kernelContext_40->params_0[int(36)] != 0U;

#line 1312
        }
        else
        {

#line 1312
            _S252 = false;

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
        if(_S252)
        {

#line 1312
            float _S356 = pf_0(3U, kernelContext_40);

            if(_S356 == 0.0f)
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
                _S253 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1314
            }
            else
            {

#line 1314
                _S253 = false;

#line 1314
            }
            if(_S253)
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
                ok_0 = (kernelContext_40->params_0[int(36)] & 1U) != 0U;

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
                refracted_0 = (kernelContext_40->params_0[int(36)] & 2U) != 0U;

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
                track_0 = !_S258;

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
                restirGbuffer_0(pixel_8, p_9, n_11, kernelContext_40);


                if(track_0)
                {

#line 1324
                    thread Surface_0 _S357 = surf_3;

#line 1324
                    restirGIPrepare_0(pixel_8, p_9, n_11, _S277, &_S357, T_2, B_2, woL_6, &rng_4, kernelContext_40);

#line 1324
                }

#line 1321
            }
            else
            {

#line 1321
                restirClear_0(pixel_8, kernelContext_40);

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
            uint _S358 = recvMask_0(_S263, kernelContext_40);

#line 1330
            thread Surface_0 _S359 = surf_3;

#line 1330
            RestirPick_0 _S360 = restirDI_0(pixel_8, _S358, p_9, n_11, _S277, &_S359, T_2, B_2, woL_6, &rng_4, kernelContext_40);


            if(_S360.valid_0)
            {


                uint _S361 = _S360.e_1 - 1U;

#line 1337
                uint _S362 = recvMask_0(_S263, kernelContext_40);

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
                bool _S363 = restirLight_0(_S361, _S362, _S360.x_6, p_9, n_11, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_40);


                bool _S364 = !_S360.occ_0;

#line 1339
                if(_S364)
                {

#line 1339
                    chooseEnv_0 = true;

#line 1339
                }
                else
                {

#line 1339
                    chooseEnv_0 = _S258;

#line 1339
                }

#line 1339
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1341
                    thread Surface_0 _S365 = surf_3;

#line 1341
                    float _S366 = restirMis_0(&_S365, woL_6, wiL_6, plsa_5);

#line 1341
                    thread Surface_0 _S367 = surf_3;

#line 1341
                    Lobes_0 _S368 = evalLobes_0(&_S367, woL_6, wiL_6, kernelContext_40);

#line 1341
                    float3 _S369 = float3((_S366 * _S360.W_0)) ;


                    float3 cd_2 = thr_2 * _S368.diffuse_0 * g_4 * _S369;
                    float3 cs_2 = thr_2 * _S368.specular_1 * g_4 * _S369;
                    if(_S364)
                    {

#line 1346
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_40);

#line 1346
                    }

                    if(_S258)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S360.occ_0)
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
                        float3 _S370 = cd_2 / float3(cosi_5) ;

#line 1353
                        float3 _S371 = cs_2 / float3(cosi_5) ;

#line 1353
                        float3 _S372 = wi_8;

#line 1353
                        if(_S360.occ_0)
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
                        if(_S360.occ_0)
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
                        addSlot_0(pixel_8, 3U, _S370, _S371, _S372, vv_0, us_0, kernelContext_40);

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
            dist_4 = _S260;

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
            _S253 = !chooseEnv_0;

#line 1363
        }
        else
        {

#line 1363
            _S253 = false;

#line 1363
        }

#line 1363
        if(_S253)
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
                uint _S373 = (as_type<uint>((kernelContext_40->emitters_0[e_3 + 14U])));

#line 1381
                uint _S374 = recvMask_0(_S263, kernelContext_40);

#line 1381
                refracted_0 = (_S373 & _S374) != 0U;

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
                bool _S375 = occluded_0(p_9, wi_9, dist_7 * 0.99900001287460327f, kernelContext_40);


                if(_S258)
                {

#line 1384
                    track_0 = depth_4 == 0U;

#line 1384
                }
                else
                {

#line 1384
                    track_0 = false;

#line 1384
                }
                bool _S376 = !_S375;

#line 1385
                bool _S377;

#line 1385
                if(_S376)
                {

#line 1385
                    _S377 = true;

#line 1385
                }
                else
                {

#line 1385
                    _S377 = track_0;

#line 1385
                }

#line 1385
                if(_S377)
                {
                    float pl_2 = (1.0f - _S260) * kernelContext_40->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_40->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1388
                    thread Surface_0 _S378 = surf_3;

#line 1388
                    float _S379 = reflectivePdf_0(&_S378, woL_6, wiL_7);

                    if(nrcCut_0)
                    {

#line 1390
                        vv_0 = 1.0f;

#line 1390
                    }
                    else
                    {

#line 1390
                        float _S380 = pl_2 * pl_2;

#line 1390
                        vv_0 = _S380 / (_S380 + _S379 * _S379);

#line 1390
                    }
                    float3 le_2 = float3(kernelContext_40->emitters_0[e_3 + 9U], kernelContext_40->emitters_0[e_3 + 10U], kernelContext_40->emitters_0[e_3 + 11U]);

#line 1391
                    thread Surface_0 _S381 = surf_3;

#line 1391
                    Lobes_0 _S382 = evalLobes_0(&_S381, woL_6, wiL_7, kernelContext_40);

#line 1391
                    float3 _S383 = float3(pl_2) ;

                    float3 cd_3 = thr_2 * _S382.diffuse_0 * le_2 / _S383 * float3(vv_0) ;
                    float3 cs_3 = thr_2 * _S382.specular_1 * le_2 / _S383 * float3(vv_0) ;
                    if(_S376)
                    {

#line 1395
                        thread Surface_0 _S384 = surf_3;

#line 1395
                        float3 _S385 = evalReflective_0(&_S384, woL_6, wiL_7, kernelContext_40);

#line 1395
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * _S385 * le_2 / _S383 * float3(vv_0) , cd_3, cs_3, kernelContext_40);

#line 1395
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S375)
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
                        float3 _S386 = float3(cosi_6) ;
                        float3 _S387 = cd_3 / _S386;

#line 1402
                        float3 _S388 = cs_3 / _S386;

#line 1402
                        if(_S375)
                        {

#line 1402
                            _S249 = 0.0f;

#line 1402
                        }
                        else
                        {

#line 1402
                            _S249 = 1.0f;

#line 1402
                        }

#line 1402
                        if(_S375)
                        {

#line 1402
                            _S250 = 0.0f;

#line 1402
                        }
                        else
                        {

#line 1402
                            _S250 = cosi_6;

#line 1402
                        }

#line 1402
                        addSlot_0(pixel_8, 3U, _S387, _S388, wi_9, _S249, _S250, kernelContext_40);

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
            float3 _S389 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_40);

            float cosi_7 = dot(n_11, _S389);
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
                bool _S390 = occluded_0(p_9, _S389, 1.00000001504746622e+30f, kernelContext_40);


                if(_S258)
                {

#line 1421
                    track_0 = depth_4 == 0U;

#line 1421
                }
                else
                {

#line 1421
                    track_0 = false;

#line 1421
                }
                bool _S391 = !_S390;

#line 1422
                if(_S391)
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
                    float3 wiL_8 = float3(dot(_S389, T_2), dot(_S389, B_2), cosi_7);

#line 1425
                    thread Surface_0 _S392 = surf_3;

#line 1425
                    float _S393 = reflectivePdf_0(&_S392, woL_6, wiL_8);

                    if(nrcCut_0)
                    {

#line 1427
                        vv_0 = 1.0f;

#line 1427
                    }
                    else
                    {

#line 1427
                        float _S394 = pl_3 * pl_3;

#line 1427
                        vv_0 = _S394 / (_S394 + _S393 * _S393);

#line 1427
                    }

#line 1427
                    thread Surface_0 _S395 = surf_3;

#line 1427
                    Lobes_0 _S396 = evalLobes_0(&_S395, woL_6, wiL_8, kernelContext_40);

#line 1427
                    float3 _S397 = float3(pl_3) ;

                    float3 cd_4 = thr_2 * _S396.diffuse_0 * leE_0 / _S397 * float3(vv_0) ;
                    float3 cs_4 = thr_2 * _S396.specular_1 * leE_0 / _S397 * float3(vv_0) ;
                    if(_S391)
                    {

#line 1431
                        thread Surface_0 _S398 = surf_3;

#line 1431
                        float3 _S399 = evalReflective_0(&_S398, woL_6, wiL_8, kernelContext_40);

#line 1431
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, thr_2 * _S399 * leE_0 / _S397 * float3(vv_0) , cd_4, cs_4, kernelContext_40);

#line 1431
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S390)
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
                        if(kernelContext_40->params_0[int(41)] == 0U)
                        {

#line 1438
                            float3 _S400 = float3(cosi_7) ;
                            float3 _S401 = cd_4 / _S400;

#line 1439
                            float3 _S402 = cs_4 / _S400;

#line 1439
                            if(_S390)
                            {

#line 1439
                                _S249 = 0.0f;

#line 1439
                            }
                            else
                            {

#line 1439
                                _S249 = 1.0f;

#line 1439
                            }

#line 1439
                            if(_S390)
                            {

#line 1439
                                _S250 = 0.0f;

#line 1439
                            }
                            else
                            {

#line 1439
                                _S250 = cosi_7;

#line 1439
                            }

#line 1439
                            addSlot_0(pixel_8, 3U, _S401, _S402, _S389, _S249, _S250, kernelContext_40);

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

            float3 _S403 = thr_2 * albedo_2 * float3((1.0f - fSel_1)) ;

#line 1448
            float3 _S404 = nrcQuery_0(p_9, n_11, kernelContext_40);

#line 1448
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S403 * _S404, kernelContext_40);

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
            float _S405 = Rng_next_0(&rng_4);

#line 1464
            vv_0 = _S405;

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
            float _S406 = Rng_next_0(&rng_4);

#line 1465
            us_0 = _S406;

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
            float3 h_7 = sampleVndf_0(woL_6, (&surf_3)->coatAlpha_0, u1_3, u2_3);
            float woh_0 = dot(woL_6, h_7);
            float3 wiL_9 = float3((2.0f * woh_0))  * h_7 - woL_6;
            float _S407 = wiL_9.z;
            float3 _S408 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S407, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1472
            ok_0 = _S407 > 0.0f;

#line 1472
            lobeCls_0 = 1U;

#line 1472
            refracted_0 = false;

#line 1472
            wi_6 = wiL_9;

#line 1472
            li_0 = _S408;

#line 1466
        }
        else
        {

#line 1474
            if(us_0 < ((&surf_3)->sheenP_0))
            {

                float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                float _S409 = wiL_10.z;

#line 1479
                float3 _S410 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(_S324, _S409, normalize(woL_6 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S409 * (&surf_3)->sheenP_0)) ;

#line 1479
                ok_0 = true;

#line 1479
                lobeCls_0 = 1U;

#line 1479
                refracted_0 = false;

#line 1479
                wi_6 = wiL_10;

#line 1479
                li_0 = _S410;

#line 1474
            }
            else
            {

#line 1481
                if(lobe_0 < metallic_1)
                {
                    float3 h_8 = sampleVndf_0(woL_6, _S323, u1_3, u2_3);
                    float woh_1 = dot(woL_6, h_8);
                    float3 wiL_11 = float3((2.0f * woh_1))  * h_8 - woL_6;
                    float _S411 = wiL_11.z;

#line 1486
                    bool _S412 = _S411 > 0.0f;
                    float3 _S413 = schlick_0(albedo_2, woh_1);

#line 1487
                    thread Surface_0 _S414 = surf_3;

#line 1487
                    float3 _S415 = multiscatterFactor_0(&_S414, _S324, kernelContext_40);

#line 1487
                    float3 _S416 = _S413 * _S415 * float3(G1_0(max(_S411, 0.0f), _S323)) ;

#line 1487
                    ok_0 = _S412;

#line 1487
                    lobeCls_0 = 1U;

#line 1487
                    refracted_0 = false;

#line 1487
                    wi_6 = wiL_11;

#line 1487
                    li_0 = _S416;

#line 1481
                }
                else
                {

#line 1489
                    if(lobe_0 < (metallic_1 + (1.0f - metallic_1) * transmission_2))
                    {
                        float3 h_9 = sampleVndf_0(woL_6, _S323, u1_3, u2_3);
                        float woh_2 = dot(woL_6, h_9);
                        if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                        {
                            float3 wiL_12 = float3((2.0f * woh_2))  * h_9 - woL_6;
                            float _S417 = wiL_12.z;
                            float3 _S418 = float3((G1_0(max(_S417, 0.0f), _S323) * (&surf_3)->tComp_0)) ;

#line 1497
                            ok_0 = _S417 > 0.0f;

#line 1497
                            lobeCls_0 = 1U;

#line 1497
                            refracted_0 = false;

#line 1497
                            wi_6 = wiL_12;

#line 1497
                            li_0 = _S418;

#line 1493
                        }
                        else
                        {

#line 1501
                            float r_7 = 1.0f / eta_2;
                            float k_6 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 1502
                            float3 _S419 = float3(r_7) ;
                            float3 wiL_13 = - woL_6 * _S419 + float3((r_7 * woh_2 - sqrt(max(k_6, 0.0f))))  * h_9;
                            float _S420 = wiL_13.z;

#line 1504
                            if(_S420 < 0.0f)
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



                            float3 _S421 = albedo_2 * float3(G1_0(max(- _S420, 0.0f), _S323))  * _S419 * _S419 * float3((&surf_3)->tComp_0) ;

#line 1508
                            lobeCls_0 = 2U;

#line 1508
                            refracted_0 = true;

#line 1508
                            wi_6 = wiL_13;

#line 1508
                            li_0 = _S421;

#line 1493
                        }

#line 1489
                    }
                    else
                    {

#line 1511
                        if(u3_1 < fSel_1)
                        {
                            float3 h_10 = sampleVndf_0(woL_6, _S323, u1_3, u2_3);
                            float woh_3 = dot(woL_6, h_10);
                            float3 wiL_14 = float3((2.0f * woh_3))  * h_10 - woL_6;
                            float _S422 = wiL_14.z;
                            float3 _S423 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_1 * G1_0(max(_S422, 0.0f), _S323))) ;

#line 1517
                            ok_0 = _S422 > 0.0f;

#line 1517
                            lobeCls_0 = 1U;

#line 1517
                            wi_6 = wiL_14;

#line 1517
                            li_0 = _S423;

#line 1511
                        }
                        else
                        {

#line 1521
                            float3 _S424 = cosineLocal_0(u1_3, u2_3);

#line 1521
                            ok_0 = true;

#line 1521
                            lobeCls_0 = 0U;

#line 1521
                            wi_6 = _S424;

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
        if(depth_4 == 0U)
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
            _S249 = 0.0f;

#line 1530
        }
        else
        {

#line 1530
            thread Surface_0 _S425 = surf_3;

#line 1530
            float _S426 = reflectivePdf_0(&_S425, woL_6, wi_6);

#line 1530
            _S249 = _S426;

#line 1530
        }

#line 1530
        st_2->qPrev_0 = _S249;
        st_2->prevInst_0 = _S263 + 1U;

        float3 dir_3 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_11);

        float side_0 = dot(dir_3, ng_0);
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
            dir_2 = dir_3;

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
            _S250 = 9.9999997473787516e-05f;

#line 1538
        }
        else
        {

#line 1538
            _S250 = -9.9999997473787516e-05f;

#line 1538
        }

#line 1538
        float3 _S427 = hit_1 + ng_0 * float3(_S250) ;
        float3 thr_4 = thr_2 * li_0;

        if(depth_4 >= (kernelContext_40->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_4.x, max(thr_4.y, thr_4.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S428 = Rng_next_0(&rng_4);

#line 1544
            if(_S428 > pr_0)
            {

#line 1544
                org_2 = _S427;

#line 1544
                dir_2 = dir_3;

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
        uint _S429 = once_0 + 1U;

#line 1026
        cls_4 = cls_5;

#line 1026
        dir_2 = dir_3;

#line 1026
        org_2 = _S427;

#line 1026
        chan_2 = chan_1;

#line 1026
        once_0 = _S429;

#line 1026
    }

#line 1549
    st_2->rng_0 = (&rng_4)->state_0;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 1555
        _S248 = st_2->gi_0;

#line 1555
    }
    else
    {

#line 1555
        _S248 = false;

#line 1555
    }

#line 1555
    if(_S248)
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
            *(kernelContext_40->restir_0+(so_1 + 15U + k_5)) = thr_1[k_5];
            *(kernelContext_40->restir_0+(so_1 + 18U + k_5)) = (&st_2->parts_0)->total_0[k_5];

#line 1559
            k_5 = k_5 + 1U;

#line 1559
        }

#line 1564
        *(kernelContext_40->restir_0+(so_1 + 21U)) = st_2->qPrev_0;

#line 1555
    }

#line 1566
    return alive_0;
}


#line 1590
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_41)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_41->params_0[int(6)] & 1U);
    uint so_2 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_41->restir_0+so_2);
    float m_1 = *(kernelContext_41->restir_0+(so_2 + 1U)) + 1.0f;
    float _S430 = *(kernelContext_41->restir_0+(so_2 + 2U));
    float3 _S431 = float3(*(kernelContext_41->restir_0+(so_2 + 3U)), *(kernelContext_41->restir_0+(so_2 + 4U)), *(kernelContext_41->restir_0+(so_2 + 5U)));
    float3 _S432 = float3(*(kernelContext_41->restir_0+(so_2 + 6U)), *(kernelContext_41->restir_0+(so_2 + 7U)), *(kernelContext_41->restir_0+(so_2 + 8U)));
    float3 _S433 = float3(*(kernelContext_41->restir_0+(so_2 + 9U)), *(kernelContext_41->restir_0+(so_2 + 10U)), *(kernelContext_41->restir_0+(so_2 + 11U)));
    float3 _S434 = float3(*(kernelContext_41->restir_0+(so_2 + 12U)), *(kernelContext_41->restir_0+(so_2 + 13U)), *(kernelContext_41->restir_0+(so_2 + 14U)));
    float _S435 = *(kernelContext_41->restir_0+(so_2 + 15U));

#line 1601
    float _S436 = *(kernelContext_41->restir_0+(so_2 + 16U));

#line 1601
    float _S437 = *(kernelContext_41->restir_0+(so_2 + 17U));
    float3 d0_0 = float3(*(kernelContext_41->restir_0+(so_2 + 18U)), *(kernelContext_41->restir_0+(so_2 + 19U)), *(kernelContext_41->restir_0+(so_2 + 20U)));
    float qPrev_1 = *(kernelContext_41->restir_0+(so_2 + 21U));

#line 1603
    bool own_0;
    if((as_type<uint>((*(kernelContext_41->restir_0+(so_2 + 22U))))) != 0U)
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
            (&r_8)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2246822507U + 4660U + kernelContext_41->params_0[int(43)] * 1759714724U)));
            float _S438 = Rng_next_0(&r_8);

#line 1617
            if((_S438 * wsum_7) < wOwn_0)
            {


                float3 _S439 = float3(*(kernelContext_41->restir_0+(co_3 + 16U)), *(kernelContext_41->restir_0+(co_3 + 17U)), *(kernelContext_41->restir_0+(co_3 + 18U)));
                float3 _S440 = float3(*(kernelContext_41->restir_0+(co_3 + 19U)), *(kernelContext_41->restir_0+(co_3 + 20U)), *(kernelContext_41->restir_0+(co_3 + 21U)));
                if(_S435 > 9.99999997475242708e-07f)
                {

#line 1623
                    pSel_2 = giTotal_0.x / _S435;

#line 1623
                }
                else
                {

#line 1623
                    pSel_2 = 0.0f;

#line 1623
                }

#line 1623
                if(_S436 > 9.99999997475242708e-07f)
                {

#line 1623
                    wsum_6 = giTotal_0.y / _S436;

#line 1623
                }
                else
                {

#line 1623
                    wsum_6 = 0.0f;

#line 1623
                }

#line 1623
                if(_S437 > 9.99999997475242708e-07f)
                {

#line 1623
                    W_1 = giTotal_0.z / _S437;

#line 1623
                }
                else
                {

#line 1623
                    W_1 = 0.0f;

#line 1623
                }

#line 1623
                float3 _S441 = float3(pSel_2, wsum_6, W_1);

#line 1623
                pSel_2 = pOwn_0;

#line 1623
                cSel_2 = cOwn_0;

#line 1623
                xSel_2 = _S439;

#line 1623
                nSel_2 = _S440;

#line 1623
                lSel_2 = _S441;

#line 1617
            }
            else
            {

#line 1617
                pSel_2 = _S430;

#line 1617
                cSel_2 = _S431;

#line 1617
                xSel_2 = _S432;

#line 1617
                nSel_2 = _S433;

#line 1617
                lSel_2 = _S434;

#line 1617
            }

#line 1617
            wsum_6 = wsum_7;

#line 1611
        }
        else
        {

#line 1611
            pSel_2 = _S430;

#line 1611
            cSel_2 = _S431;

#line 1611
            xSel_2 = _S432;

#line 1611
            nSel_2 = _S433;

#line 1611
            lSel_2 = _S434;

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
        pSel_2 = _S430;

#line 1628
        cSel_2 = _S431;

#line 1628
        xSel_2 = _S432;

#line 1628
        nSel_2 = _S433;

#line 1628
        lSel_2 = _S434;

#line 1628
        wsum_6 = wsum_5;

#line 1628
        result_0 = result_1;

#line 1607
    }

#line 1629
    bool _S442 = pSel_2 > 0.0f;

#line 1629
    if(_S442)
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
        *(kernelContext_41->restir_0+(co_3 + 16U + k_7)) = xSel_2[k_7];
        *(kernelContext_41->restir_0+(co_3 + 19U + k_7)) = nSel_2[k_7];
        *(kernelContext_41->restir_0+(co_3 + 22U + k_7)) = lSel_2[k_7];

#line 1631
        k_7 = k_7 + 1U;

#line 1631
    }

#line 1637
    *(kernelContext_41->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_41->restir_0+(co_3 + 26U)) = m_1;
    float device* _S443 = kernelContext_41->restir_0+(co_3 + 27U);

#line 1639
    if(_S442)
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
    *_S443 = (as_type<float>((k_7)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_42)
{

#line 1644
    Parts_0 _S444 = st_3->parts_0;

#line 1644
    float _S445 = st_3->visLit_0;

#line 1644
    float _S446 = st_3->visTotal_0;

#line 1644
    float3 _S447 = (&st_3->parts_0)->total_0;

#line 1644
    float3 radiance_0;

#line 1650
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 1655
            *(kernelContext_42->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1654
        }

#line 1654
        float3 _S448 = giFinish_0(_S447, pixel_10, kernelContext_42);

#line 1654
        radiance_0 = _S448;

#line 1650
    }
    else
    {

#line 1650
        radiance_0 = _S447;

#line 1650
    }

#line 1650
    bool _S449;

#line 1658
    if(any(isnan(radiance_0)))
    {

#line 1658
        _S449 = true;

#line 1658
    }
    else
    {

#line 1658
        _S449 = any(isinf(radiance_0));

#line 1658
    }

#line 1658
    Parts_0 parts_1;

#line 1658
    float visLit_1;

#line 1658
    float visTotal_1;

#line 1658
    if(_S449)
    {
        float3 _S450 = float3(0.0f) ;

#line 1660
        radiance_0 = _S450;

#line 1660
        (&parts_1)->total_0 = _S450;

#line 1660
        (&parts_1)->directDiffuse_0 = _S450;

#line 1660
        (&parts_1)->indirectDiffuse_0 = _S450;

#line 1660
        (&parts_1)->specular_0 = _S450;

#line 1660
        (&parts_1)->transmission_0 = _S450;

#line 1660
        (&parts_1)->emission_0 = _S450;

#line 1660
        visLit_1 = 0.0f;

#line 1660
        visTotal_1 = 0.0f;

#line 1658
    }
    else
    {

#line 1658
        parts_1 = _S444;

#line 1658
        visLit_1 = _S445;

#line 1658
        visTotal_1 = _S446;

#line 1658
    }

#line 1666
    uint o_8 = 3U * pixel_10;
    float device* _S451 = kernelContext_42->accum_0+o_8;

#line 1667
    *_S451 = *_S451 + radiance_0.x;
    uint _S452 = o_8 + 1U;

#line 1668
    float device* _S453 = kernelContext_42->accum_0+_S452;

#line 1668
    *_S453 = *_S453 + radiance_0.y;
    uint _S454 = o_8 + 2U;

#line 1669
    float device* _S455 = kernelContext_42->accum_0+_S454;

#line 1669
    *_S455 = *_S455 + radiance_0.z;
    if(kernelContext_42->params_0[int(32)] != 0U)
    {
        float l_3 = lum_0(radiance_0);
        float device* _S456 = kernelContext_42->pixelStats_0+o_8;

#line 1673
        *_S456 = *_S456 + 1.0f;
        float device* _S457 = kernelContext_42->pixelStats_0+_S452;

#line 1674
        *_S457 = *_S457 + l_3;
        float device* _S458 = kernelContext_42->pixelStats_0+_S454;

#line 1675
        *_S458 = *_S458 + l_3 * l_3;

#line 1670
    }

#line 1678
    if(kernelContext_42->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S459 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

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
            uint _S460 = lo_1 + 3U * k_8;

#line 1684
            float device* _S461 = kernelContext_42->lighting_0+_S460;

#line 1684
            *_S461 = *_S461 + _S459[k_8].x;
            float device* _S462 = kernelContext_42->lighting_0+(_S460 + 1U);

#line 1685
            *_S462 = *_S462 + _S459[k_8].y;
            float device* _S463 = kernelContext_42->lighting_0+(_S460 + 2U);

#line 1686
            *_S463 = *_S463 + _S459[k_8].z;

#line 1682
            k_8 = k_8 + 1U;

#line 1682
        }

#line 1688
        float device* _S464 = kernelContext_42->lighting_0+(lo_1 + 15U);

#line 1688
        *_S464 = *_S464 + visLit_1;
        float device* _S465 = kernelContext_42->lighting_0+(lo_1 + 16U);

#line 1689
        *_S465 = *_S465 + visTotal_1;

#line 1678
    }

#line 1691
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

    uint _S466 = tid_0.x;

#line 11
    bool _S467;

#line 11
    if(_S466 >= params_1[int(0)])
    {

#line 11
        _S467 = true;

#line 11
    }
    else
    {

#line 11
        _S467 = (tid_0.y) >= ((&kernelContext_43)->params_0)[int(1)];

#line 11
    }

#line 11
    if(_S467)
    {

#line 12
        return;
    }

#line 13
    uint _S468 = tid_0.y;

#line 13
    uint _S469 = _S468 * (&kernelContext_43)->params_0[int(0)] + _S466;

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
            bool _S470 = pixelActive_0(_S469, &kernelContext_43);

#line 16
            _S467 = !_S470;

#line 16
        }
        else
        {

#line 16
            _S467 = false;

#line 16
        }

#line 16
        if(_S467)
        {

#line 17
            return;
        }

#line 17
        PathState_0 _S471 = generatePathFor_0(_S466, _S468, (&kernelContext_43)->params_0[int(6)] + k_9, &kernelContext_43);
        thread PathState_0 st_4 = _S471;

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
            Hit_0 _S472 = traceClosest_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_43);

#line 19
            thread Hit_0 _S473 = _S472;

#line 19
            bool _S474 = shadePath_0(&st_4, &_S473, depth_5, _S469, &kernelContext_43);

            if(!_S474)
            {

#line 22
                break;
            }

#line 19
            depth_5 = depth_5 + 1U;

#line 19
        }

#line 19
        thread PathState_0 _S475 = st_4;

#line 19
        finishPath_0(&_S475, _S469, &kernelContext_43);

#line 14
        k_9 = k_9 + 1U;

#line 14
    }

#line 26
    return;
}

