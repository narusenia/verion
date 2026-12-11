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


#line 122
float3 pixelDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* dir_0, KernelContext_0 thread* kernelContext_0)
{


    float3 d_0 = normalize(float3((2.0f * px_0.x / float(w_0) - 1.0f + kernelContext_0->camera_0[int(16)]) * aspect_0 * t_0, (1.0f - 2.0f * px_0.y / float(h_0) + kernelContext_0->camera_0[int(17)]) * t_0, -1.0f));

#line 126
    uint r_0 = 0U;
    for(;;)
    {

#line 127
        if(r_0 < 3U)
        {
        }
        else
        {

#line 127
            break;
        }

#line 128
        uint _S1 = 4U * r_0;

#line 128
        (*dir_0)[r_0] = kernelContext_0->camera_0[4U + _S1] * d_0.x + kernelContext_0->camera_0[5U + _S1] * d_0.y + kernelContext_0->camera_0[6U + _S1] * d_0.z;

#line 127
        r_0 = r_0 + 1U;

#line 127
    }

    return d_0;
}


#line 27
float3 vertex_0(uint v_0, KernelContext_0 thread* kernelContext_1)
{

#line 27
    uint _S2 = 3U * v_0;

#line 27
    return float3(kernelContext_1->positions_0[_S2], kernelContext_1->positions_0[_S2 + 1U], kernelContext_1->positions_0[_S2 + 2U]);
}


#line 83
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 r_1;

#line 85
    uint row_0 = 0U;
    for(;;)
    {

#line 86
        if(row_0 < 3U)
        {
        }
        else
        {

#line 86
            break;
        }
        uint o_0 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_2->instances_0[o_0]))) * p_0.x + (as_type<float>((kernelContext_2->instances_0[o_0 + 1U]))) * p_0.y + (as_type<float>((kernelContext_2->instances_0[o_0 + 2U]))) * p_0.z + (as_type<float>((kernelContext_2->instances_0[o_0 + 3U])));

#line 86
        row_0 = row_0 + 1U;

#line 86
    }

#line 91
    return r_1;
}


#line 29
float3 prevVertex_0(uint v_1, KernelContext_0 thread* kernelContext_3)
{

#line 29
    uint _S3 = 3U * v_1;

#line 29
    return float3(kernelContext_3->prevPositions_0[_S3], kernelContext_3->prevPositions_0[_S3 + 1U], kernelContext_3->prevPositions_0[_S3 + 2U]);
}


#line 31
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_4)
{
    uint _S4 = instIdx_0 * 12U;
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
        uint o_1 = _S4 + 4U * row_1;
        r_2[row_1] = kernelContext_4->prevInstances_0[o_1] * p_1.x + kernelContext_4->prevInstances_0[o_1 + 1U] * p_1.y + kernelContext_4->prevInstances_0[o_1 + 2U] * p_1.z + kernelContext_4->prevInstances_0[o_1 + 3U];

#line 35
        row_1 = row_1 + 1U;

#line 35
    }

#line 40
    return r_2;
}

float2 projectPrev_0(float3 pPrevWorld_0, float w_1, float h_1, float aspect_1, float2 curPx_0, KernelContext_0 thread* kernelContext_5)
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

#line 59
    return float2(0.5f * (pc_0.x / - pc_0.z / (aspect_1 * prevTan_0) - kernelContext_5->camera_0[int(32)] + 1.0f) * w_1, 0.5f * (1.0f - (pc_0.y / - pc_0.z / prevTan_0 - kernelContext_5->camera_0[int(33)])) * h_1) - curPx_0;
}


#line 81
float3 vertexNormal_0(uint v_2, KernelContext_0 thread* kernelContext_6)
{

#line 81
    uint _S5 = 3U * v_2;

#line 81
    return float3(kernelContext_6->vnormals_0[_S5], kernelContext_6->vnormals_0[_S5 + 1U], kernelContext_6->vnormals_0[_S5 + 2U]);
}


#line 94
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_7)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_7->instances_0[base_1]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_7->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_7->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_7->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 99
    float s_0;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 100
        s_0 = -1.0f;

#line 100
    }
    else
    {

#line 100
        s_0 = 1.0f;

#line 100
    }
    return float3(s_0)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 62
float2 projectPrevDir_0(float3 worldDir_0, float w_2, float h_2, float aspect_2, float2 curPx_1, KernelContext_0 thread* kernelContext_8)
{
    thread float3 pc_1;

#line 64
    uint r_4 = 0U;
    for(;;)
    {

#line 65
        if(r_4 < 3U)
        {
        }
        else
        {

#line 65
            break;
        }
        uint o_3 = 20U + 4U * r_4;
        pc_1[r_4] = kernelContext_8->camera_0[o_3] * worldDir_0.x + kernelContext_8->camera_0[o_3 + 1U] * worldDir_0.y + kernelContext_8->camera_0[o_3 + 2U] * worldDir_0.z;

#line 65
        r_4 = r_4 + 1U;

#line 65
    }

#line 70
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 71
        return float2(0.0f, 0.0f);
    }

#line 72
    float prevTan_1 = kernelContext_8->camera_0[int(19)];

#line 78
    return float2(0.5f * (pc_1.x / - pc_1.z / (aspect_2 * prevTan_1) - kernelContext_8->camera_0[int(32)] + 1.0f) * w_2, 0.5f * (1.0f - (pc_1.y / - pc_1.z / prevTan_1 - kernelContext_8->camera_0[int(33)])) * h_2) - curPx_1;
}


#line 104
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_9)
{
    uint _S6 = instIdx_1 * 16U;

#line 106
    uint mi_0 = kernelContext_9->instances_0[_S6 + 2U] * 32U;
    float op_0 = kernelContext_9->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_9->materials_0[mi_0 + 23U]);

#line 108
    bool _S7;
    if(tex_0 > 0U)
    {

#line 109
        _S7 = op_0 > 0.0f;

#line 109
    }
    else
    {

#line 109
        _S7 = false;

#line 109
    }

#line 109
    float op_1;

#line 109
    if(_S7)
    {
        uint tri_0 = kernelContext_9->instances_0[_S6 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_9->instances_0[_S6];
        float2 uv0_0 = float2(kernelContext_9->uvs_0[2U * (kernelContext_9->indices_0[tri_0] + vo_0)], kernelContext_9->uvs_0[2U * (kernelContext_9->indices_0[tri_0] + vo_0) + 1U]);
        uint _S8 = tri_0 + 1U;
        uint _S9 = tri_0 + 2U;
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_9->uvs_0[2U * (kernelContext_9->indices_0[_S8] + vo_0)], kernelContext_9->uvs_0[2U * (kernelContext_9->indices_0[_S8] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_9->uvs_0[2U * (kernelContext_9->indices_0[_S9] + vo_0)], kernelContext_9->uvs_0[2U * (kernelContext_9->indices_0[_S9] + vo_0) + 1U]) - uv0_0);

#line 116
        op_1 = op_0 * (((&kernelContext_9->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_9->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 109
    }
    else
    {

#line 109
        op_1 = op_0;

#line 109
    }

#line 119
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


#line 134 "shaders/gbuffer.slang"
[[kernel]] void gbuffer(uint3 tid_0 [[thread_position_in_grid]], float device* camera_1 [[buffer(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* prevPositions_1 [[buffer(14)]], float device* prevInstances_1 [[buffer(15)]], float device* vnormals_1 [[buffer(8)]], float device* materials_1 [[buffer(6)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* vfaceSdf_1 [[buffer(17)]], float device* normalsOut_1 [[buffer(9)]], float device* coverage_1 [[buffer(13)]], float device* albedoDepth_1 [[buffer(10)]], uint device* objectIds_1 [[buffer(11)]], uint device* materialIds_1 [[buffer(12)]], float device* motionOut_1 [[buffer(16)]], float device* uvSdfOut_1 [[buffer(18)]], float device* tangentOut_1 [[buffer(19)]])
{

#line 134
    float seen_0;

#line 134
    thread KernelContext_0 kernelContext_10;

#line 134
    (&kernelContext_10)->camera_0 = camera_1;

#line 134
    (&kernelContext_10)->scene_0 = scene_1;

#line 134
    (&kernelContext_10)->instances_0 = instances_1;

#line 134
    (&kernelContext_10)->indices_0 = indices_1;

#line 134
    (&kernelContext_10)->positions_0 = positions_1;

#line 134
    (&kernelContext_10)->prevPositions_0 = prevPositions_1;

#line 134
    (&kernelContext_10)->prevInstances_0 = prevInstances_1;

#line 134
    (&kernelContext_10)->vnormals_0 = vnormals_1;

#line 134
    (&kernelContext_10)->materials_0 = materials_1;

#line 134
    (&kernelContext_10)->uvs_0 = uvs_1;

#line 134
    (&kernelContext_10)->texHeap_0 = texHeap_1;

#line 134
    (&kernelContext_10)->vfaceSdf_0 = vfaceSdf_1;

#line 134
    (&kernelContext_10)->normalsOut_0 = normalsOut_1;

#line 134
    (&kernelContext_10)->coverage_0 = coverage_1;

#line 134
    (&kernelContext_10)->albedoDepth_0 = albedoDepth_1;

#line 134
    (&kernelContext_10)->objectIds_0 = objectIds_1;

#line 134
    (&kernelContext_10)->materialIds_0 = materialIds_1;

#line 134
    (&kernelContext_10)->motionOut_0 = motionOut_1;

#line 134
    (&kernelContext_10)->uvSdfOut_0 = uvSdfOut_1;

#line 134
    (&kernelContext_10)->tangentOut_0 = tangentOut_1;

    uint w_3 = uint(camera_1[int(0)]);
    uint h_3 = uint(camera_1[int(1)]);
    uint _S10 = tid_0.x;

#line 138
    bool _S11;

#line 138
    if(_S10 >= w_3)
    {

#line 138
        _S11 = true;

#line 138
    }
    else
    {

#line 138
        _S11 = (tid_0.y) >= h_3;

#line 138
    }

#line 138
    if(_S11)
    {

#line 139
        return;
    }
    float t_1 = (&kernelContext_10)->camera_0[int(2)];
    float aspect_3 = (&kernelContext_10)->camera_0[int(0)] / (&kernelContext_10)->camera_0[int(1)];
    float _S12 = float(_S10);

#line 143
    uint _S13 = tid_0.y;

#line 143
    float _S14 = float(_S13);

#line 143
    float2 px_1 = float2(_S12 + 0.5f, _S14 + 0.5f);

    float3 org_0 = float3((&kernelContext_10)->camera_0[int(7)], (&kernelContext_10)->camera_0[int(11)], (&kernelContext_10)->camera_0[int(15)]);

#line 144
    thread float3 dir_1;

#line 144
    float3 _S15 = pixelDir_0(px_1, w_3, h_3, t_1, aspect_3, &dir_1, &kernelContext_10);


    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_0;
    (&ray_0)->Direction_0 = normalize(dir_1);
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = 1.00000001504746622e+30f;

    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, ((&kernelContext_10)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 155
        bool _S16 = ((&q_0)->next());

#line 155
        if(_S16)
        {
        }
        else
        {

#line 155
            break;
        }

#line 155
    }

    float3 _S17 = float3(0.0f) ;

#line 162
    bool hasPrev_0 = (&kernelContext_10)->camera_0[int(18)] != 0.0f;
    float2 _S18 = float2(0.0f, 0.0f);



    uint _S19 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 167
    float2 motion_0;

#line 167
    float2 uv_1;

#line 167
    float3 n_1;

#line 167
    float3 tangent_0;

#line 167
    float3 albedo_0;

#line 167
    float depth_0;

#line 167
    float faceSdf_0;

#line 167
    uint id_0;

#line 167
    uint matId_0;

#line 167
    if(_S19 == 1U)
    {
        uint instance_0 = ((&q_0)->get_committed_instance_id());
        uint inst_0 = instance_0 * 16U;
        uint _S20 = (&kernelContext_10)->instances_0[inst_0 + 1U];

#line 171
        uint _S21 = ((&q_0)->get_committed_primitive_id());

#line 171
        uint tri_1 = _S20 + 3U * _S21;
        uint vo_1 = (&kernelContext_10)->instances_0[inst_0];
        uint _S22 = instance_0 + 1U;
        uint _S23 = inst_0 + 2U;

#line 174
        uint _S24 = (&kernelContext_10)->instances_0[_S23] + 1U;
        float _S25 = ((&q_0)->get_committed_distance());

#line 175
        float _S26 = _S25 * - _S15.z;

        uint i0_0 = (&kernelContext_10)->indices_0[tri_1] + vo_1;
        uint i1_0 = (&kernelContext_10)->indices_0[tri_1 + 1U] + vo_1;
        uint i2_0 = (&kernelContext_10)->indices_0[tri_1 + 2U] + vo_1;
        uint _S27 = inst_0 + 4U;

#line 180
        float3 _S28 = vertex_0(i0_0, &kernelContext_10);

#line 180
        float3 _S29 = transformPoint_0(_S27, _S28, &kernelContext_10);

#line 180
        float3 _S30 = vertex_0(i1_0, &kernelContext_10);

#line 180
        float3 _S31 = transformPoint_0(_S27, _S30, &kernelContext_10);

#line 180
        float3 _S32 = vertex_0(i2_0, &kernelContext_10);

#line 180
        float3 _S33 = transformPoint_0(_S27, _S32, &kernelContext_10);


        float3 _S34 = _S31 - _S29;

#line 183
        float3 _S35 = _S33 - _S29;

#line 183
        float3 ng_0 = normalize(cross(_S34, _S35));

#line 188
        float _S36 = ((&q_0)->get_committed_distance());

#line 188
        float3 e3_0 = org_0 + (&ray_0)->Direction_0 * float3(_S36)  - _S29;
        float d11_0 = dot(_S34, _S34);
        float d12_0 = dot(_S34, _S35);
        float d22_0 = dot(_S35, _S35);
        float _S37 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S38 = dot(e3_0, _S34);

#line 193
        float _S39 = dot(e3_0, _S35);

#line 193
        float b1_0 = (d22_0 * _S38 - d12_0 * _S39) / _S37;
        float b2_0 = (d11_0 * _S39 - d12_0 * _S38) / _S37;

        if(hasPrev_0)
        {
            float _S40 = 1.0f - b1_0 - b2_0;

#line 198
            float3 _S41 = prevVertex_0(i0_0, &kernelContext_10);

#line 198
            float3 _S42 = float3(_S40)  * _S41;

#line 198
            float3 _S43 = prevVertex_0(i1_0, &kernelContext_10);

#line 198
            float3 _S44 = _S42 + float3(b1_0)  * _S43;

#line 198
            float3 _S45 = prevVertex_0(i2_0, &kernelContext_10);

#line 198
            float3 _S46 = prevTransformPoint_0(instance_0, _S44 + float3(b2_0)  * _S45, &kernelContext_10);

#line 198
            float2 _S47 = projectPrev_0(_S46, (&kernelContext_10)->camera_0[int(0)], (&kernelContext_10)->camera_0[int(1)], aspect_3, px_1, &kernelContext_10);

#line 198
            motion_0 = _S47;

#line 196
        }
        else
        {

#line 196
            motion_0 = _S18;

#line 196
        }

#line 203
        float _S48 = 1.0f - b1_0 - b2_0;

#line 203
        float3 _S49 = vertexNormal_0(i0_0, &kernelContext_10);

#line 203
        float3 _S50 = float3(_S48)  * _S49;

#line 203
        float3 _S51 = vertexNormal_0(i1_0, &kernelContext_10);

#line 203
        float3 _S52 = _S50 + float3(b1_0)  * _S51;

#line 203
        float3 _S53 = vertexNormal_0(i2_0, &kernelContext_10);

#line 203
        float3 nsObj_0 = _S52 + float3(b2_0)  * _S53;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 204
            float3 _S54 = transformNormal_0(_S27, nsObj_0, &kernelContext_10);

            float3 n_2 = normalize(_S54);
            if((dot(n_2, ng_0)) < 0.0f)
            {

#line 207
                n_1 = - n_2;

#line 207
            }
            else
            {

#line 207
                n_1 = n_2;

#line 207
            }

#line 204
        }
        else
        {

#line 204
            n_1 = ng_0;

#line 204
        }

#line 210
        if((dot(ng_0, (&ray_0)->Direction_0)) > 0.0f)
        {

#line 210
            n_1 = - n_1;

#line 210
        }


        uint mi_1 = (&kernelContext_10)->instances_0[_S23] * 32U;
        float3 albedo_1 = float3((&kernelContext_10)->materials_0[mi_1], (&kernelContext_10)->materials_0[mi_1 + 1U], (&kernelContext_10)->materials_0[mi_1 + 2U]);
        uint _S55 = 2U * i0_0;

#line 215
        float2 uv0_1 = float2((&kernelContext_10)->uvs_0[_S55], (&kernelContext_10)->uvs_0[_S55 + 1U]);
        uint _S56 = 2U * i1_0;
        uint _S57 = 2U * i2_0;
        float2 _S58 = float2((&kernelContext_10)->uvs_0[_S56], (&kernelContext_10)->uvs_0[_S56 + 1U]) - uv0_1;

#line 218
        float2 _S59 = float2((&kernelContext_10)->uvs_0[_S57], (&kernelContext_10)->uvs_0[_S57 + 1U]) - uv0_1;

#line 218
        float2 uv_2 = uv0_1 + float2(b1_0)  * _S58 + float2(b2_0)  * _S59;
        uint texBase_0 = uint((&kernelContext_10)->materials_0[mi_1 + 10U]);
        if(texBase_0 > 0U)
        {

#line 220
            tangent_0 = albedo_1 * (((&(&kernelContext_10)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_10)->texHeap_0->linearSampler_0), (uv_2), level((0.0f)))).xyz;

#line 220
        }
        else
        {

#line 220
            tangent_0 = albedo_1;

#line 220
        }

#line 229
        float _S60 = _S58.x;

#line 229
        float _S61 = _S59.y;

#line 229
        float _S62 = _S58.y;

#line 229
        float _S63 = _S59.x;

#line 229
        float det_0 = _S60 * _S61 - _S62 * _S63;
        uint texNm_0 = uint((&kernelContext_10)->materials_0[mi_1 + 13U]);
        if(texNm_0 > 0U)
        {

#line 231
            _S11 = (abs(det_0)) > 9.99999968265522539e-21f;

#line 231
        }
        else
        {

#line 231
            _S11 = false;

#line 231
        }

#line 231
        if(_S11)
        {

#line 231
            float3 _S64 = float3(det_0) ;

            float3 dPdu_0 = (_S34 * float3(_S61)  - _S35 * float3(_S62) ) / _S64;
            float3 dPdv_0 = (_S35 * float3(_S60)  - _S34 * float3(_S63) ) / _S64;
            float3 tg_0 = dPdu_0 - n_1 * float3(dot(n_1, dPdu_0)) ;
            if((dot(tg_0, tg_0)) > 9.99999968265522539e-21f)
            {
                float3 tg_1 = normalize(tg_0);
                float3 bt_0 = cross(n_1, tg_1);
                if((dot(bt_0, dPdv_0)) > 0.0f)
                {

#line 240
                    albedo_0 = - bt_0;

#line 240
                }
                else
                {

#line 240
                    albedo_0 = bt_0;

#line 240
                }

                float3 nt_0 = (((&(&kernelContext_10)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_10)->texHeap_0->linearSampler_0), (uv_2), level((0.0f)))).xyz * float3(2.0f)  - float3(1.0f) ;
                float sc_0 = (&kernelContext_10)->materials_0[mi_1 + 14U];

#line 243
                n_1 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * albedo_0 + float3(nt_0.z)  * n_1);

#line 236
            }

#line 231
        }

#line 248
        float s0_0 = (&kernelContext_10)->vfaceSdf_0[i0_0];
        float s1_0 = (&kernelContext_10)->vfaceSdf_0[i1_0];
        float s2_0 = (&kernelContext_10)->vfaceSdf_0[i2_0];
        if(s0_0 >= 0.0f)
        {

#line 251
            _S11 = s1_0 >= 0.0f;

#line 251
        }
        else
        {

#line 251
            _S11 = false;

#line 251
        }

#line 251
        if(_S11)
        {

#line 251
            _S11 = s2_0 >= 0.0f;

#line 251
        }
        else
        {

#line 251
            _S11 = false;

#line 251
        }

#line 251
        if(_S11)
        {

#line 251
            depth_0 = _S48 * s0_0 + b1_0 * s1_0 + b2_0 * s2_0;

#line 251
        }
        else
        {

#line 251
            depth_0 = -1.0f;

#line 251
        }

#line 258
        if((abs(det_0)) > 9.999999960041972e-13f)
        {

#line 258
            albedo_0 = (float3(_S60)  * _S35 - float3(_S63)  * _S34) / float3(det_0) ;

#line 258
        }
        else
        {

#line 258
            albedo_0 = _S17;

#line 258
        }



        float3 tCand_0 = albedo_0 - n_1 * float3(dot(albedo_0, n_1)) ;
        if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
        {

#line 263
            float3 fb_0;

            if((abs(n_1.y)) < 0.89999997615814209f)
            {

#line 265
                fb_0 = float3(0.0f, 1.0f, 0.0f);

#line 265
            }
            else
            {

#line 265
                fb_0 = float3(1.0f, 0.0f, 0.0f);

#line 265
            }

#line 265
            albedo_0 = fb_0 - n_1 * float3(dot(fb_0, n_1)) ;

#line 263
        }
        else
        {

#line 263
            albedo_0 = tCand_0;

#line 263
        }

#line 268
        float3 _S65 = normalize(albedo_0);

#line 158
        float3 _S66 = tangent_0;

#line 165
        float _S67 = depth_0;

#line 165
        depth_0 = _S26;

#line 165
        id_0 = _S22;

#line 165
        matId_0 = _S24;

#line 165
        uv_1 = uv_2;

#line 165
        faceSdf_0 = _S67;

#line 165
        tangent_0 = _S65;

#line 165
        albedo_0 = _S66;

    }
    else
    {

#line 270
        if(hasPrev_0)
        {

#line 270
            float2 _S68 = projectPrevDir_0((&ray_0)->Direction_0, (&kernelContext_10)->camera_0[int(0)], (&kernelContext_10)->camera_0[int(1)], aspect_3, px_1, &kernelContext_10);

#line 270
            motion_0 = _S68;

#line 270
        }
        else
        {

#line 270
            motion_0 = _S18;

#line 270
        }

#line 270
        n_1 = _S17;

#line 270
        depth_0 = 0.0f;

#line 270
        id_0 = 0U;

#line 270
        matId_0 = 0U;

#line 270
        uv_1 = _S18;

#line 270
        faceSdf_0 = -1.0f;

#line 270
        tangent_0 = _S17;

#line 270
        albedo_0 = _S17;

#line 167
    }

#line 276
    bool _S69 = (&kernelContext_10)->camera_0[int(3)] != 0.0f;

#line 276
    uint k_0 = 0U;

#line 276
    float cover_0 = 0.0f;
    for(;;)
    {

#line 277
        if(k_0 < 16U)
        {
        }
        else
        {

#line 277
            break;
        }

        thread float3 sdir_0;

#line 280
        float3 _S70 = pixelDir_0(float2(_S12 + (float(k_0 % 4U) + 0.5f) / 4.0f, _S14 + (float(k_0 / 4U) + 0.5f) / 4.0f), w_3, h_3, t_1, aspect_3, &sdir_0, &kernelContext_10);

        thread RayDesc_0 sr_0;
        (&sr_0)->Origin_0 = org_0;
        (&sr_0)->Direction_0 = normalize(sdir_0);
        (&sr_0)->TMin_0 = 0.0f;
        (&sr_0)->TMax_0 = 1.00000001504746622e+30f;

#line 286
        uint layer_0 = 0U;

#line 286
        float through_0 = 1.0f;

#line 286
        float seen_1 = 0.0f;


        for(;;)
        {

#line 289
            if(layer_0 < 8U)
            {

#line 289
                _S11 = through_0 > 0.0f;

#line 289
            }
            else
            {

#line 289
                _S11 = false;

#line 289
            }

#line 289
            if(_S11)
            {
            }
            else
            {

#line 289
                seen_0 = seen_1;

#line 289
                break;
            }
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
            (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_10)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 293
                bool _S71 = ((&sq_0)->next());

#line 293
                if(_S71)
                {
                }
                else
                {

#line 293
                    break;
                }

#line 293
            }
            uint _S72 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 294
            if(_S72 != 1U)
            {

#line 294
                seen_0 = seen_1;
                break;
            }

#line 296
            if(!_S69)
            {

#line 296
                seen_0 = 1.0f;


                break;
            }
            uint _S73 = ((&sq_0)->get_committed_instance_id());

#line 301
            uint _S74 = ((&sq_0)->get_committed_primitive_id());

#line 301
            float2 _S75 = ((&sq_0)->get_committed_triangle_barycentric_coord());

#line 301
            float _S76 = opacityAt_0(_S73, _S74, _S75, &kernelContext_10);
            float seen_2 = seen_1 + through_0 * _S76;
            float through_1 = through_0 * (1.0f - _S76);
            float _S77 = ((&sq_0)->get_committed_distance());

#line 304
            (&sr_0)->Origin_0 = (&sr_0)->Origin_0 + (&sr_0)->Direction_0 * float3((_S77 + 9.9999997473787516e-05f)) ;

#line 289
            layer_0 = layer_0 + 1U;

#line 289
            through_0 = through_1;

#line 289
            seen_1 = seen_2;

#line 289
        }

#line 306
        float cover_1 = cover_0 + seen_0;

#line 277
        k_0 = k_0 + 1U;

#line 277
        cover_0 = cover_1;

#line 277
    }

#line 309
    uint pixel_0 = _S13 * w_3 + _S10;
    uint _S78 = 3U * pixel_0;

#line 310
    *((&kernelContext_10)->normalsOut_0+_S78) = n_1.x;
    uint _S79 = _S78 + 1U;

#line 311
    *((&kernelContext_10)->normalsOut_0+_S79) = n_1.y;
    uint _S80 = _S78 + 2U;

#line 312
    *((&kernelContext_10)->normalsOut_0+_S80) = n_1.z;
    *((&kernelContext_10)->coverage_0+pixel_0) = cover_0 / 16.0f;
    uint _S81 = 4U * pixel_0;

#line 314
    *((&kernelContext_10)->albedoDepth_0+_S81) = albedo_0.x;
    *((&kernelContext_10)->albedoDepth_0+(_S81 + 1U)) = albedo_0.y;
    *((&kernelContext_10)->albedoDepth_0+(_S81 + 2U)) = albedo_0.z;
    *((&kernelContext_10)->albedoDepth_0+(_S81 + 3U)) = depth_0;
    *((&kernelContext_10)->objectIds_0+pixel_0) = id_0;
    *((&kernelContext_10)->materialIds_0+pixel_0) = matId_0;
    uint _S82 = 2U * pixel_0;

#line 320
    *((&kernelContext_10)->motionOut_0+_S82) = motion_0.x;
    *((&kernelContext_10)->motionOut_0+(_S82 + 1U)) = motion_0.y;
    *((&kernelContext_10)->uvSdfOut_0+_S78) = uv_1.x;
    *((&kernelContext_10)->uvSdfOut_0+_S79) = uv_1.y;
    *((&kernelContext_10)->uvSdfOut_0+_S80) = faceSdf_0;
    *((&kernelContext_10)->tangentOut_0+_S78) = tangent_0.x;
    *((&kernelContext_10)->tangentOut_0+_S79) = tangent_0.y;
    *((&kernelContext_10)->tangentOut_0+_S80) = tangent_0.z;
    return;
}

