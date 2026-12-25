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
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* state_0;
    float device* accum_0;
    float device* pixelStats_0;
};


#line 482
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_0)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_0->texInfo_0[ti_0 + 1U], kernelContext_0->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_0->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_0->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_0->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 758
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S1 = instIdx_0 * 16U;

#line 760
    uint mi_0 = kernelContext_1->instances_0[_S1 + 2U] * 48U;
    float op_0 = kernelContext_1->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_1->materials_0[mi_0 + 23U]);

#line 762
    bool _S2;
    if(tex_1 > 0U)
    {

#line 763
        _S2 = op_0 > 0.0f;

#line 763
    }
    else
    {

#line 763
        _S2 = false;

#line 763
    }

#line 763
    float op_1;

#line 763
    if(_S2)
    {
        uint tri_0 = kernelContext_1->instances_0[_S1 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_1->instances_0[_S1];
        float2 uv0_0 = float2(kernelContext_1->uvs_0[8U * (kernelContext_1->indices_0[tri_0] + vo_0)], kernelContext_1->uvs_0[8U * (kernelContext_1->indices_0[tri_0] + vo_0) + 1U]);
        uint _S3 = tri_0 + 1U;
        uint _S4 = tri_0 + 2U;

#line 769
        float3 _S5 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_1->uvs_0[8U * (kernelContext_1->indices_0[_S3] + vo_0)], kernelContext_1->uvs_0[8U * (kernelContext_1->indices_0[_S3] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_1->uvs_0[8U * (kernelContext_1->indices_0[_S4] + vo_0)], kernelContext_1->uvs_0[8U * (kernelContext_1->indices_0[_S4] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_1);

#line 769
        op_1 = op_0 * _S5.x;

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


#line 777 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_0, float3 d_0, float tmax_0, KernelContext_0 thread* kernelContext_2)
{

#line 777
    bool _S6;

    if(!alphaCompiled_0)
    {

#line 779
        _S6 = true;

#line 779
    }
    else
    {

#line 779
        _S6 = kernelContext_2->params_0[int(81)] == 0U;

#line 779
    }

#line 779
    if(_S6)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_0;
        (&ray_0)->Direction_0 = d_0;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_2->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 788
            bool _S7 = ((&q_0)->next());

#line 788
            if(_S7)
            {
            }
            else
            {

#line 788
                break;
            }

#line 788
        }
        uint _S8 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 789
        return _S8 == 1U;
    }

#line 789
    uint layer_0 = 0U;

#line 789
    float3 _S9 = o_0;

#line 789
    float _S10 = tmax_0;

    for(;;)
    {

#line 791
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 791
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S9;
        (&ray_1)->Direction_0 = d_0;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S10;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_2->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 800
            bool _S11 = ((&q_1)->next());

#line 800
            if(_S11)
            {
            }
            else
            {

#line 800
                break;
            }

#line 800
        }
        uint _S12 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 801
        if(_S12 != 1U)
        {

#line 802
            return false;
        }

#line 803
        uint _S13 = ((&q_1)->get_committed_instance_id());

#line 803
        uint _S14 = ((&q_1)->get_committed_primitive_id());

#line 803
        float2 _S15 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 803
        float _S16 = opacityAt_0(_S13, _S14, _S15, kernelContext_2);
        if(_S16 >= 1.0f)
        {

#line 805
            return true;
        }
        uint h_0 = (((((((as_type<uint>((_S9.x))) * 73856093U) ^ ((as_type<uint>((_S9.y))) * 19349663U)) ^ ((as_type<uint>((_S9.z))) * 83492791U)) ^ ((as_type<uint>((d_0.x))) * 2654435761U)) ^ ((as_type<uint>((d_0.y))) * 40503U)) ^ ((as_type<uint>((d_0.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_1 = (h_0 ^ (h_0 >> 16U)) * 2146121005U;

        uint h_2 = (h_1 ^ (h_1 >> 15U)) * 2221713035U;

        if((float((h_2 ^ (h_2 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S16)
        {

#line 814
            return true;
        }

#line 815
        float _S17 = ((&q_1)->get_committed_distance());

#line 815
        float adv_0 = _S17 + 9.9999997473787516e-05f;
        float3 _S18 = _S9 + d_0 * float3(adv_0) ;
        float _S19 = _S10 - adv_0;
        if(_S19 <= 0.0f)
        {

#line 819
            return false;
        }

#line 791
        layer_0 = layer_0 + 1U;

#line 791
        _S9 = _S18;

#line 791
        _S10 = _S19;

#line 791
    }

#line 821
    return true;
}


#line 32 "shaders/include/wf_state.slang"
uint pathCount_0(KernelContext_0 thread* kernelContext_3)
{

#line 32
    return kernelContext_3->params_0[int(31)];
}

float getF_0(uint f_0, uint p_0, KernelContext_0 thread* kernelContext_4)
{

#line 35
    uint _S20 = pathCount_0(kernelContext_4);

#line 35
    return (as_type<float>((*(kernelContext_4->state_0+(f_0 * _S20 + p_0)))));
}


#line 37
float3 get3_0(uint f_1, uint p_1, KernelContext_0 thread* kernelContext_5)
{

#line 37
    float _S21 = getF_0(f_1, p_1, kernelContext_5);

#line 37
    float _S22 = getF_0(f_1 + 1U, p_1, kernelContext_5);

#line 37
    float _S23 = getF_0(f_1 + 2U, p_1, kernelContext_5);

#line 37
    return float3(_S21, _S22, _S23);
}


#line 313 "shaders/include/pt_core.slang"
float lum_0(float3 c_0)
{

#line 313
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 3533
void finishPathTotal_0(uint pixel_0, float3 radiance_0, KernelContext_0 thread* kernelContext_6)
{

#line 3533
    bool _S24;

    if(any(isnan(radiance_0)))
    {

#line 3535
        _S24 = true;

#line 3535
    }
    else
    {

#line 3535
        _S24 = any(isinf(radiance_0));

#line 3535
    }

#line 3535
    float3 _S25;

#line 3535
    if(_S24)
    {

#line 3535
        _S25 = float3(0.0f) ;

#line 3535
    }
    else
    {

#line 3535
        _S25 = radiance_0;

#line 3535
    }

    uint o_1 = 3U * pixel_0;
    float device* _S26 = kernelContext_6->accum_0+o_1;

#line 3538
    *_S26 = *_S26 + _S25.x;
    uint _S27 = o_1 + 1U;

#line 3539
    float device* _S28 = kernelContext_6->accum_0+_S27;

#line 3539
    *_S28 = *_S28 + _S25.y;
    uint _S29 = o_1 + 2U;

#line 3540
    float device* _S30 = kernelContext_6->accum_0+_S29;

#line 3540
    *_S30 = *_S30 + _S25.z;
    if(kernelContext_6->params_0[int(32)] != 0U)
    {
        float l_0 = lum_0(_S25);
        float device* _S31 = kernelContext_6->pixelStats_0+o_1;

#line 3544
        *_S31 = *_S31 + 1.0f;
        float device* _S32 = kernelContext_6->pixelStats_0+_S27;

#line 3545
        *_S32 = *_S32 + l_0;
        float device* _S33 = kernelContext_6->pixelStats_0+_S29;

#line 3546
        *_S33 = *_S33 + l_0 * l_0;

#line 3541
    }

#line 3548
    return;
}


#line 34 "shaders/include/wf_state.slang"
void putF_0(uint f_2, uint p_2, float v_0, KernelContext_0 thread* kernelContext_7)
{

#line 34
    uint _S34 = pathCount_0(kernelContext_7);

#line 34
    *(kernelContext_7->state_0+(f_2 * _S34 + p_2)) = (as_type<uint>((v_0)));

#line 34
    return;
}


#line 36
void put3_0(uint f_3, uint p_3, float3 v_1, KernelContext_0 thread* kernelContext_8)
{

#line 36
    putF_0(f_3, p_3, v_1.x, kernelContext_8);

#line 36
    putF_0(f_3 + 1U, p_3, v_1.y, kernelContext_8);

#line 36
    putF_0(f_3 + 2U, p_3, v_1.z, kernelContext_8);

#line 36
    return;
}


#line 7 "shaders/wf_shadow.slang"
[[kernel]] void wf_shadow(uint3 tid_0 [[thread_position_in_grid]], uint device* counts_1 [[buffer(24)]], uint device* shadowQueue_1 [[buffer(26)]], uint device* params_1 [[buffer(7)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* state_1 [[buffer(20)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]])
{

#line 7
    thread KernelContext_0 kernelContext_9;

#line 7
    (&kernelContext_9)->counts_0 = counts_1;

#line 7
    (&kernelContext_9)->shadowQueue_0 = shadowQueue_1;

#line 7
    (&kernelContext_9)->params_0 = params_1;

#line 7
    (&kernelContext_9)->scene_0 = scene_1;

#line 7
    (&kernelContext_9)->instances_0 = instances_1;

#line 7
    (&kernelContext_9)->materials_0 = materials_1;

#line 7
    (&kernelContext_9)->indices_0 = indices_1;

#line 7
    (&kernelContext_9)->uvs_0 = uvs_1;

#line 7
    (&kernelContext_9)->texInfo_0 = texInfo_1;

#line 7
    (&kernelContext_9)->texHeap_0 = texHeap_1;

#line 7
    (&kernelContext_9)->state_0 = state_1;

#line 7
    (&kernelContext_9)->accum_0 = accum_1;

#line 7
    (&kernelContext_9)->pixelStats_0 = pixelStats_1;

    uint i_0 = tid_0.x;
    if(i_0 >= (*(counts_1+33U)))
    {

#line 11
        return;
    }

#line 12
    uint so_0 = 12U * i_0;



    uint device* _S35 = (&kernelContext_9)->shadowQueue_0+(so_0 + 7U);
    uint p_4 = (*_S35) >> 1U;
    bool ended_0 = ((*_S35) & 1U) != 0U;
    float3 contrib_0 = float3((as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 8U))))), (as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 9U))))), (as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 10U))))));

#line 19
    bool _S36 = occluded_0(float3((as_type<float>((*((&kernelContext_9)->shadowQueue_0+so_0)))), (as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 1U))))), (as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 2U)))))), float3((as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 4U))))), (as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 5U))))), (as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 6U)))))), (as_type<float>((*((&kernelContext_9)->shadowQueue_0+(so_0 + 3U))))), &kernelContext_9);

    bool vis_0 = !_S36;
    if(ended_0)
    {

#line 22
        float3 _S37 = get3_0(13U, p_4, &kernelContext_9);

#line 22
        float3 total_0;


        if(vis_0)
        {

#line 25
            total_0 = _S37 + contrib_0;

#line 25
        }
        else
        {

#line 25
            total_0 = _S37;

#line 25
        }

#line 25
        finishPathTotal_0(p_4, total_0, &kernelContext_9);

#line 22
    }
    else
    {

#line 29
        if(vis_0)
        {

#line 29
            float3 _S38 = get3_0(13U, p_4, &kernelContext_9);

#line 29
            put3_0(13U, p_4, _S38 + contrib_0, &kernelContext_9);

#line 29
        }

#line 22
    }

#line 33
    return;
}

