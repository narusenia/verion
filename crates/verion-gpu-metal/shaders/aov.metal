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


#line 17 "shaders/aov.slang"
struct KernelContext_0
{
    float device* camera_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* positions_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* coverage_0;
    float device* albedoDepth_0;
    uint device* objectIds_0;
    uint device* materialIds_0;
};


#line 51
float3 pixelDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* dir_0, KernelContext_0 thread* kernelContext_0)
{


    float3 d_0 = normalize(float3((2.0f * px_0.x / float(w_0) - 1.0f + kernelContext_0->camera_0[int(16)]) * aspect_0 * t_0, (1.0f - 2.0f * px_0.y / float(h_0) + kernelContext_0->camera_0[int(17)]) * t_0, -1.0f));

#line 55
    uint r_0 = 0U;
    for(;;)
    {

#line 56
        if(r_0 < 3U)
        {
        }
        else
        {

#line 56
            break;
        }

#line 57
        uint _S1 = 4U * r_0;

#line 57
        (*dir_0)[r_0] = kernelContext_0->camera_0[4U + _S1] * d_0.x + kernelContext_0->camera_0[5U + _S1] * d_0.y + kernelContext_0->camera_0[6U + _S1] * d_0.z;

#line 56
        r_0 = r_0 + 1U;

#line 56
    }

    return d_0;
}


#line 20
float3 vertex_0(uint v_0, KernelContext_0 thread* kernelContext_1)
{

#line 20
    uint _S2 = 3U * v_0;

#line 20
    return float3(kernelContext_1->positions_0[_S2], kernelContext_1->positions_0[_S2 + 1U], kernelContext_1->positions_0[_S2 + 2U]);
}


#line 22
float3 transformPoint_0(uint device* buf_0, uint base_0, float3 p_0)
{
    thread float3 r_1;

#line 24
    uint row_0 = 0U;
    for(;;)
    {

#line 25
        if(row_0 < 3U)
        {
        }
        else
        {

#line 25
            break;
        }
        uint o_0 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((buf_0[o_0]))) * p_0.x + (as_type<float>((buf_0[o_0 + 1U]))) * p_0.y + (as_type<float>((buf_0[o_0 + 2U]))) * p_0.z + (as_type<float>((buf_0[o_0 + 3U])));

#line 25
        row_0 = row_0 + 1U;

#line 25
    }

#line 30
    return r_1;
}

float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_2)
{
    uint _S3 = instIdx_0 * 16U;

#line 35
    uint mi_0 = kernelContext_2->instances_0[_S3 + 2U] * 24U;
    float op_0 = kernelContext_2->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_2->materials_0[mi_0 + 23U]);

#line 37
    bool _S4;
    if(tex_0 > 0U)
    {

#line 38
        _S4 = op_0 > 0.0f;

#line 38
    }
    else
    {

#line 38
        _S4 = false;

#line 38
    }

#line 38
    float op_1;

#line 38
    if(_S4)
    {
        uint tri_0 = kernelContext_2->instances_0[_S3 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_2->instances_0[_S3];
        float2 uv0_0 = float2(kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[tri_0] + vo_0)], kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[tri_0] + vo_0) + 1U]);
        uint _S5 = tri_0 + 1U;
        uint _S6 = tri_0 + 2U;
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S5] + vo_0)], kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S5] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S6] + vo_0)], kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S6] + vo_0) + 1U]) - uv0_0);

#line 45
        op_1 = op_0 * (((&kernelContext_2->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_2->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 38
    }
    else
    {

#line 38
        op_1 = op_0;

#line 38
    }

#line 48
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


#line 63 "shaders/aov.slang"
[[kernel]] void aov(uint3 tid_0 [[thread_position_in_grid]], float device* camera_1 [[buffer(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(6)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* coverage_1 [[buffer(11)]], float device* albedoDepth_1 [[buffer(8)]], uint device* objectIds_1 [[buffer(9)]], uint device* materialIds_1 [[buffer(10)]])
{

#line 63
    float seen_0;

#line 63
    thread KernelContext_0 kernelContext_3;

#line 63
    (&kernelContext_3)->camera_0 = camera_1;

#line 63
    (&kernelContext_3)->scene_0 = scene_1;

#line 63
    (&kernelContext_3)->instances_0 = instances_1;

#line 63
    (&kernelContext_3)->materials_0 = materials_1;

#line 63
    (&kernelContext_3)->indices_0 = indices_1;

#line 63
    (&kernelContext_3)->positions_0 = positions_1;

#line 63
    (&kernelContext_3)->uvs_0 = uvs_1;

#line 63
    (&kernelContext_3)->texHeap_0 = texHeap_1;

#line 63
    (&kernelContext_3)->coverage_0 = coverage_1;

#line 63
    (&kernelContext_3)->albedoDepth_0 = albedoDepth_1;

#line 63
    (&kernelContext_3)->objectIds_0 = objectIds_1;

#line 63
    (&kernelContext_3)->materialIds_0 = materialIds_1;

    uint w_1 = uint(camera_1[int(0)]);
    uint h_1 = uint(camera_1[int(1)]);
    uint _S7 = tid_0.x;

#line 67
    bool _S8;

#line 67
    if(_S7 >= w_1)
    {

#line 67
        _S8 = true;

#line 67
    }
    else
    {

#line 67
        _S8 = (tid_0.y) >= h_1;

#line 67
    }

#line 67
    if(_S8)
    {

#line 68
        return;
    }
    float t_1 = (&kernelContext_3)->camera_0[int(2)];
    float aspect_1 = (&kernelContext_3)->camera_0[int(0)] / (&kernelContext_3)->camera_0[int(1)];
    float _S9 = float(_S7);

#line 72
    uint _S10 = tid_0.y;

#line 72
    float _S11 = float(_S10);

#line 72
    float2 px_1 = float2(_S9 + 0.5f, _S11 + 0.5f);


    thread RayDesc_0 ray_0;
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = 1.00000001504746622e+30f;
    float3 org_0 = float3((&kernelContext_3)->camera_0[int(7)], (&kernelContext_3)->camera_0[int(11)], (&kernelContext_3)->camera_0[int(15)]);

#line 74
    thread float3 dir_1;

#line 74
    float3 _S12 = pixelDir_0(px_1, w_1, h_1, t_1, aspect_1, &dir_1, &kernelContext_3);

#line 80
    (&ray_0)->Origin_0 = org_0;
    (&ray_0)->Direction_0 = normalize(dir_1);

    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, ((&kernelContext_3)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 85
        bool _S13 = ((&q_0)->next());

#line 85
        if(_S13)
        {
        }
        else
        {

#line 85
            break;
        }

#line 85
    }

    float3 _S14 = float3(0.0f) ;



    uint _S15 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 91
    float3 albedo_0;

#line 91
    float depth_0;

#line 91
    uint id_0;

#line 91
    uint matId_0;

#line 91
    if(_S15 == 1U)
    {
        uint instance_0 = ((&q_0)->get_committed_instance_id());
        uint inst_0 = instance_0 * 16U;
        uint _S16 = (&kernelContext_3)->instances_0[inst_0 + 1U];

#line 95
        uint _S17 = ((&q_0)->get_committed_primitive_id());

#line 95
        uint tri_1 = _S16 + 3U * _S17;
        uint vo_1 = (&kernelContext_3)->instances_0[inst_0];
        uint _S18 = instance_0 + 1U;
        uint _S19 = inst_0 + 2U;

#line 98
        uint _S20 = (&kernelContext_3)->instances_0[_S19] + 1U;
        float _S21 = ((&q_0)->get_committed_distance());

#line 99
        float _S22 = _S21 * - _S12.z;

        uint mi_1 = (&kernelContext_3)->instances_0[_S19] * 24U;
        float3 albedo_1 = float3((&kernelContext_3)->materials_0[mi_1], (&kernelContext_3)->materials_0[mi_1 + 1U], (&kernelContext_3)->materials_0[mi_1 + 2U]);
        uint texBase_0 = uint((&kernelContext_3)->materials_0[mi_1 + 10U]);
        if(texBase_0 > 0U)
        {
            uint _S23 = inst_0 + 4U;

#line 106
            float3 _S24 = vertex_0((&kernelContext_3)->indices_0[tri_1] + vo_1, &kernelContext_3);

#line 106
            float3 p0_0 = transformPoint_0((&kernelContext_3)->instances_0, _S23, _S24);
            uint _S25 = tri_1 + 1U;

#line 107
            float3 _S26 = vertex_0((&kernelContext_3)->indices_0[_S25] + vo_1, &kernelContext_3);

#line 107
            float3 p1_0 = transformPoint_0((&kernelContext_3)->instances_0, _S23, _S26);
            uint _S27 = tri_1 + 2U;

#line 108
            float3 _S28 = vertex_0((&kernelContext_3)->indices_0[_S27] + vo_1, &kernelContext_3);
            float3 e1_0 = p1_0 - p0_0;
            float3 e2_0 = transformPoint_0((&kernelContext_3)->instances_0, _S23, _S28) - p0_0;
            float _S29 = ((&q_0)->get_committed_distance());

#line 111
            float3 e3_0 = org_0 + (&ray_0)->Direction_0 * float3(_S29)  - p0_0;
            float d11_0 = dot(e1_0, e1_0);
            float d12_0 = dot(e1_0, e2_0);
            float d22_0 = dot(e2_0, e2_0);
            float _S30 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S31 = dot(e3_0, e1_0);

#line 116
            float _S32 = dot(e3_0, e2_0);

            float2 uv0_1 = float2((&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[tri_1] + vo_1)], (&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[tri_1] + vo_1) + 1U]);


            float2 uv_1 = uv0_1 + float2(((d22_0 * _S31 - d12_0 * _S32) / _S30))  * (float2((&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S25] + vo_1)], (&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S25] + vo_1) + 1U]) - uv0_1) + float2(((d11_0 * _S32 - d12_0 * _S31) / _S30))  * (float2((&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S27] + vo_1)], (&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S27] + vo_1) + 1U]) - uv0_1);

#line 121
            albedo_0 = albedo_1 * (((&(&kernelContext_3)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_3)->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).xyz;

#line 104
        }
        else
        {

#line 104
            albedo_0 = albedo_1;

#line 104
        }

#line 104
        depth_0 = _S22;

#line 104
        id_0 = _S18;

#line 104
        matId_0 = _S20;

#line 91
    }
    else
    {

#line 91
        depth_0 = 0.0f;

#line 91
        id_0 = 0U;

#line 91
        matId_0 = 0U;

#line 91
        albedo_0 = _S14;

#line 91
    }

#line 128
    bool _S33 = (&kernelContext_3)->camera_0[int(3)] != 0.0f;

#line 128
    uint k_0 = 0U;

#line 128
    float cover_0 = 0.0f;
    for(;;)
    {

#line 129
        if(k_0 < 16U)
        {
        }
        else
        {

#line 129
            break;
        }

        thread float3 sdir_0;

#line 132
        float3 _S34 = pixelDir_0(float2(_S9 + (float(k_0 % 4U) + 0.5f) / 4.0f, _S11 + (float(k_0 / 4U) + 0.5f) / 4.0f), w_1, h_1, t_1, aspect_1, &sdir_0, &kernelContext_3);

        thread RayDesc_0 sr_0;
        (&sr_0)->Origin_0 = org_0;
        (&sr_0)->Direction_0 = normalize(sdir_0);
        (&sr_0)->TMin_0 = 0.0f;
        (&sr_0)->TMax_0 = 1.00000001504746622e+30f;

#line 138
        uint layer_0 = 0U;

#line 138
        float through_0 = 1.0f;

#line 138
        float seen_1 = 0.0f;



        for(;;)
        {

#line 142
            if(layer_0 < 8U)
            {

#line 142
                _S8 = through_0 > 0.0f;

#line 142
            }
            else
            {

#line 142
                _S8 = false;

#line 142
            }

#line 142
            if(_S8)
            {
            }
            else
            {

#line 142
                seen_0 = seen_1;

#line 142
                break;
            }
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
            (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_3)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 146
                bool _S35 = ((&sq_0)->next());

#line 146
                if(_S35)
                {
                }
                else
                {

#line 146
                    break;
                }

#line 146
            }
            uint _S36 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 147
            if(_S36 != 1U)
            {

#line 147
                seen_0 = seen_1;
                break;
            }

#line 149
            if(!_S33)
            {

#line 149
                seen_0 = 1.0f;


                break;
            }
            uint _S37 = ((&sq_0)->get_committed_instance_id());

#line 154
            uint _S38 = ((&sq_0)->get_committed_primitive_id());

#line 154
            float2 _S39 = ((&sq_0)->get_committed_triangle_barycentric_coord());

#line 154
            float _S40 = opacityAt_0(_S37, _S38, _S39, &kernelContext_3);
            float seen_2 = seen_1 + through_0 * _S40;
            float through_1 = through_0 * (1.0f - _S40);
            float _S41 = ((&sq_0)->get_committed_distance());

#line 157
            (&sr_0)->Origin_0 = (&sr_0)->Origin_0 + (&sr_0)->Direction_0 * float3((_S41 + 9.9999997473787516e-05f)) ;

#line 142
            layer_0 = layer_0 + 1U;

#line 142
            through_0 = through_1;

#line 142
            seen_1 = seen_2;

#line 142
        }

#line 159
        float cover_1 = cover_0 + seen_0;

#line 129
        k_0 = k_0 + 1U;

#line 129
        cover_0 = cover_1;

#line 129
    }

#line 162
    uint pixel_0 = _S10 * w_1 + _S7;
    *((&kernelContext_3)->coverage_0+pixel_0) = cover_0 / 16.0f;
    uint _S42 = 4U * pixel_0;

#line 164
    *((&kernelContext_3)->albedoDepth_0+_S42) = albedo_0.x;
    *((&kernelContext_3)->albedoDepth_0+(_S42 + 1U)) = albedo_0.y;
    *((&kernelContext_3)->albedoDepth_0+(_S42 + 2U)) = albedo_0.z;
    *((&kernelContext_3)->albedoDepth_0+(_S42 + 3U)) = depth_0;
    *((&kernelContext_3)->objectIds_0+pixel_0) = id_0;
    *((&kernelContext_3)->materialIds_0+pixel_0) = matId_0;
    return;
}

