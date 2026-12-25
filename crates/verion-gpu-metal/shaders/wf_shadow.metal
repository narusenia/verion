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
            

#line 76 "shaders/include/pt_core.slang"
constant bool fc_alphaCompiled_0 [[function_constant(6)]];
constant bool alphaCompiled_0 = is_function_constant_defined(fc_alphaCompiled_0) ? fc_alphaCompiled_0 : true;

#line 74
constant bool fc_transmissionCompiled_0 [[function_constant(4)]];
constant bool transmissionCompiled_0 = is_function_constant_defined(fc_transmissionCompiled_0) ? fc_transmissionCompiled_0 : true;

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


#line 59 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* counts_0;
    uint device* shadowQueue_0;
    uint device* params_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* positions_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* state_0;
    float device* accum_0;
    float device* pixelStats_0;
};


#line 163
float3 vertexPos_0(uint v_0, KernelContext_0 thread* kernelContext_0)
{

#line 163
    uint _S1 = 3U * v_0;

#line 163
    return float3(kernelContext_0->positions_0[_S1], kernelContext_0->positions_0[_S1 + 1U], kernelContext_0->positions_0[_S1 + 2U]);
}


#line 165
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 179
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_1)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_1->instances_0[base_0]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_1->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_1->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_1->instances_0[base_0 + 11U]))));
    return xf_0;
}

float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 212
float3 transformPoint_0(uint base_1, float3 p_1, KernelContext_0 thread* kernelContext_2)
{

#line 212
    InstXform_0 _S2 = loadInstXform_0(base_1, kernelContext_2);

#line 212
    thread InstXform_0 _S3 = _S2;

#line 212
    float3 _S4 = xformPoint_0(&_S3, p_1);

    return _S4;
}


#line 1345
float3 triOutwardNormal_0(uint instIdx_0, uint primIdx_0, KernelContext_0 thread* kernelContext_3)
{
    uint inst_0 = instIdx_0 * 16U;
    uint tri_0 = kernelContext_3->instances_0[inst_0 + 1U] + 3U * primIdx_0;
    uint vo_0 = kernelContext_3->instances_0[inst_0];
    uint _S5 = inst_0 + 4U;

#line 1350
    float3 _S6 = vertexPos_0(kernelContext_3->indices_0[tri_0] + vo_0, kernelContext_3);

#line 1350
    float3 _S7 = transformPoint_0(_S5, _S6, kernelContext_3);

#line 1350
    float3 _S8 = vertexPos_0(kernelContext_3->indices_0[tri_0 + 1U] + vo_0, kernelContext_3);

#line 1350
    float3 _S9 = transformPoint_0(_S5, _S8, kernelContext_3);

#line 1350
    float3 _S10 = vertexPos_0(kernelContext_3->indices_0[tri_0 + 2U] + vo_0, kernelContext_3);

#line 1350
    float3 _S11 = transformPoint_0(_S5, _S10, kernelContext_3);


    float3 c_0 = cross(_S9 - _S7, _S11 - _S7);
    float l2_0 = dot(c_0, c_0);

#line 1354
    float3 _S12;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1355
        _S12 = c_0 * float3(rsqrt(l2_0)) ;

#line 1355
    }
    else
    {

#line 1355
        _S12 = float3(0.0f, 1.0f, 0.0f);

#line 1355
    }

#line 1355
    return _S12;
}


#line 269
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 273
        return 1.0f;
    }

#line 274
    float cost_0 = sqrt(1.0f - s2_0);
    float _S13 = eta_0 * cost_0;

#line 275
    float rs_0 = (cosi_0 - _S13) / (cosi_0 + _S13);
    float _S14 = eta_0 * cosi_0;

#line 276
    float rp_0 = (_S14 - cost_0) / (_S14 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 482
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_4)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_4->texInfo_0[ti_0 + 1U], kernelContext_4->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_4->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_4->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_4->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 758
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_5)
{
    uint _S15 = instIdx_1 * 16U;

#line 760
    uint mi_0 = kernelContext_5->instances_0[_S15 + 2U] * 56U;
    float op_0 = kernelContext_5->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_5->materials_0[mi_0 + 23U]);

#line 762
    bool _S16;
    if(tex_1 > 0U)
    {

#line 763
        _S16 = op_0 > 0.0f;

#line 763
    }
    else
    {

#line 763
        _S16 = false;

#line 763
    }

#line 763
    float op_1;

#line 763
    if(_S16)
    {
        uint tri_1 = kernelContext_5->instances_0[_S15 + 1U] + 3U * prim_0;
        uint vo_1 = kernelContext_5->instances_0[_S15];
        float2 uv0_0 = float2(kernelContext_5->uvs_0[8U * (kernelContext_5->indices_0[tri_1] + vo_1)], kernelContext_5->uvs_0[8U * (kernelContext_5->indices_0[tri_1] + vo_1) + 1U]);
        uint _S17 = tri_1 + 1U;
        uint _S18 = tri_1 + 2U;

#line 769
        float3 _S19 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_5->uvs_0[8U * (kernelContext_5->indices_0[_S17] + vo_1)], kernelContext_5->uvs_0[8U * (kernelContext_5->indices_0[_S17] + vo_1) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_5->uvs_0[8U * (kernelContext_5->indices_0[_S18] + vo_1)], kernelContext_5->uvs_0[8U * (kernelContext_5->indices_0[_S18] + vo_1) + 1U]) - uv0_0), 0.0f, kernelContext_5);

#line 769
        op_1 = op_0 * _S19.x;

#line 763
    }
    else
    {

#line 763
        op_1 = op_0;

#line 763
    }

#line 772
    return op_1;
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 826 "shaders/include/pt_core.slang"
float3 shadowTransmittance_0(float3 o_0, float3 d_0, float tmax_0, KernelContext_0 thread* kernelContext_6)
{

#line 826
    bool _S20;

    if(!alphaCompiled_0)
    {

#line 828
        _S20 = true;

#line 828
    }
    else
    {

#line 828
        _S20 = kernelContext_6->params_0[int(81)] == 0U;

#line 828
    }

#line 828
    float3 _S21;

#line 828
    if(_S20)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_0;
        (&ray_0)->Direction_0 = d_0;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_6->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 837
            bool _S22 = ((&q_0)->next());

#line 837
            if(_S22)
            {
            }
            else
            {

#line 837
                break;
            }

#line 837
        }
        uint _S23 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 838
        if(_S23 == 1U)
        {

#line 838
            _S21 = float3(0.0f) ;

#line 838
        }
        else
        {

#line 838
            _S21 = float3(1.0f) ;

#line 838
        }

#line 838
        return _S21;
    }
    float3 _S24 = float3(1.0f) ;

#line 840
    uint layer_0 = 0U;

#line 840
    _S21 = o_0;

#line 840
    float _S25 = tmax_0;

#line 840
    float3 tr_0 = _S24;
    for(;;)
    {

#line 841
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 841
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S21;
        (&ray_1)->Direction_0 = d_0;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S25;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_6->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 850
            bool _S26 = ((&q_1)->next());

#line 850
            if(_S26)
            {
            }
            else
            {

#line 850
                break;
            }

#line 850
        }
        uint _S27 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 851
        if(_S27 != 1U)
        {

#line 852
            return tr_0;
        }

#line 853
        uint hitInst_0 = ((&q_1)->get_committed_instance_id());
        uint hitPrim_0 = ((&q_1)->get_committed_primitive_id());
        float2 bary_1 = ((&q_1)->get_committed_triangle_barycentric_coord());
        uint mi_1 = kernelContext_6->instances_0[hitInst_0 * 16U + 2U] * 56U;
        uint matFlags_0 = (as_type<uint>((kernelContext_6->materials_0[mi_1 + 35U])));

#line 857
        float trans_0;
        if(transmissionCompiled_0)
        {

#line 858
            trans_0 = kernelContext_6->materials_0[mi_1 + 8U];

#line 858
        }
        else
        {

#line 858
            trans_0 = 0.0f;

#line 858
        }
        float metallic_0 = kernelContext_6->materials_0[mi_1 + 6U];
        if(transmissionCompiled_0)
        {

#line 860
            _S20 = (matFlags_0 & 4U) != 0U;

#line 860
        }
        else
        {

#line 860
            _S20 = false;

#line 860
        }

#line 860
        bool _S28;

#line 860
        if(_S20)
        {

#line 860
            _S28 = trans_0 > 0.0f;

#line 860
        }
        else
        {

#line 860
            _S28 = false;

#line 860
        }

#line 860
        bool _S29;

#line 860
        if(_S28)
        {

#line 860
            _S29 = metallic_0 < 1.0f;

#line 860
        }
        else
        {

#line 860
            _S29 = false;

#line 860
        }

#line 860
        if(_S29)
        {

            float3 glassTint_0 = float3(kernelContext_6->materials_0[mi_1], kernelContext_6->materials_0[mi_1 + 1U], kernelContext_6->materials_0[mi_1 + 2U]);
            float _S30 = max(kernelContext_6->materials_0[mi_1 + 9U], 1.0f);

#line 864
            float3 _S31 = triOutwardNormal_0(hitInst_0, hitPrim_0, kernelContext_6);



            float3 tr_1 = tr_0 * (glassTint_0 * float3((trans_0 * (1.0f - metallic_0) * (1.0f - fresnelDielectric_0(max(abs(dot(_S31, d_0)), 0.05000000074505806f), _S30)))) );
            if((max(tr_1.x, max(tr_1.y, tr_1.z))) <= 0.0010000000474974513f)
            {

#line 870
                return float3(0.0f) ;
            }

#line 870
            tr_0 = tr_1;

#line 860
        }
        else
        {

#line 860
            float _S32 = opacityAt_0(hitInst_0, hitPrim_0, bary_1, kernelContext_6);

#line 875
            if(_S32 >= 1.0f)
            {

#line 876
                return float3(0.0f) ;
            }
            uint h_0 = (((((((as_type<uint>((_S21.x))) * 73856093U) ^ ((as_type<uint>((_S21.y))) * 19349663U)) ^ ((as_type<uint>((_S21.z))) * 83492791U)) ^ ((as_type<uint>((d_0.x))) * 2654435761U)) ^ ((as_type<uint>((d_0.y))) * 40503U)) ^ ((as_type<uint>((d_0.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

            uint h_1 = (h_0 ^ (h_0 >> 16U)) * 2146121005U;

            uint h_2 = (h_1 ^ (h_1 >> 15U)) * 2221713035U;

            if((float((h_2 ^ (h_2 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S32)
            {

#line 885
                return float3(0.0f) ;
            }

#line 860
        }

#line 887
        float _S33 = ((&q_1)->get_committed_distance());

#line 887
        float adv_0 = _S33 + 9.9999997473787516e-05f;
        float3 _S34 = _S21 + d_0 * float3(adv_0) ;
        float _S35 = _S25 - adv_0;
        if(_S35 <= 0.0f)
        {

#line 891
            return tr_0;
        }

#line 841
        layer_0 = layer_0 + 1U;

#line 841
        _S21 = _S34;

#line 841
        _S25 = _S35;

#line 841
    }

#line 893
    return float3(0.0f) ;
}


#line 32 "shaders/include/wf_state.slang"
uint pathCount_0(KernelContext_0 thread* kernelContext_7)
{

#line 32
    return kernelContext_7->params_0[int(31)];
}

float getF_0(uint f_0, uint p_2, KernelContext_0 thread* kernelContext_8)
{

#line 35
    uint _S36 = pathCount_0(kernelContext_8);

#line 35
    return (as_type<float>((*(kernelContext_8->state_0+(f_0 * _S36 + p_2)))));
}


#line 37
float3 get3_0(uint f_1, uint p_3, KernelContext_0 thread* kernelContext_9)
{

#line 37
    float _S37 = getF_0(f_1, p_3, kernelContext_9);

#line 37
    float _S38 = getF_0(f_1 + 1U, p_3, kernelContext_9);

#line 37
    float _S39 = getF_0(f_1 + 2U, p_3, kernelContext_9);

#line 37
    return float3(_S37, _S38, _S39);
}


#line 313 "shaders/include/pt_core.slang"
float lum_0(float3 c_1)
{

#line 313
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 3636
void finishPathTotal_0(uint pixel_0, float3 radiance_0, KernelContext_0 thread* kernelContext_10)
{

#line 3636
    bool _S40;

    if(any(isnan(radiance_0)))
    {

#line 3638
        _S40 = true;

#line 3638
    }
    else
    {

#line 3638
        _S40 = any(isinf(radiance_0));

#line 3638
    }

#line 3638
    float3 _S41;

#line 3638
    if(_S40)
    {

#line 3638
        _S41 = float3(0.0f) ;

#line 3638
    }
    else
    {

#line 3638
        _S41 = radiance_0;

#line 3638
    }

    uint o_1 = 3U * pixel_0;
    float device* _S42 = kernelContext_10->accum_0+o_1;

#line 3641
    *_S42 = *_S42 + _S41.x;
    uint _S43 = o_1 + 1U;

#line 3642
    float device* _S44 = kernelContext_10->accum_0+_S43;

#line 3642
    *_S44 = *_S44 + _S41.y;
    uint _S45 = o_1 + 2U;

#line 3643
    float device* _S46 = kernelContext_10->accum_0+_S45;

#line 3643
    *_S46 = *_S46 + _S41.z;
    if(kernelContext_10->params_0[int(32)] != 0U)
    {
        float l_0 = lum_0(_S41);
        float device* _S47 = kernelContext_10->pixelStats_0+o_1;

#line 3647
        *_S47 = *_S47 + 1.0f;
        float device* _S48 = kernelContext_10->pixelStats_0+_S43;

#line 3648
        *_S48 = *_S48 + l_0;
        float device* _S49 = kernelContext_10->pixelStats_0+_S45;

#line 3649
        *_S49 = *_S49 + l_0 * l_0;

#line 3644
    }

#line 3651
    return;
}


#line 34 "shaders/include/wf_state.slang"
void putF_0(uint f_2, uint p_4, float v_1, KernelContext_0 thread* kernelContext_11)
{

#line 34
    uint _S50 = pathCount_0(kernelContext_11);

#line 34
    *(kernelContext_11->state_0+(f_2 * _S50 + p_4)) = (as_type<uint>((v_1)));

#line 34
    return;
}


#line 36
void put3_0(uint f_3, uint p_5, float3 v_2, KernelContext_0 thread* kernelContext_12)
{

#line 36
    putF_0(f_3, p_5, v_2.x, kernelContext_12);

#line 36
    putF_0(f_3 + 1U, p_5, v_2.y, kernelContext_12);

#line 36
    putF_0(f_3 + 2U, p_5, v_2.z, kernelContext_12);

#line 36
    return;
}


#line 7 "shaders/wf_shadow.slang"
[[kernel]] void wf_shadow(uint3 tid_0 [[thread_position_in_grid]], uint device* counts_1 [[buffer(24)]], uint device* shadowQueue_1 [[buffer(26)]], uint device* params_1 [[buffer(7)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* state_1 [[buffer(20)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]])
{

#line 7
    thread KernelContext_0 kernelContext_13;

#line 7
    (&kernelContext_13)->counts_0 = counts_1;

#line 7
    (&kernelContext_13)->shadowQueue_0 = shadowQueue_1;

#line 7
    (&kernelContext_13)->params_0 = params_1;

#line 7
    (&kernelContext_13)->scene_0 = scene_1;

#line 7
    (&kernelContext_13)->instances_0 = instances_1;

#line 7
    (&kernelContext_13)->materials_0 = materials_1;

#line 7
    (&kernelContext_13)->indices_0 = indices_1;

#line 7
    (&kernelContext_13)->positions_0 = positions_1;

#line 7
    (&kernelContext_13)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_13)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_13)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_13)->state_0 = state_1;

#line 7
    (&kernelContext_13)->accum_0 = accum_1;

#line 7
    (&kernelContext_13)->pixelStats_0 = pixelStats_1;

    uint i_0 = tid_0.x;
    if(i_0 >= (*(counts_1+33U)))
    {

#line 11
        return;
    }

#line 12
    uint so_0 = 12U * i_0;



    uint device* _S51 = (&kernelContext_13)->shadowQueue_0+(so_0 + 7U);
    uint p_6 = (*_S51) >> 1U;
    bool ended_0 = ((*_S51) & 1U) != 0U;
    float3 contrib_0 = float3((as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 8U))))), (as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 9U))))), (as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 10U))))));

#line 19
    float3 _S52 = shadowTransmittance_0(float3((as_type<float>((*((&kernelContext_13)->shadowQueue_0+so_0)))), (as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 1U))))), (as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 2U)))))), float3((as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 4U))))), (as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 5U))))), (as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 6U)))))), (as_type<float>((*((&kernelContext_13)->shadowQueue_0+(so_0 + 3U))))), &kernelContext_13);


    if(ended_0)
    {

#line 22
        float3 _S53 = get3_0(13U, p_6, &kernelContext_13);

#line 22
        finishPathTotal_0(p_6, _S53 + contrib_0 * _S52, &kernelContext_13);

#line 22
    }
    else
    {


        if(any(_S52 > (float3(0.0f) )))
        {

#line 27
            float3 _S54 = get3_0(13U, p_6, &kernelContext_13);

#line 27
            put3_0(13U, p_6, _S54 + contrib_0 * _S52, &kernelContext_13);

#line 27
        }

#line 22
    }

#line 31
    return;
}

