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
            

#line 106 "shaders/include/pt_core.slang"
constant array<uint2, int(8)> LATTICE_0 = { { uint2(3242174889U, 2447445413U), uint2(2654435769U, 1779033703U), uint2(3144134277U, 1013904242U), uint2(2773480762U, 1359893119U), uint2(2600822924U, 528734635U), uint2(1541459225U, 3518319154U), uint2(2734261102U, 1313084713U), uint2(1899447441U, 3049323471U) } };

#line 15 "shaders/include/wf_state.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* counts_0;
    uint device* queueIn_0;
    uint device* state_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* hits_0;
};


#line 96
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
    bool restir_0;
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
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 795
    float _S5 = pf_0(2U, kernelContext_2);

    float _S6 = float(w_1);

#line 797
    float _S7 = float(h_0);

#line 797
    float aspect_0 = _S6 / _S7;
    float _S8 = 2.0f * (float(px_0) + qPix_0.x) / _S6 - 1.0f;

#line 798
    float _S9 = pf_0(39U, kernelContext_2);

#line 798
    float u_0 = (_S8 + _S9) * aspect_0 * _S5;
    float _S10 = 1.0f - 2.0f * (float(py_0) + qPix_0.y) / _S7;

#line 799
    float _S11 = pf_0(40U, kernelContext_2);

#line 799
    float v_1 = (_S10 + _S11) * _S5;
    float3 _S12 = float3(0.0f) ;

#line 800
    float _S13 = pf_0(3U, kernelContext_2);

#line 800
    float3 lens_0;

#line 800
    float3 dc_0;


    if(_S13 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        float3 _S14 = float3(u_0, v_1, -1.0f);

#line 806
        float _S15 = pf_0(4U, kernelContext_2);
        float lensR_0 = _S13 * sqrt(qLens_0.x);
        float lensA_0 = 6.2831854820251465f * qLens_0.y;
        float3 lens_1 = float3(lensR_0 * cos(lensA_0), lensR_0 * sin(lensA_0), 0.0f);
        float3 _S16 = normalize(_S14 * float3(_S15)  - lens_1);

#line 810
        lens_0 = lens_1;

#line 810
        dc_0 = _S16;

#line 803
    }
    else
    {

#line 814
        float3 _S17 = normalize(float3(u_0, v_1, -1.0f));

#line 814
        lens_0 = _S12;

#line 814
        dc_0 = _S17;

#line 803
    }

#line 816
    thread PathState_0 s_1;

#line 816
    float _S18 = pf_0(98U, kernelContext_2);

    if(_S18 > 0.0f)
    {
        float _S19 = Rng_next_0(&rng_1);

#line 820
        float st_0 = _S19 * _S18;

#line 820
        float _S20 = pf_0(9U, kernelContext_2);

#line 820
        float _S21 = pf_0(13U, kernelContext_2);

#line 820
        float _S22 = pf_0(17U, kernelContext_2);

#line 827
        float3 _S23 = float3(_S20, _S21, _S22);

#line 827
        float _S24 = pf_0(87U, kernelContext_2);

#line 827
        float _S25 = pf_0(91U, kernelContext_2);

#line 827
        float _S26 = pf_0(95U, kernelContext_2);

        float3 _S27 = float3(st_0) ;

#line 826
        float3 cy_0 = mix(_S23, float3(_S24, _S25, _S26), _S27);

#line 826
        float _S28 = pf_0(10U, kernelContext_2);

#line 826
        float _S29 = pf_0(14U, kernelContext_2);

#line 826
        float _S30 = pf_0(18U, kernelContext_2);

#line 832
        float3 _S31 = float3(_S28, _S29, _S30);

#line 832
        float _S32 = pf_0(88U, kernelContext_2);

#line 832
        float _S33 = pf_0(92U, kernelContext_2);

#line 832
        float _S34 = pf_0(96U, kernelContext_2);

#line 831
        float3 cz_0 = mix(_S31, float3(_S32, _S33, _S34), _S27);

#line 831
        float _S35 = pf_0(11U, kernelContext_2);

#line 831
        float _S36 = pf_0(15U, kernelContext_2);

#line 831
        float _S37 = pf_0(19U, kernelContext_2);

#line 837
        float3 _S38 = float3(_S35, _S36, _S37);

#line 837
        float _S39 = pf_0(89U, kernelContext_2);

#line 837
        float _S40 = pf_0(93U, kernelContext_2);

#line 837
        float _S41 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S38, float3(_S39, _S40, _S41), _S27);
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
            uint _S42 = 4U * r_0;

#line 851
            uint _S43 = 8U + _S42;

#line 851
            uint _S44 = 9U + _S42;

#line 851
            uint _S45 = 10U + _S42;

#line 851
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S43]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S44]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S45]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S42])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S43]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S44]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S45]))) * dc_0.z;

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
    (&s_1)->rng_0 = (&rng_1)->state_1;
    (&s_1)->cls_0 = 0U;
    (&s_1)->chan_0 = int(-1);
    (&s_1)->pathLen_0 = 0.0f;
    (&s_1)->misPrev_0 = false;
    (&s_1)->restir_0 = false;
    (&s_1)->gi_0 = false;
    (&s_1)->qPrev_0 = 0.0f;
    (&s_1)->prevInst_0 = 0U;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;

#line 867
    (&(&s_1)->parts_0)->total_0 = _S12;

#line 867
    (&(&s_1)->parts_0)->directDiffuse_0 = _S12;

#line 867
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S12;

#line 867
    (&(&s_1)->parts_0)->specular_0 = _S12;

#line 867
    (&(&s_1)->parts_0)->transmission_0 = _S12;

#line 867
    (&(&s_1)->parts_0)->emission_0 = _S12;

    return s_1;
}


#line 2379
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2379
    PathState_0 _S46 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2379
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


#line 776 "shaders/include/pt_core.slang"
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
Hit_0 traceClosest_0(float3 org_1, float3 dir_1, KernelContext_0 thread* kernelContext_7)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = 1.00000001504746622e+30f;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_7->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 881
        bool _S51 = ((&q_0)->next());

#line 881
        if(_S51)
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
    uint _S52 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 883
    bool _S53 = _S52 == 1U;

#line 883
    (&h_1)->hit_0 = _S53;

#line 883
    uint _S54;
    if(_S53)
    {

#line 884
        uint _S55 = ((&q_0)->get_committed_instance_id());

#line 884
        _S54 = _S55;

#line 884
    }
    else
    {

#line 884
        _S54 = 0U;

#line 884
    }

#line 884
    (&h_1)->inst_0 = _S54;
    if((&h_1)->hit_0)
    {

#line 885
        uint _S56 = ((&q_0)->get_committed_primitive_id());

#line 885
        _S54 = _S56;

#line 885
    }
    else
    {

#line 885
        _S54 = 0U;

#line 885
    }

#line 885
    (&h_1)->prim_0 = _S54;

#line 885
    float _S57;
    if((&h_1)->hit_0)
    {

#line 886
        float _S58 = ((&q_0)->get_committed_distance());

#line 886
        _S57 = _S58;

#line 886
    }
    else
    {

#line 886
        _S57 = 0.0f;

#line 886
    }

#line 886
    (&h_1)->t_0 = _S57;

#line 886
    float2 _S59;
    if((&h_1)->hit_0)
    {

#line 887
        float2 _S60 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 887
        _S59 = _S60;

#line 887
    }
    else
    {

#line 887
        _S59 = float2(0.0f) ;

#line 887
    }

#line 887
    (&h_1)->bary_0 = _S59;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 6 "shaders/wf_extend.slang"
[[kernel]] void wf_extend(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* hits_1 [[buffer(21)]])
{

#line 6
    thread KernelContext_0 kernelContext_8;

#line 6
    (&kernelContext_8)->params_0 = params_1;

#line 6
    (&kernelContext_8)->counts_0 = counts_1;

#line 6
    (&kernelContext_8)->queueIn_0 = queueIn_1;

#line 6
    (&kernelContext_8)->state_0 = state_2;

#line 6
    (&kernelContext_8)->scene_0 = scene_1;

#line 6
    (&kernelContext_8)->hits_0 = hits_1;

    uint d_0 = params_1[int(30)];
    uint i_2 = tid_0.x;
    if(i_2 >= (*(counts_1+d_0)))
    {

#line 11
        return;
    }

#line 11
    uint _S61 = queuedPath_0(i_2, d_0, &kernelContext_8);

#line 11
    float3 org_2;

#line 11
    float3 dir_2;


    if(d_0 == 0U)
    {
        uint _S62 = _S61 % (&kernelContext_8)->params_0[int(0)];

#line 16
        uint _S63 = _S61 / (&kernelContext_8)->params_0[int(0)];

#line 16
        PathState_0 _S64 = generatePath_0(_S62, _S63, &kernelContext_8);

#line 16
        org_2 = _S64.org_0;

#line 16
        dir_2 = _S64.dir_0;

#line 14
    }
    else
    {

#line 14
        float3 _S65 = get3_0(0U, _S61, &kernelContext_8);

#line 14
        float3 _S66 = get3_0(3U, _S61, &kernelContext_8);

#line 14
        org_2 = _S65;

#line 14
        dir_2 = _S66;

#line 14
    }

#line 14
    Hit_0 _S67 = traceClosest_0(org_2, dir_2, &kernelContext_8);

#line 26
    uint _S68 = 4U * _S61;

#line 26
    uint device* _S69 = (&kernelContext_8)->hits_0+_S68;

#line 26
    uint _S70;

#line 26
    if(_S67.hit_0)
    {

#line 26
        _S70 = 1U;

#line 26
    }
    else
    {

#line 26
        _S70 = 0U;

#line 26
    }

#line 26
    *_S69 = _S70;
    *((&kernelContext_8)->hits_0+(_S68 + 1U)) = _S67.inst_0;
    *((&kernelContext_8)->hits_0+(_S68 + 2U)) = _S67.prim_0;
    *((&kernelContext_8)->hits_0+(_S68 + 3U)) = (as_type<uint>((_S67.t_0)));
    return;
}

