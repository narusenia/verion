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


#line 29 "shaders/aerion/resolve_direct.slang"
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


#line 61
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 61
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 107
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 109
    float _S2 = pf_0(17U, kernelContext_1);

#line 109
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 110
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 112
    uint r_0 = 0U;
    for(;;)
    {

#line 113
        if(r_0 < 3U)
        {
        }
        else
        {

#line 113
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 115
        uint _S5 = r_0;

#line 115
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 116
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 116
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 116
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 116
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 113
        r_0 = r_0 + 1U;

#line 113
    }

#line 118
    return normalize(worldDir_0);
}


#line 140
float2 projectPrevDir_0(float3 worldDir_1, float w_1, float h_1, float aspect_1, float2 curPx_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 142
    uint r_1 = 0U;
    for(;;)
    {

#line 143
        if(r_1 < 3U)
        {
        }
        else
        {

#line 143
            break;
        }
        uint o_1 = 33U + 4U * r_1;

#line 145
        uint _S11 = r_1;

#line 145
        float _S12 = pf_0(o_1, kernelContext_2);
        float _S13 = _S12 * worldDir_1.x;

#line 146
        float _S14 = pf_0(o_1 + 1U, kernelContext_2);

#line 146
        float _S15 = _S13 + _S14 * worldDir_1.y;

#line 146
        float _S16 = pf_0(o_1 + 2U, kernelContext_2);

#line 146
        pc_0[_S11] = _S15 + _S16 * worldDir_1.z;

#line 143
        r_1 = r_1 + 1U;

#line 143
    }

#line 148
    if((pc_0.z) >= -9.99999997475242708e-07f)
    {

#line 149
        return float2(0.0f, 0.0f);
    }

#line 149
    float _S17 = pf_0(13U, kernelContext_2);


    float v_0 = pc_0.y / - pc_0.z;
    float _S18 = pc_0.x / - pc_0.z / (aspect_1 * _S17);

#line 153
    float _S19 = pf_0(19U, kernelContext_2);

#line 153
    float ndcX_0 = _S18 - _S19;
    float _S20 = v_0 / _S17;

#line 154
    float _S21 = pf_0(20U, kernelContext_2);

    return float2(0.5f * (ndcX_0 + 1.0f) * w_1, 0.5f * (1.0f - (_S20 - _S21)) * h_1) - curPx_0;
}


#line 206
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_3)
{
    uint o_2 = 3U * (j_0 * kernelContext_3->params_0[7U] + i_1);
    return float3(kernelContext_3->envPixels_0[o_2], kernelContext_3->envPixels_0[o_2 + 1U], kernelContext_3->envPixels_0[o_2 + 2U]);
}

float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_4)
{
    uint w_2 = kernelContext_4->params_0[7U];
    uint h_2 = kernelContext_4->params_0[8U];

#line 215
    float3 _S22 = envTexel_0(min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U), min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2)), h_2 - 1U), kernelContext_4);

#line 220
    return _S22;
}


#line 455
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 457
    uint i_2 = 0U;
    for(;;)
    {

#line 458
        if(i_2 < 12U)
        {
        }
        else
        {

#line 458
            break;
        }

#line 459
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 458
        i_2 = i_2 + 1U;

#line 458
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 462
    i_2 = 15U;
    for(;;)
    {

#line 463
        if(i_2 < 65U)
        {
        }
        else
        {

#line 463
            break;
        }

#line 464
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 463
        i_2 = i_2 + 1U;

#line 463
    }

    return;
}


#line 64
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_6)
{

#line 64
    uint _S23 = 3U * v_1;

#line 64
    return float3(kernelContext_6->positions_0[_S23], kernelContext_6->positions_0[_S23 + 1U], kernelContext_6->positions_0[_S23 + 2U]);
}


float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_7)
{
    thread float3 r_2;

#line 70
    uint row_0 = 0U;
    for(;;)
    {

#line 71
        if(row_0 < 3U)
        {
        }
        else
        {

#line 71
            break;
        }
        uint o_3 = base_0 + 4U * row_0;
        r_2[row_0] = (as_type<float>((kernelContext_7->instances_0[o_3]))) * p_0.x + (as_type<float>((kernelContext_7->instances_0[o_3 + 1U]))) * p_0.y + (as_type<float>((kernelContext_7->instances_0[o_3 + 2U]))) * p_0.z + (as_type<float>((kernelContext_7->instances_0[o_3 + 3U])));

#line 71
        row_0 = row_0 + 1U;

#line 71
    }

#line 79
    return r_2;
}


#line 159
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

#line 183
    float b1_0;

#line 183
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S25 / sum_0;

#line 187
        b1_0 = _S24 / sum_0;

#line 187
        b2_0 = b2_1;

#line 184
    }
    else
    {

#line 184
        b1_0 = _S24;

#line 184
        b2_0 = _S25;

#line 184
    }

#line 189
    return float2(b1_0, b2_0);
}


#line 66
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 66
    uint _S26 = 3U * v_3;

#line 66
    return float3(kernelContext_8->vnormals_0[_S26], kernelContext_8->vnormals_0[_S26 + 1U], kernelContext_8->vnormals_0[_S26 + 2U]);
}


#line 97
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_9)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 102
    float s_1;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 103
        s_1 = -1.0f;

#line 103
    }
    else
    {

#line 103
        s_1 = 1.0f;

#line 103
    }
    return float3(s_1)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 65
float3 prevVertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_10)
{

#line 65
    uint _S27 = 3U * v_4;

#line 65
    return float3(kernelContext_10->prevPositions_0[_S27], kernelContext_10->prevPositions_0[_S27 + 1U], kernelContext_10->prevPositions_0[_S27 + 2U]);
}


#line 82
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_11)
{
    uint _S28 = instIdx_0 * 12U;
    thread float3 r_3;

#line 85
    uint row_1 = 0U;
    for(;;)
    {

#line 86
        if(row_1 < 3U)
        {
        }
        else
        {

#line 86
            break;
        }
        uint o_4 = _S28 + 4U * row_1;
        r_3[row_1] = kernelContext_11->prevInstances_0[o_4] * p_1.x + kernelContext_11->prevInstances_0[o_4 + 1U] * p_1.y + kernelContext_11->prevInstances_0[o_4 + 2U] * p_1.z + kernelContext_11->prevInstances_0[o_4 + 3U];

#line 86
        row_1 = row_1 + 1U;

#line 86
    }

#line 94
    return r_3;
}


#line 121
float2 projectPrevPoint_0(float3 pPrevWorld_0, float w_3, float h_4, float aspect_2, float2 curPx_1, KernelContext_0 thread* kernelContext_12)
{
    thread float3 pc_1;

#line 123
    uint r_4 = 0U;
    for(;;)
    {

#line 124
        if(r_4 < 3U)
        {
        }
        else
        {

#line 124
            break;
        }
        uint o_5 = 33U + 4U * r_4;

#line 126
        uint _S29 = r_4;

#line 126
        float _S30 = pf_0(o_5, kernelContext_12);
        float _S31 = _S30 * pPrevWorld_0.x;

#line 127
        float _S32 = pf_0(o_5 + 1U, kernelContext_12);

#line 127
        float _S33 = _S31 + _S32 * pPrevWorld_0.y;

#line 127
        float _S34 = pf_0(o_5 + 2U, kernelContext_12);

#line 127
        float _S35 = _S33 + _S34 * pPrevWorld_0.z;

#line 127
        float _S36 = pf_0(o_5 + 3U, kernelContext_12);

#line 127
        pc_1[_S29] = _S35 + _S36;

#line 124
        r_4 = r_4 + 1U;

#line 124
    }

#line 129
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 130
        return float2(0.0f, 0.0f);
    }

#line 130
    float _S37 = pf_0(13U, kernelContext_12);


    float v_5 = pc_1.y / - pc_1.z;
    float _S38 = pc_1.x / - pc_1.z / (aspect_2 * _S37);

#line 134
    float _S39 = pf_0(19U, kernelContext_12);

#line 134
    float ndcX_1 = _S38 - _S39;
    float _S40 = v_5 / _S37;

#line 135
    float _S41 = pf_0(20U, kernelContext_12);

    return float2(0.5f * (ndcX_1 + 1.0f) * w_3, 0.5f * (1.0f - (_S40 - _S41)) * h_4) - curPx_1;
}


#line 275
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S42 = n_1.z;

#line 277
    float s_2;

#line 277
    if(_S42 >= 0.0f)
    {

#line 277
        s_2 = 1.0f;

#line 277
    }
    else
    {

#line 277
        s_2 = -1.0f;

#line 277
    }
    float a_1 = -1.0f / (s_2 + _S42);
    float _S43 = n_1.x;

#line 279
    float _S44 = n_1.y;

#line 279
    float k_0 = _S43 * _S44 * a_1;
    *t_2 = float3(1.0f + s_2 * _S43 * _S43 * a_1, s_2 * k_0, - s_2 * _S43);
    *b_1 = float3(k_0, s_2 + _S44 * _S44 * a_1, - _S44);
    return;
}


#line 264
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 268
        return 1.0f;
    }

#line 269
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S45 = eta_0 * cost_0;

#line 270
    float rs_0 = (cosi_0 - _S45) / (cosi_0 + _S45);
    float _S46 = eta_0 * cosi_0;

#line 271
    float rp_0 = (_S46 - cost_0) / (_S46 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 192
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_13)
{

#line 192
    return (as_type<float>((kernelContext_13->lights_0[kernelContext_13->params_0[5U] * 16U + i_3])));
}


#line 298
float sheenAlbedo_0(float cosO_0, float r_5, KernelContext_0 thread* kernelContext_14)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_5, 0.0f, 1.0f) * 15.0f;
    uint _S47 = min(uint(x_0), 14U);
    uint _S48 = min(uint(y_0), 14U);
    float fx_0 = x_0 - float(_S47);
    float fy_0 = y_0 - float(_S48);
    uint o_6 = 1024U + _S48 * 16U + _S47;

#line 306
    float _S49 = albedoAt_0(o_6, kernelContext_14);

#line 306
    float _S50 = albedoAt_0(o_6 + 1U, kernelContext_14);
    float a_2 = mix(_S49, _S50, fx_0);
    uint _S51 = o_6 + 16U;

#line 308
    float _S52 = albedoAt_0(_S51, kernelContext_14);

#line 308
    float _S53 = albedoAt_0(_S51 + 1U, kernelContext_14);
    return mix(a_2, mix(_S52, _S53, fx_0), fy_0);
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_1, float3 n_2)
{
    float l_0 = dot(n_2, n_2);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S54 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S54), 0.0f))  * _S54;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_1, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_1, float b2_2, float3 ng_0)
{

#line 20
    float3 _S55 = float3((1.0f - b1_1 - b2_2)) ;

#line 20
    float3 _S56 = float3(b1_1) ;

#line 20
    float3 _S57 = float3(b2_2) ;

#line 20
    float s_3;



    if((dot(_S55 * n0_0 + _S56 * n1_0 + _S57 * n2_0, ng_0)) < 0.0f)
    {

#line 24
        s_3 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_3 = 1.0f;

#line 24
    }
    return p_2 + _S55 * terminatorLift_0(p_2 - p0_1, float3(s_3)  * n0_0) + _S56 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S57 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 193 "shaders/aerion/resolve_direct.slang"
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_15)
{

#line 193
    return kernelContext_15->lights_0[kernelContext_15->params_0[5U] * 16U + 5888U + 2U * inst_0];
}


#line 195
float iesFactor_0(uint po_0, float3 d_2, KernelContext_0 thread* kernelContext_16)
{
    uint n_3 = kernelContext_16->lights_0[po_0];
    if(n_3 == 0U)
    {

#line 199
        return 1.0f;
    }

#line 200
    float x_1 = clamp(acos(clamp(- d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_3 - 1U);
    uint _S58 = min(uint(x_1), n_3 - 2U);

    return mix((as_type<float>((kernelContext_16->lights_0[po_0 + 1U + _S58]))), (as_type<float>((kernelContext_16->lights_0[po_0 + 2U + _S58]))), x_1 - float(_S58));
}


#line 376
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_17)
{
    uint _S59 = instIdx_1 * 16U;

#line 378
    uint mi_0 = kernelContext_17->instances_0[_S59 + 2U] * 32U;
    float op_0 = kernelContext_17->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_17->materials_0[mi_0 + 23U]);

#line 380
    bool _S60;
    if(tex_0 > 0U)
    {

#line 381
        _S60 = op_0 > 0.0f;

#line 381
    }
    else
    {

#line 381
        _S60 = false;

#line 381
    }

#line 381
    float op_1;

#line 381
    if(_S60)
    {
        uint tri_0 = kernelContext_17->instances_0[_S59 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_17->instances_0[_S59];



        uint _S61 = 2U * (kernelContext_17->indices_0[tri_0] + vo_0);

#line 388
        float2 uv0_0 = float2(kernelContext_17->uvs_0[_S61], kernelContext_17->uvs_0[_S61 + 1U]);
        uint _S62 = 2U * (kernelContext_17->indices_0[tri_0 + 1U] + vo_0);
        uint _S63 = 2U * (kernelContext_17->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_17->uvs_0[_S62], kernelContext_17->uvs_0[_S62 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_17->uvs_0[_S63], kernelContext_17->uvs_0[_S63 + 1U]) - uv0_0);

#line 391
        op_1 = op_0 * (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 381
    }
    else
    {

#line 381
        op_1 = op_0;

#line 381
    }

#line 396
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


#line 399 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_7, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_18)
{
    bool _S64 = kernelContext_18->params_0[9U] == 0U;

#line 401
    uint layer_0 = 0U;

#line 401
    float3 _S65 = o_7;

#line 401
    float _S66 = tmax_0;

#line 401
    float trans_0 = 1.0f;

    for(;;)
    {

#line 403
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 403
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S65;
        (&ray_0)->Direction_0 = d_3;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S66;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 412
            bool _S67 = ((&q_1)->next());

#line 412
            if(_S67)
            {
            }
            else
            {

#line 412
                break;
            }

#line 412
        }
        uint _S68 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 413
        if(_S68 != 1U)
        {

#line 414
            return trans_0;
        }

#line 415
        if(_S64)
        {

#line 416
            return 0.0f;
        }

#line 417
        uint _S69 = ((&q_1)->get_committed_instance_id());

#line 417
        uint _S70 = ((&q_1)->get_committed_primitive_id());

#line 417
        float2 _S71 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 417
        float _S72 = opacityAt_0(_S69, _S70, _S71, kernelContext_18);
        float trans_1 = trans_0 * (1.0f - clamp(_S72, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 420
            return 0.0f;
        }

#line 421
        float _S73 = ((&q_1)->get_committed_distance());

#line 421
        float adv_0 = _S73 + 9.9999997473787516e-05f;
        float3 _S74 = _S65 + d_3 * float3(adv_0) ;
        float _S75 = _S66 - adv_0;
        if(_S75 <= 0.0f)
        {

#line 425
            return trans_1;
        }

#line 403
        layer_0 = layer_0 + 1U;

#line 403
        _S65 = _S74;

#line 403
        _S66 = _S75;

#line 403
        trans_0 = trans_1;

#line 403
    }

#line 427
    return 0.0f;
}


#line 250
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_4 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_4 * d_4);
}


#line 243
float G1_0(float cosT_0, float alpha_1)
{
    float a2_1 = alpha_1 * alpha_1;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 257
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 284
float ggxAlbedo_0(float cosO_1, float alpha_2, KernelContext_0 thread* kernelContext_19)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_2), 0.0f, 1.0f) * 31.0f;
    uint _S76 = min(uint(x_2), 30U);
    uint _S77 = min(uint(y_1), 30U);
    float fx_1 = x_2 - float(_S76);
    float fy_1 = y_1 - float(_S77);
    uint o_8 = _S77 * 32U + _S76;

#line 292
    float _S78 = albedoAt_0(o_8, kernelContext_19);

#line 292
    float _S79 = albedoAt_0(o_8 + 1U, kernelContext_19);
    float a_3 = mix(_S78, _S79, fx_1);
    uint _S80 = o_8 + 32U;

#line 294
    float _S81 = albedoAt_0(_S80, kernelContext_19);

#line 294
    float _S82 = albedoAt_0(_S80 + 1U, kernelContext_19);
    return mix(a_3, mix(_S81, _S82, fx_1), fy_1);
}


#line 321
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


#line 344
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_20)
{
    if(kernelContext_20->params_0[10U] == 0U)
    {

#line 347
        return float3(1.0f) ;
    }

#line 347
    float _S83 = ggxAlbedo_0(cosO_2, s_4->alpha_3, kernelContext_20);
    float _S84 = max(_S83, 0.10000000149011612f);
    return float3(1.0f)  + s_4->albedo_0 * float3(((1.0f - _S84) / _S84)) ;
}


#line 312
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{
    float invA_0 = 1.0f / alpha_4;



    return (2.0f + invA_0) * pow(max(1.0f - hz_1 * hz_1, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 338
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 352
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_21)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S85 = max(dot(woL_0, hh_0), 0.0f);
    float _S86 = hh_0.z;

#line 356
    float _S87 = woL_0.z;

#line 356
    float _S88 = wiL_0.z;

#line 356
    float _S89 = 4.0f * _S87;

#line 356
    float core_0 = D_0(_S86, s_5->alpha_3) * G1_0(_S87, s_5->alpha_3) * G1_0(_S88, s_5->alpha_3) / _S89;

#line 356
    float _S90 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 358
    float _S91 = s_5->metallic_0;

#line 358
    float3 _S92 = s_5->albedo_0;
    float3 _S93 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S85);

#line 359
    float3 _S94 = multiscatterFactor_0(s_5, _S87, kernelContext_21);
    float _S95 = 1.0f - _S91;

#line 360
    float _S96 = 1.0f - _S90;

#line 359
    (&l_1)->specular_0 = _S93 * _S94 * float3(core_0)  + float3((_S95 * (_S90 * fresnelDielectric_0(_S85, s_5->eta_1) + _S96 * fresnelDielectric_0(_S85, s_5->ior_0)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S95 * _S96 * (1.0f - s_5->fSel_0)))  * _S92 * float3((_S88 / 3.1415927410125732f)) ;

#line 361
    float _S97 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 362
        float3 _S98 = float3((1.0f - _S97)) ;

        (&l_1)->specular_0 = _S98 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S87, _S88, _S86, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S98;

#line 362
    }

#line 362
    float _S99 = s_5->coat_0;

#line 367
    if((s_5->coat_0) > 0.0f)
    {

#line 367
        float3 _S100 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S100 * (&l_1)->specular_0 + float3((_S99 * fresnelDielectric_0(_S85, 1.5f) * (D_0(_S86, s_5->coatAlpha_0) * G1_0(_S87, s_5->coatAlpha_0) * G1_0(_S88, s_5->coatAlpha_0) / _S89))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S100;

#line 367
    }

#line 373
    return l_1;
}


#line 62
float lum_0(float3 c_1)
{

#line 62
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 430
struct SlotAccum_0
{
    float3 u_2;
    float w_4;
    float wr_0;
    float3 s_6;
    float3 wdWi_0;
    float wdLit_0;
};

void accumSlot_0(array<SlotAccum_0, int(4)> thread* slots_0, uint slot_0, float3 u_3, float3 s_7, float3 wi_0, float lit_0, float r_6)
{

#line 440
    bool _S101;

    if(any(isnan(u_3)))
    {

#line 442
        _S101 = true;

#line 442
    }
    else
    {

#line 442
        _S101 = any(isinf(u_3));

#line 442
    }

#line 442
    if(_S101)
    {

#line 442
        _S101 = true;

#line 442
    }
    else
    {

#line 442
        _S101 = any(isnan(s_7));

#line 442
    }

#line 442
    if(_S101)
    {

#line 442
        _S101 = true;

#line 442
    }
    else
    {

#line 442
        _S101 = any(isinf(s_7));

#line 442
    }

#line 442
    if(_S101)
    {

#line 443
        return;
    }

#line 444
    uint _S102 = min(slot_0, 3U);
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S102])->u_2 = (&(*slots_0)[_S102])->u_2 + u_3;
    (&(*slots_0)[_S102])->w_4 = (&(*slots_0)[_S102])->w_4 + w_5;
    (&(*slots_0)[_S102])->wr_0 = (&(*slots_0)[_S102])->wr_0 + w_5 * r_6;
    (&(*slots_0)[_S102])->s_6 = (&(*slots_0)[_S102])->s_6 + s_7;
    (&(*slots_0)[_S102])->wdWi_0 = (&(*slots_0)[_S102])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S102])->wdLit_0 = (&(*slots_0)[_S102])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 231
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


#line 223
uint sampleAlias_0(float device* table_0, uint base_2, uint n_4, float u_4)
{
    float x_3 = u_4 * float(n_4);
    uint _S103 = min(uint(x_3), n_4 - 1U);

    uint _S104 = base_2 + 2U * _S103;

#line 228
    uint _S105;

#line 228
    if((x_3 - float(_S103)) < table_0[_S104])
    {

#line 228
        _S105 = _S103;

#line 228
    }
    else
    {

#line 228
        _S105 = (as_type<uint>((table_0[_S104 + 1U])));

#line 228
    }

#line 228
    return _S105;
}


#line 467
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, KernelContext_0 thread* kernelContext_22)
{

#line 477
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

#line 494
    uint slot_1 = 0U;
    for(;;)
    {

#line 495
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 495
            break;
        }
        uint o_9 = lo_1 + 17U + 12U * slot_1;

#line 497
        uint _S106 = slot_1;

#line 497
        float3 _S107 = (&(*slots_1)[_S106])->u_2;
        *(kernelContext_22->lightingOut_0+o_9) = (&(*slots_1)[_S106])->u_2.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 1U)) = _S107.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 2U)) = _S107.z;
        *(kernelContext_22->lightingOut_0+(o_9 + 3U)) = (&(*slots_1)[_S106])->w_4;
        *(kernelContext_22->lightingOut_0+(o_9 + 4U)) = (&(*slots_1)[_S106])->wr_0;

#line 502
        float3 _S108 = (&(*slots_1)[_S106])->s_6;
        *(kernelContext_22->lightingOut_0+(o_9 + 5U)) = (&(*slots_1)[_S106])->s_6.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 6U)) = _S108.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 7U)) = _S108.z;

#line 505
        float3 _S109 = (&(*slots_1)[_S106])->wdWi_0;
        *(kernelContext_22->lightingOut_0+(o_9 + 8U)) = (&(*slots_1)[_S106])->wdWi_0.x;
        *(kernelContext_22->lightingOut_0+(o_9 + 9U)) = _S109.y;
        *(kernelContext_22->lightingOut_0+(o_9 + 10U)) = _S109.z;
        *(kernelContext_22->lightingOut_0+(o_9 + 11U)) = (&(*slots_1)[_S106])->wdLit_0;

#line 495
        slot_1 = slot_1 + 1U;

#line 495
    }

#line 511
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], float device* materials_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 515
    bool isVolWater_0;

#line 515
    bool inWater_0;

#line 515
    bool promotedGuide_0;

#line 515
    bool hasSssVol_0;

#line 515
    bool inWater_1;

#line 515
    bool _S110;

#line 515
    bool _S111;

#line 515
    float3 directDiffuse_1;

#line 515
    float3 specular_2;

#line 515
    float3 wi_1;

#line 515
    float3 liRad_0;

#line 515
    float cWrap_0;

#line 515
    float visLit_1;

#line 515
    float visTotal_1;

#line 515
    float dist_0;

#line 515
    bool _S112;

#line 515
    float3 lSpec_0;

#line 515
    float3 lSpec_1;

#line 515
    thread KernelContext_0 kernelContext_23;

#line 515
    (&kernelContext_23)->params_0 = params_1;

#line 515
    (&kernelContext_23)->vbuffer_0 = vbuffer_1;

#line 515
    (&kernelContext_23)->envPixels_0 = envPixels_1;

#line 515
    (&kernelContext_23)->beautyOut_0 = beautyOut_1;

#line 515
    (&kernelContext_23)->texDirectOut_0 = texDirectOut_1;

#line 515
    (&kernelContext_23)->texIndirectOut_0 = texIndirectOut_1;

#line 515
    (&kernelContext_23)->texSpecOut_0 = texSpecOut_1;

#line 515
    (&kernelContext_23)->texEmissiveOut_0 = texEmissiveOut_1;

#line 515
    (&kernelContext_23)->lightingOut_0 = lightingOut_1;

#line 515
    (&kernelContext_23)->texGuideOut_0 = texGuideOut_1;

#line 515
    (&kernelContext_23)->texIdsOut_0 = texIdsOut_1;

#line 515
    (&kernelContext_23)->normalsOut_0 = normalsOut_1;

#line 515
    (&kernelContext_23)->albedoDepth_0 = albedoDepth_1;

#line 515
    (&kernelContext_23)->objectIds_0 = objectIds_1;

#line 515
    (&kernelContext_23)->materialIds_0 = materialIds_1;

#line 515
    (&kernelContext_23)->coverage_0 = coverage_1;

#line 515
    (&kernelContext_23)->motionOut_0 = motionOut_1;

#line 515
    (&kernelContext_23)->uvSdfOut_0 = uvSdfOut_1;

#line 515
    (&kernelContext_23)->tangentOut_0 = tangentOut_1;

#line 515
    (&kernelContext_23)->instances_0 = instances_1;

#line 515
    (&kernelContext_23)->indices_0 = indices_1;

#line 515
    (&kernelContext_23)->positions_0 = positions_1;

#line 515
    (&kernelContext_23)->uvs_0 = uvs_1;

#line 515
    (&kernelContext_23)->vnormals_0 = vnormals_1;

#line 515
    (&kernelContext_23)->materials_0 = materials_1;

#line 515
    (&kernelContext_23)->texHeap_0 = texHeap_1;

#line 515
    (&kernelContext_23)->prevPositions_0 = prevPositions_1;

#line 515
    (&kernelContext_23)->prevInstances_0 = prevInstances_1;

#line 515
    (&kernelContext_23)->vfaceSdf_0 = vfaceSdf_1;

#line 515
    (&kernelContext_23)->lights_0 = lights_1;

#line 515
    (&kernelContext_23)->scene_0 = scene_1;

#line 515
    (&kernelContext_23)->emitters_0 = emitters_1;

#line 515
    (&kernelContext_23)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S113 = tid_0.x;

#line 519
    bool writeLighting_0;

#line 519
    if(_S113 >= w_6)
    {

#line 519
        writeLighting_0 = true;

#line 519
    }
    else
    {

#line 519
        writeLighting_0 = (tid_0.y) >= h_5;

#line 519
    }

#line 519
    if(writeLighting_0)
    {

#line 520
        return;
    }
    uint _S114 = tid_0.y;

#line 522
    uint pixel_2 = _S114 * w_6 + _S113;
    bool skipLighting_0 = (&kernelContext_23)->params_0[47U] != 0U;
    bool _S115 = !skipLighting_0;

#line 524
    if(_S115)
    {

#line 524
        writeLighting_0 = (&kernelContext_23)->params_0[12U] != 0U;

#line 524
    }
    else
    {

#line 524
        writeLighting_0 = false;

#line 524
    }
    uint _S116 = max((&kernelContext_23)->params_0[48U], 1U);
    uint _S117 = max((&kernelContext_23)->params_0[49U], 1U);

#line 526
    float _S118 = pf_0(50U, &kernelContext_23);

#line 526
    float _S119 = pf_0(51U, &kernelContext_23);

#line 526
    float _S120 = pf_0(2U, &kernelContext_23);



    float aspect_3 = float(_S116) / float(_S117);
    bool _S121 = _S116 == w_6;

#line 531
    bool hasEnv_0;

#line 531
    if(_S121)
    {

#line 531
        hasEnv_0 = _S117 == h_5;

#line 531
    }
    else
    {

#line 531
        hasEnv_0 = false;

#line 531
    }

#line 531
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 532
        vbufCoord_0 = tid_0.xy;

#line 532
    }
    else
    {

#line 534
        uint _S122 = (_S113 * 2U + 1U) * _S116 / (2U * w_6);

#line 534
        uint _S123 = min(_S122, _S116 - 1U);
        uint _S124 = (_S114 * 2U + 1U) * _S117 / (2U * h_5);

#line 535
        vbufCoord_0 = uint2(_S123, min(_S124, _S117 - 1U));

#line 532
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S118, float(vbufCoord_0.y) + 0.5f - _S119);
    float2 pxUnjittered_0 = float2(float(_S113) + 0.5f, float(_S114) + 0.5f);

#line 537
    float _S125 = pf_0(24U, &kernelContext_23);

#line 537
    float _S126 = pf_0(28U, &kernelContext_23);

#line 537
    float _S127 = pf_0(32U, &kernelContext_23);
    float3 org_1 = float3(_S125, _S126, _S127);
    thread float3 camDir_1;

#line 539
    float3 _S128 = pixelRayDir_0(pxNativeRay_0, _S116, _S117, _S120, aspect_3, &camDir_1, &kernelContext_23);

    bool hasPrev_0 = (&kernelContext_23)->params_0[3U] != 0U;
    if((&kernelContext_23)->params_0[7U] > 0U)
    {

#line 542
        hasEnv_0 = (&kernelContext_23)->params_0[8U] > 0U;

#line 542
    }
    else
    {

#line 542
        hasEnv_0 = false;

#line 542
    }

#line 542
    float _S129 = pf_0(14U, &kernelContext_23);

#line 542
    float _S130 = pf_0(15U, &kernelContext_23);

#line 542
    float _S131 = pf_0(16U, &kernelContext_23);
    float3 sky_0 = float3(_S129, _S130, _S131);

    int3 _S132 = int3(int2(vbufCoord_0), int(0));

#line 545
    uint2 vis_0 = (((&kernelContext_23)->vbuffer_0).read(vec<uint,2>(((_S132)).xy), uint(((_S132)).z)).xy);


    uint _S133 = vis_0.x;

#line 548
    float2 motion_0;

#line 548
    float3 bg_0;

#line 548
    if(_S133 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 550
            float2 _S134 = projectPrevDir_0(_S128, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_23);

#line 550
            motion_0 = _S134;

#line 550
        }
        else
        {

#line 550
            motion_0 = float2(0.0f) ;

#line 550
        }
        if(_S115)
        {
            float3 _S135 = float3(0.0f) ;
            if((&kernelContext_23)->params_0[11U] == 0U)
            {

#line 555
                if(hasEnv_0)
                {

#line 555
                    float3 _S136 = envRadiance_0(_S128, &kernelContext_23);

#line 555
                    bg_0 = _S136;

#line 555
                }
                else
                {

#line 555
                    bg_0 = sky_0;

#line 555
                }

#line 554
            }
            else
            {

#line 554
                bg_0 = _S135;

#line 554
            }

            uint _S137 = 3U * pixel_2;

#line 556
            *((&kernelContext_23)->beautyOut_0+_S137) = bg_0.x;
            *((&kernelContext_23)->beautyOut_0+(_S137 + 1U)) = bg_0.y;
            *((&kernelContext_23)->beautyOut_0+(_S137 + 2U)) = bg_0.z;
            uint2 _S138 = tid_0.xy;

#line 559
            (&kernelContext_23)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S138);
            float4 _S139 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 560
            (&kernelContext_23)->texIndirectOut_0.write(_S139,_S138);
            (&kernelContext_23)->texSpecOut_0.write(_S139,_S138);
            (&kernelContext_23)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S138);
            if(writeLighting_0)
            {

#line 563
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_23);

#line 563
            }

#line 551
        }

#line 566
        uint2 _S140 = tid_0.xy;

#line 566
        (&kernelContext_23)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S140);
        (&kernelContext_23)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S140);
        uint _S141 = 3U * pixel_2;

#line 568
        *((&kernelContext_23)->normalsOut_0+_S141) = 0.0f;
        uint _S142 = _S141 + 1U;

#line 569
        *((&kernelContext_23)->normalsOut_0+_S142) = 0.0f;
        uint _S143 = _S141 + 2U;

#line 570
        *((&kernelContext_23)->normalsOut_0+_S143) = 0.0f;
        uint _S144 = 4U * pixel_2;

#line 571
        *((&kernelContext_23)->albedoDepth_0+_S144) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S144 + 1U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S144 + 2U)) = 0.0f;
        *((&kernelContext_23)->albedoDepth_0+(_S144 + 3U)) = 0.0f;
        *((&kernelContext_23)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_23)->coverage_0+pixel_2) = 0.0f;
        uint _S145 = 2U * pixel_2;

#line 578
        *((&kernelContext_23)->motionOut_0+_S145) = motion_0.x;
        *((&kernelContext_23)->motionOut_0+(_S145 + 1U)) = motion_0.y;
        *((&kernelContext_23)->uvSdfOut_0+_S141) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S142) = 0.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S143) = -1.0f;
        *((&kernelContext_23)->tangentOut_0+_S141) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S142) = 0.0f;
        *((&kernelContext_23)->tangentOut_0+_S143) = 0.0f;
        return;
    }

#line 592
    uint inst_1 = _S133 * 16U;
    uint vo_1 = (&kernelContext_23)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_23)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_23)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 32U;

    uint i0_0 = (&kernelContext_23)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_23)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_23)->indices_0[tri_1 + 2U] + vo_1;

    uint _S146 = inst_1 + 4U;

#line 602
    float3 _S147 = vertexPos_0(i0_0, &kernelContext_23);

#line 602
    float3 _S148 = transformPoint_0(_S146, _S147, &kernelContext_23);

#line 602
    float3 _S149 = vertexPos_0(i1_0, &kernelContext_23);

#line 602
    float3 _S150 = transformPoint_0(_S146, _S149, &kernelContext_23);

#line 602
    float3 _S151 = vertexPos_0(i2_0, &kernelContext_23);

#line 602
    float3 _S152 = transformPoint_0(_S146, _S151, &kernelContext_23);


    float3 e1_1 = _S150 - _S148;
    float3 e2_1 = _S152 - _S148;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S153 = intersectTriPlane_0(org_1, _S128, _S148, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 614
    float3 _S154 = float3(b0_0) ;

#line 614
    float3 _S155 = float3(b1_2) ;

#line 614
    float3 _S156 = float3(b2_3) ;

    float3 p_3 = _S154 * _S148 + _S155 * _S150 + _S156 * _S152;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;


    thread float3 camDirX_0;

#line 620
    float3 _S157 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S116, _S117, _S120, aspect_3, &camDirX_0, &kernelContext_23);

#line 620
    thread float3 camDirY_0;

#line 620
    float3 _S158 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S116, _S117, _S120, aspect_3, &camDirY_0, &kernelContext_23);


    thread float tX_0;
    thread float2 baryX_0;
    bool okX_0 = intersectTriPlane_0(org_1, _S157, _S148, e1_1, e2_1, &tX_0, &baryX_0);

#line 623
    thread float tY_0;
    thread float2 baryY_0;

    bool okY_0 = intersectTriPlane_0(org_1, _S158, _S148, e1_1, e2_1, &tY_0, &baryY_0);

    uint _S159 = 2U * i0_0;

#line 628
    float2 uv0_1 = float2((&kernelContext_23)->uvs_0[_S159], (&kernelContext_23)->uvs_0[_S159 + 1U]);
    uint _S160 = 2U * i1_0;
    uint _S161 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_23)->uvs_0[_S160], (&kernelContext_23)->uvs_0[_S160 + 1U]) - uv0_1;
    float2 d2_0 = float2((&kernelContext_23)->uvs_0[_S161], (&kernelContext_23)->uvs_0[_S161 + 1U]) - uv0_1;
    float2 uv_1 = uv0_1 + float2(b1_2)  * d1_0 + float2(b2_3)  * d2_0;

#line 633
    float2 dUVdx_0;
    if(okX_0)
    {

#line 634
        dUVdx_0 = uv0_1 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_1;

#line 634
    }
    else
    {

#line 634
        dUVdx_0 = float2(0.0f) ;

#line 634
    }

#line 634
    float2 dUVdy_0;
    if(okY_0)
    {

#line 635
        dUVdy_0 = uv0_1 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_1;

#line 635
    }
    else
    {

#line 635
        dUVdy_0 = float2(0.0f) ;

#line 635
    }


    float lx_0 = length(dUVdx_0);
    if(lx_0 > 0.5f)
    {

#line 639
        dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 639
    }
    float ly_0 = length(dUVdy_0);
    if(ly_0 > 0.5f)
    {

#line 641
        dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 641
    }


    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S128)) <= 0.0f;
    if(outside_0)
    {

#line 646
        bg_0 = ng_1;

#line 646
    }
    else
    {

#line 646
        bg_0 = - ng_1;

#line 646
    }

#line 646
    float3 _S162 = vertexNormal_0(i0_0, &kernelContext_23);

    float3 _S163 = _S154 * _S162;

#line 648
    float3 _S164 = vertexNormal_0(i1_0, &kernelContext_23);

#line 648
    float3 _S165 = _S163 + _S155 * _S164;

#line 648
    float3 _S166 = vertexNormal_0(i2_0, &kernelContext_23);

#line 648
    float3 nsObj_0 = _S165 + _S156 * _S166;

#line 648
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 649
        float3 _S167 = transformNormal_0(_S146, nsObj_0, &kernelContext_23);

        float3 ns_1 = normalize(_S167);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 652
            ns_0 = - ns_1;

#line 652
        }
        else
        {

#line 652
            ns_0 = ns_1;

#line 652
        }

#line 649
    }
    else
    {

#line 649
        ns_0 = ng_1;

#line 649
    }

#line 649
    float3 n_5;

#line 655
    if(outside_0)
    {

#line 655
        n_5 = ns_0;

#line 655
    }
    else
    {

#line 655
        n_5 = - ns_0;

#line 655
    }

#line 660
    float3 albedo_1 = float3((&kernelContext_23)->materials_0[mi_1], (&kernelContext_23)->materials_0[mi_1 + 1U], (&kernelContext_23)->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint((&kernelContext_23)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_23)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_23)->materials_0[mi_1 + 13U]);
    float2 _S168 = float2(1.0f) ;
    float3 _S169 = float3(1.0f) ;

#line 666
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 667
        albedo_2 = albedo_1 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 667
    }
    else
    {

#line 667
        albedo_2 = albedo_1;

#line 667
    }

#line 667
    float2 texRM_0;

#line 673
    if(texMR_0 > 0U)
    {

#line 673
        texRM_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 673
    }
    else
    {

#line 673
        texRM_0 = _S168;

#line 673
    }

#line 673
    float3 texEmission_0;

#line 679
    if(texEm_0 > 0U)
    {

#line 679
        texEmission_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 679
    }
    else
    {

#line 679
        texEmission_0 = _S169;

#line 679
    }

#line 679
    bool fullGbuf_0;

#line 679
    float3 gbufNormal_0;

#line 679
    float3 n_6;

#line 685
    if(texNm_0 > 0U)
    {
        float _S170 = d1_0.x;

#line 687
        float _S171 = d2_0.y;

#line 687
        float _S172 = d2_0.x;

#line 687
        float _S173 = d1_0.y;

#line 687
        float det_0 = _S170 * _S171 - _S172 * _S173;

#line 687
        float3 _S174 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S171)  - e2_1 * float3(_S173) ) / _S174;
        float3 dPdv_0 = (e2_1 * float3(_S170)  - e1_1 * float3(_S172) ) / _S174;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 691
            fullGbuf_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 691
        }
        else
        {

#line 691
            fullGbuf_0 = false;

#line 691
        }

#line 691
        if(fullGbuf_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 695
                gbufNormal_0 = - bt_0;

#line 695
            }
            else
            {

#line 695
                gbufNormal_0 = bt_0;

#line 695
            }



            float3 nt_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S175 = mi_1 + 14U;

#line 700
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_23)->materials_0[_S175]))  * tg_1 + float3((nt_0.y * (&kernelContext_23)->materials_0[_S175]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 701
                n_6 = ns_2;

#line 701
            }
            else
            {

#line 701
                n_6 = - ns_2;

#line 701
            }

#line 691
        }
        else
        {

#line 691
            n_6 = n_5;

#line 691
        }

#line 685
    }
    else
    {

#line 685
        n_6 = n_5;

#line 685
    }

#line 706
    float sss_0 = (&kernelContext_23)->materials_0[mi_1 + 24U];

#line 712
    bool _S176 = sss_0 > 0.0010000000474974513f;

#line 712
    float3 nSss_0;

#line 712
    float3 sssRadNorm_0;

#line 712
    float sssWrap_0;

#line 712
    float sssDiffMax_0;

#line 712
    if(_S176)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_23)->materials_0[mi_1 + 25U], (&kernelContext_23)->materials_0[mi_1 + 26U], (&kernelContext_23)->materials_0[mi_1 + 27U]) * rsqrt(max(_S169 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S177 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_0 * (0.18000000715255737f + _S177 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S178 = normalize(mix(n_6, n_5, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 722
            gbufNormal_0 = normalize(mix(n_6, n_5, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 722
        }
        else
        {

#line 722
            gbufNormal_0 = n_6;

#line 722
        }



        float _S179 = clamp(sss_0 * (0.2199999988079071f + 0.55000001192092896f * _S177), 0.0f, 0.55000001192092896f);
        if(_S177 > 9.9999997473787516e-06f)
        {

#line 727
            ns_0 = sssDiffLen_0 / float3(_S177) ;

#line 727
        }
        else
        {

#line 727
            ns_0 = _S169;

#line 727
        }

#line 727
        nSss_0 = _S178;

#line 727
        sssWrap_0 = _S179;

#line 727
        sssDiffMax_0 = _S177;

#line 727
        sssRadNorm_0 = ns_0;

#line 712
    }
    else
    {

#line 712
        gbufNormal_0 = n_6;

#line 712
        nSss_0 = n_6;

#line 712
        sssWrap_0 = 0.0f;

#line 712
        sssDiffMax_0 = 0.0f;

#line 712
        sssRadNorm_0 = _S169;

#line 712
    }

#line 729
    float3 volAbs_0 = float3((&kernelContext_23)->materials_0[mi_1 + 28U], (&kernelContext_23)->materials_0[mi_1 + 29U], (&kernelContext_23)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_23)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_23)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_23)->materials_0[mi_1 + 23U]);
    if(texOp_0 > 0U)
    {

#line 734
        fullGbuf_0 = primOp_0 > 0.0f;

#line 734
    }
    else
    {

#line 734
        fullGbuf_0 = false;

#line 734
    }

#line 734
    float primOp_1;

#line 734
    if(fullGbuf_0)
    {

#line 734
        primOp_1 = primOp_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 734
    }
    else
    {

#line 734
        primOp_1 = primOp_0;

#line 734
    }

#line 740
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S128;
    float woN_0 = dot(n_6, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 744
        n_6 = normalize(n_6 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 744
    }



    float2 _S180 = float2(0.0f) ;
    if(hasPrev_0)
    {

#line 749
        float3 _S181 = prevVertexPos_0(i0_0, &kernelContext_23);

        float3 _S182 = _S154 * _S181;

#line 751
        float3 _S183 = prevVertexPos_0(i1_0, &kernelContext_23);

#line 751
        float3 _S184 = _S182 + _S155 * _S183;

#line 751
        float3 _S185 = prevVertexPos_0(i2_0, &kernelContext_23);

#line 751
        float3 _S186 = prevTransformPoint_0(_S133, _S184 + _S156 * _S185, &kernelContext_23);

#line 751
        float2 _S187 = projectPrevPoint_0(_S186, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_23);

#line 751
        motion_0 = _S187;

#line 749
    }
    else
    {

#line 749
        motion_0 = _S180;

#line 749
    }

#line 758
    float s0_0 = (&kernelContext_23)->vfaceSdf_0[i0_0];
    float s1_0 = (&kernelContext_23)->vfaceSdf_0[i1_0];
    float s2_1 = (&kernelContext_23)->vfaceSdf_0[i2_0];
    if(s0_0 >= 0.0f)
    {

#line 761
        fullGbuf_0 = s1_0 >= 0.0f;

#line 761
    }
    else
    {

#line 761
        fullGbuf_0 = false;

#line 761
    }

#line 761
    if(fullGbuf_0)
    {

#line 761
        fullGbuf_0 = s2_1 >= 0.0f;

#line 761
    }
    else
    {

#line 761
        fullGbuf_0 = false;

#line 761
    }

#line 761
    float faceSdf_0;

#line 761
    if(fullGbuf_0)
    {

#line 761
        faceSdf_0 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 761
    }
    else
    {

#line 761
        faceSdf_0 = -1.0f;

#line 761
    }


    float _S188 = d1_0.x;

#line 764
    float _S189 = d2_0.x;

#line 764
    float detT_0 = _S188 * d2_0.y - d1_0.y * _S189;
    float3 _S190 = float3(0.0f) ;

#line 765
    float3 tCand_0;
    if((abs(detT_0)) > 9.999999960041972e-13f)
    {

#line 766
        tCand_0 = (float3(_S188)  * e2_1 - float3(_S189)  * e1_1) / float3(detT_0) ;

#line 766
    }
    else
    {

#line 766
        tCand_0 = _S190;

#line 766
    }

    float3 tCand_1 = tCand_0 - gbufNormal_0 * float3(dot(tCand_0, gbufNormal_0)) ;

#line 768
    float3 directDiffuse_2;
    if((dot(tCand_1, tCand_1)) <= 9.999999960041972e-13f)
    {
        if((abs(gbufNormal_0.y)) < 0.89999997615814209f)
        {

#line 771
            directDiffuse_2 = float3(0.0f, 1.0f, 0.0f);

#line 771
        }
        else
        {

#line 771
            directDiffuse_2 = float3(1.0f, 0.0f, 0.0f);

#line 771
        }

#line 771
        tCand_0 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;

#line 769
    }
    else
    {

#line 769
        tCand_0 = tCand_1;

#line 769
    }

#line 774
    float3 strandTangent_0 = normalize(tCand_0);

#line 779
    if(_S121)
    {

#line 779
        fullGbuf_0 = _S117 == h_5;

#line 779
    }
    else
    {

#line 779
        fullGbuf_0 = false;

#line 779
    }
    uint _S191 = 4U * pixel_2;

#line 780
    *((&kernelContext_23)->albedoDepth_0+_S191) = albedo_2.x;
    uint _S192 = _S191 + 1U;

#line 781
    *((&kernelContext_23)->albedoDepth_0+_S192) = albedo_2.y;
    uint _S193 = _S191 + 2U;

#line 782
    *((&kernelContext_23)->albedoDepth_0+_S193) = albedo_2.z;
    uint _S194 = _S191 + 3U;

#line 783
    *((&kernelContext_23)->albedoDepth_0+_S194) = depth_0;
    uint _S195 = 2U * pixel_2;

#line 784
    *((&kernelContext_23)->motionOut_0+_S195) = motion_0.x;
    *((&kernelContext_23)->motionOut_0+(_S195 + 1U)) = motion_0.y;
    uint2 _S196 = tid_0.xy;

#line 786
    (&kernelContext_23)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S196);
    uint _S197 = _S133 + 1U;

#line 787
    uint _S198 = matIdx_0 + 1U;

#line 787
    (&kernelContext_23)->texIdsOut_0.write(uint4(_S197, _S198, int(0), int(0)),_S196);
    if(fullGbuf_0)
    {
        uint _S199 = 3U * pixel_2;

#line 790
        *((&kernelContext_23)->normalsOut_0+_S199) = gbufNormal_0.x;
        uint _S200 = _S199 + 1U;

#line 791
        *((&kernelContext_23)->normalsOut_0+_S200) = gbufNormal_0.y;
        uint _S201 = _S199 + 2U;

#line 792
        *((&kernelContext_23)->normalsOut_0+_S201) = gbufNormal_0.z;
        *((&kernelContext_23)->objectIds_0+pixel_2) = _S197;
        *((&kernelContext_23)->materialIds_0+pixel_2) = _S198;
        *((&kernelContext_23)->coverage_0+pixel_2) = 1.0f;
        *((&kernelContext_23)->uvSdfOut_0+_S199) = uv_1.x;
        *((&kernelContext_23)->uvSdfOut_0+_S200) = uv_1.y;
        *((&kernelContext_23)->uvSdfOut_0+_S201) = faceSdf_0;
        *((&kernelContext_23)->tangentOut_0+_S199) = strandTangent_0.x;
        *((&kernelContext_23)->tangentOut_0+_S200) = strandTangent_0.y;
        *((&kernelContext_23)->tangentOut_0+_S201) = strandTangent_0.z;

#line 788
    }

#line 804
    if(skipLighting_0)
    {

#line 805
        return;
    }

    float3 emission_2 = float3((&kernelContext_23)->materials_0[mi_1 + 3U], (&kernelContext_23)->materials_0[mi_1 + 4U], (&kernelContext_23)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_1 = (&kernelContext_23)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_0 = (&kernelContext_23)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_23)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_23)->materials_0[mi_1 + 9U];
    float _S202 = max(rough_0 * rough_0, 0.0010000000474974513f);

#line 813
    float eta_2;
    if(outside_0)
    {

#line 814
        eta_2 = ior_1;

#line 814
    }
    else
    {

#line 814
        eta_2 = 1.0f / ior_1;

#line 814
    }

    thread float3 T_0;

#line 816
    thread float3 B_0;
    basis_0(n_6, &T_0, &B_0);
    float _S203 = max(dot(wo_0, n_6), 9.9999997473787516e-05f);

#line 818
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S203);
    float fSel_1 = fresnelDielectric_0(_S203, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_1;
    (&surf_0)->alpha_3 = _S202;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 829
        primOp_1 = (&kernelContext_23)->materials_0[mi_1 + 15U];

#line 829
    }
    else
    {

#line 829
        primOp_1 = 0.0f;

#line 829
    }

#line 829
    (&surf_0)->coat_0 = primOp_1;
    uint _S204 = mi_1 + 16U;

#line 830
    (&surf_0)->coatAlpha_0 = max((&kernelContext_23)->materials_0[_S204] * (&kernelContext_23)->materials_0[_S204], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S203, 1.5f);
    if(outside_0)
    {

#line 832
        ns_0 = float3((&kernelContext_23)->materials_0[mi_1 + 18U], (&kernelContext_23)->materials_0[mi_1 + 19U], (&kernelContext_23)->materials_0[mi_1 + 20U]);

#line 832
    }
    else
    {

#line 832
        ns_0 = _S190;

#line 832
    }

#line 832
    (&surf_0)->sheenColor_0 = ns_0;
    float _S205 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S206 = max((&kernelContext_23)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S206 * _S206;
    if(_S205 > 0.0f)
    {

#line 836
        float _S207 = sheenAlbedo_0(_S203, _S206, &kernelContext_23);

#line 836
        primOp_1 = _S205 * _S207;

#line 836
    }
    else
    {

#line 836
        primOp_1 = 0.0f;

#line 836
    }

#line 836
    (&surf_0)->sheenP_0 = primOp_1;

#line 843
    thread array<SlotAccum_0, int(4)> slots_2;

#line 843
    uint k_1 = 0U;
    for(;;)
    {

#line 844
        if(k_1 < 4U)
        {
        }
        else
        {

#line 844
            break;
        }

#line 844
        uint _S208 = k_1;

        (&slots_2[_S208])->u_2 = _S190;
        (&slots_2[_S208])->w_4 = 0.0f;
        (&slots_2[_S208])->wr_0 = 0.0f;
        (&slots_2[_S208])->s_6 = _S190;
        (&slots_2[_S208])->wdWi_0 = _S190;
        (&slots_2[_S208])->wdLit_0 = 0.0f;

#line 844
        k_1 = k_1 + 1U;

#line 844
    }

#line 844
    float3 _S209 = vertexNormal_0(i0_0, &kernelContext_23);

#line 844
    float3 _S210 = transformNormal_0(_S146, _S209, &kernelContext_23);

#line 844
    float3 _S211 = vertexNormal_0(i1_0, &kernelContext_23);

#line 844
    float3 _S212 = transformNormal_0(_S146, _S211, &kernelContext_23);

#line 844
    float3 _S213 = vertexNormal_0(i2_0, &kernelContext_23);

#line 844
    float3 _S214 = transformNormal_0(_S146, _S213, &kernelContext_23);

#line 844
    float3 _S215 = float3(9.9999997473787516e-05f) ;

#line 855
    float3 _S216 = shadingPointOffset_0(p_3, _S148, _S150, _S152, _S210, _S212, _S214, b1_2, b2_3, bg_0) + bg_0 * _S215;

#line 855
    uint _S217 = recvMask_0(_S133, &kernelContext_23);



    uint _S218 = (&kernelContext_23)->params_0[5U];

#line 859
    uint li_0 = 0U;

#line 859
    directDiffuse_2 = _S190;

#line 859
    float3 specular_3 = _S190;

#line 859
    float visTotal_2 = 0.0f;

#line 859
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 860
        if(li_0 < _S218)
        {
        }
        else
        {

#line 860
            break;
        }
        uint o_10 = li_0 * 16U;
        uint kind_0 = (&kernelContext_23)->lights_0[o_10];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 865
            isVolWater_0 = !writeLighting_0;

#line 865
        }
        else
        {

#line 865
            isVolWater_0 = false;

#line 865
        }

#line 865
        if(isVolWater_0)
        {

#line 866
            li_0 = li_0 + 1U;

#line 860
            continue;
        }

#line 867
        if(((&kernelContext_23)->lights_0[o_10 + 14U] & _S217) == 0U)
        {

#line 868
            li_0 = li_0 + 1U;

#line 860
            continue;
        }

#line 870
        float3 col_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 7U]))));



        if(kind_0 == 1U)
        {

#line 875
            inWater_0 = true;

#line 875
        }
        else
        {

#line 875
            inWater_0 = virt_0;

#line 875
        }

#line 875
        if(inWater_0)
        {

#line 875
            wi_1 = - normalize(vec_0);

#line 875
            dist_0 = 1.00000001504746622e+30f;

#line 875
            liRad_0 = col_0;

#line 875
        }
        else
        {

#line 883
            float3 toL_0 = vec_0 - p_3;
            float _S219 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S219);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S219) ;
            uint _S220 = o_10 + 15U;

#line 888
            if((&kernelContext_23)->lights_0[_S220] != 0U)
            {

#line 888
                float _S221 = iesFactor_0((&kernelContext_23)->lights_0[_S220] - 1U, - wi_2, &kernelContext_23);

#line 888
                liRad_0 = liRad_1 * float3(_S221) ;

#line 888
            }
            else
            {

#line 888
                liRad_0 = liRad_1;

#line 888
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_23)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_23)->lights_0[o_10 + 12U]))));

#line 893
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 890
            }
            else
            {

#line 890
                wi_1 = liRad_0;

#line 890
            }

#line 874
            float3 _S222 = wi_1;

#line 874
            wi_1 = wi_2;

#line 874
            dist_0 = dist_1;

#line 874
            liRad_0 = _S222;
        }

#line 897
        float c_2 = dot(n_6, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S176)
        {

#line 899
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 899
        }
        else
        {

#line 899
            cWrap_0 = max(c_2, 0.0f);

#line 899
        }
        if(_S176)
        {

#line 900
            promotedGuide_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 900
        }
        else
        {

#line 900
            promotedGuide_0 = false;

#line 900
        }

#line 900
        if(promotedGuide_0)
        {

#line 900
            hasSssVol_0 = outside_0;

#line 900
        }
        else
        {

#line 900
            hasSssVol_0 = false;

#line 900
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S223 = c_2 > 0.0f;

#line 902
        if(_S223)
        {

#line 902
            inWater_1 = true;

#line 902
        }
        else
        {

#line 902
            if(hasSssVol_0)
            {

#line 902
                inWater_1 = cWrap_0 > 0.0f;

#line 902
            }
            else
            {

#line 902
                inWater_1 = false;

#line 902
            }

#line 902
        }

#line 902
        if(inWater_1)
        {

#line 902
            float _S224 = shadowTransmittance_0(_S216, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_23);


            thread Lobes_0 l_2;
            (&l_2)->diffuse_0 = _S190;
            (&l_2)->specular_0 = _S190;
            if(_S223)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 910
                thread Surface_0 _S225 = surf_0;

#line 910
                Lobes_0 _S226 = evalLobes_0(&_S225, woL_1, wiL_1, &kernelContext_23);
                l_2 = _S226;

#line 908
            }

#line 913
            if(hasSssVol_0)
            {

#line 913
                _S110 = cWrap_0 > 0.0f;

#line 913
            }
            else
            {

#line 913
                _S110 = false;

#line 913
            }

#line 913
            if(_S110)
            {

                (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S169, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 913
            }

#line 918
            float3 cd_0 = (&l_2)->diffuse_0 * liRad_0;
            float3 cs_0 = (&l_2)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 920
                float3 _S227 = float3(_S224) ;


                float3 specular_4 = specular_3 + cs_0 * _S227;

#line 923
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S227;

#line 923
                specular_2 = specular_4;

#line 920
            }
            else
            {

#line 920
                directDiffuse_1 = directDiffuse_2;

#line 920
                specular_2 = specular_3;

#line 920
            }

#line 925
            if(writeLighting_0)
            {

#line 925
                _S111 = _S223;

#line 925
            }
            else
            {

#line 925
                _S111 = false;

#line 925
            }

#line 925
            if(_S111)
            {
                if(virt_0)
                {

#line 927
                    visLit_1 = 0.0f;

#line 927
                }
                else
                {

#line 927
                    visLit_1 = lum_0(cd_0 + cs_0);

#line 927
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S224 * visLit_1;

#line 929
                float3 _S228 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_23)->lights_0[o_10 + 13U], cd_0 / _S228, cs_0 / _S228, wi_1, _S224, _S224 * c_2);

#line 930
                visTotal_1 = visTotal_3;

#line 930
                visLit_1 = visLit_3;

#line 925
            }
            else
            {

#line 925
                visTotal_1 = visTotal_2;

#line 925
                visLit_1 = visLit_2;

#line 925
            }

#line 902
        }
        else
        {

#line 902
            directDiffuse_1 = directDiffuse_2;

#line 902
            specular_2 = specular_3;

#line 902
            visTotal_1 = visTotal_2;

#line 902
            visLit_1 = visLit_2;

#line 902
        }

#line 902
        directDiffuse_2 = directDiffuse_1;

#line 902
        specular_3 = specular_2;

#line 902
        visTotal_2 = visTotal_1;

#line 902
        visLit_2 = visLit_1;

#line 860
        li_0 = li_0 + 1U;

#line 860
    }

#line 936
    uint emitterCount_0 = (&kernelContext_23)->params_0[6U];

#line 936
    float3 curOrg_0;

#line 936
    float3 waterBodyColor_0;

#line 936
    float lEta_0;

#line 936
    uint layer_1;

#line 936
    uint sli_0;
    if(emitterCount_0 > 0U)
    {
        uint _S229 = pixel_2 * 1973U + (&kernelContext_23)->params_0[4U] * 9277U + 26699U;
        if(emitterCount_0 <= 8U)
        {

#line 940
            isVolWater_0 = emitterCount_0 <= (max((&kernelContext_23)->params_0[45U], 1U));

#line 940
        }
        else
        {

#line 940
            isVolWater_0 = false;

#line 940
        }

#line 940
        if(isVolWater_0)
        {

            uint _S230 = (&kernelContext_23)->params_0[45U] / emitterCount_0;

#line 943
            uint _S231 = max(_S230, 1U);
            float _S232 = 1.0f / float(_S231);

#line 944
            layer_1 = 0U;
            for(;;)
            {

#line 945
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 945
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_0 + 14U]))) & _S217) == 0U)
                {

#line 949
                    layer_1 = layer_1 + 1U;

#line 945
                    continue;
                }



                float3 a_4 = float3((&kernelContext_23)->emitters_0[e_0], (&kernelContext_23)->emitters_0[e_0 + 1U], (&kernelContext_23)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_23)->emitters_0[e_0 + 3U], (&kernelContext_23)->emitters_0[e_0 + 4U], (&kernelContext_23)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_23)->emitters_0[e_0 + 6U], (&kernelContext_23)->emitters_0[e_0 + 7U], (&kernelContext_23)->emitters_0[e_0 + 8U]);
                float3 _S233 = float3((&kernelContext_23)->emitters_0[e_0 + 9U], (&kernelContext_23)->emitters_0[e_0 + 10U], (&kernelContext_23)->emitters_0[e_0 + 11U]);
                float _S234 = (&kernelContext_23)->emitters_0[e_0 + 12U];
                float3 _S235 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 955
                sli_0 = 0U;

#line 955
                directDiffuse_1 = directDiffuse_2;

#line 955
                specular_2 = specular_3;

#line 955
                cWrap_0 = visTotal_2;

#line 955
                visLit_1 = visLit_2;

                for(;;)
                {

#line 957
                    if(sli_0 < _S231)
                    {
                    }
                    else
                    {

#line 957
                        break;
                    }

                    float u2_0 = hash01_0(_S229 + layer_1 * 67U + sli_0 * 257U);
                    float su_0 = sqrt(hash01_0(_S229 + layer_1 * 31U + sli_0 * 131U));

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_3;
                    float _S236 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S236);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_6, wi_3);
                    float cosl_0 = abs(dot(_S235, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 969
                        isVolWater_0 = cosl_0 > 9.9999997473787516e-06f;

#line 969
                    }
                    else
                    {

#line 969
                        isVolWater_0 = false;

#line 969
                    }

#line 969
                    if(isVolWater_0)
                    {

#line 969
                        float _S237 = shadowTransmittance_0(_S216, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_23);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 972
                        thread Surface_0 _S238 = surf_0;

#line 972
                        Lobes_0 _S239 = evalLobes_0(&_S238, woL_1, wiL_2, &kernelContext_23);

#line 972
                        float3 _S240 = float3((_S234 * cosl_0 / _S236 * _S232)) ;


                        float3 cd_1 = _S239.diffuse_0 * _S233 * _S240;
                        float3 cs_1 = _S239.specular_0 * _S233 * _S240;
                        if(_S237 > 0.0f)
                        {

#line 977
                            float3 _S241 = float3(_S237) ;


                            float3 specular_5 = specular_2 + cs_1 * _S241;

#line 980
                            curOrg_0 = directDiffuse_1 + cd_1 * _S241;

#line 980
                            waterBodyColor_0 = specular_5;

#line 977
                        }
                        else
                        {

#line 977
                            curOrg_0 = directDiffuse_1;

#line 977
                            waterBodyColor_0 = specular_2;

#line 977
                        }

#line 982
                        if(writeLighting_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_1);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S237 * vv_0;

#line 986
                            float3 _S242 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S242, cs_1 / _S242, wi_3, _S237, _S237 * cosi_1);

#line 987
                            visTotal_1 = visTotal_4;

#line 987
                            lEta_0 = visLit_4;

#line 982
                        }
                        else
                        {

#line 982
                            visTotal_1 = cWrap_0;

#line 982
                            lEta_0 = visLit_1;

#line 982
                        }

#line 982
                        directDiffuse_1 = curOrg_0;

#line 982
                        specular_2 = waterBodyColor_0;

#line 982
                        cWrap_0 = visTotal_1;

#line 982
                        visLit_1 = lEta_0;

#line 969
                    }

#line 957
                    sli_0 = sli_0 + 1U;

#line 957
                }

#line 957
                directDiffuse_2 = directDiffuse_1;

#line 957
                specular_3 = specular_2;

#line 957
                visTotal_2 = cWrap_0;

#line 957
                visLit_2 = visLit_1;

#line 945
                layer_1 = layer_1 + 1U;

#line 945
            }

#line 940
        }
        else
        {

#line 996
            uint _S243 = max((&kernelContext_23)->params_0[45U], 1U);
            float _S244 = 1.0f / float(_S243);

#line 997
            layer_1 = 0U;
            for(;;)
            {

#line 998
                if(layer_1 < _S243)
                {
                }
                else
                {

#line 998
                    break;
                }

                float u1_0 = hash01_0(_S229 + layer_1 * 193U + 17U);
                float u2_1 = hash01_0(_S229 + layer_1 * 389U + 53U);

                uint e_1 = sampleAlias_0((&kernelContext_23)->emitCdf_0, 0U, emitterCount_0, hash01_0(_S229 + layer_1 * 97U)) * 16U;
                if(((as_type<uint>(((&kernelContext_23)->emitters_0[e_1 + 14U]))) & _S217) == 0U)
                {

#line 1006
                    layer_1 = layer_1 + 1U;

#line 998
                    continue;
                }

#line 1007
                float3 a_5 = float3((&kernelContext_23)->emitters_0[e_1], (&kernelContext_23)->emitters_0[e_1 + 1U], (&kernelContext_23)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_23)->emitters_0[e_1 + 3U], (&kernelContext_23)->emitters_0[e_1 + 4U], (&kernelContext_23)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_23)->emitters_0[e_1 + 6U], (&kernelContext_23)->emitters_0[e_1 + 7U], (&kernelContext_23)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_23)->emitters_0[e_1 + 9U], (&kernelContext_23)->emitters_0[e_1 + 10U], (&kernelContext_23)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_23)->emitters_0[e_1 + 12U];
                float _S245 = max((&kernelContext_23)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_3;
                float _S246 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S246);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_6, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 1022
                    isVolWater_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1022
                }
                else
                {

#line 1022
                    isVolWater_0 = false;

#line 1022
                }

#line 1022
                if(isVolWater_0)
                {

#line 1022
                    float _S247 = shadowTransmittance_0(_S216, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_23);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 1025
                    thread Surface_0 _S248 = surf_0;

#line 1025
                    Lobes_0 _S249 = evalLobes_0(&_S248, woL_1, wiL_3, &kernelContext_23);

#line 1025
                    float3 _S250 = float3((area_0 * cosl_1 / (_S246 * _S245) * _S244)) ;


                    float3 cd_2 = _S249.diffuse_0 * le_0 * _S250;
                    float3 cs_2 = _S249.specular_0 * le_0 * _S250;
                    if(_S247 > 0.0f)
                    {

#line 1030
                        float3 _S251 = float3(_S247) ;


                        float3 specular_6 = specular_3 + cs_2 * _S251;

#line 1033
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S251;

#line 1033
                        specular_2 = specular_6;

#line 1030
                    }
                    else
                    {

#line 1030
                        directDiffuse_1 = directDiffuse_2;

#line 1030
                        specular_2 = specular_3;

#line 1030
                    }

#line 1035
                    if(writeLighting_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S247 * vv_1;

#line 1039
                        float3 _S252 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S252, cs_2 / _S252, wi_4, _S247, _S247 * cosi_2);

#line 1040
                        cWrap_0 = visTotal_5;

#line 1040
                        visLit_1 = visLit_5;

#line 1035
                    }
                    else
                    {

#line 1035
                        cWrap_0 = visTotal_2;

#line 1035
                        visLit_1 = visLit_2;

#line 1035
                    }

#line 1022
                }
                else
                {

#line 1022
                    directDiffuse_1 = directDiffuse_2;

#line 1022
                    specular_2 = specular_3;

#line 1022
                    cWrap_0 = visTotal_2;

#line 1022
                    visLit_1 = visLit_2;

#line 1022
                }

#line 1022
                directDiffuse_2 = directDiffuse_1;

#line 1022
                specular_3 = specular_2;

#line 1022
                visTotal_2 = cWrap_0;

#line 1022
                visLit_2 = visLit_1;

#line 998
                layer_1 = layer_1 + 1U;

#line 998
            }

#line 940
        }

#line 937
    }

#line 937
    float _S253 = pf_0(46U, &kernelContext_23);

#line 1049
    bool _S254 = _S253 > 0.0f;

#line 1049
    if(_S254)
    {

#line 1049
        if(hasEnv_0)
        {

#line 1049
            isVolWater_0 = true;

#line 1049
        }
        else
        {

#line 1049
            isVolWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1049
        }

#line 1049
    }
    else
    {

#line 1049
        isVolWater_0 = false;

#line 1049
    }

#line 1049
    if(isVolWater_0)
    {

        if(hasEnv_0)
        {

#line 1052
            float3 _S255 = envRadiance_0(n_6, &kernelContext_23);

#line 1052
            float3 _S256 = float3(0.5f)  * _S255;

#line 1052
            float3 _S257 = envRadiance_0(normalize(n_6 + T_0), &kernelContext_23);

#line 1052
            float3 _S258 = float3(0.25f) ;

#line 1052
            float3 _S259 = _S256 + _S258 * _S257;

#line 1052
            float3 _S260 = envRadiance_0(normalize(n_6 + B_0), &kernelContext_23);

#line 1052
            directDiffuse_1 = _S259 + _S258 * _S260;

#line 1052
        }
        else
        {

#line 1052
            directDiffuse_1 = sky_0;

#line 1052
        }

        float3 reflDir_0 = reflect(- wo_0, n_6);
        if(hasEnv_0)
        {

#line 1055
            float3 _S261 = envRadiance_0(reflDir_0, &kernelContext_23);

#line 1055
            specular_2 = _S261;

#line 1055
        }
        else
        {

#line 1055
            specular_2 = sky_0;

#line 1055
        }

#line 1055
        float3 _S262 = float3(_S253) ;

#line 1060
        float3 specular_7 = specular_3 + _S262 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_1) ), _S203) * float3((1.0f - rough_0 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S190, _S169) * specular_2;

#line 1060
        directDiffuse_1 = _S262 * float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1060
        specular_3 = specular_7;

#line 1049
    }
    else
    {

#line 1049
        directDiffuse_1 = _S190;

#line 1049
    }

#line 1049
    float3 emission_3;

#line 1066
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1068
            isVolWater_0 = outside_0;

#line 1068
        }
        else
        {

#line 1068
            isVolWater_0 = false;

#line 1068
        }


        if(_S253 <= 0.0f)
        {

#line 1071
            inWater_0 = !isVolWater_0;

#line 1071
        }
        else
        {

#line 1071
            inWater_0 = false;

#line 1071
        }

#line 1071
        if(inWater_0)
        {

#line 1071
            if(hasEnv_0)
            {

#line 1071
                inWater_0 = true;

#line 1071
            }
            else
            {

#line 1071
                inWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1071
            }

#line 1071
        }
        else
        {

#line 1071
            inWater_0 = false;

#line 1071
        }

#line 1071
        if(inWater_0)
        {

            if(hasEnv_0)
            {

#line 1074
                float3 _S263 = envRadiance_0(n_6, &kernelContext_23);

#line 1074
                float3 _S264 = float3(0.5f)  * _S263;

#line 1074
                float3 _S265 = envRadiance_0(normalize(n_6 + T_0), &kernelContext_23);

#line 1074
                float3 _S266 = float3(0.25f) ;

#line 1074
                float3 _S267 = _S264 + _S266 * _S265;

#line 1074
                float3 _S268 = envRadiance_0(normalize(n_6 + B_0), &kernelContext_23);

#line 1074
                specular_2 = _S267 + _S266 * _S268;

#line 1074
            }
            else
            {

#line 1074
                specular_2 = sky_0;

#line 1074
            }

#line 1074
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1071
        }

#line 1071
        float3 _S269 = float3(primOp_2) ;

#line 1079
        float3 directDiffuse_3 = directDiffuse_2 * _S269;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S269;
        float3 specular_8 = specular_3 * _S269;
        float3 emission_4 = emission_2 * _S269;
        float3 _S270 = float3((1.0f - primOp_2)) ;
        float3 _S271 = p_3 + _S128 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S272 = hitT_0;



        if(isVolWater_0)
        {

#line 1089
            sssWrap_0 = 1.0f;

#line 1089
        }
        else
        {

#line 1089
            sssWrap_0 = 0.0f;

#line 1089
        }

#line 1089
        float3 _S273 = float3(0.34000000357627869f) ;

#line 1089
        float3 _S274 = float3(0.05000000074505806f) ;

        float3 _S275 = ((_S169 - volAbs_0) * _S273 + _S274) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1093
            layer_1 = 0U;

            for(;;)
            {

#line 1095
                if(layer_1 < _S218)
                {
                }
                else
                {

#line 1095
                    specular_2 = _S190;

#line 1095
                    break;
                }
                uint so_0 = layer_1 * 16U;
                if((&kernelContext_23)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_23)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 7U])))));
                    float _S276 = sWi_0.y;

#line 1101
                    if(_S276 > 0.0f)
                    {

#line 1101
                        float _S277 = shadowTransmittance_0(p_3 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_23);

#line 1101
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_23)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S276 * _S277)) , _S190, float3(0.2800000011920929f) );

#line 1101
                    }
                    else
                    {

#line 1101
                        specular_2 = _S190;

#line 1101
                    }

#line 1107
                    break;
                }

#line 1095
                layer_1 = layer_1 + 1U;

#line 1095
            }

#line 1093
        }
        else
        {

#line 1093
            specular_2 = _S190;

#line 1093
        }

#line 1111
        if(hasEnv_0)
        {

#line 1111
            float3 _S278 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_23);

#line 1111
            bg_0 = _S278;

#line 1111
        }
        else
        {

#line 1111
            bg_0 = sky_0;

#line 1111
        }

#line 1111
        float3 _S279 = float3(0.045000001788139343f) ;

#line 1111
        float3 _S280 = float3(0.045000001788139343f) ;

#line 1111
        float3 _S281 = volAbs_0 * (_S279 * bg_0 + specular_2 + _S280);

#line 1111
        curOrg_0 = _S271;

#line 1111
        inWater_0 = isVolWater_0;

#line 1111
        waterBodyColor_0 = _S281;

#line 1111
        promotedGuide_0 = isVolWater_0;

#line 1111
        float3 waterSigmaA_0 = _S275;

#line 1111
        cWrap_0 = sssWrap_0;

#line 1111
        layer_1 = 0U;

#line 1111
        float3 remain_0 = _S270;

#line 1111
        directDiffuse_1 = indirectDiffuse_1;

#line 1111
        emission_3 = emission_4;

#line 1111
        visLit_1 = _S272;

#line 1111
        directDiffuse_2 = directDiffuse_3;

#line 1111
        specular_3 = specular_8;

        for(;;)
        {

#line 1113
            if(layer_1 < 4U)
            {

#line 1113
                isVolWater_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1113
            }
            else
            {

#line 1113
                isVolWater_0 = false;

#line 1113
            }

#line 1113
            if(isVolWater_0)
            {
            }
            else
            {

#line 1113
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S128;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_23)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1122
                bool _S282 = ((&cq_0)->next());

#line 1122
                if(_S282)
                {
                }
                else
                {

#line 1122
                    break;
                }

#line 1122
            }
            uint _S283 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1123
            if(_S283 != 1U)
            {
                if(inWater_0)
                {

#line 1125
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1125
                }
                else
                {


                    if((&kernelContext_23)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1132
                            float3 _S284 = envRadiance_0(_S128, &kernelContext_23);

#line 1132
                            bg_0 = _S284;

#line 1132
                        }
                        else
                        {

#line 1132
                            bg_0 = sky_0;

#line 1132
                        }

#line 1132
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1130
                    }

#line 1125
                }

#line 1134
                if(!promotedGuide_0)
                {
                    (&kernelContext_23)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S196);
                    (&kernelContext_23)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S196);

#line 1137
                    cWrap_0 = 0.0f;

#line 1134
                }

#line 1140
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visLit_1 + stepT_0;

#line 1147
            float3 _S285 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S128 * _S285;
            float3 _S286 = lP_0 + _S128 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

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

            uint _S287 = 2U * li0_0;

#line 1163
            float2 luv0_0 = float2((&kernelContext_23)->uvs_0[_S287], (&kernelContext_23)->uvs_0[_S287 + 1U]);
            uint _S288 = 2U * li1_0;
            uint _S289 = 2U * li2_0;
            float2 ld1_0 = float2((&kernelContext_23)->uvs_0[_S288], (&kernelContext_23)->uvs_0[_S288 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_23)->uvs_0[_S289], (&kernelContext_23)->uvs_0[_S289 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_23)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1172
                hasSssVol_0 = opL_0 > 0.0f;

#line 1172
            }
            else
            {

#line 1172
                hasSssVol_0 = false;

#line 1172
            }

#line 1172
            if(hasSssVol_0)
            {

#line 1172
                visTotal_1 = opL_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1172
            }
            else
            {

#line 1172
                visTotal_1 = opL_0;

#line 1172
            }

#line 1178
            float opL_1 = clamp(visTotal_1, 0.0f, 1.0f);
            if(opL_1 < 0.004999999888241291f)
            {

#line 1113
                uint _S290 = layer_1 + 1U;

#line 1113
                curOrg_0 = _S286;

#line 1113
                layer_1 = _S290;

#line 1113
                visLit_1 = curT_0;

#line 1113
                continue;
            }

#line 1113
            float3 remain_1;

#line 1113
            float3 indirectDiffuse_2;

#line 1182
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S285);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S169 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1187
                inWater_1 = false;

#line 1187
                remain_1 = remain_2;

#line 1187
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1182
            }
            else
            {

#line 1182
                inWater_1 = inWater_0;

#line 1182
                remain_1 = remain_0;

#line 1182
                indirectDiffuse_2 = directDiffuse_1;

#line 1182
            }

#line 1191
            uint _S291 = lInst_0 + 4U;

#line 1191
            float3 _S292 = vertexPos_0(li0_0, &kernelContext_23);

#line 1191
            float3 _S293 = transformPoint_0(_S291, _S292, &kernelContext_23);

#line 1191
            float3 _S294 = vertexPos_0(li1_0, &kernelContext_23);

#line 1191
            float3 _S295 = transformPoint_0(_S291, _S294, &kernelContext_23);

#line 1191
            float3 _S296 = vertexPos_0(li2_0, &kernelContext_23);

#line 1191
            float3 _S297 = transformPoint_0(_S291, _S296, &kernelContext_23);


            float3 le1_0 = _S295 - _S293;
            float3 le2_0 = _S297 - _S293;

            thread float ltX_0;
            thread float2 lbX_0;
            bool lokX_0 = intersectTriPlane_0(org_1, _S157, _S293, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1197
            thread float ltY_0;
            thread float2 lbY_0;

            bool lokY_0 = intersectTriPlane_0(org_1, _S158, _S293, le1_0, le2_0, &ltY_0, &lbY_0);

#line 1200
            float2 ldUVdx_0;
            if(lokX_0)
            {

#line 1201
                ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1201
            }
            else
            {

#line 1201
                ldUVdx_0 = _S180;

#line 1201
            }

#line 1201
            float2 ldUVdy_0;
            if(lokY_0)
            {

#line 1202
                ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1202
            }
            else
            {

#line 1202
                ldUVdy_0 = _S180;

#line 1202
            }
            float llx_0 = length(ldUVdx_0);

#line 1203
            float2 ldUVdx_1;
            if(llx_0 > 0.5f)
            {

#line 1204
                ldUVdx_1 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1204
            }
            else
            {

#line 1204
                ldUVdx_1 = ldUVdx_0;

#line 1204
            }
            float lly_0 = length(ldUVdy_0);

#line 1205
            float2 ldUVdy_1;
            if(lly_0 > 0.5f)
            {

#line 1206
                ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1206
            }
            else
            {

#line 1206
                ldUVdy_1 = ldUVdy_0;

#line 1206
            }

            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S128)) <= 0.0f;

#line 1209
            float3 lNout_0;
            if(lOut_0)
            {

#line 1210
                lNout_0 = lNg_0;

#line 1210
            }
            else
            {

#line 1210
                lNout_0 = - lNg_0;

#line 1210
            }

#line 1210
            float3 _S298 = vertexNormal_0(li0_0, &kernelContext_23);

            float3 _S299 = float3(lb0_0)  * _S298;

#line 1212
            float3 _S300 = vertexNormal_0(li1_0, &kernelContext_23);

#line 1212
            float3 _S301 = _S299 + float3(lb1_0)  * _S300;

#line 1212
            float3 _S302 = vertexNormal_0(li2_0, &kernelContext_23);

#line 1212
            float3 lNsObj_0 = _S301 + float3(lb2_0)  * _S302;

#line 1212
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1213
                float3 _S303 = transformNormal_0(_S291, lNsObj_0, &kernelContext_23);

                float3 lNs_1 = normalize(_S303);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1216
                    lNs_0 = - lNs_1;

#line 1216
                }
                else
                {

#line 1216
                    lNs_0 = lNs_1;

#line 1216
                }

#line 1213
            }
            else
            {

#line 1213
                lNs_0 = lNg_0;

#line 1213
            }

#line 1213
            float3 lN_0;

#line 1219
            if(lOut_0)
            {

#line 1219
                lN_0 = lNs_0;

#line 1219
            }
            else
            {

#line 1219
                lN_0 = - lNs_0;

#line 1219
            }


            float3 lAlb_0 = float3((&kernelContext_23)->materials_0[lMi_0], (&kernelContext_23)->materials_0[lMi_0 + 1U], (&kernelContext_23)->materials_0[lMi_0 + 2U]);
            uint lTexBase_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_23)->materials_0[lMi_0 + 13U]);

#line 1226
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1229
                lAlb_1 = lAlb_0 * (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1229
            }
            else
            {

#line 1229
                lAlb_1 = lAlb_0;

#line 1229
            }

#line 1229
            float2 lTexRM_0;

            if(lTexMR_0 > 0U)
            {

#line 1231
                lTexRM_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).yz;

#line 1231
            }
            else
            {

#line 1231
                lTexRM_0 = _S168;

#line 1231
            }

#line 1231
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1233
                lTexEmCol_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1233
            }
            else
            {

#line 1233
                lTexEmCol_0 = _S169;

#line 1233
            }

#line 1233
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S304 = ld1_0.x;

#line 1237
                float _S305 = ld2_0.y;

#line 1237
                float _S306 = ld2_0.x;

#line 1237
                float _S307 = ld1_0.y;

#line 1237
                float detL_0 = _S304 * _S305 - _S306 * _S307;

#line 1237
                float3 _S308 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S305)  - le2_0 * float3(_S307) ) / _S308;
                float3 dPdvL_0 = (le2_0 * float3(_S304)  - le1_0 * float3(_S306) ) / _S308;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1241
                    _S110 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1241
                }
                else
                {

#line 1241
                    _S110 = false;

#line 1241
                }

#line 1241
                if(_S110)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1245
                        lN_1 = - btL_0;

#line 1245
                    }
                    else
                    {

#line 1245
                        lN_1 = btL_0;

#line 1245
                    }

                    float3 ntL_0 = (((&(&kernelContext_23)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_23)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S309 = lMi_0 + 14U;

#line 1248
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_23)->materials_0[_S309]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_23)->materials_0[_S309]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1249
                        bg_0 = lNs_2;

#line 1249
                    }
                    else
                    {

#line 1249
                        bg_0 = - lNs_2;

#line 1249
                    }

#line 1249
                    lN_1 = bg_0;

#line 1241
                }
                else
                {

#line 1241
                    lN_1 = lN_0;

#line 1241
                }

#line 1235
            }
            else
            {

#line 1235
                lN_1 = lN_0;

#line 1235
            }

#line 1252
            float lSss_0 = (&kernelContext_23)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_23)->materials_0[lMi_0 + 25U] + (&kernelContext_23)->materials_0[lMi_0 + 26U] + (&kernelContext_23)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S310 = lSss_0 > 0.0010000000474974513f;

#line 1256
            float3 lNsss_0;

#line 1256
            if(_S310)
            {

#line 1256
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1256
            }
            else
            {

#line 1256
                lNsss_0 = lN_1;

#line 1256
            }
            float _S311 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_23)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 28U], (&kernelContext_23)->materials_0[lMi_0 + 29U], (&kernelContext_23)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1261
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1262
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1262
            }
            else
            {

#line 1262
                lN_2 = lN_1;

#line 1262
            }


            thread float3 lT_0;

#line 1265
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S312 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1267
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S312);
            float lMetal_0 = (&kernelContext_23)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_23)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_23)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_23)->materials_0[lMi_0 + 9U];
            if(lOut_0)
            {

#line 1272
                lEta_0 = lIor_0;

#line 1272
            }
            else
            {

#line 1272
                lEta_0 = 1.0f / lIor_0;

#line 1272
            }
            float lFSel_0 = fresnelDielectric_0(_S312, lEta_0);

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

#line 1283
                sssWrap_0 = (&kernelContext_23)->materials_0[lMi_0 + 15U];

#line 1283
            }
            else
            {

#line 1283
                sssWrap_0 = 0.0f;

#line 1283
            }

#line 1283
            (&lSurf_0)->coat_0 = sssWrap_0;
            uint _S313 = lMi_0 + 16U;

#line 1284
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_23)->materials_0[_S313] * (&kernelContext_23)->materials_0[_S313], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = sssWrap_0 * fresnelDielectric_0(_S312, 1.5f);
            if(lOut_0)
            {

#line 1286
                bg_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 18U], (&kernelContext_23)->materials_0[lMi_0 + 19U], (&kernelContext_23)->materials_0[lMi_0 + 20U]);

#line 1286
            }
            else
            {

#line 1286
                bg_0 = _S190;

#line 1286
            }

#line 1286
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S314 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S315 = max((&kernelContext_23)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S315 * _S315;
            if(_S314 > 0.0f)
            {

#line 1290
                float _S316 = sheenAlbedo_0(_S312, _S315, &kernelContext_23);

#line 1290
                sssDiffMax_0 = _S314 * _S316;

#line 1290
            }
            else
            {

#line 1290
                sssDiffMax_0 = 0.0f;

#line 1290
            }

#line 1290
            (&lSurf_0)->sheenP_0 = sssDiffMax_0;

#line 1295
            float3 lEmit_0 = float3((&kernelContext_23)->materials_0[lMi_0 + 3U], (&kernelContext_23)->materials_0[lMi_0 + 4U], (&kernelContext_23)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S317 = lP_0 + lNout_0 * _S215;

#line 1296
            uint _S318 = recvMask_0(lInstIdx_0, &kernelContext_23);

#line 1296
            li_0 = 0U;

#line 1296
            float3 lDirect_0 = _S190;

#line 1296
            float3 lSpec_2 = _S190;


            for(;;)
            {

#line 1299
                if(li_0 < _S218)
                {
                }
                else
                {

#line 1299
                    break;
                }
                uint o_11 = li_0 * 16U;
                uint kind_1 = (&kernelContext_23)->lights_0[o_11];
                if(kind_1 == 3U)
                {

#line 1303
                    _S110 = true;

#line 1303
                }
                else
                {

#line 1303
                    _S110 = ((&kernelContext_23)->lights_0[o_11 + 14U] & _S318) == 0U;

#line 1303
                }

#line 1303
                if(_S110)
                {

#line 1303
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1304
                    lSpec_2 = lSpec_0;

#line 1299
                    continue;
                }

#line 1305
                float3 col_1 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1310
                    wi_1 = - normalize(vec_1);

#line 1310
                    dist_0 = 1.00000001504746622e+30f;

#line 1310
                    liRad_0 = col_1;

#line 1310
                }
                else
                {

#line 1318
                    float3 toL_3 = vec_1 - lP_0;
                    float _S319 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S319);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S319) ;
                    uint _S320 = o_11 + 15U;

#line 1323
                    if((&kernelContext_23)->lights_0[_S320] != 0U)
                    {

#line 1323
                        float _S321 = iesFactor_0((&kernelContext_23)->lights_0[_S320] - 1U, - wi_5, &kernelContext_23);

#line 1323
                        wi_1 = liRad_2 * float3(_S321) ;

#line 1323
                    }
                    else
                    {

#line 1323
                        wi_1 = liRad_2;

#line 1323
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_23)->lights_0[o_11 + 8U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 9U]))), (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 11U]))) + (as_type<float>(((&kernelContext_23)->lights_0[o_11 + 12U]))));

#line 1328
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1325
                    }
                    else
                    {

#line 1325
                        liRad_0 = wi_1;

#line 1325
                    }

#line 1325
                    wi_1 = wi_5;

#line 1325
                    dist_0 = dist_4;

#line 1310
                }

#line 1332
                float c_3 = dot(lN_2, wi_1);

#line 1332
                float lcWrap_0;
                if(_S310)
                {

#line 1333
                    float _S322 = 1.0f + _S311;

#line 1333
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S311) / (_S322 * _S322));

#line 1333
                }
                else
                {

#line 1333
                    lcWrap_0 = max(c_3, 0.0f);

#line 1333
                }
                bool _S323 = c_3 > 0.0f;

#line 1334
                if(_S323)
                {

#line 1334
                    _S111 = true;

#line 1334
                }
                else
                {

#line 1334
                    if(_S310)
                    {

#line 1334
                        _S111 = lcWrap_0 > 0.0f;

#line 1334
                    }
                    else
                    {

#line 1334
                        _S111 = false;

#line 1334
                    }

#line 1334
                }

#line 1334
                if(_S111)
                {

#line 1334
                    float _S324 = shadowTransmittance_0(_S317, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_23);

#line 1334
                    float lLift_0;


                    if(_S310)
                    {

#line 1337
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1337
                    }
                    else
                    {

#line 1337
                        lLift_0 = 0.0f;

#line 1337
                    }

#line 1337
                    float dTr_0;
                    if(_S310)
                    {

#line 1338
                        dTr_0 = mix(_S324, max(_S324, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1338
                    }
                    else
                    {

#line 1338
                        dTr_0 = _S324;

#line 1338
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S190;
                    (&l_3)->specular_0 = _S190;
                    if(_S323)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1344
                        thread Surface_0 _S325 = lSurf_0;

#line 1344
                        Lobes_0 _S326 = evalLobes_0(&_S325, lWoL_0, wiL_4, &kernelContext_23);
                        l_3 = _S326;

#line 1342
                    }

#line 1347
                    if(_S310)
                    {

#line 1347
                        _S112 = lcWrap_0 > 0.0f;

#line 1347
                    }
                    else
                    {

#line 1347
                        _S112 = false;

#line 1347
                    }

#line 1347
                    if(_S112)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1347
                    }

#line 1353
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S324) ;

#line 1353
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1353
                    lSpec_1 = lSpec_3;

#line 1334
                }
                else
                {

#line 1334
                    lSpec_0 = lDirect_0;

#line 1334
                    lSpec_1 = lSpec_2;

#line 1334
                }

#line 1334
                lDirect_0 = lSpec_0;

#line 1334
                lSpec_0 = lSpec_1;

#line 1299
                li_0 = li_0 + 1U;

#line 1299
                lSpec_2 = lSpec_0;

#line 1299
            }

#line 1356
            if(_S254)
            {

#line 1356
                _S110 = true;

#line 1356
            }
            else
            {

#line 1356
                _S110 = promotedGuide_0;

#line 1356
            }

#line 1356
            if(_S110)
            {

#line 1356
                if(hasEnv_0)
                {

#line 1356
                    _S111 = true;

#line 1356
                }
                else
                {

#line 1356
                    _S111 = any(sky_0 > (float3(0.0f) ));

#line 1356
                }

#line 1356
            }
            else
            {

#line 1356
                _S111 = false;

#line 1356
            }

#line 1356
            if(_S111)
            {
                if(_S254)
                {

#line 1358
                    dist_0 = _S253;

#line 1358
                }
                else
                {

#line 1358
                    dist_0 = 0.75f;

#line 1358
                }

                if(hasEnv_0)
                {

#line 1360
                    float3 _S327 = envRadiance_0(lNsss_0, &kernelContext_23);

#line 1360
                    float3 _S328 = float3(0.5f)  * _S327;

#line 1360
                    float3 _S329 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_23);

#line 1360
                    float3 _S330 = float3(0.25f) ;

#line 1360
                    float3 _S331 = _S328 + _S330 * _S329;

#line 1360
                    float3 _S332 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_23);

#line 1360
                    wi_1 = _S331 + _S330 * _S332;

#line 1360
                }
                else
                {

#line 1360
                    wi_1 = sky_0;

#line 1360
                }

                if(hasEnv_0)
                {

#line 1362
                    float3 _S333 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_23);

#line 1362
                    liRad_0 = _S333;

#line 1362
                }
                else
                {

#line 1362
                    liRad_0 = sky_0;

#line 1362
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S312) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S190, _S169);

                float3 _S334 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S254)
                {

#line 1367
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1367
                }
                else
                {

#line 1367
                    lSpec_0 = lSpec_2;

#line 1367
                }

#line 1367
                wi_1 = _S334;

#line 1356
            }
            else
            {

#line 1356
                wi_1 = _S190;

#line 1356
                lSpec_0 = lSpec_2;

#line 1356
            }

#line 1371
            float3 wL_0 = remain_1 * float3(opL_1) ;
            float3 directDiffuse_4 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_1)) ;

            if(!promotedGuide_0)
            {

#line 1378
                if(opL_1 >= 0.34999999403953552f)
                {

#line 1378
                    _S112 = true;

#line 1378
                }
                else
                {

#line 1378
                    _S112 = lVolDens_0 > 0.0f;

#line 1378
                }

#line 1378
            }
            else
            {

#line 1378
                _S112 = false;

#line 1378
            }

#line 1378
            bool promotedGuide_1;

#line 1378
            if(_S112)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S310)
                {

#line 1381
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1381
                }
                else
                {

#line 1381
                    liRad_0 = lN_2;

#line 1381
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S269);
                *((&kernelContext_23)->albedoDepth_0+_S191) = compAlb_0.x;
                *((&kernelContext_23)->albedoDepth_0+_S192) = compAlb_0.y;
                *((&kernelContext_23)->albedoDepth_0+_S193) = compAlb_0.z;
                *((&kernelContext_23)->albedoDepth_0+_S194) = lDepth_0;
                (&kernelContext_23)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S196);
                uint _S335 = lInstIdx_0 + 1U;

#line 1388
                uint _S336 = lMatIdx_0 + 1U;

#line 1388
                (&kernelContext_23)->texIdsOut_0.write(uint4(_S335, _S336, int(0), int(0)),_S196);
                if(fullGbuf_0)
                {
                    uint _S337 = 3U * pixel_2;

#line 1391
                    *((&kernelContext_23)->normalsOut_0+_S337) = liRad_0.x;
                    *((&kernelContext_23)->normalsOut_0+(_S337 + 1U)) = liRad_0.y;
                    *((&kernelContext_23)->normalsOut_0+(_S337 + 2U)) = liRad_0.z;
                    *((&kernelContext_23)->objectIds_0+pixel_2) = _S335;
                    *((&kernelContext_23)->materialIds_0+pixel_2) = _S336;

#line 1389
                }

#line 1398
                if(lVolDens_0 > 0.0f)
                {

#line 1398
                    primOp_1 = lum_0(wL_0 / float3(max(opL_1, 0.0010000000474974513f)) );

#line 1398
                }
                else
                {

#line 1398
                    primOp_1 = lum_0(wL_0);

#line 1398
                }

#line 1398
                promotedGuide_1 = true;

#line 1398
                dist_0 = primOp_1;

#line 1378
            }
            else
            {

#line 1378
                promotedGuide_1 = promotedGuide_0;

#line 1378
                dist_0 = cWrap_0;

#line 1378
            }

#line 1378
            bool _S338;

#line 1401
            if(lVolDens_0 > 0.0f)
            {

#line 1401
                _S338 = lOut_0;

#line 1401
            }
            else
            {

#line 1401
                _S338 = false;

#line 1401
            }

#line 1401
            bool _S339;

#line 1401
            if(_S338)
            {

#line 1401
                _S339 = opL_1 < 0.99500000476837158f;

#line 1401
            }
            else
            {

#line 1401
                _S339 = false;

#line 1401
            }

#line 1401
            bool inWater_2;

#line 1401
            if(_S339)
            {

                float3 _S340 = ((_S169 - lVolAbs_0) * _S273 + _S274) * float3(lVolDens_0) ;

#line 1404
                sli_0 = 0U;

                for(;;)
                {

#line 1406
                    if(sli_0 < _S218)
                    {
                    }
                    else
                    {

#line 1406
                        liRad_0 = _S190;

#line 1406
                        break;
                    }
                    uint so_1 = sli_0 * 16U;
                    if((&kernelContext_23)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_23)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 7U])))));
                        float _S341 = sWi_1.y;

#line 1412
                        if(_S341 > 0.0f)
                        {

#line 1412
                            float _S342 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_23);

#line 1412
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_23)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_23)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_23)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S341 * _S342)) , _S190, float3(0.2800000011920929f) );

#line 1412
                        }
                        else
                        {

#line 1412
                            liRad_0 = _S190;

#line 1412
                        }

#line 1418
                        break;
                    }

#line 1406
                    sli_0 = sli_0 + 1U;

#line 1406
                }

#line 1421
                if(hasEnv_0)
                {

#line 1421
                    float3 _S343 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_23);

#line 1421
                    ns_0 = _S343;

#line 1421
                }
                else
                {

#line 1421
                    ns_0 = sky_0;

#line 1421
                }

#line 1421
                float3 _S344 = lVolAbs_0 * (_S279 * ns_0 + liRad_0 + _S280);

#line 1421
                inWater_2 = true;

#line 1421
                liRad_0 = _S344;

#line 1421
                lSpec_1 = _S340;

#line 1401
            }
            else
            {

#line 1401
                inWater_2 = inWater_1;

#line 1401
                liRad_0 = waterBodyColor_0;

#line 1401
                lSpec_1 = waterSigmaA_0;

#line 1401
            }

#line 1423
            if(opL_1 >= 0.99500000476837158f)
            {

#line 1423
                cWrap_0 = dist_0;

#line 1423
                directDiffuse_2 = directDiffuse_4;

#line 1423
                directDiffuse_1 = indirectDiffuse_4;

#line 1423
                specular_3 = specular_9;

#line 1423
                emission_3 = emission_5;
                break;
            }

#line 1424
            inWater_0 = inWater_2;

#line 1424
            waterBodyColor_0 = liRad_0;

#line 1424
            promotedGuide_0 = promotedGuide_1;

#line 1424
            waterSigmaA_0 = lSpec_1;

#line 1424
            cWrap_0 = dist_0;

#line 1424
            remain_0 = remain_3;

#line 1424
            directDiffuse_1 = indirectDiffuse_4;

#line 1424
            emission_3 = emission_5;

#line 1424
            directDiffuse_2 = directDiffuse_4;

#line 1424
            specular_3 = specular_9;

#line 1113
            uint _S290 = layer_1 + 1U;

#line 1113
            curOrg_0 = _S286;

#line 1113
            layer_1 = _S290;

#line 1113
            visLit_1 = curT_0;

#line 1113
        }

#line 1066
    }
    else
    {

#line 1066
        cWrap_0 = 1.0f;

#line 1066
        emission_3 = emission_2;

#line 1066
    }

#line 1428
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S345 = 3U * pixel_2;

#line 1429
    *((&kernelContext_23)->beautyOut_0+_S345) = total_0.x;
    *((&kernelContext_23)->beautyOut_0+(_S345 + 1U)) = total_0.y;
    *((&kernelContext_23)->beautyOut_0+(_S345 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1432
        visLit_1 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1432
    }
    else
    {

#line 1432
        visLit_1 = 1.0f;

#line 1432
    }
    (&kernelContext_23)->texDirectOut_0.write(float4(directDiffuse_2, visLit_1),_S196);
    (&kernelContext_23)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S196);
    (&kernelContext_23)->texSpecOut_0.write(float4(specular_3, 0.0f),_S196);
    (&kernelContext_23)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S196);

    if(writeLighting_0)
    {

#line 1438
        thread array<SlotAccum_0, int(4)> _S346 = slots_2;

#line 1438
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S346, &kernelContext_23);

#line 1438
    }

    return;
}

