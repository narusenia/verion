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


#line 96
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 96
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 2097
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S1 = 3U * p_0;

#line 2099
    float device* _S2 = kernelContext_1->pixelStats_0+_S1;

#line 2099
    float n_0 = *_S2;
    if((*_S2) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2101
        return true;
    }

#line 2102
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S1 + 1U)) / n_0;

    float _S3 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S1 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2104
    float _S4 = pf_0(33U, kernelContext_1);

#line 2104
    return _S3 > (_S4 * max(mean_0, 0.05000000074505806f));
}


#line 79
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


#line 89
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S5 = pcg_0(this_0->state_0);

#line 91
    this_0->state_0 = _S5;
    return float(_S5 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 645
    float _S6 = pf_0(2U, kernelContext_2);

    float _S7 = float(w_1);

#line 647
    float _S8 = float(h_0);

#line 647
    float aspect_0 = _S7 / _S8;
    float _S9 = float(px_0);

#line 648
    float _S10 = Rng_next_0(&rng_1);

#line 648
    float _S11 = 2.0f * (_S9 + _S10) / _S7 - 1.0f;

#line 648
    float _S12 = pf_0(39U, kernelContext_2);

#line 648
    float u_0 = (_S11 + _S12) * aspect_0 * _S6;
    float _S13 = float(py_0);

#line 649
    float _S14 = Rng_next_0(&rng_1);

#line 649
    float _S15 = 1.0f - 2.0f * (_S13 + _S14) / _S8;

#line 649
    float _S16 = pf_0(40U, kernelContext_2);
    float3 _S17 = float3(u_0, (_S15 + _S16) * _S6, -1.0f);

#line 650
    float _S18 = pf_0(4U, kernelContext_2);

#line 650
    float3 focal_0 = _S17 * float3(_S18) ;

#line 650
    float _S19 = pf_0(3U, kernelContext_2);
    float _S20 = Rng_next_0(&rng_1);

#line 651
    float lensR_0 = _S19 * sqrt(_S20);
    float _S21 = Rng_next_0(&rng_1);

#line 652
    float lensA_0 = 6.2831854820251465f * _S21;
    float _S22 = lensR_0 * cos(lensA_0);

#line 653
    float _S23 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S22, _S23, 0.0f));
    thread PathState_0 s_1;

#line 655
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 659
        float st_0 = _S25 * _S24;

#line 659
        float _S26 = pf_0(9U, kernelContext_2);

#line 659
        float _S27 = pf_0(13U, kernelContext_2);

#line 659
        float _S28 = pf_0(17U, kernelContext_2);

#line 666
        float3 _S29 = float3(_S26, _S27, _S28);

#line 666
        float _S30 = pf_0(87U, kernelContext_2);

#line 666
        float _S31 = pf_0(91U, kernelContext_2);

#line 666
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 665
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 665
        float _S34 = pf_0(10U, kernelContext_2);

#line 665
        float _S35 = pf_0(14U, kernelContext_2);

#line 665
        float _S36 = pf_0(18U, kernelContext_2);

#line 671
        float3 _S37 = float3(_S34, _S35, _S36);

#line 671
        float _S38 = pf_0(88U, kernelContext_2);

#line 671
        float _S39 = pf_0(92U, kernelContext_2);

#line 671
        float _S40 = pf_0(96U, kernelContext_2);

#line 670
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 670
        float _S41 = pf_0(11U, kernelContext_2);

#line 670
        float _S42 = pf_0(15U, kernelContext_2);

#line 670
        float _S43 = pf_0(19U, kernelContext_2);

#line 676
        float3 _S44 = float3(_S41, _S42, _S43);

#line 676
        float _S45 = pf_0(89U, kernelContext_2);

#line 676
        float _S46 = pf_0(93U, kernelContext_2);

#line 676
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S22)  + cy_1 * float3(_S23)  + cz_1 * float3(0.0f)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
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
            uint _S48 = 4U * r_0;

#line 690
            uint _S49 = 8U + _S48;

#line 690
            uint _S50 = 9U + _S48;

#line 690
            uint _S51 = 10U + _S48;

#line 690
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * _S22 + (as_type<float>((kernelContext_2->params_0[_S50]))) * _S23 + (as_type<float>((kernelContext_2->params_0[_S51]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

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

#line 707
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 707
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 707
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 707
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 707
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 707
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 630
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


#line 711 "shaders/include/pt_core.slang"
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

#line 720
        bool _S53 = ((&q_0)->next());

#line 720
        if(_S53)
        {
        }
        else
        {

#line 720
            break;
        }

#line 720
    }
    thread Hit_0 h_1;
    uint _S54 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 722
    bool _S55 = _S54 == 1U;

#line 722
    (&h_1)->hit_0 = _S55;

#line 722
    uint _S56;
    if(_S55)
    {

#line 723
        uint _S57 = ((&q_0)->get_committed_instance_id());

#line 723
        _S56 = _S57;

#line 723
    }
    else
    {

#line 723
        _S56 = 0U;

#line 723
    }

#line 723
    (&h_1)->inst_0 = _S56;
    if((&h_1)->hit_0)
    {

#line 724
        uint _S58 = ((&q_0)->get_committed_primitive_id());

#line 724
        _S56 = _S58;

#line 724
    }
    else
    {

#line 724
        _S56 = 0U;

#line 724
    }

#line 724
    (&h_1)->prim_0 = _S56;

#line 724
    float _S59;
    if((&h_1)->hit_0)
    {

#line 725
        float _S60 = ((&q_0)->get_committed_distance());

#line 725
        _S59 = _S60;

#line 725
    }
    else
    {

#line 725
        _S59 = 0.0f;

#line 725
    }

#line 725
    (&h_1)->t_0 = _S59;
    return h_1;
}


#line 57
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 948
uint restirBase_0(uint pixel_0, uint which_0)
{

#line 948
    return pixel_0 * 80U + which_0 * 28U;
}


#line 1335
void restirClear_0(uint pixel_1, KernelContext_0 thread* kernelContext_4)
{
    uint co_0 = restirBase_0(pixel_1, kernelContext_4->params_0[int(6)] & 1U);
    float _S61 = (as_type<float>((0U)));

#line 1338
    *(kernelContext_4->restir_0+(co_0 + 14U)) = _S61;
    *(kernelContext_4->restir_0+(co_0 + 27U)) = _S61;
    return;
}


#line 98
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_5)
{
    float limit_0 = (as_type<float>((kernelContext_5->params_0[int(83)])));

#line 100
    bool _S62;
    if(depth_0 > 0U)
    {

#line 101
        _S62 = limit_0 > 0.0f;

#line 101
    }
    else
    {

#line 101
        _S62 = false;

#line 101
    }

#line 101
    float3 _S63;

#line 101
    if(_S62)
    {
        float _S64 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S64 > limit_0)
        {

#line 104
            _S63 = c_0 * float3((limit_0 / _S64)) ;

#line 104
        }
        else
        {

#line 104
            _S63 = c_0;

#line 104
        }

#line 101
    }
    else
    {

#line 101
        _S63 = c_0;

#line 101
    }

#line 107
    return _S63;
}


#line 516
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_1, float3 c_1)
{
    if(depth_1 == 0U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_6)
{

#line 492
    float3 _S65 = clampIndirect_0(depth_2, c_2, kernelContext_6);


    this_2->total_0 = this_2->total_0 + _S65;
    Parts_file_0(this_2, depth_2, cls_2, _S65);
    return;
}


#line 284
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_7)
{
    uint w_2 = kernelContext_7->params_0[int(24)];
    uint h_2 = kernelContext_7->params_0[int(25)];

    float v_1 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_1 * float(h_2)), h_2 - 1U);
    return;
}


#line 277
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_8)
{
    uint o_0 = 3U * (j_1 * kernelContext_8->params_0[int(24)] + i_2);
    return float3(kernelContext_8->envPixels_0[o_0], kernelContext_8->envPixels_0[o_0 + 1U], kernelContext_8->envPixels_0[o_0 + 2U]);
}


#line 217
float lum_0(float3 c_3)
{

#line 217
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 303
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint i_3;

#line 305
    thread uint j_2;

#line 305
    envCoords_0(d_1, &i_3, &j_2, kernelContext_9);

#line 305
    float3 _S66 = envTexel_0(i_3, j_2, kernelContext_9);

    float _S67 = lum_0(_S66);

#line 307
    float _S68 = pf_0(26U, kernelContext_9);

#line 307
    return _S67 * _S68;
}


#line 294
float3 envRadiance_0(float3 d_2, KernelContext_0 thread* kernelContext_10)
{
    thread uint i_4;

#line 296
    thread uint j_3;

#line 296
    envCoords_0(d_2, &i_4, &j_3, kernelContext_10);

#line 296
    float3 _S69 = envTexel_0(i_4, j_3, kernelContext_10);

    return _S69;
}


#line 124
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_11)
{

#line 124
    uint _S70 = 3U * v_2;

#line 124
    return float3(kernelContext_11->positions_0[_S70], kernelContext_11->positions_0[_S70 + 1U], kernelContext_11->positions_0[_S70 + 2U]);
}


#line 126
float3 transformPoint_0(uint base_0, float3 p_1, KernelContext_0 thread* kernelContext_12)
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
        r_1[row_0] = (as_type<float>((kernelContext_12->instances_0[o_1]))) * p_1.x + (as_type<float>((kernelContext_12->instances_0[o_1 + 1U]))) * p_1.y + (as_type<float>((kernelContext_12->instances_0[o_1 + 2U]))) * p_1.z + (as_type<float>((kernelContext_12->instances_0[o_1 + 3U])));

#line 129
        row_0 = row_0 + 1U;

#line 129
    }

#line 134
    return r_1;
}


#line 334
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_13)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_13->texInfo_0[ti_0 + 1U], kernelContext_13->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_13->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_13->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_13->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 552
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_0, KernelContext_0 thread* kernelContext_14)
{
    uint _S71 = instIdx_0 * 16U;

#line 554
    uint mi_0 = kernelContext_14->instances_0[_S71 + 2U] * 32U;
    float op_0 = kernelContext_14->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_14->materials_0[mi_0 + 23U]);

#line 556
    bool _S72;
    if(tex_1 > 0U)
    {

#line 557
        _S72 = op_0 > 0.0f;

#line 557
    }
    else
    {

#line 557
        _S72 = false;

#line 557
    }

#line 557
    float op_1;

#line 557
    if(_S72)
    {
        uint tri_0 = kernelContext_14->instances_0[_S71 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_14->instances_0[_S71];
        float2 uv0_0 = float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[tri_0] + vo_0) + 1U]);
        uint _S73 = tri_0 + 1U;
        uint _S74 = tri_0 + 2U;

#line 563
        float3 _S75 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S73] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0)], kernelContext_14->uvs_0[2U * (kernelContext_14->indices_0[_S74] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_14);

#line 563
        op_1 = op_0 * _S75.x;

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

#line 571
bool occluded_0(float3 o_2, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_15)
{
    bool _S76 = kernelContext_15->params_0[int(81)] == 0U;

#line 573
    uint layer_0 = 0U;

#line 573
    float3 _S77 = o_2;

#line 573
    float _S78 = tmax_0;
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
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S77;
        (&ray_1)->Direction_0 = d_3;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S78;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_15->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 583
            bool _S79 = ((&q_1)->next());

#line 583
            if(_S79)
            {
            }
            else
            {

#line 583
                break;
            }

#line 583
        }
        uint _S80 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 584
        if(_S80 != 1U)
        {

#line 585
            return false;
        }

#line 586
        if(_S76)
        {

#line 587
            return true;
        }

#line 588
        uint _S81 = ((&q_1)->get_committed_instance_id());

#line 588
        uint _S82 = ((&q_1)->get_committed_primitive_id());

#line 588
        float2 _S83 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 588
        float _S84 = opacityAt_0(_S81, _S82, _S83, kernelContext_15);
        if(_S84 >= 1.0f)
        {

#line 590
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S77.x))) * 73856093U) ^ ((as_type<uint>((_S77.y))) * 19349663U)) ^ ((as_type<uint>((_S77.z))) * 83492791U)) ^ ((as_type<uint>((d_3.x))) * 2654435761U)) ^ ((as_type<uint>((d_3.y))) * 40503U)) ^ ((as_type<uint>((d_3.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S84)
        {

#line 599
            return true;
        }

#line 600
        float _S85 = ((&q_1)->get_committed_distance());

#line 600
        float adv_0 = _S85 + 9.9999997473787516e-05f;
        float3 _S86 = _S77 + d_3 * float3(adv_0) ;
        float _S87 = _S78 - adv_0;
        if(_S87 <= 0.0f)
        {

#line 604
            return false;
        }

#line 574
        layer_0 = layer_0 + 1U;

#line 574
        _S77 = _S86;

#line 574
        _S78 = _S87;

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
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_16)
{

#line 149
    uint _S88 = 3U * v_3;

#line 149
    return float3(kernelContext_16->vnormals_0[_S88], kernelContext_16->vnormals_0[_S88 + 1U], kernelContext_16->vnormals_0[_S88 + 2U]);
}


#line 139
float3 transformNormal_0(uint base_1, float3 n_1, KernelContext_0 thread* kernelContext_17)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_17->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 144
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 145
        s_2 = -1.0f;

#line 145
    }
    else
    {

#line 145
        s_2 = 1.0f;

#line 145
    }
    return float3(s_2)  * float3(dot(c0_0, n_1), dot(cross(r2_0, r0_0), n_1), dot(cross(r0_0, r1_0), n_1));
}


#line 231
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_18)
{

#line 231
    return kernelContext_18->lights_0[kernelContext_18->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 230
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_19)
{

#line 230
    return kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
}


#line 191
void basis_0(float3 n_2, float3 thread* t_1, float3 thread* b_0)
{

#line 191
    float3 a_0;

    if((abs(n_2.x)) > 0.89999997615814209f)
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
    float3 _S89 = normalize(cross(n_2, a_0));

#line 194
    *b_0 = _S89;
    *t_1 = cross(_S89, n_2);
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
    float _S90 = eta_0 * cost_0;

#line 186
    float rs_0 = (cosi_0 - _S90) / (cosi_0 + _S90);
    float _S91 = eta_0 * cosi_0;

#line 187
    float rp_0 = (_S91 - cost_0) / (_S91 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 228
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_20)
{

#line 228
    return (as_type<float>((kernelContext_20->lights_0[kernelContext_20->params_0[int(5)] * 16U + i_5])));
}


#line 396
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
    uint _S96 = k_0 * 16U * 16U;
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

        uint _S97 = 1280U + (_S96 + ((z0_0 + k_0) * 16U + _S93) * 16U + _S92);

#line 412
        float _S98 = albedoAt_0(_S97, kernelContext_21);

#line 412
        float _S99 = albedoAt_0(_S97 + 1U, kernelContext_21);

#line 412
        float a_1 = mix(_S98, _S99, _S94);
        uint _S100 = _S97 + 16U;

#line 413
        float _S101 = albedoAt_0(_S100, kernelContext_21);

#line 413
        float _S102 = albedoAt_0(_S100 + 1U, kernelContext_21);
        c_4[k_0] = mix(a_1, mix(_S101, _S102, _S94), _S95);

#line 409
        k_0 = k_0 + 1U;

#line 409
    }

#line 416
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

#line 428
    float _S106 = albedoAt_0(_S105, kernelContext_22);

#line 428
    float _S107 = albedoAt_0(_S105 + 1U, kernelContext_22);

#line 428
    float a_2 = mix(_S106, _S107, fx_0);
    uint _S108 = 1024U + (_S104 + 1U) * 16U + _S103;

#line 429
    float _S109 = albedoAt_0(_S108, kernelContext_22);

#line 429
    float _S110 = albedoAt_0(_S108 + 1U, kernelContext_22);
    return mix(a_2, mix(_S109, _S110, fx_0), fy_0);
}


#line 151
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 729
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_23)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_23->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_23->instances_0[inst_3];
    uint _S111 = inst_3 + 4U;

#line 734
    float3 _S112 = vertexPos_0(kernelContext_23->indices_0[tri_1] + vo_1, kernelContext_23);

#line 734
    float3 _S113 = transformPoint_0(_S111, _S112, kernelContext_23);

#line 734
    float3 _S114 = vertexPos_0(kernelContext_23->indices_0[tri_1 + 1U] + vo_1, kernelContext_23);

#line 734
    float3 _S115 = transformPoint_0(_S111, _S114, kernelContext_23);

#line 734
    float3 _S116 = vertexPos_0(kernelContext_23->indices_0[tri_1 + 2U] + vo_1, kernelContext_23);

#line 734
    float3 _S117 = transformPoint_0(_S111, _S116, kernelContext_23);


    float3 c_5 = cross(_S115 - _S113, _S117 - _S113);
    float l2_0 = dot(c_5, c_5);

#line 738
    float3 _S118;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 739
        _S118 = c_5 * float3(rsqrt(l2_0)) ;

#line 739
    }
    else
    {

#line 739
        _S118 = float3(0.0f, 1.0f, 0.0f);

#line 739
    }

#line 739
    return _S118;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_24)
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
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_24->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 773
            bool _S119 = ((&q_2)->next());

#line 773
            if(_S119)
            {
            }
            else
            {

#line 773
                break;
            }

#line 773
        }
        uint _S120 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 774
        if(_S120 != 1U)
        {

#line 775
            return false;
        }

#line 776
        float dt_0 = ((&q_2)->get_committed_distance());
        uint _S121 = ((&q_2)->get_committed_instance_id());

#line 777
        if(_S121 == targetInst_0)
        {
            uint prim_2 = ((&q_2)->get_committed_primitive_id());

#line 779
            float3 _S122 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_24);

            if((dot(rd_0, _S122)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S122;
                *exitPrim_0 = prim_2;
                float2 _S123 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 786
                *exitBary_0 = _S123;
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



float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_25)
{
    uint inst_4 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_25->instances_0[inst_4 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_25->instances_0[inst_4];
    uint i0_0 = kernelContext_25->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_25->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_25->indices_0[tri_2 + 2U] + vo_2;
    float b1_0 = bary_1.x;
    float b2_0 = bary_1.y;
    float b0_0 = 1.0f - b1_0 - b2_0;

#line 807
    float3 _S124 = vertexNormal_0(i0_0, kernelContext_25);
    float3 _S125 = float3(b0_0)  * _S124;

#line 808
    float3 _S126 = vertexNormal_0(i1_0, kernelContext_25);

#line 808
    float3 _S127 = _S125 + float3(b1_0)  * _S126;

#line 808
    float3 _S128 = vertexNormal_0(i2_0, kernelContext_25);

#line 808
    float3 nsObj_0 = _S127 + float3(b2_0)  * _S128;

#line 808
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 810
        float3 _S129 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_25);

        float3 ns_1 = normalize(_S129);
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
    uint mi_1 = kernelContext_25->instances_0[inst_4 + 2U] * 32U;
    uint texNm_0 = uint(kernelContext_25->materials_0[mi_1 + 13U]);

#line 817
    bool _S130;
    if(texNm_0 > 0U)
    {

#line 818
        _S130 = bumpWeight_0 > 0.0099999997764825821f;

#line 818
    }
    else
    {

#line 818
        _S130 = false;

#line 818
    }

#line 818
    if(_S130)
    {
        uint _S131 = inst_4 + 4U;

#line 820
        float3 _S132 = vertexPos_0(i0_0, kernelContext_25);

#line 820
        float3 _S133 = transformPoint_0(_S131, _S132, kernelContext_25);

#line 820
        float3 _S134 = vertexPos_0(i1_0, kernelContext_25);

#line 820
        float3 _S135 = transformPoint_0(_S131, _S134, kernelContext_25);

#line 820
        float3 _S136 = vertexPos_0(i2_0, kernelContext_25);

#line 820
        float3 _S137 = transformPoint_0(_S131, _S136, kernelContext_25);


        float3 e1_0 = _S135 - _S133;
        float3 e2_0 = _S137 - _S133;
        uint _S138 = 2U * i0_0;

#line 825
        float2 uv0_1 = float2(kernelContext_25->uvs_0[_S138], kernelContext_25->uvs_0[_S138 + 1U]);
        uint _S139 = 2U * i1_0;
        uint _S140 = 2U * i2_0;
        float2 _S141 = float2(kernelContext_25->uvs_0[_S139], kernelContext_25->uvs_0[_S139 + 1U]) - uv0_1;

#line 828
        float2 _S142 = float2(kernelContext_25->uvs_0[_S140], kernelContext_25->uvs_0[_S140 + 1U]) - uv0_1;

#line 828
        float2 uv_1 = uv0_1 + float2(b1_0)  * _S141 + float2(b2_0)  * _S142;


        float _S143 = _S141.x;

#line 831
        float _S144 = _S142.y;

#line 831
        float _S145 = _S142.x;

#line 831
        float _S146 = _S141.y;

#line 831
        float det_0 = _S143 * _S144 - _S145 * _S146;

#line 831
        float3 _S147 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S144)  - e2_0 * float3(_S146) ) / _S147;
        float3 dPdv_0 = (e2_0 * float3(_S143)  - e1_0 * float3(_S145) ) / _S147;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 835
            _S130 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 835
        }
        else
        {

#line 835
            _S130 = false;

#line 835
        }

#line 835
        if(_S130)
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
            float3 _S148 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_25);

            float3 nt_0 = _S148 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_25->materials_0[mi_1 + 14U] * bumpWeight_0;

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



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_26)
{

#line 866
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    *rwThr_0 = float3(1.0f) ;
    float3 a_3 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 870
    float3 _S149 = float3(1.0f) ;

    float3 _S150 = _S149 - exp(a_3 * (float3(-5.094059944152832f)  + a_3 * (float3(2.6118800640106201f)  - a_3 * float3(4.3180499076843262f) )));
    float3 _S151 = _S149 / max(sssRad_0, float3(9.9999997473787516e-05f) );

    float _S152 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 9.0f, 0.20000000298023224f, 0.55000001192092896f);


    float3 _S153 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S154 = - ngIn_0;

#line 879
    thread float3 tIn_0;

#line 879
    thread float3 bIn_0;
    basis_0(_S154, &tIn_0, &bIn_0);
    float _S155 = Rng_next_0(rng_2);

#line 881
    float _S156 = Rng_next_0(rng_2);

#line 881
    float3 dLoc_0 = cosineLocal_0(_S155, _S156);

#line 881
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S154);

#line 881
    uint step_0 = 0U;

#line 881
    float3 pos_0 = _S153;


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
        float3 _S157 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S157.x + _S157.y + _S157.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 889
            return false;
        }

#line 890
        float3 cpdf_0 = _S157 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S158 = cpdf_0.x;

#line 892
        uint ch_0;

#line 892
        if(uc_0 < _S158)
        {

#line 892
            ch_0 = 0U;

#line 892
        }
        else
        {

#line 892
            if(uc_0 < (_S158 + cpdf_0.y))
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

        float _S159 = Rng_next_0(rng_2);

#line 894
        float tStep_0 = - log(max(1.0f - _S159, 9.99999997475242708e-07f)) / _S151[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 899
        bool _S160 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_26);
        if(_S160)
        {
            float3 tr_0 = exp(- _S151 * float3(tHit_1) );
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
            float3 _S161 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S152, kernelContext_26);
            *nExitShade_0 = _S161;
            return true;
        }

#line 910
        float3 _S162 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S162;
        float3 tr_1 = exp(- _S151 * _S162);
        float pdfScat_0 = dot(cpdf_0, _S151 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 917
            return false;
        }

#line 918
        *rwThr_0 = *rwThr_0 * (_S151 * _S150 * tr_1 / float3(pdfScat_0) );


        float _S163 = Rng_next_0(rng_2);

#line 921
        float cosT_0 = 1.0f - 2.0f * _S163;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S164 = Rng_next_0(rng_2);

#line 923
        float phi_1 = 6.2831854820251465f * _S164;
        float3 _S165 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S166 = Rng_next_0(rng_2);

#line 930
            if(_S166 > pr_0)
            {

#line 931
                return false;
            }

#line 932
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 927
        }

#line 884
        uint _S167 = step_0 + 1U;

#line 884
        rd_1 = _S165;

#line 884
        step_0 = _S167;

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
bool nrcFallback_0(uint pixel_3, KernelContext_0 thread* kernelContext_27)
{
    uint w_3 = kernelContext_27->params_0[int(0)];
    uint _S168 = pixel_3 / w_3;

#line 119
    uint _S169 = _S168 * 32U / kernelContext_27->params_0[int(1)];

#line 119
    uint _S170 = _S169 * 32U;

#line 119
    uint _S171 = pixel_3 % w_3;

#line 119
    uint _S172 = _S171 * 32U / w_3;

#line 119
    uint tile_0 = _S170 + _S172;
    return ((kernelContext_27->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 235
float iesFactor_0(uint po_0, float3 d_4, KernelContext_0 thread* kernelContext_28)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_4, float3((as_type<float>((kernelContext_28->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_4, float3((as_type<float>((kernelContext_28->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 5U]))))), dot(d_4, float3((as_type<float>((kernelContext_28->lights_0[po_0]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_28->lights_0[po_0 + 2U])))))));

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

    uint _S173 = min(uint(th_0), 179U);
    uint _S174 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S173);

    uint t_2 = po_0 + 9U;
    uint _S175 = t_2 + _S174 * 181U + _S173;
    uint _S176 = t_2 + (_S174 + 1U) * 181U + _S173;
    return mix(mix((as_type<float>((kernelContext_28->lights_0[_S175]))), (as_type<float>((kernelContext_28->lights_0[_S175 + 1U]))), ft_0), mix((as_type<float>((kernelContext_28->lights_0[_S176]))), (as_type<float>((kernelContext_28->lights_0[_S176 + 1U]))), ft_0), ph_1 - float(_S174));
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
float ggxAlbedo_0(float cosO_2, float alpha_2, KernelContext_0 thread* kernelContext_29)
{
    float x_3 = saturate(cosO_2) * 31.0f;
    float y_2 = saturate(sqrt(alpha_2)) * 31.0f;
    uint _S177 = min(uint(x_3), 30U);
    uint _S178 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S177);
    float fy_1 = y_2 - float(_S178);
    uint _S179 = _S178 * 32U + _S177;

#line 378
    float _S180 = albedoAt_0(_S179, kernelContext_29);

#line 378
    float _S181 = albedoAt_0(_S179 + 1U, kernelContext_29);

#line 378
    float a_4 = mix(_S180, _S181, fx_1);
    uint _S182 = (_S178 + 1U) * 32U + _S177;

#line 379
    float _S183 = albedoAt_0(_S182, kernelContext_29);

#line 379
    float _S184 = albedoAt_0(_S182 + 1U, kernelContext_29);
    return mix(a_4, mix(_S183, _S184, fx_1), fy_1);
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
float3 multiscatterFactor_0(const Surface_0 thread* s_3, float cosO_3, KernelContext_0 thread* kernelContext_30)
{
    if(kernelContext_30->params_0[int(29)] == 0U)
    {

#line 390
        return float3(1.0f) ;
    }

#line 390
    float3 _S185 = s_3->albedo_1;

#line 390
    float _S186 = ggxAlbedo_0(cosO_3, s_3->alpha_3, kernelContext_30);
    return float3(1.0f)  + _S185 * float3((1.0f / max(_S186, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_4, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_31)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S187 = max(dot(woL_0, hh_0), 0.0f);

    float _S188 = hh_0.z;

#line 450
    float _S189 = woL_0.z;

#line 450
    float _S190 = wiL_0.z;

#line 450
    float _S191 = 4.0f * _S189;

#line 450
    float core_0 = D_0(_S188, s_4->alpha_3) * G1_0(_S189, s_4->alpha_3) * G1_0(_S190, s_4->alpha_3) / _S191;

#line 450
    float _S192 = s_4->transmission_1;

    thread Lobes_0 l_0;

#line 452
    float _S193 = s_4->metallic_0;

#line 452
    float3 _S194 = s_4->albedo_1;
    float3 _S195 = float3(s_4->metallic_0)  * schlick_0(s_4->albedo_1, _S187);

#line 453
    float3 _S196 = multiscatterFactor_0(s_4, _S189, kernelContext_31);
    float _S197 = 1.0f - _S193;

#line 454
    float _S198 = 1.0f - _S192;

#line 453
    (&l_0)->specular_1 = _S195 * _S196 * float3(core_0)  + float3((_S197 * (_S192 * fresnelDielectric_0(_S187, s_4->eta_1) * s_4->tComp_0 + _S198 * fresnelDielectric_0(_S187, s_4->ior_1)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S197 * _S198 * (1.0f - s_4->fSel_0)))  * _S194 * float3((_S190 / 3.1415927410125732f)) ;

#line 455
    float _S199 = s_4->sheenP_0;

    if((s_4->sheenP_0) > 0.0f)
    {

#line 457
        float3 _S200 = float3((1.0f - _S199)) ;

        (&l_0)->specular_1 = _S200 * (&l_0)->specular_1 + s_4->sheenColor_0 * float3(sheenCore_0(_S189, _S190, _S188, s_4->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S200;

#line 457
    }

#line 457
    float _S201 = s_4->coat_0;

#line 462
    if((s_4->coat_0) > 0.0f)
    {

#line 462
        float3 _S202 = float3((1.0f - s_4->coatP_0)) ;

#line 468
        (&l_0)->specular_1 = _S202 * (&l_0)->specular_1 + float3((_S201 * fresnelDielectric_0(_S187, 1.5f) * (D_0(_S188, s_4->coatAlpha_0) * G1_0(_S189, s_4->coatAlpha_0) * G1_0(_S190, s_4->coatAlpha_0) / _S191))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S202;

#line 462
    }

#line 471
    return l_0;
}


#line 500
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_32)
{
    if(depth_3 > 0U)
    {

#line 502
        float3 _S203 = clampIndirect_0(depth_3, c_7, kernelContext_32);


        this_3->total_0 = this_3->total_0 + _S203;
        Parts_file_0(this_3, depth_3, cls_3, _S203);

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
void addSlot_0(uint pixel_4, uint slot_0, float3 u_1, float3 s_5, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_33)
{

#line 256
    bool _S204;

    if(any(isnan(u_1)))
    {

#line 258
        _S204 = true;

#line 258
    }
    else
    {

#line 258
        _S204 = any(isinf(u_1));

#line 258
    }

#line 258
    if(_S204)
    {

#line 258
        _S204 = true;

#line 258
    }
    else
    {

#line 258
        _S204 = any(isnan(s_5));

#line 258
    }

#line 258
    if(_S204)
    {

#line 258
        _S204 = true;

#line 258
    }
    else
    {

#line 258
        _S204 = any(isinf(s_5));

#line 258
    }

#line 258
    if(_S204)
    {

#line 259
        return;
    }

#line 260
    uint o_3 = 65U * pixel_4 + 17U + 12U * slot_0;
    float w_4 = lum_0(u_1);
    float wd_0 = w_4 + lum_0(s_5);
    float device* _S205 = kernelContext_33->lighting_0+o_3;

#line 263
    *_S205 = *_S205 + u_1.x;
    float device* _S206 = kernelContext_33->lighting_0+(o_3 + 1U);

#line 264
    *_S206 = *_S206 + u_1.y;
    float device* _S207 = kernelContext_33->lighting_0+(o_3 + 2U);

#line 265
    *_S207 = *_S207 + u_1.z;
    float device* _S208 = kernelContext_33->lighting_0+(o_3 + 3U);

#line 266
    *_S208 = *_S208 + w_4;
    float device* _S209 = kernelContext_33->lighting_0+(o_3 + 4U);

#line 267
    *_S209 = *_S209 + w_4 * r_5;
    float device* _S210 = kernelContext_33->lighting_0+(o_3 + 5U);

#line 268
    *_S210 = *_S210 + s_5.x;
    float device* _S211 = kernelContext_33->lighting_0+(o_3 + 6U);

#line 269
    *_S211 = *_S211 + s_5.y;
    float device* _S212 = kernelContext_33->lighting_0+(o_3 + 7U);

#line 270
    *_S212 = *_S212 + s_5.z;
    float device* _S213 = kernelContext_33->lighting_0+(o_3 + 8U);

#line 271
    *_S213 = *_S213 + wd_0 * wi_0.x;
    float device* _S214 = kernelContext_33->lighting_0+(o_3 + 9U);

#line 272
    *_S214 = *_S214 + wd_0 * wi_0.y;
    float device* _S215 = kernelContext_33->lighting_0+(o_3 + 10U);

#line 273
    *_S215 = *_S215 + wd_0 * wi_0.z;
    float device* _S216 = kernelContext_33->lighting_0+(o_3 + 11U);

#line 274
    *_S216 = *_S216 + wd_0 * lit_0;
    return;
}


#line 951
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 951
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1220
void restirGbuffer_0(uint pixel_5, float3 p_2, float3 n_3, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_34)
{
    uint co_1 = restirBase_0(pixel_5, kernelContext_34->params_0[int(6)] & 1U);
    *(kernelContext_34->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_34->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_34->restir_0+(co_1 + 8U)) = p_2.x;
    *(kernelContext_34->restir_0+(co_1 + 9U)) = p_2.y;
    *(kernelContext_34->restir_0+(co_1 + 10U)) = p_2.z;
    *(kernelContext_34->restir_0+(co_1 + 11U)) = n_3.x;
    *(kernelContext_34->restir_0+(co_1 + 12U)) = n_3.y;
    *(kernelContext_34->restir_0+(co_1 + 13U)) = n_3.z;
    *(kernelContext_34->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_34->restir_0+(co_1 + 15U)) = pHitT_0;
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
    float _S217 = Rng_next_0(rng_3);

#line 982
    float angle_0 = _S217 * 6.2831854820251465f;
    float _S218 = Rng_next_0(rng_3);

#line 983
    float rad_0 = sqrt(_S218) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 985
    bool _S219;
    if((*dx_0) != int(0))
    {

#line 986
        _S219 = true;

#line 986
    }
    else
    {

#line 986
        _S219 = (*dy_0) != int(0);

#line 986
    }

#line 986
    return _S219;
}


#line 954
bool restirCompatible_0(uint ro_1, float3 p_3, float3 n_4, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_35)
{
    if((as_type<uint>((*(kernelContext_35->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 957
        return false;
    }
    if((dot(float3(*(kernelContext_35->restir_0+(ro_1 + 11U)), *(kernelContext_35->restir_0+(ro_1 + 12U)), *(kernelContext_35->restir_0+(ro_1 + 13U))), n_4)) < 0.89999997615814209f)
    {

#line 960
        return false;
    }

#line 961
    if((abs(*(kernelContext_35->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 962
        return false;
    }

#line 963
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_35->restir_0+(ro_1 + 15U));

#line 965
        bool _S220;

        if((as_type<uint>((*(kernelContext_35->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 967
            _S220 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 967
        }
        else
        {

#line 967
            _S220 = false;

#line 967
        }

#line 966
        return _S220;
    }


    return (length(float3(*(kernelContext_35->restir_0+(ro_1 + 8U)), *(kernelContext_35->restir_0+(ro_1 + 9U)), *(kernelContext_35->restir_0+(ro_1 + 10U))) - p_3)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 474
float3 evalReflective_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_36)
{

#line 474
    Lobes_0 _S221 = evalLobes_0(s_6, woL_1, wiL_1, kernelContext_36);


    return _S221.specular_1 + _S221.diffuse_0;
}


#line 1239
void restirGIPrepare_0(uint pixel_6, uint objMat_2, float3 p_4, float3 n_5, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_37)
{
    uint w_5 = kernelContext_37->params_0[int(0)];
    uint _S222 = kernelContext_37->params_0[int(6)] & 1U;
    float _S223 = float(max(kernelContext_37->params_0[int(38)], 1U));



    float3 _S224 = float3(0.0f) ;

#line 1247
    bool hasHistory_0;



    if(kernelContext_37->params_0[int(6)] > 0U)
    {

#line 1251
        hasHistory_0 = true;

#line 1251
    }
    else
    {

#line 1251
        hasHistory_0 = kernelContext_37->params_0[int(99)] != 0U;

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

        if(kernelContext_37->params_0[int(6)] == 0U)
        {

#line 1254
            crossFrame_0 = kernelContext_37->params_0[int(99)] != 0U;

#line 1254
        }
        else
        {

#line 1254
            crossFrame_0 = false;

#line 1254
        }
        uint _S225 = pixel_6 % w_5;

#line 1255
        int nx_0 = int(_S225);
        uint _S226 = pixel_6 / w_5;

#line 1256
        int ny_0 = int(_S226);

#line 1256
        uint _S227;

        if(crossFrame_0)
        {

#line 1258
            _S227 = 0U;

#line 1258
        }
        else
        {

#line 1258
            _S227 = kernelContext_37->params_0[int(85)];

#line 1258
        }
        int _S228 = int(kernelContext_37->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_6 ^ (pcg_0(kernelContext_37->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_37->params_0[int(43)] * 1759714724U)));

#line 1262
        pSel_0 = 0.0f;

#line 1262
        cSel_0 = _S224;

#line 1262
        xSel_0 = _S224;

#line 1262
        nSel_0 = _S224;

#line 1262
        lSel_0 = _S224;

#line 1262
        k_1 = 0U;

#line 1262
        mTotal_0 = 0.0f;

#line 1262
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1263
            if(k_1 < (1U + _S227))
            {
            }
            else
            {

#line 1263
                break;
            }

#line 1263
            bool _S229;

#line 1263
            bool _S230;

#line 1263
            int ny_1;

#line 1263
            int nx_1;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1269
                thread int dy_1;
                bool _S231 = sampleDiskOffset_0(_S228, &nrng_0, &dx_1, &dy_1);

#line 1270
                if(!_S231)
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
                    _S229 = true;

#line 1274
                }
                else
                {

#line 1274
                    _S229 = nx_2 >= int(w_5);

#line 1274
                }

#line 1274
                if(_S229)
                {

#line 1274
                    _S230 = true;

#line 1274
                }
                else
                {

#line 1274
                    _S230 = ny_2 >= int(kernelContext_37->params_0[int(1)]);

#line 1274
                }

#line 1274
                if(_S230)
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
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_1), _S222 ^ 1U);

#line 1277
            float _S232 = surf_0->alpha_3;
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
            bool _S233 = restirCompatible_0(ro_2, p_4, n_5, pHitT_2, _S232, objMat_2, hasHistory_0, kernelContext_37);

#line 1278
            if(!_S233)
            {

#line 1279
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1280
            float _S234 = min(*(kernelContext_37->restir_0+(ro_2 + 26U)), _S223);
            if(_S234 <= 0.0f)
            {

#line 1282
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1283
            float mTotal_1 = mTotal_0 + _S234;
            if((as_type<uint>((*(kernelContext_37->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1284
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1286
            float3 pq_0 = float3(*(kernelContext_37->restir_0+(ro_2 + 8U)), *(kernelContext_37->restir_0+(ro_2 + 9U)), *(kernelContext_37->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_37->restir_0+(ro_2 + 16U)), *(kernelContext_37->restir_0+(ro_2 + 17U)), *(kernelContext_37->restir_0+(ro_2 + 18U)));
            float3 n2_0 = float3(*(kernelContext_37->restir_0+(ro_2 + 19U)), *(kernelContext_37->restir_0+(ro_2 + 20U)), *(kernelContext_37->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_37->restir_0+(ro_2 + 22U)), *(kernelContext_37->restir_0+(ro_2 + 23U)), *(kernelContext_37->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_4;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_5, wi_1);
            float cosR_0 = abs(dot(n2_0, wi_1));
            float cosQ_0 = abs(dot(n2_0, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1297
                _S229 = true;

#line 1297
            }
            else
            {

#line 1297
                _S229 = dR_0 < 0.0010000000474974513f;

#line 1297
            }

#line 1297
            if(_S229)
            {

#line 1297
                _S230 = true;

#line 1297
            }
            else
            {

#line 1297
                _S230 = dQ_0 < 0.0010000000474974513f;

#line 1297
            }

#line 1297
            bool _S235;

#line 1297
            if(_S230)
            {

#line 1297
                _S235 = true;

#line 1297
            }
            else
            {

#line 1297
                _S235 = cosR_0 < 0.05000000074505806f;

#line 1297
            }

#line 1297
            bool _S236;

#line 1297
            if(_S235)
            {

#line 1297
                _S236 = true;

#line 1297
            }
            else
            {

#line 1297
                _S236 = cosQ_0 < 0.05000000074505806f;

#line 1297
            }

#line 1297
            if(_S236)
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
            bool _S237;
            if(jac_0 > 5.0f)
            {

#line 1300
                _S237 = true;

#line 1300
            }
            else
            {

#line 1300
                _S237 = jac_0 < 0.20000000298023224f;

#line 1300
            }

#line 1300
            if(_S237)
            {

#line 1300
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1263
            float3 _S238 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_37);

#line 1302
            float3 c_8 = _S238 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1303
            bool _S239;
            if(phat_0 <= 0.0f)
            {

#line 1304
                _S239 = true;

#line 1304
            }
            else
            {

#line 1304
                _S239 = !isfinite(phat_0);

#line 1304
            }

#line 1304
            bool _S240;

#line 1304
            if(_S239)
            {

#line 1304
                _S240 = true;

#line 1304
            }
            else
            {

#line 1304
                bool _S241 = occluded_0(p_4, wi_1, dR_0 * 0.99900001287460327f, kernelContext_37);

#line 1304
                _S240 = _S241;

#line 1304
            }

#line 1304
            if(_S240)
            {

#line 1304
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1306
            float wgt_0 = phat_0 * *(kernelContext_37->restir_0+(ro_2 + 25U)) * _S234 * jac_0;

#line 1306
            bool _S242;
            if(!isfinite(wgt_0))
            {

#line 1307
                _S242 = true;

#line 1307
            }
            else
            {

#line 1307
                _S242 = wgt_0 <= 0.0f;

#line 1307
            }

#line 1307
            if(_S242)
            {

#line 1307
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1263
                continue;
            }

#line 1309
            float wsum_1 = wsum_0 + wgt_0;
            float _S243 = Rng_next_0(rng_4);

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
            if((_S243 * wsum_1) < wgt_0)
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
        cSel_0 = _S224;

#line 1252
        xSel_0 = _S224;

#line 1252
        nSel_0 = _S224;

#line 1252
        lSel_0 = _S224;

#line 1252
        wsum_0 = 0.0f;

#line 1252
        mTotal_0 = 0.0f;

#line 1252
    }

#line 1320
    uint so_0 = restirScratch_0(pixel_6);
    *(kernelContext_37->restir_0+so_0) = wsum_0;
    *(kernelContext_37->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_37->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_37->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_37->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1324
        k_1 = k_1 + 1U;

#line 1324
    }

#line 1331
    *(kernelContext_37->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 310
uint sampleAlias_0(float device* table_0, uint base_2, uint n_6, float u_2)
{
    float x_4 = u_2 * float(n_6);
    uint _S244 = min(uint(x_4), n_6 - 1U);

    uint _S245 = base_2 + 2U * _S244;

#line 315
    uint _S246;

#line 315
    if((x_4 - float(_S244)) < table_0[_S245])
    {

#line 315
        _S246 = _S244;

#line 315
    }
    else
    {

#line 315
        _S246 = (as_type<uint>((table_0[_S245 + 1U])));

#line 315
    }

#line 315
    return _S246;
}


#line 992
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_5, float3 n_7, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_38)
{
    uint o_4 = e_0 * 16U;
    float3 a_5 = float3(kernelContext_38->emitters_0[o_4], kernelContext_38->emitters_0[o_4 + 1U], kernelContext_38->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_38->emitters_0[o_4 + 3U], kernelContext_38->emitters_0[o_4 + 4U], kernelContext_38->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_38->emitters_0[o_4 + 6U], kernelContext_38->emitters_0[o_4 + 7U], kernelContext_38->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_5;
    float d2_0 = dot(toL_0, toL_0);
    float _S247 = sqrt(d2_0);

#line 1000
    *dist_0 = _S247;
    float3 _S248 = toL_0 / float3(max(_S247, 9.99999997475242708e-07f)) ;

#line 1001
    *wi_2 = _S248;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_5, c_9 - a_5)), _S248));
    *cosi_1 = dot(n_7, _S248);
    *g_0 = float3(kernelContext_38->emitters_0[o_4 + 9U], kernelContext_38->emitters_0[o_4 + 10U], kernelContext_38->emitters_0[o_4 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_38->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_38->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1007
    bool _S249;

    if((*cosi_1) > 0.0f)
    {

#line 1009
        _S249 = cosl_0 > 9.9999997473787516e-06f;

#line 1009
    }
    else
    {

#line 1009
        _S249 = false;

#line 1009
    }

#line 1009
    if(_S249)
    {

#line 1009
        _S249 = d2_0 > 9.999999960041972e-13f;

#line 1009
    }
    else
    {

#line 1009
        _S249 = false;

#line 1009
    }

#line 1009
    if(_S249)
    {

#line 1009
        _S249 = ((as_type<uint>((kernelContext_38->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1009
    }
    else
    {

#line 1009
        _S249 = false;

#line 1009
    }

#line 1009
    return _S249;
}


#line 531
float reflectivePdf_0(const Surface_0 thread* s_7, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S250 = woL_3.z;

#line 535
    float _S251 = hh_1.z;

#line 535
    float _S252 = 4.0f * _S250;

    float _S253 = 1.0f - s_7->metallic_0;

#line 537
    float _S254 = 1.0f - s_7->transmission_1;
    float _S255 = wiL_2.z;
    float q_3 = (s_7->metallic_0 + _S253 * (s_7->transmission_1 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_7->eta_1) + _S254 * s_7->fSel_0)) * (G1_0(_S250, s_7->alpha_3) * D_0(_S251, s_7->alpha_3) / _S252) + _S253 * _S254 * (1.0f - s_7->fSel_0) * _S255 / 3.1415927410125732f;

#line 539
    float _S256 = s_7->sheenP_0;

#line 539
    float q_4;
    if((s_7->sheenP_0) > 0.0f)
    {

#line 540
        q_4 = (1.0f - _S256) * q_3 + _S256 * _S255 / 3.1415927410125732f;

#line 540
    }
    else
    {

#line 540
        q_4 = q_3;

#line 540
    }

    if((s_7->coat_0) > 0.0f)
    {

#line 542
        q_4 = (1.0f - s_7->coatP_0) * q_4 + s_7->coatP_0 * (G1_0(_S250, s_7->coatAlpha_0) * D_0(_S251, s_7->coatAlpha_0) / _S252);

#line 542
    }

#line 547
    return q_4;
}


#line 1013
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_4, float3 wiL_3, float plsa_1)
{

#line 1013
    float _S257 = reflectivePdf_0(surf_1, woL_4, wiL_3);


    float _S258 = plsa_1 * plsa_1;

#line 1016
    return _S258 / max(_S258 + _S257 * _S257, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_7, uint recv_1, uint objMat_3, float3 p_6, float3 n_8, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_5, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_39)
{

#line 1033
    uint selE_0;

#line 1033
    float q_5;

#line 1033
    float phat_1;

#line 1033
    float selPhat_0;

#line 1033
    float3 selX_0;

#line 1033
    bool hasHistory_1;

    uint w_6 = kernelContext_39->params_0[int(0)];
    uint cur_0 = kernelContext_39->params_0[int(6)] & 1U;
    uint _S259 = kernelContext_39->params_0[int(23)];
    float _S260 = float(max(kernelContext_39->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_39->params_0[int(37)], 1U));



    float3 _S261 = float3(0.0f) ;

#line 1043
    uint selE_1 = 0U;

#line 1043
    float selPhat_1 = 0.0f;

#line 1043
    float3 selX_1 = _S261;

#line 1043
    uint k_2 = 0U;

#line 1043
    float mTotal_2 = 0.0f;

#line 1043
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1045
        if(k_2 < (max(kernelContext_39->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_39->emitCdf_0, 0U, _S259, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_39->emitters_0[o_5], kernelContext_39->emitters_0[o_5 + 1U], kernelContext_39->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_39->emitters_0[o_5 + 3U], kernelContext_39->emitters_0[o_5 + 4U], kernelContext_39->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_39->emitters_0[o_5 + 6U], kernelContext_39->emitters_0[o_5 + 7U], kernelContext_39->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_39->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1058
            q_5 = kernelContext_39->emitters_0[o_5 + 13U] / area_0;

#line 1058
        }
        else
        {

#line 1058
            q_5 = 0.0f;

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

        if(q_5 > 0.0f)
        {

#line 1062
            bool _S262 = restirLight_0(lo_0, recv_1, x_7, p_6, n_8, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_39);

#line 1062
            hasHistory_1 = _S262;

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
            float3 _S263 = evalReflective_0(surf_2, woL_5, wiL_4, kernelContext_39);
            float _S264 = lum_0(_S263 * g_1);

#line 1065
            float _S265 = restirMis_0(surf_2, woL_5, wiL_4, plsa_2);

#line 1065
            phat_1 = _S264 * _S265;

#line 1062
        }
        else
        {

#line 1062
            phat_1 = 0.0f;

#line 1062
        }

#line 1067
        float wgt_1 = phat_1 / max(q_5, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S266 = Rng_next_0(rng_5);

#line 1072
            if((_S266 * wsum_3) < wgt_1)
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
    if(kernelContext_39->params_0[int(6)] > 0U)
    {

#line 1081
        hasHistory_1 = true;

#line 1081
    }
    else
    {

#line 1081
        hasHistory_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 1081
    }

#line 1081
    uint k_3;

#line 1081
    bool crossFrame_1;

#line 1081
    bool _S267;

#line 1081
    bool _S268;

#line 1081
    bool _S269;

#line 1081
    int ny_3;

#line 1081
    int nx_3;
    if(hasHistory_1)
    {
        if(kernelContext_39->params_0[int(6)] == 0U)
        {

#line 1084
            crossFrame_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 1084
        }
        else
        {

#line 1084
            crossFrame_1 = false;

#line 1084
        }
        uint _S270 = pixel_7 % w_6;

#line 1085
        int nx_4 = int(_S270);
        uint _S271 = pixel_7 / w_6;

#line 1086
        int ny_4 = int(_S271);



        if(crossFrame_1)
        {

#line 1090
            k_2 = 0U;

#line 1090
        }
        else
        {

#line 1090
            k_2 = kernelContext_39->params_0[int(85)];

#line 1090
        }
        int _S272 = int(kernelContext_39->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_39->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_39->params_0[int(43)] * 1759714724U)));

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
                bool _S273 = sampleDiskOffset_0(_S272, &nrng_1, &dx_2, &dy_2);

#line 1103
                if(!_S273)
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
                    _S267 = true;

#line 1107
                }
                else
                {

#line 1107
                    _S267 = ny_5 < int(0);

#line 1107
                }

#line 1107
                if(_S267)
                {

#line 1107
                    _S268 = true;

#line 1107
                }
                else
                {

#line 1107
                    _S268 = nx_5 >= int(w_6);

#line 1107
                }

#line 1107
                if(_S268)
                {

#line 1107
                    _S269 = true;

#line 1107
                }
                else
                {

#line 1107
                    _S269 = ny_5 >= int(kernelContext_39->params_0[int(1)]);

#line 1107
                }

#line 1107
                if(_S269)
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
            float _S274 = surf_2->alpha_3;
            if(crossFrame_1)
            {

#line 1111
                _S267 = k_3 == 0U;

#line 1111
            }
            else
            {

#line 1111
                _S267 = false;

#line 1111
            }

#line 1111
            bool _S275 = restirCompatible_0(ro_3, p_6, n_8, pHitT_3, _S274, objMat_3, _S267, kernelContext_39);

#line 1111
            if(!_S275)
            {

#line 1112
                k_3 = k_3 + 1U;

#line 1096
                continue;
            }

#line 1113
            float _S276 = min(*(kernelContext_39->restir_0+(ro_3 + 5U)), _S260);
            if(_S276 <= 0.0f)
            {

#line 1115
                k_3 = k_3 + 1U;

#line 1096
                continue;
            }

#line 1116
            uint ei_0 = (as_type<uint>((*(kernelContext_39->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S276;
            if(ei_0 == 0U)
            {

#line 1118
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1096
                continue;
            }

#line 1120
            float3 xc_0 = float3(*(kernelContext_39->restir_0+(ro_3 + 1U)), *(kernelContext_39->restir_0+(ro_3 + 2U)), *(kernelContext_39->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1121
            thread float3 g_2;
            thread float dist_2;

#line 1122
            thread float cosi_3;

#line 1122
            thread float plsa_3;

#line 1122
            bool _S277 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_6, n_8, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_39);

            if(_S277)
            {
                float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1126
                float3 _S278 = evalReflective_0(surf_2, woL_5, wiL_5, kernelContext_39);
                float _S279 = lum_0(_S278 * g_2);

#line 1127
                float _S280 = restirMis_0(surf_2, woL_5, wiL_5, plsa_3);

#line 1127
                q_5 = _S279 * _S280;

#line 1124
            }
            else
            {

#line 1124
                q_5 = 0.0f;

#line 1124
            }

#line 1129
            float wgt_2 = q_5 * *(kernelContext_39->restir_0+(ro_3 + 4U)) * _S276;
            if(wgt_2 > 0.0f)
            {

#line 1130
                _S268 = isfinite(wgt_2);

#line 1130
            }
            else
            {

#line 1130
                _S268 = false;

#line 1130
            }

#line 1130
            if(_S268)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S281 = Rng_next_0(rng_5);

#line 1133
                if((_S281 * wsum_4) < wgt_2)
                {

#line 1133
                    selE_0 = ei_0;

#line 1133
                    phat_1 = q_5;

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


        uint _S282 = selE_1 - 1U;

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
        bool _S283 = restirLight_0(_S282, recv_1, selX_1, p_6, n_8, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_39);

#line 1151
        bool _S284 = occluded_0(p_6, wi_5, dist_3 * 0.99900001287460327f, kernelContext_39);

        (&r_6)->occ_0 = _S284;
        if(!_S284)
        {

#line 1160
            if(hasHistory_1)
            {
                if(kernelContext_39->params_0[int(6)] == 0U)
                {

#line 1162
                    crossFrame_1 = kernelContext_39->params_0[int(99)] != 0U;

#line 1162
                }
                else
                {

#line 1162
                    crossFrame_1 = false;

#line 1162
                }
                uint _S285 = pixel_7 % w_6;

#line 1163
                int nx_6 = int(_S285);
                uint _S286 = pixel_7 / w_6;

#line 1164
                int ny_6 = int(_S286);
                if(crossFrame_1)
                {

#line 1165
                    k_2 = 0U;

#line 1165
                }
                else
                {

#line 1165
                    k_2 = kernelContext_39->params_0[int(85)];

#line 1165
                }
                int _S287 = int(kernelContext_39->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_39->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_39->params_0[int(43)] * 1759714724U)));

#line 1168
                k_3 = 0U;

#line 1168
                q_5 = mInit_0;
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
                        bool _S288 = sampleDiskOffset_0(_S287, &nrng_2, &dx_3, &dy_3);

#line 1176
                        if(!_S288)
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
                            _S267 = true;

#line 1180
                        }
                        else
                        {

#line 1180
                            _S267 = nx_7 >= int(w_6);

#line 1180
                        }

#line 1180
                        if(_S267)
                        {

#line 1180
                            _S268 = true;

#line 1180
                        }
                        else
                        {

#line 1180
                            _S268 = ny_7 >= int(kernelContext_39->params_0[int(1)]);

#line 1180
                        }

#line 1180
                        if(_S268)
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
                    float _S289 = surf_2->alpha_3;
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
                    bool _S290 = restirCompatible_0(ro_4, p_6, n_8, pHitT_3, _S289, objMat_3, hasHistory_1, kernelContext_39);

#line 1184
                    if(!_S290)
                    {

#line 1185
                        k_3 = k_3 + 1U;

#line 1169
                        continue;
                    }

#line 1186
                    float _S291 = min(*(kernelContext_39->restir_0+(ro_4 + 5U)), _S260);
                    if(_S291 <= 0.0f)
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
                        _S267 = k_3 == 0U;

#line 1189
                    }
                    else
                    {

#line 1189
                        _S267 = false;

#line 1189
                    }

#line 1189
                    if(_S267)
                    {

#line 1189
                        selX_0 = p_6;

#line 1189
                    }
                    else
                    {

#line 1189
                        selX_0 = float3(*(kernelContext_39->restir_0+(ro_4 + 8U)), *(kernelContext_39->restir_0+(ro_4 + 9U)), *(kernelContext_39->restir_0+(ro_4 + 10U)));

#line 1189
                    }
                    if(crossFrame_1)
                    {

#line 1190
                        _S268 = k_3 == 0U;

#line 1190
                    }
                    else
                    {

#line 1190
                        _S268 = false;

#line 1190
                    }

#line 1190
                    float3 qn_0;

#line 1190
                    if(_S268)
                    {

#line 1190
                        qn_0 = n_8;

#line 1190
                    }
                    else
                    {

#line 1190
                        qn_0 = float3(*(kernelContext_39->restir_0+(ro_4 + 11U)), *(kernelContext_39->restir_0+(ro_4 + 12U)), *(kernelContext_39->restir_0+(ro_4 + 13U)));

#line 1190
                    }
                    if((length(selX_0 - p_6)) < 9.9999997473787516e-05f)
                    {

#line 1191
                        q_5 = q_5 + _S291;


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
                    bool _S292 = restirLight_0(_S282, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_39);

                    if(_S292)
                    {

#line 1199
                        bool _S293 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_39);

#line 1199
                        _S269 = !_S293;

#line 1199
                    }
                    else
                    {

#line 1199
                        _S269 = false;

#line 1199
                    }

#line 1198
                    if(_S269)
                    {

#line 1198
                        phat_1 = q_5 + _S291;

#line 1198
                    }
                    else
                    {

#line 1198
                        phat_1 = q_5;

#line 1198
                    }

#line 1198
                    q_5 = phat_1;

#line 1169
                    k_3 = k_3 + 1U;

#line 1169
                }

#line 1160
            }
            else
            {

#line 1160
                q_5 = mInit_0;

#line 1160
            }

#line 1205
            float wOut_0 = wsum_2 / max(q_5 * selPhat_1, 1.00000000317107685e-30f);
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
    *(kernelContext_39->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_39->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_39->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_39->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S294 = kernelContext_39->restir_0+(co_2 + 4U);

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
    *_S294 = selPhat_1;
    *(kernelContext_39->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 318
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_40)
{
    uint w_7 = kernelContext_40->params_0[int(24)];
    uint h_6 = kernelContext_40->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_40->envMarginal_0, 0U, h_6, u1_1);
    uint i_6 = sampleAlias_0(kernelContext_40->envCond_0, j_4 * w_7 * 2U, w_7, u2_1);
    float phi_2 = ((float(i_6) + u3_0) / float(w_7) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_6) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 326
    float3 _S295 = envTexel_0(i_6, j_4, kernelContext_40);
    *le_0 = _S295;
    float _S296 = lum_0(_S295);

#line 328
    float _S297 = pf_0(26U, kernelContext_40);

#line 328
    *pdf_0 = _S296 * _S297;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 113
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_41)
{

#line 113
    float _S298 = pf_0(45U, kernelContext_41);

#line 113
    float _S299 = pf_0(46U, kernelContext_41);

#line 113
    float _S300 = pf_0(47U, kernelContext_41);

#line 113
    float _S301 = pf_0(48U, kernelContext_41);

#line 113
    return float4(_S298, _S299, _S300, _S301);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_7, KernelContext_0 thread* kernelContext_42)
{

#line 53
    float4 _S302 = nrcBounds_0(kernelContext_42);

#line 53
    return saturate((p_7 - _S302.xyz) * float3(_S302.w) );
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

    float3 s_8 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_8);
    float3 t_3 = s_8 - f_0;
    uint _S303 = k_4 & 1U;

#line 47
    uint _S304 = (k_4 >> 1U) & 1U;

#line 47
    uint _S305 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_0) + uint3(_S303, _S304, _S305);

#line 48
    float _S306;
    if(_S303 != 0U)
    {

#line 49
        _S306 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S306 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S307;

#line 49
    if(_S304 != 0U)
    {

#line 49
        _S307 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S307 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S308 = _S306 * _S307;

#line 49
    if(_S305 != 0U)
    {

#line 49
        _S306 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S306 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_8 = _S308 * _S306;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S309;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S309 = x_8;

#line 55
    }
    else
    {

#line 55
        _S309 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S309;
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
NrcAct_0 nrcForward_0(float3 p_8, float3 n_9, KernelContext_0 thread* kernelContext_43)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_6;

#line 59
    float3 _S310 = nrcUnit_0(p_8, kernelContext_43);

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
            nrcCorner_0(_S310, l_2, k_5, &slot_2, &w_9);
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
        uint _S311 = 2U * l_2;

#line 72
        (&a_6)->x_9[_S311] = f0_1;
        (&a_6)->x_9[_S311 + 1U] = f1_0;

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
        (&a_6)->x_9[16U + k_5] = n_9[k_5];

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
        float device* _S312 = kernelContext_43->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S312;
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
            float s_9 = f0_1 + *(kernelContext_43->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_6)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

#line 80
            f0_1 = s_9;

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
        float device* _S313 = kernelContext_43->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S313;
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
            float s_10 = f0_1 + *(kernelContext_43->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_6)->a1_0[k_5];

#line 87
            k_5 = k_5 + 1U;

#line 87
            f0_1 = s_10;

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
        float device* _S314 = kernelContext_43->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S314;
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
            float s_11 = f0_1 + *(kernelContext_43->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_6)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_11;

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

float3 nrcQuery_0(float3 p_9, float3 n_10, KernelContext_0 thread* kernelContext_44)
{

#line 102
    NrcAct_0 _S315 = nrcForward_0(p_9, n_10, kernelContext_44);

#line 102
    return _S315.y_3;
}


#line 199 "shaders/include/pt_core.slang"
float3 sampleVndf_0(float3 wo_0, float alpha_7, float u1_2, float u2_2)
{
    float3 vh_0 = normalize(float3(alpha_7 * wo_0.x, alpha_7 * wo_0.y, wo_0.z));
    float _S316 = vh_0.x;

#line 202
    float _S317 = vh_0.y;

#line 202
    float lensq_0 = _S316 * _S316 + _S317 * _S317;

#line 202
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 203
        t1_0 = float3(- _S317, _S316, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_12 = 0.5f * (1.0f + vh_0.z);
    float _S318 = 1.0f - a_7 * a_7;

#line 210
    float b_2 = (1.0f - s_12) * sqrt(_S318) + s_12 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_7)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S318 - b_2 * b_2)))  * vh_0;
    return normalize(float3(alpha_7 * nh_0.x, alpha_7 * nh_0.y, max(0.0f, nh_0.z)));
}


#line 1344
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_8, KernelContext_0 thread* kernelContext_45)
{

#line 1344
    uint k_6;

#line 1344
    int chan_1;

#line 1344
    bool alive_0;

#line 1344
    bool _S319;

#line 1344
    float dist_4;

#line 1344
    float vv_0;

#line 1344
    float us_0;

#line 1344
    float _S320;

#line 1344
    float _S321;

#line 1344
    float3 wi_6;

#line 1344
    float3 li_0;

#line 1344
    bool _S322;

#line 1344
    bool _S323;

#line 1344
    bool chooseEnv_0;

#line 1344
    bool _S324;

#line 1344
    bool track_0;

#line 1344
    float _S325 = pf_0(20U, kernelContext_45);

#line 1344
    float _S326 = pf_0(21U, kernelContext_45);

#line 1344
    float _S327 = pf_0(22U, kernelContext_45);

    float3 _S328 = float3(_S325, _S326, _S327);
    bool _S329 = kernelContext_45->params_0[int(28)] != 0U;
    uint _S330 = kernelContext_45->params_0[int(5)];
    uint emitterCount_0 = kernelContext_45->params_0[int(23)];
    bool hasEnv_0 = kernelContext_45->params_0[int(24)] > 0U;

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
    (&rng_6)->state_0 = st_2->rng_0;

#line 1354
    uint cls_4 = st_2->cls_0;

#line 1354
    float3 dir_2 = st_2->dir_0;

#line 1354
    float3 org_2 = st_2->org_0;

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
                alive_0 = depth_4 == 0U;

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
                alive_0 = kernelContext_45->params_0[int(36)] != 0U;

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
                restirClear_0(pixel_8, kernelContext_45);

#line 1365
            }


            if(depth_4 == 0U)
            {

#line 1368
                alive_0 = kernelContext_45->params_0[int(42)] != 0U;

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
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S328, kernelContext_45);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1380
                        alive_0 = depth_4 == 1U;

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
                    float _S331 = envPdf_0(dir_2, kernelContext_45);

#line 1380
                    float pl_0 = wDist_0 * _S331;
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
                float3 _S332 = envRadiance_0(dir_2, kernelContext_45);

#line 1378
                Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S332 * float3(wB_0) , kernelContext_45);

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
        uint _S333 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;

#line 1389
        uint _S334 = hq_0->prim_0;
        uint tri_3 = kernelContext_45->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_45->instances_0[inst_5];
        uint _S335 = inst_5 + 4U;

#line 1392
        float3 _S336 = vertexPos_0(kernelContext_45->indices_0[tri_3] + vo_3, kernelContext_45);

#line 1392
        float3 _S337 = transformPoint_0(_S335, _S336, kernelContext_45);
        uint _S338 = tri_3 + 1U;

#line 1393
        float3 _S339 = vertexPos_0(kernelContext_45->indices_0[_S338] + vo_3, kernelContext_45);

#line 1393
        float3 _S340 = transformPoint_0(_S335, _S339, kernelContext_45);
        uint _S341 = tri_3 + 2U;

#line 1394
        float3 _S342 = vertexPos_0(kernelContext_45->indices_0[_S341] + vo_3, kernelContext_45);

#line 1394
        float3 _S343 = transformPoint_0(_S335, _S342, kernelContext_45);

        float3 _S344 = _S340 - _S337;

#line 1396
        float3 _S345 = _S343 - _S337;

#line 1396
        float3 _S346 = cross(_S344, _S345);

#line 1396
        float3 nOut_0 = normalize(_S346);
        float3 wo_1 = - dir_2;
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
        float _S347 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_2 + dir_2 * float3(_S347) ;

#line 1408
        float3 e3_0 = hit_1 - _S337;
        float d11_0 = dot(_S344, _S344);
        float d12_0 = dot(_S344, _S345);
        float d22_0 = dot(_S345, _S345);
        float _S348 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S349 = dot(e3_0, _S344);

#line 1413
        float _S350 = dot(e3_0, _S345);

#line 1413
        float b1_1 = (d22_0 * _S349 - d12_0 * _S350) / _S348;
        float b2_1 = (d11_0 * _S350 - d12_0 * _S349) / _S348;

#line 1414
        uint lobeCls_0;

#line 1414
        float3 ns_2;

#line 1414
        float3 n_11;

#line 1414
        float3 albedo_2;

#line 1414
        float3 texEmission_0;

        if(kernelContext_45->params_0[int(81)] != 0U)
        {

#line 1416
            float _S351 = opacityAt_0(_S333, _S334, float2(b1_1, b2_1), kernelContext_45);


            if(_S351 < 1.0f)
            {

#line 1419
                float _S352 = Rng_next_0(&rng_6);

#line 1419
                alive_0 = _S352 >= _S351;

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
                uint miPass_0 = kernelContext_45->instances_0[inst_5 + 2U] * 32U;
                float volDens_0 = kernelContext_45->materials_0[miPass_0 + 31U];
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
                    float3 volAbs_0 = float3(kernelContext_45->materials_0[miPass_0 + 28U], kernelContext_45->materials_0[miPass_0 + 29U], kernelContext_45->materials_0[miPass_0 + 30U]);
                    float3 _S353 = float3(1.0f) ;

#line 1426
                    float3 sigmaA_0 = ((_S353 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S354 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1427
                    k_6 = 0U;

#line 1427
                    ns_2 = _S354;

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
                        (&wRay_0)->Direction_0 = dir_2;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_45->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1439
                            bool _S355 = ((&wq_0)->next());

#line 1439
                            if(_S355)
                            {
                            }
                            else
                            {

#line 1439
                                break;
                            }

#line 1439
                        }
                        uint _S356 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1440
                        if(_S356 != 1U)
                        {

#line 1440
                            alive_0 = false;
                            break;
                        }

#line 1442
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S357 = ((&wq_0)->get_committed_instance_id());

#line 1444
                        uint _S358 = ((&wq_0)->get_committed_primitive_id());

#line 1444
                        float2 _S359 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1444
                        float _S360 = opacityAt_0(_S357, _S358, _S359, kernelContext_45);
                        if(_S360 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_2 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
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
                        n_11 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1453
                    }
                    else
                    {

#line 1453
                        n_11 = float3(0.0f) ;

#line 1453
                    }
                    if(hasEnv_0)
                    {

#line 1454
                        float3 _S361 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_45);

#line 1454
                        albedo_2 = _S361;

#line 1454
                    }
                    else
                    {

#line 1454
                        albedo_2 = _S328;

#line 1454
                    }

                    float3 _S362 = float3(0.0f) ;

#line 1456
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1457
                        if(lobeCls_0 < _S330)
                        {
                        }
                        else
                        {

#line 1457
                            texEmission_0 = _S362;

#line 1457
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_45->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_45->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 7U])))));
                            float _S363 = sWi_0.y;

#line 1463
                            if(_S363 > 0.0f)
                            {

#line 1463
                                bool _S364 = occluded_0(hit_1 + ng_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_45);

#line 1463
                                _S319 = !_S364;

#line 1463
                            }
                            else
                            {

#line 1463
                                _S319 = false;

#line 1463
                            }

#line 1463
                            if(_S319)
                            {

#line 1463
                                texEmission_0 = clamp(float3((as_type<float>((kernelContext_45->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_45->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_45->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S363)) , _S362, float3(0.2800000011920929f) );

#line 1463
                            }
                            else
                            {

#line 1463
                                texEmission_0 = _S362;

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
                    Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * (_S353 - n_11) * (volAbs_0 * (float3(0.045000001788139343f)  * albedo_2 + texEmission_0 + float3(0.045000001788139343f) )), kernelContext_45);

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
                    thr_1 = thr_1 * n_11;

#line 1423
                }

#line 1423
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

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
        float3 _S365 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
        bool _S366 = depth_4 == 1U;

#line 1486
        if(_S366)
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

            uint _S367 = restirBase_0(pixel_8, kernelContext_45->params_0[int(6)] & 1U);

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
                *(kernelContext_45->restir_0+(_S367 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_45->restir_0+(_S367 + 19U + k_6)) = ng_0[k_6];

#line 1490
                k_6 = k_6 + 1U;

#line 1490
            }

#line 1495
            *(kernelContext_45->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((1U)));

#line 1486
        }

#line 1500
        float _S368 = 1.0f - b1_1 - b2_1;

#line 1500
        float3 _S369 = vertexNormal_0(kernelContext_45->indices_0[tri_3] + vo_3, kernelContext_45);

#line 1500
        float3 _S370 = float3(_S368)  * _S369;

#line 1500
        float3 _S371 = vertexNormal_0(kernelContext_45->indices_0[_S338] + vo_3, kernelContext_45);

#line 1500
        float3 _S372 = _S370 + float3(b1_1)  * _S371;

#line 1500
        float3 _S373 = vertexNormal_0(kernelContext_45->indices_0[_S341] + vo_3, kernelContext_45);

#line 1500
        float3 nsObj_1 = _S372 + float3(b2_1)  * _S373;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1502
            float3 _S374 = transformNormal_0(_S335, nsObj_1, kernelContext_45);

            float3 ns_3 = normalize(_S374);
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
            n_11 = ns_2;

#line 1508
        }
        else
        {

#line 1508
            n_11 = - ns_2;

#line 1508
        }


        uint _S375 = inst_5 + 2U;

#line 1511
        uint mi_2 = kernelContext_45->instances_0[_S375] * 32U;
        float3 albedo_3 = float3(kernelContext_45->materials_0[mi_2], kernelContext_45->materials_0[mi_2 + 1U], kernelContext_45->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_45->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_45->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_45->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_45->materials_0[mi_2 + 13U]);
        float2 _S376 = float2(1.0f) ;
        float3 _S377 = float3(1.0f) ;

#line 1519
        float3 n_12;

#line 1519
        float3 n_13;

#line 1519
        float2 texRM_0;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1) > 0U)
        {
            float2 uv0_2 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[tri_3] + vo_3)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[tri_3] + vo_3) + 1U]);


            float2 _S378 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S338] + vo_3)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S338] + vo_3) + 1U]) - uv0_2;

#line 1525
            float2 _S379 = float2(kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S341] + vo_3)], kernelContext_45->uvs_0[2U * (kernelContext_45->indices_0[_S341] + vo_3) + 1U]) - uv0_2;

#line 1525
            float2 uv_2 = uv0_2 + float2(b1_1)  * _S378 + float2(b2_1)  * _S379;


            float _S380 = _S378.x;

#line 1528
            float _S381 = _S379.y;

#line 1528
            float _S382 = _S380 * _S381;

#line 1528
            float _S383 = _S378.y;

#line 1528
            float _S384 = _S379.x;

#line 1528
            float uvPerWorld_0 = sqrt(abs(_S382 - _S383 * _S384) / max(length(_S346), 9.99999968265522539e-21f));
            float _S385 = st_2->pathLen_0;

#line 1529
            float _S386 = pf_0(27U, kernelContext_45);

#line 1529
            float footprint_1 = _S385 * _S386 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1530
                float3 _S387 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_45);

#line 1530
                albedo_2 = albedo_3 * _S387;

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
                float3 _S388 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_45);

#line 1532
                texRM_0 = _S388.yz;

#line 1532
            }
            else
            {

#line 1532
                texRM_0 = _S376;

#line 1532
            }

            if(texEm_0 > 0U)
            {

#line 1534
                float3 _S389 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_45);

#line 1534
                texEmission_0 = _S389;

#line 1534
            }
            else
            {

#line 1534
                texEmission_0 = _S377;

#line 1534
            }

            if(texNm_1 > 0U)
            {

                float det_1 = _S382 - _S384 * _S383;

#line 1539
                float3 _S390 = float3(det_1) ;
                float3 dPdu_1 = (_S344 * float3(_S381)  - _S345 * float3(_S383) ) / _S390;
                float3 dPdv_1 = (_S345 * float3(_S380)  - _S344 * float3(_S384) ) / _S390;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1543
                    _S319 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1543
                }
                else
                {

#line 1543
                    _S319 = false;

#line 1543
                }

#line 1543
                if(_S319)
                {
                    float3 tg_3 = normalize(tg_2);
                    float3 bt_2 = cross(ns_2, tg_3);
                    if((dot(bt_2, dPdv_1)) > 0.0f)
                    {

#line 1547
                        n_12 = - bt_2;

#line 1547
                    }
                    else
                    {

#line 1547
                        n_12 = bt_2;

#line 1547
                    }

#line 1547
                    float3 _S391 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_45);

                    float3 nt_1 = _S391 * float3(2.0f)  - float3(1.0f) ;
                    uint _S392 = mi_2 + 14U;

#line 1550
                    float3 ns_4 = normalize(float3((nt_1.x * kernelContext_45->materials_0[_S392]))  * tg_3 + float3((nt_1.y * kernelContext_45->materials_0[_S392]))  * n_12 + float3(nt_1.z)  * ns_2);
                    if(outside_1)
                    {

#line 1551
                        n_13 = ns_4;

#line 1551
                    }
                    else
                    {

#line 1551
                        n_13 = - ns_4;

#line 1551
                    }

#line 1551
                    n_12 = n_13;

#line 1543
                }
                else
                {

#line 1543
                    n_12 = n_11;

#line 1543
                }

#line 1536
            }
            else
            {

#line 1536
                n_12 = n_11;

#line 1536
            }

#line 1520
        }
        else
        {

#line 1520
            n_12 = n_11;

#line 1520
            texEmission_0 = _S377;

#line 1520
            texRM_0 = _S376;

#line 1520
            albedo_2 = albedo_3;

#line 1520
        }

#line 1557
        float woN_0 = dot(n_12, wo_1);
        if(woN_0 < 0.05000000074505806f)
        {

#line 1558
            n_13 = normalize(n_12 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 1558
        }
        else
        {

#line 1558
            n_13 = n_12;

#line 1558
        }


        float3 _S393 = float3(kernelContext_45->materials_0[mi_2 + 3U], kernelContext_45->materials_0[mi_2 + 4U], kernelContext_45->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1563
            uint _S394 = emitMask_0(_S333, kernelContext_45);

#line 1563
            uint _S395 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_45);

#line 1563
            _S319 = (_S394 & _S395) == 0U;

#line 1563
        }
        else
        {

#line 1563
            _S319 = false;

#line 1563
        }

#line 1563
        float3 le_1;

#line 1563
        if(_S319)
        {

#line 1563
            le_1 = float3(0.0f) ;

#line 1563
        }
        else
        {

#line 1563
            le_1 = _S393;

#line 1563
        }

#line 1563
        bool _S396;

#line 1563
        bool _S397;

        if(any(le_1 > (float3(0.0f) )))
        {

            uint eb_0 = kernelContext_45->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1569
                _S396 = eb_0 != 0U;

#line 1569
            }
            else
            {

#line 1569
                _S396 = false;

#line 1569
            }

#line 1569
            if(_S396)
            {
                uint e_2 = (eb_0 - 1U + _S334) * 16U;
                float _S398 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1573
                    _S397 = _S366;

#line 1573
                }
                else
                {

#line 1573
                    _S397 = false;

#line 1573
                }

#line 1573
                if(_S397)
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
                float pl_1 = wB_0 * kernelContext_45->emitters_0[e_2 + 13U] * _S347 * _S347 / (kernelContext_45->emitters_0[e_2 + 12U] * _S398);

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
            float3 _S399 = thr_1 * le_1 * float3(wB_0) ;

#line 1576
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S399, kernelContext_45);
            if(_S366)
            {

#line 1577
                _S397 = st_2->gi_0;

#line 1577
            }
            else
            {

#line 1577
                _S397 = false;

#line 1577
            }

#line 1577
            if(_S397)
            {


                uint _S400 = restirScratch_0(pixel_8) + 18U;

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
                    float device* _S401 = kernelContext_45->restir_0+(_S400 + k_6);

#line 1583
                    *_S401 = *_S401 + _S399[k_6];

#line 1582
                    k_6 = k_6 + 1U;

#line 1582
                }

#line 1577
            }

#line 1565
        }

#line 1586
        float metallic_1 = kernelContext_45->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_45->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_45->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_45->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_45->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1591
            _S396 = transmission_2 > 0.0f;

#line 1591
        }
        else
        {

#line 1591
            _S396 = false;

#line 1591
        }

#line 1591
        float eta_2;

#line 1591
        float sss_0;

#line 1591
        float3 thr_2;

#line 1591
        if(_S396)
        {


            if(chan_2 < int(0))
            {
                float _S402 = Rng_next_0(&rng_6);

#line 1597
                int _S403 = min(int(_S402 * 3.0f), int(2));
                if(_S403 == int(0))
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
                if(_S403 == int(1))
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
                if(_S403 == int(2))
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
                chan_1 = _S403;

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
        if(_S366)
        {

#line 1604
            _S397 = st_2->gi_0;

#line 1604
        }
        else
        {

#line 1604
            _S397 = false;

#line 1604
        }

#line 1604
        bool _S404;

#line 1604
        if(_S397)
        {

#line 1604
            _S404 = transmission_2 > 0.0f;

#line 1604
        }
        else
        {

#line 1604
            _S404 = false;

#line 1604
        }

#line 1604
        if(_S404)
        {

#line 1605
            *(kernelContext_45->restir_0+(restirScratch_0(pixel_8) + 22U)) = (as_type<float>((0U)));

#line 1604
        }

        float _S405 = max(rough_1 * rough_1, 0.0010000000474974513f);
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
            sss_0 = kernelContext_45->materials_0[mi_2 + 24U];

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
            sssRad_1 = float3(kernelContext_45->materials_0[mi_2 + 25U], kernelContext_45->materials_0[mi_2 + 26U], kernelContext_45->materials_0[mi_2 + 27U]);

#line 1610
        }
        else
        {

#line 1610
            sssRad_1 = float3(0.0f) ;

#line 1610
        }
        float _S406 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1611
        bool _S407;
        if(sssCompiled_0)
        {

#line 1612
            _S407 = outside_1;

#line 1612
        }
        else
        {

#line 1612
            _S407 = false;

#line 1612
        }

#line 1612
        bool _S408;

#line 1612
        if(_S407)
        {

#line 1612
            _S408 = sss_0 > 0.0010000000474974513f;

#line 1612
        }
        else
        {

#line 1612
            _S408 = false;

#line 1612
        }

#line 1612
        bool _S409;

#line 1612
        if(_S408)
        {

#line 1612
            _S409 = _S406 > 9.9999997473787516e-06f;

#line 1612
        }
        else
        {

#line 1612
            _S409 = false;

#line 1612
        }

#line 1612
        bool _S410;

#line 1612
        if(_S409)
        {

#line 1612
            _S410 = metallic_1 < 0.99900001287460327f;

#line 1612
        }
        else
        {

#line 1612
            _S410 = false;

#line 1612
        }

#line 1612
        bool useRwSss_0;

#line 1612
        if(_S410)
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
        basis_0(n_13, &T_2, &B_2);
        float _S411 = max(dot(wo_1, n_13), 9.9999997473787516e-05f);

#line 1617
        float3 woL_6 = float3(dot(wo_1, T_2), dot(wo_1, B_2), _S411);
        float fSel_1 = fresnelDielectric_0(_S411, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_3 = _S405;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;


        (&surf_3)->tComp_0 = 1.0f;

#line 1629
        bool _S412;
        if(kernelContext_45->params_0[int(29)] != 0U)
        {

#line 1630
            _S412 = transmission_2 > 0.0f;

#line 1630
        }
        else
        {

#line 1630
            _S412 = false;

#line 1630
        }

#line 1630
        bool _S413;

#line 1630
        if(_S412)
        {

#line 1630
            _S413 = rough_1 > 0.0f;

#line 1630
        }
        else
        {

#line 1630
            _S413 = false;

#line 1630
        }

#line 1630
        if(_S413)
        {

#line 1630
            float _S414 = dielectricAlbedo_0(_S411, rough_1, wB_0, outside_1, kernelContext_45);
            (&surf_3)->tComp_0 = 1.0f / max(_S414, 0.10000000149011612f);

#line 1630
        }

#line 1630
        float _S415;


        if(outside_1)
        {

#line 1633
            _S415 = kernelContext_45->materials_0[mi_2 + 15U];

#line 1633
        }
        else
        {

#line 1633
            _S415 = 0.0f;

#line 1633
        }

#line 1633
        (&surf_3)->coat_0 = _S415;
        uint _S416 = mi_2 + 16U;

#line 1634
        (&surf_3)->coatAlpha_0 = max(kernelContext_45->materials_0[_S416] * kernelContext_45->materials_0[_S416], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S411, 1.5f);
        (&surf_3)->coatP_0 = _S415 * coatF_0;

#line 1636
        float3 _S417;
        if(outside_1)
        {

#line 1637
            _S417 = float3(kernelContext_45->materials_0[mi_2 + 18U], kernelContext_45->materials_0[mi_2 + 19U], kernelContext_45->materials_0[mi_2 + 20U]);

#line 1637
        }
        else
        {

#line 1637
            _S417 = float3(0.0f) ;

#line 1637
        }

#line 1637
        (&surf_3)->sheenColor_0 = _S417;
        float _S418 = max(_S417.x, max(_S417.y, _S417.z));
        float _S419 = max(kernelContext_45->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S419 * _S419;

#line 1640
        float _S420;
        if(_S418 > 0.0f)
        {

#line 1641
            float _S421 = sheenAlbedo_0(_S411, _S419, kernelContext_45);

#line 1641
            _S420 = _S418 * _S421;

#line 1641
        }
        else
        {

#line 1641
            _S420 = 0.0f;

#line 1641
        }

#line 1641
        (&surf_3)->sheenP_0 = _S420;

#line 1641
        bool _S422;

#line 1648
        if(sssCompiled_0)
        {

#line 1648
            _S422 = sssEff_0 > 0.0f;

#line 1648
        }
        else
        {

#line 1648
            _S422 = false;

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
        float3 p_10;

#line 1648
        float3 n_14;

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
        if(_S422)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S423 = Rng_next_0(&rng_6);

#line 1652
            if(_S423 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1654
                thread float3 ngExit_1;

#line 1654
                thread float3 nExit_1;

#line 1654
                thread float3 rwThr_1;

#line 1654
                bool _S424 = randomWalkSss_0(_S333, hit_1, ng_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_45);
                if(!_S424)
                {

#line 1655
                    alive_0 = false;

#line 1655
                    thr_1 = thr_2;
                    break;
                }


                float3 _S425 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S426 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1668
                (&surf_3)->albedo_1 = _S377;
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
                p_10 = _S425;

#line 1675
                n_14 = nExit_1;

#line 1675
                woL_7 = _S426;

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
                albedo_4 = _S377;

#line 1652
            }
            else
            {

#line 1680
                float _S427 = 1.0f - sssEff_0;
                float _S428 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1681
                metallic_2 = metallic_1;

#line 1681
                transmission_3 = transmission_2;

#line 1681
                p_10 = _S365;

#line 1681
                n_14 = n_13;

#line 1681
                woL_7 = woL_6;

#line 1681
                diffSurfaceShare_0 = _S427;

#line 1681
                neeSurfaceScale_0 = _S428;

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
            p_10 = _S365;

#line 1648
            n_14 = n_13;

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
        bool _S429;

#line 1687
        if(nrcCompiled_0)
        {

#line 1687
            _S429 = kernelContext_45->params_0[int(44)] != 0U;

#line 1687
        }
        else
        {

#line 1687
            _S429 = false;

#line 1687
        }

#line 1687
        bool _S430;

#line 1687
        if(_S429)
        {

#line 1687
            _S430 = _S366;

#line 1687
        }
        else
        {

#line 1687
            _S430 = false;

#line 1687
        }

#line 1687
        bool _S431;

#line 1687
        if(_S430)
        {

#line 1687
            _S431 = cls_4 == 0U;

#line 1687
        }
        else
        {

#line 1687
            _S431 = false;

#line 1687
        }

#line 1687
        bool _S432;

#line 1687
        if(_S431)
        {

#line 1687
            _S432 = !st_2->gi_0;

#line 1687
        }
        else
        {

#line 1687
            _S432 = false;

#line 1687
        }

#line 1687
        bool _S433;

#line 1687
        if(_S432)
        {

#line 1687
            bool _S434 = nrcFallback_0(pixel_8, kernelContext_45);

#line 1687
            _S433 = !_S434;

#line 1687
        }
        else
        {

#line 1687
            _S433 = false;

#line 1687
        }

#line 1687
        bool _S435;
        if(_S433)
        {

#line 1688
            _S435 = metallic_2 == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S435 = false;

#line 1688
        }

#line 1688
        bool _S436;

#line 1688
        if(_S435)
        {

#line 1688
            _S436 = transmission_3 == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S436 = false;

#line 1688
        }

#line 1688
        bool _S437;

#line 1688
        if(_S436)
        {

#line 1688
            _S437 = ((&surf_3)->coat_0) == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S437 = false;

#line 1688
        }

#line 1688
        bool _S438;

#line 1688
        if(_S437)
        {

#line 1688
            _S438 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1688
        }
        else
        {

#line 1688
            _S438 = false;

#line 1688
        }

#line 1688
        bool nrcCut_0;

#line 1688
        if(_S438)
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
            if(k_6 < _S330)
            {
            }
            else
            {

#line 1692
                break;
            }
            uint o_7 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_45->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_45->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_45->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_45->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 1699
                if(_S329)
                {

#line 1699
                    _S322 = depth_4 == 0U;

#line 1699
                }
                else
                {

#line 1699
                    _S322 = false;

#line 1699
                }

#line 1699
                _S322 = !_S322;

#line 1699
            }
            else
            {

#line 1699
                _S322 = false;

#line 1699
            }

#line 1699
            if(_S322)
            {

#line 1700
                k_6 = k_6 + 1U;

#line 1692
                continue;
            }

#line 1702
            uint _S439 = kernelContext_45->lights_0[o_7 + 14U];

#line 1702
            uint _S440 = recvMask_0(_S333, kernelContext_45);

#line 1702
            if((_S439 & _S440) == 0U)
            {

#line 1703
                k_6 = k_6 + 1U;

#line 1692
                continue;
            }

#line 1707
            if(kernelContext_45->lights_0[o_7] == 1U)
            {

#line 1707
                _S323 = true;

#line 1707
            }
            else
            {

#line 1707
                _S323 = virt_0;

#line 1707
            }

#line 1707
            if(_S323)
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
                float3 toL_1 = vec_0 - p_10;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S441 = o_7 + 15U;

#line 1720
                if(kernelContext_45->lights_0[_S441] != 0U)
                {

#line 1720
                    float _S442 = iesFactor_0(kernelContext_45->lights_0[_S441] - 1U, - wi_7, kernelContext_45);

#line 1720
                    wi_6 = li_1 * float3(_S442) ;

#line 1720
                }
                else
                {

#line 1720
                    wi_6 = li_1;

#line 1720
                }

                if(kernelContext_45->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_45->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_45->lights_0[o_7 + 10U])))), - wi_7) * (as_type<float>((kernelContext_45->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_45->lights_0[o_7 + 12U]))));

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
            float c_12 = dot(n_14, wi_6);
            if(c_12 > 0.0f)
            {

#line 1730
                bool _S443 = occluded_0(p_10, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_45);


                if(_S329)
                {

#line 1733
                    track_0 = depth_4 == 0U;

#line 1733
                }
                else
                {

#line 1733
                    track_0 = false;

#line 1733
                }
                bool _S444 = !_S443;

#line 1734
                if(_S444)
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
                    float3 _S445 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1736
                    thread Surface_0 _S446 = surf_3;

#line 1736
                    Lobes_0 _S447 = evalLobes_0(&_S446, woL_7, _S445, kernelContext_45);

#line 1736
                    thread Lobes_0 l_3 = _S447;
                    float3 _S448 = (&l_3)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1737
                    (&l_3)->diffuse_0 = _S448;
                    float3 cd_1 = thr_4 * _S448 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_1 = thr_4 * (&l_3)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S444)
                    {

#line 1740
                        _S324 = !virt_0;

#line 1740
                    }
                    else
                    {

#line 1740
                        _S324 = false;

#line 1740
                    }

#line 1740
                    if(_S324)
                    {

#line 1740
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_1 + cs_1, cd_1, cs_1, kernelContext_45);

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
                        if(_S443)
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
                        uint _S449 = kernelContext_45->lights_0[o_7 + 13U];

#line 1747
                        float3 _S450 = float3(c_12) ;

#line 1747
                        float3 _S451 = cd_1 / _S450;

#line 1747
                        float3 _S452 = cs_1 / _S450;

#line 1747
                        if(_S443)
                        {

#line 1747
                            _S320 = 0.0f;

#line 1747
                        }
                        else
                        {

#line 1747
                            _S320 = 1.0f;

#line 1747
                        }

#line 1747
                        if(_S443)
                        {

#line 1747
                            _S321 = 0.0f;

#line 1747
                        }
                        else
                        {

#line 1747
                            _S321 = c_12;

#line 1747
                        }

#line 1747
                        addSlot_0(pixel_8, _S449, _S451, _S452, wi_6, _S320, _S321, kernelContext_45);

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
        uint _S453 = _S333 + 1U;

#line 1756
        uint objMat_4 = packObjMat_0(_S453, kernelContext_45->instances_0[_S375] + 1U);

#line 1756
        float _S454 = pf_0(11U, kernelContext_45);

#line 1756
        float _S455 = pf_0(15U, kernelContext_45);

#line 1756
        float _S456 = pf_0(19U, kernelContext_45);
        float3 camOrg_0 = float3(_S454, _S455, _S456);

#line 1757
        float _S457 = pf_0(10U, kernelContext_45);

#line 1757
        float _S458 = pf_0(14U, kernelContext_45);

#line 1757
        float _S459 = pf_0(18U, kernelContext_45);

        float _S460 = max(dot(p_10 - camOrg_0, - float3(_S457, _S458, _S459)), 0.0f);
        if(restirCompiled_0)
        {

#line 1760
            _S322 = depth_4 == 0U;

#line 1760
        }
        else
        {

#line 1760
            _S322 = false;

#line 1760
        }

#line 1760
        if(_S322)
        {

#line 1760
            _S323 = kernelContext_45->params_0[int(36)] != 0U;

#line 1760
        }
        else
        {

#line 1760
            _S323 = false;

#line 1760
        }

#line 1760
        bool _S461;

#line 1760
        bool suits_0;

#line 1760
        bool ok_0;

#line 1760
        bool reDI_0;

#line 1760
        bool reGI_0;

#line 1760
        if(_S323)
        {

#line 1760
            float _S462 = pf_0(3U, kernelContext_45);

            if(_S462 == 0.0f)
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
                _S324 = sssEff_0 <= 0.0099999997764825821f;

#line 1762
            }
            else
            {

#line 1762
                _S324 = false;

#line 1762
            }

#line 1762
            if(_S324)
            {

#line 1762
                _S461 = ((&surf_3)->alpha_3) >= 0.15000000596046448f;

#line 1762
            }
            else
            {

#line 1762
                _S461 = false;

#line 1762
            }
            if(_S461)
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
                ok_0 = (kernelContext_45->params_0[int(36)] & 1U) != 0U;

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
                track_0 = (kernelContext_45->params_0[int(36)] & 2U) != 0U;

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
                reGI_0 = !_S329;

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
                restirGbuffer_0(pixel_8, p_10, n_14, _S460, (&surf_3)->alpha_3, objMat_4, kernelContext_45);


                if(reGI_0)
                {

#line 1772
                    thread Surface_0 _S463 = surf_3;

#line 1772
                    restirGIPrepare_0(pixel_8, objMat_4, p_10, n_14, _S460, &_S463, T_2, B_2, woL_7, &rng_6, kernelContext_45);

#line 1772
                }

#line 1769
            }
            else
            {

#line 1769
                restirClear_0(pixel_8, kernelContext_45);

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
            uint _S464 = recvMask_0(_S333, kernelContext_45);

#line 1778
            thread Surface_0 _S465 = surf_3;

#line 1778
            RestirPick_0 _S466 = restirDI_0(pixel_8, _S464, objMat_4, p_10, n_14, _S460, &_S465, T_2, B_2, woL_7, &rng_6, kernelContext_45);


            if(_S466.valid_0)
            {


                uint _S467 = _S466.e_1 - 1U;

#line 1785
                uint _S468 = recvMask_0(_S333, kernelContext_45);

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
                bool _S469 = restirLight_0(_S467, _S468, _S466.x_6, p_10, n_14, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_45);


                bool _S470 = !_S466.occ_0;

#line 1787
                if(_S470)
                {

#line 1787
                    chooseEnv_0 = true;

#line 1787
                }
                else
                {

#line 1787
                    chooseEnv_0 = _S329;

#line 1787
                }

#line 1787
                if(chooseEnv_0)
                {
                    float3 wiL_6 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 1789
                    thread Surface_0 _S471 = surf_3;

#line 1789
                    float _S472 = restirMis_0(&_S471, woL_7, wiL_6, plsa_5);

#line 1789
                    thread Surface_0 _S473 = surf_3;

#line 1789
                    Lobes_0 _S474 = evalLobes_0(&_S473, woL_7, wiL_6, kernelContext_45);

#line 1789
                    float3 _S475 = float3((_S472 * _S466.W_0)) ;


                    float3 cd_2 = thr_4 * _S474.diffuse_0 * g_4 * _S475;
                    float3 cs_2 = thr_4 * _S474.specular_1 * g_4 * _S475;
                    if(_S470)
                    {

#line 1794
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_2 + cs_2, cd_2, cs_2, kernelContext_45);

#line 1794
                    }

                    if(_S329)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S466.occ_0)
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
                        float3 _S476 = cd_2 / float3(cosi_5) ;

#line 1801
                        float3 _S477 = cs_2 / float3(cosi_5) ;

#line 1801
                        float3 _S478 = wi_8;

#line 1801
                        if(_S466.occ_0)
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
                        if(_S466.occ_0)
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
                        addSlot_0(pixel_8, 3U, _S476, _S477, _S478, vv_0, us_0, kernelContext_45);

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
            _S324 = !chooseEnv_0;

#line 1811
        }
        else
        {

#line 1811
            _S324 = false;

#line 1811
        }

#line 1811
        if(_S324)
        {

#line 1811
            _S461 = !reDI_0;

#line 1811
        }
        else
        {

#line 1811
            _S461 = false;

#line 1811
        }

#line 1811
        if(_S461)
        {
            float ue_1 = Rng_next_0(&rng_6);
            float ua_1 = Rng_next_0(&rng_6);
            float ub_1 = Rng_next_0(&rng_6);

            uint e_3 = sampleAlias_0(kernelContext_45->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_8 = float3(kernelContext_45->emitters_0[e_3], kernelContext_45->emitters_0[e_3 + 1U], kernelContext_45->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_45->emitters_0[e_3 + 3U], kernelContext_45->emitters_0[e_3 + 4U], kernelContext_45->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_45->emitters_0[e_3 + 6U], kernelContext_45->emitters_0[e_3 + 7U], kernelContext_45->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(ua_1);

            float3 toL_2 = a_8 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_10;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_8, c_13 - a_8)), wi_9));
            float cosi_6 = dot(n_14, wi_9);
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
                uint _S479 = (as_type<uint>((kernelContext_45->emitters_0[e_3 + 14U])));

#line 1829
                uint _S480 = recvMask_0(_S333, kernelContext_45);

#line 1829
                ok_0 = (_S479 & _S480) != 0U;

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
                bool _S481 = occluded_0(p_10, wi_9, dist_7 * 0.99900001287460327f, kernelContext_45);


                if(_S329)
                {

#line 1832
                    track_0 = depth_4 == 0U;

#line 1832
                }
                else
                {

#line 1832
                    track_0 = false;

#line 1832
                }
                bool _S482 = !_S481;

#line 1833
                if(_S482)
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
                    float pl_2 = (1.0f - wDist_0) * kernelContext_45->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_45->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 1836
                    thread Surface_0 _S483 = surf_3;

#line 1836
                    float _S484 = reflectivePdf_0(&_S483, woL_7, wiL_7);

                    if(nrcCut_0)
                    {

#line 1838
                        vv_0 = 1.0f;

#line 1838
                    }
                    else
                    {

#line 1838
                        float _S485 = pl_2 * pl_2;

#line 1838
                        vv_0 = _S485 / (_S485 + _S484 * _S484);

#line 1838
                    }
                    float3 le_2 = float3(kernelContext_45->emitters_0[e_3 + 9U], kernelContext_45->emitters_0[e_3 + 10U], kernelContext_45->emitters_0[e_3 + 11U]);

#line 1839
                    thread Surface_0 _S486 = surf_3;

#line 1839
                    Lobes_0 _S487 = evalLobes_0(&_S486, woL_7, wiL_7, kernelContext_45);
                    thread Lobes_0 l_4 = _S487;
                    float3 _S488 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1841
                    (&l_4)->diffuse_0 = _S488;

#line 1841
                    float3 _S489 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S488 * le_2 / _S489 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_3 = thr_4 * (&l_4)->specular_1 * le_2 / _S489 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S482)
                    {

#line 1844
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_3 + cs_3, cd_3, cs_3, kernelContext_45);

#line 1844
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S481)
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
                        float3 _S490 = float3(cosi_6) ;
                        float3 _S491 = cd_3 / _S490;

#line 1851
                        float3 _S492 = cs_3 / _S490;

#line 1851
                        if(_S481)
                        {

#line 1851
                            _S320 = 0.0f;

#line 1851
                        }
                        else
                        {

#line 1851
                            _S320 = 1.0f;

#line 1851
                        }

#line 1851
                        if(_S481)
                        {

#line 1851
                            _S321 = 0.0f;

#line 1851
                        }
                        else
                        {

#line 1851
                            _S321 = cosi_6;

#line 1851
                        }

#line 1851
                        addSlot_0(pixel_8, 3U, _S491, _S492, wi_9, _S320, _S321, kernelContext_45);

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
            float3 _S493 = envSample_0(e1_1, e2_1, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_45);

            float cosi_7 = dot(n_14, _S493);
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
                bool _S494 = occluded_0(p_10, _S493, 1.00000001504746622e+30f, kernelContext_45);


                if(_S329)
                {

#line 1870
                    track_0 = depth_4 == 0U;

#line 1870
                }
                else
                {

#line 1870
                    track_0 = false;

#line 1870
                }
                bool _S495 = !_S494;

#line 1871
                if(_S495)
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
                    float3 wiL_8 = float3(dot(_S493, T_2), dot(_S493, B_2), cosi_7);

#line 1874
                    thread Surface_0 _S496 = surf_3;

#line 1874
                    float _S497 = reflectivePdf_0(&_S496, woL_7, wiL_8);

                    if(nrcCut_0)
                    {

#line 1876
                        vv_0 = 1.0f;

#line 1876
                    }
                    else
                    {

#line 1876
                        float _S498 = pl_3 * pl_3;

#line 1876
                        vv_0 = _S498 / (_S498 + _S497 * _S497);

#line 1876
                    }

#line 1876
                    thread Surface_0 _S499 = surf_3;

#line 1876
                    Lobes_0 _S500 = evalLobes_0(&_S499, woL_7, wiL_8, kernelContext_45);
                    thread Lobes_0 l_5 = _S500;
                    float3 _S501 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1878
                    (&l_5)->diffuse_0 = _S501;

#line 1878
                    float3 _S502 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S501 * leE_0 / _S502 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * leE_0 / _S502 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S495)
                    {

#line 1881
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_4 + cs_4, cd_4, cs_4, kernelContext_45);

#line 1881
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S494)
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
                        if(kernelContext_45->params_0[int(41)] == 0U)
                        {

#line 1888
                            float3 _S503 = float3(cosi_7) ;
                            float3 _S504 = cd_4 / _S503;

#line 1889
                            float3 _S505 = cs_4 / _S503;

#line 1889
                            if(_S494)
                            {

#line 1889
                                _S320 = 0.0f;

#line 1889
                            }
                            else
                            {

#line 1889
                                _S320 = 1.0f;

#line 1889
                            }

#line 1889
                            if(_S494)
                            {

#line 1889
                                _S321 = 0.0f;

#line 1889
                            }
                            else
                            {

#line 1889
                                _S321 = cosi_7;

#line 1889
                            }

#line 1889
                            addSlot_0(pixel_8, 3U, _S504, _S505, _S493, _S320, _S321, kernelContext_45);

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

            float3 _S506 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 1898
            float3 _S507 = nrcQuery_0(p_10, n_14, kernelContext_45);

#line 1898
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S506 * _S507, kernelContext_45);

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
            float _S508 = pBase_0 * (1.0f - metallic_2);

#line 1922
            float pTrans_0 = _S508 * transmission_3;
            float pSpec_0 = _S508 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_7 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_0 = dot(woL_7, h_7);
                float3 wiL_9 = float3((2.0f * woh_0))  * h_7 - woL_7;
                float _S509 = wiL_9.z;
                float3 _S510 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S509, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1931
                ok_0 = _S509 > 0.0f;

#line 1931
                lobeCls_0 = 1U;

#line 1931
                track_0 = false;

#line 1931
                wi_6 = wiL_9;

#line 1931
                li_0 = _S510;

#line 1925
            }
            else
            {

#line 1933
                float _S511 = pCoat_0 + pSheen_0;

#line 1933
                if(uLobe_0 < _S511)
                {
                    float3 wiL_10 = cosineLocal_0(u1_3, u2_3);

                    float _S512 = wiL_10.z;

#line 1937
                    float3 _S513 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S512, normalize(woL_7 + wiL_10).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S512 * (&surf_3)->sheenP_0)) ;

#line 1937
                    ok_0 = true;

#line 1937
                    lobeCls_0 = 1U;

#line 1937
                    track_0 = false;

#line 1937
                    wi_6 = wiL_10;

#line 1937
                    li_0 = _S513;

#line 1933
                }
                else
                {



                    float _S514 = _S511 + pMetal_0;

#line 1939
                    if(uLobe_0 < _S514)
                    {
                        float3 h_8 = sampleVndf_0(woL_7, _S405, u1_3, u2_3);
                        float woh_1 = dot(woL_7, h_8);
                        float3 wiL_11 = float3((2.0f * woh_1))  * h_8 - woL_7;
                        float _S515 = wiL_11.z;

#line 1944
                        bool _S516 = _S515 > 0.0f;
                        float3 _S517 = schlick_0(albedo_4, woh_1);

#line 1945
                        float _S518 = woL_7.z;

#line 1945
                        thread Surface_0 _S519 = surf_3;

#line 1945
                        float3 _S520 = multiscatterFactor_0(&_S519, _S518, kernelContext_45);

#line 1945
                        float3 _S521 = _S517 * _S520 * float3(G1_0(max(_S515, 0.0f), _S405)) ;

#line 1945
                        ok_0 = _S516;

#line 1945
                        lobeCls_0 = 1U;

#line 1945
                        track_0 = false;

#line 1945
                        wi_6 = wiL_11;

#line 1945
                        li_0 = _S521;

#line 1939
                    }
                    else
                    {

#line 1947
                        float _S522 = _S514 + pTrans_0;

#line 1947
                        if(uLobe_0 < _S522)
                        {
                            float3 h_9 = sampleVndf_0(woL_7, _S405, u1_3, u2_3);
                            float woh_2 = dot(woL_7, h_9);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_12 = float3((2.0f * woh_2))  * h_9 - woL_7;
                                float _S523 = wiL_12.z;
                                float3 _S524 = float3((G1_0(max(_S523, 0.0f), _S405) * (&surf_3)->tComp_0)) ;

#line 1955
                                ok_0 = _S523 > 0.0f;

#line 1955
                                lobeCls_0 = 1U;

#line 1955
                                track_0 = false;

#line 1955
                                wi_6 = wiL_12;

#line 1955
                                li_0 = _S524;

#line 1951
                            }
                            else
                            {

#line 1959
                                float r_8 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 1960
                                float3 _S525 = float3(r_8) ;
                                float3 wiL_13 = - woL_7 * _S525 + float3((r_8 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_9;
                                float _S526 = wiL_13.z;

#line 1962
                                if(_S526 < 0.0f)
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


                                float3 _S527 = albedo_4 * float3(G1_0(max(- _S526, 0.0f), _S405))  * _S525 * _S525 * float3((&surf_3)->tComp_0) ;

#line 1965
                                lobeCls_0 = 2U;

#line 1965
                                track_0 = true;

#line 1965
                                wi_6 = wiL_13;

#line 1965
                                li_0 = _S527;

#line 1951
                            }

#line 1947
                        }
                        else
                        {

#line 1968
                            if(uLobe_0 < (_S522 + pSpec_0))
                            {
                                float3 h_10 = sampleVndf_0(woL_7, _S405, u1_3, u2_3);
                                float woh_3 = dot(woL_7, h_10);
                                float3 wiL_14 = float3((2.0f * woh_3))  * h_10 - woL_7;
                                float _S528 = wiL_14.z;
                                float3 _S529 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1_0(max(_S528, 0.0f), _S405))) ;

#line 1974
                                ok_0 = _S528 > 0.0f;

#line 1974
                                lobeCls_0 = 1U;

#line 1974
                                wi_6 = wiL_14;

#line 1974
                                li_0 = _S529;

#line 1968
                            }
                            else
                            {

#line 1978
                                float3 _S530 = cosineLocal_0(u1_3, u2_3);

#line 1978
                                ok_0 = true;

#line 1978
                                lobeCls_0 = 0U;

#line 1978
                                wi_6 = _S530;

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
                float _S531 = Rng_next_0(&rng_6);

#line 1985
                vv_0 = _S531;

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
                float _S532 = Rng_next_0(&rng_6);

#line 1986
                us_0 = _S532;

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
                float3 h_11 = sampleVndf_0(woL_7, (&surf_3)->coatAlpha_0, u1_3, u2_3);
                float woh_4 = dot(woL_7, h_11);
                float3 wiL_15 = float3((2.0f * woh_4))  * h_11 - woL_7;
                float _S533 = wiL_15.z;
                float3 _S534 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S533, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 1993
                ok_0 = _S533 > 0.0f;

#line 1993
                lobeCls_0 = 1U;

#line 1993
                track_0 = false;

#line 1993
                wi_6 = wiL_15;

#line 1993
                li_0 = _S534;

#line 1987
            }
            else
            {

#line 1995
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_16 = cosineLocal_0(u1_3, u2_3);

                    float _S535 = wiL_16.z;

#line 2000
                    float3 _S536 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_7.z, _S535, normalize(woL_7 + wiL_16).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S535 * (&surf_3)->sheenP_0)) ;

#line 2000
                    ok_0 = true;

#line 2000
                    lobeCls_0 = 1U;

#line 2000
                    track_0 = false;

#line 2000
                    wi_6 = wiL_16;

#line 2000
                    li_0 = _S536;

#line 1995
                }
                else
                {

#line 2002
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_12 = sampleVndf_0(woL_7, _S405, u1_3, u2_3);
                        float woh_5 = dot(woL_7, h_12);
                        float3 wiL_17 = float3((2.0f * woh_5))  * h_12 - woL_7;
                        float _S537 = wiL_17.z;

#line 2007
                        bool _S538 = _S537 > 0.0f;
                        float3 _S539 = schlick_0(albedo_4, woh_5);

#line 2008
                        float _S540 = woL_7.z;

#line 2008
                        thread Surface_0 _S541 = surf_3;

#line 2008
                        float3 _S542 = multiscatterFactor_0(&_S541, _S540, kernelContext_45);

#line 2008
                        float3 _S543 = _S539 * _S542 * float3(G1_0(max(_S537, 0.0f), _S405)) ;

#line 2008
                        ok_0 = _S538;

#line 2008
                        lobeCls_0 = 1U;

#line 2008
                        track_0 = false;

#line 2008
                        wi_6 = wiL_17;

#line 2008
                        li_0 = _S543;

#line 2002
                    }
                    else
                    {

#line 2010
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_13 = sampleVndf_0(woL_7, _S405, u1_3, u2_3);
                            float woh_6 = dot(woL_7, h_13);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_18 = float3((2.0f * woh_6))  * h_13 - woL_7;
                                float _S544 = wiL_18.z;
                                float3 _S545 = float3((G1_0(max(_S544, 0.0f), _S405) * (&surf_3)->tComp_0)) ;

#line 2018
                                ok_0 = _S544 > 0.0f;

#line 2018
                                lobeCls_0 = 1U;

#line 2018
                                track_0 = false;

#line 2018
                                wi_6 = wiL_18;

#line 2018
                                li_0 = _S545;

#line 2014
                            }
                            else
                            {

#line 2022
                                float r_9 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2023
                                float3 _S546 = float3(r_9) ;
                                float3 wiL_19 = - woL_7 * _S546 + float3((r_9 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_13;
                                float _S547 = wiL_19.z;

#line 2025
                                if(_S547 < 0.0f)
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



                                float3 _S548 = albedo_4 * float3(G1_0(max(- _S547, 0.0f), _S405))  * _S546 * _S546 * float3((&surf_3)->tComp_0) ;

#line 2029
                                lobeCls_0 = 2U;

#line 2029
                                track_0 = true;

#line 2029
                                wi_6 = wiL_19;

#line 2029
                                li_0 = _S548;

#line 2014
                            }

#line 2010
                        }
                        else
                        {

#line 2032
                            if(u3_1 < fSel_2)
                            {
                                float3 h_14 = sampleVndf_0(woL_7, _S405, u1_3, u2_3);
                                float woh_7 = dot(woL_7, h_14);
                                float3 wiL_20 = float3((2.0f * woh_7))  * h_14 - woL_7;
                                float _S549 = wiL_20.z;
                                float3 _S550 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1_0(max(_S549, 0.0f), _S405))) ;

#line 2038
                                ok_0 = _S549 > 0.0f;

#line 2038
                                lobeCls_0 = 1U;

#line 2038
                                wi_6 = wiL_20;

#line 2038
                                li_0 = _S550;

#line 2032
                            }
                            else
                            {

#line 2042
                                float3 _S551 = cosineLocal_0(u1_3, u2_3);

#line 2042
                                ok_0 = true;

#line 2042
                                lobeCls_0 = 0U;

#line 2042
                                wi_6 = _S551;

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
        if(depth_4 == 0U)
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
            thread Surface_0 _S552 = surf_3;

#line 2052
            float _S553 = reflectivePdf_0(&_S552, woL_7, wi_6);

#line 2052
            vv_0 = _S553;

#line 2052
        }

#line 2052
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S453;

        float3 dir_3 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_14);

        float side_0 = dot(dir_3, ng_1);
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
            dir_2 = dir_3;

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
        float3 _S554 = hit_2 + ng_1 * float3(us_0) ;
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_45->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S555 = Rng_next_0(&rng_6);

#line 2066
            if(_S555 > pr_1)
            {

#line 2066
                org_2 = _S554;

#line 2066
                dir_2 = dir_3;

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
        uint _S556 = once_0 + 1U;

#line 1361
        cls_4 = cls_5;

#line 1361
        dir_2 = dir_3;

#line 1361
        org_2 = _S554;

#line 1361
        chan_2 = chan_1;

#line 1361
        once_0 = _S556;

#line 1361
    }

#line 2071
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 2077
        _S319 = st_2->gi_0;

#line 2077
    }
    else
    {

#line 2077
        _S319 = false;

#line 2077
    }

#line 2077
    if(_S319)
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
            *(kernelContext_45->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_45->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2081
            k_6 = k_6 + 1U;

#line 2081
        }

#line 2086
        *(kernelContext_45->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2077
    }

#line 2088
    return alive_0;
}


#line 2112
float3 giFinish_0(float3 pathTotal_0, uint pixel_9, KernelContext_0 thread* kernelContext_46)
{
    uint co_3 = restirBase_0(pixel_9, kernelContext_46->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_9);
    float wsum_5 = *(kernelContext_46->restir_0+so_3);
    float m_1 = *(kernelContext_46->restir_0+(so_3 + 1U)) + 1.0f;
    float _S557 = *(kernelContext_46->restir_0+(so_3 + 2U));
    float3 _S558 = float3(*(kernelContext_46->restir_0+(so_3 + 3U)), *(kernelContext_46->restir_0+(so_3 + 4U)), *(kernelContext_46->restir_0+(so_3 + 5U)));
    float3 _S559 = float3(*(kernelContext_46->restir_0+(so_3 + 6U)), *(kernelContext_46->restir_0+(so_3 + 7U)), *(kernelContext_46->restir_0+(so_3 + 8U)));
    float3 _S560 = float3(*(kernelContext_46->restir_0+(so_3 + 9U)), *(kernelContext_46->restir_0+(so_3 + 10U)), *(kernelContext_46->restir_0+(so_3 + 11U)));
    float3 _S561 = float3(*(kernelContext_46->restir_0+(so_3 + 12U)), *(kernelContext_46->restir_0+(so_3 + 13U)), *(kernelContext_46->restir_0+(so_3 + 14U)));
    float _S562 = *(kernelContext_46->restir_0+(so_3 + 15U));

#line 2123
    float _S563 = *(kernelContext_46->restir_0+(so_3 + 16U));

#line 2123
    float _S564 = *(kernelContext_46->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_46->restir_0+(so_3 + 18U)), *(kernelContext_46->restir_0+(so_3 + 19U)), *(kernelContext_46->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_46->restir_0+(so_3 + 21U));

#line 2125
    bool own_0;
    if((as_type<uint>((*(kernelContext_46->restir_0+(so_3 + 22U))))) != 0U)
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
            (&r_10)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_46->params_0[int(6)] * 2246822507U + 4660U + kernelContext_46->params_0[int(43)] * 1759714724U)));
            float _S565 = Rng_next_0(&r_10);

#line 2139
            if((_S565 * wsum_7) < wOwn_0)
            {


                float3 _S566 = float3(*(kernelContext_46->restir_0+(co_3 + 16U)), *(kernelContext_46->restir_0+(co_3 + 17U)), *(kernelContext_46->restir_0+(co_3 + 18U)));
                float3 _S567 = float3(*(kernelContext_46->restir_0+(co_3 + 19U)), *(kernelContext_46->restir_0+(co_3 + 20U)), *(kernelContext_46->restir_0+(co_3 + 21U)));
                if(_S562 > 9.9999997473787516e-05f)
                {

#line 2145
                    pSel_2 = giTotal_0.x / _S562;

#line 2145
                }
                else
                {

#line 2145
                    pSel_2 = 0.0f;

#line 2145
                }

#line 2145
                if(_S563 > 9.9999997473787516e-05f)
                {

#line 2145
                    wsum_6 = giTotal_0.y / _S563;

#line 2145
                }
                else
                {

#line 2145
                    wsum_6 = 0.0f;

#line 2145
                }

#line 2145
                if(_S564 > 9.9999997473787516e-05f)
                {

#line 2145
                    W_1 = giTotal_0.z / _S564;

#line 2145
                }
                else
                {

#line 2145
                    W_1 = 0.0f;

#line 2145
                }

#line 2145
                float3 _S568 = float3(pSel_2, wsum_6, W_1);

#line 2145
                pSel_2 = pOwn_0;

#line 2145
                lSel_2 = _S568;

#line 2145
                cSel_2 = cOwn_0;

#line 2145
                xSel_2 = _S566;

#line 2145
                nSel_2 = _S567;

#line 2139
            }
            else
            {

#line 2139
                pSel_2 = _S557;

#line 2139
                lSel_2 = _S561;

#line 2139
                cSel_2 = _S558;

#line 2139
                xSel_2 = _S559;

#line 2139
                nSel_2 = _S560;

#line 2139
            }

#line 2139
            wsum_6 = wsum_7;

#line 2133
        }
        else
        {

#line 2133
            pSel_2 = _S557;

#line 2133
            lSel_2 = _S561;

#line 2133
            cSel_2 = _S558;

#line 2133
            xSel_2 = _S559;

#line 2133
            nSel_2 = _S560;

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
        pSel_2 = _S557;

#line 2150
        lSel_2 = _S561;

#line 2150
        cSel_2 = _S558;

#line 2150
        xSel_2 = _S559;

#line 2150
        nSel_2 = _S560;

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


        float3 _S569 = float3(0.0f) ;

#line 2160
        W_1 = 0.0f;

#line 2160
        lSel_2 = _S569;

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
        *(kernelContext_46->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_46->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_46->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2163
        k_9 = k_9 + 1U;

#line 2163
    }

#line 2169
    *(kernelContext_46->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_46->restir_0+(co_3 + 26U)) = m_1;
    float device* _S570 = kernelContext_46->restir_0+(co_3 + 27U);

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
    *_S570 = (as_type<float>((k_9)));
    return result_2;
}


void finishPath_0(const PathState_0 thread* st_3, uint pixel_10, KernelContext_0 thread* kernelContext_47)
{

#line 2176
    Parts_0 _S571 = st_3->parts_0;

#line 2176
    float _S572 = st_3->visLit_0;

#line 2176
    float _S573 = st_3->visTotal_0;

#line 2176
    float3 _S574 = (&st_3->parts_0)->total_0;

#line 2176
    float3 radiance_0;

#line 2182
    if(st_3->gi_0)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2187
            *(kernelContext_47->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2186
        }

#line 2186
        float3 _S575 = giFinish_0(_S574, pixel_10, kernelContext_47);

#line 2186
        radiance_0 = _S575;

#line 2182
    }
    else
    {

#line 2182
        radiance_0 = _S574;

#line 2182
    }

#line 2182
    bool _S576;

#line 2190
    if(any(isnan(radiance_0)))
    {

#line 2190
        _S576 = true;

#line 2190
    }
    else
    {

#line 2190
        _S576 = any(isinf(radiance_0));

#line 2190
    }

#line 2190
    Parts_0 parts_1;

#line 2190
    float visLit_1;

#line 2190
    float visTotal_1;

#line 2190
    if(_S576)
    {
        float3 _S577 = float3(0.0f) ;

#line 2192
        radiance_0 = _S577;

#line 2192
        (&parts_1)->total_0 = _S577;

#line 2192
        (&parts_1)->directDiffuse_0 = _S577;

#line 2192
        (&parts_1)->indirectDiffuse_0 = _S577;

#line 2192
        (&parts_1)->specular_0 = _S577;

#line 2192
        (&parts_1)->transmission_0 = _S577;

#line 2192
        (&parts_1)->emission_0 = _S577;

#line 2192
        visLit_1 = 0.0f;

#line 2192
        visTotal_1 = 0.0f;

#line 2190
    }
    else
    {

#line 2190
        parts_1 = _S571;

#line 2190
        visLit_1 = _S572;

#line 2190
        visTotal_1 = _S573;

#line 2190
    }

#line 2198
    uint o_8 = 3U * pixel_10;
    float device* _S578 = kernelContext_47->accum_0+o_8;

#line 2199
    *_S578 = *_S578 + radiance_0.x;
    uint _S579 = o_8 + 1U;

#line 2200
    float device* _S580 = kernelContext_47->accum_0+_S579;

#line 2200
    *_S580 = *_S580 + radiance_0.y;
    uint _S581 = o_8 + 2U;

#line 2201
    float device* _S582 = kernelContext_47->accum_0+_S581;

#line 2201
    *_S582 = *_S582 + radiance_0.z;
    if(kernelContext_47->params_0[int(32)] != 0U)
    {
        float l_6 = lum_0(radiance_0);
        float device* _S583 = kernelContext_47->pixelStats_0+o_8;

#line 2205
        *_S583 = *_S583 + 1.0f;
        float device* _S584 = kernelContext_47->pixelStats_0+_S579;

#line 2206
        *_S584 = *_S584 + l_6;
        float device* _S585 = kernelContext_47->pixelStats_0+_S581;

#line 2207
        *_S585 = *_S585 + l_6 * l_6;

#line 2202
    }

#line 2210
    if(kernelContext_47->params_0[int(28)] != 0U)
    {
        uint lo_1 = 65U * pixel_10;
        array<float3, int(5)> _S586 = { { parts_1.directDiffuse_0, parts_1.indirectDiffuse_0, parts_1.specular_0, parts_1.transmission_0, parts_1.emission_0 } };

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
            uint _S587 = lo_1 + 3U * k_10;

#line 2216
            float device* _S588 = kernelContext_47->lighting_0+_S587;

#line 2216
            *_S588 = *_S588 + _S586[k_10].x;
            float device* _S589 = kernelContext_47->lighting_0+(_S587 + 1U);

#line 2217
            *_S589 = *_S589 + _S586[k_10].y;
            float device* _S590 = kernelContext_47->lighting_0+(_S587 + 2U);

#line 2218
            *_S590 = *_S590 + _S586[k_10].z;

#line 2214
            k_10 = k_10 + 1U;

#line 2214
        }

#line 2220
        float device* _S591 = kernelContext_47->lighting_0+(lo_1 + 15U);

#line 2220
        *_S591 = *_S591 + visLit_1;
        float device* _S592 = kernelContext_47->lighting_0+(lo_1 + 16U);

#line 2221
        *_S592 = *_S592 + visTotal_1;

#line 2210
    }

#line 2223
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

    uint _S593 = tid_0.x;

#line 11
    bool _S594;

#line 11
    if(_S593 >= params_1[int(0)])
    {

#line 11
        _S594 = true;

#line 11
    }
    else
    {

#line 11
        _S594 = (tid_0.y) >= ((&kernelContext_48)->params_0)[int(1)];

#line 11
    }

#line 11
    if(_S594)
    {

#line 12
        return;
    }

#line 13
    uint _S595 = tid_0.y;

#line 13
    uint _S596 = _S595 * (&kernelContext_48)->params_0[int(0)] + _S593;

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
            bool _S597 = pixelActive_0(_S596, &kernelContext_48);

#line 16
            _S594 = !_S597;

#line 16
        }
        else
        {

#line 16
            _S594 = false;

#line 16
        }

#line 16
        if(_S594)
        {

#line 17
            return;
        }

#line 17
        PathState_0 _S598 = generatePathFor_0(_S593, _S595, (&kernelContext_48)->params_0[int(6)] + k_11, &kernelContext_48);
        thread PathState_0 st_4 = _S598;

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
            Hit_0 _S599 = traceClosest_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_48);

#line 19
            thread Hit_0 _S600 = _S599;

#line 19
            bool _S601 = shadePath_0(&st_4, &_S600, depth_5, _S596, &kernelContext_48);

            if(!_S601)
            {

#line 22
                break;
            }

#line 19
            depth_5 = depth_5 + 1U;

#line 19
        }

#line 19
        thread PathState_0 _S602 = st_4;

#line 19
        finishPath_0(&_S602, _S596, &kernelContext_48);

#line 14
        k_11 = k_11 + 1U;

#line 14
    }

#line 26
    return;
}

