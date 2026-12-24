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


#line 40 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* accum_0;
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
};


#line 124
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 124
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 2385
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 2385
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 2388
        return true;
    }

#line 2389
    uint _S2 = 3U * p_0;

#line 2389
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 2389
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2391
        return true;
    }

#line 2392
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2394
    float _S5 = pf_0(33U, kernelContext_1);

#line 2394
    return _S4 > (_S5 * max(mean_0, 0.05000000074505806f));
}


#line 83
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
    uint _S6 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S6].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S6].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}


#line 90
struct Rng_0
{
    uint state_0;
};


#line 93
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S7 = pcg_0(this_0->state_0);

#line 95
    this_0->state_0 = _S7;
    return float(_S7 >> 8U) * 5.9604644775390625e-08f;
}


#line 623
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 756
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


#line 787
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 795
    float _S8 = pf_0(2U, kernelContext_2);

    float _S9 = float(w_1);

#line 797
    float _S10 = float(h_0);

#line 797
    float aspect_0 = _S9 / _S10;
    float _S11 = 2.0f * (float(px_0) + qPix_0.x) / _S9 - 1.0f;

#line 798
    float _S12 = pf_0(39U, kernelContext_2);

#line 798
    float u_0 = (_S11 + _S12) * aspect_0 * _S8;
    float _S13 = 1.0f - 2.0f * (float(py_0) + qPix_0.y) / _S10;

#line 799
    float _S14 = pf_0(40U, kernelContext_2);

#line 799
    float v_1 = (_S13 + _S14) * _S8;
    float3 _S15 = float3(0.0f) ;

#line 800
    float _S16 = pf_0(3U, kernelContext_2);

#line 800
    float3 lens_0;

#line 800
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        float3 _S17 = float3(u_0, v_1, -1.0f);

#line 806
        float _S18 = pf_0(4U, kernelContext_2);
        float lensR_0 = _S16 * sqrt(qLens_0.x);
        float lensA_0 = 6.2831854820251465f * qLens_0.y;
        float3 lens_1 = float3(lensR_0 * cos(lensA_0), lensR_0 * sin(lensA_0), 0.0f);
        float3 _S19 = normalize(_S17 * float3(_S18)  - lens_1);

#line 810
        lens_0 = lens_1;

#line 810
        dc_0 = _S19;

#line 803
    }
    else
    {

#line 814
        float3 _S20 = normalize(float3(u_0, v_1, -1.0f));

#line 814
        lens_0 = _S15;

#line 814
        dc_0 = _S20;

#line 803
    }

#line 816
    thread PathState_0 s_1;

#line 816
    float _S21 = pf_0(98U, kernelContext_2);

    if(_S21 > 0.0f)
    {
        float _S22 = Rng_next_0(&rng_1);

#line 820
        float st_0 = _S22 * _S21;

#line 820
        float _S23 = pf_0(9U, kernelContext_2);

#line 820
        float _S24 = pf_0(13U, kernelContext_2);

#line 820
        float _S25 = pf_0(17U, kernelContext_2);

#line 827
        float3 _S26 = float3(_S23, _S24, _S25);

#line 827
        float _S27 = pf_0(87U, kernelContext_2);

#line 827
        float _S28 = pf_0(91U, kernelContext_2);

#line 827
        float _S29 = pf_0(95U, kernelContext_2);

        float3 _S30 = float3(st_0) ;

#line 826
        float3 cy_0 = mix(_S26, float3(_S27, _S28, _S29), _S30);

#line 826
        float _S31 = pf_0(10U, kernelContext_2);

#line 826
        float _S32 = pf_0(14U, kernelContext_2);

#line 826
        float _S33 = pf_0(18U, kernelContext_2);

#line 832
        float3 _S34 = float3(_S31, _S32, _S33);

#line 832
        float _S35 = pf_0(88U, kernelContext_2);

#line 832
        float _S36 = pf_0(92U, kernelContext_2);

#line 832
        float _S37 = pf_0(96U, kernelContext_2);

#line 831
        float3 cz_0 = mix(_S34, float3(_S35, _S36, _S37), _S30);

#line 831
        float _S38 = pf_0(11U, kernelContext_2);

#line 831
        float _S39 = pf_0(15U, kernelContext_2);

#line 831
        float _S40 = pf_0(19U, kernelContext_2);

#line 837
        float3 _S41 = float3(_S38, _S39, _S40);

#line 837
        float _S42 = pf_0(89U, kernelContext_2);

#line 837
        float _S43 = pf_0(93U, kernelContext_2);

#line 837
        float _S44 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S41, float3(_S42, _S43, _S44), _S30);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 818
    }
    else
    {

#line 818
        uint r_0 = 0U;

#line 849
        for(;;)
        {

#line 849
            if(r_0 < 3U)
            {
            }
            else
            {

#line 849
                break;
            }
            uint _S45 = 4U * r_0;

#line 851
            uint _S46 = 8U + _S45;

#line 851
            uint _S47 = 9U + _S45;

#line 851
            uint _S48 = 10U + _S45;

#line 851
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S46]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S47]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S48]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S45])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S46]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.z;

#line 849
            r_0 = r_0 + 1U;

#line 849
        }

#line 854
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 818
    }

#line 856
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

#line 867
    (&(&s_1)->parts_0)->total_0 = _S15;

#line 867
    (&(&s_1)->parts_0)->directDiffuse_0 = _S15;

#line 867
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S15;

#line 867
    (&(&s_1)->parts_0)->specular_0 = _S15;

#line 867
    (&(&s_1)->parts_0)->transmission_0 = _S15;

#line 867
    (&(&s_1)->parts_0)->emission_0 = _S15;

    return s_1;
}


#line 776
struct Hit_0
{
    bool hit_0;
    uint inst_0;
    uint prim_0;
    float t_0;
    float2 bary_0;
    bool hasBary_0;
};


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 872 "shaders/include/pt_core.slang"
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

#line 881
        bool _S49 = ((&q_0)->next());

#line 881
        if(_S49)
        {
        }
        else
        {

#line 881
            break;
        }

#line 881
    }
    thread Hit_0 h_1;
    uint _S50 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 883
    bool _S51 = _S50 == 1U;

#line 883
    (&h_1)->hit_0 = _S51;

#line 883
    uint _S52;
    if(_S51)
    {

#line 884
        uint _S53 = ((&q_0)->get_committed_instance_id());

#line 884
        _S52 = _S53;

#line 884
    }
    else
    {

#line 884
        _S52 = 0U;

#line 884
    }

#line 884
    (&h_1)->inst_0 = _S52;
    if((&h_1)->hit_0)
    {

#line 885
        uint _S54 = ((&q_0)->get_committed_primitive_id());

#line 885
        _S52 = _S54;

#line 885
    }
    else
    {

#line 885
        _S52 = 0U;

#line 885
    }

#line 885
    (&h_1)->prim_0 = _S52;

#line 885
    float _S55;
    if((&h_1)->hit_0)
    {

#line 886
        float _S56 = ((&q_0)->get_committed_distance());

#line 886
        _S55 = _S56;

#line 886
    }
    else
    {

#line 886
        _S55 = 0.0f;

#line 886
    }

#line 886
    (&h_1)->t_0 = _S55;

#line 886
    float2 _S57;
    if((&h_1)->hit_0)
    {

#line 887
        float2 _S58 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 887
        _S57 = _S58;

#line 887
    }
    else
    {

#line 887
        _S57 = float2(0.0f) ;

#line 887
    }

#line 887
    (&h_1)->bary_0 = _S57;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 66
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 58
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1115
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1115
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1502
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_4)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_4->params_0[int(6)] & 1U);
    float _S59 = (as_type<float>((0U)));

#line 1505
    *(kernelContext_4->restir_0+(co_0 + 14U)) = _S59;
    *(kernelContext_4->restir_0+(co_0 + 27U)) = _S59;
    return;
}


#line 126
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_5)
{
    float limit_0 = (as_type<float>((kernelContext_5->params_0[int(83)])));

#line 128
    bool _S60;
    if(depth_0 > 0U)
    {

#line 129
        _S60 = limit_0 > 0.0f;

#line 129
    }
    else
    {

#line 129
        _S60 = false;

#line 129
    }

#line 129
    float3 _S61;

#line 129
    if(_S60)
    {
        float _S62 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S62 > limit_0)
        {

#line 132
            _S61 = c_0 * float3((limit_0 / _S62)) ;

#line 132
        }
        else
        {

#line 132
            _S61 = c_0;

#line 132
        }

#line 129
    }
    else
    {

#line 129
        _S61 = c_0;

#line 129
    }

#line 135
    return _S61;
}


#line 662
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_1, float3 c_1)
{
    if(depth_1 == 0U)
    {

#line 665
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 664
    }
    else
    {

#line 666
        if(cls_1 == 0U)
        {

#line 667
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 666
        }
        else
        {

#line 668
            if(cls_1 == 1U)
            {

#line 669
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 668
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 668
            }

#line 666
        }

#line 664
    }

#line 672
    return;
}


#line 633
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_6)
{

#line 633
    float3 _S63 = clampIndirect_0(depth_2, c_2, kernelContext_6);


    this_2->total_0 = this_2->total_0 + _S63;
    if(lightingCompiled_0)
    {

#line 638
        Parts_file_0(this_2, depth_2, cls_2, _S63);

#line 637
    }

    return;
}


#line 367
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_7)
{
    uint w_2 = kernelContext_7->params_0[int(24)];
    uint h_2 = kernelContext_7->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 360
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_8)
{
    uint o_0 = 3U * (j_1 * kernelContext_8->params_0[int(24)] + i_2);
    return float3(kernelContext_8->envPixels_0[o_0], kernelContext_8->envPixels_0[o_0 + 1U], kernelContext_8->envPixels_0[o_0 + 2U]);
}


#line 300
float lum_0(float3 c_3)
{

#line 300
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 411
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint i_3;

#line 413
    thread uint j_2;

#line 413
    envCoords_0(d_1, &i_3, &j_2, kernelContext_9);

#line 413
    float3 _S64 = envTexel_0(i_3, j_2, kernelContext_9);

    float _S65 = lum_0(_S64);

#line 415
    float _S66 = pf_0(26U, kernelContext_9);

#line 415
    return _S65 * _S66;
}


#line 386
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_10)
{
    uint w_3 = kernelContext_10->params_0[int(24)];
    uint h_3 = kernelContext_10->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S67 = h_3 - 1U;

#line 393
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S67));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S68 = int(w_3);

#line 398
    int _S69 = i0_0 % _S68;

#line 398
    int _S70 = (_S69 + _S68) % _S68;

#line 398
    uint x0_0 = uint(_S70);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S67)));
    uint _S71 = min(y0_0 + 1U, _S67);

#line 401
    float3 _S72 = envTexel_0(x0_0, y0_0, kernelContext_10);

#line 401
    float3 _S73 = envTexel_0(x1_0, y0_0, kernelContext_10);

#line 401
    float3 _S74 = envTexel_0(x0_0, _S71, kernelContext_10);

#line 401
    float3 _S75 = envTexel_0(x1_0, _S71, kernelContext_10);

#line 406
    float3 _S76 = float3(tx_0) ;

#line 406
    return mix(mix(_S72, _S73, _S76), mix(_S74, _S75, _S76), float3(ty_0) );
}


#line 377
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_11)
{
    thread uint i_4;

#line 379
    thread uint j_3;

#line 379
    envCoords_0(d_3, &i_4, &j_3, kernelContext_11);

#line 379
    float3 _S77 = envTexel_0(i_4, j_3, kernelContext_11);

    return _S77;
}


#line 154
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 168
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_12)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_12->instances_0[base_0]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_12->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_12->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_12->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 152
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_13)
{

#line 152
    uint _S78 = 3U * v_3;

#line 152
    return float3(kernelContext_13->positions_0[_S78], kernelContext_13->positions_0[_S78 + 1U], kernelContext_13->positions_0[_S78 + 2U]);
}


#line 177
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_1)
{
    return float3(dot(xf_1->r0_0.xyz, p_1) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_1) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_1) + xf_1->r2_0.w);
}


#line 442
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_14)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_14->texInfo_0[ti_0 + 1U], kernelContext_14->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_14->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_14->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_14->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 698
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_15)
{
    uint _S79 = instIdx_0 * 16U;

#line 700
    uint mi_0 = kernelContext_15->instances_0[_S79 + 2U] * 36U;
    float op_0 = kernelContext_15->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_15->materials_0[mi_0 + 23U]);

#line 702
    bool _S80;
    if(tex_1 > 0U)
    {

#line 703
        _S80 = op_0 > 0.0f;

#line 703
    }
    else
    {

#line 703
        _S80 = false;

#line 703
    }

#line 703
    float op_1;

#line 703
    if(_S80)
    {
        uint tri_0 = kernelContext_15->instances_0[_S79 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_15->instances_0[_S79];
        float2 uv0_0 = float2(kernelContext_15->uvs_0[2U * (kernelContext_15->indices_0[tri_0] + vo_0)], kernelContext_15->uvs_0[2U * (kernelContext_15->indices_0[tri_0] + vo_0) + 1U]);
        uint _S81 = tri_0 + 1U;
        uint _S82 = tri_0 + 2U;

#line 709
        float3 _S83 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_15->uvs_0[2U * (kernelContext_15->indices_0[_S81] + vo_0)], kernelContext_15->uvs_0[2U * (kernelContext_15->indices_0[_S81] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_15->uvs_0[2U * (kernelContext_15->indices_0[_S82] + vo_0)], kernelContext_15->uvs_0[2U * (kernelContext_15->indices_0[_S82] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_15);

#line 709
        op_1 = op_0 * _S83.x;

#line 703
    }
    else
    {

#line 703
        op_1 = op_0;

#line 703
    }

#line 712
    return op_1;
}


#line 63
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 717
bool occluded_0(float3 o_1, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_16)
{
    bool _S84 = kernelContext_16->params_0[int(81)] == 0U;

#line 719
    uint layer_0 = 0U;

#line 719
    float3 _S85 = o_1;

#line 719
    float _S86 = tmax_0;
    for(;;)
    {

#line 720
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 720
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S85;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S86;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_16->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 729
            bool _S87 = ((&q_1)->next());

#line 729
            if(_S87)
            {
            }
            else
            {

#line 729
                break;
            }

#line 729
        }
        uint _S88 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 730
        if(_S88 != 1U)
        {

#line 731
            return false;
        }

#line 732
        if(_S84)
        {

#line 733
            return true;
        }

#line 734
        uint _S89 = ((&q_1)->get_committed_instance_id());

#line 734
        uint _S90 = ((&q_1)->get_committed_primitive_id());

#line 734
        float2 _S91 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 734
        float _S92 = opacityAt_0(_S89, _S90, _S91, kernelContext_16);
        if(_S92 >= 1.0f)
        {

#line 736
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S85.x))) * 73856093U) ^ ((as_type<uint>((_S85.y))) * 19349663U)) ^ ((as_type<uint>((_S85.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S92)
        {

#line 745
            return true;
        }

#line 746
        float _S93 = ((&q_1)->get_committed_distance());

#line 746
        float adv_0 = _S93 + 9.9999997473787516e-05f;
        float3 _S94 = _S85 + d_4 * float3(adv_0) ;
        float _S95 = _S86 - adv_0;
        if(_S95 <= 0.0f)
        {

#line 750
            return false;
        }

#line 720
        layer_0 = layer_0 + 1U;

#line 720
        _S85 = _S94;

#line 720
        _S86 = _S95;

#line 720
    }

#line 752
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_2, float3 ng_0, float rayT_0)
{

    return p_2 + ng_0 * float3(max(max(max(abs(p_2.x), abs(p_2.y)), max(abs(p_2.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1116 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_3)
{

#line 1116
    return pixel_3 * 80U + 56U;
}


#line 213
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_17)
{

#line 213
    uint _S96 = 3U * v_4;

#line 213
    return float3(kernelContext_17->vnormals_0[_S96], kernelContext_17->vnormals_0[_S96 + 1U], kernelContext_17->vnormals_0[_S96 + 2U]);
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
    float3 _S97 = xf_2->r1_0.xyz;

#line 187
    float3 _S98 = xf_2->r2_0.xyz;

#line 187
    float3 c0_1 = cross(_S97, _S98);
    float3 _S99 = xf_2->r0_0.xyz;

#line 188
    float s_2;

#line 188
    if((dot(_S99, c0_1)) < 0.0f)
    {

#line 188
        s_2 = -1.0f;

#line 188
    }
    else
    {

#line 188
        s_2 = 1.0f;

#line 188
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_2)  * c0_1;
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S98, _S99);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S99, _S97);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_1)
{
    return float3(dot(nx_1->c0_0, n_1), dot(nx_1->c1_0, n_1), dot(nx_1->c2_0, n_1));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_5, float3 n_2)
{
    float l_0 = dot(n_2, n_2);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S100 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S100), 0.0f))  * _S100;
}

float3 shadingPointOffset_0(float3 p_3, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S101 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S102 = float3(b1_0) ;

#line 20
    float3 _S103 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S101 * n0_0 + _S102 * n1_0 + _S103 * n2_0, ng_1)) < 0.0f)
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
    return p_3 + _S101 * terminatorLift_0(p_3 - p0_0, float3(s_3)  * n0_0) + _S102 * terminatorLift_0(p_3 - p1_0, float3(s_3)  * n1_0) + _S103 * terminatorLift_0(p_3 - p2_0, float3(s_3)  * n2_0);
}


#line 314 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_18)
{

#line 314
    return kernelContext_18->lights_0[kernelContext_18->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 313
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_19)
{

#line 313
    return kernelContext_19->lights_0[kernelContext_19->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
}


#line 269
void basis_0(float3 n_3, float3 thread* t_1, float3 thread* b_0)
{

#line 269
    float3 a_0;

    if((abs(n_3.x)) > 0.89999997615814209f)
    {

#line 271
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 271
    }
    else
    {

#line 271
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 271
    }
    float3 _S104 = normalize(cross(n_3, a_0));

#line 272
    *b_0 = _S104;
    *t_1 = cross(_S104, n_3);
    return;
}


#line 258
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 262
        return 1.0f;
    }

#line 263
    float cost_0 = sqrt(1.0f - s2_0);
    float _S105 = eta_0 * cost_0;

#line 264
    float rs_0 = (cosi_0 - _S105) / (cosi_0 + _S105);
    float _S106 = eta_0 * cosi_0;

#line 265
    float rp_0 = (_S106 - cost_0) / (_S106 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 311
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_20)
{

#line 311
    return (as_type<float>((kernelContext_20->lights_0[kernelContext_20->params_0[int(5)] * 16U + i_5])));
}


#line 482
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_21)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S107 = min(uint(x_1), 30U);
    uint _S108 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S107);
    float fy_1 = y_0 - float(_S108);
    uint _S109 = _S108 * 32U + _S107;

#line 490
    float _S110 = albedoAt_0(_S109, kernelContext_21);

#line 490
    float _S111 = albedoAt_0(_S109 + 1U, kernelContext_21);

#line 490
    float a_1 = mix(_S110, _S111, fx_1);
    uint _S112 = (_S108 + 1U) * 32U + _S107;

#line 491
    float _S113 = albedoAt_0(_S112, kernelContext_21);

#line 491
    float _S114 = albedoAt_0(_S112 + 1U, kernelContext_21);
    return mix(a_1, mix(_S113, _S114, fx_1), fy_1);
}


#line 509
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_22)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S115 = min(uint(x_2), 14U);
    uint _S116 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S117 = x_2 - float(_S115);
    float _S118 = y_1 - float(_S116);
    float fz_0 = z_0 - float(z0_0);

#line 519
    uint k_0;
    if(outside_0)
    {

#line 520
        k_0 = 0U;

#line 520
    }
    else
    {

#line 520
        k_0 = 9U;

#line 520
    }

#line 520
    uint _S119 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 521
    k_0 = 0U;
    for(;;)
    {

#line 522
        if(k_0 < 2U)
        {
        }
        else
        {

#line 522
            break;
        }

        uint _S120 = 1280U + (_S119 + ((z0_0 + k_0) * 16U + _S116) * 16U + _S115);

#line 525
        float _S121 = albedoAt_0(_S120, kernelContext_22);

#line 525
        float _S122 = albedoAt_0(_S120 + 1U, kernelContext_22);

#line 525
        float a_2 = mix(_S121, _S122, _S117);
        uint _S123 = _S120 + 16U;

#line 526
        float _S124 = albedoAt_0(_S123, kernelContext_22);

#line 526
        float _S125 = albedoAt_0(_S123 + 1U, kernelContext_22);
        c_4[k_0] = mix(a_2, mix(_S124, _S125, _S117), _S118);

#line 522
        k_0 = k_0 + 1U;

#line 522
    }

#line 529
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_1, KernelContext_0 thread* kernelContext_23)
{
    float x_3 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_1) * 15.0f;
    uint _S126 = min(uint(x_3), 14U);
    uint _S127 = min(uint(y_2), 14U);
    float fx_2 = x_3 - float(_S126);
    float fy_2 = y_2 - float(_S127);
    uint _S128 = 1024U + _S127 * 16U + _S126;

#line 541
    float _S129 = albedoAt_0(_S128, kernelContext_23);

#line 541
    float _S130 = albedoAt_0(_S128 + 1U, kernelContext_23);

#line 541
    float a_3 = mix(_S129, _S130, fx_2);
    uint _S131 = 1024U + (_S127 + 1U) * 16U + _S126;

#line 542
    float _S132 = albedoAt_0(_S131, kernelContext_23);

#line 542
    float _S133 = albedoAt_0(_S131 + 1U, kernelContext_23);
    return mix(a_3, mix(_S132, _S133, fx_2), fy_2);
}


#line 215
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_2 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_2 * cos(phi_0), r_2 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 201
float3 transformPoint_0(uint base_1, float3 p_4, KernelContext_0 thread* kernelContext_24)
{

#line 201
    InstXform_0 _S134 = loadInstXform_0(base_1, kernelContext_24);

#line 201
    thread InstXform_0 _S135 = _S134;

#line 201
    float3 _S136 = xformPoint_0(&_S135, p_4);

    return _S136;
}


#line 892
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_25)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_25->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_25->instances_0[inst_3];
    uint _S137 = inst_3 + 4U;

#line 897
    float3 _S138 = vertexPos_0(kernelContext_25->indices_0[tri_1] + vo_1, kernelContext_25);

#line 897
    float3 _S139 = transformPoint_0(_S137, _S138, kernelContext_25);

#line 897
    float3 _S140 = vertexPos_0(kernelContext_25->indices_0[tri_1 + 1U] + vo_1, kernelContext_25);

#line 897
    float3 _S141 = transformPoint_0(_S137, _S140, kernelContext_25);

#line 897
    float3 _S142 = vertexPos_0(kernelContext_25->indices_0[tri_1 + 2U] + vo_1, kernelContext_25);

#line 897
    float3 _S143 = transformPoint_0(_S137, _S142, kernelContext_25);


    float3 c_5 = cross(_S141 - _S139, _S143 - _S139);
    float l2_0 = dot(c_5, c_5);

#line 901
    float3 _S144;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 902
        _S144 = c_5 * float3(rsqrt(l2_0)) ;

#line 902
    }
    else
    {

#line 902
        _S144 = float3(0.0f, 1.0f, 0.0f);

#line 902
    }

#line 902
    return _S144;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_26)
{

#line 920
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 923
    uint hop_0 = 0U;

#line 923
    float walked_0 = 0.0f;
    for(;;)
    {

#line 924
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 924
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 928
            return false;
        }

#line 929
        thread RayDesc_0 r_3;
        (&r_3)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_3)->Direction_0 = rd_0;
        (&r_3)->TMin_0 = 0.0f;
        (&r_3)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (r_3.Origin_0), (r_3.Direction_0), (r_3.TMin_0), (r_3.TMax_0) }, (kernelContext_26->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 936
            bool _S145 = ((&q_2)->next());

#line 936
            if(_S145)
            {
            }
            else
            {

#line 936
                break;
            }

#line 936
        }
        uint _S146 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 937
        if(_S146 != 1U)
        {

#line 938
            return false;
        }

#line 939
        float dt_0 = ((&q_2)->get_committed_distance());
        uint _S147 = ((&q_2)->get_committed_instance_id());

#line 940
        if(_S147 == targetInst_0)
        {
            uint prim_2 = ((&q_2)->get_committed_primitive_id());

#line 942
            float3 _S148 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_26);

            if((dot(rd_0, _S148)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S148;
                *exitPrim_0 = prim_2;
                float2 _S149 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 949
                *exitBary_0 = _S149;
                return true;
            }

#line 940
        }

#line 953
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 924
        hop_0 = hop_0 + 1U;

#line 924
        walked_0 = walked_1;

#line 924
    }

#line 955
    return false;
}


#line 208
float3 transformNormal_0(uint base_2, float3 n_4, KernelContext_0 thread* kernelContext_27)
{

#line 208
    InstXform_0 _S150 = loadInstXform_0(base_2, kernelContext_27);

#line 208
    thread InstXform_0 _S151 = _S150;

#line 208
    NormalXform_0 _S152 = makeNormalXform_0(&_S151);

#line 208
    thread NormalXform_0 _S153 = _S152;

#line 208
    float3 _S154 = xformNormal_0(&_S153, n_4);

    return _S154;
}


#line 960
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_2, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_28)
{
    uint inst_4 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_28->instances_0[inst_4 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_28->instances_0[inst_4];
    uint i0_1 = kernelContext_28->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_28->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_28->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_2.x;
    float b2_1 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 970
    float3 _S155 = vertexNormal_0(i0_1, kernelContext_28);
    float3 _S156 = float3(b0_0)  * _S155;

#line 971
    float3 _S157 = vertexNormal_0(i1_0, kernelContext_28);

#line 971
    float3 _S158 = _S156 + float3(b1_1)  * _S157;

#line 971
    float3 _S159 = vertexNormal_0(i2_0, kernelContext_28);

#line 971
    float3 nsObj_0 = _S158 + float3(b2_1)  * _S159;

#line 971
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 973
        float3 _S160 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_28);

        float3 ns_1 = normalize(_S160);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 976
            ns_0 = - ns_1;

#line 976
        }
        else
        {

#line 976
            ns_0 = ns_1;

#line 976
        }

#line 973
    }
    else
    {

#line 973
        ns_0 = ngOut_0;

#line 973
    }

#line 979
    uint mi_1 = kernelContext_28->instances_0[inst_4 + 2U] * 36U;
    uint texNm_0 = uint(kernelContext_28->materials_0[mi_1 + 13U]);

#line 980
    bool _S161;
    if(texNm_0 > 0U)
    {

#line 981
        _S161 = bumpWeight_0 > 0.0099999997764825821f;

#line 981
    }
    else
    {

#line 981
        _S161 = false;

#line 981
    }

#line 981
    if(_S161)
    {
        uint _S162 = inst_4 + 4U;

#line 983
        float3 _S163 = vertexPos_0(i0_1, kernelContext_28);

#line 983
        float3 _S164 = transformPoint_0(_S162, _S163, kernelContext_28);

#line 983
        float3 _S165 = vertexPos_0(i1_0, kernelContext_28);

#line 983
        float3 _S166 = transformPoint_0(_S162, _S165, kernelContext_28);

#line 983
        float3 _S167 = vertexPos_0(i2_0, kernelContext_28);

#line 983
        float3 _S168 = transformPoint_0(_S162, _S167, kernelContext_28);


        float3 e1_0 = _S166 - _S164;
        float3 e2_0 = _S168 - _S164;
        uint _S169 = 2U * i0_1;

#line 988
        float2 uv0_1 = float2(kernelContext_28->uvs_0[_S169], kernelContext_28->uvs_0[_S169 + 1U]);
        uint _S170 = 2U * i1_0;
        uint _S171 = 2U * i2_0;
        float2 _S172 = float2(kernelContext_28->uvs_0[_S170], kernelContext_28->uvs_0[_S170 + 1U]) - uv0_1;

#line 991
        float2 _S173 = float2(kernelContext_28->uvs_0[_S171], kernelContext_28->uvs_0[_S171 + 1U]) - uv0_1;

#line 991
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S172 + float2(b2_1)  * _S173;


        float _S174 = _S172.x;

#line 994
        float _S175 = _S173.y;

#line 994
        float _S176 = _S173.x;

#line 994
        float _S177 = _S172.y;

#line 994
        float det_0 = _S174 * _S175 - _S176 * _S177;

#line 994
        float3 _S178 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S175)  - e2_0 * float3(_S177) ) / _S178;
        float3 dPdv_0 = (e2_0 * float3(_S174)  - e1_0 * float3(_S176) ) / _S178;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 998
            _S161 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 998
        }
        else
        {

#line 998
            _S161 = false;

#line 998
        }

#line 998
        if(_S161)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1001
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1002
                bt_1 = - bt_0;

#line 1002
            }
            else
            {

#line 1002
                bt_1 = bt_0;

#line 1002
            }

#line 1002
            float3 _S179 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_28);

            float3 nt_0 = _S179 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_28->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1005
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 998
        }

#line 981
    }

#line 1009
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1009
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1009
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_29)
{

#line 1029
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S180 = float3(1.0f) ;

#line 1032
    *rwThr_0 = _S180;
    float3 a_4 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1033
    float3 _S181 = float3(1.0f) ;

    float3 sssAlpha_0 = _S181 - exp(a_4 * (float3(-5.094059944152832f)  + a_4 * (float3(2.6118800640106201f)  - a_4 * float3(4.3180499076843262f) )));


    float3 _S182 = float3(9.9999997473787516e-05f) ;
    float3 _S183 = _S181 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S180 - sssAlpha_0), _S182)), float3(0.18000000715255737f) , _S180), _S182);


    float _S184 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S185 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S186 = - ngIn_0;

#line 1046
    thread float3 tIn_0;

#line 1046
    thread float3 bIn_0;
    basis_0(_S186, &tIn_0, &bIn_0);
    float _S187 = Rng_next_0(rng_2);

#line 1048
    float _S188 = Rng_next_0(rng_2);

#line 1048
    float3 dLoc_0 = cosineLocal_0(_S187, _S188);

#line 1048
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S186);

#line 1048
    uint step_0 = 0U;

#line 1048
    float3 pos_0 = _S185;


    for(;;)
    {

#line 1051
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1051
            break;
        }
        float3 _S189 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S189.x + _S189.y + _S189.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1056
            return false;
        }

#line 1057
        float3 cpdf_0 = _S189 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S190 = cpdf_0.x;

#line 1059
        uint ch_0;

#line 1059
        if(uc_0 < _S190)
        {

#line 1059
            ch_0 = 0U;

#line 1059
        }
        else
        {

#line 1059
            if(uc_0 < (_S190 + cpdf_0.y))
            {

#line 1059
                ch_0 = 1U;

#line 1059
            }
            else
            {

#line 1059
                ch_0 = 2U;

#line 1059
            }

#line 1059
        }

        float _S191 = Rng_next_0(rng_2);

#line 1061
        float tStep_0 = - log(max(1.0f - _S191, 9.99999997475242708e-07f)) / _S183[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1066
        bool _S192 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_29);
        if(_S192)
        {
            float3 tr_0 = exp(- _S183 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1072
                return false;
            }

#line 1073
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1075
            float3 _S193 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S184, kernelContext_29);
            *nExitShade_0 = _S193;
            return true;
        }

#line 1077
        float3 _S194 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S194;
        float3 tr_1 = exp(- _S183 * _S194);
        float pdfScat_0 = dot(cpdf_0, _S183 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1084
            return false;
        }

#line 1085
        *rwThr_0 = *rwThr_0 * (_S183 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S195 = Rng_next_0(rng_2);

#line 1088
        float cosT_0 = 1.0f - 2.0f * _S195;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S196 = Rng_next_0(rng_2);

#line 1090
        float phi_1 = 6.2831854820251465f * _S196;
        float3 _S197 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S198 = Rng_next_0(rng_2);

#line 1097
            if(_S198 > pr_0)
            {

#line 1098
                return false;
            }

#line 1099
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1094
        }

#line 1051
        uint _S199 = step_0 + 1U;

#line 1051
        rd_1 = _S197;

#line 1051
        step_0 = _S199;

#line 1051
        pos_0 = pos_1;

#line 1051
    }

#line 1102
    return false;
}


#line 60
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 144
bool nrcFallback_0(uint pixel_4, KernelContext_0 thread* kernelContext_30)
{
    uint w_4 = kernelContext_30->params_0[int(0)];
    uint _S200 = pixel_4 / w_4;

#line 147
    uint _S201 = _S200 * 32U / kernelContext_30->params_0[int(1)];

#line 147
    uint _S202 = _S201 * 32U;

#line 147
    uint _S203 = pixel_4 % w_4;

#line 147
    uint _S204 = _S203 * 32U / w_4;

#line 147
    uint tile_0 = _S202 + _S204;
    return ((kernelContext_30->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 318
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_31)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_31->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_31->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_31->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_6, float3((as_type<float>((kernelContext_31->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_31->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_31->lights_0[po_0 + 5U]))))), dot(d_6, float3((as_type<float>((kernelContext_31->lights_0[po_0]))), (as_type<float>((kernelContext_31->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_31->lights_0[po_0 + 2U])))))));

#line 324
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 325
        ph_1 = ph_0 + 360.0f;

#line 325
    }
    else
    {

#line 325
        ph_1 = ph_0;

#line 325
    }

    uint _S205 = min(uint(th_0), 179U);
    uint _S206 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S205);

    uint t_2 = po_0 + 9U;
    uint _S207 = t_2 + _S206 * 181U + _S205;
    uint _S208 = t_2 + (_S206 + 1U) * 181U + _S205;
    return mix(mix((as_type<float>((kernelContext_31->lights_0[_S207]))), (as_type<float>((kernelContext_31->lights_0[_S207 + 1U]))), ft_0), mix((as_type<float>((kernelContext_31->lights_0[_S208]))), (as_type<float>((kernelContext_31->lights_0[_S208 + 1U]))), ft_0), ph_1 - float(_S206));
}


#line 242
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S209 = h_7.z;

#line 246
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S209 * _S209;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 229
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S210 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S211 = v_5.x;

#line 232
    float _S212 = v_5.y;

#line 232
    return 2.0f * _S210 / (_S210 + sqrt(ax_1 * ax_1 * _S211 * _S211 + ay_1 * ay_1 * _S212 * _S212 + _S210 * _S210));
}


#line 250
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 452
struct Surface_0
{
    float3 albedo_1;
    float metallic_0;
    float alpha_1;
    float alphaX_0;
    float alphaY_0;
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


#line 499
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_32)
{
    if(kernelContext_32->params_0[int(29)] == 0U)
    {

#line 502
        return float3(1.0f) ;
    }

#line 502
    float3 _S213 = s_4->albedo_1;

#line 502
    float _S214 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_32);

    return float3(1.0f)  + _S213 * float3((1.0f / max(_S214, 0.05000000074505806f) - 1.0f)) ;
}


#line 548
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{



    return (2.0f + 1.0f / alpha_2) * pow(sqrt(max(1.0f - hz_0 * hz_0, 0.0f)), 1.0f / alpha_2) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 235
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_8 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_8 * d_8);
}


#line 222
float G1_0(float cosT_1, float alpha_4)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 474
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 558
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_33)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S215 = max(dot(woL_0, hh_0), 0.0f);

    float _S216 = woL_0.z;

#line 563
    float _S217 = 4.0f * _S216;

#line 563
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S217;

#line 563
    float _S218 = s_5->transmission_1;

    thread Lobes_0 l_1;

#line 565
    float _S219 = s_5->metallic_0;

#line 565
    float3 _S220 = s_5->albedo_1;
    float3 _S221 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_1, _S215);

#line 566
    float3 _S222 = multiscatterFactor_0(s_5, _S216, kernelContext_33);
    float _S223 = 1.0f - _S219;

#line 567
    float _S224 = 1.0f - _S218;

#line 566
    (&l_1)->specular_1 = _S221 * _S222 * float3(core_0)  + float3((_S223 * (_S218 * fresnelDielectric_0(_S215, s_5->eta_1) * s_5->tComp_0 + _S224 * fresnelDielectric_0(_S215, s_5->ior_1)) * core_0)) ;

    float _S225 = wiL_0.z;

#line 568
    (&l_1)->diffuse_0 = float3((_S223 * _S224 * (1.0f - s_5->fSelEval_0)))  * _S220 * float3((_S225 / 3.1415927410125732f)) ;

#line 568
    float _S226 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 570
        float3 _S227 = float3((1.0f - _S226)) ;

        (&l_1)->specular_1 = _S227 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S216, _S225, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S227;

#line 570
    }

#line 570
    float _S228 = s_5->coat_0;

#line 575
    if((s_5->coat_0) > 0.0f)
    {

#line 575
        float3 _S229 = float3((1.0f - s_5->coatAtten_0)) ;



        (&l_1)->specular_1 = _S229 * (&l_1)->specular_1 + float3((_S228 * fresnelDielectric_0(_S215, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S216, s_5->coatAlpha_0) * G1_0(_S225, s_5->coatAlpha_0) / _S217))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S229;

#line 575
    }

#line 582
    return l_1;
}


#line 642
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_3, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_34)
{
    if(depth_3 > 0U)
    {

#line 644
        float3 _S230 = clampIndirect_0(depth_3, c_7, kernelContext_34);


        this_3->total_0 = this_3->total_0 + _S230;
        if(lightingCompiled_0)
        {

#line 649
            Parts_file_0(this_3, depth_3, cls_3, _S230);

#line 648
        }

#line 644
    }
    else
    {

#line 653
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 654
        }

#line 644
    }

#line 660
    return;
}


#line 339
void addSlot_0(uint pixel_5, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_4, KernelContext_0 thread* kernelContext_35)
{

#line 339
    bool _S231;

    if(any(isnan(u_1)))
    {

#line 341
        _S231 = true;

#line 341
    }
    else
    {

#line 341
        _S231 = any(isinf(u_1));

#line 341
    }

#line 341
    if(_S231)
    {

#line 341
        _S231 = true;

#line 341
    }
    else
    {

#line 341
        _S231 = any(isnan(s_6));

#line 341
    }

#line 341
    if(_S231)
    {

#line 341
        _S231 = true;

#line 341
    }
    else
    {

#line 341
        _S231 = any(isinf(s_6));

#line 341
    }

#line 341
    if(_S231)
    {

#line 342
        return;
    }

#line 343
    uint o_2 = 65U * pixel_5 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_1);
    float wd_0 = w_5 + lum_0(s_6);
    float device* _S232 = kernelContext_35->lighting_0+o_2;

#line 346
    *_S232 = *_S232 + u_1.x;
    float device* _S233 = kernelContext_35->lighting_0+(o_2 + 1U);

#line 347
    *_S233 = *_S233 + u_1.y;
    float device* _S234 = kernelContext_35->lighting_0+(o_2 + 2U);

#line 348
    *_S234 = *_S234 + u_1.z;
    float device* _S235 = kernelContext_35->lighting_0+(o_2 + 3U);

#line 349
    *_S235 = *_S235 + w_5;
    float device* _S236 = kernelContext_35->lighting_0+(o_2 + 4U);

#line 350
    *_S236 = *_S236 + w_5 * r_4;
    float device* _S237 = kernelContext_35->lighting_0+(o_2 + 5U);

#line 351
    *_S237 = *_S237 + s_6.x;
    float device* _S238 = kernelContext_35->lighting_0+(o_2 + 6U);

#line 352
    *_S238 = *_S238 + s_6.y;
    float device* _S239 = kernelContext_35->lighting_0+(o_2 + 7U);

#line 353
    *_S239 = *_S239 + s_6.z;
    float device* _S240 = kernelContext_35->lighting_0+(o_2 + 8U);

#line 354
    *_S240 = *_S240 + wd_0 * wi_0.x;
    float device* _S241 = kernelContext_35->lighting_0+(o_2 + 9U);

#line 355
    *_S241 = *_S241 + wd_0 * wi_0.y;
    float device* _S242 = kernelContext_35->lighting_0+(o_2 + 10U);

#line 356
    *_S242 = *_S242 + wd_0 * wi_0.z;
    float device* _S243 = kernelContext_35->lighting_0+(o_2 + 11U);

#line 357
    *_S243 = *_S243 + wd_0 * lit_0;
    return;
}


#line 587
float3 evalTransmissive_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1)
{

#line 587
    float _S244 = s_7->transmission_1;

#line 587
    bool _S245;

    if((s_7->transmission_1) <= 0.0f)
    {

#line 589
        _S245 = true;

#line 589
    }
    else
    {

#line 589
        _S245 = (s_7->metallic_0) >= 1.0f;

#line 589
    }

#line 589
    if(_S245)
    {

#line 589
        _S245 = true;

#line 589
    }
    else
    {

#line 589
        _S245 = (s_7->alpha_1) < 0.0020000000949949026f;

#line 589
    }

#line 589
    if(_S245)
    {

#line 589
        _S245 = true;

#line 589
    }
    else
    {

#line 589
        _S245 = (wiL_1.z) >= 0.0f;

#line 589
    }

#line 589
    if(_S245)
    {

#line 590
        return float3(0.0f) ;
    }

#line 590
    float _S246 = s_7->eta_1;
    if((abs(s_7->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 592
        return float3(0.0f) ;
    }

#line 593
    float3 ht_0 = - (woL_1 + float3(_S246)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 596
        return float3(0.0f) ;
    }

#line 597
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 597
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 598
        ht_2 = - ht_1;

#line 598
    }
    else
    {

#line 598
        ht_2 = ht_1;

#line 598
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 602
        _S245 = true;

#line 602
    }
    else
    {

#line 602
        _S245 = lh_0 >= 0.0f;

#line 602
    }

#line 602
    if(_S245)
    {

#line 603
        return float3(0.0f) ;
    }

#line 604
    float denom_0 = vh_0 + _S246 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 607
        return float3(0.0f) ;
    }



    return s_7->albedo_1 * float3(((1.0f - s_7->metallic_0) * _S244 * (1.0f - s_7->sheenP_0) * (1.0f - s_7->coatAtten_0) * s_7->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S246)) * DAniso_0(ht_2, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_1, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_1, s_7->alphaX_0, s_7->alphaY_0)) / denom2_0))) ;
}


#line 1118
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1118
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1387
void restirGbuffer_0(uint pixel_6, float3 p_5, float3 n_5, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_36)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_36->params_0[int(6)] & 1U);
    *(kernelContext_36->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_36->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_36->restir_0+(co_1 + 8U)) = p_5.x;
    *(kernelContext_36->restir_0+(co_1 + 9U)) = p_5.y;
    *(kernelContext_36->restir_0+(co_1 + 10U)) = p_5.z;
    *(kernelContext_36->restir_0+(co_1 + 11U)) = n_5.x;
    *(kernelContext_36->restir_0+(co_1 + 12U)) = n_5.y;
    *(kernelContext_36->restir_0+(co_1 + 13U)) = n_5.z;
    *(kernelContext_36->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_36->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1141
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S247 = Rng_next_0(rng_3);

#line 1149
    float angle_0 = _S247 * 6.2831854820251465f;
    float _S248 = Rng_next_0(rng_3);

#line 1150
    float rad_0 = sqrt(_S248) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1152
    bool _S249;
    if((*dx_0) != int(0))
    {

#line 1153
        _S249 = true;

#line 1153
    }
    else
    {

#line 1153
        _S249 = (*dy_0) != int(0);

#line 1153
    }

#line 1153
    return _S249;
}


#line 1121
bool restirCompatible_0(uint ro_1, float3 p_6, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_37)
{
    if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1124
        return false;
    }
    if((dot(float3(*(kernelContext_37->restir_0+(ro_1 + 11U)), *(kernelContext_37->restir_0+(ro_1 + 12U)), *(kernelContext_37->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1127
        return false;
    }

#line 1128
    if((abs(*(kernelContext_37->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1129
        return false;
    }

#line 1130
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_37->restir_0+(ro_1 + 15U));

#line 1132
        bool _S250;

        if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1134
            _S250 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1134
        }
        else
        {

#line 1134
            _S250 = false;

#line 1134
        }

#line 1133
        return _S250;
    }


    return (length(float3(*(kernelContext_37->restir_0+(ro_1 + 8U)), *(kernelContext_37->restir_0+(ro_1 + 9U)), *(kernelContext_37->restir_0+(ro_1 + 10U))) - p_6)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 615
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_38)
{

#line 615
    Lobes_0 _S251 = evalLobes_0(s_8, woL_2, wiL_2, kernelContext_38);


    return _S251.specular_1 + _S251.diffuse_0;
}


#line 1406
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_7, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_39)
{
    uint w_6 = kernelContext_39->params_0[int(0)];
    uint _S252 = kernelContext_39->params_0[int(6)] & 1U;
    float _S253 = float(max(kernelContext_39->params_0[int(38)], 1U));



    float3 _S254 = float3(0.0f) ;

#line 1414
    bool hasHistory_0;



    if(kernelContext_39->params_0[int(6)] > 0U)
    {

#line 1418
        hasHistory_0 = true;

#line 1418
    }
    else
    {

#line 1418
        hasHistory_0 = kernelContext_39->params_0[int(99)] != 0U;

#line 1418
    }

#line 1418
    uint k_1;

#line 1418
    float pSel_0;

#line 1418
    float mTotal_0;

#line 1418
    float wsum_0;

#line 1418
    float3 cSel_0;

#line 1418
    float3 xSel_0;

#line 1418
    float3 nSel_0;

#line 1418
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1419
        bool crossFrame_0;

        if(kernelContext_39->params_0[int(6)] == 0U)
        {

#line 1421
            crossFrame_0 = kernelContext_39->params_0[int(99)] != 0U;

#line 1421
        }
        else
        {

#line 1421
            crossFrame_0 = false;

#line 1421
        }
        uint _S255 = pixel_7 % w_6;

#line 1422
        int nx_2 = int(_S255);
        uint _S256 = pixel_7 / w_6;

#line 1423
        int ny_0 = int(_S256);

#line 1423
        uint _S257;

        if(crossFrame_0)
        {

#line 1425
            _S257 = 0U;

#line 1425
        }
        else
        {

#line 1425
            _S257 = kernelContext_39->params_0[int(85)];

#line 1425
        }
        int _S258 = int(kernelContext_39->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_39->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_39->params_0[int(43)] * 1759714724U)));

#line 1429
        pSel_0 = 0.0f;

#line 1429
        cSel_0 = _S254;

#line 1429
        xSel_0 = _S254;

#line 1429
        nSel_0 = _S254;

#line 1429
        lSel_0 = _S254;

#line 1429
        k_1 = 0U;

#line 1429
        mTotal_0 = 0.0f;

#line 1429
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1430
            if(k_1 < (1U + _S257))
            {
            }
            else
            {

#line 1430
                break;
            }

#line 1430
            bool _S259;

#line 1430
            bool _S260;

#line 1430
            int ny_1;

#line 1430
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1436
                thread int dy_1;
                bool _S261 = sampleDiskOffset_0(_S258, &nrng_0, &dx_1, &dy_1);

#line 1437
                if(!_S261)
                {

#line 1438
                    k_1 = k_1 + 1U;

#line 1430
                    continue;
                }

#line 1439
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1441
                    hasHistory_0 = true;

#line 1441
                }
                else
                {

#line 1441
                    hasHistory_0 = ny_2 < int(0);

#line 1441
                }

#line 1441
                if(hasHistory_0)
                {

#line 1441
                    _S259 = true;

#line 1441
                }
                else
                {

#line 1441
                    _S259 = nx_4 >= int(w_6);

#line 1441
                }

#line 1441
                if(_S259)
                {

#line 1441
                    _S260 = true;

#line 1441
                }
                else
                {

#line 1441
                    _S260 = ny_2 >= int(kernelContext_39->params_0[int(1)]);

#line 1441
                }

#line 1441
                if(_S260)
                {

#line 1442
                    k_1 = k_1 + 1U;

#line 1430
                    continue;
                }

#line 1430
                ny_1 = ny_2;

#line 1430
                nx_3 = nx_4;



            }
            else
            {

#line 1434
                ny_1 = ny_0;

#line 1434
                nx_3 = nx_2;

#line 1434
            }

#line 1444
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S252 ^ 1U);

#line 1444
            float _S262 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1445
                hasHistory_0 = k_1 == 0U;

#line 1445
            }
            else
            {

#line 1445
                hasHistory_0 = false;

#line 1445
            }

#line 1445
            bool _S263 = restirCompatible_0(ro_2, p_7, n_7, pHitT_2, _S262, objMat_2, hasHistory_0, kernelContext_39);

#line 1445
            if(!_S263)
            {

#line 1446
                k_1 = k_1 + 1U;

#line 1430
                continue;
            }

#line 1447
            float _S264 = min(*(kernelContext_39->restir_0+(ro_2 + 26U)), _S253);
            if(_S264 <= 0.0f)
            {

#line 1449
                k_1 = k_1 + 1U;

#line 1430
                continue;
            }

#line 1450
            float mTotal_1 = mTotal_0 + _S264;
            if((as_type<uint>((*(kernelContext_39->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1451
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1430
                continue;
            }

#line 1453
            float3 pq_0 = float3(*(kernelContext_39->restir_0+(ro_2 + 8U)), *(kernelContext_39->restir_0+(ro_2 + 9U)), *(kernelContext_39->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_39->restir_0+(ro_2 + 16U)), *(kernelContext_39->restir_0+(ro_2 + 17U)), *(kernelContext_39->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_39->restir_0+(ro_2 + 19U)), *(kernelContext_39->restir_0+(ro_2 + 20U)), *(kernelContext_39->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_39->restir_0+(ro_2 + 22U)), *(kernelContext_39->restir_0+(ro_2 + 23U)), *(kernelContext_39->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_7;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_7, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1464
                _S259 = true;

#line 1464
            }
            else
            {

#line 1464
                _S259 = dR_0 < 0.0010000000474974513f;

#line 1464
            }

#line 1464
            if(_S259)
            {

#line 1464
                _S260 = true;

#line 1464
            }
            else
            {

#line 1464
                _S260 = dQ_0 < 0.0010000000474974513f;

#line 1464
            }

#line 1464
            bool _S265;

#line 1464
            if(_S260)
            {

#line 1464
                _S265 = true;

#line 1464
            }
            else
            {

#line 1464
                _S265 = cosR_0 < 0.05000000074505806f;

#line 1464
            }

#line 1464
            bool _S266;

#line 1464
            if(_S265)
            {

#line 1464
                _S266 = true;

#line 1464
            }
            else
            {

#line 1464
                _S266 = cosQ_0 < 0.05000000074505806f;

#line 1464
            }

#line 1464
            if(_S266)
            {

#line 1464
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1430
                continue;
            }

#line 1466
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1466
            bool _S267;
            if(jac_0 > 5.0f)
            {

#line 1467
                _S267 = true;

#line 1467
            }
            else
            {

#line 1467
                _S267 = jac_0 < 0.20000000298023224f;

#line 1467
            }

#line 1467
            if(_S267)
            {

#line 1467
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1430
                continue;
            }

#line 1430
            float3 _S268 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_39);

#line 1469
            float3 c_8 = _S268 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1470
            bool _S269;
            if(phat_0 <= 0.0f)
            {

#line 1471
                _S269 = true;

#line 1471
            }
            else
            {

#line 1471
                _S269 = !isfinite(phat_0);

#line 1471
            }

#line 1471
            bool _S270;

#line 1471
            if(_S269)
            {

#line 1471
                _S270 = true;

#line 1471
            }
            else
            {

#line 1471
                bool _S271 = occluded_0(p_7, wi_1, dR_0 * 0.99900001287460327f, kernelContext_39);

#line 1471
                _S270 = _S271;

#line 1471
            }

#line 1471
            if(_S270)
            {

#line 1471
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1430
                continue;
            }

#line 1473
            float wgt_0 = phat_0 * *(kernelContext_39->restir_0+(ro_2 + 25U)) * _S264 * jac_0;

#line 1473
            bool _S272;
            if(!isfinite(wgt_0))
            {

#line 1474
                _S272 = true;

#line 1474
            }
            else
            {

#line 1474
                _S272 = wgt_0 <= 0.0f;

#line 1474
            }

#line 1474
            if(_S272)
            {

#line 1474
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1430
                continue;
            }

#line 1476
            float wsum_1 = wsum_0 + wgt_0;
            float _S273 = Rng_next_0(rng_4);

#line 1477
            float pSel_1;

#line 1477
            float3 cSel_1;

#line 1477
            float3 xSel_1;

#line 1477
            float3 nSel_1;

#line 1477
            float3 lSel_1;

#line 1477
            if((_S273 * wsum_1) < wgt_0)
            {

#line 1477
                pSel_1 = phat_0;

#line 1477
                cSel_1 = c_8;

#line 1477
                xSel_1 = x2_0;

#line 1477
                nSel_1 = n2_1;

#line 1477
                lSel_1 = l2_1;

#line 1477
            }
            else
            {

#line 1477
                pSel_1 = pSel_0;

#line 1477
                cSel_1 = cSel_0;

#line 1477
                xSel_1 = xSel_0;

#line 1477
                nSel_1 = nSel_0;

#line 1477
                lSel_1 = lSel_0;

#line 1477
            }

#line 1477
            pSel_0 = pSel_1;

#line 1477
            cSel_0 = cSel_1;

#line 1477
            xSel_0 = xSel_1;

#line 1477
            nSel_0 = nSel_1;

#line 1477
            lSel_0 = lSel_1;

#line 1477
            mTotal_0 = mTotal_1;

#line 1477
            wsum_0 = wsum_1;

#line 1430
            k_1 = k_1 + 1U;

#line 1430
        }

#line 1419
    }
    else
    {

#line 1419
        pSel_0 = 0.0f;

#line 1419
        cSel_0 = _S254;

#line 1419
        xSel_0 = _S254;

#line 1419
        nSel_0 = _S254;

#line 1419
        lSel_0 = _S254;

#line 1419
        wsum_0 = 0.0f;

#line 1419
        mTotal_0 = 0.0f;

#line 1419
    }

#line 1487
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_39->restir_0+so_0) = wsum_0;
    *(kernelContext_39->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_39->restir_0+(so_0 + 2U)) = pSel_0;

#line 1490
    k_1 = 0U;
    for(;;)
    {

#line 1491
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1491
            break;
        }
        *(kernelContext_39->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_39->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_39->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_39->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1491
        k_1 = k_1 + 1U;

#line 1491
    }

#line 1498
    *(kernelContext_39->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 418
uint sampleAlias_0(float device* table_0, uint base_3, uint n_8, float u_2)
{
    float x_4 = u_2 * float(n_8);
    uint _S274 = min(uint(x_4), n_8 - 1U);

    uint _S275 = base_3 + 2U * _S274;

#line 423
    uint _S276;

#line 423
    if((x_4 - float(_S274)) < table_0[_S275])
    {

#line 423
        _S276 = _S274;

#line 423
    }
    else
    {

#line 423
        _S276 = (as_type<uint>((table_0[_S275 + 1U])));

#line 423
    }

#line 423
    return _S276;
}


#line 1159
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_8, float3 n_9, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_40)
{
    uint o_3 = e_0 * 16U;
    float3 a_5 = float3(kernelContext_40->emitters_0[o_3], kernelContext_40->emitters_0[o_3 + 1U], kernelContext_40->emitters_0[o_3 + 2U]);
    float3 b_1 = float3(kernelContext_40->emitters_0[o_3 + 3U], kernelContext_40->emitters_0[o_3 + 4U], kernelContext_40->emitters_0[o_3 + 5U]);
    float3 c_9 = float3(kernelContext_40->emitters_0[o_3 + 6U], kernelContext_40->emitters_0[o_3 + 7U], kernelContext_40->emitters_0[o_3 + 8U]);
    float3 toL_0 = x_5 - p_8;
    float d2_0 = dot(toL_0, toL_0);
    float _S277 = sqrt(d2_0);

#line 1167
    *dist_0 = _S277;
    float3 _S278 = toL_0 / float3(max(_S277, 9.99999997475242708e-07f)) ;

#line 1168
    *wi_2 = _S278;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_5, c_9 - a_5)), _S278));
    *cosi_1 = dot(n_9, _S278);
    *g_0 = float3(kernelContext_40->emitters_0[o_3 + 9U], kernelContext_40->emitters_0[o_3 + 10U], kernelContext_40->emitters_0[o_3 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_40->emitters_0[o_3 + 13U] * d2_0 / (max(kernelContext_40->emitters_0[o_3 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1174
    bool _S279;

    if((*cosi_1) > 0.0f)
    {

#line 1176
        _S279 = cosl_0 > 9.9999997473787516e-06f;

#line 1176
    }
    else
    {

#line 1176
        _S279 = false;

#line 1176
    }

#line 1176
    if(_S279)
    {

#line 1176
        _S279 = d2_0 > 9.999999960041972e-13f;

#line 1176
    }
    else
    {

#line 1176
        _S279 = false;

#line 1176
    }

#line 1176
    if(_S279)
    {

#line 1176
        _S279 = ((as_type<uint>((kernelContext_40->emitters_0[o_3 + 14U]))) & recv_0) != 0U;

#line 1176
    }
    else
    {

#line 1176
        _S279 = false;

#line 1176
    }

#line 1176
    return _S279;
}


#line 677
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S280 = woL_4.z;

#line 681
    float _S281 = 4.0f * _S280;

    float _S282 = 1.0f - s_9->metallic_0;

#line 683
    float _S283 = 1.0f - s_9->transmission_1;
    float _S284 = wiL_3.z;
    float q_3 = (s_9->metallic_0 + _S282 * (s_9->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_9->eta_1) + _S283 * s_9->fSel_0)) * (G1Aniso_0(woL_4, s_9->alphaX_0, s_9->alphaY_0) * DAniso_0(hh_1, s_9->alphaX_0, s_9->alphaY_0) / _S281) + _S282 * _S283 * (1.0f - s_9->fSel_0) * _S284 / 3.1415927410125732f;

#line 685
    float _S285 = s_9->sheenP_0;

#line 685
    float q_4;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 686
        q_4 = (1.0f - _S285) * q_3 + _S285 * _S284 / 3.1415927410125732f;

#line 686
    }
    else
    {

#line 686
        q_4 = q_3;

#line 686
    }

    if((s_9->coat_0) > 0.0f)
    {

#line 688
        q_4 = (1.0f - s_9->coatP_0) * q_4 + s_9->coatP_0 * (G1_0(_S280, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / _S281);

#line 688
    }

#line 693
    return q_4;
}


#line 1180
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1180
    float _S286 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S287 = plsa_1 * plsa_1;

#line 1183
    return _S287 / max(_S287 + _S286 * _S286, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1200
RestirPick_0 restirDI_0(uint pixel_8, uint recv_1, uint objMat_3, float3 p_9, float3 n_10, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_41)
{

#line 1200
    uint selE_0;

#line 1200
    float q_5;

#line 1200
    float phat_1;

#line 1200
    float selPhat_0;

#line 1200
    float3 selX_0;

#line 1200
    bool hasHistory_1;

    uint w_7 = kernelContext_41->params_0[int(0)];
    uint cur_0 = kernelContext_41->params_0[int(6)] & 1U;
    uint _S288 = kernelContext_41->params_0[int(23)];
    float _S289 = float(max(kernelContext_41->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_41->params_0[int(37)], 1U));



    float3 _S290 = float3(0.0f) ;

#line 1210
    uint selE_1 = 0U;

#line 1210
    float selPhat_1 = 0.0f;

#line 1210
    float3 selX_1 = _S290;

#line 1210
    uint k_2 = 0U;

#line 1210
    float mTotal_2 = 0.0f;

#line 1210
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1212
        if(k_2 < (max(kernelContext_41->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1212
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_41->emitCdf_0, 0U, _S288, ue_0);
        uint o_4 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_41->emitters_0[o_4], kernelContext_41->emitters_0[o_4 + 1U], kernelContext_41->emitters_0[o_4 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_41->emitters_0[o_4 + 3U], kernelContext_41->emitters_0[o_4 + 4U], kernelContext_41->emitters_0[o_4 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_41->emitters_0[o_4 + 6U], kernelContext_41->emitters_0[o_4 + 7U], kernelContext_41->emitters_0[o_4 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_41->emitters_0[o_4 + 12U];
        if(area_0 > 0.0f)
        {

#line 1225
            q_5 = kernelContext_41->emitters_0[o_4 + 13U] / area_0;

#line 1225
        }
        else
        {

#line 1225
            q_5 = 0.0f;

#line 1225
        }
        thread float3 wi_3;

#line 1226
        thread float3 g_1;
        thread float dist_1;

#line 1227
        thread float cosi_2;

#line 1227
        thread float plsa_2;

        if(q_5 > 0.0f)
        {

#line 1229
            bool _S291 = restirLight_0(lo_0, recv_1, x_7, p_9, n_10, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_41);

#line 1229
            hasHistory_1 = _S291;

#line 1229
        }
        else
        {

#line 1229
            hasHistory_1 = false;

#line 1229
        }

#line 1229
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1231
            float3 _S292 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_41);
            float _S293 = lum_0(_S292 * g_1);

#line 1232
            float _S294 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1232
            phat_1 = _S293 * _S294;

#line 1229
        }
        else
        {

#line 1229
            phat_1 = 0.0f;

#line 1229
        }

#line 1234
        float wgt_1 = phat_1 / max(q_5, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S295 = Rng_next_0(rng_5);

#line 1239
            if((_S295 * wsum_3) < wgt_1)
            {

#line 1239
                selE_0 = lo_0 + 1U;

#line 1239
                selPhat_0 = phat_1;

#line 1239
                selX_0 = x_7;

#line 1239
            }
            else
            {

#line 1239
                selE_0 = selE_1;

#line 1239
                selPhat_0 = selPhat_1;

#line 1239
                selX_0 = selX_1;

#line 1239
            }

#line 1239
            selE_1 = selE_0;

#line 1239
            selPhat_1 = selPhat_0;

#line 1239
            selX_1 = selX_0;

#line 1239
            wsum_2 = wsum_3;

#line 1236
        }

#line 1212
        k_2 = k_2 + 1U;

#line 1212
        mTotal_2 = mTotal_3;

#line 1212
    }

#line 1248
    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1248
        hasHistory_1 = true;

#line 1248
    }
    else
    {

#line 1248
        hasHistory_1 = kernelContext_41->params_0[int(99)] != 0U;

#line 1248
    }

#line 1248
    uint k_3;

#line 1248
    bool crossFrame_1;

#line 1248
    bool _S296;

#line 1248
    bool _S297;

#line 1248
    bool _S298;

#line 1248
    int ny_3;

#line 1248
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1251
            crossFrame_1 = kernelContext_41->params_0[int(99)] != 0U;

#line 1251
        }
        else
        {

#line 1251
            crossFrame_1 = false;

#line 1251
        }
        uint _S299 = pixel_8 % w_7;

#line 1252
        int nx_6 = int(_S299);
        uint _S300 = pixel_8 / w_7;

#line 1253
        int ny_4 = int(_S300);



        if(crossFrame_1)
        {

#line 1257
            k_2 = 0U;

#line 1257
        }
        else
        {

#line 1257
            k_2 = kernelContext_41->params_0[int(85)];

#line 1257
        }
        int _S301 = int(kernelContext_41->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1262
        k_3 = 0U;
        for(;;)
        {

#line 1263
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1263
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1269
                thread int dy_2;
                bool _S302 = sampleDiskOffset_0(_S301, &nrng_1, &dx_2, &dy_2);

#line 1270
                if(!_S302)
                {

#line 1271
                    k_3 = k_3 + 1U;

#line 1263
                    continue;
                }

#line 1272
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1274
                    _S296 = true;

#line 1274
                }
                else
                {

#line 1274
                    _S296 = ny_5 < int(0);

#line 1274
                }

#line 1274
                if(_S296)
                {

#line 1274
                    _S297 = true;

#line 1274
                }
                else
                {

#line 1274
                    _S297 = nx_7 >= int(w_7);

#line 1274
                }

#line 1274
                if(_S297)
                {

#line 1274
                    _S298 = true;

#line 1274
                }
                else
                {

#line 1274
                    _S298 = ny_5 >= int(kernelContext_41->params_0[int(1)]);

#line 1274
                }

#line 1274
                if(_S298)
                {

#line 1275
                    k_3 = k_3 + 1U;

#line 1263
                    continue;
                }

#line 1263
                ny_3 = ny_5;

#line 1263
                nx_5 = nx_7;



            }
            else
            {

#line 1267
                ny_3 = ny_4;

#line 1267
                nx_5 = nx_6;

#line 1267
            }

#line 1277
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1277
            float _S303 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1278
                _S296 = k_3 == 0U;

#line 1278
            }
            else
            {

#line 1278
                _S296 = false;

#line 1278
            }

#line 1278
            bool _S304 = restirCompatible_0(ro_3, p_9, n_10, pHitT_3, _S303, objMat_3, _S296, kernelContext_41);

#line 1278
            if(!_S304)
            {

#line 1279
                k_3 = k_3 + 1U;

#line 1263
                continue;
            }

#line 1280
            float _S305 = min(*(kernelContext_41->restir_0+(ro_3 + 5U)), _S289);
            if(_S305 <= 0.0f)
            {

#line 1282
                k_3 = k_3 + 1U;

#line 1263
                continue;
            }

#line 1283
            uint ei_0 = (as_type<uint>((*(kernelContext_41->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S305;
            if(ei_0 == 0U)
            {

#line 1285
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1263
                continue;
            }

#line 1287
            float3 xc_0 = float3(*(kernelContext_41->restir_0+(ro_3 + 1U)), *(kernelContext_41->restir_0+(ro_3 + 2U)), *(kernelContext_41->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1288
            thread float3 g_2;
            thread float dist_2;

#line 1289
            thread float cosi_3;

#line 1289
            thread float plsa_3;

#line 1289
            bool _S306 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_9, n_10, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_41);

            if(_S306)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1293
                float3 _S307 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_41);
                float _S308 = lum_0(_S307 * g_2);

#line 1294
                float _S309 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1294
                q_5 = _S308 * _S309;

#line 1291
            }
            else
            {

#line 1291
                q_5 = 0.0f;

#line 1291
            }

#line 1296
            float wgt_2 = q_5 * *(kernelContext_41->restir_0+(ro_3 + 4U)) * _S305;
            if(wgt_2 > 0.0f)
            {

#line 1297
                _S297 = isfinite(wgt_2);

#line 1297
            }
            else
            {

#line 1297
                _S297 = false;

#line 1297
            }

#line 1297
            if(_S297)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S310 = Rng_next_0(rng_5);

#line 1300
                if((_S310 * wsum_4) < wgt_2)
                {

#line 1300
                    selE_0 = ei_0;

#line 1300
                    phat_1 = q_5;

#line 1300
                    selX_0 = xc_0;

#line 1300
                }
                else
                {

#line 1300
                    selE_0 = selE_1;

#line 1300
                    phat_1 = selPhat_1;

#line 1300
                    selX_0 = selX_1;

#line 1300
                }

#line 1300
                selPhat_0 = wsum_4;

#line 1297
            }
            else
            {

#line 1297
                selE_0 = selE_1;

#line 1297
                phat_1 = selPhat_1;

#line 1297
                selX_0 = selX_1;

#line 1297
                selPhat_0 = wsum_2;

#line 1297
            }

#line 1297
            selE_1 = selE_0;

#line 1297
            selPhat_1 = phat_1;

#line 1297
            selX_1 = selX_0;

#line 1297
            mTotal_2 = mTotal_4;

#line 1297
            wsum_2 = selPhat_0;

#line 1263
            k_3 = k_3 + 1U;

#line 1263
        }

#line 1249
    }

#line 1309
    thread RestirPick_0 r_5;
    if(selE_1 != 0U)
    {

#line 1310
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1310
    }
    else
    {

#line 1310
        crossFrame_1 = false;

#line 1310
    }

#line 1310
    (&r_5)->valid_0 = crossFrame_1;
    (&r_5)->e_1 = selE_1;
    (&r_5)->x_6 = selX_1;
    (&r_5)->W_0 = 0.0f;
    (&r_5)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S311 = selE_1 - 1U;

#line 1317
        thread float3 wi_5;

#line 1317
        thread float3 g_3;
        thread float dist_3;

#line 1318
        thread float cosi_4;

#line 1318
        thread float plsa_4;

#line 1318
        bool _S312 = restirLight_0(_S311, recv_1, selX_1, p_9, n_10, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_41);

#line 1318
        bool _S313 = occluded_0(p_9, wi_5, dist_3 * 0.99900001287460327f, kernelContext_41);

        (&r_5)->occ_0 = _S313;
        if(!_S313)
        {

#line 1327
            if(hasHistory_1)
            {
                if(kernelContext_41->params_0[int(6)] == 0U)
                {

#line 1329
                    crossFrame_1 = kernelContext_41->params_0[int(99)] != 0U;

#line 1329
                }
                else
                {

#line 1329
                    crossFrame_1 = false;

#line 1329
                }
                uint _S314 = pixel_8 % w_7;

#line 1330
                int nx_8 = int(_S314);
                uint _S315 = pixel_8 / w_7;

#line 1331
                int ny_6 = int(_S315);
                if(crossFrame_1)
                {

#line 1332
                    k_2 = 0U;

#line 1332
                }
                else
                {

#line 1332
                    k_2 = kernelContext_41->params_0[int(85)];

#line 1332
                }
                int _S316 = int(kernelContext_41->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1335
                k_3 = 0U;

#line 1335
                q_5 = mInit_0;
                for(;;)
                {

#line 1336
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1336
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1342
                        thread int dy_3;
                        bool _S317 = sampleDiskOffset_0(_S316, &nrng_2, &dx_3, &dy_3);

#line 1343
                        if(!_S317)
                        {

#line 1344
                            k_3 = k_3 + 1U;

#line 1336
                            continue;
                        }

#line 1345
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1347
                            hasHistory_1 = true;

#line 1347
                        }
                        else
                        {

#line 1347
                            hasHistory_1 = ny_7 < int(0);

#line 1347
                        }

#line 1347
                        if(hasHistory_1)
                        {

#line 1347
                            _S296 = true;

#line 1347
                        }
                        else
                        {

#line 1347
                            _S296 = nx_9 >= int(w_7);

#line 1347
                        }

#line 1347
                        if(_S296)
                        {

#line 1347
                            _S297 = true;

#line 1347
                        }
                        else
                        {

#line 1347
                            _S297 = ny_7 >= int(kernelContext_41->params_0[int(1)]);

#line 1347
                        }

#line 1347
                        if(_S297)
                        {

#line 1348
                            k_3 = k_3 + 1U;

#line 1336
                            continue;
                        }

#line 1336
                        ny_3 = ny_7;

#line 1336
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1340
                        ny_3 = ny_6;

#line 1340
                        nx_5 = nx_8;

#line 1340
                    }

#line 1350
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1350
                    float _S318 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1351
                        hasHistory_1 = k_3 == 0U;

#line 1351
                    }
                    else
                    {

#line 1351
                        hasHistory_1 = false;

#line 1351
                    }

#line 1351
                    bool _S319 = restirCompatible_0(ro_4, p_9, n_10, pHitT_3, _S318, objMat_3, hasHistory_1, kernelContext_41);

#line 1351
                    if(!_S319)
                    {

#line 1352
                        k_3 = k_3 + 1U;

#line 1336
                        continue;
                    }

#line 1353
                    float _S320 = min(*(kernelContext_41->restir_0+(ro_4 + 5U)), _S289);
                    if(_S320 <= 0.0f)
                    {

#line 1355
                        k_3 = k_3 + 1U;

#line 1336
                        continue;
                    }

#line 1356
                    if(crossFrame_1)
                    {

#line 1356
                        _S296 = k_3 == 0U;

#line 1356
                    }
                    else
                    {

#line 1356
                        _S296 = false;

#line 1356
                    }

#line 1356
                    if(_S296)
                    {

#line 1356
                        selX_0 = p_9;

#line 1356
                    }
                    else
                    {

#line 1356
                        selX_0 = float3(*(kernelContext_41->restir_0+(ro_4 + 8U)), *(kernelContext_41->restir_0+(ro_4 + 9U)), *(kernelContext_41->restir_0+(ro_4 + 10U)));

#line 1356
                    }
                    if(crossFrame_1)
                    {

#line 1357
                        _S297 = k_3 == 0U;

#line 1357
                    }
                    else
                    {

#line 1357
                        _S297 = false;

#line 1357
                    }

#line 1357
                    float3 qn_0;

#line 1357
                    if(_S297)
                    {

#line 1357
                        qn_0 = n_10;

#line 1357
                    }
                    else
                    {

#line 1357
                        qn_0 = float3(*(kernelContext_41->restir_0+(ro_4 + 11U)), *(kernelContext_41->restir_0+(ro_4 + 12U)), *(kernelContext_41->restir_0+(ro_4 + 13U)));

#line 1357
                    }
                    if((length(selX_0 - p_9)) < 9.9999997473787516e-05f)
                    {

#line 1358
                        q_5 = q_5 + _S320;


                        k_3 = k_3 + 1U;

#line 1336
                        continue;
                    }

#line 1363
                    thread float3 qwi_0;

#line 1363
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1364
                    thread float qcosi_0;

#line 1364
                    thread float qplsa_0;

#line 1364
                    bool _S321 = restirLight_0(_S311, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_41);

                    if(_S321)
                    {

#line 1366
                        bool _S322 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_41);

#line 1366
                        _S298 = !_S322;

#line 1366
                    }
                    else
                    {

#line 1366
                        _S298 = false;

#line 1366
                    }

#line 1365
                    if(_S298)
                    {

#line 1365
                        phat_1 = q_5 + _S320;

#line 1365
                    }
                    else
                    {

#line 1365
                        phat_1 = q_5;

#line 1365
                    }

#line 1365
                    q_5 = phat_1;

#line 1336
                    k_3 = k_3 + 1U;

#line 1336
                }

#line 1327
            }
            else
            {

#line 1327
                q_5 = mInit_0;

#line 1327
            }

#line 1372
            float wOut_0 = wsum_2 / max(q_5 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1373
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1373
            }
            else
            {

#line 1373
                hasHistory_1 = false;

#line 1373
            }

#line 1373
            if(hasHistory_1)
            {

#line 1373
                selPhat_1 = wOut_0;

#line 1373
            }
            else
            {

#line 1373
                selPhat_1 = 0.0f;

#line 1373
            }

#line 1373
            (&r_5)->W_0 = selPhat_1;

#line 1321
        }

#line 1315
    }

#line 1376
    uint co_2 = restirBase_0(pixel_8, cur_0);
    *(kernelContext_41->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_41->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_41->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_41->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S323 = kernelContext_41->restir_0+(co_2 + 4U);

#line 1381
    if((&r_5)->occ_0)
    {

#line 1381
        selPhat_1 = 0.0f;

#line 1381
    }
    else
    {

#line 1381
        selPhat_1 = (&r_5)->W_0;

#line 1381
    }

#line 1381
    *_S323 = selPhat_1;
    *(kernelContext_41->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_5;
}


#line 426
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_42)
{
    uint w_8 = kernelContext_42->params_0[int(24)];
    uint h_8 = kernelContext_42->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_42->envMarginal_0, 0U, h_8, u1_1);
    uint i_6 = sampleAlias_0(kernelContext_42->envCond_0, j_4 * w_8 * 2U, w_8, u2_1);
    float phi_2 = ((float(i_6) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 434
    float3 _S324 = envTexel_0(i_6, j_4, kernelContext_42);
    *le_0 = _S324;
    float _S325 = lum_0(_S324);

#line 436
    float _S326 = pf_0(26U, kernelContext_42);

#line 436
    *pdf_0 = _S325 * _S326;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 141
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_43)
{

#line 141
    float _S327 = pf_0(45U, kernelContext_43);

#line 141
    float _S328 = pf_0(46U, kernelContext_43);

#line 141
    float _S329 = pf_0(47U, kernelContext_43);

#line 141
    float _S330 = pf_0(48U, kernelContext_43);

#line 141
    return float4(_S327, _S328, _S329, _S330);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_10, KernelContext_0 thread* kernelContext_44)
{

#line 53
    float4 _S331 = nrcBounds_0(kernelContext_44);

#line 53
    return saturate((p_10 - _S331.xyz) * float3(_S331.w) );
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

    float3 s_10 = u_3 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_10);
    float3 t_3 = s_10 - f_0;
    uint _S332 = k_4 & 1U;

#line 47
    uint _S333 = (k_4 >> 1U) & 1U;

#line 47
    uint _S334 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_0) + uint3(_S332, _S333, _S334);

#line 48
    float _S335;
    if(_S332 != 0U)
    {

#line 49
        _S335 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S335 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S336;

#line 49
    if(_S333 != 0U)
    {

#line 49
        _S336 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S336 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S337 = _S335 * _S336;

#line 49
    if(_S334 != 0U)
    {

#line 49
        _S335 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S335 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_9 = _S337 * _S335;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S338;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S338 = x_8;

#line 55
    }
    else
    {

#line 55
        _S338 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S338;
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
NrcAct_0 nrcForward_0(float3 p_11, float3 n_11, KernelContext_0 thread* kernelContext_45)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_6;

#line 59
    float3 _S339 = nrcUnit_0(p_11, kernelContext_45);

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
            nrcCorner_0(_S339, l_3, k_5, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_45->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_45->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S340 = 2U * l_3;

#line 72
        (&a_6)->x_9[_S340] = f0_1;
        (&a_6)->x_9[_S340 + 1U] = f1_0;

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
        (&a_6)->x_9[16U + k_5] = n_11[k_5];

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
        float device* _S341 = kernelContext_45->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S341;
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
            float s_11 = f0_1 + *(kernelContext_45->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_6)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

#line 80
            f0_1 = s_11;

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
        float device* _S342 = kernelContext_45->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S342;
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
            float s_12 = f0_1 + *(kernelContext_45->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_6)->a1_0[k_5];

#line 87
            k_5 = k_5 + 1U;

#line 87
            f0_1 = s_12;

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
        float device* _S343 = kernelContext_45->restir_0+(526080U + o_5);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S343;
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
            float s_13 = f0_1 + *(kernelContext_45->restir_0+(525984U + o_5 * 32U + k_5)) * (&a_6)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_13;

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

float3 nrcQuery_0(float3 p_12, float3 n_12, KernelContext_0 thread* kernelContext_46)
{

#line 102
    NrcAct_0 _S344 = nrcForward_0(p_12, n_12, kernelContext_46);

#line 102
    return _S344.y_3;
}


#line 277 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S345 = vh_1.x;

#line 280
    float _S346 = vh_1.y;

#line 280
    float lensq_0 = _S345 * _S345 + _S346 * _S346;

#line 280
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 281
        t1_0 = float3(- _S346, _S345, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 281
    }
    else
    {

#line 281
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 281
    }

    float r_6 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_7 = r_6 * cos(phi_3);

    float s_14 = 0.5f * (1.0f + vh_1.z);
    float _S347 = 1.0f - a_7 * a_7;

#line 288
    float b_2 = (1.0f - s_14) * sqrt(_S347) + s_14 * (r_6 * sin(phi_3));
    float3 nh_0 = float3(a_7)  * t1_0 + float3(b_2)  * cross(vh_1, t1_0) + float3(sqrt(max(0.0f, _S347 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_3, u2_3);
}


#line 1511
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_9, uint sampleIdx_1, KernelContext_0 thread* kernelContext_47)
{

#line 1511
    bool _S348;

#line 1511
    uint k_6;

#line 1511
    int chan_1;

#line 1511
    bool _S349;

#line 1511
    bool _S350;

#line 1511
    bool chooseEnv_0;

#line 1511
    bool _S351;

#line 1511
    bool _S352;

#line 1511
    bool suits_0;

#line 1511
    bool track_0;

#line 1511
    float dist_4;

#line 1511
    float vv_0;

#line 1511
    float us_0;

#line 1511
    float _S353;

#line 1511
    float _S354;

#line 1511
    float3 wi_6;

#line 1511
    float3 li_0;

#line 1511
    float _S355 = pf_0(20U, kernelContext_47);

#line 1511
    float _S356 = pf_0(21U, kernelContext_47);

#line 1511
    float _S357 = pf_0(22U, kernelContext_47);

    float3 _S358 = float3(_S355, _S356, _S357);

#line 1513
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1514
        alive_0 = kernelContext_47->params_0[int(28)] != 0U;

#line 1514
    }
    else
    {

#line 1514
        alive_0 = false;

#line 1514
    }
    uint _S359 = kernelContext_47->params_0[int(5)];
    uint emitterCount_0 = kernelContext_47->params_0[int(23)];
    bool hasEnv_0 = kernelContext_47->params_0[int(24)] > 0U;

#line 1517
    float wDist_0;

    if(hasEnv_0)
    {

#line 1519
        if(emitterCount_0 > 0U)
        {

#line 1519
            wDist_0 = 0.5f;

#line 1519
        }
        else
        {

#line 1519
            wDist_0 = 1.0f;

#line 1519
        }

#line 1519
    }
    else
    {

#line 1519
        wDist_0 = 0.0f;

#line 1519
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = st_2->rng_0;

#line 1521
    uint cls_4 = st_2->cls_0;

#line 1521
    float3 dir_2 = st_2->dir_0;

#line 1521
    float3 org_2 = st_2->org_0;

#line 1521
    int chan_2 = st_2->chan_0;

#line 1521
    uint once_0 = 0U;

#line 1521
    float3 thr_1 = st_2->thr_0;

#line 1528
    for(;;)
    {

#line 1528
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1528
            chan_1 = chan_2;

#line 1528
            alive_0 = true;

#line 1528
            break;
        }

#line 1528
        float wB_0;

#line 1528
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1532
                alive_0 = depth_4 == 0U;

#line 1532
            }
            else
            {

#line 1532
                alive_0 = false;

#line 1532
            }

#line 1532
            if(alive_0)
            {

#line 1532
                alive_0 = kernelContext_47->params_0[int(36)] != 0U;

#line 1532
            }
            else
            {

#line 1532
                alive_0 = false;

#line 1532
            }

#line 1532
            if(alive_0)
            {

#line 1532
                restirClear_0(pixel_9, kernelContext_47);

#line 1532
            }


            bool _S360 = depth_4 == 0U;

#line 1535
            if(_S360)
            {

#line 1535
                alive_0 = kernelContext_47->params_0[int(42)] != 0U;

#line 1535
            }
            else
            {

#line 1535
                alive_0 = false;

#line 1535
            }

#line 1535
            if(alive_0)
            {

#line 1535
                chan_1 = chan_2;

#line 1535
                alive_0 = false;


                break;
            }

#line 1538
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * _S358, kernelContext_47);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1547
                        alive_0 = depth_4 == 1U;

#line 1547
                    }
                    else
                    {

#line 1547
                        alive_0 = false;

#line 1547
                    }

#line 1547
                    if(alive_0)
                    {

#line 1547
                        wDist_0 = 1.0f;

#line 1547
                    }

#line 1547
                    float _S361 = envPdf_0(dir_2, kernelContext_47);

#line 1547
                    float pl_0 = wDist_0 * _S361;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1549
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1549
                    }
                    else
                    {

#line 1549
                        wDist_0 = 1.0f;

#line 1549
                    }

#line 1549
                    wB_0 = wDist_0;

#line 1545
                }
                else
                {

#line 1545
                    wB_0 = 1.0f;

#line 1545
                }

#line 1551
                if(_S360)
                {

#line 1551
                    float3 _S362 = envRadianceBilinear_0(dir_2, kernelContext_47);

#line 1551
                    envCol_0 = _S362;

#line 1551
                }
                else
                {

#line 1551
                    float3 _S363 = envRadiance_0(dir_2, kernelContext_47);

#line 1551
                    envCol_0 = _S363;

#line 1551
                }

#line 1551
                Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * envCol_0 * float3(wB_0) , kernelContext_47);

#line 1542
            }

#line 1542
            chan_1 = chan_2;

#line 1542
            alive_0 = false;

#line 1554
            break;
        }

#line 1554
        uint _S364 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;

#line 1557
        uint _S365 = hq_0->prim_0;
        uint tri_3 = kernelContext_47->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_47->instances_0[inst_5];
        uint i0_2 = kernelContext_47->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_47->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_47->indices_0[tri_3 + 2U] + vo_3;

#line 1562
        InstXform_0 _S366 = loadInstXform_0(inst_5 + 4U, kernelContext_47);

#line 1562
        float3 _S367 = vertexPos_0(i0_2, kernelContext_47);

#line 1562
        thread InstXform_0 _S368 = _S366;

#line 1562
        float3 _S369 = xformPoint_0(&_S368, _S367);

#line 1562
        float3 _S370 = vertexPos_0(i1_1, kernelContext_47);

#line 1562
        thread InstXform_0 _S371 = _S366;

#line 1562
        float3 _S372 = xformPoint_0(&_S371, _S370);

#line 1562
        float3 _S373 = vertexPos_0(i2_1, kernelContext_47);

#line 1562
        thread InstXform_0 _S374 = _S366;

#line 1562
        float3 _S375 = xformPoint_0(&_S374, _S373);

#line 1568
        float3 e1_1 = _S372 - _S369;
        float3 e2_1 = _S375 - _S369;
        float3 _S376 = cross(e1_1, e2_1);

#line 1570
        float3 nOut_0 = normalize(_S376);
        float3 wo_2 = - dir_2;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1573
            envCol_0 = nOut_0;

#line 1573
        }
        else
        {

#line 1573
            envCol_0 = - nOut_0;

#line 1573
        }

#line 1573
        float _S377 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_2 + dir_2 * float3(_S377) ;

#line 1576
        float b1_2;

#line 1576
        float b2_2;

#line 1582
        if(hq_0->hasBary_0)
        {

            float _S378 = hq_0->bary_0.y;

#line 1585
            b1_2 = hq_0->bary_0.x;

#line 1585
            b2_2 = _S378;

#line 1582
        }
        else
        {

#line 1589
            float3 e3_0 = hit_1 - _S369;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S379 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S380 = dot(e3_0, e1_1);

#line 1594
            float _S381 = dot(e3_0, e2_1);
            float _S382 = (d11_0 * _S381 - d12_0 * _S380) / _S379;

#line 1595
            b1_2 = (d22_0 * _S380 - d12_0 * _S381) / _S379;

#line 1595
            b2_2 = _S382;

#line 1582
        }

#line 1597
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1597
        uint lobeCls_0;

#line 1597
        float3 ns_2;

#line 1597
        float3 p_13;

#line 1597
        float3 n_13;

#line 1597
        float3 albedo_2;

        if(kernelContext_47->params_0[int(81)] != 0U)
        {

#line 1599
            float _S383 = opacityAt_0(_S364, _S365, float2(b1_2, b2_2), kernelContext_47);


            if(_S383 < 1.0f)
            {

#line 1602
                float _S384 = Rng_next_0(&rng_6);

#line 1602
                _S348 = _S384 >= _S383;

#line 1602
            }
            else
            {

#line 1602
                _S348 = false;

#line 1602
            }

#line 1602
            if(_S348)
            {
                uint miPass_0 = kernelContext_47->instances_0[inst_5 + 2U] * 36U;
                float volDens_0 = kernelContext_47->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1606
                    alive_0 = volDens_0 > 0.0f;

#line 1606
                }
                else
                {

#line 1606
                    alive_0 = false;

#line 1606
                }

#line 1606
                if(alive_0)
                {

#line 1606
                    alive_0 = outside_1;

#line 1606
                }
                else
                {

#line 1606
                    alive_0 = false;

#line 1606
                }

#line 1606
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_47->materials_0[miPass_0 + 28U], kernelContext_47->materials_0[miPass_0 + 29U], kernelContext_47->materials_0[miPass_0 + 30U]);
                    float3 _S385 = float3(1.0f) ;

#line 1609
                    float3 sigmaA_0 = ((_S385 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S386 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1610
                    k_6 = 0U;

#line 1610
                    ns_2 = _S386;

#line 1610
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1613
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1613
                            alive_0 = false;

#line 1613
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_2;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_47->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1622
                            bool _S387 = ((&wq_0)->next());

#line 1622
                            if(_S387)
                            {
                            }
                            else
                            {

#line 1622
                                break;
                            }

#line 1622
                        }
                        uint _S388 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1623
                        if(_S388 != 1U)
                        {

#line 1623
                            alive_0 = false;
                            break;
                        }

#line 1625
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S389 = ((&wq_0)->get_committed_instance_id());

#line 1627
                        uint _S390 = ((&wq_0)->get_committed_primitive_id());

#line 1627
                        float2 _S391 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1627
                        float _S392 = opacityAt_0(_S389, _S390, _S391, kernelContext_47);
                        if(_S392 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_2 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1631
                            ns_2 = wOrg_0;

#line 1631
                            wDist_0 = wDist_1;

#line 1613
                            continue;
                        }

#line 1613
                        alive_0 = true;

#line 1613
                        wDist_0 = wDist_1;

#line 1634
                        break;
                    }
                    if(alive_0)
                    {

#line 1636
                        p_13 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1636
                    }
                    else
                    {

#line 1636
                        p_13 = float3(0.0f) ;

#line 1636
                    }
                    if(hasEnv_0)
                    {

#line 1637
                        float3 _S393 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_47);

#line 1637
                        n_13 = _S393;

#line 1637
                    }
                    else
                    {

#line 1637
                        n_13 = _S358;

#line 1637
                    }

                    float3 _S394 = float3(0.0f) ;

#line 1639
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1640
                        if(lobeCls_0 < _S359)
                        {
                        }
                        else
                        {

#line 1640
                            albedo_2 = _S394;

#line 1640
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_47->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_47->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_47->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_47->lights_0[so_1 + 7U])))));
                            float _S395 = sWi_0.y;

#line 1646
                            if(_S395 > 0.0f)
                            {

#line 1646
                                bool _S396 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_47);

#line 1646
                                _S348 = !_S396;

#line 1646
                            }
                            else
                            {

#line 1646
                                _S348 = false;

#line 1646
                            }

#line 1646
                            if(_S348)
                            {

#line 1646
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_47->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_47->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_47->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_47->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S395)) , _S394, float3(0.2800000011920929f) );

#line 1646
                            }
                            else
                            {

#line 1646
                                albedo_2 = _S394;

#line 1646
                            }

#line 1651
                            break;
                        }

#line 1640
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1640
                    }

#line 1640
                    Parts_add_0(&st_2->parts_0, depth_4, cls_4, thr_1 * (_S385 - p_13) * (volAbs_0 * (float3(0.045000001788139343f)  * n_13 + albedo_2)), kernelContext_47);

#line 1656
                    if(!alive_0)
                    {

#line 1656
                        chan_1 = chan_2;

#line 1656
                        alive_0 = false;


                        break;
                    }

#line 1659
                    thr_1 = thr_1 * p_13;

#line 1606
                }

#line 1606
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 1606
                chan_1 = chan_2;

#line 1606
                alive_0 = true;

#line 1664
                break;
            }

#line 1599
        }

#line 1667
        float3 _S397 = offsetRayT_0(hit_1, envCol_0, _S377);
        bool _S398 = depth_4 == 1U;

#line 1668
        if(_S398)
        {

#line 1668
            _S348 = st_2->gi_0;

#line 1668
        }
        else
        {

#line 1668
            _S348 = false;

#line 1668
        }

#line 1668
        if(_S348)
        {

            uint _S399 = restirBase_0(pixel_9, kernelContext_47->params_0[int(6)] & 1U);

#line 1671
            k_6 = 0U;
            for(;;)
            {

#line 1672
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1672
                    break;
                }
                *(kernelContext_47->restir_0+(_S399 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_47->restir_0+(_S399 + 19U + k_6)) = envCol_0[k_6];

#line 1672
                k_6 = k_6 + 1U;

#line 1672
            }

#line 1677
            *(kernelContext_47->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((1U)));

#line 1668
        }

#line 1668
        float3 _S400 = vertexNormal_0(i0_2, kernelContext_47);

#line 1668
        float3 _S401 = vertexNormal_0(i1_1, kernelContext_47);

#line 1668
        float3 _S402 = vertexNormal_0(i2_1, kernelContext_47);

#line 1668
        float3 _S403 = float3(b0_1) ;

#line 1685
        float3 nsObj_1 = _S403 * _S400 + float3(b1_2)  * _S401 + float3(b2_2)  * _S402;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1687
            thread InstXform_0 _S404 = _S366;

#line 1687
            NormalXform_0 _S405 = makeNormalXform_0(&_S404);

#line 1687
            thread NormalXform_0 _S406 = _S405;

#line 1687
            float3 _S407 = xformNormal_0(&_S406, _S400);

#line 1687
            thread NormalXform_0 _S408 = _S405;

#line 1687
            float3 _S409 = xformNormal_0(&_S408, _S401);

#line 1687
            thread NormalXform_0 _S410 = _S405;

#line 1687
            float3 _S411 = xformNormal_0(&_S410, _S402);

#line 1693
            float3 ns_3 = normalize(_S403 * _S407 + float3(b1_2)  * _S409 + float3(b2_2)  * _S411);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1694
                ns_2 = - ns_3;

#line 1694
            }
            else
            {

#line 1694
                ns_2 = ns_3;

#line 1694
            }

#line 1694
            p_13 = offsetRayT_0(shadingPointOffset_0(hit_1, _S369, _S372, _S375, _S407, _S409, _S411, b1_2, b2_2, envCol_0), envCol_0, _S377);

#line 1687
        }
        else
        {

#line 1687
            ns_2 = nOut_0;

#line 1687
            p_13 = _S397;

#line 1687
        }

#line 1699
        if(outside_1)
        {

#line 1699
            n_13 = ns_2;

#line 1699
        }
        else
        {

#line 1699
            n_13 = - ns_2;

#line 1699
        }


        uint _S412 = inst_5 + 2U;

#line 1702
        uint mi_2 = kernelContext_47->instances_0[_S412] * 36U;
        float3 albedo_3 = float3(kernelContext_47->materials_0[mi_2], kernelContext_47->materials_0[mi_2 + 1U], kernelContext_47->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_47->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_47->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_47->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_47->materials_0[mi_2 + 13U]);
        float aniso_0 = clamp(kernelContext_47->materials_0[mi_2 + 32U], 0.0f, 1.0f);
        float anisoRot_0 = kernelContext_47->materials_0[mi_2 + 33U];
        uint texAniso_0 = uint(kernelContext_47->materials_0[mi_2 + 34U]);
        float2 _S413 = float2(1.0f) ;
        float3 _S414 = float3(1.0f) ;
        float3 _S415 = float3(1.0f, 0.5f, 1.0f);
        float3 _S416 = float3(0.0f) ;

#line 1715
        bool _S417;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0) > 0U)
        {

#line 1717
            _S417 = true;

#line 1717
        }
        else
        {

#line 1717
            _S417 = aniso_0 > 9.9999997473787516e-05f;

#line 1717
        }

#line 1717
        bool _S418;

#line 1717
        bool _S419;

#line 1717
        bool hasUvTg_0;

#line 1717
        float3 texEmission_0;

#line 1717
        float3 anisoTexVal_0;

#line 1717
        float3 n_14;

#line 1717
        float3 uvTg_0;

#line 1717
        float2 texRM_0;

#line 1717
        if(_S417)
        {
            uint _S420 = 2U * i0_2;

#line 1719
            float2 uv0_2 = float2(kernelContext_47->uvs_0[_S420], kernelContext_47->uvs_0[_S420 + 1U]);
            uint _S421 = 2U * i1_1;
            uint _S422 = 2U * i2_1;
            float2 _S423 = float2(kernelContext_47->uvs_0[_S421], kernelContext_47->uvs_0[_S421 + 1U]) - uv0_2;

#line 1722
            float2 _S424 = float2(kernelContext_47->uvs_0[_S422], kernelContext_47->uvs_0[_S422 + 1U]) - uv0_2;

#line 1722
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S423 + float2(b2_2)  * _S424;


            float _S425 = _S423.x;

#line 1725
            float _S426 = _S424.y;

#line 1725
            float _S427 = _S425 * _S426;

#line 1725
            float _S428 = _S423.y;

#line 1725
            float _S429 = _S424.x;

#line 1725
            float uvPerWorld_0 = sqrt(abs(_S427 - _S428 * _S429) / max(length(_S376), 9.99999968265522539e-21f));
            float _S430 = st_2->pathLen_0;

#line 1726
            float _S431 = pf_0(27U, kernelContext_47);

#line 1726
            float footprint_1 = _S430 * _S431 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1727
                float3 _S432 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_47);

#line 1727
                albedo_2 = albedo_3 * _S432;

#line 1727
            }
            else
            {

#line 1727
                albedo_2 = albedo_3;

#line 1727
            }

            if(texMR_0 > 0U)
            {

#line 1729
                float3 _S433 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_47);

#line 1729
                texRM_0 = _S433.yz;

#line 1729
            }
            else
            {

#line 1729
                texRM_0 = _S413;

#line 1729
            }

            if(texEm_0 > 0U)
            {

#line 1731
                float3 _S434 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_47);

#line 1731
                texEmission_0 = _S434;

#line 1731
            }
            else
            {

#line 1731
                texEmission_0 = _S414;

#line 1731
            }

            if(texAniso_0 > 0U)
            {

#line 1733
                float3 _S435 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_47);

#line 1733
                anisoTexVal_0 = _S435;

#line 1733
            }
            else
            {

#line 1733
                anisoTexVal_0 = _S415;

#line 1733
            }

            bool _S436 = texNm_1 > 0U;

#line 1735
            if(_S436)
            {

#line 1735
                _S418 = true;

#line 1735
            }
            else
            {

#line 1735
                _S418 = aniso_0 > 9.9999997473787516e-05f;

#line 1735
            }

#line 1735
            if(_S418)
            {

                float det_1 = _S427 - _S429 * _S428;

#line 1738
                float3 _S437 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S426)  - e2_1 * float3(_S428) ) / _S437;
                float3 dPdv_1 = (e2_1 * float3(_S425)  - e1_1 * float3(_S429) ) / _S437;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1742
                    _S419 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1742
                }
                else
                {

#line 1742
                    _S419 = false;

#line 1742
                }

#line 1742
                if(_S419)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S436)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1750
                            n_14 = - bt_2;

#line 1750
                        }
                        else
                        {

#line 1750
                            n_14 = bt_2;

#line 1750
                        }

#line 1750
                        float3 _S438 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_47);

                        float3 nt_1 = _S438 * float3(2.0f)  - float3(1.0f) ;
                        uint _S439 = mi_2 + 14U;

#line 1753
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_47->materials_0[_S439]))  * tg_3 + float3((nt_1.y * kernelContext_47->materials_0[_S439]))  * n_14 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1754
                            uvTg_0 = ns_4;

#line 1754
                        }
                        else
                        {

#line 1754
                            uvTg_0 = - ns_4;

#line 1754
                        }

#line 1754
                        n_14 = uvTg_0;

#line 1747
                    }
                    else
                    {

#line 1747
                        n_14 = n_13;

#line 1747
                    }

#line 1747
                    hasUvTg_0 = true;

#line 1747
                    uvTg_0 = tg_3;

#line 1742
                }
                else
                {

#line 1742
                    n_14 = n_13;

#line 1742
                    hasUvTg_0 = false;

#line 1742
                    uvTg_0 = _S416;

#line 1742
                }

#line 1735
            }
            else
            {

#line 1735
                n_14 = n_13;

#line 1735
                hasUvTg_0 = false;

#line 1735
                uvTg_0 = _S416;

#line 1735
            }

#line 1717
        }
        else
        {

#line 1717
            n_14 = n_13;

#line 1717
            texEmission_0 = _S414;

#line 1717
            texRM_0 = _S413;

#line 1717
            hasUvTg_0 = false;

#line 1717
            uvTg_0 = _S416;

#line 1717
            anisoTexVal_0 = _S415;

#line 1717
            albedo_2 = albedo_3;

#line 1717
        }

#line 1761
        float woN_0 = dot(n_14, wo_2);

#line 1761
        float3 n_15;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1762
            n_15 = normalize(n_14 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1762
        }
        else
        {

#line 1762
            n_15 = n_14;

#line 1762
        }


        float3 _S440 = float3(kernelContext_47->materials_0[mi_2 + 3U], kernelContext_47->materials_0[mi_2 + 4U], kernelContext_47->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1767
            uint _S441 = emitMask_0(_S364, kernelContext_47);

#line 1767
            uint _S442 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_47);

#line 1767
            _S418 = (_S441 & _S442) == 0U;

#line 1767
        }
        else
        {

#line 1767
            _S418 = false;

#line 1767
        }

#line 1767
        float3 le_1;

#line 1767
        if(_S418)
        {

#line 1767
            le_1 = _S416;

#line 1767
        }
        else
        {

#line 1767
            le_1 = _S440;

#line 1767
        }

#line 1767
        float3 _S443 = float3(0.0f) ;

#line 1767
        bool _S444;

        if(any(le_1 > _S443))
        {

            uint eb_0 = kernelContext_47->instances_0[inst_5 + 3U];
            if(st_2->misPrev_0)
            {

#line 1773
                _S419 = eb_0 != 0U;

#line 1773
            }
            else
            {

#line 1773
                _S419 = false;

#line 1773
            }

#line 1773
            if(_S419)
            {
                uint e_2 = (eb_0 - 1U + _S365) * 16U;
                float _S445 = max(abs(dot(nOut_0, dir_2)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1777
                    _S444 = _S398;

#line 1777
                }
                else
                {

#line 1777
                    _S444 = false;

#line 1777
                }

#line 1777
                if(_S444)
                {

#line 1777
                    wB_0 = 1.0f;

#line 1777
                }
                else
                {

#line 1777
                    wB_0 = 1.0f - wDist_0;

#line 1777
                }

#line 1777
                float pl_1 = wB_0 * kernelContext_47->emitters_0[e_2 + 13U] * _S377 * _S377 / (kernelContext_47->emitters_0[e_2 + 12U] * _S445);

#line 1777
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1773
            }
            else
            {

#line 1773
                wB_0 = 1.0f;

#line 1773
            }

#line 1780
            float3 _S446 = thr_1 * le_1 * float3(wB_0) ;

#line 1780
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S446, kernelContext_47);
            if(_S398)
            {

#line 1781
                _S444 = st_2->gi_0;

#line 1781
            }
            else
            {

#line 1781
                _S444 = false;

#line 1781
            }

#line 1781
            if(_S444)
            {


                uint _S447 = restirScratch_0(pixel_9) + 18U;

#line 1785
                k_6 = 0U;
                for(;;)
                {

#line 1786
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1786
                        break;
                    }

#line 1787
                    float device* _S448 = kernelContext_47->restir_0+(_S447 + k_6);

#line 1787
                    *_S448 = *_S448 + _S446[k_6];

#line 1786
                    k_6 = k_6 + 1U;

#line 1786
                }

#line 1781
            }

#line 1769
        }

#line 1790
        float metallic_1 = kernelContext_47->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_47->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_47->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_47->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_47->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1795
            _S419 = transmission_2 > 0.0f;

#line 1795
        }
        else
        {

#line 1795
            _S419 = false;

#line 1795
        }

#line 1795
        float eta_2;

#line 1795
        float sss_0;

#line 1795
        float3 thr_2;

#line 1795
        if(_S419)
        {


            if(chan_2 < int(0))
            {
                float _S449 = Rng_next_0(&rng_6);

#line 1801
                int _S450 = min(int(_S449 * 3.0f), int(2));
                if(_S450 == int(0))
                {

#line 1802
                    wB_0 = 1.0f;

#line 1802
                }
                else
                {

#line 1802
                    wB_0 = 0.0f;

#line 1802
                }

#line 1802
                if(_S450 == int(1))
                {

#line 1802
                    eta_2 = 1.0f;

#line 1802
                }
                else
                {

#line 1802
                    eta_2 = 0.0f;

#line 1802
                }

#line 1802
                if(_S450 == int(2))
                {

#line 1802
                    sss_0 = 1.0f;

#line 1802
                }
                else
                {

#line 1802
                    sss_0 = 0.0f;

#line 1802
                }

#line 1802
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1802
                chan_1 = _S450;

#line 1802
                thr_2 = thr_3;

#line 1799
            }
            else
            {

#line 1799
                chan_1 = chan_2;

#line 1799
                thr_2 = thr_1;

#line 1799
            }

#line 1799
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1795
        }
        else
        {

#line 1795
            wB_0 = ior_2;

#line 1795
            chan_1 = chan_2;

#line 1795
            thr_2 = thr_1;

#line 1795
        }

#line 1808
        if(_S398)
        {

#line 1808
            _S444 = st_2->gi_0;

#line 1808
        }
        else
        {

#line 1808
            _S444 = false;

#line 1808
        }

#line 1808
        bool _S451;

#line 1808
        if(_S444)
        {

#line 1808
            _S451 = transmission_2 > 0.0f;

#line 1808
        }
        else
        {

#line 1808
            _S451 = false;

#line 1808
        }

#line 1808
        if(_S451)
        {

#line 1809
            *(kernelContext_47->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((0U)));

#line 1808
        }

        float _S452 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1811
            eta_2 = wB_0;

#line 1811
        }
        else
        {

#line 1811
            eta_2 = 1.0f / wB_0;

#line 1811
        }

        if(sssCompiled_0)
        {

#line 1813
            sss_0 = kernelContext_47->materials_0[mi_2 + 24U];

#line 1813
        }
        else
        {

#line 1813
            sss_0 = 0.0f;

#line 1813
        }

#line 1813
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1814
            sssRad_1 = float3(kernelContext_47->materials_0[mi_2 + 25U], kernelContext_47->materials_0[mi_2 + 26U], kernelContext_47->materials_0[mi_2 + 27U]);

#line 1814
        }
        else
        {

#line 1814
            sssRad_1 = _S416;

#line 1814
        }
        float _S453 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1815
        bool _S454;
        if(sssCompiled_0)
        {

#line 1816
            _S454 = outside_1;

#line 1816
        }
        else
        {

#line 1816
            _S454 = false;

#line 1816
        }

#line 1816
        bool _S455;

#line 1816
        if(_S454)
        {

#line 1816
            _S455 = sss_0 > 0.0010000000474974513f;

#line 1816
        }
        else
        {

#line 1816
            _S455 = false;

#line 1816
        }

#line 1816
        bool _S456;

#line 1816
        if(_S455)
        {

#line 1816
            _S456 = _S453 > 9.9999997473787516e-06f;

#line 1816
        }
        else
        {

#line 1816
            _S456 = false;

#line 1816
        }

#line 1816
        bool _S457;

#line 1816
        if(_S456)
        {

#line 1816
            _S457 = metallic_1 < 0.99900001287460327f;

#line 1816
        }
        else
        {

#line 1816
            _S457 = false;

#line 1816
        }

#line 1816
        bool useRwSss_0;

#line 1816
        if(_S457)
        {

#line 1816
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1816
        }
        else
        {

#line 1816
            useRwSss_0 = false;

#line 1816
        }

#line 1816
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1817
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1817
        }
        else
        {

#line 1817
            sssEff_0 = 0.0f;

#line 1817
        }

        thread float3 T_2;

#line 1819
        thread float3 B_2;

#line 1819
        float alphaX_1;

#line 1819
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_15 * float3(dot(n_15, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S458 = normalize(tg_4);

#line 1829
                    T_2 = _S458;
                    B_2 = cross(n_15, _S458);

#line 1827
                }
                else
                {

#line 1834
                    basis_0(n_15, &T_2, &B_2);

#line 1827
                }

#line 1824
            }
            else
            {

#line 1839
                basis_0(n_15, &T_2, &B_2);

#line 1824
            }

#line 1841
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S459 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S460 = mapDir_1.x;

#line 1851
                    float _S461 = mapDir_1.y;

#line 1851
                    qLobe_0 = float2(cs_1 * _S460 - sn_0 * _S461, sn_0 * _S460 + cs_1 * _S461);

#line 1848
                }
                else
                {

#line 1848
                    qLobe_0 = _S459;

#line 1848
                }

#line 1848
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 1844
            }
            else
            {

#line 1844
                qLobe_0 = _S459;

#line 1844
                alphaX_1 = aniso_0;

#line 1844
            }

#line 1855
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_15, tRot_0);

#line 1857
            alphaX_1 = max(mix(_S452, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1822
        }
        else
        {

#line 1863
            basis_0(n_15, &T_2, &B_2);

#line 1863
            alphaX_1 = _S452;

#line 1822
        }

#line 1865
        float _S462 = max(dot(wo_2, n_15), 9.9999997473787516e-05f);

#line 1865
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S462);
        float fSel_1 = fresnelDielectric_0(_S462, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S452;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S452;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S452 * _S452));

#line 1877
        bool _S463;
        if(kernelContext_47->params_0[int(29)] != 0U)
        {

#line 1878
            _S463 = transmission_2 < 1.0f;

#line 1878
        }
        else
        {

#line 1878
            _S463 = false;

#line 1878
        }

#line 1878
        float _S464;
        if(_S463)
        {

#line 1879
            float _S465 = ggxAlbedo_0(_S462, alphaEff_0, kernelContext_47);

#line 1879
            _S464 = fSel_1 * _S465;

#line 1879
        }
        else
        {

#line 1879
            _S464 = fSel_1;

#line 1879
        }

#line 1878
        (&surf_3)->fSelEval_0 = _S464;

#line 1883
        (&surf_3)->tComp_0 = 1.0f;

#line 1883
        bool _S466;
        if(kernelContext_47->params_0[int(29)] != 0U)
        {

#line 1884
            _S466 = transmission_2 > 0.0f;

#line 1884
        }
        else
        {

#line 1884
            _S466 = false;

#line 1884
        }

#line 1884
        bool _S467;

#line 1884
        if(_S466)
        {

#line 1884
            _S467 = rough_1 > 0.0f;

#line 1884
        }
        else
        {

#line 1884
            _S467 = false;

#line 1884
        }

#line 1884
        if(_S467)
        {

#line 1884
            float _S468 = dielectricAlbedo_0(_S462, rough_1, wB_0, outside_1, kernelContext_47);
            (&surf_3)->tComp_0 = 1.0f / max(_S468, 0.10000000149011612f);

#line 1884
        }

#line 1884
        float _S469;


        if(outside_1)
        {

#line 1887
            _S469 = kernelContext_47->materials_0[mi_2 + 15U];

#line 1887
        }
        else
        {

#line 1887
            _S469 = 0.0f;

#line 1887
        }

#line 1887
        (&surf_3)->coat_0 = _S469;
        uint _S470 = mi_2 + 16U;

#line 1888
        (&surf_3)->coatAlpha_0 = max(kernelContext_47->materials_0[_S470] * kernelContext_47->materials_0[_S470], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S462, 1.5f);
        (&surf_3)->coatP_0 = _S469 * coatF_0;

#line 1890
        bool _S471;
        if(kernelContext_47->params_0[int(29)] != 0U)
        {

#line 1891
            _S471 = ((&surf_3)->coat_0) > 0.0f;

#line 1891
        }
        else
        {

#line 1891
            _S471 = false;

#line 1891
        }

#line 1891
        float _S472;
        if(_S471)
        {

#line 1892
            float _S473 = ggxAlbedo_0(_S462, (&surf_3)->coatAlpha_0, kernelContext_47);

#line 1892
            _S472 = (&surf_3)->coatP_0 * _S473;

#line 1892
        }
        else
        {

#line 1892
            _S472 = (&surf_3)->coatP_0;

#line 1892
        }

#line 1891
        (&surf_3)->coatAtten_0 = _S472;

#line 1891
        float3 _S474;


        if(outside_1)
        {

#line 1894
            _S474 = float3(kernelContext_47->materials_0[mi_2 + 18U], kernelContext_47->materials_0[mi_2 + 19U], kernelContext_47->materials_0[mi_2 + 20U]);

#line 1894
        }
        else
        {

#line 1894
            _S474 = _S416;

#line 1894
        }

#line 1894
        (&surf_3)->sheenColor_0 = _S474;
        float _S475 = max(_S474.x, max(_S474.y, _S474.z));
        float _S476 = max(kernelContext_47->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S476 * _S476;

#line 1897
        float _S477;
        if(_S475 > 0.0f)
        {

#line 1898
            float _S478 = sheenAlbedo_0(_S462, _S476, kernelContext_47);

#line 1898
            _S477 = _S475 * _S478;

#line 1898
        }
        else
        {

#line 1898
            _S477 = 0.0f;

#line 1898
        }

#line 1898
        (&surf_3)->sheenP_0 = _S477;

#line 1898
        bool _S479;

#line 1905
        if(sssCompiled_0)
        {

#line 1905
            _S479 = sssEff_0 > 0.0f;

#line 1905
        }
        else
        {

#line 1905
            _S479 = false;

#line 1905
        }

#line 1905
        float metallic_2;

#line 1905
        float transmission_3;

#line 1905
        float diffSurfaceShare_0;

#line 1905
        float neeSurfaceScale_0;

#line 1905
        float fSel_2;

#line 1905
        float pSssBranch_0;

#line 1905
        float3 p_14;

#line 1905
        float3 n_16;

#line 1905
        float3 woL_8;

#line 1905
        float3 ng_2;

#line 1905
        float3 hit_2;

#line 1905
        float3 thr_4;

#line 1905
        float3 albedo_4;

#line 1905
        if(_S479)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S480 = Rng_next_0(&rng_6);

#line 1909
            if(_S480 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1911
                thread float3 ngExit_1;

#line 1911
                thread float3 nExit_1;

#line 1911
                thread float3 rwThr_1;

#line 1911
                bool _S481 = randomWalkSss_0(_S364, hit_1, envCol_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_47);
                if(!_S481)
                {

#line 1912
                    alive_0 = false;

#line 1912
                    thr_1 = thr_2;
                    break;
                }


                float3 _S482 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S483 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 1925
                (&surf_3)->albedo_1 = _S414;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S416;

#line 1934
                metallic_2 = 0.0f;

#line 1934
                transmission_3 = 0.0f;

#line 1934
                p_14 = _S482;

#line 1934
                n_16 = nExit_1;

#line 1934
                woL_8 = _S483;

#line 1934
                diffSurfaceShare_0 = 1.0f;

#line 1934
                neeSurfaceScale_0 = 1.0f;

#line 1934
                ng_2 = ngExit_1;

#line 1934
                hit_2 = pExit_1;

#line 1934
                fSel_2 = 0.0f;

#line 1934
                pSssBranch_0 = 0.0f;

#line 1934
                thr_4 = thr_5;

#line 1934
                albedo_4 = _S414;

#line 1909
            }
            else
            {

#line 1939
                float _S484 = 1.0f - sssEff_0;
                float _S485 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 1940
                metallic_2 = metallic_1;

#line 1940
                transmission_3 = transmission_2;

#line 1940
                p_14 = p_13;

#line 1940
                n_16 = n_15;

#line 1940
                woL_8 = woL_7;

#line 1940
                diffSurfaceShare_0 = _S484;

#line 1940
                neeSurfaceScale_0 = _S485;

#line 1940
                ng_2 = envCol_0;

#line 1940
                hit_2 = hit_1;

#line 1940
                fSel_2 = fSel_1;

#line 1940
                pSssBranch_0 = pSssBranch_1;

#line 1940
                thr_4 = thr_2;

#line 1940
                albedo_4 = albedo_2;

#line 1909
            }

#line 1905
        }
        else
        {

#line 1905
            metallic_2 = metallic_1;

#line 1905
            transmission_3 = transmission_2;

#line 1905
            p_14 = p_13;

#line 1905
            n_16 = n_15;

#line 1905
            woL_8 = woL_7;

#line 1905
            diffSurfaceShare_0 = 1.0f;

#line 1905
            neeSurfaceScale_0 = 1.0f;

#line 1905
            ng_2 = envCol_0;

#line 1905
            hit_2 = hit_1;

#line 1905
            fSel_2 = fSel_1;

#line 1905
            pSssBranch_0 = 0.0f;

#line 1905
            thr_4 = thr_2;

#line 1905
            albedo_4 = albedo_2;

#line 1905
        }

#line 1905
        bool _S486;

#line 1946
        if(nrcCompiled_0)
        {

#line 1946
            _S486 = kernelContext_47->params_0[int(44)] != 0U;

#line 1946
        }
        else
        {

#line 1946
            _S486 = false;

#line 1946
        }

#line 1946
        bool _S487;

#line 1946
        if(_S486)
        {

#line 1946
            _S487 = _S398;

#line 1946
        }
        else
        {

#line 1946
            _S487 = false;

#line 1946
        }

#line 1946
        bool _S488;

#line 1946
        if(_S487)
        {

#line 1946
            _S488 = cls_4 == 0U;

#line 1946
        }
        else
        {

#line 1946
            _S488 = false;

#line 1946
        }

#line 1946
        bool _S489;

#line 1946
        if(_S488)
        {

#line 1946
            _S489 = !st_2->gi_0;

#line 1946
        }
        else
        {

#line 1946
            _S489 = false;

#line 1946
        }

#line 1946
        bool _S490;

#line 1946
        if(_S489)
        {

#line 1946
            bool _S491 = nrcFallback_0(pixel_9, kernelContext_47);

#line 1946
            _S490 = !_S491;

#line 1946
        }
        else
        {

#line 1946
            _S490 = false;

#line 1946
        }

#line 1946
        bool _S492;
        if(_S490)
        {

#line 1947
            _S492 = metallic_2 == 0.0f;

#line 1947
        }
        else
        {

#line 1947
            _S492 = false;

#line 1947
        }

#line 1947
        bool _S493;

#line 1947
        if(_S492)
        {

#line 1947
            _S493 = transmission_3 == 0.0f;

#line 1947
        }
        else
        {

#line 1947
            _S493 = false;

#line 1947
        }

#line 1947
        bool _S494;

#line 1947
        if(_S493)
        {

#line 1947
            _S494 = ((&surf_3)->coat_0) == 0.0f;

#line 1947
        }
        else
        {

#line 1947
            _S494 = false;

#line 1947
        }

#line 1947
        bool _S495;

#line 1947
        if(_S494)
        {

#line 1947
            _S495 = ((&surf_3)->sheenP_0) == 0.0f;

#line 1947
        }
        else
        {

#line 1947
            _S495 = false;

#line 1947
        }

#line 1947
        bool nrcCut_0;

#line 1947
        if(_S495)
        {

#line 1947
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 1947
        }
        else
        {

#line 1947
            nrcCut_0 = false;

#line 1947
        }

#line 1947
        k_6 = 0U;



        for(;;)
        {

#line 1951
            if(k_6 < _S359)
            {
            }
            else
            {

#line 1951
                break;
            }
            uint o_6 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_47->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_47->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_47->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_47->lights_0[o_6 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_47->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_47->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_47->lights_0[o_6 + 7U]))));

            bool virt_0 = kernelContext_47->lights_0[o_6] == 3U;
            if(virt_0)
            {

#line 1958
                if(alive_0)
                {

#line 1958
                    _S349 = depth_4 == 0U;

#line 1958
                }
                else
                {

#line 1958
                    _S349 = false;

#line 1958
                }

#line 1958
                _S349 = !_S349;

#line 1958
            }
            else
            {

#line 1958
                _S349 = false;

#line 1958
            }

#line 1958
            if(_S349)
            {

#line 1959
                k_6 = k_6 + 1U;

#line 1951
                continue;
            }

#line 1961
            uint _S496 = kernelContext_47->lights_0[o_6 + 14U];

#line 1961
            uint _S497 = recvMask_0(_S364, kernelContext_47);

#line 1961
            if((_S496 & _S497) == 0U)
            {

#line 1962
                k_6 = k_6 + 1U;

#line 1951
                continue;
            }

#line 1966
            if(kernelContext_47->lights_0[o_6] == 1U)
            {

#line 1966
                _S350 = true;

#line 1966
            }
            else
            {

#line 1966
                _S350 = virt_0;

#line 1966
            }

#line 1966
            if(_S350)
            {

#line 1966
                wi_6 = - normalize(vec_0);

#line 1966
                dist_4 = 1.00000001504746622e+30f;

#line 1966
                li_0 = col_0;

#line 1966
            }
            else
            {

#line 1974
                float3 toL_1 = vec_0 - p_14;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S498 = o_6 + 15U;

#line 1979
                if(kernelContext_47->lights_0[_S498] != 0U)
                {

#line 1979
                    float _S499 = iesFactor_0(kernelContext_47->lights_0[_S498] - 1U, - wi_7, kernelContext_47);

#line 1979
                    wi_6 = li_1 * float3(_S499) ;

#line 1979
                }
                else
                {

#line 1979
                    wi_6 = li_1;

#line 1979
                }

                if(kernelContext_47->lights_0[o_6] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_47->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_47->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_47->lights_0[o_6 + 10U])))), - wi_7) * (as_type<float>((kernelContext_47->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_47->lights_0[o_6 + 12U]))));

#line 1984
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 1981
                }
                else
                {

#line 1981
                    li_0 = wi_6;

#line 1981
                }

#line 1981
                wi_6 = wi_7;

#line 1981
                dist_4 = dist_5;

#line 1966
            }

#line 1988
            float c_12 = dot(n_16, wi_6);
            if(c_12 > 0.0f)
            {

#line 1989
                bool _S500 = occluded_0(p_14, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_47);


                if(alive_0)
                {

#line 1992
                    track_0 = depth_4 == 0U;

#line 1992
                }
                else
                {

#line 1992
                    track_0 = false;

#line 1992
                }
                bool _S501 = !_S500;

#line 1993
                if(_S501)
                {

#line 1993
                    chooseEnv_0 = true;

#line 1993
                }
                else
                {

#line 1993
                    chooseEnv_0 = track_0;

#line 1993
                }

#line 1993
                if(chooseEnv_0)
                {
                    float3 _S502 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 1995
                    thread Surface_0 _S503 = surf_3;

#line 1995
                    Lobes_0 _S504 = evalLobes_0(&_S503, woL_8, _S502, kernelContext_47);

#line 1995
                    thread Lobes_0 l_4 = _S504;
                    float3 _S505 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 1996
                    (&l_4)->diffuse_0 = _S505;
                    float3 cd_1 = thr_4 * _S505 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S501)
                    {

#line 1999
                        _S351 = !virt_0;

#line 1999
                    }
                    else
                    {

#line 1999
                        _S351 = false;

#line 1999
                    }

#line 1999
                    if(_S351)
                    {

#line 1999
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_47);

#line 1999
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2003
                            vv_0 = 0.0f;

#line 2003
                        }
                        else
                        {

#line 2003
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2003
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S500)
                        {

#line 2005
                            us_0 = 0.0f;

#line 2005
                        }
                        else
                        {

#line 2005
                            us_0 = vv_0;

#line 2005
                        }

#line 2005
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S506 = kernelContext_47->lights_0[o_6 + 13U];

#line 2006
                        float3 _S507 = float3(c_12) ;

#line 2006
                        float3 _S508 = cd_1 / _S507;

#line 2006
                        float3 _S509 = cs_2 / _S507;

#line 2006
                        if(_S500)
                        {

#line 2006
                            _S353 = 0.0f;

#line 2006
                        }
                        else
                        {

#line 2006
                            _S353 = 1.0f;

#line 2006
                        }

#line 2006
                        if(_S500)
                        {

#line 2006
                            _S354 = 0.0f;

#line 2006
                        }
                        else
                        {

#line 2006
                            _S354 = c_12;

#line 2006
                        }

#line 2006
                        addSlot_0(pixel_9, _S506, _S508, _S509, wi_6, _S353, _S354, kernelContext_47);

#line 2001
                    }

#line 1993
                }

#line 1989
            }
            else
            {

#line 2010
                if(!virt_0)
                {

#line 2010
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2010
                }
                else
                {

#line 2010
                    chooseEnv_0 = false;

#line 2010
                }

#line 2010
                if(chooseEnv_0)
                {

#line 2010
                    _S351 = metallic_2 < 1.0f;

#line 2010
                }
                else
                {

#line 2010
                    _S351 = false;

#line 2010
                }

#line 2010
                if(_S351)
                {

#line 2010
                    _S352 = _S452 >= 0.0020000000949949026f;

#line 2010
                }
                else
                {

#line 2010
                    _S352 = false;

#line 2010
                }

#line 2010
                if(_S352)
                {

#line 2010
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2010
                }
                else
                {

#line 2010
                    suits_0 = false;

#line 2010
                }

#line 2010
                if(suits_0)
                {

#line 2010
                    bool _S510 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S377), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_47);


                    if(!_S510)
                    {
                        float3 _S511 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2015
                        thread Surface_0 _S512 = surf_3;

#line 2015
                        float3 _S513 = evalTransmissive_0(&_S512, woL_8, _S511);
                        float3 ct_0 = thr_4 * _S513 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S443))
                        {

#line 2018
                            if(depth_4 == 0U)
                            {

#line 2018
                                lobeCls_0 = 2U;

#line 2018
                            }
                            else
                            {

#line 2018
                                lobeCls_0 = cls_4;

#line 2018
                            }

#line 2018
                            Parts_add_0(&st_2->parts_0, depth_4, lobeCls_0, ct_0, kernelContext_47);

#line 2017
                        }

#line 2013
                    }

#line 2010
                }

#line 1989
            }

#line 1951
            k_6 = k_6 + 1U;

#line 1951
        }

#line 2026
        uint _S514 = _S364 + 1U;

#line 2026
        uint objMat_4 = packObjMat_0(_S514, kernelContext_47->instances_0[_S412] + 1U);

#line 2026
        float _S515 = pf_0(11U, kernelContext_47);

#line 2026
        float _S516 = pf_0(15U, kernelContext_47);

#line 2026
        float _S517 = pf_0(19U, kernelContext_47);
        float3 camOrg_0 = float3(_S515, _S516, _S517);

#line 2027
        float _S518 = pf_0(10U, kernelContext_47);

#line 2027
        float _S519 = pf_0(14U, kernelContext_47);

#line 2027
        float _S520 = pf_0(18U, kernelContext_47);

        float _S521 = max(dot(p_14 - camOrg_0, - float3(_S518, _S519, _S520)), 0.0f);
        if(restirCompiled_0)
        {

#line 2030
            _S349 = depth_4 == 0U;

#line 2030
        }
        else
        {

#line 2030
            _S349 = false;

#line 2030
        }

#line 2030
        if(_S349)
        {

#line 2030
            _S350 = kernelContext_47->params_0[int(36)] != 0U;

#line 2030
        }
        else
        {

#line 2030
            _S350 = false;

#line 2030
        }

#line 2030
        bool _S522;

#line 2030
        bool reDI_0;

#line 2030
        bool refracted_0;

#line 2030
        if(_S350)
        {

#line 2030
            float _S523 = pf_0(3U, kernelContext_47);

            if(_S523 == 0.0f)
            {

#line 2032
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2032
            }
            else
            {

#line 2032
                chooseEnv_0 = false;

#line 2032
            }

#line 2032
            if(chooseEnv_0)
            {

#line 2032
                _S351 = sssEff_0 <= 0.0099999997764825821f;

#line 2032
            }
            else
            {

#line 2032
                _S351 = false;

#line 2032
            }

#line 2032
            if(_S351)
            {

#line 2032
                _S352 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2032
            }
            else
            {

#line 2032
                _S352 = false;

#line 2032
            }
            if(_S352)
            {

#line 2033
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2033
                    suits_0 = true;

#line 2033
                }
                else
                {

#line 2033
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2033
                }

#line 2033
            }
            else
            {

#line 2033
                suits_0 = false;

#line 2033
            }
            if(suits_0)
            {

#line 2034
                _S522 = (kernelContext_47->params_0[int(36)] & 1U) != 0U;

#line 2034
            }
            else
            {

#line 2034
                _S522 = false;

#line 2034
            }

#line 2034
            if(_S522)
            {

#line 2034
                reDI_0 = emitterCount_0 > 0U;

#line 2034
            }
            else
            {

#line 2034
                reDI_0 = false;

#line 2034
            }

            if(suits_0)
            {

#line 2036
                track_0 = (kernelContext_47->params_0[int(36)] & 2U) != 0U;

#line 2036
            }
            else
            {

#line 2036
                track_0 = false;

#line 2036
            }

#line 2036
            if(track_0)
            {

#line 2036
                refracted_0 = !alive_0;

#line 2036
            }
            else
            {

#line 2036
                refracted_0 = false;

#line 2036
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = refracted_0;
            if(suits_0)
            {

#line 2039
                restirGbuffer_0(pixel_9, p_14, n_16, _S521, (&surf_3)->alpha_1, objMat_4, kernelContext_47);


                if(refracted_0)
                {

#line 2042
                    thread Surface_0 _S524 = surf_3;

#line 2042
                    restirGIPrepare_0(pixel_9, objMat_4, p_14, n_16, _S521, &_S524, T_2, B_2, woL_8, &rng_6, kernelContext_47);

#line 2042
                }

#line 2039
            }
            else
            {

#line 2039
                restirClear_0(pixel_9, kernelContext_47);

#line 2039
            }

#line 2030
        }
        else
        {

#line 2030
            reDI_0 = false;

#line 2030
        }

#line 2048
        if(reDI_0)
        {

#line 2048
            uint _S525 = recvMask_0(_S364, kernelContext_47);

#line 2048
            thread Surface_0 _S526 = surf_3;

#line 2048
            RestirPick_0 _S527 = restirDI_0(pixel_9, _S525, objMat_4, p_14, n_16, _S521, &_S526, T_2, B_2, woL_8, &rng_6, kernelContext_47);


            if(_S527.valid_0)
            {


                uint _S528 = _S527.e_1 - 1U;

#line 2055
                uint _S529 = recvMask_0(_S364, kernelContext_47);

#line 2053
                thread float3 wi_8;

#line 2053
                thread float3 g_4;
                thread float dist_6;

#line 2054
                thread float cosi_5;

#line 2054
                thread float plsa_5;

#line 2054
                bool _S530 = restirLight_0(_S528, _S529, _S527.x_6, p_14, n_16, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_47);


                bool _S531 = !_S527.occ_0;

#line 2057
                if(_S531)
                {

#line 2057
                    chooseEnv_0 = true;

#line 2057
                }
                else
                {

#line 2057
                    chooseEnv_0 = alive_0;

#line 2057
                }

#line 2057
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2059
                    thread Surface_0 _S532 = surf_3;

#line 2059
                    float _S533 = restirMis_0(&_S532, woL_8, wiL_7, plsa_5);

#line 2059
                    thread Surface_0 _S534 = surf_3;

#line 2059
                    Lobes_0 _S535 = evalLobes_0(&_S534, woL_8, wiL_7, kernelContext_47);

#line 2059
                    float3 _S536 = float3((_S533 * _S527.W_0)) ;


                    float3 cd_2 = thr_4 * _S535.diffuse_0 * g_4 * _S536;
                    float3 cs_3 = thr_4 * _S535.specular_1 * g_4 * _S536;
                    if(_S531)
                    {

#line 2064
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_2 + cs_3, cd_2, cs_3, kernelContext_47);

#line 2064
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S527.occ_0)
                        {

#line 2070
                            dist_4 = 0.0f;

#line 2070
                        }
                        else
                        {

#line 2070
                            dist_4 = vv_1;

#line 2070
                        }

#line 2070
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S537 = cd_2 / float3(cosi_5) ;

#line 2071
                        float3 _S538 = cs_3 / float3(cosi_5) ;

#line 2071
                        float3 _S539 = wi_8;

#line 2071
                        if(_S527.occ_0)
                        {

#line 2071
                            vv_0 = 0.0f;

#line 2071
                        }
                        else
                        {

#line 2071
                            vv_0 = 1.0f;

#line 2071
                        }

#line 2071
                        if(_S527.occ_0)
                        {

#line 2071
                            us_0 = 0.0f;

#line 2071
                        }
                        else
                        {

#line 2071
                            us_0 = cosi_5;

#line 2071
                        }

#line 2071
                        addSlot_0(pixel_9, 3U, _S537, _S538, _S539, vv_0, us_0, kernelContext_47);

#line 2066
                    }

#line 2057
                }

#line 2051
            }

#line 2048
        }

#line 2078
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2079
            if(hasEnv_0)
            {

#line 2079
                dist_4 = 1.0f;

#line 2079
            }
            else
            {

#line 2079
                dist_4 = 0.0f;

#line 2079
            }

#line 2079
        }
        else
        {

#line 2079
            dist_4 = wDist_0;

#line 2079
        }
        if(hasEnv_0)
        {

#line 2080
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2080
        }
        else
        {

#line 2080
            chooseEnv_0 = false;

#line 2080
        }
        uint qmcPixelSeed_0 = pixel_9 ^ (kernelContext_47->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2082
            _S351 = !chooseEnv_0;

#line 2082
        }
        else
        {

#line 2082
            _S351 = false;

#line 2082
        }

#line 2082
        if(_S351)
        {

#line 2082
            _S352 = !reDI_0;

#line 2082
        }
        else
        {

#line 2082
            _S352 = false;

#line 2082
        }

#line 2082
        if(_S352)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_4 < 2U)
            {

#line 2086
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2086
            }
            else
            {

#line 2087
                float _S540 = Rng_next_0(&rng_6);

#line 2087
                float _S541 = Rng_next_0(&rng_6);

#line 2087
                qLobe_0 = float2(_S540, _S541);

#line 2086
            }


            float ub_1 = qLobe_0.y;

            uint e_3 = sampleAlias_0(kernelContext_47->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_8 = float3(kernelContext_47->emitters_0[e_3], kernelContext_47->emitters_0[e_3 + 1U], kernelContext_47->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_47->emitters_0[e_3 + 3U], kernelContext_47->emitters_0[e_3 + 4U], kernelContext_47->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_47->emitters_0[e_3 + 6U], kernelContext_47->emitters_0[e_3 + 7U], kernelContext_47->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(qLobe_0.x);

            float3 toL_2 = a_8 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_14;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_8, c_13 - a_8)), wi_9));
            float cosi_6 = dot(n_16, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 2103
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2103
            }
            else
            {

#line 2103
                suits_0 = false;

#line 2103
            }

#line 2103
            if(suits_0)
            {

#line 2103
                uint _S542 = (as_type<uint>((kernelContext_47->emitters_0[e_3 + 14U])));

#line 2103
                uint _S543 = recvMask_0(_S364, kernelContext_47);

#line 2103
                _S522 = (_S542 & _S543) != 0U;

#line 2103
            }
            else
            {

#line 2103
                _S522 = false;

#line 2103
            }

#line 2103
            if(_S522)
            {

#line 2103
                bool _S544 = occluded_0(p_14, wi_9, dist_7 * 0.99900001287460327f, kernelContext_47);


                if(alive_0)
                {

#line 2106
                    track_0 = depth_4 == 0U;

#line 2106
                }
                else
                {

#line 2106
                    track_0 = false;

#line 2106
                }
                bool _S545 = !_S544;

#line 2107
                if(_S545)
                {

#line 2107
                    refracted_0 = true;

#line 2107
                }
                else
                {

#line 2107
                    refracted_0 = track_0;

#line 2107
                }

#line 2107
                if(refracted_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_47->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_47->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 2110
                    thread Surface_0 _S546 = surf_3;

#line 2110
                    float _S547 = reflectivePdf_0(&_S546, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2112
                        vv_0 = 1.0f;

#line 2112
                    }
                    else
                    {

#line 2112
                        float _S548 = pl_2 * pl_2;

#line 2112
                        vv_0 = _S548 / (_S548 + _S547 * _S547);

#line 2112
                    }
                    float3 le_2 = float3(kernelContext_47->emitters_0[e_3 + 9U], kernelContext_47->emitters_0[e_3 + 10U], kernelContext_47->emitters_0[e_3 + 11U]);

#line 2113
                    thread Surface_0 _S549 = surf_3;

#line 2113
                    Lobes_0 _S550 = evalLobes_0(&_S549, woL_8, wiL_8, kernelContext_47);
                    thread Lobes_0 l_5 = _S550;
                    float3 _S551 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2115
                    (&l_5)->diffuse_0 = _S551;

#line 2115
                    float3 _S552 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S551 * le_2 / _S552 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S552 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S545)
                    {

#line 2118
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_47);

#line 2118
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S544)
                        {

#line 2124
                            us_0 = 0.0f;

#line 2124
                        }
                        else
                        {

#line 2124
                            us_0 = vv_2;

#line 2124
                        }

#line 2124
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2124
                        float3 _S553 = float3(cosi_6) ;
                        float3 _S554 = cd_3 / _S553;

#line 2125
                        float3 _S555 = cs_4 / _S553;

#line 2125
                        if(_S544)
                        {

#line 2125
                            _S353 = 0.0f;

#line 2125
                        }
                        else
                        {

#line 2125
                            _S353 = 1.0f;

#line 2125
                        }

#line 2125
                        if(_S544)
                        {

#line 2125
                            _S354 = 0.0f;

#line 2125
                        }
                        else
                        {

#line 2125
                            _S354 = cosi_6;

#line 2125
                        }

#line 2125
                        addSlot_0(pixel_9, 3U, _S554, _S555, wi_9, _S353, _S354, kernelContext_47);

#line 2120
                    }

#line 2107
                }

#line 2103
            }

#line 2082
        }

#line 2131
        if(chooseEnv_0)
        {

            if(depth_4 < 2U)
            {

#line 2134
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2134
            }
            else
            {

#line 2135
                float _S556 = Rng_next_0(&rng_6);

#line 2135
                float _S557 = Rng_next_0(&rng_6);

#line 2135
                qLobe_0 = float2(_S556, _S557);

#line 2134
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2141
            float3 _S558 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_47);

            float cosi_7 = dot(n_16, _S558);
            if(pdfE_0 > 0.0f)
            {

#line 2144
                suits_0 = cosi_7 > 0.0f;

#line 2144
            }
            else
            {

#line 2144
                suits_0 = false;

#line 2144
            }

#line 2144
            if(suits_0)
            {

#line 2144
                bool _S559 = occluded_0(p_14, _S558, 1.00000001504746622e+30f, kernelContext_47);


                if(alive_0)
                {

#line 2147
                    track_0 = depth_4 == 0U;

#line 2147
                }
                else
                {

#line 2147
                    track_0 = false;

#line 2147
                }
                bool _S560 = !_S559;

#line 2148
                if(_S560)
                {

#line 2148
                    _S522 = true;

#line 2148
                }
                else
                {

#line 2148
                    _S522 = track_0;

#line 2148
                }

#line 2148
                if(_S522)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S558, T_2), dot(_S558, B_2), cosi_7);

#line 2151
                    thread Surface_0 _S561 = surf_3;

#line 2151
                    float _S562 = reflectivePdf_0(&_S561, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2153
                        vv_0 = 1.0f;

#line 2153
                    }
                    else
                    {

#line 2153
                        float _S563 = pl_3 * pl_3;

#line 2153
                        vv_0 = _S563 / (_S563 + _S562 * _S562);

#line 2153
                    }

#line 2153
                    thread Surface_0 _S564 = surf_3;

#line 2153
                    Lobes_0 _S565 = evalLobes_0(&_S564, woL_8, wiL_9, kernelContext_47);
                    thread Lobes_0 l_6 = _S565;
                    float3 _S566 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2155
                    (&l_6)->diffuse_0 = _S566;

#line 2155
                    float3 _S567 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S566 * leE_0 / _S567 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S567 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S560)
                    {

#line 2158
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_47);

#line 2158
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_5);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S559)
                        {

#line 2164
                            us_0 = 0.0f;

#line 2164
                        }
                        else
                        {

#line 2164
                            us_0 = vv_3;

#line 2164
                        }

#line 2164
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_47->params_0[int(41)] == 0U)
                        {

#line 2165
                            float3 _S568 = float3(cosi_7) ;
                            float3 _S569 = cd_4 / _S568;

#line 2166
                            float3 _S570 = cs_5 / _S568;

#line 2166
                            if(_S559)
                            {

#line 2166
                                _S353 = 0.0f;

#line 2166
                            }
                            else
                            {

#line 2166
                                _S353 = 1.0f;

#line 2166
                            }

#line 2166
                            if(_S559)
                            {

#line 2166
                                _S354 = 0.0f;

#line 2166
                            }
                            else
                            {

#line 2166
                                _S354 = cosi_7;

#line 2166
                            }

#line 2166
                            addSlot_0(pixel_9, 3U, _S569, _S570, _S558, _S353, _S354, kernelContext_47);

#line 2165
                        }

#line 2160
                    }

#line 2148
                }

#line 2144
            }

#line 2131
        }

#line 2172
        if(nrcCut_0)
        {

            float3 _S571 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 2175
            float3 _S572 = nrcQuery_0(p_14, n_16, kernelContext_47);

#line 2175
            Parts_add_0(&st_2->parts_0, depth_4, cls_4, _S571 * _S572, kernelContext_47);

#line 2175
            alive_0 = false;

#line 2175
            thr_1 = thr_4;

            break;
        }



        bool _S573 = depth_4 < 2U;
        if(_S573)
        {

#line 2183
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 2183
        }
        else
        {

#line 2184
            float _S574 = Rng_next_0(&rng_6);

#line 2184
            float _S575 = Rng_next_0(&rng_6);

#line 2184
            qLobe_0 = float2(_S574, _S575);

#line 2183
        }

        float lobe_0 = qLobe_0.x;

#line 2185
        float2 qBsdf_0;

        if(_S573)
        {

#line 2187
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 2187
        }
        else
        {

#line 2188
            float _S576 = Rng_next_0(&rng_6);

#line 2188
            float _S577 = Rng_next_0(&rng_6);

#line 2188
            qBsdf_0 = float2(_S576, _S577);

#line 2187
        }

        float u1_4 = qBsdf_0.x;
        float u2_4 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2199
        if(sssCompiled_0)
        {

#line 2199
            suits_0 = pSssBranch_0 > 0.0f;

#line 2199
        }
        else
        {

#line 2199
            suits_0 = false;

#line 2199
        }

#line 2199
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S578 = pBase_0 * (1.0f - metallic_2);

#line 2207
            float pTrans_0 = _S578 * transmission_3;
            float pSpec_0 = _S578 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_9 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_0 = dot(woL_8, h_9);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_9 - woL_8;
                float _S579 = wiL_10.z;
                float3 _S580 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S579, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2216
                track_0 = _S579 > 0.0f;

#line 2216
                lobeCls_0 = 1U;

#line 2216
                refracted_0 = false;

#line 2216
                wi_6 = wiL_10;

#line 2216
                li_0 = _S580;

#line 2210
            }
            else
            {

#line 2218
                float _S581 = pCoat_0 + pSheen_0;

#line 2218
                if(uLobe_0 < _S581)
                {
                    float3 wiL_11 = cosineLocal_0(u1_4, u2_4);

                    float _S582 = wiL_11.z;

#line 2222
                    float3 _S583 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S582, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S582 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2222
                    track_0 = true;

#line 2222
                    lobeCls_0 = 1U;

#line 2222
                    refracted_0 = false;

#line 2222
                    wi_6 = wiL_11;

#line 2222
                    li_0 = _S583;

#line 2218
                }
                else
                {



                    float _S584 = _S581 + pMetal_0;

#line 2224
                    if(uLobe_0 < _S584)
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S452, u1_4, u2_4);
                        float woh_1 = dot(woL_8, h_10);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_10 - woL_8;
                        bool _S585 = (wiL_12.z) > 0.0f;
                        float3 _S586 = schlick_0(albedo_4, woh_1);

#line 2230
                        float _S587 = woL_8.z;

#line 2230
                        thread Surface_0 _S588 = surf_3;

#line 2230
                        float3 _S589 = multiscatterFactor_0(&_S588, _S587, kernelContext_47);

#line 2230
                        float3 _S590 = _S586 * _S589 * float3(G1Aniso_0(wiL_12, alphaX_1, _S452))  * float3(coatBaseScale_0) ;

#line 2230
                        track_0 = _S585;

#line 2230
                        lobeCls_0 = 1U;

#line 2230
                        refracted_0 = false;

#line 2230
                        wi_6 = wiL_12;

#line 2230
                        li_0 = _S590;

#line 2224
                    }
                    else
                    {

#line 2232
                        float _S591 = _S584 + pTrans_0;

#line 2232
                        if(uLobe_0 < _S591)
                        {
                            float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S452, u1_4, u2_4);
                            float woh_2 = dot(woL_8, h_11);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_11 - woL_8;

                                float3 _S592 = float3((G1Aniso_0(wiL_13, alphaX_1, _S452) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2240
                                track_0 = (wiL_13.z) > 0.0f;

#line 2240
                                lobeCls_0 = 1U;

#line 2240
                                refracted_0 = false;

#line 2240
                                wi_6 = wiL_13;

#line 2240
                                li_0 = _S592;

#line 2236
                            }
                            else
                            {

#line 2244
                                float r_7 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_7 * r_7 * (1.0f - woh_2 * woh_2);

#line 2245
                                float3 _S593 = float3(r_7) ;
                                float3 wiL_14 = - woL_8 * _S593 + float3((r_7 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_11;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2247
                                    _S522 = k_7 > 0.0f;

#line 2247
                                }
                                else
                                {

#line 2247
                                    _S522 = false;

#line 2247
                                }


                                float3 _S594 = albedo_4 * float3(G1Aniso_0(wiL_14, alphaX_1, _S452))  * _S593 * _S593 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2250
                                track_0 = _S522;

#line 2250
                                lobeCls_0 = 2U;

#line 2250
                                refracted_0 = true;

#line 2250
                                wi_6 = wiL_14;

#line 2250
                                li_0 = _S594;

#line 2236
                            }

#line 2232
                        }
                        else
                        {

#line 2253
                            if(uLobe_0 < (_S591 + pSpec_0))
                            {
                                float3 h_12 = sampleVndfAniso_0(woL_8, alphaX_1, _S452, u1_4, u2_4);
                                float woh_3 = dot(woL_8, h_12);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_12 - woL_8;

                                float3 _S595 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S452) * coatBaseScale_0)) ;

#line 2259
                                track_0 = (wiL_15.z) > 0.0f;

#line 2259
                                lobeCls_0 = 1U;

#line 2259
                                wi_6 = wiL_15;

#line 2259
                                li_0 = _S595;

#line 2253
                            }
                            else
                            {

#line 2263
                                float3 _S596 = cosineLocal_0(u1_4, u2_4);
                                float3 _S597 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2264
                                track_0 = true;

#line 2264
                                lobeCls_0 = 0U;

#line 2264
                                wi_6 = _S596;

#line 2264
                                li_0 = _S597;

#line 2253
                            }

#line 2253
                            refracted_0 = false;

#line 2232
                        }

#line 2224
                    }

#line 2218
                }

#line 2210
            }

#line 2199
        }
        else
        {

#line 2270
            if(_S573)
            {

#line 2270
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2270
                    _S522 = true;

#line 2270
                }
                else
                {

#line 2270
                    _S522 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2270
                }

#line 2270
            }
            else
            {

#line 2270
                _S522 = false;

#line 2270
            }

#line 2270
            float2 qLayer_0;
            if(_S522)
            {

#line 2271
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

#line 2271
            }
            else
            {

#line 2271
                qLayer_0 = float2(1.0f, 1.0f);

#line 2271
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2273
                if(_S573)
                {

#line 2273
                    vv_0 = qLayer_0.x;

#line 2273
                }
                else
                {

#line 2273
                    float _S598 = Rng_next_0(&rng_6);

#line 2273
                    vv_0 = _S598;

#line 2273
                }

#line 2273
            }
            else
            {

#line 2273
                vv_0 = 1.0f;

#line 2273
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2274
                if(_S573)
                {

#line 2274
                    us_0 = qLayer_0.y;

#line 2274
                }
                else
                {

#line 2274
                    float _S599 = Rng_next_0(&rng_6);

#line 2274
                    us_0 = _S599;

#line 2274
                }

#line 2274
            }
            else
            {

#line 2274
                us_0 = 1.0f;

#line 2274
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_4 = dot(woL_8, h_13);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_13 - woL_8;
                float _S600 = wiL_16.z;
                float3 _S601 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S600, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2281
                track_0 = _S600 > 0.0f;

#line 2281
                lobeCls_0 = 1U;

#line 2281
                refracted_0 = false;

#line 2281
                wi_6 = wiL_16;

#line 2281
                li_0 = _S601;

#line 2275
            }
            else
            {

#line 2283
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_4, u2_4);

                    float _S602 = wiL_17.z;

#line 2288
                    float3 _S603 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S602, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S602 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2288
                    track_0 = true;

#line 2288
                    lobeCls_0 = 1U;

#line 2288
                    refracted_0 = false;

#line 2288
                    wi_6 = wiL_17;

#line 2288
                    li_0 = _S603;

#line 2283
                }
                else
                {

#line 2290
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S452, u1_4, u2_4);
                        float woh_5 = dot(woL_8, h_14);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_14 - woL_8;
                        bool _S604 = (wiL_18.z) > 0.0f;
                        float3 _S605 = schlick_0(albedo_4, woh_5);

#line 2296
                        float _S606 = woL_8.z;

#line 2296
                        thread Surface_0 _S607 = surf_3;

#line 2296
                        float3 _S608 = multiscatterFactor_0(&_S607, _S606, kernelContext_47);

#line 2296
                        float3 _S609 = _S605 * _S608 * float3(G1Aniso_0(wiL_18, alphaX_1, _S452))  * float3(coatBaseScale_0) ;

#line 2296
                        track_0 = _S604;

#line 2296
                        lobeCls_0 = 1U;

#line 2296
                        refracted_0 = false;

#line 2296
                        wi_6 = wiL_18;

#line 2296
                        li_0 = _S609;

#line 2290
                    }
                    else
                    {

#line 2298
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S452, u1_4, u2_4);
                            float woh_6 = dot(woL_8, h_15);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_15 - woL_8;

                                float3 _S610 = float3((G1Aniso_0(wiL_19, alphaX_1, _S452) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2306
                                track_0 = (wiL_19.z) > 0.0f;

#line 2306
                                lobeCls_0 = 1U;

#line 2306
                                refracted_0 = false;

#line 2306
                                wi_6 = wiL_19;

#line 2306
                                li_0 = _S610;

#line 2302
                            }
                            else
                            {

#line 2310
                                float r_8 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_8 * r_8 * (1.0f - woh_6 * woh_6);

#line 2311
                                float3 _S611 = float3(r_8) ;
                                float3 wiL_20 = - woL_8 * _S611 + float3((r_8 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_15;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2313
                                    track_0 = k_8 > 0.0f;

#line 2313
                                }
                                else
                                {

#line 2313
                                    track_0 = false;

#line 2313
                                }



                                float3 _S612 = albedo_4 * float3(G1Aniso_0(wiL_20, alphaX_1, _S452))  * _S611 * _S611 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2317
                                lobeCls_0 = 2U;

#line 2317
                                refracted_0 = true;

#line 2317
                                wi_6 = wiL_20;

#line 2317
                                li_0 = _S612;

#line 2302
                            }

#line 2298
                        }
                        else
                        {

#line 2320
                            if(u3_1 < fSel_2)
                            {
                                float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S452, u1_4, u2_4);
                                float woh_7 = dot(woL_8, h_16);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_16 - woL_8;

                                float3 _S613 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S452) * coatBaseScale_0)) ;

#line 2326
                                track_0 = (wiL_21.z) > 0.0f;

#line 2326
                                lobeCls_0 = 1U;

#line 2326
                                wi_6 = wiL_21;

#line 2326
                                li_0 = _S613;

#line 2320
                            }
                            else
                            {

#line 2330
                                float3 _S614 = cosineLocal_0(u1_4, u2_4);
                                float3 _S615 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2331
                                track_0 = true;

#line 2331
                                lobeCls_0 = 0U;

#line 2331
                                wi_6 = _S614;

#line 2331
                                li_0 = _S615;

#line 2320
                            }

#line 2320
                            refracted_0 = false;

#line 2298
                        }

#line 2290
                    }

#line 2283
                }

#line 2275
            }

#line 2199
        }

#line 2335
        if(!track_0)
        {

#line 2335
            alive_0 = false;

#line 2335
            thr_1 = thr_4;
            break;
        }

#line 2336
        uint cls_5;
        if(depth_4 == 0U)
        {

#line 2337
            cls_5 = lobeCls_0;

#line 2337
        }
        else
        {

#line 2337
            cls_5 = cls_4;

#line 2337
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 2340
            vv_0 = 0.0f;

#line 2340
        }
        else
        {

#line 2340
            thread Surface_0 _S616 = surf_3;

#line 2340
            float _S617 = reflectivePdf_0(&_S616, woL_8, wi_6);

#line 2340
            vv_0 = _S617;

#line 2340
        }

#line 2340
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S514;

        float3 dir_3 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_16);

        float side_0 = dot(dir_3, ng_2);
        if(refracted_0)
        {

#line 2346
            _S522 = side_0 >= 0.0f;

#line 2346
        }
        else
        {

#line 2346
            _S522 = side_0 <= 0.0f;

#line 2346
        }

#line 2346
        if(_S522)
        {

#line 2346
            dir_2 = dir_3;

#line 2346
            cls_4 = cls_5;

#line 2346
            alive_0 = false;

#line 2346
            thr_1 = thr_4;
            break;
        }

#line 2347
        float3 _S618;
        if(side_0 > 0.0f)
        {

#line 2348
            _S618 = p_14;

#line 2348
        }
        else
        {

#line 2348
            _S618 = offsetRayT_0(hit_2, - ng_2, _S377);

#line 2348
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_47->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S619 = Rng_next_0(&rng_6);

#line 2354
            if(_S619 > pr_1)
            {

#line 2354
                org_2 = _S618;

#line 2354
                dir_2 = dir_3;

#line 2354
                cls_4 = cls_5;

#line 2354
                alive_0 = false;

#line 2354
                thr_1 = thr_6;
                break;
            }

#line 2355
            thr_1 = thr_6 / float3(pr_1) ;

#line 2351
        }
        else
        {

#line 2351
            thr_1 = thr_6;

#line 2351
        }

#line 1528
        uint _S620 = once_0 + 1U;

#line 1528
        cls_4 = cls_5;

#line 1528
        dir_2 = dir_3;

#line 1528
        org_2 = _S618;

#line 1528
        chan_2 = chan_1;

#line 1528
        once_0 = _S620;

#line 1528
    }

#line 2359
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 2365
        _S348 = st_2->gi_0;

#line 2365
    }
    else
    {

#line 2365
        _S348 = false;

#line 2365
    }

#line 2365
    if(_S348)
    {

        uint so_2 = restirScratch_0(pixel_9);

#line 2368
        k_6 = 0U;
        for(;;)
        {

#line 2369
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2369
                break;
            }
            *(kernelContext_47->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_47->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2369
            k_6 = k_6 + 1U;

#line 2369
        }

#line 2374
        *(kernelContext_47->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2365
    }

#line 2376
    return alive_0;
}


#line 2402
float3 giFinish_0(float3 pathTotal_0, uint pixel_10, KernelContext_0 thread* kernelContext_48)
{
    uint co_3 = restirBase_0(pixel_10, kernelContext_48->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_10);
    float wsum_5 = *(kernelContext_48->restir_0+so_3);
    float m_1 = *(kernelContext_48->restir_0+(so_3 + 1U)) + 1.0f;
    float _S621 = *(kernelContext_48->restir_0+(so_3 + 2U));
    float3 _S622 = float3(*(kernelContext_48->restir_0+(so_3 + 3U)), *(kernelContext_48->restir_0+(so_3 + 4U)), *(kernelContext_48->restir_0+(so_3 + 5U)));
    float3 _S623 = float3(*(kernelContext_48->restir_0+(so_3 + 6U)), *(kernelContext_48->restir_0+(so_3 + 7U)), *(kernelContext_48->restir_0+(so_3 + 8U)));
    float3 _S624 = float3(*(kernelContext_48->restir_0+(so_3 + 9U)), *(kernelContext_48->restir_0+(so_3 + 10U)), *(kernelContext_48->restir_0+(so_3 + 11U)));
    float3 _S625 = float3(*(kernelContext_48->restir_0+(so_3 + 12U)), *(kernelContext_48->restir_0+(so_3 + 13U)), *(kernelContext_48->restir_0+(so_3 + 14U)));
    float _S626 = *(kernelContext_48->restir_0+(so_3 + 15U));

#line 2413
    float _S627 = *(kernelContext_48->restir_0+(so_3 + 16U));

#line 2413
    float _S628 = *(kernelContext_48->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_48->restir_0+(so_3 + 18U)), *(kernelContext_48->restir_0+(so_3 + 19U)), *(kernelContext_48->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_48->restir_0+(so_3 + 21U));

#line 2415
    bool own_0;
    if((as_type<uint>((*(kernelContext_48->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2416
        own_0 = qPrev_1 > 0.0f;

#line 2416
    }
    else
    {

#line 2416
        own_0 = false;

#line 2416
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2417
    float pSel_2;

#line 2417
    float wsum_6;

#line 2417
    float W_1;

#line 2417
    float3 lSel_2;

#line 2417
    float3 cSel_2;

#line 2417
    float3 xSel_2;

#line 2417
    float3 nSel_2;

#line 2417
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
            (&r_9)->state_0 = pcg_0(pixel_10 ^ (pcg_0(kernelContext_48->params_0[int(6)] * 2246822507U + 4660U + kernelContext_48->params_0[int(43)] * 1759714724U)));
            float _S629 = Rng_next_0(&r_9);

#line 2429
            if((_S629 * wsum_7) < wOwn_0)
            {


                float3 _S630 = float3(*(kernelContext_48->restir_0+(co_3 + 16U)), *(kernelContext_48->restir_0+(co_3 + 17U)), *(kernelContext_48->restir_0+(co_3 + 18U)));
                float3 _S631 = float3(*(kernelContext_48->restir_0+(co_3 + 19U)), *(kernelContext_48->restir_0+(co_3 + 20U)), *(kernelContext_48->restir_0+(co_3 + 21U)));
                if(_S626 > 9.9999997473787516e-05f)
                {

#line 2435
                    pSel_2 = giTotal_0.x / _S626;

#line 2435
                }
                else
                {

#line 2435
                    pSel_2 = 0.0f;

#line 2435
                }

#line 2435
                if(_S627 > 9.9999997473787516e-05f)
                {

#line 2435
                    wsum_6 = giTotal_0.y / _S627;

#line 2435
                }
                else
                {

#line 2435
                    wsum_6 = 0.0f;

#line 2435
                }

#line 2435
                if(_S628 > 9.9999997473787516e-05f)
                {

#line 2435
                    W_1 = giTotal_0.z / _S628;

#line 2435
                }
                else
                {

#line 2435
                    W_1 = 0.0f;

#line 2435
                }

#line 2435
                float3 _S632 = float3(pSel_2, wsum_6, W_1);

#line 2435
                pSel_2 = pOwn_0;

#line 2435
                lSel_2 = _S632;

#line 2435
                cSel_2 = cOwn_0;

#line 2435
                xSel_2 = _S630;

#line 2435
                nSel_2 = _S631;

#line 2429
            }
            else
            {

#line 2429
                pSel_2 = _S621;

#line 2429
                lSel_2 = _S625;

#line 2429
                cSel_2 = _S622;

#line 2429
                xSel_2 = _S623;

#line 2429
                nSel_2 = _S624;

#line 2429
            }

#line 2429
            wsum_6 = wsum_7;

#line 2423
        }
        else
        {

#line 2423
            pSel_2 = _S621;

#line 2423
            lSel_2 = _S625;

#line 2423
            cSel_2 = _S622;

#line 2423
            xSel_2 = _S623;

#line 2423
            nSel_2 = _S624;

#line 2423
            wsum_6 = wsum_5;

#line 2423
        }

#line 2423
        result_0 = d0_0;

#line 2419
    }
    else
    {

#line 2440
        float3 result_1 = d0_0 + giTotal_0;

#line 2440
        pSel_2 = _S621;

#line 2440
        lSel_2 = _S625;

#line 2440
        cSel_2 = _S622;

#line 2440
        xSel_2 = _S623;

#line 2440
        nSel_2 = _S624;

#line 2440
        wsum_6 = wsum_5;

#line 2440
        result_0 = result_1;

#line 2419
    }

#line 2445
    if(pSel_2 > 0.0f)
    {

#line 2445
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2445
    }
    else
    {

#line 2445
        W_1 = 0.0f;

#line 2445
    }
    if(!isfinite(W_1))
    {

#line 2446
        own_0 = true;

#line 2446
    }
    else
    {

#line 2446
        own_0 = W_1 < 0.0f;

#line 2446
    }

#line 2446
    if(own_0)
    {

#line 2446
        own_0 = true;

#line 2446
    }
    else
    {

#line 2446
        own_0 = any(isnan(lSel_2));

#line 2446
    }

#line 2446
    if(own_0)
    {

#line 2446
        own_0 = true;

#line 2446
    }
    else
    {

#line 2446
        own_0 = any(isinf(lSel_2));

#line 2446
    }

#line 2446
    if(own_0)
    {


        float3 _S633 = float3(0.0f) ;

#line 2450
        W_1 = 0.0f;

#line 2450
        lSel_2 = _S633;

#line 2450
        pSel_2 = 0.0f;

#line 2446
    }

#line 2452
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2452
    uint k_9 = 0U;
    for(;;)
    {

#line 2453
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2453
            break;
        }
        *(kernelContext_48->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_48->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_48->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2453
        k_9 = k_9 + 1U;

#line 2453
    }

#line 2459
    *(kernelContext_48->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_48->restir_0+(co_3 + 26U)) = m_1;
    float device* _S634 = kernelContext_48->restir_0+(co_3 + 27U);

#line 2461
    if(pSel_2 > 0.0f)
    {

#line 2461
        k_9 = 1U;

#line 2461
    }
    else
    {

#line 2461
        k_9 = 0U;

#line 2461
    }

#line 2461
    *_S634 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_11, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_49)
{

#line 2467
    Parts_0 _S635 = st_3->parts_0;

#line 2467
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2470
        visLit_1 = st_3->visLit_0;

#line 2470
    }
    else
    {

#line 2470
        visLit_1 = 0.0f;

#line 2470
    }

#line 2470
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2471
        visTotal_1 = st_3->visTotal_0;

#line 2471
    }
    else
    {

#line 2471
        visTotal_1 = 0.0f;

#line 2471
    }

#line 2471
    float3 _S636 = (&st_3->parts_0)->total_0;

#line 2471
    bool _S637;

    if(restirCompiled_0)
    {

#line 2473
        _S637 = st_3->gi_0;

#line 2473
    }
    else
    {

#line 2473
        _S637 = false;

#line 2473
    }

#line 2473
    float3 radiance_0;

#line 2473
    if(_S637)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2478
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_11) + 22U)) = (as_type<float>((0U)));

#line 2477
        }

#line 2477
        float3 _S638 = giFinish_0(_S636, pixel_11, kernelContext_49);

#line 2477
        radiance_0 = _S638;

#line 2473
    }
    else
    {

#line 2473
        radiance_0 = _S636;

#line 2473
    }

#line 2481
    if(any(isnan(radiance_0)))
    {

#line 2481
        _S637 = true;

#line 2481
    }
    else
    {

#line 2481
        _S637 = any(isinf(radiance_0));

#line 2481
    }

#line 2481
    Parts_0 parts_1;

#line 2481
    if(_S637)
    {
        float3 _S639 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2484
            (&parts_1)->total_0 = _S639;

#line 2484
            (&parts_1)->directDiffuse_0 = _S639;

#line 2484
            (&parts_1)->indirectDiffuse_0 = _S639;

#line 2484
            (&parts_1)->specular_0 = _S639;

#line 2484
            (&parts_1)->transmission_0 = _S639;

#line 2484
            (&parts_1)->emission_0 = _S639;

#line 2484
            visLit_1 = 0.0f;

#line 2484
            visTotal_1 = 0.0f;

#line 2484
        }
        else
        {

#line 2484
            parts_1 = _S635;

#line 2484
        }

#line 2484
        radiance_0 = _S639;

#line 2481
    }
    else
    {

#line 2481
        parts_1 = _S635;

#line 2481
    }

#line 2492
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_49->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S640 = 3U * pixel_11;

#line 2496
        float device* _S641 = kernelContext_49->pixelStats_0+_S640;

#line 2496
        *_S641 = *_S641 + 1.0f;
        float device* _S642 = kernelContext_49->pixelStats_0+(_S640 + 1U);

#line 2497
        *_S642 = *_S642 + l_7;
        float device* _S643 = kernelContext_49->pixelStats_0+(_S640 + 2U);

#line 2498
        *_S643 = *_S643 + l_7 * l_7;

#line 2493
    }

#line 2501
    if(lightingCompiled_0)
    {

#line 2501
        _S637 = kernelContext_49->params_0[int(28)] != 0U;

#line 2501
    }
    else
    {

#line 2501
        _S637 = false;

#line 2501
    }

#line 2501
    if(_S637)
    {
        uint lo_1 = 65U * pixel_11;

#line 2469
        Parts_0 _S644 = parts_1;

#line 2504
        float3 _S645 = float3(0.0f) ;

#line 2504
        if(any((parts_1.directDiffuse_0) != _S645))
        {
            float device* _S646 = kernelContext_49->lighting_0+lo_1;

#line 2506
            *_S646 = *_S646 + _S644.directDiffuse_0.x;
            float device* _S647 = kernelContext_49->lighting_0+(lo_1 + 1U);

#line 2507
            *_S647 = *_S647 + _S644.directDiffuse_0.y;
            float device* _S648 = kernelContext_49->lighting_0+(lo_1 + 2U);

#line 2508
            *_S648 = *_S648 + _S644.directDiffuse_0.z;

#line 2504
        }

#line 2469
        Parts_0 _S649 = parts_1;

#line 2510
        if(any((parts_1.indirectDiffuse_0) != _S645))
        {
            float device* _S650 = kernelContext_49->lighting_0+(lo_1 + 3U);

#line 2512
            *_S650 = *_S650 + _S649.indirectDiffuse_0.x;
            float device* _S651 = kernelContext_49->lighting_0+(lo_1 + 4U);

#line 2513
            *_S651 = *_S651 + _S649.indirectDiffuse_0.y;
            float device* _S652 = kernelContext_49->lighting_0+(lo_1 + 5U);

#line 2514
            *_S652 = *_S652 + _S649.indirectDiffuse_0.z;

#line 2510
        }

#line 2469
        Parts_0 _S653 = parts_1;

#line 2516
        if(any((parts_1.specular_0) != _S645))
        {
            float device* _S654 = kernelContext_49->lighting_0+(lo_1 + 6U);

#line 2518
            *_S654 = *_S654 + _S653.specular_0.x;
            float device* _S655 = kernelContext_49->lighting_0+(lo_1 + 7U);

#line 2519
            *_S655 = *_S655 + _S653.specular_0.y;
            float device* _S656 = kernelContext_49->lighting_0+(lo_1 + 8U);

#line 2520
            *_S656 = *_S656 + _S653.specular_0.z;

#line 2516
        }

#line 2469
        Parts_0 _S657 = parts_1;

#line 2522
        if(any((parts_1.transmission_0) != _S645))
        {
            float device* _S658 = kernelContext_49->lighting_0+(lo_1 + 9U);

#line 2524
            *_S658 = *_S658 + _S657.transmission_0.x;
            float device* _S659 = kernelContext_49->lighting_0+(lo_1 + 10U);

#line 2525
            *_S659 = *_S659 + _S657.transmission_0.y;
            float device* _S660 = kernelContext_49->lighting_0+(lo_1 + 11U);

#line 2526
            *_S660 = *_S660 + _S657.transmission_0.z;

#line 2522
        }

#line 2469
        Parts_0 _S661 = parts_1;

#line 2528
        if(any((parts_1.emission_0) != _S645))
        {
            float device* _S662 = kernelContext_49->lighting_0+(lo_1 + 12U);

#line 2530
            *_S662 = *_S662 + _S661.emission_0.x;
            float device* _S663 = kernelContext_49->lighting_0+(lo_1 + 13U);

#line 2531
            *_S663 = *_S663 + _S661.emission_0.y;
            float device* _S664 = kernelContext_49->lighting_0+(lo_1 + 14U);

#line 2532
            *_S664 = *_S664 + _S661.emission_0.z;

#line 2528
        }

#line 2534
        if(visLit_1 != 0.0f)
        {

#line 2535
            float device* _S665 = kernelContext_49->lighting_0+(lo_1 + 15U);

#line 2535
            *_S665 = *_S665 + visLit_1;

#line 2534
        }

        if(visTotal_1 != 0.0f)
        {

#line 2537
            float device* _S666 = kernelContext_49->lighting_0+(lo_1 + 16U);

#line 2537
            *_S666 = *_S666 + visTotal_1;

#line 2536
        }

#line 2501
    }

#line 2539
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]])
{

#line 9
    thread KernelContext_0 kernelContext_50;

#line 9
    (&kernelContext_50)->params_0 = params_1;

#line 9
    (&kernelContext_50)->accum_0 = accum_1;

#line 9
    (&kernelContext_50)->pixelStats_0 = pixelStats_1;

#line 9
    (&kernelContext_50)->scene_0 = scene_1;

#line 9
    (&kernelContext_50)->restir_0 = restir_2;

#line 9
    (&kernelContext_50)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_50)->instances_0 = instances_1;

#line 9
    (&kernelContext_50)->indices_0 = indices_1;

#line 9
    (&kernelContext_50)->positions_0 = positions_1;

#line 9
    (&kernelContext_50)->materials_0 = materials_1;

#line 9
    (&kernelContext_50)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_50)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_50)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_50)->lights_0 = lights_1;

#line 9
    (&kernelContext_50)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_50)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_50)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_50)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_50)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_50)->envCond_0 = envCond_1;

    uint _S667 = tid_0.x;

#line 11
    bool ran_0;

#line 11
    if(_S667 >= params_1[int(0)])
    {

#line 11
        ran_0 = true;

#line 11
    }
    else
    {

#line 11
        ran_0 = (tid_0.y) >= ((&kernelContext_50)->params_0)[int(1)];

#line 11
    }

#line 11
    if(ran_0)
    {

#line 12
        return;
    }

#line 13
    uint _S668 = tid_0.y;

#line 13
    uint pixel_12 = _S668 * (&kernelContext_50)->params_0[int(0)] + _S667;
    uint o_7 = 3U * pixel_12;
    uint _S669 = o_7 + 1U;

#line 15
    uint _S670 = o_7 + 2U;

#line 15
    thread float3 accRad_1 = float3(*((&kernelContext_50)->accum_0+o_7), *((&kernelContext_50)->accum_0+_S669), *((&kernelContext_50)->accum_0+_S670));

#line 15
    ran_0 = false;

#line 15
    uint k_10 = 0U;

    for(;;)
    {

#line 17
        if(k_10 < ((&kernelContext_50)->params_0)[int(35)])
        {
        }
        else
        {

#line 17
            break;
        }

#line 17
        bool _S671;

        if((&kernelContext_50)->params_0[int(32)] != 0U)
        {

#line 19
            bool _S672 = pixelActive_0(pixel_12, &kernelContext_50);

#line 19
            _S671 = !_S672;

#line 19
        }
        else
        {

#line 19
            _S671 = false;

#line 19
        }

#line 19
        if(_S671)
        {

#line 20
            break;
        }

#line 21
        uint sampleIdx_2 = (&kernelContext_50)->params_0[int(6)] + k_10;

#line 21
        PathState_0 _S673 = generatePathFor_0(_S667, _S668, sampleIdx_2, &kernelContext_50);
        thread PathState_0 st_4 = _S673;

#line 22
        uint depth_5 = 0U;
        for(;;)
        {

#line 23
            if(depth_5 < ((&kernelContext_50)->params_0)[int(7)])
            {
            }
            else
            {

#line 23
                break;
            }

#line 23
            Hit_0 _S674 = traceClosest_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_50);

#line 23
            thread Hit_0 _S675 = _S674;

#line 23
            bool _S676 = shadePath_0(&st_4, &_S675, depth_5, pixel_12, sampleIdx_2, &kernelContext_50);

            if(!_S676)
            {

#line 26
                break;
            }

#line 23
            depth_5 = depth_5 + 1U;

#line 23
        }

#line 23
        thread PathState_0 _S677 = st_4;

#line 23
        finishPathInto_0(&_S677, pixel_12, &accRad_1, &kernelContext_50);

#line 17
        uint _S678 = k_10 + 1U;

#line 17
        ran_0 = true;

#line 17
        k_10 = _S678;

#line 17
    }

#line 31
    if(ran_0)
    {
        *((&kernelContext_50)->accum_0+o_7) = accRad_1.x;
        *((&kernelContext_50)->accum_0+_S669) = accRad_1.y;
        *((&kernelContext_50)->accum_0+_S670) = accRad_1.z;

#line 31
    }

#line 37
    return;
}

