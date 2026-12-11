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


#line 28 "shaders/aerion/resolve_direct.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> vbuffer_0;
    float device* envPixels_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
    float device* normalsOut_0;
    float device* albedoDepth_0;
    uint device* objectIds_0;
    uint device* materialIds_0;
    float device* coverage_0;
    float device* motionOut_0;
    float device* uvSdfOut_0;
    float device* tangentOut_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* uvs_0;
    float device* vnormals_0;
    float device* materials_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* prevPositions_0;
    float device* prevInstances_0;
    float device* vfaceSdf_0;
    uint device* lights_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* emitters_0;
    float device* emitCdf_0;
};


#line 53
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 53
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 99
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 101
    float _S2 = pf_0(17U, kernelContext_1);

#line 101
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 102
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 104
    uint r_0 = 0U;
    for(;;)
    {

#line 105
        if(r_0 < 3U)
        {
        }
        else
        {

#line 105
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 107
        uint _S5 = r_0;

#line 107
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 108
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 108
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 108
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 108
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 105
        r_0 = r_0 + 1U;

#line 105
    }

#line 110
    return normalize(worldDir_0);
}


#line 198
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_2)
{
    uint o_1 = 3U * (j_0 * kernelContext_2->params_0[7U] + i_1);
    return float3(kernelContext_2->envPixels_0[o_1], kernelContext_2->envPixels_0[o_1 + 1U], kernelContext_2->envPixels_0[o_1 + 2U]);
}

float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_3)
{
    uint w_1 = kernelContext_3->params_0[7U];
    uint h_1 = kernelContext_3->params_0[8U];

#line 207
    float3 _S11 = envTexel_0(min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_1)), w_1 - 1U), min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_1)), h_1 - 1U), kernelContext_3);

#line 212
    return _S11;
}


#line 132
float2 projectPrevDir_0(float3 worldDir_1, float w_2, float h_2, float aspect_1, float2 curPx_0, KernelContext_0 thread* kernelContext_4)
{
    thread float3 pc_0;

#line 134
    uint r_1 = 0U;
    for(;;)
    {

#line 135
        if(r_1 < 3U)
        {
        }
        else
        {

#line 135
            break;
        }
        uint o_2 = 33U + 4U * r_1;

#line 137
        uint _S12 = r_1;

#line 137
        float _S13 = pf_0(o_2, kernelContext_4);
        float _S14 = _S13 * worldDir_1.x;

#line 138
        float _S15 = pf_0(o_2 + 1U, kernelContext_4);

#line 138
        float _S16 = _S14 + _S15 * worldDir_1.y;

#line 138
        float _S17 = pf_0(o_2 + 2U, kernelContext_4);

#line 138
        pc_0[_S12] = _S16 + _S17 * worldDir_1.z;

#line 135
        r_1 = r_1 + 1U;

#line 135
    }

#line 140
    if((pc_0.z) >= -9.99999997475242708e-07f)
    {

#line 141
        return float2(0.0f, 0.0f);
    }

#line 141
    float _S18 = pf_0(13U, kernelContext_4);


    float v_0 = pc_0.y / - pc_0.z;
    float _S19 = pc_0.x / - pc_0.z / (aspect_1 * _S18);

#line 145
    float _S20 = pf_0(19U, kernelContext_4);

#line 145
    float ndcX_0 = _S19 - _S20;
    float _S21 = v_0 / _S18;

#line 146
    float _S22 = pf_0(20U, kernelContext_4);

    return float2(0.5f * (ndcX_0 + 1.0f) * w_2, 0.5f * (1.0f - (_S21 - _S22)) * h_2) - curPx_0;
}


#line 445
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 447
    uint i_2 = 0U;
    for(;;)
    {

#line 448
        if(i_2 < 12U)
        {
        }
        else
        {

#line 448
            break;
        }

#line 449
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 448
        i_2 = i_2 + 1U;

#line 448
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 452
    i_2 = 15U;
    for(;;)
    {

#line 453
        if(i_2 < 65U)
        {
        }
        else
        {

#line 453
            break;
        }

#line 454
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 453
        i_2 = i_2 + 1U;

#line 453
    }

    return;
}


#line 56
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_6)
{

#line 56
    uint _S23 = 3U * v_1;

#line 56
    return float3(kernelContext_6->positions_0[_S23], kernelContext_6->positions_0[_S23 + 1U], kernelContext_6->positions_0[_S23 + 2U]);
}


float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_7)
{
    thread float3 r_2;

#line 62
    uint row_0 = 0U;
    for(;;)
    {

#line 63
        if(row_0 < 3U)
        {
        }
        else
        {

#line 63
            break;
        }
        uint o_3 = base_0 + 4U * row_0;
        r_2[row_0] = (as_type<float>((kernelContext_7->instances_0[o_3]))) * p_0.x + (as_type<float>((kernelContext_7->instances_0[o_3 + 1U]))) * p_0.y + (as_type<float>((kernelContext_7->instances_0[o_3 + 2U]))) * p_0.z + (as_type<float>((kernelContext_7->instances_0[o_3 + 3U])));

#line 63
        row_0 = row_0 + 1U;

#line 63
    }

#line 71
    return r_2;
}


#line 151
bool intersectTriPlane_0(float3 org_0, float3 dir_0, float3 p0_0, float3 e1_0, float3 e2_0, float thread* t_1, float2 thread* bary_0)
{
    float3 h_3 = cross(dir_0, e2_0);
    float a_0 = dot(e1_0, h_3);
    if((abs(a_0)) < 9.999999960041972e-13f)
    {
        *t_1 = 0.0f;
        *bary_0 = float2(0.3333333432674408f, 0.3333333432674408f);
        return false;
    }
    float f_0 = 1.0f / a_0;
    float3 s_0 = org_0 - p0_0;
    float u_1 = f_0 * dot(s_0, h_3);
    float3 q_0 = cross(s_0, e1_0);
    float v_2 = f_0 * dot(dir_0, q_0);
    *t_1 = f_0 * dot(e2_0, q_0);
    *bary_0 = float2(u_1, v_2);
    return true;
}

float2 clampBary_0(float2 b_0)
{
    float _S24 = max(b_0.x, 0.0f);
    float _S25 = max(b_0.y, 0.0f);
    float sum_0 = _S24 + _S25;

#line 175
    float b1_0;

#line 175
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S25 / sum_0;

#line 179
        b1_0 = _S24 / sum_0;

#line 179
        b2_0 = b2_1;

#line 176
    }
    else
    {

#line 176
        b1_0 = _S24;

#line 176
        b2_0 = _S25;

#line 176
    }

#line 181
    return float2(b1_0, b2_0);
}


#line 58
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 58
    uint _S26 = 3U * v_3;

#line 58
    return float3(kernelContext_8->vnormals_0[_S26], kernelContext_8->vnormals_0[_S26 + 1U], kernelContext_8->vnormals_0[_S26 + 2U]);
}


#line 89
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_9)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 94
    float s_1;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 95
        s_1 = -1.0f;

#line 95
    }
    else
    {

#line 95
        s_1 = 1.0f;

#line 95
    }
    return float3(s_1)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 57
float3 prevVertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_10)
{

#line 57
    uint _S27 = 3U * v_4;

#line 57
    return float3(kernelContext_10->prevPositions_0[_S27], kernelContext_10->prevPositions_0[_S27 + 1U], kernelContext_10->prevPositions_0[_S27 + 2U]);
}


#line 74
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_11)
{
    uint _S28 = instIdx_0 * 12U;
    thread float3 r_3;

#line 77
    uint row_1 = 0U;
    for(;;)
    {

#line 78
        if(row_1 < 3U)
        {
        }
        else
        {

#line 78
            break;
        }
        uint o_4 = _S28 + 4U * row_1;
        r_3[row_1] = kernelContext_11->prevInstances_0[o_4] * p_1.x + kernelContext_11->prevInstances_0[o_4 + 1U] * p_1.y + kernelContext_11->prevInstances_0[o_4 + 2U] * p_1.z + kernelContext_11->prevInstances_0[o_4 + 3U];

#line 78
        row_1 = row_1 + 1U;

#line 78
    }

#line 86
    return r_3;
}


#line 113
float2 projectPrevPoint_0(float3 pPrevWorld_0, float w_3, float h_4, float aspect_2, float2 curPx_1, KernelContext_0 thread* kernelContext_12)
{
    thread float3 pc_1;

#line 115
    uint r_4 = 0U;
    for(;;)
    {

#line 116
        if(r_4 < 3U)
        {
        }
        else
        {

#line 116
            break;
        }
        uint o_5 = 33U + 4U * r_4;

#line 118
        uint _S29 = r_4;

#line 118
        float _S30 = pf_0(o_5, kernelContext_12);
        float _S31 = _S30 * pPrevWorld_0.x;

#line 119
        float _S32 = pf_0(o_5 + 1U, kernelContext_12);

#line 119
        float _S33 = _S31 + _S32 * pPrevWorld_0.y;

#line 119
        float _S34 = pf_0(o_5 + 2U, kernelContext_12);

#line 119
        float _S35 = _S33 + _S34 * pPrevWorld_0.z;

#line 119
        float _S36 = pf_0(o_5 + 3U, kernelContext_12);

#line 119
        pc_1[_S29] = _S35 + _S36;

#line 116
        r_4 = r_4 + 1U;

#line 116
    }

#line 121
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 122
        return float2(0.0f, 0.0f);
    }

#line 122
    float _S37 = pf_0(13U, kernelContext_12);


    float v_5 = pc_1.y / - pc_1.z;
    float _S38 = pc_1.x / - pc_1.z / (aspect_2 * _S37);

#line 126
    float _S39 = pf_0(19U, kernelContext_12);

#line 126
    float ndcX_1 = _S38 - _S39;
    float _S40 = v_5 / _S37;

#line 127
    float _S41 = pf_0(20U, kernelContext_12);

    return float2(0.5f * (ndcX_1 + 1.0f) * w_3, 0.5f * (1.0f - (_S40 - _S41)) * h_4) - curPx_1;
}


#line 267
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S42 = n_1.z;

#line 269
    float s_2;

#line 269
    if(_S42 >= 0.0f)
    {

#line 269
        s_2 = 1.0f;

#line 269
    }
    else
    {

#line 269
        s_2 = -1.0f;

#line 269
    }
    float a_1 = -1.0f / (s_2 + _S42);
    float _S43 = n_1.x;

#line 271
    float _S44 = n_1.y;

#line 271
    float k_0 = _S43 * _S44 * a_1;
    *t_2 = float3(1.0f + s_2 * _S43 * _S43 * a_1, s_2 * k_0, - s_2 * _S43);
    *b_1 = float3(k_0, s_2 + _S44 * _S44 * a_1, - _S44);
    return;
}


#line 256
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 260
        return 1.0f;
    }

#line 261
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S45 = eta_0 * cost_0;

#line 262
    float rs_0 = (cosi_0 - _S45) / (cosi_0 + _S45);
    float _S46 = eta_0 * cosi_0;

#line 263
    float rp_0 = (_S46 - cost_0) / (_S46 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 184
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_13)
{

#line 184
    return (as_type<float>((kernelContext_13->lights_0[kernelContext_13->params_0[5U] * 16U + i_3])));
}


#line 290
float sheenAlbedo_0(float cosO_0, float r_5, KernelContext_0 thread* kernelContext_14)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_5, 0.0f, 1.0f) * 15.0f;
    uint _S47 = min(uint(x_0), 14U);
    uint _S48 = min(uint(y_0), 14U);
    float fx_0 = x_0 - float(_S47);
    float fy_0 = y_0 - float(_S48);
    uint o_6 = 1024U + _S48 * 16U + _S47;

#line 298
    float _S49 = albedoAt_0(o_6, kernelContext_14);

#line 298
    float _S50 = albedoAt_0(o_6 + 1U, kernelContext_14);
    float a_2 = mix(_S49, _S50, fx_0);
    uint _S51 = o_6 + 16U;

#line 300
    float _S52 = albedoAt_0(_S51, kernelContext_14);

#line 300
    float _S53 = albedoAt_0(_S51 + 1U, kernelContext_14);
    return mix(a_2, mix(_S52, _S53, fx_0), fy_0);
}


#line 185
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_15)
{

#line 185
    return kernelContext_15->lights_0[kernelContext_15->params_0[5U] * 16U + 5888U + 2U * inst_0];
}


#line 187
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_16)
{
    uint n_2 = kernelContext_16->lights_0[po_0];
    if(n_2 == 0U)
    {

#line 191
        return 1.0f;
    }

#line 192
    float x_1 = clamp(acos(clamp(- d_1.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_2 - 1U);
    uint _S54 = min(uint(x_1), n_2 - 2U);

    return mix((as_type<float>((kernelContext_16->lights_0[po_0 + 1U + _S54]))), (as_type<float>((kernelContext_16->lights_0[po_0 + 2U + _S54]))), x_1 - float(_S54));
}


#line 368
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_17)
{
    uint _S55 = instIdx_1 * 16U;

#line 370
    uint mi_0 = kernelContext_17->instances_0[_S55 + 2U] * 24U;
    float op_0 = kernelContext_17->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_17->materials_0[mi_0 + 23U]);

#line 372
    bool _S56;
    if(tex_0 > 0U)
    {

#line 373
        _S56 = op_0 > 0.0f;

#line 373
    }
    else
    {

#line 373
        _S56 = false;

#line 373
    }

#line 373
    float op_1;

#line 373
    if(_S56)
    {
        uint tri_0 = kernelContext_17->instances_0[_S55 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_17->instances_0[_S55];



        uint _S57 = 2U * (kernelContext_17->indices_0[tri_0] + vo_0);

#line 380
        float2 uv0_0 = float2(kernelContext_17->uvs_0[_S57], kernelContext_17->uvs_0[_S57 + 1U]);
        uint _S58 = 2U * (kernelContext_17->indices_0[tri_0 + 1U] + vo_0);
        uint _S59 = 2U * (kernelContext_17->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_17->uvs_0[_S58], kernelContext_17->uvs_0[_S58 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_17->uvs_0[_S59], kernelContext_17->uvs_0[_S59 + 1U]) - uv0_0);

#line 383
        op_1 = op_0 * (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 373
    }
    else
    {

#line 373
        op_1 = op_0;

#line 373
    }

#line 388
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


#line 391 "shaders/aerion/resolve_direct.slang"
bool occluded_0(float3 o_7, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_18)
{
    bool _S60 = kernelContext_18->params_0[9U] == 0U;

#line 393
    uint layer_0 = 0U;

#line 393
    float3 _S61 = o_7;

#line 393
    float _S62 = tmax_0;
    for(;;)
    {

#line 394
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 394
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S61;
        (&ray_0)->Direction_0 = d_2;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S62;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 403
            bool _S63 = ((&q_1)->next());

#line 403
            if(_S63)
            {
            }
            else
            {

#line 403
                break;
            }

#line 403
        }
        uint _S64 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 404
        if(_S64 != 1U)
        {

#line 405
            return false;
        }

#line 406
        if(_S60)
        {

#line 407
            return true;
        }

#line 408
        uint _S65 = ((&q_1)->get_committed_instance_id());

#line 408
        uint _S66 = ((&q_1)->get_committed_primitive_id());

#line 408
        float2 _S67 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 408
        float _S68 = opacityAt_0(_S65, _S66, _S67, kernelContext_18);
        if(_S68 >= 0.5f)
        {

#line 410
            return true;
        }

#line 411
        float _S69 = ((&q_1)->get_committed_distance());

#line 411
        float adv_0 = _S69 + 9.9999997473787516e-05f;
        float3 _S70 = _S61 + d_2 * float3(adv_0) ;
        float _S71 = _S62 - adv_0;
        if(_S71 <= 0.0f)
        {

#line 415
            return false;
        }

#line 394
        layer_0 = layer_0 + 1U;

#line 394
        _S61 = _S70;

#line 394
        _S62 = _S71;

#line 394
    }

#line 417
    return true;
}


#line 242
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_3 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_3 * d_3);
}


#line 235
float G1_0(float cosT_0, float alpha_1)
{
    float a2_1 = alpha_1 * alpha_1;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 249
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 276
float ggxAlbedo_0(float cosO_1, float alpha_2, KernelContext_0 thread* kernelContext_19)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_2), 0.0f, 1.0f) * 31.0f;
    uint _S72 = min(uint(x_2), 30U);
    uint _S73 = min(uint(y_1), 30U);
    float fx_1 = x_2 - float(_S72);
    float fy_1 = y_1 - float(_S73);
    uint o_8 = _S73 * 32U + _S72;

#line 284
    float _S74 = albedoAt_0(o_8, kernelContext_19);

#line 284
    float _S75 = albedoAt_0(o_8 + 1U, kernelContext_19);
    float a_3 = mix(_S74, _S75, fx_1);
    uint _S76 = o_8 + 32U;

#line 286
    float _S77 = albedoAt_0(_S76, kernelContext_19);

#line 286
    float _S78 = albedoAt_0(_S76 + 1U, kernelContext_19);
    return mix(a_3, mix(_S77, _S78, fx_1), fy_1);
}


#line 313
struct Surface_0
{
    float3 albedo_0;
    float metallic_0;
    float alpha_3;
    float transmission_0;
    float ior_0;
    float eta_1;
    float fSel_0;
    float coat_0;
    float coatAlpha_0;
    float coatP_0;
    float3 sheenColor_0;
    float sheenAlpha_0;
    float sheenP_0;
};


#line 336
float3 multiscatterFactor_0(const Surface_0 thread* s_3, float cosO_2, KernelContext_0 thread* kernelContext_20)
{
    if(kernelContext_20->params_0[10U] == 0U)
    {

#line 339
        return float3(1.0f) ;
    }

#line 339
    float _S79 = ggxAlbedo_0(cosO_2, s_3->alpha_3, kernelContext_20);
    float _S80 = max(_S79, 0.10000000149011612f);
    return float3(1.0f)  + s_3->albedo_0 * float3(((1.0f - _S80) / _S80)) ;
}


#line 304
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{
    float invA_0 = 1.0f / alpha_4;



    return (2.0f + invA_0) * pow(max(1.0f - hz_1 * hz_1, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 330
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 344
Lobes_0 evalLobes_0(const Surface_0 thread* s_4, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_21)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S81 = max(dot(woL_0, hh_0), 0.0f);
    float _S82 = hh_0.z;

#line 348
    float _S83 = woL_0.z;

#line 348
    float _S84 = wiL_0.z;

#line 348
    float _S85 = 4.0f * _S83;

#line 348
    float core_0 = D_0(_S82, s_4->alpha_3) * G1_0(_S83, s_4->alpha_3) * G1_0(_S84, s_4->alpha_3) / _S85;

#line 348
    float _S86 = s_4->transmission_0;

    thread Lobes_0 l_0;

#line 350
    float _S87 = s_4->metallic_0;

#line 350
    float3 _S88 = s_4->albedo_0;
    float3 _S89 = float3(s_4->metallic_0)  * schlick_0(s_4->albedo_0, _S81);

#line 351
    float3 _S90 = multiscatterFactor_0(s_4, _S83, kernelContext_21);
    float _S91 = 1.0f - _S87;

#line 352
    float _S92 = 1.0f - _S86;

#line 351
    (&l_0)->specular_0 = _S89 * _S90 * float3(core_0)  + float3((_S91 * (_S86 * fresnelDielectric_0(_S81, s_4->eta_1) + _S92 * fresnelDielectric_0(_S81, s_4->ior_0)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S91 * _S92 * (1.0f - s_4->fSel_0)))  * _S88 * float3((_S84 / 3.1415927410125732f)) ;

#line 353
    float _S93 = s_4->sheenP_0;
    if((s_4->sheenP_0) > 0.0f)
    {

#line 354
        float3 _S94 = float3((1.0f - _S93)) ;

        (&l_0)->specular_0 = _S94 * (&l_0)->specular_0 + s_4->sheenColor_0 * float3(sheenCore_0(_S83, _S84, _S82, s_4->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S94;

#line 354
    }

#line 354
    float _S95 = s_4->coat_0;

#line 359
    if((s_4->coat_0) > 0.0f)
    {

#line 359
        float3 _S96 = float3((1.0f - s_4->coatP_0)) ;


        (&l_0)->specular_0 = _S96 * (&l_0)->specular_0 + float3((_S95 * fresnelDielectric_0(_S81, 1.5f) * (D_0(_S82, s_4->coatAlpha_0) * G1_0(_S83, s_4->coatAlpha_0) * G1_0(_S84, s_4->coatAlpha_0) / _S85))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S96;

#line 359
    }

#line 365
    return l_0;
}


#line 54
float lum_0(float3 c_1)
{

#line 54
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 420
struct SlotAccum_0
{
    float3 u_2;
    float w_4;
    float wr_0;
    float3 s_5;
    float3 wdWi_0;
    float wdLit_0;
};

void accumSlot_0(array<SlotAccum_0, int(4)> thread* slots_0, uint slot_0, float3 u_3, float3 s_6, float3 wi_0, float lit_0, float r_6)
{

#line 430
    bool _S97;

    if(any(isnan(u_3)))
    {

#line 432
        _S97 = true;

#line 432
    }
    else
    {

#line 432
        _S97 = any(isinf(u_3));

#line 432
    }

#line 432
    if(_S97)
    {

#line 432
        _S97 = true;

#line 432
    }
    else
    {

#line 432
        _S97 = any(isnan(s_6));

#line 432
    }

#line 432
    if(_S97)
    {

#line 432
        _S97 = true;

#line 432
    }
    else
    {

#line 432
        _S97 = any(isinf(s_6));

#line 432
    }

#line 432
    if(_S97)
    {

#line 433
        return;
    }

#line 434
    uint _S98 = min(slot_0, 3U);
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_6);
    (&(*slots_0)[_S98])->u_2 = (&(*slots_0)[_S98])->u_2 + u_3;
    (&(*slots_0)[_S98])->w_4 = (&(*slots_0)[_S98])->w_4 + w_5;
    (&(*slots_0)[_S98])->wr_0 = (&(*slots_0)[_S98])->wr_0 + w_5 * r_6;
    (&(*slots_0)[_S98])->s_5 = (&(*slots_0)[_S98])->s_5 + s_6;
    (&(*slots_0)[_S98])->wdWi_0 = (&(*slots_0)[_S98])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S98])->wdLit_0 = (&(*slots_0)[_S98])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 223
uint pcgHash_0(uint v_6)
{
    uint state_0 = v_6 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}

float hash01_0(uint seed_0)
{
    return float((pcgHash_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 215
uint sampleAlias_0(float device* table_0, uint base_2, uint n_3, float u_4)
{
    float x_3 = u_4 * float(n_3);
    uint _S99 = min(uint(x_3), n_3 - 1U);

    uint _S100 = base_2 + 2U * _S99;

#line 220
    uint _S101;

#line 220
    if((x_3 - float(_S99)) < table_0[_S100])
    {

#line 220
        _S101 = _S99;

#line 220
    }
    else
    {

#line 220
        _S101 = (as_type<uint>((table_0[_S100 + 1U])));

#line 220
    }

#line 220
    return _S101;
}


#line 457
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, KernelContext_0 thread* kernelContext_22)
{

#line 467
    uint lo_1 = 65U * pixel_1;
    *(kernelContext_22->lightingOut_0+lo_1) = directDiffuse_0.x;
    *(kernelContext_22->lightingOut_0+(lo_1 + 1U)) = directDiffuse_0.y;
    *(kernelContext_22->lightingOut_0+(lo_1 + 2U)) = directDiffuse_0.z;
    *(kernelContext_22->lightingOut_0+(lo_1 + 3U)) = indirectDiffuse_0.x;
    *(kernelContext_22->lightingOut_0+(lo_1 + 4U)) = indirectDiffuse_0.y;
    *(kernelContext_22->lightingOut_0+(lo_1 + 5U)) = indirectDiffuse_0.z;
    *(kernelContext_22->lightingOut_0+(lo_1 + 6U)) = specular_1.x;
    *(kernelContext_22->lightingOut_0+(lo_1 + 7U)) = specular_1.y;
    *(kernelContext_22->lightingOut_0+(lo_1 + 8U)) = specular_1.z;
    *(kernelContext_22->lightingOut_0+(lo_1 + 9U)) = 0.0f;
    *(kernelContext_22->lightingOut_0+(lo_1 + 10U)) = 0.0f;
    *(kernelContext_22->lightingOut_0+(lo_1 + 11U)) = 0.0f;
    *(kernelContext_22->lightingOut_0+(lo_1 + 12U)) = emission_1.x;
    *(kernelContext_22->lightingOut_0+(lo_1 + 13U)) = emission_1.y;
    *(kernelContext_22->lightingOut_0+(lo_1 + 14U)) = emission_1.z;
    *(kernelContext_22->lightingOut_0+(lo_1 + 15U)) = visLit_0;
    *(kernelContext_22->lightingOut_0+(lo_1 + 16U)) = visTotal_0;

#line 484
    uint slot_1 = 0U;
    for(;;)
    {

#line 485
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 485
            break;
        }
        uint o_9 = lo_1 + 17U + 12U * slot_1;

#line 487
        uint _S102 = slot_1;

#line 487
        float3 _S103 = (&(*slots_1)[_S102])->u_2;
        *(kernelContext_22->lightingOut_0+o_9) = (&(*slots_1)[_S102])->u_2.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 1U)) = _S103.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 2U)) = _S103.z;
        *(kernelContext_22->lightingOut_0+(o_9 + 3U)) = (&(*slots_1)[_S102])->w_4;
        *(kernelContext_22->lightingOut_0+(o_9 + 4U)) = (&(*slots_1)[_S102])->wr_0;

#line 492
        float3 _S104 = (&(*slots_1)[_S102])->s_5;
        *(kernelContext_22->lightingOut_0+(o_9 + 5U)) = (&(*slots_1)[_S102])->s_5.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 6U)) = _S104.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 7U)) = _S104.z;

#line 495
        float3 _S105 = (&(*slots_1)[_S102])->wdWi_0;
        *(kernelContext_22->lightingOut_0+(o_9 + 8U)) = (&(*slots_1)[_S102])->wdWi_0.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 9U)) = _S105.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 10U)) = _S105.z;
        *(kernelContext_22->lightingOut_0+(o_9 + 11U)) = (&(*slots_1)[_S102])->wdLit_0;

#line 485
        slot_1 = slot_1 + 1U;

#line 485
    }

#line 501
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], float device* lightingOut_1 [[buffer(17)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], float device* materials_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 505
    float3 wi_1;

#line 505
    float3 liRad_0;

#line 505
    float3 directDiffuse_1;

#line 505
    float3 specular_2;

#line 505
    float dist_0;

#line 505
    float visLit_1;

#line 505
    float visTotal_1;

#line 505
    float visLit_2;

#line 505
    thread KernelContext_0 kernelContext_23;

#line 505
    (&kernelContext_23)->params_0 = params_1;

#line 505
    (&kernelContext_23)->vbuffer_0 = vbuffer_1;

#line 505
    (&kernelContext_23)->envPixels_0 = envPixels_1;

#line 505
    (&kernelContext_23)->beautyOut_0 = beautyOut_1;

#line 505
    (&kernelContext_23)->lightingOut_0 = lightingOut_1;

#line 505
    (&kernelContext_23)->normalsOut_0 = normalsOut_1;

#line 505
    (&kernelContext_23)->albedoDepth_0 = albedoDepth_1;

#line 505
    (&kernelContext_23)->objectIds_0 = objectIds_1;

#line 505
    (&kernelContext_23)->materialIds_0 = materialIds_1;

#line 505
    (&kernelContext_23)->coverage_0 = coverage_1;

#line 505
    (&kernelContext_23)->motionOut_0 = motionOut_1;

#line 505
    (&kernelContext_23)->uvSdfOut_0 = uvSdfOut_1;

#line 505
    (&kernelContext_23)->tangentOut_0 = tangentOut_1;

#line 505
    (&kernelContext_23)->instances_0 = instances_1;

#line 505
    (&kernelContext_23)->indices_0 = indices_1;

#line 505
    (&kernelContext_23)->positions_0 = positions_1;

#line 505
    (&kernelContext_23)->uvs_0 = uvs_1;

#line 505
    (&kernelContext_23)->vnormals_0 = vnormals_1;

#line 505
    (&kernelContext_23)->materials_0 = materials_1;

#line 505
    (&kernelContext_23)->texHeap_0 = texHeap_1;

#line 505
    (&kernelContext_23)->prevPositions_0 = prevPositions_1;

#line 505
    (&kernelContext_23)->prevInstances_0 = prevInstances_1;

#line 505
    (&kernelContext_23)->vfaceSdf_0 = vfaceSdf_1;

#line 505
    (&kernelContext_23)->lights_0 = lights_1;

#line 505
    (&kernelContext_23)->scene_0 = scene_1;

#line 505
    (&kernelContext_23)->emitters_0 = emitters_1;

#line 505
    (&kernelContext_23)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S106 = tid_0.x;

#line 509
    bool hasEnv_0;

#line 509
    if(_S106 >= w_6)
    {

#line 509
        hasEnv_0 = true;

#line 509
    }
    else
    {

#line 509
        hasEnv_0 = (tid_0.y) >= h_5;

#line 509
    }

#line 509
    if(hasEnv_0)
    {

#line 510
        return;
    }
    uint _S107 = tid_0.y;

#line 512
    uint pixel_2 = _S107 * w_6 + _S106;
    bool writeLighting_0 = (&kernelContext_23)->params_0[12U] != 0U;

#line 513
    float _S108 = pf_0(2U, &kernelContext_23);


    float _S109 = float(w_6);

#line 516
    float _S110 = float(h_5);

#line 516
    float aspect_3 = _S109 / _S110;
    float2 px_1 = float2(float(_S106) + 0.5f, float(_S107) + 0.5f);

#line 517
    float _S111 = pf_0(24U, &kernelContext_23);

#line 517
    float _S112 = pf_0(28U, &kernelContext_23);

#line 517
    float _S113 = pf_0(32U, &kernelContext_23);
    float3 org_1 = float3(_S111, _S112, _S113);
    thread float3 camDir_1;

#line 519
    float3 _S114 = pixelRayDir_0(px_1, w_6, h_5, _S108, aspect_3, &camDir_1, &kernelContext_23);

    bool hasPrev_0 = (&kernelContext_23)->params_0[3U] != 0U;
    if((&kernelContext_23)->params_0[7U] > 0U)
    {

#line 522
        hasEnv_0 = (&kernelContext_23)->params_0[8U] > 0U;

#line 522
    }
    else
    {

#line 522
        hasEnv_0 = false;

#line 522
    }

#line 522
    float _S115 = pf_0(14U, &kernelContext_23);

#line 522
    float _S116 = pf_0(15U, &kernelContext_23);

#line 522
    float _S117 = pf_0(16U, &kernelContext_23);
    float3 sky_0 = float3(_S115, _S116, _S117);

    int3 _S118 = int3(int2(tid_0.xy), int(0));

#line 525
    uint2 vis_0 = (((&kernelContext_23)->vbuffer_0).read(vec<uint,2>(((_S118)).xy), uint(((_S118)).z)).xy);


    uint _S119 = vis_0.x;

#line 528
    float2 motion_0;

#line 528
    float3 bg_0;

#line 528
    if(_S119 == 4294967295U)
    {
        float3 _S120 = float3(0.0f) ;
        if((&kernelContext_23)->params_0[11U] == 0U)
        {

#line 532
            if(hasEnv_0)
            {

#line 532
                float3 _S121 = envRadiance_0(_S114, &kernelContext_23);

#line 532
                bg_0 = _S121;

#line 532
            }
            else
            {

#line 532
                bg_0 = sky_0;

#line 532
            }

#line 531
        }
        else
        {

#line 531
            bg_0 = _S120;

#line 531
        }


        if(hasPrev_0)
        {

#line 534
            float2 _S122 = projectPrevDir_0(_S114, _S109, _S110, aspect_3, px_1, &kernelContext_23);

#line 534
            motion_0 = _S122;

#line 534
        }
        else
        {

#line 534
            motion_0 = float2(0.0f) ;

#line 534
        }
        uint _S123 = 3U * pixel_2;

#line 535
        *((&kernelContext_23)->beautyOut_0+_S123) = bg_0.x;
        uint _S124 = _S123 + 1U;

#line 536
        *((&kernelContext_23)->beautyOut_0+_S124) = bg_0.y;
        uint _S125 = _S123 + 2U;

#line 537
        *((&kernelContext_23)->beautyOut_0+_S125) = bg_0.z;
        if(writeLighting_0)
        {

#line 538
            writeLightingZero_0(pixel_2, bg_0, &kernelContext_23);

#line 538
        }

        *((&kernelContext_23)->normalsOut_0+_S123) = 0.0f;
        *((&kernelContext_23)->normalsOut_0+_S124) = 0.0f;
        *((&kernelContext_23)->normalsOut_0+_S125) = 0.0f;
        uint _S126 = 4U * pixel_2;

#line 543
        *((&kernelContext_23)->albedoDepth_0+_S126) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S126 + 1U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S126 + 2U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S126 + 3U)) = 0.0f;
        *((&kernelContext_23)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->coverage_0+pixel_2) = 0.0f;
        uint _S127 = 2U * pixel_2;

#line 550
        *((&kernelContext_23)->motionOut_0+_S127) = motion_0.x;
        *((&kernelContext_23)->motionOut_0+(_S127 + 1U)) = motion_0.y;
        *((&kernelContext_23)->uvSdfOut_0+_S123) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S124) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S125) = -1.0f;
        *((&kernelContext_23)->tangentOut_0+_S123) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S124) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S125) = 0.0f;
        return;
    }

#line 564
    uint inst_1 = _S119 * 16U;
    uint vo_1 = (&kernelContext_23)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_23)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_23)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 24U;

    uint i0_0 = (&kernelContext_23)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_23)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_23)->indices_0[tri_1 + 2U] + vo_1;

    uint _S128 = inst_1 + 4U;

#line 574
    float3 _S129 = vertexPos_0(i0_0, &kernelContext_23);

#line 574
    float3 _S130 = transformPoint_0(_S128, _S129, &kernelContext_23);

#line 574
    float3 _S131 = vertexPos_0(i1_0, &kernelContext_23);

#line 574
    float3 _S132 = transformPoint_0(_S128, _S131, &kernelContext_23);

#line 574
    float3 _S133 = vertexPos_0(i2_0, &kernelContext_23);

#line 574
    float3 _S134 = transformPoint_0(_S128, _S133, &kernelContext_23);


    float3 e1_1 = _S132 - _S130;
    float3 e2_1 = _S134 - _S130;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S135 = intersectTriPlane_0(org_1, _S114, _S130, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_1 = bary_2.x;
    float b2_2 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_2;

#line 586
    float3 _S136 = float3(b0_0) ;

#line 586
    float3 _S137 = float3(b1_1) ;

#line 586
    float3 _S138 = float3(b2_2) ;

    float3 p_2 = _S136 * _S130 + _S137 * _S132 + _S138 * _S134;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;


    thread float3 camDirX_0;

#line 592
    float3 _S139 = pixelRayDir_0(px_1 + float2(1.0f, 0.0f), w_6, h_5, _S108, aspect_3, &camDirX_0, &kernelContext_23);

#line 592
    thread float3 camDirY_0;

#line 592
    float3 _S140 = pixelRayDir_0(px_1 + float2(0.0f, 1.0f), w_6, h_5, _S108, aspect_3, &camDirY_0, &kernelContext_23);


    thread float tX_0;
    thread float2 baryX_0;
    bool okX_0 = intersectTriPlane_0(org_1, _S139, _S130, e1_1, e2_1, &tX_0, &baryX_0);

#line 595
    thread float tY_0;
    thread float2 baryY_0;

    bool okY_0 = intersectTriPlane_0(org_1, _S140, _S130, e1_1, e2_1, &tY_0, &baryY_0);

    uint _S141 = 2U * i0_0;

#line 600
    float2 uv0_1 = float2((&kernelContext_23)->uvs_0[_S141], (&kernelContext_23)->uvs_0[_S141 + 1U]);
    uint _S142 = 2U * i1_0;
    uint _S143 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_23)->uvs_0[_S142], (&kernelContext_23)->uvs_0[_S142 + 1U]) - uv0_1;
    float2 d2_0 = float2((&kernelContext_23)->uvs_0[_S143], (&kernelContext_23)->uvs_0[_S143 + 1U]) - uv0_1;
    float2 uv_1 = uv0_1 + float2(b1_1)  * d1_0 + float2(b2_2)  * d2_0;

#line 605
    float2 dUVdx_0;
    if(okX_0)
    {

#line 606
        dUVdx_0 = uv0_1 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_1;

#line 606
    }
    else
    {

#line 606
        dUVdx_0 = float2(0.0f) ;

#line 606
    }

#line 606
    float2 dUVdy_0;
    if(okY_0)
    {

#line 607
        dUVdy_0 = uv0_1 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_1;

#line 607
    }
    else
    {

#line 607
        dUVdy_0 = float2(0.0f) ;

#line 607
    }


    float lx_0 = length(dUVdx_0);
    if(lx_0 > 0.5f)
    {

#line 611
        dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 611
    }
    float ly_0 = length(dUVdy_0);
    if(ly_0 > 0.5f)
    {

#line 613
        dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 613
    }


    float3 ng_0 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_0, _S114)) <= 0.0f;
    if(outside_0)
    {

#line 618
        bg_0 = ng_0;

#line 618
    }
    else
    {

#line 618
        bg_0 = - ng_0;

#line 618
    }

#line 618
    float3 _S144 = vertexNormal_0(i0_0, &kernelContext_23);

    float3 _S145 = _S136 * _S144;

#line 620
    float3 _S146 = vertexNormal_0(i1_0, &kernelContext_23);

#line 620
    float3 _S147 = _S145 + _S137 * _S146;

#line 620
    float3 _S148 = vertexNormal_0(i2_0, &kernelContext_23);

#line 620
    float3 nsObj_0 = _S147 + _S138 * _S148;

#line 620
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 621
        float3 _S149 = transformNormal_0(_S128, nsObj_0, &kernelContext_23);

        float3 ns_1 = normalize(_S149);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 624
            ns_0 = - ns_1;

#line 624
        }
        else
        {

#line 624
            ns_0 = ns_1;

#line 624
        }

#line 621
    }
    else
    {

#line 621
        ns_0 = ng_0;

#line 621
    }

#line 621
    float3 n_4;

#line 627
    if(outside_0)
    {

#line 627
        n_4 = ns_0;

#line 627
    }
    else
    {

#line 627
        n_4 = - ns_0;

#line 627
    }



    float3 albedo_1 = float3((&kernelContext_23)->materials_0[mi_1], (&kernelContext_23)->materials_0[mi_1 + 1U], (&kernelContext_23)->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint((&kernelContext_23)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_23)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 13U]);
    float2 _S150 = float2(1.0f) ;
    float3 _S151 = float3(1.0f) ;

#line 637
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 638
        albedo_2 = albedo_1 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 638
    }
    else
    {

#line 638
        albedo_2 = albedo_1;

#line 638
    }

#line 638
    float2 texRM_0;

#line 644
    if(texMR_0 > 0U)
    {

#line 644
        texRM_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 644
    }
    else
    {

#line 644
        texRM_0 = _S150;

#line 644
    }

#line 644
    float3 texEmission_0;

#line 650
    if(texEm_0 > 0U)
    {

#line 650
        texEmission_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 650
    }
    else
    {

#line 650
        texEmission_0 = _S151;

#line 650
    }

#line 650
    bool _S152;

#line 650
    float3 n_5;

#line 656
    if(texNm_0 > 0U)
    {
        float _S153 = d1_0.x;

#line 658
        float _S154 = d2_0.y;

#line 658
        float _S155 = d2_0.x;

#line 658
        float _S156 = d1_0.y;

#line 658
        float det_0 = _S153 * _S154 - _S155 * _S156;

#line 658
        float3 _S157 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S154)  - e2_1 * float3(_S156) ) / _S157;
        float3 dPdv_0 = (e2_1 * float3(_S153)  - e1_1 * float3(_S155) ) / _S157;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 662
            _S152 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 662
        }
        else
        {

#line 662
            _S152 = false;

#line 662
        }

#line 662
        if(_S152)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 666
                n_5 = - bt_0;

#line 666
            }
            else
            {

#line 666
                n_5 = bt_0;

#line 666
            }



            float3 nt_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S158 = mi_1 + 14U;

#line 671
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_23)->materials_0[_S158]))  * tg_1 + float3((nt_0.y * (&kernelContext_23)->materials_0[_S158]))  * n_5 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 672
                ns_0 = ns_2;

#line 672
            }
            else
            {

#line 672
                ns_0 = - ns_2;

#line 672
            }

#line 672
            n_5 = ns_0;

#line 662
        }
        else
        {

#line 662
            n_5 = n_4;

#line 662
        }

#line 656
    }
    else
    {

#line 656
        n_5 = n_4;

#line 656
    }

#line 676
    float3 wo_0 = - _S114;
    float woN_0 = dot(n_5, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 678
        n_5 = normalize(n_5 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 678
    }



    float2 _S159 = float2(0.0f) ;
    if(hasPrev_0)
    {

#line 683
        float3 _S160 = prevVertexPos_0(i0_0, &kernelContext_23);

        float3 _S161 = _S136 * _S160;

#line 685
        float3 _S162 = prevVertexPos_0(i1_0, &kernelContext_23);

#line 685
        float3 _S163 = _S161 + _S137 * _S162;

#line 685
        float3 _S164 = prevVertexPos_0(i2_0, &kernelContext_23);

#line 685
        float3 _S165 = prevTransformPoint_0(_S119, _S163 + _S138 * _S164, &kernelContext_23);

#line 685
        float2 _S166 = projectPrevPoint_0(_S165, _S109, _S110, aspect_3, px_1, &kernelContext_23);

#line 685
        motion_0 = _S166;

#line 683
    }
    else
    {

#line 683
        motion_0 = _S159;

#line 683
    }

#line 692
    float s0_0 = (&kernelContext_23)->vfaceSdf_0[i0_0];
    float s1_0 = (&kernelContext_23)->vfaceSdf_0[i1_0];
    float s2_1 = (&kernelContext_23)->vfaceSdf_0[i2_0];
    if(s0_0 >= 0.0f)
    {

#line 695
        _S152 = s1_0 >= 0.0f;

#line 695
    }
    else
    {

#line 695
        _S152 = false;

#line 695
    }

#line 695
    if(_S152)
    {

#line 695
        _S152 = s2_1 >= 0.0f;

#line 695
    }
    else
    {

#line 695
        _S152 = false;

#line 695
    }

#line 695
    float faceSdf_0;

#line 695
    if(_S152)
    {

#line 695
        faceSdf_0 = b0_0 * s0_0 + b1_1 * s1_0 + b2_2 * s2_1;

#line 695
    }
    else
    {

#line 695
        faceSdf_0 = -1.0f;

#line 695
    }


    float _S167 = d1_0.x;

#line 698
    float _S168 = d2_0.x;

#line 698
    float detT_0 = _S167 * d2_0.y - d1_0.y * _S168;
    float3 _S169 = float3(0.0f) ;

#line 699
    float3 tCand_0;
    if((abs(detT_0)) > 9.999999960041972e-13f)
    {

#line 700
        tCand_0 = (float3(_S167)  * e2_1 - float3(_S168)  * e1_1) / float3(detT_0) ;

#line 700
    }
    else
    {

#line 700
        tCand_0 = _S169;

#line 700
    }

    float3 tCand_1 = tCand_0 - n_4 * float3(dot(tCand_0, n_4)) ;

#line 702
    float3 directDiffuse_2;
    if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
    {
        if((abs(n_4.y)) < 0.89999997615814209f)
        {

#line 705
            directDiffuse_2 = float3(0.0f, 1.0f, 0.0f);

#line 705
        }
        else
        {

#line 705
            directDiffuse_2 = float3(1.0f, 0.0f, 0.0f);

#line 705
        }

#line 705
        tCand_0 = directDiffuse_2 - n_4 * float3(dot(directDiffuse_2, n_4)) ;

#line 703
    }
    else
    {

#line 703
        tCand_0 = tCand_1;

#line 703
    }

#line 708
    float3 strandTangent_0 = normalize(tCand_0);


    float3 emission_2 = float3((&kernelContext_23)->materials_0[mi_1 + 3U], (&kernelContext_23)->materials_0[mi_1 + 4U], (&kernelContext_23)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_1 = (&kernelContext_23)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_0 = (&kernelContext_23)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_23)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_23)->materials_0[mi_1 + 9U];
    float _S170 = max(rough_0 * rough_0, 0.0010000000474974513f);

#line 716
    float eta_2;
    if(outside_0)
    {

#line 717
        eta_2 = ior_1;

#line 717
    }
    else
    {

#line 717
        eta_2 = 1.0f / ior_1;

#line 717
    }

    thread float3 T_0;

#line 719
    thread float3 B_0;
    basis_0(n_5, &T_0, &B_0);
    float _S171 = max(dot(wo_0, n_5), 9.9999997473787516e-05f);

#line 721
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S171);
    float fSel_1 = fresnelDielectric_0(_S171, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_1;
    (&surf_0)->alpha_3 = _S170;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 732
        eta_2 = (&kernelContext_23)->materials_0[mi_1 + 15U];

#line 732
    }
    else
    {

#line 732
        eta_2 = 0.0f;

#line 732
    }

#line 732
    (&surf_0)->coat_0 = eta_2;
    uint _S172 = mi_1 + 16U;

#line 733
    (&surf_0)->coatAlpha_0 = max((&kernelContext_23)->materials_0[_S172] * (&kernelContext_23)->materials_0[_S172], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = eta_2 * fresnelDielectric_0(_S171, 1.5f);
    if(outside_0)
    {

#line 735
        ns_0 = float3((&kernelContext_23)->materials_0[mi_1 + 18U], (&kernelContext_23)->materials_0[mi_1 + 19U], (&kernelContext_23)->materials_0[mi_1 + 20U]);

#line 735
    }
    else
    {

#line 735
        ns_0 = _S169;

#line 735
    }

#line 735
    (&surf_0)->sheenColor_0 = ns_0;
    float _S173 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S174 = max((&kernelContext_23)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S174 * _S174;
    if(_S173 > 0.0f)
    {

#line 739
        float _S175 = sheenAlbedo_0(_S171, _S174, &kernelContext_23);

#line 739
        eta_2 = _S173 * _S175;

#line 739
    }
    else
    {

#line 739
        eta_2 = 0.0f;

#line 739
    }

#line 739
    (&surf_0)->sheenP_0 = eta_2;

#line 746
    thread array<SlotAccum_0, int(4)> slots_2;

#line 746
    uint k_1 = 0U;
    for(;;)
    {

#line 747
        if(k_1 < 4U)
        {
        }
        else
        {

#line 747
            break;
        }

#line 747
        uint _S176 = k_1;

        (&slots_2[_S176])->u_2 = _S169;
        (&slots_2[_S176])->w_4 = 0.0f;
        (&slots_2[_S176])->wr_0 = 0.0f;
        (&slots_2[_S176])->s_5 = _S169;
        (&slots_2[_S176])->wdWi_0 = _S169;
        (&slots_2[_S176])->wdLit_0 = 0.0f;

#line 747
        k_1 = k_1 + 1U;

#line 747
    }

#line 756
    float3 _S177 = p_2 + bg_0 * float3(9.9999997473787516e-05f) ;

#line 756
    uint _S178 = recvMask_0(_S119, &kernelContext_23);



    uint _S179 = (&kernelContext_23)->params_0[5U];

#line 760
    uint li_0 = 0U;

#line 760
    directDiffuse_2 = _S169;

#line 760
    float3 specular_3 = _S169;

#line 760
    float visTotal_2 = 0.0f;

#line 760
    float visLit_3 = 0.0f;
    for(;;)
    {

#line 761
        if(li_0 < _S179)
        {
        }
        else
        {

#line 761
            break;
        }
        uint o_10 = li_0 * 16U;
        uint kind_0 = (&kernelContext_23)->lights_0[o_10];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 766
            _S152 = !writeLighting_0;

#line 766
        }
        else
        {

#line 766
            _S152 = false;

#line 766
        }

#line 766
        if(_S152)
        {

#line 767
            li_0 = li_0 + 1U;

#line 761
            continue;
        }

#line 768
        if(((&kernelContext_23)->lights_0[o_10 + 14U] & _S178) == 0U)
        {

#line 769
            li_0 = li_0 + 1U;

#line 761
            continue;
        }

#line 771
        float3 col_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 7U]))));

#line 772
        bool _S180;



        if(kind_0 == 1U)
        {

#line 776
            _S180 = true;

#line 776
        }
        else
        {

#line 776
            _S180 = virt_0;

#line 776
        }

#line 776
        if(_S180)
        {

#line 776
            wi_1 = - normalize(vec_0);

#line 776
            dist_0 = 1.00000001504746622e+30f;

#line 776
            liRad_0 = col_0;

#line 776
        }
        else
        {

#line 784
            float3 toL_0 = vec_0 - p_2;
            float _S181 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S181);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S181) ;
            uint _S182 = o_10 + 15U;

#line 789
            if((&kernelContext_23)->lights_0[_S182] != 0U)
            {

#line 789
                float _S183 = iesFactor_0((&kernelContext_23)->lights_0[_S182] - 1U, - wi_2, &kernelContext_23);

#line 789
                wi_1 = liRad_1 * float3(_S183) ;

#line 789
            }
            else
            {

#line 789
                wi_1 = liRad_1;

#line 789
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 12U]))));

#line 794
                liRad_0 = wi_1 * float3((att_0 * att_0)) ;

#line 791
            }
            else
            {

#line 791
                liRad_0 = wi_1;

#line 791
            }

#line 791
            wi_1 = wi_2;

#line 791
            dist_0 = dist_1;

#line 776
        }

#line 798
        float c_2 = dot(n_5, wi_1);
        if(c_2 > 0.0f)
        {

#line 799
            bool _S184 = occluded_0(_S177, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_23);


            float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 802
            thread Surface_0 _S185 = surf_0;

#line 802
            Lobes_0 _S186 = evalLobes_0(&_S185, woL_1, wiL_1, &kernelContext_23);

            float3 cd_0 = _S186.diffuse_0 * liRad_0;
            float3 cs_0 = _S186.specular_0 * liRad_0;

#line 805
            bool _S187;
            if(!_S184)
            {

#line 806
                _S187 = !virt_0;

#line 806
            }
            else
            {

#line 806
                _S187 = false;

#line 806
            }

#line 806
            if(_S187)
            {

                float3 specular_4 = specular_3 + cs_0;

#line 809
                directDiffuse_1 = directDiffuse_2 + cd_0;

#line 809
                specular_2 = specular_4;

#line 806
            }
            else
            {

#line 806
                directDiffuse_1 = directDiffuse_2;

#line 806
                specular_2 = specular_3;

#line 806
            }

#line 811
            if(writeLighting_0)
            {
                if(virt_0)
                {

#line 813
                    visLit_1 = 0.0f;

#line 813
                }
                else
                {

#line 813
                    visLit_1 = lum_0(cd_0 + cs_0);

#line 813
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                if(_S184)
                {

#line 815
                    eta_2 = 0.0f;

#line 815
                }
                else
                {

#line 815
                    eta_2 = visLit_1;

#line 815
                }

#line 815
                float visLit_4 = visLit_3 + eta_2;
                uint _S188 = (&kernelContext_23)->lights_0[o_10 + 13U];

#line 816
                float3 _S189 = float3(c_2) ;

#line 816
                float3 _S190 = cd_0 / _S189;

#line 816
                float3 _S191 = cs_0 / _S189;

#line 816
                if(_S184)
                {

#line 816
                    visTotal_1 = 0.0f;

#line 816
                }
                else
                {

#line 816
                    visTotal_1 = 1.0f;

#line 816
                }

#line 816
                if(_S184)
                {

#line 816
                    visLit_2 = 0.0f;

#line 816
                }
                else
                {

#line 816
                    visLit_2 = c_2;

#line 816
                }

#line 816
                accumSlot_0(&slots_2, _S188, _S190, _S191, wi_1, visTotal_1, visLit_2);

#line 816
                visTotal_1 = visTotal_3;

#line 816
                visLit_1 = visLit_4;

#line 811
            }
            else
            {

#line 811
                visTotal_1 = visTotal_2;

#line 811
                visLit_1 = visLit_3;

#line 811
            }

#line 799
        }
        else
        {

#line 799
            directDiffuse_1 = directDiffuse_2;

#line 799
            specular_2 = specular_3;

#line 799
            visTotal_1 = visTotal_2;

#line 799
            visLit_1 = visLit_3;

#line 799
        }

#line 799
        directDiffuse_2 = directDiffuse_1;

#line 799
        specular_3 = specular_2;

#line 799
        visTotal_2 = visTotal_1;

#line 799
        visLit_3 = visLit_1;

#line 761
        li_0 = li_0 + 1U;

#line 761
    }

#line 822
    uint emitterCount_0 = (&kernelContext_23)->params_0[6U];
    if(emitterCount_0 > 0U)
    {
        uint _S192 = pixel_2 * 1973U + (&kernelContext_23)->params_0[4U] * 9277U + 26699U;
        if(emitterCount_0 <= 8U)
        {

#line 826
            _S152 = emitterCount_0 <= (max((&kernelContext_23)->params_0[45U], 1U));

#line 826
        }
        else
        {

#line 826
            _S152 = false;

#line 826
        }

#line 826
        uint lo_2;

#line 826
        if(_S152)
        {

            uint _S193 = (&kernelContext_23)->params_0[45U] / emitterCount_0;

#line 829
            uint _S194 = max(_S193, 1U);
            float _S195 = 1.0f / float(_S194);

#line 830
            lo_2 = 0U;
            for(;;)
            {

#line 831
                if(lo_2 < emitterCount_0)
                {
                }
                else
                {

#line 831
                    break;
                }
                uint e_0 = lo_2 * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_0 + 14U]))) & _S178) == 0U)
                {

#line 835
                    lo_2 = lo_2 + 1U;

#line 831
                    continue;
                }



                float3 a_4 = float3((&kernelContext_23)->emitters_0[e_0], (&kernelContext_23)->emitters_0[e_0 + 1U], (&kernelContext_23)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_23)->emitters_0[e_0 + 3U], (&kernelContext_23)->emitters_0[e_0 + 4U], (&kernelContext_23)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_23)->emitters_0[e_0 + 6U], (&kernelContext_23)->emitters_0[e_0 + 7U], (&kernelContext_23)->emitters_0[e_0 + 8U]);
                float3 _S196 = float3((&kernelContext_23)->emitters_0[e_0 + 9U], (&kernelContext_23)->emitters_0[e_0 + 10U], (&kernelContext_23)->emitters_0[e_0 + 11U]);
                float _S197 = (&kernelContext_23)->emitters_0[e_0 + 12U];
                float3 _S198 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 841
                uint s_7 = 0U;

#line 841
                wi_1 = directDiffuse_2;

#line 841
                liRad_0 = specular_3;

#line 841
                dist_0 = visTotal_2;

#line 841
                visLit_1 = visLit_3;

                for(;;)
                {

#line 843
                    if(s_7 < _S194)
                    {
                    }
                    else
                    {

#line 843
                        break;
                    }

                    float u2_0 = hash01_0(_S192 + lo_2 * 67U + s_7 * 257U);
                    float su_0 = sqrt(hash01_0(_S192 + lo_2 * 31U + s_7 * 131U));

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_2;
                    float _S199 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S199);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_5, wi_3);
                    float cosl_0 = abs(dot(_S198, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 855
                        _S152 = cosl_0 > 9.9999997473787516e-06f;

#line 855
                    }
                    else
                    {

#line 855
                        _S152 = false;

#line 855
                    }

#line 855
                    if(_S152)
                    {

#line 855
                        bool _S200 = occluded_0(_S177, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_23);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 858
                        thread Surface_0 _S201 = surf_0;

#line 858
                        Lobes_0 _S202 = evalLobes_0(&_S201, woL_1, wiL_2, &kernelContext_23);

#line 858
                        float3 _S203 = float3((_S197 * cosl_0 / _S199 * _S195)) ;


                        float3 cd_1 = _S202.diffuse_0 * _S196 * _S203;
                        float3 cs_1 = _S202.specular_0 * _S196 * _S203;
                        if(!_S200)
                        {

                            float3 specular_5 = liRad_0 + cs_1;

#line 866
                            directDiffuse_1 = wi_1 + cd_1;

#line 866
                            specular_2 = specular_5;

#line 863
                        }
                        else
                        {

#line 863
                            directDiffuse_1 = wi_1;

#line 863
                            specular_2 = liRad_0;

#line 863
                        }

#line 868
                        if(writeLighting_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_1);
                            float visTotal_4 = dist_0 + vv_0;
                            if(_S200)
                            {

#line 872
                                eta_2 = 0.0f;

#line 872
                            }
                            else
                            {

#line 872
                                eta_2 = vv_0;

#line 872
                            }

#line 872
                            float visLit_5 = visLit_1 + eta_2;

#line 872
                            float3 _S204 = float3(cosi_1) ;
                            float3 _S205 = cd_1 / _S204;

#line 873
                            float3 _S206 = cs_1 / _S204;

#line 873
                            if(_S200)
                            {

#line 873
                                visTotal_1 = 0.0f;

#line 873
                            }
                            else
                            {

#line 873
                                visTotal_1 = 1.0f;

#line 873
                            }

#line 873
                            if(_S200)
                            {

#line 873
                                visLit_2 = 0.0f;

#line 873
                            }
                            else
                            {

#line 873
                                visLit_2 = cosi_1;

#line 873
                            }

#line 873
                            accumSlot_0(&slots_2, 3U, _S205, _S206, wi_3, visTotal_1, visLit_2);

#line 873
                            visTotal_1 = visTotal_4;

#line 873
                            visLit_2 = visLit_5;

#line 868
                        }
                        else
                        {

#line 868
                            visTotal_1 = dist_0;

#line 868
                            visLit_2 = visLit_1;

#line 868
                        }

#line 868
                        wi_1 = directDiffuse_1;

#line 868
                        liRad_0 = specular_2;

#line 868
                        dist_0 = visTotal_1;

#line 868
                        visLit_1 = visLit_2;

#line 855
                    }

#line 843
                    s_7 = s_7 + 1U;

#line 843
                }

#line 843
                directDiffuse_2 = wi_1;

#line 843
                specular_3 = liRad_0;

#line 843
                visTotal_2 = dist_0;

#line 843
                visLit_3 = visLit_1;

#line 831
                lo_2 = lo_2 + 1U;

#line 831
            }

#line 826
        }
        else
        {

#line 882
            uint _S207 = max((&kernelContext_23)->params_0[45U], 1U);
            float _S208 = 1.0f / float(_S207);

#line 883
            lo_2 = 0U;
            for(;;)
            {

#line 884
                if(lo_2 < _S207)
                {
                }
                else
                {

#line 884
                    break;
                }

                float u1_0 = hash01_0(_S192 + lo_2 * 193U + 17U);
                float u2_1 = hash01_0(_S192 + lo_2 * 389U + 53U);

                uint e_1 = sampleAlias_0((&kernelContext_23)->emitCdf_0, 0U, emitterCount_0, hash01_0(_S192 + lo_2 * 97U)) * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_1 + 14U]))) & _S178) == 0U)
                {

#line 892
                    lo_2 = lo_2 + 1U;

#line 884
                    continue;
                }

#line 893
                float3 a_5 = float3((&kernelContext_23)->emitters_0[e_1], (&kernelContext_23)->emitters_0[e_1 + 1U], (&kernelContext_23)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_23)->emitters_0[e_1 + 3U], (&kernelContext_23)->emitters_0[e_1 + 4U], (&kernelContext_23)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_23)->emitters_0[e_1 + 6U], (&kernelContext_23)->emitters_0[e_1 + 7U], (&kernelContext_23)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_23)->emitters_0[e_1 + 9U], (&kernelContext_23)->emitters_0[e_1 + 10U], (&kernelContext_23)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_23)->emitters_0[e_1 + 12U];
                float _S209 = max((&kernelContext_23)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_2;
                float _S210 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S210);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_5, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 908
                    _S152 = cosl_1 > 9.9999997473787516e-06f;

#line 908
                }
                else
                {

#line 908
                    _S152 = false;

#line 908
                }

#line 908
                if(_S152)
                {

#line 908
                    bool _S211 = occluded_0(_S177, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_23);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 911
                    thread Surface_0 _S212 = surf_0;

#line 911
                    Lobes_0 _S213 = evalLobes_0(&_S212, woL_1, wiL_3, &kernelContext_23);

#line 911
                    float3 _S214 = float3((area_0 * cosl_1 / (_S210 * _S209) * _S208)) ;


                    float3 cd_2 = _S213.diffuse_0 * le_0 * _S214;
                    float3 cs_2 = _S213.specular_0 * le_0 * _S214;
                    if(!_S211)
                    {

                        float3 specular_6 = specular_3 + cs_2;

#line 919
                        wi_1 = directDiffuse_2 + cd_2;

#line 919
                        liRad_0 = specular_6;

#line 916
                    }
                    else
                    {

#line 916
                        wi_1 = directDiffuse_2;

#line 916
                        liRad_0 = specular_3;

#line 916
                    }

#line 921
                    if(writeLighting_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        float visTotal_5 = visTotal_2 + vv_1;
                        if(_S211)
                        {

#line 925
                            eta_2 = 0.0f;

#line 925
                        }
                        else
                        {

#line 925
                            eta_2 = vv_1;

#line 925
                        }

#line 925
                        float visLit_6 = visLit_3 + eta_2;

#line 925
                        float3 _S215 = float3(cosi_2) ;
                        float3 _S216 = cd_2 / _S215;

#line 926
                        float3 _S217 = cs_2 / _S215;

#line 926
                        if(_S211)
                        {

#line 926
                            dist_0 = 0.0f;

#line 926
                        }
                        else
                        {

#line 926
                            dist_0 = 1.0f;

#line 926
                        }

#line 926
                        if(_S211)
                        {

#line 926
                            visLit_1 = 0.0f;

#line 926
                        }
                        else
                        {

#line 926
                            visLit_1 = cosi_2;

#line 926
                        }

#line 926
                        accumSlot_0(&slots_2, 3U, _S216, _S217, wi_4, dist_0, visLit_1);

#line 926
                        dist_0 = visTotal_5;

#line 926
                        visLit_1 = visLit_6;

#line 921
                    }
                    else
                    {

#line 921
                        dist_0 = visTotal_2;

#line 921
                        visLit_1 = visLit_3;

#line 921
                    }

#line 908
                }
                else
                {

#line 908
                    wi_1 = directDiffuse_2;

#line 908
                    liRad_0 = specular_3;

#line 908
                    dist_0 = visTotal_2;

#line 908
                    visLit_1 = visLit_3;

#line 908
                }

#line 908
                directDiffuse_2 = wi_1;

#line 908
                specular_3 = liRad_0;

#line 908
                visTotal_2 = dist_0;

#line 908
                visLit_3 = visLit_1;

#line 884
                lo_2 = lo_2 + 1U;

#line 884
            }

#line 826
        }

#line 823
    }

#line 823
    float _S218 = pf_0(46U, &kernelContext_23);

#line 935
    if(_S218 > 0.0f)
    {

#line 935
        if(hasEnv_0)
        {

#line 935
            _S152 = true;

#line 935
        }
        else
        {

#line 935
            _S152 = any(sky_0 > (float3(0.0f) ));

#line 935
        }

#line 935
    }
    else
    {

#line 935
        _S152 = false;

#line 935
    }

#line 935
    if(_S152)
    {

        if(hasEnv_0)
        {

#line 938
            float3 _S219 = envRadiance_0(n_5, &kernelContext_23);

#line 938
            float3 _S220 = float3(0.5f)  * _S219;

#line 938
            float3 _S221 = envRadiance_0(normalize(n_5 + T_0), &kernelContext_23);

#line 938
            float3 _S222 = float3(0.25f) ;

#line 938
            float3 _S223 = _S220 + _S222 * _S221;

#line 938
            float3 _S224 = envRadiance_0(normalize(n_5 + B_0), &kernelContext_23);

#line 938
            wi_1 = _S223 + _S222 * _S224;

#line 938
        }
        else
        {

#line 938
            wi_1 = sky_0;

#line 938
        }

        float3 reflDir_0 = reflect(- wo_0, n_5);
        if(hasEnv_0)
        {

#line 941
            float3 _S225 = envRadiance_0(reflDir_0, &kernelContext_23);

#line 941
            liRad_0 = _S225;

#line 941
        }
        else
        {

#line 941
            liRad_0 = sky_0;

#line 941
        }

#line 941
        float3 _S226 = float3(_S218) ;

#line 946
        float3 specular_7 = specular_3 + _S226 * (schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_1) ), _S171) * float3((1.0f - rough_0 * 0.64999997615814209f)) ) * liRad_0;

#line 946
        wi_1 = _S226 * float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * wi_1;

#line 946
        specular_3 = specular_7;

#line 935
    }
    else
    {

#line 935
        wi_1 = _S169;

#line 935
    }

#line 949
    float3 total_0 = directDiffuse_2 + wi_1 + specular_3 + emission_2;
    uint _S227 = 3U * pixel_2;

#line 950
    *((&kernelContext_23)->beautyOut_0+_S227) = total_0.x;
    uint _S228 = _S227 + 1U;

#line 951
    *((&kernelContext_23)->beautyOut_0+_S228) = total_0.y;
    uint _S229 = _S227 + 2U;

#line 952
    *((&kernelContext_23)->beautyOut_0+_S229) = total_0.z;

    if(writeLighting_0)
    {

#line 954
        thread array<SlotAccum_0, int(4)> _S230 = slots_2;

#line 954
        writeLightingFull_0(pixel_2, directDiffuse_2, wi_1, specular_3, emission_2, visLit_3, visTotal_2, &_S230, &kernelContext_23);

#line 954
    }



    *((&kernelContext_23)->normalsOut_0+_S227) = n_4.x;
    *((&kernelContext_23)->normalsOut_0+_S228) = n_4.y;
    *((&kernelContext_23)->normalsOut_0+_S229) = n_4.z;
    uint _S231 = 4U * pixel_2;

#line 961
    *((&kernelContext_23)->albedoDepth_0+_S231) = albedo_2.x;
    *((&kernelContext_23)->albedoDepth_0+(_S231 + 1U)) = albedo_2.y;
    *((&kernelContext_23)->albedoDepth_0+(_S231 + 2U)) = albedo_2.z;
    *((&kernelContext_23)->albedoDepth_0+(_S231 + 3U)) = depth_0;
    *((&kernelContext_23)->objectIds_0+pixel_2) = _S119 + 1U;
    *((&kernelContext_23)->materialIds_0+pixel_2) = matIdx_0 + 1U;
    *((&kernelContext_23)->coverage_0+pixel_2) = 1.0f;
    uint _S232 = 2U * pixel_2;

#line 968
    *((&kernelContext_23)->motionOut_0+_S232) = motion_0.x;
    *((&kernelContext_23)->motionOut_0+(_S232 + 1U)) = motion_0.y;
    *((&kernelContext_23)->uvSdfOut_0+_S227) = uv_1.x;
    *((&kernelContext_23)->uvSdfOut_0+_S228) = uv_1.y;
    *((&kernelContext_23)->uvSdfOut_0+_S229) = faceSdf_0;
    *((&kernelContext_23)->tangentOut_0+_S227) = strandTangent_0.x;
    *((&kernelContext_23)->tangentOut_0+_S228) = strandTangent_0.y;
    *((&kernelContext_23)->tangentOut_0+_S229) = strandTangent_0.z;
    return;
}

