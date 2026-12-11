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
    uint mi_0 = kernelContext_17->instances_0[_S55 + 2U] * 32U;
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
    bool isVolWater_0;

#line 514
    bool inWater_0;

#line 514
    bool promotedGuide_0;

#line 514
    bool hasSssVol_0;

#line 514
    bool inWater_1;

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
    float cWrap_0;

#line 514
    float visLit_1;

#line 514
    float visTotal_1;

#line 514
    float dist_0;

#line 514
    bool _S108;

#line 514
    float3 lSpec_0;

#line 514
    float3 lSpec_1;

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
    uint _S109 = tid_0.x;

#line 518
    bool writeLighting_0;

#line 518
    if(_S109 >= w_6)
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
    uint _S110 = tid_0.y;

#line 521
    uint pixel_2 = _S110 * w_6 + _S109;
    bool skipLighting_0 = (&kernelContext_23)->params_0[47U] != 0U;
    bool _S111 = !skipLighting_0;

#line 523
    if(_S111)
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
    uint _S112 = max((&kernelContext_23)->params_0[48U], 1U);
    uint _S113 = max((&kernelContext_23)->params_0[49U], 1U);

#line 525
    float _S114 = pf_0(50U, &kernelContext_23);

#line 525
    float _S115 = pf_0(51U, &kernelContext_23);

#line 525
    float _S116 = pf_0(2U, &kernelContext_23);



    float aspect_3 = float(_S112) / float(_S113);
    bool _S117 = _S112 == w_6;

#line 530
    bool hasEnv_0;

#line 530
    if(_S117)
    {

#line 530
        hasEnv_0 = _S113 == h_5;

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
        uint _S118 = (_S109 * 2U + 1U) * _S112 / (2U * w_6);

#line 533
        uint _S119 = min(_S118, _S112 - 1U);
        uint _S120 = (_S110 * 2U + 1U) * _S113 / (2U * h_5);

#line 534
        vbufCoord_0 = uint2(_S119, min(_S120, _S113 - 1U));

#line 531
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S114, float(vbufCoord_0.y) + 0.5f - _S115);
    float2 pxUnjittered_0 = float2(float(_S109) + 0.5f, float(_S110) + 0.5f);

#line 536
    float _S121 = pf_0(24U, &kernelContext_23);

#line 536
    float _S122 = pf_0(28U, &kernelContext_23);

#line 536
    float _S123 = pf_0(32U, &kernelContext_23);
    float3 org_1 = float3(_S121, _S122, _S123);
    thread float3 camDir_1;

#line 538
    float3 _S124 = pixelRayDir_0(pxNativeRay_0, _S112, _S113, _S116, aspect_3, &camDir_1, &kernelContext_23);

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
    float _S125 = pf_0(14U, &kernelContext_23);

#line 541
    float _S126 = pf_0(15U, &kernelContext_23);

#line 541
    float _S127 = pf_0(16U, &kernelContext_23);
    float3 sky_0 = float3(_S125, _S126, _S127);

    int3 _S128 = int3(int2(vbufCoord_0), int(0));

#line 544
    uint2 vis_0 = (((&kernelContext_23)->vbuffer_0).read(vec<uint,2>(((_S128)).xy), uint(((_S128)).z)).xy);


    uint _S129 = vis_0.x;

#line 547
    float2 motion_0;

#line 547
    float3 bg_0;

#line 547
    if(_S129 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 549
            float2 _S130 = projectPrevDir_0(_S124, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_23);

#line 549
            motion_0 = _S130;

#line 549
        }
        else
        {

#line 549
            motion_0 = float2(0.0f) ;

#line 549
        }
        if(_S111)
        {
            float3 _S131 = float3(0.0f) ;
            if((&kernelContext_23)->params_0[11U] == 0U)
            {

#line 554
                if(hasEnv_0)
                {

#line 554
                    float3 _S132 = envRadiance_0(_S124, &kernelContext_23);

#line 554
                    bg_0 = _S132;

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
                bg_0 = _S131;

#line 553
            }

            uint _S133 = 3U * pixel_2;

#line 555
            *((&kernelContext_23)->beautyOut_0+_S133) = bg_0.x;
            *((&kernelContext_23)->beautyOut_0+(_S133 + 1U)) = bg_0.y;
            *((&kernelContext_23)->beautyOut_0+(_S133 + 2U)) = bg_0.z;
            uint2 _S134 = tid_0.xy;

#line 558
            (&kernelContext_23)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S134);
            float4 _S135 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 559
            (&kernelContext_23)->texIndirectOut_0.write(_S135,_S134);
            (&kernelContext_23)->texSpecOut_0.write(_S135,_S134);
            (&kernelContext_23)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S134);
            if(writeLighting_0)
            {

#line 562
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_23);

#line 562
            }

#line 550
        }

#line 565
        uint2 _S136 = tid_0.xy;

#line 565
        (&kernelContext_23)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S136);
        (&kernelContext_23)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S136);
        uint _S137 = 3U * pixel_2;

#line 567
        *((&kernelContext_23)->normalsOut_0+_S137) = 0.0f;
        uint _S138 = _S137 + 1U;

#line 568
        *((&kernelContext_23)->normalsOut_0+_S138) = 0.0f;
        uint _S139 = _S137 + 2U;

#line 569
        *((&kernelContext_23)->normalsOut_0+_S139) = 0.0f;
        uint _S140 = 4U * pixel_2;

#line 570
        *((&kernelContext_23)->albedoDepth_0+_S140) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S140 + 1U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S140 + 2U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S140 + 3U)) = 0.0f;
        *((&kernelContext_23)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->coverage_0+pixel_2) = 0.0f;
        uint _S141 = 2U * pixel_2;

#line 577
        *((&kernelContext_23)->motionOut_0+_S141) = motion_0.x;
        *((&kernelContext_23)->motionOut_0+(_S141 + 1U)) = motion_0.y;
        *((&kernelContext_23)->uvSdfOut_0+_S137) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S138) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S139) = -1.0f;
        *((&kernelContext_23)->tangentOut_0+_S137) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S138) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S139) = 0.0f;
        return;
    }

#line 591
    uint inst_1 = _S129 * 16U;
    uint vo_1 = (&kernelContext_23)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_23)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_23)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 32U;

    uint i0_0 = (&kernelContext_23)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_23)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_23)->indices_0[tri_1 + 2U] + vo_1;

    uint _S142 = inst_1 + 4U;

#line 601
    float3 _S143 = vertexPos_0(i0_0, &kernelContext_23);

#line 601
    float3 _S144 = transformPoint_0(_S142, _S143, &kernelContext_23);

#line 601
    float3 _S145 = vertexPos_0(i1_0, &kernelContext_23);

#line 601
    float3 _S146 = transformPoint_0(_S142, _S145, &kernelContext_23);

#line 601
    float3 _S147 = vertexPos_0(i2_0, &kernelContext_23);

#line 601
    float3 _S148 = transformPoint_0(_S142, _S147, &kernelContext_23);


    float3 e1_1 = _S146 - _S144;
    float3 e2_1 = _S148 - _S144;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S149 = intersectTriPlane_0(org_1, _S124, _S144, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_1 = bary_2.x;
    float b2_2 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_2;

#line 613
    float3 _S150 = float3(b0_0) ;

#line 613
    float3 _S151 = float3(b1_1) ;

#line 613
    float3 _S152 = float3(b2_2) ;

    float3 p_2 = _S150 * _S144 + _S151 * _S146 + _S152 * _S148;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;


    thread float3 camDirX_0;

#line 619
    float3 _S153 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S112, _S113, _S116, aspect_3, &camDirX_0, &kernelContext_23);

#line 619
    thread float3 camDirY_0;

#line 619
    float3 _S154 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S112, _S113, _S116, aspect_3, &camDirY_0, &kernelContext_23);


    thread float tX_0;
    thread float2 baryX_0;
    bool okX_0 = intersectTriPlane_0(org_1, _S153, _S144, e1_1, e2_1, &tX_0, &baryX_0);

#line 622
    thread float tY_0;
    thread float2 baryY_0;

    bool okY_0 = intersectTriPlane_0(org_1, _S154, _S144, e1_1, e2_1, &tY_0, &baryY_0);

    uint _S155 = 2U * i0_0;

#line 627
    float2 uv0_1 = float2((&kernelContext_23)->uvs_0[_S155], (&kernelContext_23)->uvs_0[_S155 + 1U]);
    uint _S156 = 2U * i1_0;
    uint _S157 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_23)->uvs_0[_S156], (&kernelContext_23)->uvs_0[_S156 + 1U]) - uv0_1;
    float2 d2_0 = float2((&kernelContext_23)->uvs_0[_S157], (&kernelContext_23)->uvs_0[_S157 + 1U]) - uv0_1;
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
    bool outside_0 = (dot(ng_0, _S124)) <= 0.0f;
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
    float3 _S158 = vertexNormal_0(i0_0, &kernelContext_23);

    float3 _S159 = _S150 * _S158;

#line 647
    float3 _S160 = vertexNormal_0(i1_0, &kernelContext_23);

#line 647
    float3 _S161 = _S159 + _S151 * _S160;

#line 647
    float3 _S162 = vertexNormal_0(i2_0, &kernelContext_23);

#line 647
    float3 nsObj_0 = _S161 + _S152 * _S162;

#line 647
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 648
        float3 _S163 = transformNormal_0(_S142, nsObj_0, &kernelContext_23);

        float3 ns_1 = normalize(_S163);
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

#line 659
    float3 albedo_1 = float3((&kernelContext_23)->materials_0[mi_1], (&kernelContext_23)->materials_0[mi_1 + 1U], (&kernelContext_23)->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint((&kernelContext_23)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_23)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 13U]);
    float2 _S164 = float2(1.0f) ;
    float3 _S165 = float3(1.0f) ;

#line 665
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 666
        albedo_2 = albedo_1 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 666
    }
    else
    {

#line 666
        albedo_2 = albedo_1;

#line 666
    }

#line 666
    float2 texRM_0;

#line 672
    if(texMR_0 > 0U)
    {

#line 672
        texRM_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 672
    }
    else
    {

#line 672
        texRM_0 = _S164;

#line 672
    }

#line 672
    float3 texEmission_0;

#line 678
    if(texEm_0 > 0U)
    {

#line 678
        texEmission_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 678
    }
    else
    {

#line 678
        texEmission_0 = _S165;

#line 678
    }

#line 678
    bool fullGbuf_0;

#line 678
    float3 gbufNormal_0;

#line 678
    float3 n_5;

#line 684
    if(texNm_0 > 0U)
    {
        float _S166 = d1_0.x;

#line 686
        float _S167 = d2_0.y;

#line 686
        float _S168 = d2_0.x;

#line 686
        float _S169 = d1_0.y;

#line 686
        float det_0 = _S166 * _S167 - _S168 * _S169;

#line 686
        float3 _S170 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S167)  - e2_1 * float3(_S169) ) / _S170;
        float3 dPdv_0 = (e2_1 * float3(_S166)  - e1_1 * float3(_S168) ) / _S170;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 690
            fullGbuf_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 690
        }
        else
        {

#line 690
            fullGbuf_0 = false;

#line 690
        }

#line 690
        if(fullGbuf_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 694
                gbufNormal_0 = - bt_0;

#line 694
            }
            else
            {

#line 694
                gbufNormal_0 = bt_0;

#line 694
            }



            float3 nt_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S171 = mi_1 + 14U;

#line 699
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_23)->materials_0[_S171]))  * tg_1 + float3((nt_0.y * (&kernelContext_23)->materials_0[_S171]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 700
                n_5 = ns_2;

#line 700
            }
            else
            {

#line 700
                n_5 = - ns_2;

#line 700
            }

#line 690
        }
        else
        {

#line 690
            n_5 = n_4;

#line 690
        }

#line 684
    }
    else
    {

#line 684
        n_5 = n_4;

#line 684
    }

#line 705
    float sss_0 = (&kernelContext_23)->materials_0[mi_1 + 24U];

#line 711
    bool _S172 = sss_0 > 0.0010000000474974513f;

#line 711
    float3 nSss_0;

#line 711
    float3 sssRadNorm_0;

#line 711
    float sssWrap_0;

#line 711
    float sssDiffMax_0;

#line 711
    if(_S172)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_23)->materials_0[mi_1 + 25U], (&kernelContext_23)->materials_0[mi_1 + 26U], (&kernelContext_23)->materials_0[mi_1 + 27U]) * rsqrt(max(_S165 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S173 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_0 * (0.18000000715255737f + _S173 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S174 = normalize(mix(n_5, n_4, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 721
            gbufNormal_0 = normalize(mix(n_5, n_4, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 721
        }
        else
        {

#line 721
            gbufNormal_0 = n_5;

#line 721
        }



        float _S175 = clamp(sss_0 * (0.2199999988079071f + 0.55000001192092896f * _S173), 0.0f, 0.55000001192092896f);
        if(_S173 > 9.9999997473787516e-06f)
        {

#line 726
            ns_0 = sssDiffLen_0 / float3(_S173) ;

#line 726
        }
        else
        {

#line 726
            ns_0 = _S165;

#line 726
        }

#line 726
        nSss_0 = _S174;

#line 726
        sssWrap_0 = _S175;

#line 726
        sssDiffMax_0 = _S173;

#line 726
        sssRadNorm_0 = ns_0;

#line 711
    }
    else
    {

#line 711
        gbufNormal_0 = n_5;

#line 711
        nSss_0 = n_5;

#line 711
        sssWrap_0 = 0.0f;

#line 711
        sssDiffMax_0 = 0.0f;

#line 711
        sssRadNorm_0 = _S165;

#line 711
    }

#line 728
    float3 volAbs_0 = float3((&kernelContext_23)->materials_0[mi_1 + 28U], (&kernelContext_23)->materials_0[mi_1 + 29U], (&kernelContext_23)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_23)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_23)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_23)->materials_0[mi_1 + 23U]);
    if(texOp_0 > 0U)
    {

#line 733
        fullGbuf_0 = primOp_0 > 0.0f;

#line 733
    }
    else
    {

#line 733
        fullGbuf_0 = false;

#line 733
    }

#line 733
    float primOp_1;

#line 733
    if(fullGbuf_0)
    {

#line 733
        primOp_1 = primOp_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 733
    }
    else
    {

#line 733
        primOp_1 = primOp_0;

#line 733
    }

#line 739
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S124;
    float woN_0 = dot(n_5, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 743
        n_5 = normalize(n_5 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 743
    }



    float2 _S176 = float2(0.0f) ;
    if(hasPrev_0)
    {

#line 748
        float3 _S177 = prevVertexPos_0(i0_0, &kernelContext_23);

        float3 _S178 = _S150 * _S177;

#line 750
        float3 _S179 = prevVertexPos_0(i1_0, &kernelContext_23);

#line 750
        float3 _S180 = _S178 + _S151 * _S179;

#line 750
        float3 _S181 = prevVertexPos_0(i2_0, &kernelContext_23);

#line 750
        float3 _S182 = prevTransformPoint_0(_S129, _S180 + _S152 * _S181, &kernelContext_23);

#line 750
        float2 _S183 = projectPrevPoint_0(_S182, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_23);

#line 750
        motion_0 = _S183;

#line 748
    }
    else
    {

#line 748
        motion_0 = _S176;

#line 748
    }

#line 757
    float s0_0 = (&kernelContext_23)->vfaceSdf_0[i0_0];
    float s1_0 = (&kernelContext_23)->vfaceSdf_0[i1_0];
    float s2_1 = (&kernelContext_23)->vfaceSdf_0[i2_0];
    if(s0_0 >= 0.0f)
    {

#line 760
        fullGbuf_0 = s1_0 >= 0.0f;

#line 760
    }
    else
    {

#line 760
        fullGbuf_0 = false;

#line 760
    }

#line 760
    if(fullGbuf_0)
    {

#line 760
        fullGbuf_0 = s2_1 >= 0.0f;

#line 760
    }
    else
    {

#line 760
        fullGbuf_0 = false;

#line 760
    }

#line 760
    float faceSdf_0;

#line 760
    if(fullGbuf_0)
    {

#line 760
        faceSdf_0 = b0_0 * s0_0 + b1_1 * s1_0 + b2_2 * s2_1;

#line 760
    }
    else
    {

#line 760
        faceSdf_0 = -1.0f;

#line 760
    }


    float _S184 = d1_0.x;

#line 763
    float _S185 = d2_0.x;

#line 763
    float detT_0 = _S184 * d2_0.y - d1_0.y * _S185;
    float3 _S186 = float3(0.0f) ;

#line 764
    float3 tCand_0;
    if((abs(detT_0)) > 9.999999960041972e-13f)
    {

#line 765
        tCand_0 = (float3(_S184)  * e2_1 - float3(_S185)  * e1_1) / float3(detT_0) ;

#line 765
    }
    else
    {

#line 765
        tCand_0 = _S186;

#line 765
    }

    float3 tCand_1 = tCand_0 - gbufNormal_0 * float3(dot(tCand_0, gbufNormal_0)) ;

#line 767
    float3 directDiffuse_2;
    if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
    {
        if((abs(gbufNormal_0.y)) < 0.89999997615814209f)
        {

#line 770
            directDiffuse_2 = float3(0.0f, 1.0f, 0.0f);

#line 770
        }
        else
        {

#line 770
            directDiffuse_2 = float3(1.0f, 0.0f, 0.0f);

#line 770
        }

#line 770
        tCand_0 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;

#line 768
    }
    else
    {

#line 768
        tCand_0 = tCand_1;

#line 768
    }

#line 773
    float3 strandTangent_0 = normalize(tCand_0);

#line 778
    if(_S117)
    {

#line 778
        fullGbuf_0 = _S113 == h_5;

#line 778
    }
    else
    {

#line 778
        fullGbuf_0 = false;

#line 778
    }
    uint _S187 = 4U * pixel_2;

#line 779
    *((&kernelContext_23)->albedoDepth_0+_S187) = albedo_2.x;
    uint _S188 = _S187 + 1U;

#line 780
    *((&kernelContext_23)->albedoDepth_0+_S188) = albedo_2.y;
    uint _S189 = _S187 + 2U;

#line 781
    *((&kernelContext_23)->albedoDepth_0+_S189) = albedo_2.z;
    uint _S190 = _S187 + 3U;

#line 782
    *((&kernelContext_23)->albedoDepth_0+_S190) = depth_0;
    uint _S191 = 2U * pixel_2;

#line 783
    *((&kernelContext_23)->motionOut_0+_S191) = motion_0.x;
    *((&kernelContext_23)->motionOut_0+(_S191 + 1U)) = motion_0.y;
    uint2 _S192 = tid_0.xy;

#line 785
    (&kernelContext_23)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S192);
    uint _S193 = _S129 + 1U;

#line 786
    uint _S194 = matIdx_0 + 1U;

#line 786
    (&kernelContext_23)->texIdsOut_0.write(uint4(_S193, _S194, int(0), int(0)),_S192);
    if(fullGbuf_0)
    {
        uint _S195 = 3U * pixel_2;

#line 789
        *((&kernelContext_23)->normalsOut_0+_S195) = gbufNormal_0.x;
        uint _S196 = _S195 + 1U;

#line 790
        *((&kernelContext_23)->normalsOut_0+_S196) = gbufNormal_0.y;
        uint _S197 = _S195 + 2U;

#line 791
        *((&kernelContext_23)->normalsOut_0+_S197) = gbufNormal_0.z;
        *((&kernelContext_23)->objectIds_0+pixel_2) = _S193;
        *((&kernelContext_23)->materialIds_0+pixel_2) = _S194;
        *((&kernelContext_23)->coverage_0+pixel_2) = 1.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S195) = uv_1.x;
        *((&kernelContext_23)->uvSdfOut_0+_S196) = uv_1.y;
        *((&kernelContext_23)->uvSdfOut_0+_S197) = faceSdf_0;
        *((&kernelContext_23)->tangentOut_0+_S195) = strandTangent_0.x;
        *((&kernelContext_23)->tangentOut_0+_S196) = strandTangent_0.y;
        *((&kernelContext_23)->tangentOut_0+_S197) = strandTangent_0.z;

#line 787
    }

#line 803
    if(skipLighting_0)
    {

#line 804
        return;
    }

    float3 emission_2 = float3((&kernelContext_23)->materials_0[mi_1 + 3U], (&kernelContext_23)->materials_0[mi_1 + 4U], (&kernelContext_23)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_1 = (&kernelContext_23)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_0 = (&kernelContext_23)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_23)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_23)->materials_0[mi_1 + 9U];
    float _S198 = max(rough_0 * rough_0, 0.0010000000474974513f);

#line 812
    float eta_2;
    if(outside_0)
    {

#line 813
        eta_2 = ior_1;

#line 813
    }
    else
    {

#line 813
        eta_2 = 1.0f / ior_1;

#line 813
    }

    thread float3 T_0;

#line 815
    thread float3 B_0;
    basis_0(n_5, &T_0, &B_0);
    float _S199 = max(dot(wo_0, n_5), 9.9999997473787516e-05f);

#line 817
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S199);
    float fSel_1 = fresnelDielectric_0(_S199, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_1;
    (&surf_0)->alpha_3 = _S198;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 828
        primOp_1 = (&kernelContext_23)->materials_0[mi_1 + 15U];

#line 828
    }
    else
    {

#line 828
        primOp_1 = 0.0f;

#line 828
    }

#line 828
    (&surf_0)->coat_0 = primOp_1;
    uint _S200 = mi_1 + 16U;

#line 829
    (&surf_0)->coatAlpha_0 = max((&kernelContext_23)->materials_0[_S200] * (&kernelContext_23)->materials_0[_S200], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S199, 1.5f);
    if(outside_0)
    {

#line 831
        ns_0 = float3((&kernelContext_23)->materials_0[mi_1 + 18U], (&kernelContext_23)->materials_0[mi_1 + 19U], (&kernelContext_23)->materials_0[mi_1 + 20U]);

#line 831
    }
    else
    {

#line 831
        ns_0 = _S186;

#line 831
    }

#line 831
    (&surf_0)->sheenColor_0 = ns_0;
    float _S201 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S202 = max((&kernelContext_23)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S202 * _S202;
    if(_S201 > 0.0f)
    {

#line 835
        float _S203 = sheenAlbedo_0(_S199, _S202, &kernelContext_23);

#line 835
        primOp_1 = _S201 * _S203;

#line 835
    }
    else
    {

#line 835
        primOp_1 = 0.0f;

#line 835
    }

#line 835
    (&surf_0)->sheenP_0 = primOp_1;

#line 842
    thread array<SlotAccum_0, int(4)> slots_2;

#line 842
    uint k_1 = 0U;
    for(;;)
    {

#line 843
        if(k_1 < 4U)
        {
        }
        else
        {

#line 843
            break;
        }

#line 843
        uint _S204 = k_1;

        (&slots_2[_S204])->u_2 = _S186;
        (&slots_2[_S204])->w_4 = 0.0f;
        (&slots_2[_S204])->wr_0 = 0.0f;
        (&slots_2[_S204])->s_5 = _S186;
        (&slots_2[_S204])->wdWi_0 = _S186;
        (&slots_2[_S204])->wdLit_0 = 0.0f;

#line 843
        k_1 = k_1 + 1U;

#line 843
    }

#line 843
    float3 _S205 = float3(9.9999997473787516e-05f) ;

#line 852
    float3 _S206 = p_2 + bg_0 * _S205;

#line 852
    uint _S207 = recvMask_0(_S129, &kernelContext_23);



    uint _S208 = (&kernelContext_23)->params_0[5U];

#line 856
    uint li_0 = 0U;

#line 856
    directDiffuse_2 = _S186;

#line 856
    float3 specular_3 = _S186;

#line 856
    float visTotal_2 = 0.0f;

#line 856
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 857
        if(li_0 < _S208)
        {
        }
        else
        {

#line 857
            break;
        }
        uint o_10 = li_0 * 16U;
        uint kind_0 = (&kernelContext_23)->lights_0[o_10];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 862
            isVolWater_0 = !writeLighting_0;

#line 862
        }
        else
        {

#line 862
            isVolWater_0 = false;

#line 862
        }

#line 862
        if(isVolWater_0)
        {

#line 863
            li_0 = li_0 + 1U;

#line 857
            continue;
        }

#line 864
        if(((&kernelContext_23)->lights_0[o_10 + 14U] & _S207) == 0U)
        {

#line 865
            li_0 = li_0 + 1U;

#line 857
            continue;
        }

#line 867
        float3 col_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 7U]))));



        if(kind_0 == 1U)
        {

#line 872
            inWater_0 = true;

#line 872
        }
        else
        {

#line 872
            inWater_0 = virt_0;

#line 872
        }

#line 872
        if(inWater_0)
        {

#line 872
            wi_1 = - normalize(vec_0);

#line 872
            dist_0 = 1.00000001504746622e+30f;

#line 872
            liRad_0 = col_0;

#line 872
        }
        else
        {

#line 880
            float3 toL_0 = vec_0 - p_2;
            float _S209 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S209);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S209) ;
            uint _S210 = o_10 + 15U;

#line 885
            if((&kernelContext_23)->lights_0[_S210] != 0U)
            {

#line 885
                float _S211 = iesFactor_0((&kernelContext_23)->lights_0[_S210] - 1U, - wi_2, &kernelContext_23);

#line 885
                liRad_0 = liRad_1 * float3(_S211) ;

#line 885
            }
            else
            {

#line 885
                liRad_0 = liRad_1;

#line 885
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 12U]))));

#line 890
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 887
            }
            else
            {

#line 887
                wi_1 = liRad_0;

#line 887
            }

#line 871
            float3 _S212 = wi_1;

#line 871
            wi_1 = wi_2;

#line 871
            dist_0 = dist_1;

#line 871
            liRad_0 = _S212;
        }

#line 894
        float c_2 = dot(n_5, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S172)
        {

#line 896
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 896
        }
        else
        {

#line 896
            cWrap_0 = max(c_2, 0.0f);

#line 896
        }
        if(_S172)
        {

#line 897
            promotedGuide_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 897
        }
        else
        {

#line 897
            promotedGuide_0 = false;

#line 897
        }

#line 897
        if(promotedGuide_0)
        {

#line 897
            hasSssVol_0 = outside_0;

#line 897
        }
        else
        {

#line 897
            hasSssVol_0 = false;

#line 897
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S213 = c_2 > 0.0f;

#line 899
        if(_S213)
        {

#line 899
            inWater_1 = true;

#line 899
        }
        else
        {

#line 899
            if(hasSssVol_0)
            {

#line 899
                inWater_1 = cWrap_0 > 0.0f;

#line 899
            }
            else
            {

#line 899
                inWater_1 = false;

#line 899
            }

#line 899
        }

#line 899
        if(inWater_1)
        {

#line 899
            float _S214 = shadowTransmittance_0(_S206, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_23);


            thread Lobes_0 l_1;
            (&l_1)->diffuse_0 = _S186;
            (&l_1)->specular_0 = _S186;
            if(_S213)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 907
                thread Surface_0 _S215 = surf_0;

#line 907
                Lobes_0 _S216 = evalLobes_0(&_S215, woL_1, wiL_1, &kernelContext_23);
                l_1 = _S216;

#line 905
            }

#line 910
            if(hasSssVol_0)
            {

#line 910
                _S106 = cWrap_0 > 0.0f;

#line 910
            }
            else
            {

#line 910
                _S106 = false;

#line 910
            }

#line 910
            if(_S106)
            {

                (&l_1)->diffuse_0 = mix((&l_1)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S165, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 910
            }

#line 915
            float3 cd_0 = (&l_1)->diffuse_0 * liRad_0;
            float3 cs_0 = (&l_1)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 917
                float3 _S217 = float3(_S214) ;


                float3 specular_4 = specular_3 + cs_0 * _S217;

#line 920
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S217;

#line 920
                specular_2 = specular_4;

#line 917
            }
            else
            {

#line 917
                directDiffuse_1 = directDiffuse_2;

#line 917
                specular_2 = specular_3;

#line 917
            }

#line 922
            if(writeLighting_0)
            {

#line 922
                _S107 = _S213;

#line 922
            }
            else
            {

#line 922
                _S107 = false;

#line 922
            }

#line 922
            if(_S107)
            {
                if(virt_0)
                {

#line 924
                    visLit_1 = 0.0f;

#line 924
                }
                else
                {

#line 924
                    visLit_1 = lum_0(cd_0 + cs_0);

#line 924
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S214 * visLit_1;

#line 926
                float3 _S218 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_23)->lights_0[o_10 + 13U], cd_0 / _S218, cs_0 / _S218, wi_1, _S214, _S214 * c_2);

#line 927
                visTotal_1 = visTotal_3;

#line 927
                visLit_1 = visLit_3;

#line 922
            }
            else
            {

#line 922
                visTotal_1 = visTotal_2;

#line 922
                visLit_1 = visLit_2;

#line 922
            }

#line 899
        }
        else
        {

#line 899
            directDiffuse_1 = directDiffuse_2;

#line 899
            specular_2 = specular_3;

#line 899
            visTotal_1 = visTotal_2;

#line 899
            visLit_1 = visLit_2;

#line 899
        }

#line 899
        directDiffuse_2 = directDiffuse_1;

#line 899
        specular_3 = specular_2;

#line 899
        visTotal_2 = visTotal_1;

#line 899
        visLit_2 = visLit_1;

#line 857
        li_0 = li_0 + 1U;

#line 857
    }

#line 933
    uint emitterCount_0 = (&kernelContext_23)->params_0[6U];

#line 933
    float3 curOrg_0;

#line 933
    float3 waterBodyColor_0;

#line 933
    float lEta_0;

#line 933
    uint layer_1;

#line 933
    uint sli_0;
    if(emitterCount_0 > 0U)
    {
        uint _S219 = pixel_2 * 1973U + (&kernelContext_23)->params_0[4U] * 9277U + 26699U;
        if(emitterCount_0 <= 8U)
        {

#line 937
            isVolWater_0 = emitterCount_0 <= (max((&kernelContext_23)->params_0[45U], 1U));

#line 937
        }
        else
        {

#line 937
            isVolWater_0 = false;

#line 937
        }

#line 937
        if(isVolWater_0)
        {

            uint _S220 = (&kernelContext_23)->params_0[45U] / emitterCount_0;

#line 940
            uint _S221 = max(_S220, 1U);
            float _S222 = 1.0f / float(_S221);

#line 941
            layer_1 = 0U;
            for(;;)
            {

#line 942
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 942
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_0 + 14U]))) & _S207) == 0U)
                {

#line 946
                    layer_1 = layer_1 + 1U;

#line 942
                    continue;
                }



                float3 a_4 = float3((&kernelContext_23)->emitters_0[e_0], (&kernelContext_23)->emitters_0[e_0 + 1U], (&kernelContext_23)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_23)->emitters_0[e_0 + 3U], (&kernelContext_23)->emitters_0[e_0 + 4U], (&kernelContext_23)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_23)->emitters_0[e_0 + 6U], (&kernelContext_23)->emitters_0[e_0 + 7U], (&kernelContext_23)->emitters_0[e_0 + 8U]);
                float3 _S223 = float3((&kernelContext_23)->emitters_0[e_0 + 9U], (&kernelContext_23)->emitters_0[e_0 + 10U], (&kernelContext_23)->emitters_0[e_0 + 11U]);
                float _S224 = (&kernelContext_23)->emitters_0[e_0 + 12U];
                float3 _S225 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 952
                sli_0 = 0U;

#line 952
                directDiffuse_1 = directDiffuse_2;

#line 952
                specular_2 = specular_3;

#line 952
                cWrap_0 = visTotal_2;

#line 952
                visLit_1 = visLit_2;

                for(;;)
                {

#line 954
                    if(sli_0 < _S221)
                    {
                    }
                    else
                    {

#line 954
                        break;
                    }

                    float u2_0 = hash01_0(_S219 + layer_1 * 67U + sli_0 * 257U);
                    float su_0 = sqrt(hash01_0(_S219 + layer_1 * 31U + sli_0 * 131U));

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_2;
                    float _S226 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S226);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_5, wi_3);
                    float cosl_0 = abs(dot(_S225, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 966
                        isVolWater_0 = cosl_0 > 9.9999997473787516e-06f;

#line 966
                    }
                    else
                    {

#line 966
                        isVolWater_0 = false;

#line 966
                    }

#line 966
                    if(isVolWater_0)
                    {

#line 966
                        float _S227 = shadowTransmittance_0(_S206, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_23);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 969
                        thread Surface_0 _S228 = surf_0;

#line 969
                        Lobes_0 _S229 = evalLobes_0(&_S228, woL_1, wiL_2, &kernelContext_23);

#line 969
                        float3 _S230 = float3((_S224 * cosl_0 / _S226 * _S222)) ;


                        float3 cd_1 = _S229.diffuse_0 * _S223 * _S230;
                        float3 cs_1 = _S229.specular_0 * _S223 * _S230;
                        if(_S227 > 0.0f)
                        {

#line 974
                            float3 _S231 = float3(_S227) ;


                            float3 specular_5 = specular_2 + cs_1 * _S231;

#line 977
                            curOrg_0 = directDiffuse_1 + cd_1 * _S231;

#line 977
                            waterBodyColor_0 = specular_5;

#line 974
                        }
                        else
                        {

#line 974
                            curOrg_0 = directDiffuse_1;

#line 974
                            waterBodyColor_0 = specular_2;

#line 974
                        }

#line 979
                        if(writeLighting_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_1);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S227 * vv_0;

#line 983
                            float3 _S232 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S232, cs_1 / _S232, wi_3, _S227, _S227 * cosi_1);

#line 984
                            visTotal_1 = visTotal_4;

#line 984
                            lEta_0 = visLit_4;

#line 979
                        }
                        else
                        {

#line 979
                            visTotal_1 = cWrap_0;

#line 979
                            lEta_0 = visLit_1;

#line 979
                        }

#line 979
                        directDiffuse_1 = curOrg_0;

#line 979
                        specular_2 = waterBodyColor_0;

#line 979
                        cWrap_0 = visTotal_1;

#line 979
                        visLit_1 = lEta_0;

#line 966
                    }

#line 954
                    sli_0 = sli_0 + 1U;

#line 954
                }

#line 954
                directDiffuse_2 = directDiffuse_1;

#line 954
                specular_3 = specular_2;

#line 954
                visTotal_2 = cWrap_0;

#line 954
                visLit_2 = visLit_1;

#line 942
                layer_1 = layer_1 + 1U;

#line 942
            }

#line 937
        }
        else
        {

#line 993
            uint _S233 = max((&kernelContext_23)->params_0[45U], 1U);
            float _S234 = 1.0f / float(_S233);

#line 994
            layer_1 = 0U;
            for(;;)
            {

#line 995
                if(layer_1 < _S233)
                {
                }
                else
                {

#line 995
                    break;
                }

                float u1_0 = hash01_0(_S219 + layer_1 * 193U + 17U);
                float u2_1 = hash01_0(_S219 + layer_1 * 389U + 53U);

                uint e_1 = sampleAlias_0((&kernelContext_23)->emitCdf_0, 0U, emitterCount_0, hash01_0(_S219 + layer_1 * 97U)) * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_1 + 14U]))) & _S207) == 0U)
                {

#line 1003
                    layer_1 = layer_1 + 1U;

#line 995
                    continue;
                }

#line 1004
                float3 a_5 = float3((&kernelContext_23)->emitters_0[e_1], (&kernelContext_23)->emitters_0[e_1 + 1U], (&kernelContext_23)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_23)->emitters_0[e_1 + 3U], (&kernelContext_23)->emitters_0[e_1 + 4U], (&kernelContext_23)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_23)->emitters_0[e_1 + 6U], (&kernelContext_23)->emitters_0[e_1 + 7U], (&kernelContext_23)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_23)->emitters_0[e_1 + 9U], (&kernelContext_23)->emitters_0[e_1 + 10U], (&kernelContext_23)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_23)->emitters_0[e_1 + 12U];
                float _S235 = max((&kernelContext_23)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_2;
                float _S236 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S236);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_5, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 1019
                    isVolWater_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1019
                }
                else
                {

#line 1019
                    isVolWater_0 = false;

#line 1019
                }

#line 1019
                if(isVolWater_0)
                {

#line 1019
                    float _S237 = shadowTransmittance_0(_S206, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_23);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 1022
                    thread Surface_0 _S238 = surf_0;

#line 1022
                    Lobes_0 _S239 = evalLobes_0(&_S238, woL_1, wiL_3, &kernelContext_23);

#line 1022
                    float3 _S240 = float3((area_0 * cosl_1 / (_S236 * _S235) * _S234)) ;


                    float3 cd_2 = _S239.diffuse_0 * le_0 * _S240;
                    float3 cs_2 = _S239.specular_0 * le_0 * _S240;
                    if(_S237 > 0.0f)
                    {

#line 1027
                        float3 _S241 = float3(_S237) ;


                        float3 specular_6 = specular_3 + cs_2 * _S241;

#line 1030
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S241;

#line 1030
                        specular_2 = specular_6;

#line 1027
                    }
                    else
                    {

#line 1027
                        directDiffuse_1 = directDiffuse_2;

#line 1027
                        specular_2 = specular_3;

#line 1027
                    }

#line 1032
                    if(writeLighting_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S237 * vv_1;

#line 1036
                        float3 _S242 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S242, cs_2 / _S242, wi_4, _S237, _S237 * cosi_2);

#line 1037
                        cWrap_0 = visTotal_5;

#line 1037
                        visLit_1 = visLit_5;

#line 1032
                    }
                    else
                    {

#line 1032
                        cWrap_0 = visTotal_2;

#line 1032
                        visLit_1 = visLit_2;

#line 1032
                    }

#line 1019
                }
                else
                {

#line 1019
                    directDiffuse_1 = directDiffuse_2;

#line 1019
                    specular_2 = specular_3;

#line 1019
                    cWrap_0 = visTotal_2;

#line 1019
                    visLit_1 = visLit_2;

#line 1019
                }

#line 1019
                directDiffuse_2 = directDiffuse_1;

#line 1019
                specular_3 = specular_2;

#line 1019
                visTotal_2 = cWrap_0;

#line 1019
                visLit_2 = visLit_1;

#line 995
                layer_1 = layer_1 + 1U;

#line 995
            }

#line 937
        }

#line 934
    }

#line 934
    float _S243 = pf_0(46U, &kernelContext_23);

#line 1046
    bool _S244 = _S243 > 0.0f;

#line 1046
    if(_S244)
    {

#line 1046
        if(hasEnv_0)
        {

#line 1046
            isVolWater_0 = true;

#line 1046
        }
        else
        {

#line 1046
            isVolWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1046
        }

#line 1046
    }
    else
    {

#line 1046
        isVolWater_0 = false;

#line 1046
    }

#line 1046
    if(isVolWater_0)
    {

        if(hasEnv_0)
        {

#line 1049
            float3 _S245 = envRadiance_0(n_5, &kernelContext_23);

#line 1049
            float3 _S246 = float3(0.5f)  * _S245;

#line 1049
            float3 _S247 = envRadiance_0(normalize(n_5 + T_0), &kernelContext_23);

#line 1049
            float3 _S248 = float3(0.25f) ;

#line 1049
            float3 _S249 = _S246 + _S248 * _S247;

#line 1049
            float3 _S250 = envRadiance_0(normalize(n_5 + B_0), &kernelContext_23);

#line 1049
            directDiffuse_1 = _S249 + _S248 * _S250;

#line 1049
        }
        else
        {

#line 1049
            directDiffuse_1 = sky_0;

#line 1049
        }

        float3 reflDir_0 = reflect(- wo_0, n_5);
        if(hasEnv_0)
        {

#line 1052
            float3 _S251 = envRadiance_0(reflDir_0, &kernelContext_23);

#line 1052
            specular_2 = _S251;

#line 1052
        }
        else
        {

#line 1052
            specular_2 = sky_0;

#line 1052
        }

#line 1052
        float3 _S252 = float3(_S243) ;

#line 1057
        float3 specular_7 = specular_3 + _S252 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_1) ), _S199) * float3((1.0f - rough_0 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S186, _S165) * specular_2;

#line 1057
        directDiffuse_1 = _S252 * float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1057
        specular_3 = specular_7;

#line 1046
    }
    else
    {

#line 1046
        directDiffuse_1 = _S186;

#line 1046
    }

#line 1046
    float3 emission_3;

#line 1063
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1065
            isVolWater_0 = outside_0;

#line 1065
        }
        else
        {

#line 1065
            isVolWater_0 = false;

#line 1065
        }


        if(_S243 <= 0.0f)
        {

#line 1068
            inWater_0 = !isVolWater_0;

#line 1068
        }
        else
        {

#line 1068
            inWater_0 = false;

#line 1068
        }

#line 1068
        if(inWater_0)
        {

#line 1068
            if(hasEnv_0)
            {

#line 1068
                inWater_0 = true;

#line 1068
            }
            else
            {

#line 1068
                inWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1068
            }

#line 1068
        }
        else
        {

#line 1068
            inWater_0 = false;

#line 1068
        }

#line 1068
        if(inWater_0)
        {

            if(hasEnv_0)
            {

#line 1071
                float3 _S253 = envRadiance_0(n_5, &kernelContext_23);

#line 1071
                float3 _S254 = float3(0.5f)  * _S253;

#line 1071
                float3 _S255 = envRadiance_0(normalize(n_5 + T_0), &kernelContext_23);

#line 1071
                float3 _S256 = float3(0.25f) ;

#line 1071
                float3 _S257 = _S254 + _S256 * _S255;

#line 1071
                float3 _S258 = envRadiance_0(normalize(n_5 + B_0), &kernelContext_23);

#line 1071
                specular_2 = _S257 + _S256 * _S258;

#line 1071
            }
            else
            {

#line 1071
                specular_2 = sky_0;

#line 1071
            }

#line 1071
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1068
        }

#line 1068
        float3 _S259 = float3(primOp_2) ;

#line 1076
        float3 directDiffuse_3 = directDiffuse_2 * _S259;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S259;
        float3 specular_8 = specular_3 * _S259;
        float3 emission_4 = emission_2 * _S259;
        float3 _S260 = float3((1.0f - primOp_2)) ;
        float3 _S261 = p_2 + _S124 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S262 = hitT_0;



        if(isVolWater_0)
        {

#line 1086
            sssWrap_0 = 1.0f;

#line 1086
        }
        else
        {

#line 1086
            sssWrap_0 = 0.0f;

#line 1086
        }

#line 1086
        float3 _S263 = float3(0.34000000357627869f) ;

#line 1086
        float3 _S264 = float3(0.05000000074505806f) ;

        float3 _S265 = ((_S165 - volAbs_0) * _S263 + _S264) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1090
            layer_1 = 0U;

            for(;;)
            {

#line 1092
                if(layer_1 < _S208)
                {
                }
                else
                {

#line 1092
                    specular_2 = _S186;

#line 1092
                    break;
                }
                uint so_0 = layer_1 * 16U;
                if((&kernelContext_23)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_23)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 7U])))));
                    float _S266 = sWi_0.y;

#line 1098
                    if(_S266 > 0.0f)
                    {

#line 1098
                        float _S267 = shadowTransmittance_0(p_2 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_23);

#line 1098
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_23)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S266 * _S267)) , _S186, float3(0.2800000011920929f) );

#line 1098
                    }
                    else
                    {

#line 1098
                        specular_2 = _S186;

#line 1098
                    }

#line 1104
                    break;
                }

#line 1092
                layer_1 = layer_1 + 1U;

#line 1092
            }

#line 1090
        }
        else
        {

#line 1090
            specular_2 = _S186;

#line 1090
        }

#line 1108
        if(hasEnv_0)
        {

#line 1108
            float3 _S268 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_23);

#line 1108
            bg_0 = _S268;

#line 1108
        }
        else
        {

#line 1108
            bg_0 = sky_0;

#line 1108
        }

#line 1108
        float3 _S269 = float3(0.045000001788139343f) ;

#line 1108
        float3 _S270 = float3(0.045000001788139343f) ;

#line 1108
        float3 _S271 = volAbs_0 * (_S269 * bg_0 + specular_2 + _S270);

#line 1108
        curOrg_0 = _S261;

#line 1108
        inWater_0 = isVolWater_0;

#line 1108
        waterBodyColor_0 = _S271;

#line 1108
        promotedGuide_0 = isVolWater_0;

#line 1108
        float3 waterSigmaA_0 = _S265;

#line 1108
        cWrap_0 = sssWrap_0;

#line 1108
        layer_1 = 0U;

#line 1108
        float3 remain_0 = _S260;

#line 1108
        directDiffuse_1 = indirectDiffuse_1;

#line 1108
        emission_3 = emission_4;

#line 1108
        visLit_1 = _S262;

#line 1108
        directDiffuse_2 = directDiffuse_3;

#line 1108
        specular_3 = specular_8;

        for(;;)
        {

#line 1110
            if(layer_1 < 4U)
            {

#line 1110
                isVolWater_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1110
            }
            else
            {

#line 1110
                isVolWater_0 = false;

#line 1110
            }

#line 1110
            if(isVolWater_0)
            {
            }
            else
            {

#line 1110
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S124;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_23)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1119
                bool _S272 = ((&cq_0)->next());

#line 1119
                if(_S272)
                {
                }
                else
                {

#line 1119
                    break;
                }

#line 1119
            }
            uint _S273 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1120
            if(_S273 != 1U)
            {
                if(inWater_0)
                {

#line 1122
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1122
                }
                else
                {


                    if((&kernelContext_23)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1129
                            float3 _S274 = envRadiance_0(_S124, &kernelContext_23);

#line 1129
                            bg_0 = _S274;

#line 1129
                        }
                        else
                        {

#line 1129
                            bg_0 = sky_0;

#line 1129
                        }

#line 1129
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1127
                    }

#line 1122
                }

#line 1131
                if(!promotedGuide_0)
                {
                    (&kernelContext_23)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S192);
                    (&kernelContext_23)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S192);

#line 1134
                    cWrap_0 = 0.0f;

#line 1131
                }

#line 1137
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visLit_1 + stepT_0;

#line 1144
            float3 _S275 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S124 * _S275;
            float3 _S276 = lP_0 + _S124 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

            uint lInst_0 = lInstIdx_0 * 16U;
            uint lVo_0 = (&kernelContext_23)->instances_0[lInst_0];
            uint lTri_0 = (&kernelContext_23)->instances_0[lInst_0 + 1U] + 3U * lPrim_0;
            uint lMatIdx_0 = (&kernelContext_23)->instances_0[lInst_0 + 2U];
            uint lMi_0 = lMatIdx_0 * 32U;
            uint li0_0 = (&kernelContext_23)->indices_0[lTri_0] + lVo_0;
            uint li1_0 = (&kernelContext_23)->indices_0[lTri_0 + 1U] + lVo_0;
            uint li2_0 = (&kernelContext_23)->indices_0[lTri_0 + 2U] + lVo_0;
            float lb1_0 = lBary_0.x;
            float lb2_0 = lBary_0.y;
            float lb0_0 = 1.0f - lb1_0 - lb2_0;

            uint _S277 = 2U * li0_0;

#line 1160
            float2 luv0_0 = float2((&kernelContext_23)->uvs_0[_S277], (&kernelContext_23)->uvs_0[_S277 + 1U]);
            uint _S278 = 2U * li1_0;
            uint _S279 = 2U * li2_0;
            float2 ld1_0 = float2((&kernelContext_23)->uvs_0[_S278], (&kernelContext_23)->uvs_0[_S278 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_23)->uvs_0[_S279], (&kernelContext_23)->uvs_0[_S279 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_23)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1169
                hasSssVol_0 = opL_0 > 0.0f;

#line 1169
            }
            else
            {

#line 1169
                hasSssVol_0 = false;

#line 1169
            }

#line 1169
            if(hasSssVol_0)
            {

#line 1169
                visTotal_1 = opL_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1169
            }
            else
            {

#line 1169
                visTotal_1 = opL_0;

#line 1169
            }

#line 1175
            float opL_1 = clamp(visTotal_1, 0.0f, 1.0f);
            if(opL_1 < 0.004999999888241291f)
            {

#line 1110
                uint _S280 = layer_1 + 1U;

#line 1110
                curOrg_0 = _S276;

#line 1110
                layer_1 = _S280;

#line 1110
                visLit_1 = curT_0;

#line 1110
                continue;
            }

#line 1110
            float3 remain_1;

#line 1110
            float3 indirectDiffuse_2;

#line 1179
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S275);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S165 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1184
                inWater_1 = false;

#line 1184
                remain_1 = remain_2;

#line 1184
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1179
            }
            else
            {

#line 1179
                inWater_1 = inWater_0;

#line 1179
                remain_1 = remain_0;

#line 1179
                indirectDiffuse_2 = directDiffuse_1;

#line 1179
            }

#line 1188
            uint _S281 = lInst_0 + 4U;

#line 1188
            float3 _S282 = vertexPos_0(li0_0, &kernelContext_23);

#line 1188
            float3 _S283 = transformPoint_0(_S281, _S282, &kernelContext_23);

#line 1188
            float3 _S284 = vertexPos_0(li1_0, &kernelContext_23);

#line 1188
            float3 _S285 = transformPoint_0(_S281, _S284, &kernelContext_23);

#line 1188
            float3 _S286 = vertexPos_0(li2_0, &kernelContext_23);

#line 1188
            float3 _S287 = transformPoint_0(_S281, _S286, &kernelContext_23);


            float3 le1_0 = _S285 - _S283;
            float3 le2_0 = _S287 - _S283;

            thread float ltX_0;
            thread float2 lbX_0;
            bool lokX_0 = intersectTriPlane_0(org_1, _S153, _S283, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1194
            thread float ltY_0;
            thread float2 lbY_0;

            bool lokY_0 = intersectTriPlane_0(org_1, _S154, _S283, le1_0, le2_0, &ltY_0, &lbY_0);

#line 1197
            float2 ldUVdx_0;
            if(lokX_0)
            {

#line 1198
                ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1198
            }
            else
            {

#line 1198
                ldUVdx_0 = _S176;

#line 1198
            }

#line 1198
            float2 ldUVdy_0;
            if(lokY_0)
            {

#line 1199
                ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1199
            }
            else
            {

#line 1199
                ldUVdy_0 = _S176;

#line 1199
            }
            float llx_0 = length(ldUVdx_0);

#line 1200
            float2 ldUVdx_1;
            if(llx_0 > 0.5f)
            {

#line 1201
                ldUVdx_1 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1201
            }
            else
            {

#line 1201
                ldUVdx_1 = ldUVdx_0;

#line 1201
            }
            float lly_0 = length(ldUVdy_0);

#line 1202
            float2 ldUVdy_1;
            if(lly_0 > 0.5f)
            {

#line 1203
                ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1203
            }
            else
            {

#line 1203
                ldUVdy_1 = ldUVdy_0;

#line 1203
            }

            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S124)) <= 0.0f;

#line 1206
            float3 lNout_0;
            if(lOut_0)
            {

#line 1207
                lNout_0 = lNg_0;

#line 1207
            }
            else
            {

#line 1207
                lNout_0 = - lNg_0;

#line 1207
            }

#line 1207
            float3 _S288 = vertexNormal_0(li0_0, &kernelContext_23);

            float3 _S289 = float3(lb0_0)  * _S288;

#line 1209
            float3 _S290 = vertexNormal_0(li1_0, &kernelContext_23);

#line 1209
            float3 _S291 = _S289 + float3(lb1_0)  * _S290;

#line 1209
            float3 _S292 = vertexNormal_0(li2_0, &kernelContext_23);

#line 1209
            float3 lNsObj_0 = _S291 + float3(lb2_0)  * _S292;

#line 1209
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1210
                float3 _S293 = transformNormal_0(_S281, lNsObj_0, &kernelContext_23);

                float3 lNs_1 = normalize(_S293);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1213
                    lNs_0 = - lNs_1;

#line 1213
                }
                else
                {

#line 1213
                    lNs_0 = lNs_1;

#line 1213
                }

#line 1210
            }
            else
            {

#line 1210
                lNs_0 = lNg_0;

#line 1210
            }

#line 1210
            float3 lN_0;

#line 1216
            if(lOut_0)
            {

#line 1216
                lN_0 = lNs_0;

#line 1216
            }
            else
            {

#line 1216
                lN_0 = - lNs_0;

#line 1216
            }


            float3 lAlb_0 = float3((&kernelContext_23)->materials_0[lMi_0], (&kernelContext_23)->materials_0[lMi_0 + 1U], (&kernelContext_23)->materials_0[lMi_0 + 2U]);
            uint lTexBase_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 13U]);

#line 1223
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1226
                lAlb_1 = lAlb_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1226
            }
            else
            {

#line 1226
                lAlb_1 = lAlb_0;

#line 1226
            }

#line 1226
            float2 lTexRM_0;

            if(lTexMR_0 > 0U)
            {

#line 1228
                lTexRM_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).yz;

#line 1228
            }
            else
            {

#line 1228
                lTexRM_0 = _S164;

#line 1228
            }

#line 1228
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1230
                lTexEmCol_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1230
            }
            else
            {

#line 1230
                lTexEmCol_0 = _S165;

#line 1230
            }

#line 1230
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S294 = ld1_0.x;

#line 1234
                float _S295 = ld2_0.y;

#line 1234
                float _S296 = ld2_0.x;

#line 1234
                float _S297 = ld1_0.y;

#line 1234
                float detL_0 = _S294 * _S295 - _S296 * _S297;

#line 1234
                float3 _S298 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S295)  - le2_0 * float3(_S297) ) / _S298;
                float3 dPdvL_0 = (le2_0 * float3(_S294)  - le1_0 * float3(_S296) ) / _S298;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1238
                    _S106 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1238
                }
                else
                {

#line 1238
                    _S106 = false;

#line 1238
                }

#line 1238
                if(_S106)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1242
                        lN_1 = - btL_0;

#line 1242
                    }
                    else
                    {

#line 1242
                        lN_1 = btL_0;

#line 1242
                    }

                    float3 ntL_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S299 = lMi_0 + 14U;

#line 1245
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_23)->materials_0[_S299]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_23)->materials_0[_S299]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1246
                        bg_0 = lNs_2;

#line 1246
                    }
                    else
                    {

#line 1246
                        bg_0 = - lNs_2;

#line 1246
                    }

#line 1246
                    lN_1 = bg_0;

#line 1238
                }
                else
                {

#line 1238
                    lN_1 = lN_0;

#line 1238
                }

#line 1232
            }
            else
            {

#line 1232
                lN_1 = lN_0;

#line 1232
            }

#line 1249
            float lSss_0 = (&kernelContext_23)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_23)->materials_0[lMi_0 + 25U] + (&kernelContext_23)->materials_0[lMi_0 + 26U] + (&kernelContext_23)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S300 = lSss_0 > 0.0010000000474974513f;

#line 1253
            float3 lNsss_0;

#line 1253
            if(_S300)
            {

#line 1253
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1253
            }
            else
            {

#line 1253
                lNsss_0 = lN_1;

#line 1253
            }
            float _S301 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_23)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 28U], (&kernelContext_23)->materials_0[lMi_0 + 29U], (&kernelContext_23)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1258
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1259
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1259
            }
            else
            {

#line 1259
                lN_2 = lN_1;

#line 1259
            }


            thread float3 lT_0;

#line 1262
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S302 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1264
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S302);
            float lMetal_0 = (&kernelContext_23)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_23)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_23)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_23)->materials_0[lMi_0 + 9U];
            if(lOut_0)
            {

#line 1269
                lEta_0 = lIor_0;

#line 1269
            }
            else
            {

#line 1269
                lEta_0 = 1.0f / lIor_0;

#line 1269
            }
            float lFSel_0 = fresnelDielectric_0(_S302, lEta_0);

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

#line 1280
                sssWrap_0 = (&kernelContext_23)->materials_0[lMi_0 + 15U];

#line 1280
            }
            else
            {

#line 1280
                sssWrap_0 = 0.0f;

#line 1280
            }

#line 1280
            (&lSurf_0)->coat_0 = sssWrap_0;
            uint _S303 = lMi_0 + 16U;

#line 1281
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_23)->materials_0[_S303] * (&kernelContext_23)->materials_0[_S303], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = sssWrap_0 * fresnelDielectric_0(_S302, 1.5f);
            if(lOut_0)
            {

#line 1283
                bg_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 18U], (&kernelContext_23)->materials_0[lMi_0 + 19U], (&kernelContext_23)->materials_0[lMi_0 + 20U]);

#line 1283
            }
            else
            {

#line 1283
                bg_0 = _S186;

#line 1283
            }

#line 1283
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S304 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S305 = max((&kernelContext_23)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S305 * _S305;
            if(_S304 > 0.0f)
            {

#line 1287
                float _S306 = sheenAlbedo_0(_S302, _S305, &kernelContext_23);

#line 1287
                sssDiffMax_0 = _S304 * _S306;

#line 1287
            }
            else
            {

#line 1287
                sssDiffMax_0 = 0.0f;

#line 1287
            }

#line 1287
            (&lSurf_0)->sheenP_0 = sssDiffMax_0;

#line 1292
            float3 lEmit_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 3U], (&kernelContext_23)->materials_0[lMi_0 + 4U], (&kernelContext_23)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S307 = lP_0 + lNout_0 * _S205;

#line 1293
            uint _S308 = recvMask_0(lInstIdx_0, &kernelContext_23);

#line 1293
            li_0 = 0U;

#line 1293
            float3 lDirect_0 = _S186;

#line 1293
            float3 lSpec_2 = _S186;


            for(;;)
            {

#line 1296
                if(li_0 < _S208)
                {
                }
                else
                {

#line 1296
                    break;
                }
                uint o_11 = li_0 * 16U;
                uint kind_1 = (&kernelContext_23)->lights_0[o_11];
                if(kind_1 == 3U)
                {

#line 1300
                    _S106 = true;

#line 1300
                }
                else
                {

#line 1300
                    _S106 = ((&kernelContext_23)->lights_0[o_11 + 14U] & _S308) == 0U;

#line 1300
                }

#line 1300
                if(_S106)
                {

#line 1300
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1301
                    lSpec_2 = lSpec_0;

#line 1296
                    continue;
                }

#line 1302
                float3 col_1 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1307
                    wi_1 = - normalize(vec_1);

#line 1307
                    dist_0 = 1.00000001504746622e+30f;

#line 1307
                    liRad_0 = col_1;

#line 1307
                }
                else
                {

#line 1315
                    float3 toL_3 = vec_1 - lP_0;
                    float _S309 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S309);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S309) ;
                    uint _S310 = o_11 + 15U;

#line 1320
                    if((&kernelContext_23)->lights_0[_S310] != 0U)
                    {

#line 1320
                        float _S311 = iesFactor_0((&kernelContext_23)->lights_0[_S310] - 1U, - wi_5, &kernelContext_23);

#line 1320
                        wi_1 = liRad_2 * float3(_S311) ;

#line 1320
                    }
                    else
                    {

#line 1320
                        wi_1 = liRad_2;

#line 1320
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 8U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 9U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 11U]))) + (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 12U]))));

#line 1325
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1322
                    }
                    else
                    {

#line 1322
                        liRad_0 = wi_1;

#line 1322
                    }

#line 1322
                    wi_1 = wi_5;

#line 1322
                    dist_0 = dist_4;

#line 1307
                }

#line 1329
                float c_3 = dot(lN_2, wi_1);

#line 1329
                float lcWrap_0;
                if(_S300)
                {

#line 1330
                    float _S312 = 1.0f + _S301;

#line 1330
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S301) / (_S312 * _S312));

#line 1330
                }
                else
                {

#line 1330
                    lcWrap_0 = max(c_3, 0.0f);

#line 1330
                }
                bool _S313 = c_3 > 0.0f;

#line 1331
                if(_S313)
                {

#line 1331
                    _S107 = true;

#line 1331
                }
                else
                {

#line 1331
                    if(_S300)
                    {

#line 1331
                        _S107 = lcWrap_0 > 0.0f;

#line 1331
                    }
                    else
                    {

#line 1331
                        _S107 = false;

#line 1331
                    }

#line 1331
                }

#line 1331
                if(_S107)
                {

#line 1331
                    float _S314 = shadowTransmittance_0(_S307, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_23);

#line 1331
                    float lLift_0;


                    if(_S300)
                    {

#line 1334
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1334
                    }
                    else
                    {

#line 1334
                        lLift_0 = 0.0f;

#line 1334
                    }

#line 1334
                    float dTr_0;
                    if(_S300)
                    {

#line 1335
                        dTr_0 = mix(_S314, max(_S314, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1335
                    }
                    else
                    {

#line 1335
                        dTr_0 = _S314;

#line 1335
                    }
                    thread Lobes_0 l_2;
                    (&l_2)->diffuse_0 = _S186;
                    (&l_2)->specular_0 = _S186;
                    if(_S313)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1341
                        thread Surface_0 _S315 = lSurf_0;

#line 1341
                        Lobes_0 _S316 = evalLobes_0(&_S315, lWoL_0, wiL_4, &kernelContext_23);
                        l_2 = _S316;

#line 1339
                    }

#line 1344
                    if(_S300)
                    {

#line 1344
                        _S108 = lcWrap_0 > 0.0f;

#line 1344
                    }
                    else
                    {

#line 1344
                        _S108 = false;

#line 1344
                    }

#line 1344
                    if(_S108)
                    {

                        (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1344
                    }

#line 1350
                    float3 lSpec_3 = lSpec_2 + (&l_2)->specular_0 * liRad_0 * float3(_S314) ;

#line 1350
                    lSpec_0 = lDirect_0 + (&l_2)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1350
                    lSpec_1 = lSpec_3;

#line 1331
                }
                else
                {

#line 1331
                    lSpec_0 = lDirect_0;

#line 1331
                    lSpec_1 = lSpec_2;

#line 1331
                }

#line 1331
                lDirect_0 = lSpec_0;

#line 1331
                lSpec_0 = lSpec_1;

#line 1296
                li_0 = li_0 + 1U;

#line 1296
                lSpec_2 = lSpec_0;

#line 1296
            }

#line 1353
            if(_S244)
            {

#line 1353
                _S106 = true;

#line 1353
            }
            else
            {

#line 1353
                _S106 = promotedGuide_0;

#line 1353
            }

#line 1353
            if(_S106)
            {

#line 1353
                if(hasEnv_0)
                {

#line 1353
                    _S107 = true;

#line 1353
                }
                else
                {

#line 1353
                    _S107 = any(sky_0 > (float3(0.0f) ));

#line 1353
                }

#line 1353
            }
            else
            {

#line 1353
                _S107 = false;

#line 1353
            }

#line 1353
            if(_S107)
            {
                if(_S244)
                {

#line 1355
                    dist_0 = _S243;

#line 1355
                }
                else
                {

#line 1355
                    dist_0 = 0.75f;

#line 1355
                }

                if(hasEnv_0)
                {

#line 1357
                    float3 _S317 = envRadiance_0(lNsss_0, &kernelContext_23);

#line 1357
                    float3 _S318 = float3(0.5f)  * _S317;

#line 1357
                    float3 _S319 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_23);

#line 1357
                    float3 _S320 = float3(0.25f) ;

#line 1357
                    float3 _S321 = _S318 + _S320 * _S319;

#line 1357
                    float3 _S322 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_23);

#line 1357
                    wi_1 = _S321 + _S320 * _S322;

#line 1357
                }
                else
                {

#line 1357
                    wi_1 = sky_0;

#line 1357
                }

                if(hasEnv_0)
                {

#line 1359
                    float3 _S323 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_23);

#line 1359
                    liRad_0 = _S323;

#line 1359
                }
                else
                {

#line 1359
                    liRad_0 = sky_0;

#line 1359
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S302) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S186, _S165);

                float3 _S324 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S244)
                {

#line 1364
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1364
                }
                else
                {

#line 1364
                    lSpec_0 = lSpec_2;

#line 1364
                }

#line 1364
                wi_1 = _S324;

#line 1353
            }
            else
            {

#line 1353
                wi_1 = _S186;

#line 1353
                lSpec_0 = lSpec_2;

#line 1353
            }

#line 1368
            float3 wL_0 = remain_1 * float3(opL_1) ;
            float3 directDiffuse_4 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_1)) ;

            if(!promotedGuide_0)
            {

#line 1375
                if(opL_1 >= 0.34999999403953552f)
                {

#line 1375
                    _S108 = true;

#line 1375
                }
                else
                {

#line 1375
                    _S108 = lVolDens_0 > 0.0f;

#line 1375
                }

#line 1375
            }
            else
            {

#line 1375
                _S108 = false;

#line 1375
            }

#line 1375
            bool promotedGuide_1;

#line 1375
            if(_S108)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S300)
                {

#line 1378
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1378
                }
                else
                {

#line 1378
                    liRad_0 = lN_2;

#line 1378
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S259);
                *((&kernelContext_23)->albedoDepth_0+_S187) = compAlb_0.x;
                *((&kernelContext_23)->albedoDepth_0+_S188) = compAlb_0.y;
                *((&kernelContext_23)->albedoDepth_0+_S189) = compAlb_0.z;
                *((&kernelContext_23)->albedoDepth_0+_S190) = lDepth_0;
                (&kernelContext_23)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S192);
                uint _S325 = lInstIdx_0 + 1U;

#line 1385
                uint _S326 = lMatIdx_0 + 1U;

#line 1385
                (&kernelContext_23)->texIdsOut_0.write(uint4(_S325, _S326, int(0), int(0)),_S192);
                if(fullGbuf_0)
                {
                    uint _S327 = 3U * pixel_2;

#line 1388
                    *((&kernelContext_23)->normalsOut_0+_S327) = liRad_0.x;
                    *((&kernelContext_23)->normalsOut_0+(_S327 + 1U)) = liRad_0.y;
                    *((&kernelContext_23)->normalsOut_0+(_S327 + 2U)) = liRad_0.z;
                    *((&kernelContext_23)->objectIds_0+pixel_2) = _S325;
                    *((&kernelContext_23)->materialIds_0+pixel_2) = _S326;

#line 1386
                }

#line 1395
                if(lVolDens_0 > 0.0f)
                {

#line 1395
                    primOp_1 = lum_0(wL_0 / float3(max(opL_1, 0.0010000000474974513f)) );

#line 1395
                }
                else
                {

#line 1395
                    primOp_1 = lum_0(wL_0);

#line 1395
                }

#line 1395
                promotedGuide_1 = true;

#line 1395
                dist_0 = primOp_1;

#line 1375
            }
            else
            {

#line 1375
                promotedGuide_1 = promotedGuide_0;

#line 1375
                dist_0 = cWrap_0;

#line 1375
            }

#line 1375
            bool _S328;

#line 1398
            if(lVolDens_0 > 0.0f)
            {

#line 1398
                _S328 = lOut_0;

#line 1398
            }
            else
            {

#line 1398
                _S328 = false;

#line 1398
            }

#line 1398
            bool _S329;

#line 1398
            if(_S328)
            {

#line 1398
                _S329 = opL_1 < 0.99500000476837158f;

#line 1398
            }
            else
            {

#line 1398
                _S329 = false;

#line 1398
            }

#line 1398
            bool inWater_2;

#line 1398
            if(_S329)
            {

                float3 _S330 = ((_S165 - lVolAbs_0) * _S263 + _S264) * float3(lVolDens_0) ;

#line 1401
                sli_0 = 0U;

                for(;;)
                {

#line 1403
                    if(sli_0 < _S208)
                    {
                    }
                    else
                    {

#line 1403
                        liRad_0 = _S186;

#line 1403
                        break;
                    }
                    uint so_1 = sli_0 * 16U;
                    if((&kernelContext_23)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_23)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 7U])))));
                        float _S331 = sWi_1.y;

#line 1409
                        if(_S331 > 0.0f)
                        {

#line 1409
                            float _S332 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_23);

#line 1409
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_23)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S331 * _S332)) , _S186, float3(0.2800000011920929f) );

#line 1409
                        }
                        else
                        {

#line 1409
                            liRad_0 = _S186;

#line 1409
                        }

#line 1415
                        break;
                    }

#line 1403
                    sli_0 = sli_0 + 1U;

#line 1403
                }

#line 1418
                if(hasEnv_0)
                {

#line 1418
                    float3 _S333 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_23);

#line 1418
                    ns_0 = _S333;

#line 1418
                }
                else
                {

#line 1418
                    ns_0 = sky_0;

#line 1418
                }

#line 1418
                float3 _S334 = lVolAbs_0 * (_S269 * ns_0 + liRad_0 + _S270);

#line 1418
                inWater_2 = true;

#line 1418
                liRad_0 = _S334;

#line 1418
                lSpec_1 = _S330;

#line 1398
            }
            else
            {

#line 1398
                inWater_2 = inWater_1;

#line 1398
                liRad_0 = waterBodyColor_0;

#line 1398
                lSpec_1 = waterSigmaA_0;

#line 1398
            }

#line 1420
            if(opL_1 >= 0.99500000476837158f)
            {

#line 1420
                cWrap_0 = dist_0;

#line 1420
                directDiffuse_2 = directDiffuse_4;

#line 1420
                directDiffuse_1 = indirectDiffuse_4;

#line 1420
                specular_3 = specular_9;

#line 1420
                emission_3 = emission_5;
                break;
            }

#line 1421
            inWater_0 = inWater_2;

#line 1421
            waterBodyColor_0 = liRad_0;

#line 1421
            promotedGuide_0 = promotedGuide_1;

#line 1421
            waterSigmaA_0 = lSpec_1;

#line 1421
            cWrap_0 = dist_0;

#line 1421
            remain_0 = remain_3;

#line 1421
            directDiffuse_1 = indirectDiffuse_4;

#line 1421
            emission_3 = emission_5;

#line 1421
            directDiffuse_2 = directDiffuse_4;

#line 1421
            specular_3 = specular_9;

#line 1110
            uint _S280 = layer_1 + 1U;

#line 1110
            curOrg_0 = _S276;

#line 1110
            layer_1 = _S280;

#line 1110
            visLit_1 = curT_0;

#line 1110
        }

#line 1063
    }
    else
    {

#line 1063
        cWrap_0 = 1.0f;

#line 1063
        emission_3 = emission_2;

#line 1063
    }

#line 1425
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S335 = 3U * pixel_2;

#line 1426
    *((&kernelContext_23)->beautyOut_0+_S335) = total_0.x;
    *((&kernelContext_23)->beautyOut_0+(_S335 + 1U)) = total_0.y;
    *((&kernelContext_23)->beautyOut_0+(_S335 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1429
        visLit_1 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1429
    }
    else
    {

#line 1429
        visLit_1 = 1.0f;

#line 1429
    }
    (&kernelContext_23)->texDirectOut_0.write(float4(directDiffuse_2, visLit_1),_S192);
    (&kernelContext_23)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S192);
    (&kernelContext_23)->texSpecOut_0.write(float4(specular_3, 0.0f),_S192);
    (&kernelContext_23)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S192);

    if(writeLighting_0)
    {

#line 1435
        thread array<SlotAccum_0, int(4)> _S336 = slots_2;

#line 1435
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S336, &kernelContext_23);

#line 1435
    }

    return;
}

