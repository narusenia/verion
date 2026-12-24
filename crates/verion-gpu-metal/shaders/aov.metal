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
float3 pixelRay_0(float2 px_0, float fullW_0, float fullH_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* dir_0, KernelContext_0 thread* kernelContext_0)
{
    float u_0 = (2.0f * px_0.x / fullW_0 - 1.0f + kernelContext_0->camera_0[int(16)]) * aspect_0 * t_0;
    float v_0 = (1.0f - 2.0f * px_0.y / fullH_0 + kernelContext_0->camera_0[int(17)]) * t_0;

#line 54
    float3 d_0;
    if(isOrtho_0)
    {

#line 55
        d_0 = float3(0.0f, 0.0f, -1.0f);

#line 55
    }
    else
    {

#line 55
        d_0 = normalize(float3(u_0, v_0, -1.0f));

#line 55
    }

#line 55
    float3 _S1;
    if(isOrtho_0)
    {

#line 56
        _S1 = float3(u_0, v_0, 0.0f);

#line 56
    }
    else
    {

#line 56
        _S1 = float3(0.0f) ;

#line 56
    }

#line 56
    uint r_0 = 0U;
    for(;;)
    {

#line 57
        if(r_0 < 3U)
        {
        }
        else
        {

#line 57
            break;
        }
        uint _S2 = 4U * r_0;

#line 59
        uint _S3 = 4U + _S2;

#line 59
        uint _S4 = 5U + _S2;

#line 59
        uint _S5 = 6U + _S2;

#line 59
        (*dir_0)[r_0] = kernelContext_0->camera_0[_S3] * d_0.x + kernelContext_0->camera_0[_S4] * d_0.y + kernelContext_0->camera_0[_S5] * d_0.z;
        (*org_0)[r_0] = kernelContext_0->camera_0[_S3] * _S1.x + kernelContext_0->camera_0[_S4] * _S1.y + kernelContext_0->camera_0[_S5] * _S1.z + kernelContext_0->camera_0[7U + _S2];

#line 57
        r_0 = r_0 + 1U;

#line 57
    }

#line 62
    *dir_0 = normalize(*dir_0);
    return d_0;
}


#line 20
float3 vertex_0(uint v_1, KernelContext_0 thread* kernelContext_1)
{

#line 20
    uint _S6 = 3U * v_1;

#line 20
    return float3(kernelContext_1->positions_0[_S6], kernelContext_1->positions_0[_S6 + 1U], kernelContext_1->positions_0[_S6 + 2U]);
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
    uint _S7 = instIdx_0 * 16U;

#line 35
    uint mi_0 = kernelContext_2->instances_0[_S7 + 2U] * 36U;
    float op_0 = kernelContext_2->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_2->materials_0[mi_0 + 23U]);

#line 37
    bool _S8;
    if(tex_0 > 0U)
    {

#line 38
        _S8 = op_0 > 0.0f;

#line 38
    }
    else
    {

#line 38
        _S8 = false;

#line 38
    }

#line 38
    float op_1;

#line 38
    if(_S8)
    {
        uint tri_0 = kernelContext_2->instances_0[_S7 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_2->instances_0[_S7];
        float2 uv0_0 = float2(kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[tri_0] + vo_0)], kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[tri_0] + vo_0) + 1U]);
        uint _S9 = tri_0 + 1U;
        uint _S10 = tri_0 + 2U;
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S9] + vo_0)], kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S9] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S10] + vo_0)], kernelContext_2->uvs_0[2U * (kernelContext_2->indices_0[_S10] + vo_0) + 1U]) - uv0_0);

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


#line 68 "shaders/aov.slang"
[[kernel]] void aov(uint3 tid_0 [[thread_position_in_grid]], float device* camera_1 [[buffer(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(6)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* coverage_1 [[buffer(11)]], float device* albedoDepth_1 [[buffer(8)]], uint device* objectIds_1 [[buffer(9)]], uint device* materialIds_1 [[buffer(10)]])
{

#line 68
    float seen_0;

#line 68
    thread KernelContext_0 kernelContext_3;

#line 68
    (&kernelContext_3)->camera_0 = camera_1;

#line 68
    (&kernelContext_3)->scene_0 = scene_1;

#line 68
    (&kernelContext_3)->instances_0 = instances_1;

#line 68
    (&kernelContext_3)->materials_0 = materials_1;

#line 68
    (&kernelContext_3)->indices_0 = indices_1;

#line 68
    (&kernelContext_3)->positions_0 = positions_1;

#line 68
    (&kernelContext_3)->uvs_0 = uvs_1;

#line 68
    (&kernelContext_3)->texHeap_0 = texHeap_1;

#line 68
    (&kernelContext_3)->coverage_0 = coverage_1;

#line 68
    (&kernelContext_3)->albedoDepth_0 = albedoDepth_1;

#line 68
    (&kernelContext_3)->objectIds_0 = objectIds_1;

#line 68
    (&kernelContext_3)->materialIds_0 = materialIds_1;

    uint w_0 = uint(camera_1[int(0)]);
    uint h_0 = uint(camera_1[int(1)]);
    uint _S11 = tid_0.x;

#line 72
    bool _S12;

#line 72
    if(_S11 >= w_0)
    {

#line 72
        _S12 = true;

#line 72
    }
    else
    {

#line 72
        _S12 = (tid_0.y) >= h_0;

#line 72
    }

#line 72
    if(_S12)
    {

#line 73
        return;
    }
    float t_1 = (&kernelContext_3)->camera_0[int(2)];
    bool isOrtho_1 = (&kernelContext_3)->camera_0[int(18)] != 0.0f;
    float clipNear_0 = (&kernelContext_3)->camera_0[int(19)];
    float clipFar_0 = (&kernelContext_3)->camera_0[int(20)];

#line 78
    float pixelAspect_0;
    if((&kernelContext_3)->camera_0[int(21)] > 0.0f)
    {

#line 79
        pixelAspect_0 = (&kernelContext_3)->camera_0[int(21)];

#line 79
    }
    else
    {

#line 79
        pixelAspect_0 = 1.0f;

#line 79
    }
    float regX_0 = (&kernelContext_3)->camera_0[int(22)];
    float regY_0 = (&kernelContext_3)->camera_0[int(23)];

#line 81
    float fullW_1;
    if((&kernelContext_3)->camera_0[int(24)] > 0.0f)
    {

#line 82
        fullW_1 = (&kernelContext_3)->camera_0[int(24)];

#line 82
    }
    else
    {

#line 82
        fullW_1 = (&kernelContext_3)->camera_0[int(0)];

#line 82
    }

#line 82
    float fullH_1;
    if((&kernelContext_3)->camera_0[int(25)] > 0.0f)
    {

#line 83
        fullH_1 = (&kernelContext_3)->camera_0[int(25)];

#line 83
    }
    else
    {

#line 83
        fullH_1 = (&kernelContext_3)->camera_0[int(1)];

#line 83
    }
    float aspect_1 = fullW_1 / fullH_1 * pixelAspect_0;
    float _S13 = float(_S11) + regX_0;

#line 85
    uint _S14 = tid_0.y;

#line 85
    float _S15 = float(_S14) + regY_0;
    thread float3 dir_1;

#line 86
    thread float3 org_1;

#line 86
    float3 _S16 = pixelRay_0(float2(_S13 + 0.5f, _S15 + 0.5f), fullW_1, fullH_1, t_1, aspect_1, isOrtho_1, &org_1, &dir_1, &kernelContext_3);

    float _S17 = - _S16.z;

#line 88
    float _S18 = max(_S17, 9.9999997473787516e-06f);
    thread RayDesc_0 ray_0;
    bool _S19 = clipNear_0 > 0.0f;

#line 90
    if(_S19)
    {

#line 90
        pixelAspect_0 = clipNear_0 / _S18;

#line 90
    }
    else
    {

#line 90
        pixelAspect_0 = 0.0f;

#line 90
    }

#line 90
    (&ray_0)->TMin_0 = pixelAspect_0;
    bool _S20 = clipFar_0 > 0.0f;

#line 91
    if(_S20)
    {

#line 91
        pixelAspect_0 = clipFar_0 / _S18;

#line 91
    }
    else
    {

#line 91
        pixelAspect_0 = 1.00000001504746622e+30f;

#line 91
    }

#line 91
    (&ray_0)->TMax_0 = pixelAspect_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;

    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, ((&kernelContext_3)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 97
        bool _S21 = ((&q_0)->next());

#line 97
        if(_S21)
        {
        }
        else
        {

#line 97
            break;
        }

#line 97
    }

    float3 _S22 = float3(0.0f) ;



    uint _S23 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 103
    float depth_0;

#line 103
    float3 albedo_0;

#line 103
    uint id_0;

#line 103
    uint matId_0;

#line 103
    if(_S23 == 1U)
    {
        uint instance_0 = ((&q_0)->get_committed_instance_id());
        uint inst_0 = instance_0 * 16U;
        uint _S24 = (&kernelContext_3)->instances_0[inst_0 + 1U];

#line 107
        uint _S25 = ((&q_0)->get_committed_primitive_id());

#line 107
        uint tri_1 = _S24 + 3U * _S25;
        uint vo_1 = (&kernelContext_3)->instances_0[inst_0];
        uint _S26 = instance_0 + 1U;
        uint _S27 = inst_0 + 2U;

#line 110
        uint _S28 = (&kernelContext_3)->instances_0[_S27] + 1U;
        float _S29 = ((&q_0)->get_committed_distance());

#line 111
        float _S30 = _S29 * _S17;

        uint mi_1 = (&kernelContext_3)->instances_0[_S27] * 36U;
        float3 albedo_1 = float3((&kernelContext_3)->materials_0[mi_1], (&kernelContext_3)->materials_0[mi_1 + 1U], (&kernelContext_3)->materials_0[mi_1 + 2U]);
        uint texBase_0 = uint((&kernelContext_3)->materials_0[mi_1 + 10U]);
        if(texBase_0 > 0U)
        {
            uint _S31 = inst_0 + 4U;

#line 118
            float3 _S32 = vertex_0((&kernelContext_3)->indices_0[tri_1] + vo_1, &kernelContext_3);

#line 118
            float3 p0_0 = transformPoint_0((&kernelContext_3)->instances_0, _S31, _S32);
            uint _S33 = tri_1 + 1U;

#line 119
            float3 _S34 = vertex_0((&kernelContext_3)->indices_0[_S33] + vo_1, &kernelContext_3);

#line 119
            float3 p1_0 = transformPoint_0((&kernelContext_3)->instances_0, _S31, _S34);
            uint _S35 = tri_1 + 2U;

#line 120
            float3 _S36 = vertex_0((&kernelContext_3)->indices_0[_S35] + vo_1, &kernelContext_3);
            float3 e1_0 = p1_0 - p0_0;
            float3 e2_0 = transformPoint_0((&kernelContext_3)->instances_0, _S31, _S36) - p0_0;
            float _S37 = ((&q_0)->get_committed_distance());

#line 123
            float3 e3_0 = org_1 + (&ray_0)->Direction_0 * float3(_S37)  - p0_0;
            float d11_0 = dot(e1_0, e1_0);
            float d12_0 = dot(e1_0, e2_0);
            float d22_0 = dot(e2_0, e2_0);
            float _S38 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S39 = dot(e3_0, e1_0);

#line 128
            float _S40 = dot(e3_0, e2_0);

            float2 uv0_1 = float2((&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[tri_1] + vo_1)], (&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[tri_1] + vo_1) + 1U]);


            float2 uv_1 = uv0_1 + float2(((d22_0 * _S39 - d12_0 * _S40) / _S38))  * (float2((&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S33] + vo_1)], (&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S33] + vo_1) + 1U]) - uv0_1) + float2(((d11_0 * _S40 - d12_0 * _S39) / _S38))  * (float2((&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S35] + vo_1)], (&kernelContext_3)->uvs_0[2U * ((&kernelContext_3)->indices_0[_S35] + vo_1) + 1U]) - uv0_1);

#line 133
            albedo_0 = albedo_1 * (((&(&kernelContext_3)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_3)->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).xyz;

#line 116
        }
        else
        {

#line 116
            albedo_0 = albedo_1;

#line 116
        }

#line 116
        depth_0 = _S30;

#line 116
        id_0 = _S26;

#line 116
        matId_0 = _S28;

#line 103
    }
    else
    {

#line 103
        depth_0 = 0.0f;

#line 103
        id_0 = 0U;

#line 103
        matId_0 = 0U;

#line 103
        albedo_0 = _S22;

#line 103
    }

#line 140
    bool _S41 = (&kernelContext_3)->camera_0[int(3)] != 0.0f;

#line 140
    uint k_0 = 0U;

#line 140
    float cover_0 = 0.0f;
    for(;;)
    {

#line 141
        if(k_0 < 16U)
        {
        }
        else
        {

#line 141
            break;
        }

        thread float3 sorg_0;

#line 144
        thread float3 sdir_0;

#line 144
        float3 _S42 = pixelRay_0(float2(_S13 + (float(k_0 % 4U) + 0.5f) / 4.0f, _S15 + (float(k_0 / 4U) + 0.5f) / 4.0f), fullW_1, fullH_1, t_1, aspect_1, isOrtho_1, &sorg_0, &sdir_0, &kernelContext_3);

        float _S43 = max(- _S42.z, 9.9999997473787516e-06f);
        thread RayDesc_0 sr_0;
        (&sr_0)->Origin_0 = sorg_0;
        (&sr_0)->Direction_0 = sdir_0;
        if(_S19)
        {

#line 150
            pixelAspect_0 = clipNear_0 / _S43;

#line 150
        }
        else
        {

#line 150
            pixelAspect_0 = 0.0f;

#line 150
        }

#line 150
        (&sr_0)->TMin_0 = pixelAspect_0;

#line 150
        float _S44;
        if(_S20)
        {

#line 151
            _S44 = clipFar_0 / _S43;

#line 151
        }
        else
        {

#line 151
            _S44 = 1.00000001504746622e+30f;

#line 151
        }

#line 151
        (&sr_0)->TMax_0 = _S44;

#line 151
        uint layer_0 = 0U;

#line 151
        float through_0 = 1.0f;

#line 151
        float seen_1 = 0.0f;



        for(;;)
        {

#line 155
            if(layer_0 < 8U)
            {

#line 155
                _S12 = through_0 > 0.0f;

#line 155
            }
            else
            {

#line 155
                _S12 = false;

#line 155
            }

#line 155
            if(_S12)
            {
            }
            else
            {

#line 155
                seen_0 = seen_1;

#line 155
                break;
            }
            if(((&sr_0)->TMax_0) <= ((&sr_0)->TMin_0))
            {

#line 157
                seen_0 = seen_1;
                break;
            }

#line 159
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
            (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_3)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 161
                bool _S45 = ((&sq_0)->next());

#line 161
                if(_S45)
                {
                }
                else
                {

#line 161
                    break;
                }

#line 161
            }
            uint _S46 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 162
            if(_S46 != 1U)
            {

#line 162
                seen_0 = seen_1;
                break;
            }

#line 164
            uint _S47 = ((&sq_0)->get_committed_instance_id());

#line 164
            if((((&kernelContext_3)->instances_0[_S47 * 16U + 3U] >> 24U) & 32U) != 0U)
            {

#line 164
                seen_0 = seen_1;
                break;
            }

#line 166
            if(!_S41)
            {

#line 166
                seen_0 = 1.0f;


                break;
            }
            uint _S48 = ((&sq_0)->get_committed_instance_id());

#line 171
            uint _S49 = ((&sq_0)->get_committed_primitive_id());

#line 171
            float2 _S50 = ((&sq_0)->get_committed_triangle_barycentric_coord());

#line 171
            float _S51 = opacityAt_0(_S48, _S49, _S50, &kernelContext_3);
            float seen_2 = seen_1 + through_0 * _S51;
            float through_1 = through_0 * (1.0f - _S51);
            float _S52 = ((&sq_0)->get_committed_distance());

#line 174
            float step_0 = _S52 + 9.9999997473787516e-05f;
            (&sr_0)->Origin_0 = (&sr_0)->Origin_0 + (&sr_0)->Direction_0 * float3(step_0) ;
            (&sr_0)->TMin_0 = 0.0f;
            if(_S20)
            {

#line 178
                (&sr_0)->TMax_0 = max((&sr_0)->TMax_0 - step_0, 0.0f);

#line 177
            }

#line 155
            layer_0 = layer_0 + 1U;

#line 155
            through_0 = through_1;

#line 155
            seen_1 = seen_2;

#line 155
        }

#line 180
        float cover_1 = cover_0 + seen_0;

#line 141
        k_0 = k_0 + 1U;

#line 141
        cover_0 = cover_1;

#line 141
    }

#line 183
    uint pixel_0 = _S14 * w_0 + _S11;
    *((&kernelContext_3)->coverage_0+pixel_0) = cover_0 / 16.0f;
    uint _S53 = 4U * pixel_0;

#line 185
    *((&kernelContext_3)->albedoDepth_0+_S53) = albedo_0.x;
    *((&kernelContext_3)->albedoDepth_0+(_S53 + 1U)) = albedo_0.y;
    *((&kernelContext_3)->albedoDepth_0+(_S53 + 2U)) = albedo_0.z;
    *((&kernelContext_3)->albedoDepth_0+(_S53 + 3U)) = depth_0;
    *((&kernelContext_3)->objectIds_0+pixel_0) = id_0;
    *((&kernelContext_3)->materialIds_0+pixel_0) = matId_0;
    return;
}

