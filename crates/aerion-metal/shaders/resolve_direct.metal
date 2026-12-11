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
    texture2d<float, access::read_write> texDirectOut_0;
    texture2d<float, access::read_write> texIndirectOut_0;
    texture2d<float, access::read_write> texSpecOut_0;
    texture2d<float, access::read_write> texEmissiveOut_0;
    float device* lightingOut_0;
    texture2d<float, access::read_write> texGuideOut_0;
    texture2d<uint, access::read_write> texIdsOut_0;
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


#line 60
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 60
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 106
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 108
    float _S2 = pf_0(17U, kernelContext_1);

#line 108
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 109
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 111
    uint r_0 = 0U;
    for(;;)
    {

#line 112
        if(r_0 < 3U)
        {
        }
        else
        {

#line 112
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 114
        uint _S5 = r_0;

#line 114
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 115
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 115
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 115
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 115
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 112
        r_0 = r_0 + 1U;

#line 112
    }

#line 117
    return normalize(worldDir_0);
}


#line 139
float2 projectPrevDir_0(float3 worldDir_1, float w_1, float h_1, float aspect_1, float2 curPx_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 141
    uint r_1 = 0U;
    for(;;)
    {

#line 142
        if(r_1 < 3U)
        {
        }
        else
        {

#line 142
            break;
        }
        uint o_1 = 33U + 4U * r_1;

#line 144
        uint _S11 = r_1;

#line 144
        float _S12 = pf_0(o_1, kernelContext_2);
        float _S13 = _S12 * worldDir_1.x;

#line 145
        float _S14 = pf_0(o_1 + 1U, kernelContext_2);

#line 145
        float _S15 = _S13 + _S14 * worldDir_1.y;

#line 145
        float _S16 = pf_0(o_1 + 2U, kernelContext_2);

#line 145
        pc_0[_S11] = _S15 + _S16 * worldDir_1.z;

#line 142
        r_1 = r_1 + 1U;

#line 142
    }

#line 147
    if((pc_0.z) >= -9.99999997475242708e-07f)
    {

#line 148
        return float2(0.0f, 0.0f);
    }

#line 148
    float _S17 = pf_0(13U, kernelContext_2);


    float v_0 = pc_0.y / - pc_0.z;
    float _S18 = pc_0.x / - pc_0.z / (aspect_1 * _S17);

#line 152
    float _S19 = pf_0(19U, kernelContext_2);

#line 152
    float ndcX_0 = _S18 - _S19;
    float _S20 = v_0 / _S17;

#line 153
    float _S21 = pf_0(20U, kernelContext_2);

    return float2(0.5f * (ndcX_0 + 1.0f) * w_1, 0.5f * (1.0f - (_S20 - _S21)) * h_1) - curPx_0;
}


#line 205
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_3)
{
    uint o_2 = 3U * (j_0 * kernelContext_3->params_0[7U] + i_1);
    return float3(kernelContext_3->envPixels_0[o_2], kernelContext_3->envPixels_0[o_2 + 1U], kernelContext_3->envPixels_0[o_2 + 2U]);
}

float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_4)
{
    uint w_2 = kernelContext_4->params_0[7U];
    uint h_2 = kernelContext_4->params_0[8U];

#line 214
    float3 _S22 = envTexel_0(min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U), min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2)), h_2 - 1U), kernelContext_4);

#line 219
    return _S22;
}


#line 454
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 456
    uint i_2 = 0U;
    for(;;)
    {

#line 457
        if(i_2 < 12U)
        {
        }
        else
        {

#line 457
            break;
        }

#line 458
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 457
        i_2 = i_2 + 1U;

#line 457
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 461
    i_2 = 15U;
    for(;;)
    {

#line 462
        if(i_2 < 65U)
        {
        }
        else
        {

#line 462
            break;
        }

#line 463
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 462
        i_2 = i_2 + 1U;

#line 462
    }

    return;
}


#line 63
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_6)
{

#line 63
    uint _S23 = 3U * v_1;

#line 63
    return float3(kernelContext_6->positions_0[_S23], kernelContext_6->positions_0[_S23 + 1U], kernelContext_6->positions_0[_S23 + 2U]);
}


float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_7)
{
    thread float3 r_2;

#line 69
    uint row_0 = 0U;
    for(;;)
    {

#line 70
        if(row_0 < 3U)
        {
        }
        else
        {

#line 70
            break;
        }
        uint o_3 = base_0 + 4U * row_0;
        r_2[row_0] = (as_type<float>((kernelContext_7->instances_0[o_3]))) * p_0.x + (as_type<float>((kernelContext_7->instances_0[o_3 + 1U]))) * p_0.y + (as_type<float>((kernelContext_7->instances_0[o_3 + 2U]))) * p_0.z + (as_type<float>((kernelContext_7->instances_0[o_3 + 3U])));

#line 70
        row_0 = row_0 + 1U;

#line 70
    }

#line 78
    return r_2;
}


#line 158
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

#line 182
    float b1_0;

#line 182
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S25 / sum_0;

#line 186
        b1_0 = _S24 / sum_0;

#line 186
        b2_0 = b2_1;

#line 183
    }
    else
    {

#line 183
        b1_0 = _S24;

#line 183
        b2_0 = _S25;

#line 183
    }

#line 188
    return float2(b1_0, b2_0);
}


#line 65
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 65
    uint _S26 = 3U * v_3;

#line 65
    return float3(kernelContext_8->vnormals_0[_S26], kernelContext_8->vnormals_0[_S26 + 1U], kernelContext_8->vnormals_0[_S26 + 2U]);
}


#line 96
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_9)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 101
    float s_1;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 102
        s_1 = -1.0f;

#line 102
    }
    else
    {

#line 102
        s_1 = 1.0f;

#line 102
    }
    return float3(s_1)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 64
float3 prevVertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_10)
{

#line 64
    uint _S27 = 3U * v_4;

#line 64
    return float3(kernelContext_10->prevPositions_0[_S27], kernelContext_10->prevPositions_0[_S27 + 1U], kernelContext_10->prevPositions_0[_S27 + 2U]);
}


#line 81
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_11)
{
    uint _S28 = instIdx_0 * 12U;
    thread float3 r_3;

#line 84
    uint row_1 = 0U;
    for(;;)
    {

#line 85
        if(row_1 < 3U)
        {
        }
        else
        {

#line 85
            break;
        }
        uint o_4 = _S28 + 4U * row_1;
        r_3[row_1] = kernelContext_11->prevInstances_0[o_4] * p_1.x + kernelContext_11->prevInstances_0[o_4 + 1U] * p_1.y + kernelContext_11->prevInstances_0[o_4 + 2U] * p_1.z + kernelContext_11->prevInstances_0[o_4 + 3U];

#line 85
        row_1 = row_1 + 1U;

#line 85
    }

#line 93
    return r_3;
}


#line 120
float2 projectPrevPoint_0(float3 pPrevWorld_0, float w_3, float h_4, float aspect_2, float2 curPx_1, KernelContext_0 thread* kernelContext_12)
{
    thread float3 pc_1;

#line 122
    uint r_4 = 0U;
    for(;;)
    {

#line 123
        if(r_4 < 3U)
        {
        }
        else
        {

#line 123
            break;
        }
        uint o_5 = 33U + 4U * r_4;

#line 125
        uint _S29 = r_4;

#line 125
        float _S30 = pf_0(o_5, kernelContext_12);
        float _S31 = _S30 * pPrevWorld_0.x;

#line 126
        float _S32 = pf_0(o_5 + 1U, kernelContext_12);

#line 126
        float _S33 = _S31 + _S32 * pPrevWorld_0.y;

#line 126
        float _S34 = pf_0(o_5 + 2U, kernelContext_12);

#line 126
        float _S35 = _S33 + _S34 * pPrevWorld_0.z;

#line 126
        float _S36 = pf_0(o_5 + 3U, kernelContext_12);

#line 126
        pc_1[_S29] = _S35 + _S36;

#line 123
        r_4 = r_4 + 1U;

#line 123
    }

#line 128
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 129
        return float2(0.0f, 0.0f);
    }

#line 129
    float _S37 = pf_0(13U, kernelContext_12);


    float v_5 = pc_1.y / - pc_1.z;
    float _S38 = pc_1.x / - pc_1.z / (aspect_2 * _S37);

#line 133
    float _S39 = pf_0(19U, kernelContext_12);

#line 133
    float ndcX_1 = _S38 - _S39;
    float _S40 = v_5 / _S37;

#line 134
    float _S41 = pf_0(20U, kernelContext_12);

    return float2(0.5f * (ndcX_1 + 1.0f) * w_3, 0.5f * (1.0f - (_S40 - _S41)) * h_4) - curPx_1;
}


#line 274
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S42 = n_1.z;

#line 276
    float s_2;

#line 276
    if(_S42 >= 0.0f)
    {

#line 276
        s_2 = 1.0f;

#line 276
    }
    else
    {

#line 276
        s_2 = -1.0f;

#line 276
    }
    float a_1 = -1.0f / (s_2 + _S42);
    float _S43 = n_1.x;

#line 278
    float _S44 = n_1.y;

#line 278
    float k_0 = _S43 * _S44 * a_1;
    *t_2 = float3(1.0f + s_2 * _S43 * _S43 * a_1, s_2 * k_0, - s_2 * _S43);
    *b_1 = float3(k_0, s_2 + _S44 * _S44 * a_1, - _S44);
    return;
}


#line 263
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 267
        return 1.0f;
    }

#line 268
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S45 = eta_0 * cost_0;

#line 269
    float rs_0 = (cosi_0 - _S45) / (cosi_0 + _S45);
    float _S46 = eta_0 * cosi_0;

#line 270
    float rp_0 = (_S46 - cost_0) / (_S46 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 191
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_13)
{

#line 191
    return (as_type<float>((kernelContext_13->lights_0[kernelContext_13->params_0[5U] * 16U + i_3])));
}


#line 297
float sheenAlbedo_0(float cosO_0, float r_5, KernelContext_0 thread* kernelContext_14)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_5, 0.0f, 1.0f) * 15.0f;
    uint _S47 = min(uint(x_0), 14U);
    uint _S48 = min(uint(y_0), 14U);
    float fx_0 = x_0 - float(_S47);
    float fy_0 = y_0 - float(_S48);
    uint o_6 = 1024U + _S48 * 16U + _S47;

#line 305
    float _S49 = albedoAt_0(o_6, kernelContext_14);

#line 305
    float _S50 = albedoAt_0(o_6 + 1U, kernelContext_14);
    float a_2 = mix(_S49, _S50, fx_0);
    uint _S51 = o_6 + 16U;

#line 307
    float _S52 = albedoAt_0(_S51, kernelContext_14);

#line 307
    float _S53 = albedoAt_0(_S51 + 1U, kernelContext_14);
    return mix(a_2, mix(_S52, _S53, fx_0), fy_0);
}


#line 192
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_15)
{

#line 192
    return kernelContext_15->lights_0[kernelContext_15->params_0[5U] * 16U + 5888U + 2U * inst_0];
}


#line 194
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_16)
{
    uint n_2 = kernelContext_16->lights_0[po_0];
    if(n_2 == 0U)
    {

#line 198
        return 1.0f;
    }

#line 199
    float x_1 = clamp(acos(clamp(- d_1.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_2 - 1U);
    uint _S54 = min(uint(x_1), n_2 - 2U);

    return mix((as_type<float>((kernelContext_16->lights_0[po_0 + 1U + _S54]))), (as_type<float>((kernelContext_16->lights_0[po_0 + 2U + _S54]))), x_1 - float(_S54));
}


#line 375
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_17)
{
    uint _S55 = instIdx_1 * 16U;

#line 377
    uint mi_0 = kernelContext_17->instances_0[_S55 + 2U] * 24U;
    float op_0 = kernelContext_17->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_17->materials_0[mi_0 + 23U]);

#line 379
    bool _S56;
    if(tex_0 > 0U)
    {

#line 380
        _S56 = op_0 > 0.0f;

#line 380
    }
    else
    {

#line 380
        _S56 = false;

#line 380
    }

#line 380
    float op_1;

#line 380
    if(_S56)
    {
        uint tri_0 = kernelContext_17->instances_0[_S55 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_17->instances_0[_S55];



        uint _S57 = 2U * (kernelContext_17->indices_0[tri_0] + vo_0);

#line 387
        float2 uv0_0 = float2(kernelContext_17->uvs_0[_S57], kernelContext_17->uvs_0[_S57 + 1U]);
        uint _S58 = 2U * (kernelContext_17->indices_0[tri_0 + 1U] + vo_0);
        uint _S59 = 2U * (kernelContext_17->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_17->uvs_0[_S58], kernelContext_17->uvs_0[_S58 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_17->uvs_0[_S59], kernelContext_17->uvs_0[_S59 + 1U]) - uv0_0);

#line 390
        op_1 = op_0 * (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 380
    }
    else
    {

#line 380
        op_1 = op_0;

#line 380
    }

#line 395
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


#line 398 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_7, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_18)
{
    bool _S60 = kernelContext_18->params_0[9U] == 0U;

#line 400
    uint layer_0 = 0U;

#line 400
    float3 _S61 = o_7;

#line 400
    float _S62 = tmax_0;

#line 400
    float trans_0 = 1.0f;

    for(;;)
    {

#line 402
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 402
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

#line 411
            bool _S63 = ((&q_1)->next());

#line 411
            if(_S63)
            {
            }
            else
            {

#line 411
                break;
            }

#line 411
        }
        uint _S64 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 412
        if(_S64 != 1U)
        {

#line 413
            return trans_0;
        }

#line 414
        if(_S60)
        {

#line 415
            return 0.0f;
        }

#line 416
        uint _S65 = ((&q_1)->get_committed_instance_id());

#line 416
        uint _S66 = ((&q_1)->get_committed_primitive_id());

#line 416
        float2 _S67 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 416
        float _S68 = opacityAt_0(_S65, _S66, _S67, kernelContext_18);
        float trans_1 = trans_0 * (1.0f - clamp(_S68, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 419
            return 0.0f;
        }

#line 420
        float _S69 = ((&q_1)->get_committed_distance());

#line 420
        float adv_0 = _S69 + 9.9999997473787516e-05f;
        float3 _S70 = _S61 + d_2 * float3(adv_0) ;
        float _S71 = _S62 - adv_0;
        if(_S71 <= 0.0f)
        {

#line 424
            return trans_1;
        }

#line 402
        layer_0 = layer_0 + 1U;

#line 402
        _S61 = _S70;

#line 402
        _S62 = _S71;

#line 402
        trans_0 = trans_1;

#line 402
    }

#line 426
    return 0.0f;
}


#line 249
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_3 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_3 * d_3);
}


#line 242
float G1_0(float cosT_0, float alpha_1)
{
    float a2_1 = alpha_1 * alpha_1;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 256
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 283
float ggxAlbedo_0(float cosO_1, float alpha_2, KernelContext_0 thread* kernelContext_19)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_2), 0.0f, 1.0f) * 31.0f;
    uint _S72 = min(uint(x_2), 30U);
    uint _S73 = min(uint(y_1), 30U);
    float fx_1 = x_2 - float(_S72);
    float fy_1 = y_1 - float(_S73);
    uint o_8 = _S73 * 32U + _S72;

#line 291
    float _S74 = albedoAt_0(o_8, kernelContext_19);

#line 291
    float _S75 = albedoAt_0(o_8 + 1U, kernelContext_19);
    float a_3 = mix(_S74, _S75, fx_1);
    uint _S76 = o_8 + 32U;

#line 293
    float _S77 = albedoAt_0(_S76, kernelContext_19);

#line 293
    float _S78 = albedoAt_0(_S76 + 1U, kernelContext_19);
    return mix(a_3, mix(_S77, _S78, fx_1), fy_1);
}


#line 320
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


#line 343
float3 multiscatterFactor_0(const Surface_0 thread* s_3, float cosO_2, KernelContext_0 thread* kernelContext_20)
{
    if(kernelContext_20->params_0[10U] == 0U)
    {

#line 346
        return float3(1.0f) ;
    }

#line 346
    float _S79 = ggxAlbedo_0(cosO_2, s_3->alpha_3, kernelContext_20);
    float _S80 = max(_S79, 0.10000000149011612f);
    return float3(1.0f)  + s_3->albedo_0 * float3(((1.0f - _S80) / _S80)) ;
}


#line 311
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{
    float invA_0 = 1.0f / alpha_4;



    return (2.0f + invA_0) * pow(max(1.0f - hz_1 * hz_1, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 337
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 351
Lobes_0 evalLobes_0(const Surface_0 thread* s_4, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_21)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S81 = max(dot(woL_0, hh_0), 0.0f);
    float _S82 = hh_0.z;

#line 355
    float _S83 = woL_0.z;

#line 355
    float _S84 = wiL_0.z;

#line 355
    float _S85 = 4.0f * _S83;

#line 355
    float core_0 = D_0(_S82, s_4->alpha_3) * G1_0(_S83, s_4->alpha_3) * G1_0(_S84, s_4->alpha_3) / _S85;

#line 355
    float _S86 = s_4->transmission_0;

    thread Lobes_0 l_0;

#line 357
    float _S87 = s_4->metallic_0;

#line 357
    float3 _S88 = s_4->albedo_0;
    float3 _S89 = float3(s_4->metallic_0)  * schlick_0(s_4->albedo_0, _S81);

#line 358
    float3 _S90 = multiscatterFactor_0(s_4, _S83, kernelContext_21);
    float _S91 = 1.0f - _S87;

#line 359
    float _S92 = 1.0f - _S86;

#line 358
    (&l_0)->specular_0 = _S89 * _S90 * float3(core_0)  + float3((_S91 * (_S86 * fresnelDielectric_0(_S81, s_4->eta_1) + _S92 * fresnelDielectric_0(_S81, s_4->ior_0)) * core_0)) ;

    (&l_0)->diffuse_0 = float3((_S91 * _S92 * (1.0f - s_4->fSel_0)))  * _S88 * float3((_S84 / 3.1415927410125732f)) ;

#line 360
    float _S93 = s_4->sheenP_0;
    if((s_4->sheenP_0) > 0.0f)
    {

#line 361
        float3 _S94 = float3((1.0f - _S93)) ;

        (&l_0)->specular_0 = _S94 * (&l_0)->specular_0 + s_4->sheenColor_0 * float3(sheenCore_0(_S83, _S84, _S82, s_4->sheenAlpha_0)) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S94;

#line 361
    }

#line 361
    float _S95 = s_4->coat_0;

#line 366
    if((s_4->coat_0) > 0.0f)
    {

#line 366
        float3 _S96 = float3((1.0f - s_4->coatP_0)) ;


        (&l_0)->specular_0 = _S96 * (&l_0)->specular_0 + float3((_S95 * fresnelDielectric_0(_S81, 1.5f) * (D_0(_S82, s_4->coatAlpha_0) * G1_0(_S83, s_4->coatAlpha_0) * G1_0(_S84, s_4->coatAlpha_0) / _S85))) ;
        (&l_0)->diffuse_0 = (&l_0)->diffuse_0 * _S96;

#line 366
    }

#line 372
    return l_0;
}


#line 61
float lum_0(float3 c_1)
{

#line 61
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 429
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

#line 439
    bool _S97;

    if(any(isnan(u_3)))
    {

#line 441
        _S97 = true;

#line 441
    }
    else
    {

#line 441
        _S97 = any(isinf(u_3));

#line 441
    }

#line 441
    if(_S97)
    {

#line 441
        _S97 = true;

#line 441
    }
    else
    {

#line 441
        _S97 = any(isnan(s_6));

#line 441
    }

#line 441
    if(_S97)
    {

#line 441
        _S97 = true;

#line 441
    }
    else
    {

#line 441
        _S97 = any(isinf(s_6));

#line 441
    }

#line 441
    if(_S97)
    {

#line 442
        return;
    }

#line 443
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


#line 230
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


#line 222
uint sampleAlias_0(float device* table_0, uint base_2, uint n_3, float u_4)
{
    float x_3 = u_4 * float(n_3);
    uint _S99 = min(uint(x_3), n_3 - 1U);

    uint _S100 = base_2 + 2U * _S99;

#line 227
    uint _S101;

#line 227
    if((x_3 - float(_S99)) < table_0[_S100])
    {

#line 227
        _S101 = _S99;

#line 227
    }
    else
    {

#line 227
        _S101 = (as_type<uint>((table_0[_S100 + 1U])));

#line 227
    }

#line 227
    return _S101;
}


#line 466
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, KernelContext_0 thread* kernelContext_22)
{

#line 476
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

#line 493
    uint slot_1 = 0U;
    for(;;)
    {

#line 494
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 494
            break;
        }
        uint o_9 = lo_1 + 17U + 12U * slot_1;

#line 496
        uint _S102 = slot_1;

#line 496
        float3 _S103 = (&(*slots_1)[_S102])->u_2;
        *(kernelContext_22->lightingOut_0+o_9) = (&(*slots_1)[_S102])->u_2.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 1U)) = _S103.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 2U)) = _S103.z;
        *(kernelContext_22->lightingOut_0+(o_9 + 3U)) = (&(*slots_1)[_S102])->w_4;
        *(kernelContext_22->lightingOut_0+(o_9 + 4U)) = (&(*slots_1)[_S102])->wr_0;

#line 501
        float3 _S104 = (&(*slots_1)[_S102])->s_5;
        *(kernelContext_22->lightingOut_0+(o_9 + 5U)) = (&(*slots_1)[_S102])->s_5.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 6U)) = _S104.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 7U)) = _S104.z;

#line 504
        float3 _S105 = (&(*slots_1)[_S102])->wdWi_0;
        *(kernelContext_22->lightingOut_0+(o_9 + 8U)) = (&(*slots_1)[_S102])->wdWi_0.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 9U)) = _S105.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 10U)) = _S105.z;
        *(kernelContext_22->lightingOut_0+(o_9 + 11U)) = (&(*slots_1)[_S102])->wdLit_0;

#line 494
        slot_1 = slot_1 + 1U;

#line 494
    }

#line 510
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], float device* materials_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 514
    bool promotedGuide_0;

#line 514
    bool _S106;

#line 514
    bool _S107;

#line 514
    float3 directDiffuse_1;

#line 514
    float3 specular_2;

#line 514
    float3 wi_1;

#line 514
    float3 liRad_0;

#line 514
    float visTotal_1;

#line 514
    float visLit_1;

#line 514
    float dist_0;

#line 514
    thread KernelContext_0 kernelContext_23;

#line 514
    (&kernelContext_23)->params_0 = params_1;

#line 514
    (&kernelContext_23)->vbuffer_0 = vbuffer_1;

#line 514
    (&kernelContext_23)->envPixels_0 = envPixels_1;

#line 514
    (&kernelContext_23)->beautyOut_0 = beautyOut_1;

#line 514
    (&kernelContext_23)->texDirectOut_0 = texDirectOut_1;

#line 514
    (&kernelContext_23)->texIndirectOut_0 = texIndirectOut_1;

#line 514
    (&kernelContext_23)->texSpecOut_0 = texSpecOut_1;

#line 514
    (&kernelContext_23)->texEmissiveOut_0 = texEmissiveOut_1;

#line 514
    (&kernelContext_23)->lightingOut_0 = lightingOut_1;

#line 514
    (&kernelContext_23)->texGuideOut_0 = texGuideOut_1;

#line 514
    (&kernelContext_23)->texIdsOut_0 = texIdsOut_1;

#line 514
    (&kernelContext_23)->normalsOut_0 = normalsOut_1;

#line 514
    (&kernelContext_23)->albedoDepth_0 = albedoDepth_1;

#line 514
    (&kernelContext_23)->objectIds_0 = objectIds_1;

#line 514
    (&kernelContext_23)->materialIds_0 = materialIds_1;

#line 514
    (&kernelContext_23)->coverage_0 = coverage_1;

#line 514
    (&kernelContext_23)->motionOut_0 = motionOut_1;

#line 514
    (&kernelContext_23)->uvSdfOut_0 = uvSdfOut_1;

#line 514
    (&kernelContext_23)->tangentOut_0 = tangentOut_1;

#line 514
    (&kernelContext_23)->instances_0 = instances_1;

#line 514
    (&kernelContext_23)->indices_0 = indices_1;

#line 514
    (&kernelContext_23)->positions_0 = positions_1;

#line 514
    (&kernelContext_23)->uvs_0 = uvs_1;

#line 514
    (&kernelContext_23)->vnormals_0 = vnormals_1;

#line 514
    (&kernelContext_23)->materials_0 = materials_1;

#line 514
    (&kernelContext_23)->texHeap_0 = texHeap_1;

#line 514
    (&kernelContext_23)->prevPositions_0 = prevPositions_1;

#line 514
    (&kernelContext_23)->prevInstances_0 = prevInstances_1;

#line 514
    (&kernelContext_23)->vfaceSdf_0 = vfaceSdf_1;

#line 514
    (&kernelContext_23)->lights_0 = lights_1;

#line 514
    (&kernelContext_23)->scene_0 = scene_1;

#line 514
    (&kernelContext_23)->emitters_0 = emitters_1;

#line 514
    (&kernelContext_23)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S108 = tid_0.x;

#line 518
    bool writeLighting_0;

#line 518
    if(_S108 >= w_6)
    {

#line 518
        writeLighting_0 = true;

#line 518
    }
    else
    {

#line 518
        writeLighting_0 = (tid_0.y) >= h_5;

#line 518
    }

#line 518
    if(writeLighting_0)
    {

#line 519
        return;
    }
    uint _S109 = tid_0.y;

#line 521
    uint pixel_2 = _S109 * w_6 + _S108;
    bool skipLighting_0 = (&kernelContext_23)->params_0[47U] != 0U;
    bool _S110 = !skipLighting_0;

#line 523
    if(_S110)
    {

#line 523
        writeLighting_0 = (&kernelContext_23)->params_0[12U] != 0U;

#line 523
    }
    else
    {

#line 523
        writeLighting_0 = false;

#line 523
    }
    uint _S111 = max((&kernelContext_23)->params_0[48U], 1U);
    uint _S112 = max((&kernelContext_23)->params_0[49U], 1U);

#line 525
    float _S113 = pf_0(50U, &kernelContext_23);

#line 525
    float _S114 = pf_0(51U, &kernelContext_23);

#line 525
    float _S115 = pf_0(2U, &kernelContext_23);



    float aspect_3 = float(_S111) / float(_S112);
    bool _S116 = _S111 == w_6;

#line 530
    bool hasEnv_0;

#line 530
    if(_S116)
    {

#line 530
        hasEnv_0 = _S112 == h_5;

#line 530
    }
    else
    {

#line 530
        hasEnv_0 = false;

#line 530
    }

#line 530
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 531
        vbufCoord_0 = tid_0.xy;

#line 531
    }
    else
    {

#line 533
        uint _S117 = (_S108 * 2U + 1U) * _S111 / (2U * w_6);

#line 533
        uint _S118 = min(_S117, _S111 - 1U);
        uint _S119 = (_S109 * 2U + 1U) * _S112 / (2U * h_5);

#line 534
        vbufCoord_0 = uint2(_S118, min(_S119, _S112 - 1U));

#line 531
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S113, float(vbufCoord_0.y) + 0.5f - _S114);
    float2 pxUnjittered_0 = float2(float(_S108) + 0.5f, float(_S109) + 0.5f);

#line 536
    float _S120 = pf_0(24U, &kernelContext_23);

#line 536
    float _S121 = pf_0(28U, &kernelContext_23);

#line 536
    float _S122 = pf_0(32U, &kernelContext_23);
    float3 org_1 = float3(_S120, _S121, _S122);
    thread float3 camDir_1;

#line 538
    float3 _S123 = pixelRayDir_0(pxNativeRay_0, _S111, _S112, _S115, aspect_3, &camDir_1, &kernelContext_23);

    bool hasPrev_0 = (&kernelContext_23)->params_0[3U] != 0U;
    if((&kernelContext_23)->params_0[7U] > 0U)
    {

#line 541
        hasEnv_0 = (&kernelContext_23)->params_0[8U] > 0U;

#line 541
    }
    else
    {

#line 541
        hasEnv_0 = false;

#line 541
    }

#line 541
    float _S124 = pf_0(14U, &kernelContext_23);

#line 541
    float _S125 = pf_0(15U, &kernelContext_23);

#line 541
    float _S126 = pf_0(16U, &kernelContext_23);
    float3 sky_0 = float3(_S124, _S125, _S126);

    int3 _S127 = int3(int2(vbufCoord_0), int(0));

#line 544
    uint2 vis_0 = (((&kernelContext_23)->vbuffer_0).read(vec<uint,2>(((_S127)).xy), uint(((_S127)).z)).xy);


    uint _S128 = vis_0.x;

#line 547
    float2 motion_0;

#line 547
    float3 bg_0;

#line 547
    if(_S128 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 549
            float2 _S129 = projectPrevDir_0(_S123, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_23);

#line 549
            motion_0 = _S129;

#line 549
        }
        else
        {

#line 549
            motion_0 = float2(0.0f) ;

#line 549
        }
        if(_S110)
        {
            float3 _S130 = float3(0.0f) ;
            if((&kernelContext_23)->params_0[11U] == 0U)
            {

#line 554
                if(hasEnv_0)
                {

#line 554
                    float3 _S131 = envRadiance_0(_S123, &kernelContext_23);

#line 554
                    bg_0 = _S131;

#line 554
                }
                else
                {

#line 554
                    bg_0 = sky_0;

#line 554
                }

#line 553
            }
            else
            {

#line 553
                bg_0 = _S130;

#line 553
            }

            uint _S132 = 3U * pixel_2;

#line 555
            *((&kernelContext_23)->beautyOut_0+_S132) = bg_0.x;
            *((&kernelContext_23)->beautyOut_0+(_S132 + 1U)) = bg_0.y;
            *((&kernelContext_23)->beautyOut_0+(_S132 + 2U)) = bg_0.z;
            uint2 _S133 = tid_0.xy;

#line 558
            (&kernelContext_23)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S133);
            float4 _S134 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 559
            (&kernelContext_23)->texIndirectOut_0.write(_S134,_S133);
            (&kernelContext_23)->texSpecOut_0.write(_S134,_S133);
            (&kernelContext_23)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S133);
            if(writeLighting_0)
            {

#line 562
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_23);

#line 562
            }

#line 550
        }

#line 565
        uint2 _S135 = tid_0.xy;

#line 565
        (&kernelContext_23)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S135);
        (&kernelContext_23)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S135);
        uint _S136 = 3U * pixel_2;

#line 567
        *((&kernelContext_23)->normalsOut_0+_S136) = 0.0f;
        uint _S137 = _S136 + 1U;

#line 568
        *((&kernelContext_23)->normalsOut_0+_S137) = 0.0f;
        uint _S138 = _S136 + 2U;

#line 569
        *((&kernelContext_23)->normalsOut_0+_S138) = 0.0f;
        uint _S139 = 4U * pixel_2;

#line 570
        *((&kernelContext_23)->albedoDepth_0+_S139) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S139 + 1U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S139 + 2U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S139 + 3U)) = 0.0f;
        *((&kernelContext_23)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->coverage_0+pixel_2) = 0.0f;
        uint _S140 = 2U * pixel_2;

#line 577
        *((&kernelContext_23)->motionOut_0+_S140) = motion_0.x;
        *((&kernelContext_23)->motionOut_0+(_S140 + 1U)) = motion_0.y;
        *((&kernelContext_23)->uvSdfOut_0+_S136) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S137) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S138) = -1.0f;
        *((&kernelContext_23)->tangentOut_0+_S136) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S137) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S138) = 0.0f;
        return;
    }

#line 591
    uint inst_1 = _S128 * 16U;
    uint vo_1 = (&kernelContext_23)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_23)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_23)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 24U;

    uint i0_0 = (&kernelContext_23)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_23)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_23)->indices_0[tri_1 + 2U] + vo_1;

    uint _S141 = inst_1 + 4U;

#line 601
    float3 _S142 = vertexPos_0(i0_0, &kernelContext_23);

#line 601
    float3 _S143 = transformPoint_0(_S141, _S142, &kernelContext_23);

#line 601
    float3 _S144 = vertexPos_0(i1_0, &kernelContext_23);

#line 601
    float3 _S145 = transformPoint_0(_S141, _S144, &kernelContext_23);

#line 601
    float3 _S146 = vertexPos_0(i2_0, &kernelContext_23);

#line 601
    float3 _S147 = transformPoint_0(_S141, _S146, &kernelContext_23);


    float3 e1_1 = _S145 - _S143;
    float3 e2_1 = _S147 - _S143;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S148 = intersectTriPlane_0(org_1, _S123, _S143, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_1 = bary_2.x;
    float b2_2 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_2;

#line 613
    float3 _S149 = float3(b0_0) ;

#line 613
    float3 _S150 = float3(b1_1) ;

#line 613
    float3 _S151 = float3(b2_2) ;

    float3 p_2 = _S149 * _S143 + _S150 * _S145 + _S151 * _S147;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;


    thread float3 camDirX_0;

#line 619
    float3 _S152 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S111, _S112, _S115, aspect_3, &camDirX_0, &kernelContext_23);

#line 619
    thread float3 camDirY_0;

#line 619
    float3 _S153 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S111, _S112, _S115, aspect_3, &camDirY_0, &kernelContext_23);


    thread float tX_0;
    thread float2 baryX_0;
    bool okX_0 = intersectTriPlane_0(org_1, _S152, _S143, e1_1, e2_1, &tX_0, &baryX_0);

#line 622
    thread float tY_0;
    thread float2 baryY_0;

    bool okY_0 = intersectTriPlane_0(org_1, _S153, _S143, e1_1, e2_1, &tY_0, &baryY_0);

    uint _S154 = 2U * i0_0;

#line 627
    float2 uv0_1 = float2((&kernelContext_23)->uvs_0[_S154], (&kernelContext_23)->uvs_0[_S154 + 1U]);
    uint _S155 = 2U * i1_0;
    uint _S156 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_23)->uvs_0[_S155], (&kernelContext_23)->uvs_0[_S155 + 1U]) - uv0_1;
    float2 d2_0 = float2((&kernelContext_23)->uvs_0[_S156], (&kernelContext_23)->uvs_0[_S156 + 1U]) - uv0_1;
    float2 uv_1 = uv0_1 + float2(b1_1)  * d1_0 + float2(b2_2)  * d2_0;

#line 632
    float2 dUVdx_0;
    if(okX_0)
    {

#line 633
        dUVdx_0 = uv0_1 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_1;

#line 633
    }
    else
    {

#line 633
        dUVdx_0 = float2(0.0f) ;

#line 633
    }

#line 633
    float2 dUVdy_0;
    if(okY_0)
    {

#line 634
        dUVdy_0 = uv0_1 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_1;

#line 634
    }
    else
    {

#line 634
        dUVdy_0 = float2(0.0f) ;

#line 634
    }


    float lx_0 = length(dUVdx_0);
    if(lx_0 > 0.5f)
    {

#line 638
        dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 638
    }
    float ly_0 = length(dUVdy_0);
    if(ly_0 > 0.5f)
    {

#line 640
        dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 640
    }


    float3 ng_0 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_0, _S123)) <= 0.0f;
    if(outside_0)
    {

#line 645
        bg_0 = ng_0;

#line 645
    }
    else
    {

#line 645
        bg_0 = - ng_0;

#line 645
    }

#line 645
    float3 _S157 = vertexNormal_0(i0_0, &kernelContext_23);

    float3 _S158 = _S149 * _S157;

#line 647
    float3 _S159 = vertexNormal_0(i1_0, &kernelContext_23);

#line 647
    float3 _S160 = _S158 + _S150 * _S159;

#line 647
    float3 _S161 = vertexNormal_0(i2_0, &kernelContext_23);

#line 647
    float3 nsObj_0 = _S160 + _S151 * _S161;

#line 647
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 648
        float3 _S162 = transformNormal_0(_S141, nsObj_0, &kernelContext_23);

        float3 ns_1 = normalize(_S162);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 651
            ns_0 = - ns_1;

#line 651
        }
        else
        {

#line 651
            ns_0 = ns_1;

#line 651
        }

#line 648
    }
    else
    {

#line 648
        ns_0 = ng_0;

#line 648
    }

#line 648
    float3 n_4;

#line 654
    if(outside_0)
    {

#line 654
        n_4 = ns_0;

#line 654
    }
    else
    {

#line 654
        n_4 = - ns_0;

#line 654
    }



    float3 albedo_1 = float3((&kernelContext_23)->materials_0[mi_1], (&kernelContext_23)->materials_0[mi_1 + 1U], (&kernelContext_23)->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint((&kernelContext_23)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_23)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 13U]);
    float2 _S163 = float2(1.0f) ;
    float3 _S164 = float3(1.0f) ;

#line 664
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 665
        albedo_2 = albedo_1 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 665
    }
    else
    {

#line 665
        albedo_2 = albedo_1;

#line 665
    }

#line 665
    float2 texRM_0;

#line 671
    if(texMR_0 > 0U)
    {

#line 671
        texRM_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 671
    }
    else
    {

#line 671
        texRM_0 = _S163;

#line 671
    }

#line 671
    float3 texEmission_0;

#line 677
    if(texEm_0 > 0U)
    {

#line 677
        texEmission_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 677
    }
    else
    {

#line 677
        texEmission_0 = _S164;

#line 677
    }

#line 677
    bool fullGbuf_0;

#line 677
    float3 n_5;

#line 683
    if(texNm_0 > 0U)
    {
        float _S165 = d1_0.x;

#line 685
        float _S166 = d2_0.y;

#line 685
        float _S167 = d2_0.x;

#line 685
        float _S168 = d1_0.y;

#line 685
        float det_0 = _S165 * _S166 - _S167 * _S168;

#line 685
        float3 _S169 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S166)  - e2_1 * float3(_S168) ) / _S169;
        float3 dPdv_0 = (e2_1 * float3(_S165)  - e1_1 * float3(_S167) ) / _S169;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 689
            fullGbuf_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 689
        }
        else
        {

#line 689
            fullGbuf_0 = false;

#line 689
        }

#line 689
        if(fullGbuf_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 693
                n_5 = - bt_0;

#line 693
            }
            else
            {

#line 693
                n_5 = bt_0;

#line 693
            }



            float3 nt_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S170 = mi_1 + 14U;

#line 698
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_23)->materials_0[_S170]))  * tg_1 + float3((nt_0.y * (&kernelContext_23)->materials_0[_S170]))  * n_5 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 699
                n_4 = ns_2;

#line 699
            }
            else
            {

#line 699
                n_4 = - ns_2;

#line 699
            }

#line 689
        }

#line 683
    }

#line 704
    float primOp_0 = (&kernelContext_23)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_23)->materials_0[mi_1 + 23U]);
    if(texOp_0 > 0U)
    {

#line 706
        fullGbuf_0 = primOp_0 > 0.0f;

#line 706
    }
    else
    {

#line 706
        fullGbuf_0 = false;

#line 706
    }

#line 706
    float primOp_1;

#line 706
    if(fullGbuf_0)
    {

#line 706
        primOp_1 = primOp_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 706
    }
    else
    {

#line 706
        primOp_1 = primOp_0;

#line 706
    }

#line 712
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S123;
    float woN_0 = dot(n_4, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 716
        n_5 = normalize(n_4 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 716
    }
    else
    {

#line 716
        n_5 = n_4;

#line 716
    }



    float2 _S171 = float2(0.0f) ;
    if(hasPrev_0)
    {

#line 721
        float3 _S172 = prevVertexPos_0(i0_0, &kernelContext_23);

        float3 _S173 = _S149 * _S172;

#line 723
        float3 _S174 = prevVertexPos_0(i1_0, &kernelContext_23);

#line 723
        float3 _S175 = _S173 + _S150 * _S174;

#line 723
        float3 _S176 = prevVertexPos_0(i2_0, &kernelContext_23);

#line 723
        float3 _S177 = prevTransformPoint_0(_S128, _S175 + _S151 * _S176, &kernelContext_23);

#line 723
        float2 _S178 = projectPrevPoint_0(_S177, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_23);

#line 723
        motion_0 = _S178;

#line 721
    }
    else
    {

#line 721
        motion_0 = _S171;

#line 721
    }

#line 730
    float s0_0 = (&kernelContext_23)->vfaceSdf_0[i0_0];
    float s1_0 = (&kernelContext_23)->vfaceSdf_0[i1_0];
    float s2_1 = (&kernelContext_23)->vfaceSdf_0[i2_0];
    if(s0_0 >= 0.0f)
    {

#line 733
        fullGbuf_0 = s1_0 >= 0.0f;

#line 733
    }
    else
    {

#line 733
        fullGbuf_0 = false;

#line 733
    }

#line 733
    if(fullGbuf_0)
    {

#line 733
        fullGbuf_0 = s2_1 >= 0.0f;

#line 733
    }
    else
    {

#line 733
        fullGbuf_0 = false;

#line 733
    }

#line 733
    float faceSdf_0;

#line 733
    if(fullGbuf_0)
    {

#line 733
        faceSdf_0 = b0_0 * s0_0 + b1_1 * s1_0 + b2_2 * s2_1;

#line 733
    }
    else
    {

#line 733
        faceSdf_0 = -1.0f;

#line 733
    }


    float _S179 = d1_0.x;

#line 736
    float _S180 = d2_0.x;

#line 736
    float detT_0 = _S179 * d2_0.y - d1_0.y * _S180;
    float3 _S181 = float3(0.0f) ;

#line 737
    float3 tCand_0;
    if((abs(detT_0)) > 9.999999960041972e-13f)
    {

#line 738
        tCand_0 = (float3(_S179)  * e2_1 - float3(_S180)  * e1_1) / float3(detT_0) ;

#line 738
    }
    else
    {

#line 738
        tCand_0 = _S181;

#line 738
    }

    float3 tCand_1 = tCand_0 - n_4 * float3(dot(tCand_0, n_4)) ;

#line 740
    float3 directDiffuse_2;
    if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
    {
        if((abs(n_4.y)) < 0.89999997615814209f)
        {

#line 743
            directDiffuse_2 = float3(0.0f, 1.0f, 0.0f);

#line 743
        }
        else
        {

#line 743
            directDiffuse_2 = float3(1.0f, 0.0f, 0.0f);

#line 743
        }

#line 743
        tCand_0 = directDiffuse_2 - n_4 * float3(dot(directDiffuse_2, n_4)) ;

#line 741
    }
    else
    {

#line 741
        tCand_0 = tCand_1;

#line 741
    }

#line 746
    float3 strandTangent_0 = normalize(tCand_0);

#line 751
    if(_S116)
    {

#line 751
        fullGbuf_0 = _S112 == h_5;

#line 751
    }
    else
    {

#line 751
        fullGbuf_0 = false;

#line 751
    }
    uint _S182 = 4U * pixel_2;

#line 752
    *((&kernelContext_23)->albedoDepth_0+_S182) = albedo_2.x;
    uint _S183 = _S182 + 1U;

#line 753
    *((&kernelContext_23)->albedoDepth_0+_S183) = albedo_2.y;
    uint _S184 = _S182 + 2U;

#line 754
    *((&kernelContext_23)->albedoDepth_0+_S184) = albedo_2.z;
    uint _S185 = _S182 + 3U;

#line 755
    *((&kernelContext_23)->albedoDepth_0+_S185) = depth_0;
    uint _S186 = 2U * pixel_2;

#line 756
    *((&kernelContext_23)->motionOut_0+_S186) = motion_0.x;
    *((&kernelContext_23)->motionOut_0+(_S186 + 1U)) = motion_0.y;
    uint2 _S187 = tid_0.xy;

#line 758
    (&kernelContext_23)->texGuideOut_0.write(float4(n_4, depth_0),_S187);
    uint _S188 = _S128 + 1U;

#line 759
    uint _S189 = matIdx_0 + 1U;

#line 759
    (&kernelContext_23)->texIdsOut_0.write(uint4(_S188, _S189, int(0), int(0)),_S187);
    if(fullGbuf_0)
    {
        uint _S190 = 3U * pixel_2;

#line 762
        *((&kernelContext_23)->normalsOut_0+_S190) = n_4.x;
        uint _S191 = _S190 + 1U;

#line 763
        *((&kernelContext_23)->normalsOut_0+_S191) = n_4.y;
        uint _S192 = _S190 + 2U;

#line 764
        *((&kernelContext_23)->normalsOut_0+_S192) = n_4.z;
        *((&kernelContext_23)->objectIds_0+pixel_2) = _S188;
        *((&kernelContext_23)->materialIds_0+pixel_2) = _S189;
        *((&kernelContext_23)->coverage_0+pixel_2) = 1.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S190) = uv_1.x;
        *((&kernelContext_23)->uvSdfOut_0+_S191) = uv_1.y;
        *((&kernelContext_23)->uvSdfOut_0+_S192) = faceSdf_0;
        *((&kernelContext_23)->tangentOut_0+_S190) = strandTangent_0.x;
        *((&kernelContext_23)->tangentOut_0+_S191) = strandTangent_0.y;
        *((&kernelContext_23)->tangentOut_0+_S192) = strandTangent_0.z;

#line 760
    }

#line 776
    if(skipLighting_0)
    {

#line 777
        return;
    }

    float3 emission_2 = float3((&kernelContext_23)->materials_0[mi_1 + 3U], (&kernelContext_23)->materials_0[mi_1 + 4U], (&kernelContext_23)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_1 = (&kernelContext_23)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_0 = (&kernelContext_23)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_23)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_23)->materials_0[mi_1 + 9U];
    float _S193 = max(rough_0 * rough_0, 0.0010000000474974513f);

#line 785
    float eta_2;
    if(outside_0)
    {

#line 786
        eta_2 = ior_1;

#line 786
    }
    else
    {

#line 786
        eta_2 = 1.0f / ior_1;

#line 786
    }

    thread float3 T_0;

#line 788
    thread float3 B_0;
    basis_0(n_5, &T_0, &B_0);
    float _S194 = max(dot(wo_0, n_5), 9.9999997473787516e-05f);

#line 790
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S194);
    float fSel_1 = fresnelDielectric_0(_S194, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_1;
    (&surf_0)->alpha_3 = _S193;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 801
        primOp_1 = (&kernelContext_23)->materials_0[mi_1 + 15U];

#line 801
    }
    else
    {

#line 801
        primOp_1 = 0.0f;

#line 801
    }

#line 801
    (&surf_0)->coat_0 = primOp_1;
    uint _S195 = mi_1 + 16U;

#line 802
    (&surf_0)->coatAlpha_0 = max((&kernelContext_23)->materials_0[_S195] * (&kernelContext_23)->materials_0[_S195], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S194, 1.5f);
    if(outside_0)
    {

#line 804
        ns_0 = float3((&kernelContext_23)->materials_0[mi_1 + 18U], (&kernelContext_23)->materials_0[mi_1 + 19U], (&kernelContext_23)->materials_0[mi_1 + 20U]);

#line 804
    }
    else
    {

#line 804
        ns_0 = _S181;

#line 804
    }

#line 804
    (&surf_0)->sheenColor_0 = ns_0;
    float _S196 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S197 = max((&kernelContext_23)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S197 * _S197;
    if(_S196 > 0.0f)
    {

#line 808
        float _S198 = sheenAlbedo_0(_S194, _S197, &kernelContext_23);

#line 808
        primOp_1 = _S196 * _S198;

#line 808
    }
    else
    {

#line 808
        primOp_1 = 0.0f;

#line 808
    }

#line 808
    (&surf_0)->sheenP_0 = primOp_1;

#line 815
    thread array<SlotAccum_0, int(4)> slots_2;

#line 815
    uint k_1 = 0U;
    for(;;)
    {

#line 816
        if(k_1 < 4U)
        {
        }
        else
        {

#line 816
            break;
        }

#line 816
        uint _S199 = k_1;

        (&slots_2[_S199])->u_2 = _S181;
        (&slots_2[_S199])->w_4 = 0.0f;
        (&slots_2[_S199])->wr_0 = 0.0f;
        (&slots_2[_S199])->s_5 = _S181;
        (&slots_2[_S199])->wdWi_0 = _S181;
        (&slots_2[_S199])->wdLit_0 = 0.0f;

#line 816
        k_1 = k_1 + 1U;

#line 816
    }

#line 816
    float3 _S200 = float3(9.9999997473787516e-05f) ;

#line 825
    float3 _S201 = p_2 + bg_0 * _S200;

#line 825
    uint _S202 = recvMask_0(_S128, &kernelContext_23);



    uint _S203 = (&kernelContext_23)->params_0[5U];

#line 829
    uint li_0 = 0U;

#line 829
    directDiffuse_2 = _S181;

#line 829
    float3 specular_3 = _S181;

#line 829
    float visTotal_2 = 0.0f;

#line 829
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 830
        if(li_0 < _S203)
        {
        }
        else
        {

#line 830
            break;
        }
        uint o_10 = li_0 * 16U;
        uint kind_0 = (&kernelContext_23)->lights_0[o_10];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 835
            promotedGuide_0 = !writeLighting_0;

#line 835
        }
        else
        {

#line 835
            promotedGuide_0 = false;

#line 835
        }

#line 835
        if(promotedGuide_0)
        {

#line 836
            li_0 = li_0 + 1U;

#line 830
            continue;
        }

#line 837
        if(((&kernelContext_23)->lights_0[o_10 + 14U] & _S202) == 0U)
        {

#line 838
            li_0 = li_0 + 1U;

#line 830
            continue;
        }

#line 840
        float3 col_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 7U]))));



        if(kind_0 == 1U)
        {

#line 845
            _S106 = true;

#line 845
        }
        else
        {

#line 845
            _S106 = virt_0;

#line 845
        }

#line 845
        if(_S106)
        {

#line 845
            wi_1 = - normalize(vec_0);

#line 845
            dist_0 = 1.00000001504746622e+30f;

#line 845
            liRad_0 = col_0;

#line 845
        }
        else
        {

#line 853
            float3 toL_0 = vec_0 - p_2;
            float _S204 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S204);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S204) ;
            uint _S205 = o_10 + 15U;

#line 858
            if((&kernelContext_23)->lights_0[_S205] != 0U)
            {

#line 858
                float _S206 = iesFactor_0((&kernelContext_23)->lights_0[_S205] - 1U, - wi_2, &kernelContext_23);

#line 858
                liRad_0 = liRad_1 * float3(_S206) ;

#line 858
            }
            else
            {

#line 858
                liRad_0 = liRad_1;

#line 858
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 12U]))));

#line 863
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 860
            }
            else
            {

#line 860
                wi_1 = liRad_0;

#line 860
            }

#line 844
            float3 _S207 = wi_1;

#line 844
            wi_1 = wi_2;

#line 844
            dist_0 = dist_1;

#line 844
            liRad_0 = _S207;
        }

#line 867
        float c_2 = dot(n_5, wi_1);
        if(c_2 > 0.0f)
        {

#line 868
            float _S208 = shadowTransmittance_0(_S201, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_23);


            float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 871
            thread Surface_0 _S209 = surf_0;

#line 871
            Lobes_0 _S210 = evalLobes_0(&_S209, woL_1, wiL_1, &kernelContext_23);

            float3 cd_0 = _S210.diffuse_0 * liRad_0;
            float3 cs_0 = _S210.specular_0 * liRad_0;
            if(_S208 > 0.0f)
            {

#line 875
                _S107 = !virt_0;

#line 875
            }
            else
            {

#line 875
                _S107 = false;

#line 875
            }

#line 875
            if(_S107)
            {

#line 875
                float3 _S211 = float3(_S208) ;


                float3 specular_4 = specular_3 + cs_0 * _S211;

#line 878
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S211;

#line 878
                specular_2 = specular_4;

#line 875
            }
            else
            {

#line 875
                directDiffuse_1 = directDiffuse_2;

#line 875
                specular_2 = specular_3;

#line 875
            }

#line 880
            if(writeLighting_0)
            {
                if(virt_0)
                {

#line 882
                    visTotal_1 = 0.0f;

#line 882
                }
                else
                {

#line 882
                    visTotal_1 = lum_0(cd_0 + cs_0);

#line 882
                }
                float visTotal_3 = visTotal_2 + visTotal_1;
                float visLit_3 = visLit_2 + _S208 * visTotal_1;

#line 884
                float3 _S212 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_23)->lights_0[o_10 + 13U], cd_0 / _S212, cs_0 / _S212, wi_1, _S208, _S208 * c_2);

#line 885
                visTotal_1 = visTotal_3;

#line 885
                visLit_1 = visLit_3;

#line 880
            }
            else
            {

#line 880
                visTotal_1 = visTotal_2;

#line 880
                visLit_1 = visLit_2;

#line 880
            }

#line 868
        }
        else
        {

#line 868
            directDiffuse_1 = directDiffuse_2;

#line 868
            specular_2 = specular_3;

#line 868
            visTotal_1 = visTotal_2;

#line 868
            visLit_1 = visLit_2;

#line 868
        }

#line 868
        directDiffuse_2 = directDiffuse_1;

#line 868
        specular_3 = specular_2;

#line 868
        visTotal_2 = visTotal_1;

#line 868
        visLit_2 = visLit_1;

#line 830
        li_0 = li_0 + 1U;

#line 830
    }

#line 891
    uint emitterCount_0 = (&kernelContext_23)->params_0[6U];

#line 891
    float3 emission_3;

#line 891
    float3 lNout_0;

#line 891
    float opL_0;

#line 891
    float lEta_0;

#line 891
    uint layer_1;
    if(emitterCount_0 > 0U)
    {
        uint _S213 = pixel_2 * 1973U + (&kernelContext_23)->params_0[4U] * 9277U + 26699U;
        if(emitterCount_0 <= 8U)
        {

#line 895
            promotedGuide_0 = emitterCount_0 <= (max((&kernelContext_23)->params_0[45U], 1U));

#line 895
        }
        else
        {

#line 895
            promotedGuide_0 = false;

#line 895
        }

#line 895
        if(promotedGuide_0)
        {

            uint _S214 = (&kernelContext_23)->params_0[45U] / emitterCount_0;

#line 898
            uint _S215 = max(_S214, 1U);
            float _S216 = 1.0f / float(_S215);

#line 899
            layer_1 = 0U;
            for(;;)
            {

#line 900
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 900
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_0 + 14U]))) & _S202) == 0U)
                {

#line 904
                    layer_1 = layer_1 + 1U;

#line 900
                    continue;
                }



                float3 a_4 = float3((&kernelContext_23)->emitters_0[e_0], (&kernelContext_23)->emitters_0[e_0 + 1U], (&kernelContext_23)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_23)->emitters_0[e_0 + 3U], (&kernelContext_23)->emitters_0[e_0 + 4U], (&kernelContext_23)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_23)->emitters_0[e_0 + 6U], (&kernelContext_23)->emitters_0[e_0 + 7U], (&kernelContext_23)->emitters_0[e_0 + 8U]);
                float3 _S217 = float3((&kernelContext_23)->emitters_0[e_0 + 9U], (&kernelContext_23)->emitters_0[e_0 + 10U], (&kernelContext_23)->emitters_0[e_0 + 11U]);
                float _S218 = (&kernelContext_23)->emitters_0[e_0 + 12U];
                float3 _S219 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 910
                uint s_7 = 0U;

#line 910
                directDiffuse_1 = directDiffuse_2;

#line 910
                specular_2 = specular_3;

#line 910
                visTotal_1 = visTotal_2;

#line 910
                visLit_1 = visLit_2;

                for(;;)
                {

#line 912
                    if(s_7 < _S215)
                    {
                    }
                    else
                    {

#line 912
                        break;
                    }

                    float u2_0 = hash01_0(_S213 + layer_1 * 67U + s_7 * 257U);
                    float su_0 = sqrt(hash01_0(_S213 + layer_1 * 31U + s_7 * 131U));

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_2;
                    float _S220 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S220);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_5, wi_3);
                    float cosl_0 = abs(dot(_S219, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 924
                        promotedGuide_0 = cosl_0 > 9.9999997473787516e-06f;

#line 924
                    }
                    else
                    {

#line 924
                        promotedGuide_0 = false;

#line 924
                    }

#line 924
                    if(promotedGuide_0)
                    {

#line 924
                        float _S221 = shadowTransmittance_0(_S201, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_23);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 927
                        thread Surface_0 _S222 = surf_0;

#line 927
                        Lobes_0 _S223 = evalLobes_0(&_S222, woL_1, wiL_2, &kernelContext_23);

#line 927
                        float3 _S224 = float3((_S218 * cosl_0 / _S220 * _S216)) ;


                        float3 cd_1 = _S223.diffuse_0 * _S217 * _S224;
                        float3 cs_1 = _S223.specular_0 * _S217 * _S224;
                        if(_S221 > 0.0f)
                        {

#line 932
                            float3 _S225 = float3(_S221) ;


                            float3 specular_5 = specular_2 + cs_1 * _S225;

#line 935
                            emission_3 = directDiffuse_1 + cd_1 * _S225;

#line 935
                            lNout_0 = specular_5;

#line 932
                        }
                        else
                        {

#line 932
                            emission_3 = directDiffuse_1;

#line 932
                            lNout_0 = specular_2;

#line 932
                        }

#line 937
                        if(writeLighting_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_1);
                            float visTotal_4 = visTotal_1 + vv_0;
                            float visLit_4 = visLit_1 + _S221 * vv_0;

#line 941
                            float3 _S226 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S226, cs_1 / _S226, wi_3, _S221, _S221 * cosi_1);

#line 942
                            opL_0 = visTotal_4;

#line 942
                            lEta_0 = visLit_4;

#line 937
                        }
                        else
                        {

#line 937
                            opL_0 = visTotal_1;

#line 937
                            lEta_0 = visLit_1;

#line 937
                        }

#line 937
                        directDiffuse_1 = emission_3;

#line 937
                        specular_2 = lNout_0;

#line 937
                        visTotal_1 = opL_0;

#line 937
                        visLit_1 = lEta_0;

#line 924
                    }

#line 912
                    s_7 = s_7 + 1U;

#line 912
                }

#line 912
                directDiffuse_2 = directDiffuse_1;

#line 912
                specular_3 = specular_2;

#line 912
                visTotal_2 = visTotal_1;

#line 912
                visLit_2 = visLit_1;

#line 900
                layer_1 = layer_1 + 1U;

#line 900
            }

#line 895
        }
        else
        {

#line 951
            uint _S227 = max((&kernelContext_23)->params_0[45U], 1U);
            float _S228 = 1.0f / float(_S227);

#line 952
            layer_1 = 0U;
            for(;;)
            {

#line 953
                if(layer_1 < _S227)
                {
                }
                else
                {

#line 953
                    break;
                }

                float u1_0 = hash01_0(_S213 + layer_1 * 193U + 17U);
                float u2_1 = hash01_0(_S213 + layer_1 * 389U + 53U);

                uint e_1 = sampleAlias_0((&kernelContext_23)->emitCdf_0, 0U, emitterCount_0, hash01_0(_S213 + layer_1 * 97U)) * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_1 + 14U]))) & _S202) == 0U)
                {

#line 961
                    layer_1 = layer_1 + 1U;

#line 953
                    continue;
                }

#line 962
                float3 a_5 = float3((&kernelContext_23)->emitters_0[e_1], (&kernelContext_23)->emitters_0[e_1 + 1U], (&kernelContext_23)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_23)->emitters_0[e_1 + 3U], (&kernelContext_23)->emitters_0[e_1 + 4U], (&kernelContext_23)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_23)->emitters_0[e_1 + 6U], (&kernelContext_23)->emitters_0[e_1 + 7U], (&kernelContext_23)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_23)->emitters_0[e_1 + 9U], (&kernelContext_23)->emitters_0[e_1 + 10U], (&kernelContext_23)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_23)->emitters_0[e_1 + 12U];
                float _S229 = max((&kernelContext_23)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_2;
                float _S230 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S230);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_5, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 977
                    promotedGuide_0 = cosl_1 > 9.9999997473787516e-06f;

#line 977
                }
                else
                {

#line 977
                    promotedGuide_0 = false;

#line 977
                }

#line 977
                if(promotedGuide_0)
                {

#line 977
                    float _S231 = shadowTransmittance_0(_S201, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_23);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 980
                    thread Surface_0 _S232 = surf_0;

#line 980
                    Lobes_0 _S233 = evalLobes_0(&_S232, woL_1, wiL_3, &kernelContext_23);

#line 980
                    float3 _S234 = float3((area_0 * cosl_1 / (_S230 * _S229) * _S228)) ;


                    float3 cd_2 = _S233.diffuse_0 * le_0 * _S234;
                    float3 cs_2 = _S233.specular_0 * le_0 * _S234;
                    if(_S231 > 0.0f)
                    {

#line 985
                        float3 _S235 = float3(_S231) ;


                        float3 specular_6 = specular_3 + cs_2 * _S235;

#line 988
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S235;

#line 988
                        specular_2 = specular_6;

#line 985
                    }
                    else
                    {

#line 985
                        directDiffuse_1 = directDiffuse_2;

#line 985
                        specular_2 = specular_3;

#line 985
                    }

#line 990
                    if(writeLighting_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S231 * vv_1;

#line 994
                        float3 _S236 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S236, cs_2 / _S236, wi_4, _S231, _S231 * cosi_2);

#line 995
                        visTotal_1 = visTotal_5;

#line 995
                        visLit_1 = visLit_5;

#line 990
                    }
                    else
                    {

#line 990
                        visTotal_1 = visTotal_2;

#line 990
                        visLit_1 = visLit_2;

#line 990
                    }

#line 977
                }
                else
                {

#line 977
                    directDiffuse_1 = directDiffuse_2;

#line 977
                    specular_2 = specular_3;

#line 977
                    visTotal_1 = visTotal_2;

#line 977
                    visLit_1 = visLit_2;

#line 977
                }

#line 977
                directDiffuse_2 = directDiffuse_1;

#line 977
                specular_3 = specular_2;

#line 977
                visTotal_2 = visTotal_1;

#line 977
                visLit_2 = visLit_1;

#line 953
                layer_1 = layer_1 + 1U;

#line 953
            }

#line 895
        }

#line 892
    }

#line 892
    float _S237 = pf_0(46U, &kernelContext_23);

#line 1004
    bool _S238 = _S237 > 0.0f;

#line 1004
    if(_S238)
    {

#line 1004
        if(hasEnv_0)
        {

#line 1004
            promotedGuide_0 = true;

#line 1004
        }
        else
        {

#line 1004
            promotedGuide_0 = any(sky_0 > (float3(0.0f) ));

#line 1004
        }

#line 1004
    }
    else
    {

#line 1004
        promotedGuide_0 = false;

#line 1004
    }

#line 1004
    if(promotedGuide_0)
    {

        if(hasEnv_0)
        {

#line 1007
            float3 _S239 = envRadiance_0(n_5, &kernelContext_23);

#line 1007
            float3 _S240 = float3(0.5f)  * _S239;

#line 1007
            float3 _S241 = envRadiance_0(normalize(n_5 + T_0), &kernelContext_23);

#line 1007
            float3 _S242 = float3(0.25f) ;

#line 1007
            float3 _S243 = _S240 + _S242 * _S241;

#line 1007
            float3 _S244 = envRadiance_0(normalize(n_5 + B_0), &kernelContext_23);

#line 1007
            directDiffuse_1 = _S243 + _S242 * _S244;

#line 1007
        }
        else
        {

#line 1007
            directDiffuse_1 = sky_0;

#line 1007
        }

        float3 reflDir_0 = reflect(- wo_0, n_5);
        if(hasEnv_0)
        {

#line 1010
            float3 _S245 = envRadiance_0(reflDir_0, &kernelContext_23);

#line 1010
            specular_2 = _S245;

#line 1010
        }
        else
        {

#line 1010
            specular_2 = sky_0;

#line 1010
        }

#line 1010
        float3 _S246 = float3(_S237) ;

#line 1015
        float3 specular_7 = specular_3 + _S246 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_1) ), _S194) * float3((1.0f - rough_0 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S181, _S164) * specular_2;

#line 1015
        directDiffuse_1 = _S246 * float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1015
        specular_3 = specular_7;

#line 1004
    }
    else
    {

#line 1004
        directDiffuse_1 = _S181;

#line 1004
    }

#line 1020
    if(primOp_2 < 0.99500000476837158f)
    {

#line 1020
        float3 _S247 = float3(primOp_2) ;

        float3 directDiffuse_3 = directDiffuse_2 * _S247;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S247;
        float3 specular_8 = specular_3 * _S247;
        float3 emission_4 = emission_2 * _S247;
        float _S248 = 1.0f - primOp_2;


        bool _S249 = primOp_2 >= 0.44999998807907104f;

#line 1029
        specular_2 = p_2 + _S123 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;

#line 1029
        promotedGuide_0 = _S249;

#line 1029
        layer_1 = 0U;

#line 1029
        visTotal_1 = _S248;

#line 1029
        emission_3 = emission_4;

#line 1029
        visLit_1 = hitT_0;

#line 1029
        directDiffuse_2 = directDiffuse_3;

#line 1029
        directDiffuse_1 = indirectDiffuse_1;

#line 1029
        specular_3 = specular_8;

        for(;;)
        {

#line 1031
            if(layer_1 < 4U)
            {

#line 1031
                _S106 = visTotal_1 > 0.019999999552965164f;

#line 1031
            }
            else
            {

#line 1031
                _S106 = false;

#line 1031
            }

#line 1031
            if(_S106)
            {
            }
            else
            {

#line 1031
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = specular_2;
            (&cRay_0)->Direction_0 = _S123;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_23)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1040
                bool _S250 = ((&cq_0)->next());

#line 1040
                if(_S250)
                {
                }
                else
                {

#line 1040
                    break;
                }

#line 1040
            }
            uint _S251 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1041
            if(_S251 != 1U)
            {
                if((&kernelContext_23)->params_0[11U] == 0U)
                {

#line 1044
                    if(hasEnv_0)
                    {

#line 1044
                        float3 _S252 = envRadiance_0(_S123, &kernelContext_23);

#line 1044
                        bg_0 = _S252;

#line 1044
                    }
                    else
                    {

#line 1044
                        bg_0 = sky_0;

#line 1044
                    }

#line 1044
                    emission_3 = emission_3 + float3(visTotal_1)  * bg_0;

#line 1043
                }

                if(!promotedGuide_0)
                {
                    (&kernelContext_23)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S187);
                    (&kernelContext_23)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S187);

#line 1045
                }

#line 1050
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visLit_1 + stepT_0;
            float3 lP_0 = specular_2 + _S123 * float3(stepT_0) ;
            float3 _S253 = lP_0 + _S123 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

            uint lInst_0 = lInstIdx_0 * 16U;
            uint lVo_0 = (&kernelContext_23)->instances_0[lInst_0];
            uint lTri_0 = (&kernelContext_23)->instances_0[lInst_0 + 1U] + 3U * lPrim_0;
            uint lMatIdx_0 = (&kernelContext_23)->instances_0[lInst_0 + 2U];
            uint lMi_0 = lMatIdx_0 * 24U;
            uint li0_0 = (&kernelContext_23)->indices_0[lTri_0] + lVo_0;
            uint li1_0 = (&kernelContext_23)->indices_0[lTri_0 + 1U] + lVo_0;
            uint li2_0 = (&kernelContext_23)->indices_0[lTri_0 + 2U] + lVo_0;
            float lb1_0 = lBary_0.x;
            float lb2_0 = lBary_0.y;
            float lb0_0 = 1.0f - lb1_0 - lb2_0;

            uint _S254 = 2U * li0_0;

#line 1073
            float2 luv0_0 = float2((&kernelContext_23)->uvs_0[_S254], (&kernelContext_23)->uvs_0[_S254 + 1U]);
            uint _S255 = 2U * li1_0;
            uint _S256 = 2U * li2_0;
            float2 ld1_0 = float2((&kernelContext_23)->uvs_0[_S255], (&kernelContext_23)->uvs_0[_S255 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_23)->uvs_0[_S256], (&kernelContext_23)->uvs_0[_S256 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_1 = (&kernelContext_23)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1082
                _S107 = opL_1 > 0.0f;

#line 1082
            }
            else
            {

#line 1082
                _S107 = false;

#line 1082
            }

#line 1082
            if(_S107)
            {

#line 1082
                opL_0 = opL_1 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1082
            }
            else
            {

#line 1082
                opL_0 = opL_1;

#line 1082
            }

#line 1088
            float opL_2 = clamp(opL_0, 0.0f, 1.0f);
            if(opL_2 < 0.004999999888241291f)
            {

#line 1031
                uint _S257 = layer_1 + 1U;

#line 1031
                specular_2 = _S253;

#line 1031
                layer_1 = _S257;

#line 1031
                visLit_1 = curT_0;

#line 1031
                continue;
            }

#line 1092
            uint _S258 = lInst_0 + 4U;

#line 1092
            float3 _S259 = vertexPos_0(li0_0, &kernelContext_23);

#line 1092
            float3 _S260 = transformPoint_0(_S258, _S259, &kernelContext_23);

#line 1092
            float3 _S261 = vertexPos_0(li1_0, &kernelContext_23);

#line 1092
            float3 _S262 = transformPoint_0(_S258, _S261, &kernelContext_23);

#line 1092
            float3 _S263 = vertexPos_0(li2_0, &kernelContext_23);

#line 1092
            float3 _S264 = transformPoint_0(_S258, _S263, &kernelContext_23);


            float3 le1_0 = _S262 - _S260;
            float3 le2_0 = _S264 - _S260;

            thread float ltX_0;
            thread float2 lbX_0;
            bool lokX_0 = intersectTriPlane_0(org_1, _S152, _S260, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1098
            thread float ltY_0;
            thread float2 lbY_0;

            bool lokY_0 = intersectTriPlane_0(org_1, _S153, _S260, le1_0, le2_0, &ltY_0, &lbY_0);

#line 1101
            float2 ldUVdx_0;
            if(lokX_0)
            {

#line 1102
                ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1102
            }
            else
            {

#line 1102
                ldUVdx_0 = _S171;

#line 1102
            }

#line 1102
            float2 ldUVdy_0;
            if(lokY_0)
            {

#line 1103
                ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1103
            }
            else
            {

#line 1103
                ldUVdy_0 = _S171;

#line 1103
            }
            float llx_0 = length(ldUVdx_0);

#line 1104
            float2 ldUVdx_1;
            if(llx_0 > 0.5f)
            {

#line 1105
                ldUVdx_1 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1105
            }
            else
            {

#line 1105
                ldUVdx_1 = ldUVdx_0;

#line 1105
            }
            float lly_0 = length(ldUVdy_0);

#line 1106
            float2 ldUVdy_1;
            if(lly_0 > 0.5f)
            {

#line 1107
                ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1107
            }
            else
            {

#line 1107
                ldUVdy_1 = ldUVdy_0;

#line 1107
            }

            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S123)) <= 0.0f;
            if(lOut_0)
            {

#line 1111
                lNout_0 = lNg_0;

#line 1111
            }
            else
            {

#line 1111
                lNout_0 = - lNg_0;

#line 1111
            }

#line 1111
            float3 _S265 = vertexNormal_0(li0_0, &kernelContext_23);

            float3 _S266 = float3(lb0_0)  * _S265;

#line 1113
            float3 _S267 = vertexNormal_0(li1_0, &kernelContext_23);

#line 1113
            float3 _S268 = _S266 + float3(lb1_0)  * _S267;

#line 1113
            float3 _S269 = vertexNormal_0(li2_0, &kernelContext_23);

#line 1113
            float3 lNsObj_0 = _S268 + float3(lb2_0)  * _S269;

#line 1113
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1114
                float3 _S270 = transformNormal_0(_S258, lNsObj_0, &kernelContext_23);

                float3 lNs_1 = normalize(_S270);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1117
                    lNs_0 = - lNs_1;

#line 1117
                }
                else
                {

#line 1117
                    lNs_0 = lNs_1;

#line 1117
                }

#line 1114
            }
            else
            {

#line 1114
                lNs_0 = lNg_0;

#line 1114
            }

#line 1120
            if(lOut_0)
            {

#line 1120
                bg_0 = lNs_0;

#line 1120
            }
            else
            {

#line 1120
                bg_0 = - lNs_0;

#line 1120
            }

            float3 lAlb_0 = float3((&kernelContext_23)->materials_0[lMi_0], (&kernelContext_23)->materials_0[lMi_0 + 1U], (&kernelContext_23)->materials_0[lMi_0 + 2U]);
            uint lTexBase_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 13U]);

#line 1126
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1129
                lAlb_1 = lAlb_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1129
            }
            else
            {

#line 1129
                lAlb_1 = lAlb_0;

#line 1129
            }

#line 1129
            float2 lTexRM_0;

            if(lTexMR_0 > 0U)
            {

#line 1131
                lTexRM_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).yz;

#line 1131
            }
            else
            {

#line 1131
                lTexRM_0 = _S163;

#line 1131
            }

#line 1131
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1133
                lTexEmCol_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1133
            }
            else
            {

#line 1133
                lTexEmCol_0 = _S164;

#line 1133
            }

#line 1133
            bool _S271;

#line 1133
            float3 lN_0;

            if(lTexNm_0 > 0U)
            {
                float _S272 = ld1_0.x;

#line 1137
                float _S273 = ld2_0.y;

#line 1137
                float _S274 = ld2_0.x;

#line 1137
                float _S275 = ld1_0.y;

#line 1137
                float detL_0 = _S272 * _S273 - _S274 * _S275;

#line 1137
                float3 _S276 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S273)  - le2_0 * float3(_S275) ) / _S276;
                float3 dPdvL_0 = (le2_0 * float3(_S272)  - le1_0 * float3(_S274) ) / _S276;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1141
                    _S271 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1141
                }
                else
                {

#line 1141
                    _S271 = false;

#line 1141
                }

#line 1141
                if(_S271)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1145
                        lN_0 = - btL_0;

#line 1145
                    }
                    else
                    {

#line 1145
                        lN_0 = btL_0;

#line 1145
                    }

                    float3 ntL_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S277 = lMi_0 + 14U;

#line 1148
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_23)->materials_0[_S277]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_23)->materials_0[_S277]))  * lN_0 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1149
                        ns_0 = lNs_2;

#line 1149
                    }
                    else
                    {

#line 1149
                        ns_0 = - lNs_2;

#line 1149
                    }

#line 1149
                    lN_0 = ns_0;

#line 1141
                }
                else
                {

#line 1141
                    lN_0 = bg_0;

#line 1141
                }

#line 1135
            }
            else
            {

#line 1135
                lN_0 = bg_0;

#line 1135
            }

#line 1152
            float lWoN_0 = dot(lN_0, wo_0);

#line 1152
            float3 lN_1;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1153
                lN_1 = normalize(lN_0 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1153
            }
            else
            {

#line 1153
                lN_1 = lN_0;

#line 1153
            }


            thread float3 lT_0;

#line 1156
            thread float3 lB_0;
            basis_0(lN_1, &lT_0, &lB_0);
            float _S278 = max(dot(wo_0, lN_1), 9.9999997473787516e-05f);

#line 1158
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S278);
            float lMetal_0 = (&kernelContext_23)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_23)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_23)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_23)->materials_0[lMi_0 + 9U];
            if(lOut_0)
            {

#line 1163
                lEta_0 = lIor_0;

#line 1163
            }
            else
            {

#line 1163
                lEta_0 = 1.0f / lIor_0;

#line 1163
            }
            float lFSel_0 = fresnelDielectric_0(_S278, lEta_0);

            thread Surface_0 lSurf_0;
            (&lSurf_0)->albedo_0 = lAlb_1;
            (&lSurf_0)->metallic_0 = lMetal_0;
            (&lSurf_0)->alpha_3 = max(lRough_0 * lRough_0, 0.0010000000474974513f);
            (&lSurf_0)->transmission_0 = lTrans_0;
            (&lSurf_0)->ior_0 = lIor_0;
            (&lSurf_0)->eta_1 = lEta_0;
            (&lSurf_0)->fSel_0 = lFSel_0;
            if(lOut_0)
            {

#line 1174
                primOp_1 = (&kernelContext_23)->materials_0[lMi_0 + 15U];

#line 1174
            }
            else
            {

#line 1174
                primOp_1 = 0.0f;

#line 1174
            }

#line 1174
            (&lSurf_0)->coat_0 = primOp_1;
            uint _S279 = lMi_0 + 16U;

#line 1175
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_23)->materials_0[_S279] * (&kernelContext_23)->materials_0[_S279], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S278, 1.5f);
            if(lOut_0)
            {

#line 1177
                ns_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 18U], (&kernelContext_23)->materials_0[lMi_0 + 19U], (&kernelContext_23)->materials_0[lMi_0 + 20U]);

#line 1177
            }
            else
            {

#line 1177
                ns_0 = _S181;

#line 1177
            }

#line 1177
            (&lSurf_0)->sheenColor_0 = ns_0;
            float _S280 = max(ns_0.x, max(ns_0.y, ns_0.z));
            float _S281 = max((&kernelContext_23)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S281 * _S281;
            if(_S280 > 0.0f)
            {

#line 1181
                float _S282 = sheenAlbedo_0(_S278, _S281, &kernelContext_23);

#line 1181
                faceSdf_0 = _S280 * _S282;

#line 1181
            }
            else
            {

#line 1181
                faceSdf_0 = 0.0f;

#line 1181
            }

#line 1181
            (&lSurf_0)->sheenP_0 = faceSdf_0;

#line 1186
            float3 lEmit_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 3U], (&kernelContext_23)->materials_0[lMi_0 + 4U], (&kernelContext_23)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S283 = lP_0 + lNout_0 * _S200;

#line 1187
            uint _S284 = recvMask_0(lInstIdx_0, &kernelContext_23);

#line 1187
            li_0 = 0U;

#line 1187
            float3 lDirect_0 = _S181;

#line 1187
            float3 lSpec_0 = _S181;


            for(;;)
            {

#line 1190
                if(li_0 < _S203)
                {
                }
                else
                {

#line 1190
                    break;
                }
                uint o_11 = li_0 * 16U;
                uint kind_1 = (&kernelContext_23)->lights_0[o_11];
                if(kind_1 == 3U)
                {

#line 1194
                    _S271 = true;

#line 1194
                }
                else
                {

#line 1194
                    _S271 = ((&kernelContext_23)->lights_0[o_11 + 14U] & _S284) == 0U;

#line 1194
                }

#line 1194
                float3 lDirect_1;

#line 1194
                float3 lSpec_1;

#line 1194
                if(_S271)
                {

#line 1194
                    lDirect_1 = lDirect_0;

#line 1194
                    lSpec_1 = lSpec_0;
                    li_0 = li_0 + 1U;

#line 1195
                    lDirect_0 = lDirect_1;

#line 1195
                    lSpec_0 = lSpec_1;

#line 1190
                    continue;
                }

#line 1196
                float3 col_1 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1201
                    wi_1 = - normalize(vec_1);

#line 1201
                    dist_0 = 1.00000001504746622e+30f;

#line 1201
                    liRad_0 = col_1;

#line 1201
                }
                else
                {

#line 1209
                    float3 toL_3 = vec_1 - lP_0;
                    float _S285 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S285);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S285) ;
                    uint _S286 = o_11 + 15U;

#line 1214
                    if((&kernelContext_23)->lights_0[_S286] != 0U)
                    {

#line 1214
                        float _S287 = iesFactor_0((&kernelContext_23)->lights_0[_S286] - 1U, - wi_5, &kernelContext_23);

#line 1214
                        wi_1 = liRad_2 * float3(_S287) ;

#line 1214
                    }
                    else
                    {

#line 1214
                        wi_1 = liRad_2;

#line 1214
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 8U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 9U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 11U]))) + (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 12U]))));

#line 1219
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1216
                    }
                    else
                    {

#line 1216
                        liRad_0 = wi_1;

#line 1216
                    }

#line 1216
                    wi_1 = wi_5;

#line 1216
                    dist_0 = dist_4;

#line 1201
                }

#line 1223
                float c_3 = dot(lN_1, wi_1);
                if(c_3 > 0.0f)
                {

#line 1224
                    float _S288 = shadowTransmittance_0(_S283, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_23);


                    if(_S288 > 0.0f)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1229
                        thread Surface_0 _S289 = lSurf_0;

#line 1229
                        Lobes_0 _S290 = evalLobes_0(&_S289, lWoL_0, wiL_4, &kernelContext_23);

#line 1229
                        float3 _S291 = float3(_S288) ;


                        float3 lSpec_2 = lSpec_0 + _S290.specular_0 * liRad_0 * _S291;

#line 1232
                        lDirect_1 = lDirect_0 + _S290.diffuse_0 * liRad_0 * _S291;

#line 1232
                        lSpec_1 = lSpec_2;

#line 1227
                    }
                    else
                    {

#line 1227
                        lDirect_1 = lDirect_0;

#line 1227
                        lSpec_1 = lSpec_0;

#line 1227
                    }

#line 1224
                }
                else
                {

#line 1224
                    lDirect_1 = lDirect_0;

#line 1224
                    lSpec_1 = lSpec_0;

#line 1224
                }

#line 1190
                li_0 = li_0 + 1U;

#line 1190
                lDirect_0 = lDirect_1;

#line 1190
                lSpec_0 = lSpec_1;

#line 1190
            }

#line 1236
            if(_S238)
            {

#line 1236
                if(hasEnv_0)
                {

#line 1236
                    _S271 = true;

#line 1236
                }
                else
                {

#line 1236
                    _S271 = any(sky_0 > (float3(0.0f) ));

#line 1236
                }

#line 1236
            }
            else
            {

#line 1236
                _S271 = false;

#line 1236
            }

#line 1236
            if(_S271)
            {

                if(hasEnv_0)
                {

#line 1239
                    float3 _S292 = envRadiance_0(lN_1, &kernelContext_23);

#line 1239
                    float3 _S293 = float3(0.5f)  * _S292;

#line 1239
                    float3 _S294 = envRadiance_0(normalize(lN_1 + lT_0), &kernelContext_23);

#line 1239
                    float3 _S295 = float3(0.25f) ;

#line 1239
                    float3 _S296 = _S293 + _S295 * _S294;

#line 1239
                    float3 _S297 = envRadiance_0(normalize(lN_1 + lB_0), &kernelContext_23);

#line 1239
                    wi_1 = _S296 + _S295 * _S297;

#line 1239
                }
                else
                {

#line 1239
                    wi_1 = sky_0;

#line 1239
                }

                if(hasEnv_0)
                {

#line 1241
                    float3 _S298 = envRadiance_0(reflect(- wo_0, lN_1), &kernelContext_23);

#line 1241
                    liRad_0 = _S298;

#line 1241
                }
                else
                {

#line 1241
                    liRad_0 = sky_0;

#line 1241
                }

#line 1241
                float3 _S299 = float3(_S237) ;

#line 1246
                float3 lSpec_3 = lSpec_0 + _S299 * clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S278) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S181, _S164) * liRad_0;

#line 1246
                wi_1 = _S299 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;

#line 1246
                liRad_0 = lSpec_3;

#line 1236
            }
            else
            {

#line 1236
                wi_1 = _S181;

#line 1236
                liRad_0 = lSpec_0;

#line 1236
            }

#line 1236
            float3 _S300 = float3((visTotal_1 * opL_2)) ;

#line 1250
            float3 directDiffuse_4 = directDiffuse_2 + _S300 * lDirect_0;
            float3 indirectDiffuse_2 = directDiffuse_1 + _S300 * wi_1;
            float3 specular_9 = specular_3 + _S300 * liRad_0;
            float3 emission_5 = emission_3 + _S300 * lEmit_0;
            float remain_0 = visTotal_1 * (1.0f - opL_2);

#line 1254
            bool _S301;

            if(!promotedGuide_0)
            {

#line 1256
                _S301 = opL_2 >= 0.44999998807907104f;

#line 1256
            }
            else
            {

#line 1256
                _S301 = false;

#line 1256
            }

#line 1256
            bool promotedGuide_1;

#line 1256
            if(_S301)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                *((&kernelContext_23)->albedoDepth_0+_S182) = lAlb_1.x;
                *((&kernelContext_23)->albedoDepth_0+_S183) = lAlb_1.y;
                *((&kernelContext_23)->albedoDepth_0+_S184) = lAlb_1.z;
                *((&kernelContext_23)->albedoDepth_0+_S185) = lDepth_0;
                (&kernelContext_23)->texGuideOut_0.write(float4(lN_1, lDepth_0),_S187);
                uint _S302 = lInstIdx_0 + 1U;

#line 1264
                uint _S303 = lMatIdx_0 + 1U;

#line 1264
                (&kernelContext_23)->texIdsOut_0.write(uint4(_S302, _S303, int(0), int(0)),_S187);
                if(fullGbuf_0)
                {
                    uint _S304 = 3U * pixel_2;

#line 1267
                    *((&kernelContext_23)->normalsOut_0+_S304) = lN_1.x;
                    *((&kernelContext_23)->normalsOut_0+(_S304 + 1U)) = lN_1.y;
                    *((&kernelContext_23)->normalsOut_0+(_S304 + 2U)) = lN_1.z;
                    *((&kernelContext_23)->objectIds_0+pixel_2) = _S302;
                    *((&kernelContext_23)->materialIds_0+pixel_2) = _S303;

#line 1265
                }

#line 1265
                promotedGuide_1 = true;

#line 1256
            }
            else
            {

#line 1256
                promotedGuide_1 = promotedGuide_0;

#line 1256
            }

#line 1275
            if(opL_2 >= 0.99500000476837158f)
            {

#line 1275
                directDiffuse_2 = directDiffuse_4;

#line 1275
                directDiffuse_1 = indirectDiffuse_2;

#line 1275
                specular_3 = specular_9;

#line 1275
                emission_3 = emission_5;
                break;
            }

#line 1276
            promotedGuide_0 = promotedGuide_1;

#line 1276
            visTotal_1 = remain_0;

#line 1276
            emission_3 = emission_5;

#line 1276
            directDiffuse_2 = directDiffuse_4;

#line 1276
            directDiffuse_1 = indirectDiffuse_2;

#line 1276
            specular_3 = specular_9;

#line 1031
            uint _S257 = layer_1 + 1U;

#line 1031
            specular_2 = _S253;

#line 1031
            layer_1 = _S257;

#line 1031
            visLit_1 = curT_0;

#line 1031
        }

#line 1020
    }
    else
    {

#line 1020
        emission_3 = emission_2;

#line 1020
    }

#line 1280
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S305 = 3U * pixel_2;

#line 1281
    *((&kernelContext_23)->beautyOut_0+_S305) = total_0.x;
    *((&kernelContext_23)->beautyOut_0+(_S305 + 1U)) = total_0.y;
    *((&kernelContext_23)->beautyOut_0+(_S305 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1284
        visTotal_1 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1284
    }
    else
    {

#line 1284
        visTotal_1 = 1.0f;

#line 1284
    }
    (&kernelContext_23)->texDirectOut_0.write(float4(directDiffuse_2, visTotal_1),_S187);
    (&kernelContext_23)->texIndirectOut_0.write(float4(directDiffuse_1, 0.0f),_S187);
    (&kernelContext_23)->texSpecOut_0.write(float4(specular_3, 0.0f),_S187);
    (&kernelContext_23)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S187);

    if(writeLighting_0)
    {

#line 1290
        thread array<SlotAccum_0, int(4)> _S306 = slots_2;

#line 1290
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S306, &kernelContext_23);

#line 1290
    }

    return;
}

