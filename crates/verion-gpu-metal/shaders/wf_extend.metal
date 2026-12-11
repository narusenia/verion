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


#line 100
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 100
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
    uint _S3 = pcg_0(this_0->state_1);

#line 95
    this_0->state_1 = _S3;
    return float(_S3 >> 8U) * 5.9604644775390625e-08f;
}


#line 522
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 655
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


#line 686
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));

#line 692
    float _S4 = pf_0(2U, kernelContext_2);

    float _S5 = float(w_1);

#line 694
    float _S6 = float(h_0);

#line 694
    float aspect_0 = _S5 / _S6;
    float _S7 = float(px_0);

#line 695
    float _S8 = Rng_next_0(&rng_1);

#line 695
    float _S9 = 2.0f * (_S7 + _S8) / _S5 - 1.0f;

#line 695
    float _S10 = pf_0(39U, kernelContext_2);

#line 695
    float u_0 = (_S9 + _S10) * aspect_0 * _S4;
    float _S11 = float(py_0);

#line 696
    float _S12 = Rng_next_0(&rng_1);

#line 696
    float _S13 = 1.0f - 2.0f * (_S11 + _S12) / _S6;

#line 696
    float _S14 = pf_0(40U, kernelContext_2);
    float3 _S15 = float3(u_0, (_S13 + _S14) * _S4, -1.0f);

#line 697
    float _S16 = pf_0(4U, kernelContext_2);

#line 697
    float3 focal_0 = _S15 * float3(_S16) ;

#line 697
    float _S17 = pf_0(3U, kernelContext_2);
    float _S18 = Rng_next_0(&rng_1);

#line 698
    float lensR_0 = _S17 * sqrt(_S18);
    float _S19 = Rng_next_0(&rng_1);

#line 699
    float lensA_0 = 6.2831854820251465f * _S19;
    float _S20 = lensR_0 * cos(lensA_0);

#line 700
    float _S21 = lensR_0 * sin(lensA_0);
    float3 dc_0 = normalize(focal_0 - float3(_S20, _S21, 0.0f));
    thread PathState_0 s_1;

#line 702
    float _S22 = pf_0(98U, kernelContext_2);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 706
        float st_0 = _S23 * _S22;

#line 706
        float _S24 = pf_0(9U, kernelContext_2);

#line 706
        float _S25 = pf_0(13U, kernelContext_2);

#line 706
        float _S26 = pf_0(17U, kernelContext_2);

#line 713
        float3 _S27 = float3(_S24, _S25, _S26);

#line 713
        float _S28 = pf_0(87U, kernelContext_2);

#line 713
        float _S29 = pf_0(91U, kernelContext_2);

#line 713
        float _S30 = pf_0(95U, kernelContext_2);

        float3 _S31 = float3(st_0) ;

#line 712
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 712
        float _S32 = pf_0(10U, kernelContext_2);

#line 712
        float _S33 = pf_0(14U, kernelContext_2);

#line 712
        float _S34 = pf_0(18U, kernelContext_2);

#line 718
        float3 _S35 = float3(_S32, _S33, _S34);

#line 718
        float _S36 = pf_0(88U, kernelContext_2);

#line 718
        float _S37 = pf_0(92U, kernelContext_2);

#line 718
        float _S38 = pf_0(96U, kernelContext_2);

#line 717
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 717
        float _S39 = pf_0(11U, kernelContext_2);

#line 717
        float _S40 = pf_0(15U, kernelContext_2);

#line 717
        float _S41 = pf_0(19U, kernelContext_2);

#line 723
        float3 _S42 = float3(_S39, _S40, _S41);

#line 723
        float _S43 = pf_0(89U, kernelContext_2);

#line 723
        float _S44 = pf_0(93U, kernelContext_2);

#line 723
        float _S45 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(_S20)  + cy_1 * float3(_S21)  + cz_1 * float3(0.0f)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 704
    }
    else
    {

#line 704
        uint r_0 = 0U;

#line 735
        for(;;)
        {

#line 735
            if(r_0 < 3U)
            {
            }
            else
            {

#line 735
                break;
            }
            uint _S46 = 4U * r_0;

#line 737
            uint _S47 = 8U + _S46;

#line 737
            uint _S48 = 9U + _S46;

#line 737
            uint _S49 = 10U + _S46;

#line 737
            (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * _S20 + (as_type<float>((kernelContext_2->params_0[_S48]))) * _S21 + (as_type<float>((kernelContext_2->params_0[_S49]))) * 0.0f + (as_type<float>((kernelContext_2->params_0[11U + _S46])));
            (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_2->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.z;

#line 735
            r_0 = r_0 + 1U;

#line 735
        }

#line 740
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 704
    }

#line 742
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
    float3 _S50 = float3(0.0f) ;

#line 754
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 754
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 2168
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 2168
    PathState_0 _S51 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 2168
    return _S51;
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
    uint _S52 = pathCount_0(kernelContext_5);

#line 28
    return (as_type<float>((*(kernelContext_5->state_0+(f_0 * _S52 + p_0)))));
}


#line 30
float3 get3_0(uint f_1, uint p_1, KernelContext_0 thread* kernelContext_6)
{

#line 30
    float _S53 = getF_0(f_1, p_1, kernelContext_6);

#line 30
    float _S54 = getF_0(f_1 + 1U, p_1, kernelContext_6);

#line 30
    float _S55 = getF_0(f_1 + 2U, p_1, kernelContext_6);

#line 30
    return float3(_S53, _S54, _S55);
}


#line 675 "shaders/include/pt_core.slang"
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


#line 758 "shaders/include/pt_core.slang"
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

#line 767
        bool _S56 = ((&q_0)->next());

#line 767
        if(_S56)
        {
        }
        else
        {

#line 767
            break;
        }

#line 767
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 769
    bool _S58 = _S57 == 1U;

#line 769
    (&h_1)->hit_0 = _S58;

#line 769
    uint _S59;
    if(_S58)
    {

#line 770
        uint _S60 = ((&q_0)->get_committed_instance_id());

#line 770
        _S59 = _S60;

#line 770
    }
    else
    {

#line 770
        _S59 = 0U;

#line 770
    }

#line 770
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 771
        uint _S61 = ((&q_0)->get_committed_primitive_id());

#line 771
        _S59 = _S61;

#line 771
    }
    else
    {

#line 771
        _S59 = 0U;

#line 771
    }

#line 771
    (&h_1)->prim_0 = _S59;

#line 771
    float _S62;
    if((&h_1)->hit_0)
    {

#line 772
        float _S63 = ((&q_0)->get_committed_distance());

#line 772
        _S62 = _S63;

#line 772
    }
    else
    {

#line 772
        _S62 = 0.0f;

#line 772
    }

#line 772
    (&h_1)->t_0 = _S62;

#line 772
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 773
        float2 _S65 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 773
        _S64 = _S65;

#line 773
    }
    else
    {

#line 773
        _S64 = float2(0.0f) ;

#line 773
    }

#line 773
    (&h_1)->bary_0 = _S64;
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
    uint _S66 = queuedPath_0(i_2, d_0, &kernelContext_8);

#line 11
    float3 org_2;

#line 11
    float3 dir_2;


    if(d_0 == 0U)
    {
        uint _S67 = _S66 % (&kernelContext_8)->params_0[int(0)];

#line 16
        uint _S68 = _S66 / (&kernelContext_8)->params_0[int(0)];

#line 16
        PathState_0 _S69 = generatePath_0(_S67, _S68, &kernelContext_8);

#line 16
        org_2 = _S69.org_0;

#line 16
        dir_2 = _S69.dir_0;

#line 14
    }
    else
    {

#line 14
        float3 _S70 = get3_0(0U, _S66, &kernelContext_8);

#line 14
        float3 _S71 = get3_0(3U, _S66, &kernelContext_8);

#line 14
        org_2 = _S70;

#line 14
        dir_2 = _S71;

#line 14
    }

#line 14
    Hit_0 _S72 = traceClosest_0(org_2, dir_2, &kernelContext_8);

#line 26
    uint _S73 = 4U * _S66;

#line 26
    uint device* _S74 = (&kernelContext_8)->hits_0+_S73;

#line 26
    uint _S75;

#line 26
    if(_S72.hit_0)
    {

#line 26
        _S75 = 1U;

#line 26
    }
    else
    {

#line 26
        _S75 = 0U;

#line 26
    }

#line 26
    *_S74 = _S75;
    *((&kernelContext_8)->hits_0+(_S73 + 1U)) = _S72.inst_0;
    *((&kernelContext_8)->hits_0+(_S73 + 2U)) = _S72.prim_0;
    *((&kernelContext_8)->hits_0+(_S73 + 3U)) = (as_type<uint>((_S72.t_0)));
    return;
}

