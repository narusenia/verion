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


#line 25 "shaders/gbuffer.slang"
struct KernelContext_0
{
    float device* camera_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* prevPositions_0;
    float device* prevInstances_0;
    float device* vnormals_0;
    float device* materials_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* vfaceSdf_0;
    float device* normalsOut_0;
    float device* coverage_0;
    float device* albedoDepth_0;
    uint device* objectIds_0;
    uint device* materialIds_0;
    float device* motionOut_0;
    float device* uvSdfOut_0;
    float device* tangentOut_0;
};


#line 124
float3 pixelRay_0(float2 px_0, float fullW_0, float fullH_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* dir_0, KernelContext_0 thread* kernelContext_0)
{
    float u_0 = (2.0f * px_0.x / fullW_0 - 1.0f + kernelContext_0->camera_0[int(16)]) * aspect_0 * t_0;
    float v_0 = (1.0f - 2.0f * px_0.y / fullH_0 + kernelContext_0->camera_0[int(17)]) * t_0;

#line 127
    float3 d_0;
    if(isOrtho_0)
    {

#line 128
        d_0 = float3(0.0f, 0.0f, -1.0f);

#line 128
    }
    else
    {

#line 128
        d_0 = normalize(float3(u_0, v_0, -1.0f));

#line 128
    }

#line 128
    float3 _S1;
    if(isOrtho_0)
    {

#line 129
        _S1 = float3(u_0, v_0, 0.0f);

#line 129
    }
    else
    {

#line 129
        _S1 = float3(0.0f) ;

#line 129
    }

#line 129
    uint r_0 = 0U;
    for(;;)
    {

#line 130
        if(r_0 < 3U)
        {
        }
        else
        {

#line 130
            break;
        }
        uint _S2 = 4U * r_0;

#line 132
        uint _S3 = 4U + _S2;

#line 132
        uint _S4 = 5U + _S2;

#line 132
        uint _S5 = 6U + _S2;

#line 132
        (*dir_0)[r_0] = kernelContext_0->camera_0[_S3] * d_0.x + kernelContext_0->camera_0[_S4] * d_0.y + kernelContext_0->camera_0[_S5] * d_0.z;
        (*org_0)[r_0] = kernelContext_0->camera_0[_S3] * _S1.x + kernelContext_0->camera_0[_S4] * _S1.y + kernelContext_0->camera_0[_S5] * _S1.z + kernelContext_0->camera_0[7U + _S2];

#line 130
        r_0 = r_0 + 1U;

#line 130
    }

#line 135
    *dir_0 = normalize(*dir_0);
    return d_0;
}


#line 27
float3 vertex_0(uint v_1, KernelContext_0 thread* kernelContext_1)
{

#line 27
    uint _S6 = 3U * v_1;

#line 27
    return float3(kernelContext_1->positions_0[_S6], kernelContext_1->positions_0[_S6 + 1U], kernelContext_1->positions_0[_S6 + 2U]);
}


#line 85
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 r_1;

#line 87
    uint row_0 = 0U;
    for(;;)
    {

#line 88
        if(row_0 < 3U)
        {
        }
        else
        {

#line 88
            break;
        }
        uint o_0 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_2->instances_0[o_0]))) * p_0.x + (as_type<float>((kernelContext_2->instances_0[o_0 + 1U]))) * p_0.y + (as_type<float>((kernelContext_2->instances_0[o_0 + 2U]))) * p_0.z + (as_type<float>((kernelContext_2->instances_0[o_0 + 3U])));

#line 88
        row_0 = row_0 + 1U;

#line 88
    }

#line 93
    return r_1;
}


#line 29
float3 prevVertex_0(uint v_2, KernelContext_0 thread* kernelContext_3)
{

#line 29
    uint _S7 = 3U * v_2;

#line 29
    return float3(kernelContext_3->prevPositions_0[_S7], kernelContext_3->prevPositions_0[_S7 + 1U], kernelContext_3->prevPositions_0[_S7 + 2U]);
}


#line 31
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_4)
{
    uint _S8 = instIdx_0 * 12U;
    thread float3 r_2;

#line 34
    uint row_1 = 0U;
    for(;;)
    {

#line 35
        if(row_1 < 3U)
        {
        }
        else
        {

#line 35
            break;
        }
        uint o_1 = _S8 + 4U * row_1;
        r_2[row_1] = kernelContext_4->prevInstances_0[o_1] * p_1.x + kernelContext_4->prevInstances_0[o_1 + 1U] * p_1.y + kernelContext_4->prevInstances_0[o_1 + 2U] * p_1.z + kernelContext_4->prevInstances_0[o_1 + 3U];

#line 35
        row_1 = row_1 + 1U;

#line 35
    }

#line 40
    return r_2;
}

float2 projectPrev_0(float3 pPrevWorld_0, float w_0, float h_0, float aspect_1, float2 curPx_0, bool prevOrtho_0, KernelContext_0 thread* kernelContext_5)
{
    thread float3 pc_0;

#line 45
    uint r_3 = 0U;
    for(;;)
    {

#line 46
        if(r_3 < 3U)
        {
        }
        else
        {

#line 46
            break;
        }
        uint o_2 = 20U + 4U * r_3;
        pc_0[r_3] = kernelContext_5->camera_0[o_2] * pPrevWorld_0.x + kernelContext_5->camera_0[o_2 + 1U] * pPrevWorld_0.y + kernelContext_5->camera_0[o_2 + 2U] * pPrevWorld_0.z + kernelContext_5->camera_0[o_2 + 3U];

#line 46
        r_3 = r_3 + 1U;

#line 46
    }

#line 51
    if((pc_0.z) >= -9.99999997475242708e-07f)
    {

#line 52
        return float2(0.0f, 0.0f);
    }

#line 53
    float prevTan_0 = kernelContext_5->camera_0[int(19)];

#line 53
    float u_1;
    if(prevOrtho_0)
    {

#line 54
        u_1 = pc_0.x;

#line 54
    }
    else
    {

#line 54
        u_1 = pc_0.x / - pc_0.z;

#line 54
    }

#line 54
    float v_3;
    if(prevOrtho_0)
    {

#line 55
        v_3 = pc_0.y;

#line 55
    }
    else
    {

#line 55
        v_3 = pc_0.y / - pc_0.z;

#line 55
    }



    return float2(0.5f * (u_1 / (aspect_1 * prevTan_0) - kernelContext_5->camera_0[int(32)] + 1.0f) * w_0, 0.5f * (1.0f - (v_3 / prevTan_0 - kernelContext_5->camera_0[int(33)])) * h_0) - curPx_0;
}


#line 83
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_6)
{

#line 83
    uint _S9 = 3U * v_4;

#line 83
    return float3(kernelContext_6->vnormals_0[_S9], kernelContext_6->vnormals_0[_S9 + 1U], kernelContext_6->vnormals_0[_S9 + 2U]);
}


#line 96
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_7)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_7->instances_0[base_1]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_7->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_7->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 101
    float s_0;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 102
        s_0 = -1.0f;

#line 102
    }
    else
    {

#line 102
        s_0 = 1.0f;

#line 102
    }
    return float3(s_0)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 62
float2 projectPrevDir_0(float3 worldDir_0, float w_1, float h_1, float aspect_2, float2 curPx_1, bool prevOrtho_1, KernelContext_0 thread* kernelContext_8)
{
    if(prevOrtho_1)
    {

#line 65
        return float2(0.0f, 0.0f);
    }

#line 66
    thread float3 pc_1;

#line 66
    uint r_4 = 0U;
    for(;;)
    {

#line 67
        if(r_4 < 3U)
        {
        }
        else
        {

#line 67
            break;
        }
        uint o_3 = 20U + 4U * r_4;
        pc_1[r_4] = kernelContext_8->camera_0[o_3] * worldDir_0.x + kernelContext_8->camera_0[o_3 + 1U] * worldDir_0.y + kernelContext_8->camera_0[o_3 + 2U] * worldDir_0.z;

#line 67
        r_4 = r_4 + 1U;

#line 67
    }

#line 72
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 73
        return float2(0.0f, 0.0f);
    }

#line 74
    float prevTan_1 = kernelContext_8->camera_0[int(19)];

#line 80
    return float2(0.5f * (pc_1.x / - pc_1.z / (aspect_2 * prevTan_1) - kernelContext_8->camera_0[int(32)] + 1.0f) * w_1, 0.5f * (1.0f - (pc_1.y / - pc_1.z / prevTan_1 - kernelContext_8->camera_0[int(33)])) * h_1) - curPx_1;
}


#line 106
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_9)
{
    uint _S10 = instIdx_1 * 16U;

#line 108
    uint mi_0 = kernelContext_9->instances_0[_S10 + 2U] * 56U;
    float op_0 = kernelContext_9->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_9->materials_0[mi_0 + 23U]);

#line 110
    bool _S11;
    if(tex_0 > 0U)
    {

#line 111
        _S11 = op_0 > 0.0f;

#line 111
    }
    else
    {

#line 111
        _S11 = false;

#line 111
    }

#line 111
    float op_1;

#line 111
    if(_S11)
    {
        uint tri_0 = kernelContext_9->instances_0[_S10 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_9->instances_0[_S10];
        float2 uv0_0 = float2(kernelContext_9->uvs_0[8U * (kernelContext_9->indices_0[tri_0] + vo_0)], kernelContext_9->uvs_0[8U * (kernelContext_9->indices_0[tri_0] + vo_0) + 1U]);
        uint _S12 = tri_0 + 1U;
        uint _S13 = tri_0 + 2U;
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_9->uvs_0[8U * (kernelContext_9->indices_0[_S12] + vo_0)], kernelContext_9->uvs_0[8U * (kernelContext_9->indices_0[_S12] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_9->uvs_0[8U * (kernelContext_9->indices_0[_S13] + vo_0)], kernelContext_9->uvs_0[8U * (kernelContext_9->indices_0[_S13] + vo_0) + 1U]) - uv0_0);

#line 118
        op_1 = op_0 * (((&kernelContext_9->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_9->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 111
    }
    else
    {

#line 111
        op_1 = op_0;

#line 111
    }

#line 121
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


#line 141 "shaders/gbuffer.slang"
[[kernel]] void gbuffer(uint3 tid_0 [[thread_position_in_grid]], float device* camera_1 [[buffer(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* prevPositions_1 [[buffer(14)]], float device* prevInstances_1 [[buffer(15)]], float device* vnormals_1 [[buffer(8)]], float device* materials_1 [[buffer(6)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vfaceSdf_1 [[buffer(17)]], float device* normalsOut_1 [[buffer(9)]], float device* coverage_1 [[buffer(13)]], float device* albedoDepth_1 [[buffer(10)]], uint device* objectIds_1 [[buffer(11)]], uint device* materialIds_1 [[buffer(12)]], float device* motionOut_1 [[buffer(16)]], float device* uvSdfOut_1 [[buffer(18)]], float device* tangentOut_1 [[buffer(19)]])
{

#line 141
    float seen_0;

#line 141
    thread KernelContext_0 kernelContext_10;

#line 141
    (&kernelContext_10)->camera_0 = camera_1;

#line 141
    (&kernelContext_10)->scene_0 = scene_1;

#line 141
    (&kernelContext_10)->instances_0 = instances_1;

#line 141
    (&kernelContext_10)->indices_0 = indices_1;

#line 141
    (&kernelContext_10)->positions_0 = positions_1;

#line 141
    (&kernelContext_10)->prevPositions_0 = prevPositions_1;

#line 141
    (&kernelContext_10)->prevInstances_0 = prevInstances_1;

#line 141
    (&kernelContext_10)->vnormals_0 = vnormals_1;

#line 141
    (&kernelContext_10)->materials_0 = materials_1;

#line 141
    (&kernelContext_10)->uvs_0 = uvs_1;

#line 141
    (&kernelContext_10)->texHeap_0 = texHeap_1;

#line 141
    (&kernelContext_10)->vfaceSdf_0 = vfaceSdf_1;

#line 141
    (&kernelContext_10)->normalsOut_0 = normalsOut_1;

#line 141
    (&kernelContext_10)->coverage_0 = coverage_1;

#line 141
    (&kernelContext_10)->albedoDepth_0 = albedoDepth_1;

#line 141
    (&kernelContext_10)->objectIds_0 = objectIds_1;

#line 141
    (&kernelContext_10)->materialIds_0 = materialIds_1;

#line 141
    (&kernelContext_10)->motionOut_0 = motionOut_1;

#line 141
    (&kernelContext_10)->uvSdfOut_0 = uvSdfOut_1;

#line 141
    (&kernelContext_10)->tangentOut_0 = tangentOut_1;

    uint w_2 = uint(camera_1[int(0)]);
    uint h_2 = uint(camera_1[int(1)]);
    uint _S14 = tid_0.x;

#line 145
    bool _S15;

#line 145
    if(_S14 >= w_2)
    {

#line 145
        _S15 = true;

#line 145
    }
    else
    {

#line 145
        _S15 = (tid_0.y) >= h_2;

#line 145
    }

#line 145
    if(_S15)
    {

#line 146
        return;
    }
    float t_1 = (&kernelContext_10)->camera_0[int(2)];
    bool isOrtho_1 = (&kernelContext_10)->camera_0[int(34)] != 0.0f;
    float clipNear_0 = (&kernelContext_10)->camera_0[int(35)];
    float clipFar_0 = (&kernelContext_10)->camera_0[int(36)];

#line 151
    float pixelAspect_0;
    if((&kernelContext_10)->camera_0[int(37)] > 0.0f)
    {

#line 152
        pixelAspect_0 = (&kernelContext_10)->camera_0[int(37)];

#line 152
    }
    else
    {

#line 152
        pixelAspect_0 = 1.0f;

#line 152
    }
    float regX_0 = (&kernelContext_10)->camera_0[int(38)];
    float regY_0 = (&kernelContext_10)->camera_0[int(39)];

#line 154
    float fullW_1;
    if((&kernelContext_10)->camera_0[int(40)] > 0.0f)
    {

#line 155
        fullW_1 = (&kernelContext_10)->camera_0[int(40)];

#line 155
    }
    else
    {

#line 155
        fullW_1 = (&kernelContext_10)->camera_0[int(0)];

#line 155
    }

#line 155
    float fullH_1;
    if((&kernelContext_10)->camera_0[int(41)] > 0.0f)
    {

#line 156
        fullH_1 = (&kernelContext_10)->camera_0[int(41)];

#line 156
    }
    else
    {

#line 156
        fullH_1 = (&kernelContext_10)->camera_0[int(1)];

#line 156
    }
    bool prevOrtho_2 = (&kernelContext_10)->camera_0[int(42)] != 0.0f;
    float aspect_3 = fullW_1 / fullH_1 * pixelAspect_0;
    float _S16 = float(_S14) + regX_0;

#line 159
    uint _S17 = tid_0.y;

#line 159
    float _S18 = float(_S17) + regY_0;

#line 159
    float2 px_1 = float2(_S16 + 0.5f, _S18 + 0.5f);
    thread float3 dir_1;

#line 160
    thread float3 org_1;

#line 160
    float3 _S19 = pixelRay_0(px_1, fullW_1, fullH_1, t_1, aspect_3, isOrtho_1, &org_1, &dir_1, &kernelContext_10);

    float _S20 = - _S19.z;

#line 162
    float _S21 = max(_S20, 9.9999997473787516e-06f);
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    bool _S22 = clipNear_0 > 0.0f;

#line 166
    if(_S22)
    {

#line 166
        pixelAspect_0 = clipNear_0 / _S21;

#line 166
    }
    else
    {

#line 166
        pixelAspect_0 = 0.0f;

#line 166
    }

#line 166
    (&ray_0)->TMin_0 = pixelAspect_0;
    bool _S23 = clipFar_0 > 0.0f;

#line 167
    if(_S23)
    {

#line 167
        pixelAspect_0 = clipFar_0 / _S21;

#line 167
    }
    else
    {

#line 167
        pixelAspect_0 = 1.00000001504746622e+30f;

#line 167
    }

#line 167
    (&ray_0)->TMax_0 = pixelAspect_0;

    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, ((&kernelContext_10)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 171
        bool _S24 = ((&q_0)->next());

#line 171
        if(_S24)
        {
        }
        else
        {

#line 171
            break;
        }

#line 171
    }

    float3 _S25 = float3(0.0f) ;

#line 178
    bool hasPrev_0 = (&kernelContext_10)->camera_0[int(18)] != 0.0f;
    float2 _S26 = float2(0.0f, 0.0f);



    uint _S27 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 183
    float depth_0;

#line 183
    float faceSdf_0;

#line 183
    float2 motion_0;

#line 183
    float2 uv_1;

#line 183
    float3 n_1;

#line 183
    float3 tangent_0;

#line 183
    float3 albedo_0;

#line 183
    uint id_0;

#line 183
    uint matId_0;

#line 183
    if(_S27 == 1U)
    {
        uint instance_0 = ((&q_0)->get_committed_instance_id());
        uint inst_0 = instance_0 * 16U;
        uint _S28 = (&kernelContext_10)->instances_0[inst_0 + 1U];

#line 187
        uint _S29 = ((&q_0)->get_committed_primitive_id());

#line 187
        uint tri_1 = _S28 + 3U * _S29;
        uint vo_1 = (&kernelContext_10)->instances_0[inst_0];
        uint _S30 = instance_0 + 1U;
        uint _S31 = inst_0 + 2U;

#line 190
        uint _S32 = (&kernelContext_10)->instances_0[_S31] + 1U;
        float _S33 = ((&q_0)->get_committed_distance());

#line 191
        float _S34 = _S33 * _S20;

        uint i0_0 = (&kernelContext_10)->indices_0[tri_1] + vo_1;
        uint i1_0 = (&kernelContext_10)->indices_0[tri_1 + 1U] + vo_1;
        uint i2_0 = (&kernelContext_10)->indices_0[tri_1 + 2U] + vo_1;
        uint _S35 = inst_0 + 4U;

#line 196
        float3 _S36 = vertex_0(i0_0, &kernelContext_10);

#line 196
        float3 _S37 = transformPoint_0(_S35, _S36, &kernelContext_10);

#line 196
        float3 _S38 = vertex_0(i1_0, &kernelContext_10);

#line 196
        float3 _S39 = transformPoint_0(_S35, _S38, &kernelContext_10);

#line 196
        float3 _S40 = vertex_0(i2_0, &kernelContext_10);

#line 196
        float3 _S41 = transformPoint_0(_S35, _S40, &kernelContext_10);


        float3 _S42 = _S39 - _S37;

#line 199
        float3 _S43 = _S41 - _S37;

#line 199
        float3 ng_0 = normalize(cross(_S42, _S43));

#line 204
        float _S44 = ((&q_0)->get_committed_distance());

#line 204
        float3 e3_0 = org_1 + (&ray_0)->Direction_0 * float3(_S44)  - _S37;
        float d11_0 = dot(_S42, _S42);
        float d12_0 = dot(_S42, _S43);
        float d22_0 = dot(_S43, _S43);
        float _S45 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S46 = dot(e3_0, _S42);

#line 209
        float _S47 = dot(e3_0, _S43);

#line 209
        float b1_0 = (d22_0 * _S46 - d12_0 * _S47) / _S45;
        float b2_0 = (d11_0 * _S47 - d12_0 * _S46) / _S45;

        if(hasPrev_0)
        {
            float _S48 = 1.0f - b1_0 - b2_0;

#line 214
            float3 _S49 = prevVertex_0(i0_0, &kernelContext_10);

#line 214
            float3 _S50 = float3(_S48)  * _S49;

#line 214
            float3 _S51 = prevVertex_0(i1_0, &kernelContext_10);

#line 214
            float3 _S52 = _S50 + float3(b1_0)  * _S51;

#line 214
            float3 _S53 = prevVertex_0(i2_0, &kernelContext_10);

#line 214
            float3 _S54 = prevTransformPoint_0(instance_0, _S52 + float3(b2_0)  * _S53, &kernelContext_10);

#line 214
            float2 _S55 = projectPrev_0(_S54, fullW_1, fullH_1, aspect_3, px_1, prevOrtho_2, &kernelContext_10);

#line 214
            motion_0 = _S55;

#line 212
        }
        else
        {

#line 212
            motion_0 = _S26;

#line 212
        }

#line 219
        float _S56 = 1.0f - b1_0 - b2_0;

#line 219
        float3 _S57 = vertexNormal_0(i0_0, &kernelContext_10);

#line 219
        float3 _S58 = float3(_S56) ;

#line 219
        float3 _S59 = _S58 * _S57;

#line 219
        float3 _S60 = vertexNormal_0(i1_0, &kernelContext_10);

#line 219
        float3 _S61 = float3(b1_0) ;

#line 219
        float3 _S62 = _S59 + _S61 * _S60;

#line 219
        float3 _S63 = vertexNormal_0(i2_0, &kernelContext_10);

#line 219
        float3 _S64 = float3(b2_0) ;

#line 219
        float3 nsObj_0 = _S62 + _S64 * _S63;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 220
            float3 _S65 = transformNormal_0(_S35, nsObj_0, &kernelContext_10);

            float3 n_2 = normalize(_S65);
            if((dot(n_2, ng_0)) < 0.0f)
            {

#line 223
                n_1 = - n_2;

#line 223
            }
            else
            {

#line 223
                n_1 = n_2;

#line 223
            }

#line 220
        }
        else
        {

#line 220
            n_1 = ng_0;

#line 220
        }

#line 226
        if((dot(ng_0, (&ray_0)->Direction_0)) > 0.0f)
        {

#line 226
            n_1 = - n_1;

#line 226
        }


        uint mi_1 = (&kernelContext_10)->instances_0[_S31] * 56U;
        uint matFlags_0 = (as_type<uint>(((&kernelContext_10)->materials_0[mi_1 + 35U])));
        float3 albedo_1 = float3((&kernelContext_10)->materials_0[mi_1], (&kernelContext_10)->materials_0[mi_1 + 1U], (&kernelContext_10)->materials_0[mi_1 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S66 = 8U * i0_0;
            uint _S67 = 8U * i1_0;
            uint _S68 = 8U * i2_0;

#line 236
            tangent_0 = albedo_1 * (_S58 * float3((&kernelContext_10)->uvs_0[_S66 + 4U], (&kernelContext_10)->uvs_0[_S66 + 5U], (&kernelContext_10)->uvs_0[_S66 + 6U]) + _S61 * float3((&kernelContext_10)->uvs_0[_S67 + 4U], (&kernelContext_10)->uvs_0[_S67 + 5U], (&kernelContext_10)->uvs_0[_S67 + 6U]) + _S64 * float3((&kernelContext_10)->uvs_0[_S68 + 4U], (&kernelContext_10)->uvs_0[_S68 + 5U], (&kernelContext_10)->uvs_0[_S68 + 6U]));

#line 232
        }
        else
        {

#line 232
            tangent_0 = albedo_1;

#line 232
        }

#line 239
        uint _S69 = 8U * i0_0;

#line 239
        float2 uv0_1 = float2((&kernelContext_10)->uvs_0[_S69], (&kernelContext_10)->uvs_0[_S69 + 1U]);
        uint _S70 = 8U * i1_0;
        uint _S71 = 8U * i2_0;
        float2 _S72 = float2((&kernelContext_10)->uvs_0[_S70], (&kernelContext_10)->uvs_0[_S70 + 1U]) - uv0_1;

#line 242
        float2 _S73 = float2(b1_0) ;

#line 242
        float2 _S74 = float2((&kernelContext_10)->uvs_0[_S71], (&kernelContext_10)->uvs_0[_S71 + 1U]) - uv0_1;

#line 242
        float2 _S75 = float2(b2_0) ;

#line 242
        float2 uv_2 = uv0_1 + _S73 * _S72 + _S75 * _S74;
        uint texBase_0 = uint((&kernelContext_10)->materials_0[mi_1 + 10U]);
        if(texBase_0 > 0U)
        {

            if((matFlags_0 & 2U) != 0U)
            {
                float2 u10_0 = float2((&kernelContext_10)->uvs_0[_S69 + 2U], (&kernelContext_10)->uvs_0[_S69 + 3U]);

#line 249
                uv_1 = u10_0 + _S73 * (float2((&kernelContext_10)->uvs_0[_S70 + 2U], (&kernelContext_10)->uvs_0[_S70 + 3U]) - u10_0) + _S75 * (float2((&kernelContext_10)->uvs_0[_S71 + 2U], (&kernelContext_10)->uvs_0[_S71 + 3U]) - u10_0);

#line 247
            }
            else
            {

#line 247
                uv_1 = uv_2;

#line 247
            }

#line 247
            tangent_0 = tangent_0 * (((&(&kernelContext_10)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_10)->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).xyz;

#line 244
        }

#line 261
        float _S76 = _S72.x;

#line 261
        float _S77 = _S74.y;

#line 261
        float _S78 = _S72.y;

#line 261
        float _S79 = _S74.x;

#line 261
        float det_0 = _S76 * _S77 - _S78 * _S79;
        uint texNm_0 = uint((&kernelContext_10)->materials_0[mi_1 + 13U]);
        if(texNm_0 > 0U)
        {

#line 263
            _S15 = (abs(det_0)) > 9.99999968265522539e-21f;

#line 263
        }
        else
        {

#line 263
            _S15 = false;

#line 263
        }

#line 263
        if(_S15)
        {

#line 263
            float3 _S80 = float3(det_0) ;

            float3 dPdu_0 = (_S42 * float3(_S77)  - _S43 * float3(_S78) ) / _S80;
            float3 dPdv_0 = (_S43 * float3(_S76)  - _S42 * float3(_S79) ) / _S80;
            float3 tg_0 = dPdu_0 - n_1 * float3(dot(n_1, dPdu_0)) ;
            if((dot(tg_0, tg_0)) > 9.99999968265522539e-21f)
            {
                float3 tg_1 = normalize(tg_0);
                float3 bt_0 = cross(n_1, tg_1);
                if((dot(bt_0, dPdv_0)) > 0.0f)
                {

#line 272
                    albedo_0 = - bt_0;

#line 272
                }
                else
                {

#line 272
                    albedo_0 = bt_0;

#line 272
                }

                float3 nt_0 = (((&(&kernelContext_10)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_10)->texHeap_0->linearSampler_0), (uv_2), level((0.0f)))).xyz * float3(2.0f)  - float3(1.0f) ;
                float sc_0 = (&kernelContext_10)->materials_0[mi_1 + 14U];

#line 275
                n_1 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * albedo_0 + float3(nt_0.z)  * n_1);

#line 268
            }

#line 263
        }

#line 280
        float s0_0 = (&kernelContext_10)->vfaceSdf_0[i0_0];
        float s1_0 = (&kernelContext_10)->vfaceSdf_0[i1_0];
        float s2_0 = (&kernelContext_10)->vfaceSdf_0[i2_0];
        if(s0_0 >= 0.0f)
        {

#line 283
            _S15 = s1_0 >= 0.0f;

#line 283
        }
        else
        {

#line 283
            _S15 = false;

#line 283
        }

#line 283
        if(_S15)
        {

#line 283
            _S15 = s2_0 >= 0.0f;

#line 283
        }
        else
        {

#line 283
            _S15 = false;

#line 283
        }

#line 283
        if(_S15)
        {

#line 283
            depth_0 = _S56 * s0_0 + b1_0 * s1_0 + b2_0 * s2_0;

#line 283
        }
        else
        {

#line 283
            depth_0 = -1.0f;

#line 283
        }

#line 290
        if((abs(det_0)) > 9.999999960041972e-13f)
        {

#line 290
            albedo_0 = (float3(_S76)  * _S43 - float3(_S79)  * _S42) / float3(det_0) ;

#line 290
        }
        else
        {

#line 290
            albedo_0 = _S25;

#line 290
        }



        float3 tCand_0 = albedo_0 - n_1 * float3(dot(albedo_0, n_1)) ;
        if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
        {

#line 295
            float3 fb_0;

            if((abs(n_1.y)) < 0.89999997615814209f)
            {

#line 297
                fb_0 = float3(0.0f, 1.0f, 0.0f);

#line 297
            }
            else
            {

#line 297
                fb_0 = float3(1.0f, 0.0f, 0.0f);

#line 297
            }

#line 297
            albedo_0 = fb_0 - n_1 * float3(dot(fb_0, n_1)) ;

#line 295
        }
        else
        {

#line 295
            albedo_0 = tCand_0;

#line 295
        }

#line 300
        float3 _S81 = normalize(albedo_0);

#line 174
        float3 _S82 = tangent_0;

#line 181
        float _S83 = depth_0;

#line 181
        depth_0 = _S34;

#line 181
        id_0 = _S30;

#line 181
        matId_0 = _S32;

#line 181
        uv_1 = uv_2;

#line 181
        faceSdf_0 = _S83;

#line 181
        tangent_0 = _S81;

#line 181
        albedo_0 = _S82;

    }
    else
    {

#line 302
        if(hasPrev_0)
        {

#line 302
            float2 _S84 = projectPrevDir_0((&ray_0)->Direction_0, fullW_1, fullH_1, aspect_3, px_1, prevOrtho_2, &kernelContext_10);

#line 302
            motion_0 = _S84;

#line 302
        }
        else
        {

#line 302
            motion_0 = _S26;

#line 302
        }

#line 302
        n_1 = _S25;

#line 302
        depth_0 = 0.0f;

#line 302
        id_0 = 0U;

#line 302
        matId_0 = 0U;

#line 302
        uv_1 = _S26;

#line 302
        faceSdf_0 = -1.0f;

#line 302
        tangent_0 = _S25;

#line 302
        albedo_0 = _S25;

#line 183
    }

#line 308
    bool _S85 = (&kernelContext_10)->camera_0[int(3)] != 0.0f;

#line 308
    uint k_0 = 0U;

#line 308
    float cover_0 = 0.0f;
    for(;;)
    {

#line 309
        if(k_0 < 16U)
        {
        }
        else
        {

#line 309
            break;
        }

        thread float3 sorg_0;

#line 312
        thread float3 sdir_0;

#line 312
        float3 _S86 = pixelRay_0(float2(_S16 + (float(k_0 % 4U) + 0.5f) / 4.0f, _S18 + (float(k_0 / 4U) + 0.5f) / 4.0f), fullW_1, fullH_1, t_1, aspect_3, isOrtho_1, &sorg_0, &sdir_0, &kernelContext_10);

        float _S87 = max(- _S86.z, 9.9999997473787516e-06f);
        thread RayDesc_0 sr_0;
        (&sr_0)->Origin_0 = sorg_0;
        (&sr_0)->Direction_0 = sdir_0;
        if(_S22)
        {

#line 318
            pixelAspect_0 = clipNear_0 / _S87;

#line 318
        }
        else
        {

#line 318
            pixelAspect_0 = 0.0f;

#line 318
        }

#line 318
        (&sr_0)->TMin_0 = pixelAspect_0;

#line 318
        float _S88;
        if(_S23)
        {

#line 319
            _S88 = clipFar_0 / _S87;

#line 319
        }
        else
        {

#line 319
            _S88 = 1.00000001504746622e+30f;

#line 319
        }

#line 319
        (&sr_0)->TMax_0 = _S88;

#line 319
        uint layer_0 = 0U;

#line 319
        float through_0 = 1.0f;

#line 319
        float seen_1 = 0.0f;


        for(;;)
        {

#line 322
            if(layer_0 < 8U)
            {

#line 322
                _S15 = through_0 > 0.0f;

#line 322
            }
            else
            {

#line 322
                _S15 = false;

#line 322
            }

#line 322
            if(_S15)
            {
            }
            else
            {

#line 322
                seen_0 = seen_1;

#line 322
                break;
            }
            if(((&sr_0)->TMax_0) <= ((&sr_0)->TMin_0))
            {

#line 324
                seen_0 = seen_1;
                break;
            }

#line 326
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
            (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_10)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 328
                bool _S89 = ((&sq_0)->next());

#line 328
                if(_S89)
                {
                }
                else
                {

#line 328
                    break;
                }

#line 328
            }
            uint _S90 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 329
            if(_S90 != 1U)
            {

#line 329
                seen_0 = seen_1;
                break;
            }

#line 331
            uint _S91 = ((&sq_0)->get_committed_instance_id());

#line 331
            if((((&kernelContext_10)->instances_0[_S91 * 16U + 3U] >> 24U) & 32U) != 0U)
            {

#line 331
                seen_0 = seen_1;
                break;
            }

#line 333
            if(!_S85)
            {

#line 333
                seen_0 = 1.0f;


                break;
            }
            uint _S92 = ((&sq_0)->get_committed_instance_id());

#line 338
            uint _S93 = ((&sq_0)->get_committed_primitive_id());

#line 338
            float2 _S94 = ((&sq_0)->get_committed_triangle_barycentric_coord());

#line 338
            float _S95 = opacityAt_0(_S92, _S93, _S94, &kernelContext_10);
            float seen_2 = seen_1 + through_0 * _S95;
            float through_1 = through_0 * (1.0f - _S95);
            float _S96 = ((&sq_0)->get_committed_distance());

#line 341
            float step_0 = _S96 + 9.9999997473787516e-05f;
            (&sr_0)->Origin_0 = (&sr_0)->Origin_0 + (&sr_0)->Direction_0 * float3(step_0) ;
            (&sr_0)->TMin_0 = 0.0f;
            if(_S23)
            {

#line 345
                (&sr_0)->TMax_0 = max((&sr_0)->TMax_0 - step_0, 0.0f);

#line 344
            }

#line 322
            layer_0 = layer_0 + 1U;

#line 322
            through_0 = through_1;

#line 322
            seen_1 = seen_2;

#line 322
        }

#line 347
        float cover_1 = cover_0 + seen_0;

#line 309
        k_0 = k_0 + 1U;

#line 309
        cover_0 = cover_1;

#line 309
    }

#line 350
    uint pixel_0 = _S17 * w_2 + _S14;
    uint _S97 = 3U * pixel_0;

#line 351
    *((&kernelContext_10)->normalsOut_0+_S97) = n_1.x;
    uint _S98 = _S97 + 1U;

#line 352
    *((&kernelContext_10)->normalsOut_0+_S98) = n_1.y;
    uint _S99 = _S97 + 2U;

#line 353
    *((&kernelContext_10)->normalsOut_0+_S99) = n_1.z;
    *((&kernelContext_10)->coverage_0+pixel_0) = cover_0 / 16.0f;
    uint _S100 = 4U * pixel_0;

#line 355
    *((&kernelContext_10)->albedoDepth_0+_S100) = albedo_0.x;
    *((&kernelContext_10)->albedoDepth_0+(_S100 + 1U)) = albedo_0.y;
    *((&kernelContext_10)->albedoDepth_0+(_S100 + 2U)) = albedo_0.z;
    *((&kernelContext_10)->albedoDepth_0+(_S100 + 3U)) = depth_0;
    *((&kernelContext_10)->objectIds_0+pixel_0) = id_0;
    *((&kernelContext_10)->materialIds_0+pixel_0) = matId_0;
    uint _S101 = 2U * pixel_0;

#line 361
    *((&kernelContext_10)->motionOut_0+_S101) = motion_0.x;
    *((&kernelContext_10)->motionOut_0+(_S101 + 1U)) = motion_0.y;
    *((&kernelContext_10)->uvSdfOut_0+_S97) = uv_1.x;
    *((&kernelContext_10)->uvSdfOut_0+_S98) = uv_1.y;
    *((&kernelContext_10)->uvSdfOut_0+_S99) = faceSdf_0;
    *((&kernelContext_10)->tangentOut_0+_S97) = tangent_0.x;
    *((&kernelContext_10)->tangentOut_0+_S98) = tangent_0.y;
    *((&kernelContext_10)->tangentOut_0+_S99) = tangent_0.z;
    return;
}

