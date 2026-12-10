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


#line 18 "shaders/gbuffer.slang"
struct KernelContext_0
{
    float device* camera_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* materials_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* normalsOut_0;
    float device* coverage_0;
    float device* albedoDepth_0;
    uint device* objectIds_0;
    uint device* materialIds_0;
};


#line 64
float3 pixelDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* dir_0, KernelContext_0 thread* kernelContext_0)
{


    float3 d_0 = normalize(float3((2.0f * px_0.x / float(w_0) - 1.0f + kernelContext_0->camera_0[int(16)]) * aspect_0 * t_0, (1.0f - 2.0f * px_0.y / float(h_0) + kernelContext_0->camera_0[int(17)]) * t_0, -1.0f));

#line 68
    uint r_0 = 0U;
    for(;;)
    {

#line 69
        if(r_0 < 3U)
        {
        }
        else
        {

#line 69
            break;
        }

#line 70
        uint _S1 = 4U * r_0;

#line 70
        (*dir_0)[r_0] = kernelContext_0->camera_0[4U + _S1] * d_0.x + kernelContext_0->camera_0[5U + _S1] * d_0.y + kernelContext_0->camera_0[6U + _S1] * d_0.z;

#line 69
        r_0 = r_0 + 1U;

#line 69
    }

    return d_0;
}


#line 21
float3 vertex_0(uint v_0, KernelContext_0 thread* kernelContext_1)
{

#line 21
    uint _S2 = 3U * v_0;

#line 21
    return float3(kernelContext_1->positions_0[_S2], kernelContext_1->positions_0[_S2 + 1U], kernelContext_1->positions_0[_S2 + 2U]);
}


float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 r_1;

#line 27
    uint row_0 = 0U;
    for(;;)
    {

#line 28
        if(row_0 < 3U)
        {
        }
        else
        {

#line 28
            break;
        }
        uint o_0 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_2->instances_0[o_0]))) * p_0.x + (as_type<float>((kernelContext_2->instances_0[o_0 + 1U]))) * p_0.y + (as_type<float>((kernelContext_2->instances_0[o_0 + 2U]))) * p_0.z + (as_type<float>((kernelContext_2->instances_0[o_0 + 3U])));

#line 28
        row_0 = row_0 + 1U;

#line 28
    }

#line 33
    return r_1;
}


#line 23
float3 vertexNormal_0(uint v_1, KernelContext_0 thread* kernelContext_3)
{

#line 23
    uint _S3 = 3U * v_1;

#line 23
    return float3(kernelContext_3->vnormals_0[_S3], kernelContext_3->vnormals_0[_S3 + 1U], kernelContext_3->vnormals_0[_S3 + 2U]);
}


#line 36
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_4)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_4->instances_0[base_1]))), (as_type<float>((kernelContext_4->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_4->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_4->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_4->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_4->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_4->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_4->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_4->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 41
    float s_0;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 42
        s_0 = -1.0f;

#line 42
    }
    else
    {

#line 42
        s_0 = 1.0f;

#line 42
    }
    return float3(s_0)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}

float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_5)
{
    uint _S4 = instIdx_0 * 16U;

#line 48
    uint mi_0 = kernelContext_5->instances_0[_S4 + 2U] * 24U;
    float op_0 = kernelContext_5->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_5->materials_0[mi_0 + 23U]);

#line 50
    bool _S5;
    if(tex_0 > 0U)
    {

#line 51
        _S5 = op_0 > 0.0f;

#line 51
    }
    else
    {

#line 51
        _S5 = false;

#line 51
    }

#line 51
    float op_1;

#line 51
    if(_S5)
    {
        uint tri_0 = kernelContext_5->instances_0[_S4 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_5->instances_0[_S4];
        float2 uv0_0 = float2(kernelContext_5->uvs_0[2U * (kernelContext_5->indices_0[tri_0] + vo_0)], kernelContext_5->uvs_0[2U * (kernelContext_5->indices_0[tri_0] + vo_0) + 1U]);
        uint _S6 = tri_0 + 1U;
        uint _S7 = tri_0 + 2U;
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_5->uvs_0[2U * (kernelContext_5->indices_0[_S6] + vo_0)], kernelContext_5->uvs_0[2U * (kernelContext_5->indices_0[_S6] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_5->uvs_0[2U * (kernelContext_5->indices_0[_S7] + vo_0)], kernelContext_5->uvs_0[2U * (kernelContext_5->indices_0[_S7] + vo_0) + 1U]) - uv0_0);

#line 58
        op_1 = op_0 * (((&kernelContext_5->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_5->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 51
    }
    else
    {

#line 51
        op_1 = op_0;

#line 51
    }

#line 61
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


#line 76 "shaders/gbuffer.slang"
[[kernel]] void gbuffer(uint3 tid_0 [[thread_position_in_grid]], float device* camera_1 [[buffer(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(8)]], float device* materials_1 [[buffer(6)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* normalsOut_1 [[buffer(9)]], float device* coverage_1 [[buffer(13)]], float device* albedoDepth_1 [[buffer(10)]], uint device* objectIds_1 [[buffer(11)]], uint device* materialIds_1 [[buffer(12)]])
{

#line 76
    float seen_0;

#line 76
    thread KernelContext_0 kernelContext_6;

#line 76
    (&kernelContext_6)->camera_0 = camera_1;

#line 76
    (&kernelContext_6)->scene_0 = scene_1;

#line 76
    (&kernelContext_6)->instances_0 = instances_1;

#line 76
    (&kernelContext_6)->indices_0 = indices_1;

#line 76
    (&kernelContext_6)->positions_0 = positions_1;

#line 76
    (&kernelContext_6)->vnormals_0 = vnormals_1;

#line 76
    (&kernelContext_6)->materials_0 = materials_1;

#line 76
    (&kernelContext_6)->uvs_0 = uvs_1;

#line 76
    (&kernelContext_6)->texHeap_0 = texHeap_1;

#line 76
    (&kernelContext_6)->normalsOut_0 = normalsOut_1;

#line 76
    (&kernelContext_6)->coverage_0 = coverage_1;

#line 76
    (&kernelContext_6)->albedoDepth_0 = albedoDepth_1;

#line 76
    (&kernelContext_6)->objectIds_0 = objectIds_1;

#line 76
    (&kernelContext_6)->materialIds_0 = materialIds_1;

    uint w_1 = uint(camera_1[int(0)]);
    uint h_1 = uint(camera_1[int(1)]);
    uint _S8 = tid_0.x;

#line 80
    bool _S9;

#line 80
    if(_S8 >= w_1)
    {

#line 80
        _S9 = true;

#line 80
    }
    else
    {

#line 80
        _S9 = (tid_0.y) >= h_1;

#line 80
    }

#line 80
    if(_S9)
    {

#line 81
        return;
    }
    float t_1 = (&kernelContext_6)->camera_0[int(2)];
    float aspect_1 = (&kernelContext_6)->camera_0[int(0)] / (&kernelContext_6)->camera_0[int(1)];
    float _S10 = float(_S8);

#line 85
    uint _S11 = tid_0.y;

#line 85
    float _S12 = float(_S11);

    float3 org_0 = float3((&kernelContext_6)->camera_0[int(7)], (&kernelContext_6)->camera_0[int(11)], (&kernelContext_6)->camera_0[int(15)]);

#line 86
    thread float3 dir_1;

#line 86
    float3 _S13 = pixelDir_0(float2(_S10 + 0.5f, _S12 + 0.5f), w_1, h_1, t_1, aspect_1, &dir_1, &kernelContext_6);


    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_0;
    (&ray_0)->Direction_0 = normalize(dir_1);
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = 1.00000001504746622e+30f;

    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, ((&kernelContext_6)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 97
        bool _S14 = ((&q_0)->next());

#line 97
        if(_S14)
        {
        }
        else
        {

#line 97
            break;
        }

#line 97
    }

    float3 _S15 = float3(0.0f) ;

#line 104
    uint _S16 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 104
    float3 n_1;

#line 104
    float3 albedo_0;

#line 104
    float depth_0;

#line 104
    uint id_0;

#line 104
    uint matId_0;

#line 104
    if(_S16 == 1U)
    {
        uint instance_0 = ((&q_0)->get_committed_instance_id());
        uint inst_0 = instance_0 * 16U;
        uint _S17 = (&kernelContext_6)->instances_0[inst_0 + 1U];

#line 108
        uint _S18 = ((&q_0)->get_committed_primitive_id());

#line 108
        uint tri_1 = _S17 + 3U * _S18;
        uint vo_1 = (&kernelContext_6)->instances_0[inst_0];
        uint _S19 = instance_0 + 1U;
        uint _S20 = inst_0 + 2U;

#line 111
        uint _S21 = (&kernelContext_6)->instances_0[_S20] + 1U;
        float _S22 = ((&q_0)->get_committed_distance());

#line 112
        float _S23 = _S22 * - _S13.z;

        uint i0_0 = (&kernelContext_6)->indices_0[tri_1] + vo_1;
        uint i1_0 = (&kernelContext_6)->indices_0[tri_1 + 1U] + vo_1;
        uint i2_0 = (&kernelContext_6)->indices_0[tri_1 + 2U] + vo_1;
        uint _S24 = inst_0 + 4U;

#line 117
        float3 _S25 = vertex_0(i0_0, &kernelContext_6);

#line 117
        float3 _S26 = transformPoint_0(_S24, _S25, &kernelContext_6);

#line 117
        float3 _S27 = vertex_0(i1_0, &kernelContext_6);

#line 117
        float3 _S28 = transformPoint_0(_S24, _S27, &kernelContext_6);

#line 117
        float3 _S29 = vertex_0(i2_0, &kernelContext_6);

#line 117
        float3 _S30 = transformPoint_0(_S24, _S29, &kernelContext_6);


        float3 _S31 = _S28 - _S26;

#line 120
        float3 _S32 = _S30 - _S26;

#line 120
        float3 ng_0 = normalize(cross(_S31, _S32));

#line 125
        float _S33 = ((&q_0)->get_committed_distance());

#line 125
        float3 e3_0 = org_0 + (&ray_0)->Direction_0 * float3(_S33)  - _S26;
        float d11_0 = dot(_S31, _S31);
        float d12_0 = dot(_S31, _S32);
        float d22_0 = dot(_S32, _S32);
        float _S34 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
        float _S35 = dot(e3_0, _S31);

#line 130
        float _S36 = dot(e3_0, _S32);

#line 130
        float b1_0 = (d22_0 * _S35 - d12_0 * _S36) / _S34;
        float b2_0 = (d11_0 * _S36 - d12_0 * _S35) / _S34;

        float _S37 = 1.0f - b1_0 - b2_0;

#line 133
        float3 _S38 = vertexNormal_0(i0_0, &kernelContext_6);

#line 133
        float3 _S39 = float3(_S37)  * _S38;

#line 133
        float3 _S40 = vertexNormal_0(i1_0, &kernelContext_6);

#line 133
        float3 _S41 = _S39 + float3(b1_0)  * _S40;

#line 133
        float3 _S42 = vertexNormal_0(i2_0, &kernelContext_6);

#line 133
        float3 nsObj_0 = _S41 + float3(b2_0)  * _S42;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 134
            float3 _S43 = transformNormal_0(_S24, nsObj_0, &kernelContext_6);

            float3 n_2 = normalize(_S43);
            if((dot(n_2, ng_0)) < 0.0f)
            {

#line 137
                n_1 = - n_2;

#line 137
            }
            else
            {

#line 137
                n_1 = n_2;

#line 137
            }

#line 134
        }
        else
        {

#line 134
            n_1 = ng_0;

#line 134
        }

#line 140
        if((dot(ng_0, (&ray_0)->Direction_0)) > 0.0f)
        {

#line 140
            n_1 = - n_1;

#line 140
        }


        uint mi_1 = (&kernelContext_6)->instances_0[_S20] * 24U;
        float3 albedo_1 = float3((&kernelContext_6)->materials_0[mi_1], (&kernelContext_6)->materials_0[mi_1 + 1U], (&kernelContext_6)->materials_0[mi_1 + 2U]);
        uint texBase_0 = uint((&kernelContext_6)->materials_0[mi_1 + 10U]);
        if(texBase_0 > 0U)
        {
            uint _S44 = 2U * i0_0;

#line 148
            float2 uv0_1 = float2((&kernelContext_6)->uvs_0[_S44], (&kernelContext_6)->uvs_0[_S44 + 1U]);
            uint _S45 = 2U * i1_0;
            uint _S46 = 2U * i2_0;
            float2 uv_1 = uv0_1 + float2(b1_0)  * (float2((&kernelContext_6)->uvs_0[_S45], (&kernelContext_6)->uvs_0[_S45 + 1U]) - uv0_1) + float2(b2_0)  * (float2((&kernelContext_6)->uvs_0[_S46], (&kernelContext_6)->uvs_0[_S46 + 1U]) - uv0_1);

#line 151
            albedo_0 = albedo_1 * (((&(&kernelContext_6)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_6)->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).xyz;

#line 146
        }
        else
        {

#line 146
            albedo_0 = albedo_1;

#line 146
        }

#line 146
        depth_0 = _S23;

#line 146
        id_0 = _S19;

#line 146
        matId_0 = _S21;

#line 104
    }
    else
    {

#line 104
        n_1 = _S15;

#line 104
        depth_0 = 0.0f;

#line 104
        id_0 = 0U;

#line 104
        matId_0 = 0U;

#line 104
        albedo_0 = _S15;

#line 104
    }

#line 157
    bool _S47 = (&kernelContext_6)->camera_0[int(3)] != 0.0f;

#line 157
    uint k_0 = 0U;

#line 157
    float cover_0 = 0.0f;
    for(;;)
    {

#line 158
        if(k_0 < 16U)
        {
        }
        else
        {

#line 158
            break;
        }

        thread float3 sdir_0;

#line 161
        float3 _S48 = pixelDir_0(float2(_S10 + (float(k_0 % 4U) + 0.5f) / 4.0f, _S12 + (float(k_0 / 4U) + 0.5f) / 4.0f), w_1, h_1, t_1, aspect_1, &sdir_0, &kernelContext_6);

        thread RayDesc_0 sr_0;
        (&sr_0)->Origin_0 = org_0;
        (&sr_0)->Direction_0 = normalize(sdir_0);
        (&sr_0)->TMin_0 = 0.0f;
        (&sr_0)->TMax_0 = 1.00000001504746622e+30f;

#line 167
        uint layer_0 = 0U;

#line 167
        float through_0 = 1.0f;

#line 167
        float seen_1 = 0.0f;


        for(;;)
        {

#line 170
            if(layer_0 < 8U)
            {

#line 170
                _S9 = through_0 > 0.0f;

#line 170
            }
            else
            {

#line 170
                _S9 = false;

#line 170
            }

#line 170
            if(_S9)
            {
            }
            else
            {

#line 170
                seen_0 = seen_1;

#line 170
                break;
            }
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
            (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_6)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 174
                bool _S49 = ((&sq_0)->next());

#line 174
                if(_S49)
                {
                }
                else
                {

#line 174
                    break;
                }

#line 174
            }
            uint _S50 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 175
            if(_S50 != 1U)
            {

#line 175
                seen_0 = seen_1;
                break;
            }

#line 177
            if(!_S47)
            {

#line 177
                seen_0 = 1.0f;


                break;
            }
            uint _S51 = ((&sq_0)->get_committed_instance_id());

#line 182
            uint _S52 = ((&sq_0)->get_committed_primitive_id());

#line 182
            float2 _S53 = ((&sq_0)->get_committed_triangle_barycentric_coord());

#line 182
            float _S54 = opacityAt_0(_S51, _S52, _S53, &kernelContext_6);
            float seen_2 = seen_1 + through_0 * _S54;
            float through_1 = through_0 * (1.0f - _S54);
            float _S55 = ((&sq_0)->get_committed_distance());

#line 185
            (&sr_0)->Origin_0 = (&sr_0)->Origin_0 + (&sr_0)->Direction_0 * float3((_S55 + 9.9999997473787516e-05f)) ;

#line 170
            layer_0 = layer_0 + 1U;

#line 170
            through_0 = through_1;

#line 170
            seen_1 = seen_2;

#line 170
        }

#line 187
        float cover_1 = cover_0 + seen_0;

#line 158
        k_0 = k_0 + 1U;

#line 158
        cover_0 = cover_1;

#line 158
    }

#line 190
    uint pixel_0 = _S11 * w_1 + _S8;
    uint _S56 = 3U * pixel_0;

#line 191
    *((&kernelContext_6)->normalsOut_0+_S56) = n_1.x;
    *((&kernelContext_6)->normalsOut_0+(_S56 + 1U)) = n_1.y;
    *((&kernelContext_6)->normalsOut_0+(_S56 + 2U)) = n_1.z;
    *((&kernelContext_6)->coverage_0+pixel_0) = cover_0 / 16.0f;
    uint _S57 = 4U * pixel_0;

#line 195
    *((&kernelContext_6)->albedoDepth_0+_S57) = albedo_0.x;
    *((&kernelContext_6)->albedoDepth_0+(_S57 + 1U)) = albedo_0.y;
    *((&kernelContext_6)->albedoDepth_0+(_S57 + 2U)) = albedo_0.z;
    *((&kernelContext_6)->albedoDepth_0+(_S57 + 3U)) = depth_0;
    *((&kernelContext_6)->objectIds_0+pixel_0) = id_0;
    *((&kernelContext_6)->materialIds_0+pixel_0) = matId_0;
    return;
}

