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
            

#line 19 "shaders/aerion/resolve_direct.slang"
constant bool fc_writeLightingCompiled_0 [[function_constant(0)]];
constant bool writeLightingCompiled_0 = is_function_constant_defined(fc_writeLightingCompiled_0) ? fc_writeLightingCompiled_0 : true;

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


#line 31 "shaders/aerion/resolve_direct.slang"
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


#line 63
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 63
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 142
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 144
    float _S2 = pf_0(17U, kernelContext_1);

#line 144
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 145
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 147
    uint r_0 = 0U;
    for(;;)
    {

#line 148
        if(r_0 < 3U)
        {
        }
        else
        {

#line 148
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 150
        uint _S5 = r_0;

#line 150
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 151
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 151
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 151
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 151
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 148
        r_0 = r_0 + 1U;

#line 148
    }

#line 153
    return normalize(worldDir_0);
}


#line 175
float2 projectPrevDir_0(float3 worldDir_1, float w_1, float h_1, float aspect_1, float2 curPx_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 177
    uint r_1 = 0U;
    for(;;)
    {

#line 178
        if(r_1 < 3U)
        {
        }
        else
        {

#line 178
            break;
        }
        uint o_1 = 33U + 4U * r_1;

#line 180
        uint _S11 = r_1;

#line 180
        float _S12 = pf_0(o_1, kernelContext_2);
        float _S13 = _S12 * worldDir_1.x;

#line 181
        float _S14 = pf_0(o_1 + 1U, kernelContext_2);

#line 181
        float _S15 = _S13 + _S14 * worldDir_1.y;

#line 181
        float _S16 = pf_0(o_1 + 2U, kernelContext_2);

#line 181
        pc_0[_S11] = _S15 + _S16 * worldDir_1.z;

#line 178
        r_1 = r_1 + 1U;

#line 178
    }

#line 183
    if((pc_0.z) >= -9.99999997475242708e-07f)
    {

#line 184
        return float2(0.0f, 0.0f);
    }

#line 184
    float _S17 = pf_0(13U, kernelContext_2);


    float v_0 = pc_0.y / - pc_0.z;
    float _S18 = pc_0.x / - pc_0.z / (aspect_1 * _S17);

#line 188
    float _S19 = pf_0(19U, kernelContext_2);

#line 188
    float ndcX_0 = _S18 - _S19;
    float _S20 = v_0 / _S17;

#line 189
    float _S21 = pf_0(20U, kernelContext_2);

    return float2(0.5f * (ndcX_0 + 1.0f) * w_1, 0.5f * (1.0f - (_S20 - _S21)) * h_1) - curPx_0;
}


#line 241
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_3)
{
    uint o_2 = 3U * (j_0 * kernelContext_3->params_0[7U] + i_1);
    return float3(kernelContext_3->envPixels_0[o_2], kernelContext_3->envPixels_0[o_2 + 1U], kernelContext_3->envPixels_0[o_2 + 2U]);
}

float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_4)
{
    uint w_2 = kernelContext_4->params_0[7U];
    uint h_2 = kernelContext_4->params_0[8U];

#line 250
    float3 _S22 = envTexel_0(min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U), min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2)), h_2 - 1U), kernelContext_4);

#line 255
    return _S22;
}


#line 490
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 492
    uint i_2 = 0U;
    for(;;)
    {

#line 493
        if(i_2 < 12U)
        {
        }
        else
        {

#line 493
            break;
        }

#line 494
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 493
        i_2 = i_2 + 1U;

#line 493
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 497
    i_2 = 15U;
    for(;;)
    {

#line 498
        if(i_2 < 65U)
        {
        }
        else
        {

#line 498
            break;
        }

#line 499
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 498
        i_2 = i_2 + 1U;

#line 498
    }

    return;
}


#line 70
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 84
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_6)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 66
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_7)
{

#line 66
    uint _S23 = 3U * v_1;

#line 66
    return float3(kernelContext_7->positions_0[_S23], kernelContext_7->positions_0[_S23 + 1U], kernelContext_7->positions_0[_S23 + 2U]);
}


#line 93
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 194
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

#line 218
    float b1_0;

#line 218
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S25 / sum_0;

#line 222
        b1_0 = _S24 / sum_0;

#line 222
        b2_0 = b2_1;

#line 219
    }
    else
    {

#line 219
        b1_0 = _S24;

#line 219
        b2_0 = _S25;

#line 219
    }

#line 224
    return float2(b1_0, b2_0);
}


#line 68
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 68
    uint _S26 = 3U * v_3;

#line 68
    return float3(kernelContext_8->vnormals_0[_S26], kernelContext_8->vnormals_0[_S26 + 1U], kernelContext_8->vnormals_0[_S26 + 2U]);
}


#line 77
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 101
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S27 = xf_2->r1_0.xyz;

#line 103
    float3 _S28 = xf_2->r2_0.xyz;

#line 103
    float3 c0_1 = cross(_S27, _S28);
    float3 _S29 = xf_2->r0_0.xyz;

#line 104
    float s_1;

#line 104
    if((dot(_S29, c0_1)) < 0.0f)
    {

#line 104
        s_1 = -1.0f;

#line 104
    }
    else
    {

#line 104
        s_1 = 1.0f;

#line 104
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_1)  * c0_1;
    (&nx_0)->c1_0 = float3(s_1)  * cross(_S28, _S29);
    (&nx_0)->c2_0 = float3(s_1)  * cross(_S29, _S27);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_0, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 67
float3 prevVertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_9)
{

#line 67
    uint _S30 = 3U * v_4;

#line 67
    return float3(kernelContext_9->prevPositions_0[_S30], kernelContext_9->prevPositions_0[_S30 + 1U], kernelContext_9->prevPositions_0[_S30 + 2U]);
}


#line 122
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_10)
{
    uint _S31 = instIdx_0 * 12U;
    thread float3 r_2;

#line 125
    uint row_0 = 0U;
    for(;;)
    {

#line 126
        if(row_0 < 3U)
        {
        }
        else
        {

#line 126
            break;
        }
        uint o_3 = _S31 + 4U * row_0;
        r_2[row_0] = kernelContext_10->prevInstances_0[o_3] * p_1.x + kernelContext_10->prevInstances_0[o_3 + 1U] * p_1.y + kernelContext_10->prevInstances_0[o_3 + 2U] * p_1.z + kernelContext_10->prevInstances_0[o_3 + 3U];

#line 126
        row_0 = row_0 + 1U;

#line 126
    }

#line 134
    return r_2;
}


#line 156
float2 projectPrevPoint_0(float3 pPrevWorld_0, float w_3, float h_4, float aspect_2, float2 curPx_1, KernelContext_0 thread* kernelContext_11)
{
    thread float3 pc_1;

#line 158
    uint r_3 = 0U;
    for(;;)
    {

#line 159
        if(r_3 < 3U)
        {
        }
        else
        {

#line 159
            break;
        }
        uint o_4 = 33U + 4U * r_3;

#line 161
        uint _S32 = r_3;

#line 161
        float _S33 = pf_0(o_4, kernelContext_11);
        float _S34 = _S33 * pPrevWorld_0.x;

#line 162
        float _S35 = pf_0(o_4 + 1U, kernelContext_11);

#line 162
        float _S36 = _S34 + _S35 * pPrevWorld_0.y;

#line 162
        float _S37 = pf_0(o_4 + 2U, kernelContext_11);

#line 162
        float _S38 = _S36 + _S37 * pPrevWorld_0.z;

#line 162
        float _S39 = pf_0(o_4 + 3U, kernelContext_11);

#line 162
        pc_1[_S32] = _S38 + _S39;

#line 159
        r_3 = r_3 + 1U;

#line 159
    }

#line 164
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 165
        return float2(0.0f, 0.0f);
    }

#line 165
    float _S40 = pf_0(13U, kernelContext_11);


    float v_5 = pc_1.y / - pc_1.z;
    float _S41 = pc_1.x / - pc_1.z / (aspect_2 * _S40);

#line 169
    float _S42 = pf_0(19U, kernelContext_11);

#line 169
    float ndcX_1 = _S41 - _S42;
    float _S43 = v_5 / _S40;

#line 170
    float _S44 = pf_0(20U, kernelContext_11);

    return float2(0.5f * (ndcX_1 + 1.0f) * w_3, 0.5f * (1.0f - (_S43 - _S44)) * h_4) - curPx_1;
}


#line 310
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S45 = n_1.z;

#line 312
    float s_2;

#line 312
    if(_S45 >= 0.0f)
    {

#line 312
        s_2 = 1.0f;

#line 312
    }
    else
    {

#line 312
        s_2 = -1.0f;

#line 312
    }
    float a_1 = -1.0f / (s_2 + _S45);
    float _S46 = n_1.x;

#line 314
    float _S47 = n_1.y;

#line 314
    float k_0 = _S46 * _S47 * a_1;
    *t_2 = float3(1.0f + s_2 * _S46 * _S46 * a_1, s_2 * k_0, - s_2 * _S46);
    *b_1 = float3(k_0, s_2 + _S47 * _S47 * a_1, - _S47);
    return;
}


#line 299
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 303
        return 1.0f;
    }

#line 304
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S48 = eta_0 * cost_0;

#line 305
    float rs_0 = (cosi_0 - _S48) / (cosi_0 + _S48);
    float _S49 = eta_0 * cosi_0;

#line 306
    float rp_0 = (_S49 - cost_0) / (_S49 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 227
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_12)
{

#line 227
    return (as_type<float>((kernelContext_12->lights_0[kernelContext_12->params_0[5U] * 16U + i_3])));
}


#line 333
float sheenAlbedo_0(float cosO_0, float r_4, KernelContext_0 thread* kernelContext_13)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_4, 0.0f, 1.0f) * 15.0f;
    uint _S50 = min(uint(x_0), 14U);
    uint _S51 = min(uint(y_0), 14U);
    float fx_0 = x_0 - float(_S50);
    float fy_0 = y_0 - float(_S51);
    uint o_5 = 1024U + _S51 * 16U + _S50;

#line 341
    float _S52 = albedoAt_0(o_5, kernelContext_13);

#line 341
    float _S53 = albedoAt_0(o_5 + 1U, kernelContext_13);
    float a_2 = mix(_S52, _S53, fx_0);
    uint _S54 = o_5 + 16U;

#line 343
    float _S55 = albedoAt_0(_S54, kernelContext_13);

#line 343
    float _S56 = albedoAt_0(_S54 + 1U, kernelContext_13);
    return mix(a_2, mix(_S55, _S56, fx_0), fy_0);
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
    float3 _S57 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S57), 0.0f))  * _S57;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_1, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_1, float b2_2, float3 ng_0)
{

#line 20
    float3 _S58 = float3((1.0f - b1_1 - b2_2)) ;

#line 20
    float3 _S59 = float3(b1_1) ;

#line 20
    float3 _S60 = float3(b2_2) ;

#line 20
    float s_3;



    if((dot(_S58 * n0_0 + _S59 * n1_0 + _S60 * n2_0, ng_0)) < 0.0f)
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
    return p_2 + _S58 * terminatorLift_0(p_2 - p0_1, float3(s_3)  * n0_0) + _S59 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S60 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 228 "shaders/aerion/resolve_direct.slang"
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_14)
{

#line 228
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 16U + 5888U + 2U * inst_0];
}


#line 230
float iesFactor_0(uint po_0, float3 d_2, KernelContext_0 thread* kernelContext_15)
{
    uint n_3 = kernelContext_15->lights_0[po_0];
    if(n_3 == 0U)
    {

#line 234
        return 1.0f;
    }

#line 235
    float x_1 = clamp(acos(clamp(- d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_3 - 1U);
    uint _S61 = min(uint(x_1), n_3 - 2U);

    return mix((as_type<float>((kernelContext_15->lights_0[po_0 + 1U + _S61]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U + _S61]))), x_1 - float(_S61));
}


#line 411
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_16)
{
    uint _S62 = instIdx_1 * 16U;

#line 413
    uint mi_0 = kernelContext_16->instances_0[_S62 + 2U] * 32U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 415
    bool _S63;
    if(tex_0 > 0U)
    {

#line 416
        _S63 = op_0 > 0.0f;

#line 416
    }
    else
    {

#line 416
        _S63 = false;

#line 416
    }

#line 416
    float op_1;

#line 416
    if(_S63)
    {
        uint tri_0 = kernelContext_16->instances_0[_S62 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S62];



        uint _S64 = 2U * (kernelContext_16->indices_0[tri_0] + vo_0);

#line 423
        float2 uv0_0 = float2(kernelContext_16->uvs_0[_S64], kernelContext_16->uvs_0[_S64 + 1U]);
        uint _S65 = 2U * (kernelContext_16->indices_0[tri_0 + 1U] + vo_0);
        uint _S66 = 2U * (kernelContext_16->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_16->uvs_0[_S65], kernelContext_16->uvs_0[_S65 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_16->uvs_0[_S66], kernelContext_16->uvs_0[_S66 + 1U]) - uv0_0);

#line 426
        op_1 = op_0 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 416
    }
    else
    {

#line 416
        op_1 = op_0;

#line 416
    }

#line 431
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


#line 434 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{
    bool _S67 = kernelContext_17->params_0[9U] == 0U;

#line 436
    uint layer_0 = 0U;

#line 436
    float3 _S68 = o_6;

#line 436
    float _S69 = tmax_0;

#line 436
    float trans_0 = 1.0f;

    for(;;)
    {

#line 438
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 438
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S68;
        (&ray_0)->Direction_0 = d_3;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S69;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_17->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 447
            bool _S70 = ((&q_1)->next());

#line 447
            if(_S70)
            {
            }
            else
            {

#line 447
                break;
            }

#line 447
        }
        uint _S71 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 448
        if(_S71 != 1U)
        {

#line 449
            return trans_0;
        }

#line 450
        if(_S67)
        {

#line 451
            return 0.0f;
        }

#line 452
        uint _S72 = ((&q_1)->get_committed_instance_id());

#line 452
        uint _S73 = ((&q_1)->get_committed_primitive_id());

#line 452
        float2 _S74 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 452
        float _S75 = opacityAt_0(_S72, _S73, _S74, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S75, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 455
            return 0.0f;
        }

#line 456
        float _S76 = ((&q_1)->get_committed_distance());

#line 456
        float adv_0 = _S76 + 9.9999997473787516e-05f;
        float3 _S77 = _S68 + d_3 * float3(adv_0) ;
        float _S78 = _S69 - adv_0;
        if(_S78 <= 0.0f)
        {

#line 460
            return trans_1;
        }

#line 438
        layer_0 = layer_0 + 1U;

#line 438
        _S68 = _S77;

#line 438
        _S69 = _S78;

#line 438
        trans_0 = trans_1;

#line 438
    }

#line 462
    return 0.0f;
}


#line 285
float D_0(float hz_0, float alpha_0)
{
    float a2_0 = alpha_0 * alpha_0;
    float d_4 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_4 * d_4);
}


#line 278
float G1_0(float cosT_0, float alpha_1)
{
    float a2_1 = alpha_1 * alpha_1;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 292
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 319
float ggxAlbedo_0(float cosO_1, float alpha_2, KernelContext_0 thread* kernelContext_18)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_2), 0.0f, 1.0f) * 31.0f;
    uint _S79 = min(uint(x_2), 30U);
    uint _S80 = min(uint(y_1), 30U);
    float fx_1 = x_2 - float(_S79);
    float fy_1 = y_1 - float(_S80);
    uint o_7 = _S80 * 32U + _S79;

#line 327
    float _S81 = albedoAt_0(o_7, kernelContext_18);

#line 327
    float _S82 = albedoAt_0(o_7 + 1U, kernelContext_18);
    float a_3 = mix(_S81, _S82, fx_1);
    uint _S83 = o_7 + 32U;

#line 329
    float _S84 = albedoAt_0(_S83, kernelContext_18);

#line 329
    float _S85 = albedoAt_0(_S83 + 1U, kernelContext_18);
    return mix(a_3, mix(_S84, _S85, fx_1), fy_1);
}


#line 356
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


#line 379
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_19)
{
    if(kernelContext_19->params_0[10U] == 0U)
    {

#line 382
        return float3(1.0f) ;
    }

#line 382
    float _S86 = ggxAlbedo_0(cosO_2, s_4->alpha_3, kernelContext_19);
    float _S87 = max(_S86, 0.10000000149011612f);
    return float3(1.0f)  + s_4->albedo_0 * float3(((1.0f - _S87) / _S87)) ;
}


#line 347
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_4)
{
    float invA_0 = 1.0f / alpha_4;



    return (2.0f + invA_0) * pow(max(1.0f - hz_1 * hz_1, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 373
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 387
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_20)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S88 = max(dot(woL_0, hh_0), 0.0f);
    float _S89 = hh_0.z;

#line 391
    float _S90 = woL_0.z;

#line 391
    float _S91 = wiL_0.z;

#line 391
    float _S92 = 4.0f * _S90;

#line 391
    float core_0 = D_0(_S89, s_5->alpha_3) * G1_0(_S90, s_5->alpha_3) * G1_0(_S91, s_5->alpha_3) / _S92;

#line 391
    float _S93 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 393
    float _S94 = s_5->metallic_0;

#line 393
    float3 _S95 = s_5->albedo_0;
    float3 _S96 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S88);

#line 394
    float3 _S97 = multiscatterFactor_0(s_5, _S90, kernelContext_20);
    float _S98 = 1.0f - _S94;

#line 395
    float _S99 = 1.0f - _S93;

#line 394
    (&l_1)->specular_0 = _S96 * _S97 * float3(core_0)  + float3((_S98 * (_S93 * fresnelDielectric_0(_S88, s_5->eta_1) + _S99 * fresnelDielectric_0(_S88, s_5->ior_0)) * core_0)) ;

    (&l_1)->diffuse_0 = float3((_S98 * _S99 * (1.0f - s_5->fSel_0)))  * _S95 * float3((_S91 / 3.1415927410125732f)) ;

#line 396
    float _S100 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 397
        float3 _S101 = float3((1.0f - _S100)) ;

        (&l_1)->specular_0 = _S101 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S90, _S91, _S89, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S101;

#line 397
    }

#line 397
    float _S102 = s_5->coat_0;

#line 402
    if((s_5->coat_0) > 0.0f)
    {

#line 402
        float3 _S103 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S103 * (&l_1)->specular_0 + float3((_S102 * fresnelDielectric_0(_S88, 1.5f) * (D_0(_S89, s_5->coatAlpha_0) * G1_0(_S90, s_5->coatAlpha_0) * G1_0(_S91, s_5->coatAlpha_0) / _S92))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S103;

#line 402
    }

#line 408
    return l_1;
}


#line 64
float lum_0(float3 c_1)
{

#line 64
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 465
struct SlotAccum_0
{
    float3 u_2;
    float w_4;
    float wr_0;
    float3 s_6;
    float3 wdWi_0;
    float wdLit_0;
};

void accumSlot_0(array<SlotAccum_0, int(4)> thread* slots_0, uint slot_0, float3 u_3, float3 s_7, float3 wi_0, float lit_0, float r_5)
{

#line 475
    bool _S104;

    if(any(isnan(u_3)))
    {

#line 477
        _S104 = true;

#line 477
    }
    else
    {

#line 477
        _S104 = any(isinf(u_3));

#line 477
    }

#line 477
    if(_S104)
    {

#line 477
        _S104 = true;

#line 477
    }
    else
    {

#line 477
        _S104 = any(isnan(s_7));

#line 477
    }

#line 477
    if(_S104)
    {

#line 477
        _S104 = true;

#line 477
    }
    else
    {

#line 477
        _S104 = any(isinf(s_7));

#line 477
    }

#line 477
    if(_S104)
    {

#line 478
        return;
    }

#line 479
    uint _S105 = min(slot_0, 3U);
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S105])->u_2 = (&(*slots_0)[_S105])->u_2 + u_3;
    (&(*slots_0)[_S105])->w_4 = (&(*slots_0)[_S105])->w_4 + w_5;
    (&(*slots_0)[_S105])->wr_0 = (&(*slots_0)[_S105])->wr_0 + w_5 * r_5;
    (&(*slots_0)[_S105])->s_6 = (&(*slots_0)[_S105])->s_6 + s_7;
    (&(*slots_0)[_S105])->wdWi_0 = (&(*slots_0)[_S105])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S105])->wdLit_0 = (&(*slots_0)[_S105])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 266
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


#line 258
uint sampleAlias_0(float device* table_0, uint base_1, uint n_4, float u_4)
{
    float x_3 = u_4 * float(n_4);
    uint _S106 = min(uint(x_3), n_4 - 1U);

    uint _S107 = base_1 + 2U * _S106;

#line 263
    uint _S108;

#line 263
    if((x_3 - float(_S106)) < table_0[_S107])
    {

#line 263
        _S108 = _S106;

#line 263
    }
    else
    {

#line 263
        _S108 = (as_type<uint>((table_0[_S107 + 1U])));

#line 263
    }

#line 263
    return _S108;
}


#line 117
float3 transformPoint_0(uint base_2, float3 p_3, KernelContext_0 thread* kernelContext_21)
{

#line 117
    InstXform_0 _S109 = loadInstXform_0(base_2, kernelContext_21);

#line 117
    thread InstXform_0 _S110 = _S109;

#line 117
    float3 _S111 = xformPoint_0(&_S110, p_3);

    return _S111;
}


#line 137
float3 transformNormal_0(uint base_3, float3 n_5, KernelContext_0 thread* kernelContext_22)
{

#line 137
    InstXform_0 _S112 = loadInstXform_0(base_3, kernelContext_22);

#line 137
    thread InstXform_0 _S113 = _S112;

#line 137
    NormalXform_0 _S114 = makeNormalXform_0(&_S113);

#line 137
    thread NormalXform_0 _S115 = _S114;

#line 137
    float3 _S116 = xformNormal_0(&_S115, n_5);

    return _S116;
}


#line 502
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, KernelContext_0 thread* kernelContext_23)
{

#line 513
    uint lo_1 = 65U * pixel_1;
    *(kernelContext_23->lightingOut_0+lo_1) = directDiffuse_0.x;
    *(kernelContext_23->lightingOut_0+(lo_1 + 1U)) = directDiffuse_0.y;
    *(kernelContext_23->lightingOut_0+(lo_1 + 2U)) = directDiffuse_0.z;
    *(kernelContext_23->lightingOut_0+(lo_1 + 3U)) = indirectDiffuse_0.x;
    *(kernelContext_23->lightingOut_0+(lo_1 + 4U)) = indirectDiffuse_0.y;
    *(kernelContext_23->lightingOut_0+(lo_1 + 5U)) = indirectDiffuse_0.z;
    *(kernelContext_23->lightingOut_0+(lo_1 + 6U)) = specular_1.x;
    *(kernelContext_23->lightingOut_0+(lo_1 + 7U)) = specular_1.y;
    *(kernelContext_23->lightingOut_0+(lo_1 + 8U)) = specular_1.z;
    *(kernelContext_23->lightingOut_0+(lo_1 + 9U)) = 0.0f;
    *(kernelContext_23->lightingOut_0+(lo_1 + 10U)) = 0.0f;
    *(kernelContext_23->lightingOut_0+(lo_1 + 11U)) = 0.0f;
    *(kernelContext_23->lightingOut_0+(lo_1 + 12U)) = emission_1.x;
    *(kernelContext_23->lightingOut_0+(lo_1 + 13U)) = emission_1.y;
    *(kernelContext_23->lightingOut_0+(lo_1 + 14U)) = emission_1.z;
    *(kernelContext_23->lightingOut_0+(lo_1 + 15U)) = visLit_0;
    *(kernelContext_23->lightingOut_0+(lo_1 + 16U)) = visTotal_0;

#line 530
    uint slot_1 = 0U;
    for(;;)
    {

#line 531
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 531
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 534
            slot_1 = slot_1 + 1U;

#line 531
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 535
        uint _S117 = slot_1;

#line 535
        float3 _S118 = (&(*slots_1)[_S117])->u_2;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S117])->u_2.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S118.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S118.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S117])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S117])->wr_0;

#line 540
        float3 _S119 = (&(*slots_1)[_S117])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S117])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S119.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S119.z;

#line 543
        float3 _S120 = (&(*slots_1)[_S117])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S117])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S120.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S120.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S117])->wdLit_0;

#line 531
        slot_1 = slot_1 + 1U;

#line 531
    }

#line 549
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], float device* materials_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 553
    bool inWater_0;

#line 553
    bool promotedGuide_0;

#line 553
    bool hasSssVol_0;

#line 553
    bool inWater_1;

#line 553
    bool _S121;

#line 553
    bool _S122;

#line 553
    bool _S123;

#line 553
    float3 directDiffuse_1;

#line 553
    float3 specular_2;

#line 553
    float3 wi_1;

#line 553
    float3 liRad_0;

#line 553
    float cWrap_0;

#line 553
    float visLit_1;

#line 553
    float visTotal_1;

#line 553
    float dist_0;

#line 553
    float3 lSpec_0;

#line 553
    float3 lSpec_1;

#line 553
    thread KernelContext_0 kernelContext_24;

#line 553
    (&kernelContext_24)->params_0 = params_1;

#line 553
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 553
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 553
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 553
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 553
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 553
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 553
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 553
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 553
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 553
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 553
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 553
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 553
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 553
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 553
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 553
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 553
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 553
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 553
    (&kernelContext_24)->instances_0 = instances_1;

#line 553
    (&kernelContext_24)->indices_0 = indices_1;

#line 553
    (&kernelContext_24)->positions_0 = positions_1;

#line 553
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 553
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 553
    (&kernelContext_24)->materials_0 = materials_1;

#line 553
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 553
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 553
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 553
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 553
    (&kernelContext_24)->lights_0 = lights_1;

#line 553
    (&kernelContext_24)->scene_0 = scene_1;

#line 553
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 553
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S124 = tid_0.x;

#line 557
    bool writeLighting_0;

#line 557
    if(_S124 >= w_6)
    {

#line 557
        writeLighting_0 = true;

#line 557
    }
    else
    {

#line 557
        writeLighting_0 = (tid_0.y) >= h_5;

#line 557
    }

#line 557
    if(writeLighting_0)
    {

#line 558
        return;
    }
    uint _S125 = tid_0.y;

#line 560
    uint pixel_2 = _S125 * w_6 + _S124;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 563
        writeLighting_0 = !skipLighting_0;

#line 563
    }
    else
    {

#line 563
        writeLighting_0 = false;

#line 563
    }

#line 563
    if(writeLighting_0)
    {

#line 563
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 563
    }
    else
    {

#line 563
        writeLighting_0 = false;

#line 563
    }
    uint _S126 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S127 = max((&kernelContext_24)->params_0[49U], 1U);

#line 565
    float _S128 = pf_0(50U, &kernelContext_24);

#line 565
    float _S129 = pf_0(51U, &kernelContext_24);

#line 565
    float _S130 = pf_0(2U, &kernelContext_24);



    float aspect_3 = float(_S126) / float(_S127);
    bool _S131 = _S126 == w_6;

#line 570
    bool hasEnv_0;

#line 570
    if(_S131)
    {

#line 570
        hasEnv_0 = _S127 == h_5;

#line 570
    }
    else
    {

#line 570
        hasEnv_0 = false;

#line 570
    }

#line 570
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 571
        vbufCoord_0 = tid_0.xy;

#line 571
    }
    else
    {

#line 573
        uint _S132 = (_S124 * 2U + 1U) * _S126 / (2U * w_6);

#line 573
        uint _S133 = min(_S132, _S126 - 1U);
        uint _S134 = (_S125 * 2U + 1U) * _S127 / (2U * h_5);

#line 574
        vbufCoord_0 = uint2(_S133, min(_S134, _S127 - 1U));

#line 571
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S128, float(vbufCoord_0.y) + 0.5f - _S129);
    float2 pxUnjittered_0 = float2(float(_S124) + 0.5f, float(_S125) + 0.5f);

#line 576
    float _S135 = pf_0(24U, &kernelContext_24);

#line 576
    float _S136 = pf_0(28U, &kernelContext_24);

#line 576
    float _S137 = pf_0(32U, &kernelContext_24);
    float3 org_1 = float3(_S135, _S136, _S137);
    thread float3 camDir_1;

#line 578
    float3 _S138 = pixelRayDir_0(pxNativeRay_0, _S126, _S127, _S130, aspect_3, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 581
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 581
    }
    else
    {

#line 581
        hasEnv_0 = false;

#line 581
    }

#line 581
    float _S139 = pf_0(14U, &kernelContext_24);

#line 581
    float _S140 = pf_0(15U, &kernelContext_24);

#line 581
    float _S141 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S139, _S140, _S141);

    int3 _S142 = int3(int2(vbufCoord_0), int(0));

#line 584
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z)).xy);


    uint _S143 = vis_0.x;

#line 587
    float2 motion_0;

#line 587
    float3 bg_0;

#line 587
    if(_S143 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 589
            float2 _S144 = projectPrevDir_0(_S138, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 589
            motion_0 = _S144;

#line 589
        }
        else
        {

#line 589
            motion_0 = float2(0.0f) ;

#line 589
        }
        if(!skipLighting_0)
        {
            float3 _S145 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 594
                if(hasEnv_0)
                {

#line 594
                    float3 _S146 = envRadiance_0(_S138, &kernelContext_24);

#line 594
                    bg_0 = _S146;

#line 594
                }
                else
                {

#line 594
                    bg_0 = sky_0;

#line 594
                }

#line 593
            }
            else
            {

#line 593
                bg_0 = _S145;

#line 593
            }

            uint _S147 = 3U * pixel_2;

#line 595
            *((&kernelContext_24)->beautyOut_0+_S147) = bg_0.x;
            *((&kernelContext_24)->beautyOut_0+(_S147 + 1U)) = bg_0.y;
            *((&kernelContext_24)->beautyOut_0+(_S147 + 2U)) = bg_0.z;
            uint2 _S148 = tid_0.xy;

#line 598
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S148);
            float4 _S149 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 599
            (&kernelContext_24)->texIndirectOut_0.write(_S149,_S148);
            (&kernelContext_24)->texSpecOut_0.write(_S149,_S148);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S148);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 602
                writeLighting_0 = false;

#line 602
            }

#line 602
            if(writeLighting_0)
            {

#line 602
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 602
            }

#line 590
        }

#line 605
        uint2 _S150 = tid_0.xy;

#line 605
        (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S150);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S150);
        uint _S151 = 3U * pixel_2;

#line 607
        *((&kernelContext_24)->normalsOut_0+_S151) = 0.0f;
        uint _S152 = _S151 + 1U;

#line 608
        *((&kernelContext_24)->normalsOut_0+_S152) = 0.0f;
        uint _S153 = _S151 + 2U;

#line 609
        *((&kernelContext_24)->normalsOut_0+_S153) = 0.0f;
        uint _S154 = 4U * pixel_2;

#line 610
        *((&kernelContext_24)->albedoDepth_0+_S154) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S154 + 1U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S154 + 2U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S154 + 3U)) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        uint _S155 = 2U * pixel_2;

#line 617
        *((&kernelContext_24)->motionOut_0+_S155) = motion_0.x;
        *((&kernelContext_24)->motionOut_0+(_S155 + 1U)) = motion_0.y;
        if(needExtra_0)
        {
            *((&kernelContext_24)->uvSdfOut_0+_S151) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S152) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S153) = -1.0f;
            *((&kernelContext_24)->tangentOut_0+_S151) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S152) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S153) = 0.0f;

#line 619
        }

#line 628
        return;
    }

#line 634
    uint inst_1 = _S143 * 16U;
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 32U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 642
    InstXform_0 _S156 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 642
    float3 _S157 = vertexPos_0(i0_0, &kernelContext_24);

#line 642
    thread InstXform_0 _S158 = _S156;

#line 642
    float3 _S159 = xformPoint_0(&_S158, _S157);

#line 642
    float3 _S160 = vertexPos_0(i1_0, &kernelContext_24);

#line 642
    thread InstXform_0 _S161 = _S156;

#line 642
    float3 _S162 = xformPoint_0(&_S161, _S160);

#line 642
    float3 _S163 = vertexPos_0(i2_0, &kernelContext_24);

#line 642
    thread InstXform_0 _S164 = _S156;

#line 642
    float3 _S165 = xformPoint_0(&_S164, _S163);

#line 648
    float3 e1_1 = _S162 - _S159;
    float3 e2_1 = _S165 - _S159;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S166 = intersectTriPlane_0(org_1, _S138, _S159, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 657
    float3 _S167 = float3(b0_0) ;

#line 657
    float3 _S168 = float3(b1_2) ;

#line 657
    float3 _S169 = float3(b2_3) ;

    float3 p_4 = _S167 * _S159 + _S168 * _S162 + _S169 * _S165;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;


    thread float3 camDirX_0;

#line 663
    float3 _S170 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S126, _S127, _S130, aspect_3, &camDirX_0, &kernelContext_24);

#line 663
    thread float3 camDirY_0;

#line 663
    float3 _S171 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S126, _S127, _S130, aspect_3, &camDirY_0, &kernelContext_24);


    thread float tX_0;
    thread float2 baryX_0;
    bool okX_0 = intersectTriPlane_0(org_1, _S170, _S159, e1_1, e2_1, &tX_0, &baryX_0);

#line 666
    thread float tY_0;
    thread float2 baryY_0;

    bool okY_0 = intersectTriPlane_0(org_1, _S171, _S159, e1_1, e2_1, &tY_0, &baryY_0);

    uint _S172 = 2U * i0_0;

#line 671
    float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S172], (&kernelContext_24)->uvs_0[_S172 + 1U]);
    uint _S173 = 2U * i1_0;
    uint _S174 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_24)->uvs_0[_S173], (&kernelContext_24)->uvs_0[_S173 + 1U]) - uv0_1;
    float2 d2_0 = float2((&kernelContext_24)->uvs_0[_S174], (&kernelContext_24)->uvs_0[_S174 + 1U]) - uv0_1;
    float2 uv_1 = uv0_1 + float2(b1_2)  * d1_0 + float2(b2_3)  * d2_0;

#line 676
    float2 dUVdx_0;
    if(okX_0)
    {

#line 677
        dUVdx_0 = uv0_1 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_1;

#line 677
    }
    else
    {

#line 677
        dUVdx_0 = float2(0.0f) ;

#line 677
    }

#line 677
    float2 dUVdy_0;
    if(okY_0)
    {

#line 678
        dUVdy_0 = uv0_1 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_1;

#line 678
    }
    else
    {

#line 678
        dUVdy_0 = float2(0.0f) ;

#line 678
    }


    float lx_0 = length(dUVdx_0);
    if(lx_0 > 0.5f)
    {

#line 682
        dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 682
    }
    float ly_0 = length(dUVdy_0);
    if(ly_0 > 0.5f)
    {

#line 684
        dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 684
    }



    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S138)) <= 0.0f;
    if(outside_0)
    {

#line 690
        bg_0 = ng_1;

#line 690
    }
    else
    {

#line 690
        bg_0 = - ng_1;

#line 690
    }

#line 690
    float3 _S175 = vertexNormal_0(i0_0, &kernelContext_24);

#line 690
    float3 _S176 = vertexNormal_0(i1_0, &kernelContext_24);

#line 690
    float3 _S177 = vertexNormal_0(i2_0, &kernelContext_24);

#line 695
    float3 nsObj_0 = _S167 * _S175 + _S168 * _S176 + _S169 * _S177;
    float3 _S178 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 699
    float3 ns_0;

#line 699
    float3 wn0_0;

#line 699
    float3 wn1_0;

#line 699
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 700
        thread InstXform_0 _S179 = _S156;

#line 700
        NormalXform_0 _S180 = makeNormalXform_0(&_S179);

#line 700
        thread NormalXform_0 _S181 = _S180;

#line 700
        float3 _S182 = xformNormal_0(&_S181, _S175);

#line 700
        thread NormalXform_0 _S183 = _S180;

#line 700
        float3 _S184 = xformNormal_0(&_S183, _S176);

#line 700
        thread NormalXform_0 _S185 = _S180;

#line 700
        float3 _S186 = xformNormal_0(&_S185, _S177);

#line 706
        float3 ns_1 = normalize(_S167 * _S182 + _S168 * _S184 + _S169 * _S186);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 707
            ns_0 = - ns_1;

#line 707
        }
        else
        {

#line 707
            ns_0 = ns_1;

#line 707
        }

#line 707
        wn0_0 = _S182;

#line 707
        wn1_0 = _S184;

#line 707
        wn2_0 = _S186;

#line 700
    }
    else
    {

#line 700
        ns_0 = ng_1;

#line 700
        wn0_0 = _S178;

#line 700
        wn1_0 = _S178;

#line 700
        wn2_0 = _S178;

#line 700
    }

#line 700
    float3 n_6;

#line 710
    if(outside_0)
    {

#line 710
        n_6 = ns_0;

#line 710
    }
    else
    {

#line 710
        n_6 = - ns_0;

#line 710
    }

#line 715
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    float2 _S187 = float2(1.0f) ;
    float3 _S188 = float3(1.0f) ;

#line 721
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 722
        albedo_2 = albedo_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 722
    }
    else
    {

#line 722
        albedo_2 = albedo_1;

#line 722
    }

#line 722
    float2 texRM_0;

#line 728
    if(texMR_0 > 0U)
    {

#line 728
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 728
    }
    else
    {

#line 728
        texRM_0 = _S187;

#line 728
    }

#line 728
    float3 texEmission_0;

#line 734
    if(texEm_0 > 0U)
    {

#line 734
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 734
    }
    else
    {

#line 734
        texEmission_0 = _S188;

#line 734
    }

#line 734
    bool fullGbuf_0;

#line 734
    float3 gbufNormal_0;

#line 734
    float3 n_7;

#line 740
    if(texNm_0 > 0U)
    {
        float _S189 = d1_0.x;

#line 742
        float _S190 = d2_0.y;

#line 742
        float _S191 = d2_0.x;

#line 742
        float _S192 = d1_0.y;

#line 742
        float det_0 = _S189 * _S190 - _S191 * _S192;

#line 742
        float3 _S193 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S190)  - e2_1 * float3(_S192) ) / _S193;
        float3 dPdv_0 = (e2_1 * float3(_S189)  - e1_1 * float3(_S191) ) / _S193;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 746
            fullGbuf_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 746
        }
        else
        {

#line 746
            fullGbuf_0 = false;

#line 746
        }

#line 746
        if(fullGbuf_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 750
                gbufNormal_0 = - bt_0;

#line 750
            }
            else
            {

#line 750
                gbufNormal_0 = bt_0;

#line 750
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S194 = mi_1 + 14U;

#line 755
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S194]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S194]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 756
                n_7 = ns_2;

#line 756
            }
            else
            {

#line 756
                n_7 = - ns_2;

#line 756
            }

#line 746
        }
        else
        {

#line 746
            n_7 = n_6;

#line 746
        }

#line 740
    }
    else
    {

#line 740
        n_7 = n_6;

#line 740
    }

#line 761
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];

#line 767
    bool _S195 = sss_0 > 0.0010000000474974513f;

#line 767
    float3 nSss_0;

#line 767
    float3 sssRadNorm_0;

#line 767
    float sssWrap_0;

#line 767
    float sssDiffMax_0;

#line 767
    if(_S195)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S188 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S196 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_0 * (0.18000000715255737f + _S196 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S197 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 777
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 777
        }
        else
        {

#line 777
            gbufNormal_0 = n_7;

#line 777
        }



        float _S198 = clamp(sss_0 * (0.2199999988079071f + 0.55000001192092896f * _S196), 0.0f, 0.55000001192092896f);
        if(_S196 > 9.9999997473787516e-06f)
        {

#line 782
            ns_0 = sssDiffLen_0 / float3(_S196) ;

#line 782
        }
        else
        {

#line 782
            ns_0 = _S188;

#line 782
        }

#line 782
        nSss_0 = _S197;

#line 782
        sssWrap_0 = _S198;

#line 782
        sssDiffMax_0 = _S196;

#line 782
        sssRadNorm_0 = ns_0;

#line 767
    }
    else
    {

#line 767
        gbufNormal_0 = n_7;

#line 767
        nSss_0 = n_7;

#line 767
        sssWrap_0 = 0.0f;

#line 767
        sssDiffMax_0 = 0.0f;

#line 767
        sssRadNorm_0 = _S188;

#line 767
    }

#line 784
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[mi_1 + 23U]);
    if(texOp_0 > 0U)
    {

#line 789
        fullGbuf_0 = primOp_0 > 0.0f;

#line 789
    }
    else
    {

#line 789
        fullGbuf_0 = false;

#line 789
    }

#line 789
    float primOp_1;

#line 789
    if(fullGbuf_0)
    {

#line 789
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 789
    }
    else
    {

#line 789
        primOp_1 = primOp_0;

#line 789
    }

#line 795
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S138;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 799
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 799
    }



    float2 _S199 = float2(0.0f) ;
    if(hasPrev_0)
    {

#line 804
        float3 _S200 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S201 = _S167 * _S200;

#line 806
        float3 _S202 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 806
        float3 _S203 = _S201 + _S168 * _S202;

#line 806
        float3 _S204 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 806
        float3 _S205 = prevTransformPoint_0(_S143, _S203 + _S169 * _S204, &kernelContext_24);

#line 806
        float2 _S206 = projectPrevPoint_0(_S205, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 806
        motion_0 = _S206;

#line 804
    }
    else
    {

#line 804
        motion_0 = _S199;

#line 804
    }

#line 814
    if(_S131)
    {

#line 814
        fullGbuf_0 = _S127 == h_5;

#line 814
    }
    else
    {

#line 814
        fullGbuf_0 = false;

#line 814
    }
    uint _S207 = 4U * pixel_2;

#line 815
    *((&kernelContext_24)->albedoDepth_0+_S207) = albedo_2.x;
    uint _S208 = _S207 + 1U;

#line 816
    *((&kernelContext_24)->albedoDepth_0+_S208) = albedo_2.y;
    uint _S209 = _S207 + 2U;

#line 817
    *((&kernelContext_24)->albedoDepth_0+_S209) = albedo_2.z;
    uint _S210 = _S207 + 3U;

#line 818
    *((&kernelContext_24)->albedoDepth_0+_S210) = depth_0;
    uint _S211 = 2U * pixel_2;

#line 819
    *((&kernelContext_24)->motionOut_0+_S211) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S211 + 1U)) = motion_0.y;
    uint2 _S212 = tid_0.xy;

#line 821
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S212);
    uint _S213 = _S143 + 1U;

#line 822
    uint _S214 = matIdx_0 + 1U;

#line 822
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S213, _S214, int(0), int(0)),_S212);

#line 822
    bool isVolWater_0;

#line 822
    float3 directDiffuse_2;

#line 822
    float3 specular_3;

#line 822
    float eta_2;
    if(fullGbuf_0)
    {
        uint _S215 = 3U * pixel_2;

#line 825
        *((&kernelContext_24)->normalsOut_0+_S215) = gbufNormal_0.x;
        uint _S216 = _S215 + 1U;

#line 826
        float _S217 = gbufNormal_0.y;

#line 826
        *((&kernelContext_24)->normalsOut_0+_S216) = _S217;
        uint _S218 = _S215 + 2U;

#line 827
        *((&kernelContext_24)->normalsOut_0+_S218) = gbufNormal_0.z;
        *((&kernelContext_24)->objectIds_0+pixel_2) = _S213;
        *((&kernelContext_24)->materialIds_0+pixel_2) = _S214;
        *((&kernelContext_24)->coverage_0+pixel_2) = 1.0f;
        if(needExtra_0)
        {

            float s0_0 = (&kernelContext_24)->vfaceSdf_0[i0_0];
            float s1_0 = (&kernelContext_24)->vfaceSdf_0[i1_0];
            float s2_1 = (&kernelContext_24)->vfaceSdf_0[i2_0];
            if(s0_0 >= 0.0f)
            {

#line 837
                isVolWater_0 = s1_0 >= 0.0f;

#line 837
            }
            else
            {

#line 837
                isVolWater_0 = false;

#line 837
            }

#line 837
            if(isVolWater_0)
            {

#line 837
                isVolWater_0 = s2_1 >= 0.0f;

#line 837
            }
            else
            {

#line 837
                isVolWater_0 = false;

#line 837
            }

#line 837
            if(isVolWater_0)
            {

#line 837
                eta_2 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 837
            }
            else
            {

#line 837
                eta_2 = -1.0f;

#line 837
            }


            float _S219 = d1_0.x;

#line 840
            float _S220 = d2_0.x;

#line 840
            float detT_0 = _S219 * d2_0.y - d1_0.y * _S220;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 842
                directDiffuse_2 = (float3(_S219)  * e2_1 - float3(_S220)  * e1_1) / float3(detT_0) ;

#line 842
            }
            else
            {

#line 842
                directDiffuse_2 = _S178;

#line 842
            }

            float3 tCand_0 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S217)) < 0.89999997615814209f)
                {

#line 847
                    specular_3 = float3(0.0f, 1.0f, 0.0f);

#line 847
                }
                else
                {

#line 847
                    specular_3 = float3(1.0f, 0.0f, 0.0f);

#line 847
                }

#line 847
                directDiffuse_2 = specular_3 - gbufNormal_0 * float3(dot(specular_3, gbufNormal_0)) ;

#line 845
            }
            else
            {

#line 845
                directDiffuse_2 = tCand_0;

#line 845
            }

#line 850
            float3 strandTangent_0 = normalize(directDiffuse_2);

            *((&kernelContext_24)->uvSdfOut_0+_S215) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S216) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S218) = eta_2;
            *((&kernelContext_24)->tangentOut_0+_S215) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S216) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S218) = strandTangent_0.z;

#line 831
        }

#line 823
    }

#line 861
    if(skipLighting_0)
    {

#line 862
        return;
    }

    float3 emission_2 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_1 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_0 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S221 = max(rough_0 * rough_0, 0.0010000000474974513f);
    if(outside_0)
    {

#line 871
        eta_2 = ior_1;

#line 871
    }
    else
    {

#line 871
        eta_2 = 1.0f / ior_1;

#line 871
    }

    thread float3 T_0;

#line 873
    thread float3 B_0;
    basis_0(n_7, &T_0, &B_0);
    float _S222 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 875
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S222);
    float fSel_1 = fresnelDielectric_0(_S222, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_1;
    (&surf_0)->alpha_3 = _S221;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 886
        primOp_1 = (&kernelContext_24)->materials_0[mi_1 + 15U];

#line 886
    }
    else
    {

#line 886
        primOp_1 = 0.0f;

#line 886
    }

#line 886
    (&surf_0)->coat_0 = primOp_1;
    uint _S223 = mi_1 + 16U;

#line 887
    (&surf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S223] * (&kernelContext_24)->materials_0[_S223], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S222, 1.5f);
    if(outside_0)
    {

#line 889
        ns_0 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);

#line 889
    }
    else
    {

#line 889
        ns_0 = _S178;

#line 889
    }

#line 889
    (&surf_0)->sheenColor_0 = ns_0;
    float _S224 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S225 = max((&kernelContext_24)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S225 * _S225;
    if(_S224 > 0.0f)
    {

#line 893
        float _S226 = sheenAlbedo_0(_S222, _S225, &kernelContext_24);

#line 893
        primOp_1 = _S224 * _S226;

#line 893
    }
    else
    {

#line 893
        primOp_1 = 0.0f;

#line 893
    }

#line 893
    (&surf_0)->sheenP_0 = primOp_1;

#line 900
    thread array<SlotAccum_0, int(4)> slots_2;

#line 900
    uint li_0;
    if(writeLightingCompiled_0)
    {

#line 901
        li_0 = 0U;

        for(;;)
        {

#line 903
            if(li_0 < 4U)
            {
            }
            else
            {

#line 903
                break;
            }

#line 903
            uint _S227 = li_0;

            (&slots_2[_S227])->u_2 = _S178;
            (&slots_2[_S227])->w_4 = 0.0f;
            (&slots_2[_S227])->wr_0 = 0.0f;
            (&slots_2[_S227])->s_6 = _S178;
            (&slots_2[_S227])->wdWi_0 = _S178;
            (&slots_2[_S227])->wdLit_0 = 0.0f;

#line 903
            li_0 = li_0 + 1U;

#line 903
        }

#line 901
    }

#line 915
    if(hasSmoothNormals_0)
    {

#line 915
        ns_0 = shadingPointOffset_0(p_4, _S159, _S162, _S165, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 915
    }
    else
    {

#line 915
        ns_0 = p_4;

#line 915
    }

#line 915
    float3 _S228 = float3(9.9999997473787516e-05f) ;
    float3 _S229 = ns_0 + bg_0 * _S228;

#line 916
    uint _S230 = recvMask_0(_S143, &kernelContext_24);



    uint _S231 = (&kernelContext_24)->params_0[5U];

#line 920
    li_0 = 0U;

#line 920
    directDiffuse_2 = _S178;

#line 920
    specular_3 = _S178;

#line 920
    float visTotal_2 = 0.0f;

#line 920
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 921
        if(li_0 < _S231)
        {
        }
        else
        {

#line 921
            break;
        }
        uint o_9 = li_0 * 16U;
        uint kind_0 = (&kernelContext_24)->lights_0[o_9];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 926
            isVolWater_0 = !writeLighting_0;

#line 926
        }
        else
        {

#line 926
            isVolWater_0 = false;

#line 926
        }

#line 926
        if(isVolWater_0)
        {

#line 927
            li_0 = li_0 + 1U;

#line 921
            continue;
        }

#line 928
        if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S230) == 0U)
        {

#line 929
            li_0 = li_0 + 1U;

#line 921
            continue;
        }

#line 931
        float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));



        if(kind_0 == 1U)
        {

#line 936
            inWater_0 = true;

#line 936
        }
        else
        {

#line 936
            inWater_0 = virt_0;

#line 936
        }

#line 936
        if(inWater_0)
        {

#line 936
            wi_1 = - normalize(vec_0);

#line 936
            dist_0 = 1.00000001504746622e+30f;

#line 936
            liRad_0 = col_0;

#line 936
        }
        else
        {

#line 944
            float3 toL_0 = vec_0 - p_4;
            float _S232 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S232);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S232) ;
            uint _S233 = o_9 + 15U;

#line 949
            if((&kernelContext_24)->lights_0[_S233] != 0U)
            {

#line 949
                float _S234 = iesFactor_0((&kernelContext_24)->lights_0[_S233] - 1U, - wi_2, &kernelContext_24);

#line 949
                liRad_0 = liRad_1 * float3(_S234) ;

#line 949
            }
            else
            {

#line 949
                liRad_0 = liRad_1;

#line 949
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 954
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 951
            }
            else
            {

#line 951
                wi_1 = liRad_0;

#line 951
            }

#line 935
            float3 _S235 = wi_1;

#line 935
            wi_1 = wi_2;

#line 935
            dist_0 = dist_1;

#line 935
            liRad_0 = _S235;
        }

#line 958
        float c_2 = dot(n_7, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S195)
        {

#line 960
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 960
        }
        else
        {

#line 960
            cWrap_0 = max(c_2, 0.0f);

#line 960
        }
        if(_S195)
        {

#line 961
            promotedGuide_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 961
        }
        else
        {

#line 961
            promotedGuide_0 = false;

#line 961
        }

#line 961
        if(promotedGuide_0)
        {

#line 961
            hasSssVol_0 = outside_0;

#line 961
        }
        else
        {

#line 961
            hasSssVol_0 = false;

#line 961
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S236 = c_2 > 0.0f;

#line 963
        if(_S236)
        {

#line 963
            inWater_1 = true;

#line 963
        }
        else
        {

#line 963
            if(hasSssVol_0)
            {

#line 963
                inWater_1 = cWrap_0 > 0.0f;

#line 963
            }
            else
            {

#line 963
                inWater_1 = false;

#line 963
            }

#line 963
        }

#line 963
        if(inWater_1)
        {

#line 963
            float _S237 = shadowTransmittance_0(_S229, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


            thread Lobes_0 l_2;
            (&l_2)->diffuse_0 = _S178;
            (&l_2)->specular_0 = _S178;
            if(_S236)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 971
                thread Surface_0 _S238 = surf_0;

#line 971
                Lobes_0 _S239 = evalLobes_0(&_S238, woL_1, wiL_1, &kernelContext_24);
                l_2 = _S239;

#line 969
            }

#line 974
            if(hasSssVol_0)
            {

#line 974
                _S121 = cWrap_0 > 0.0f;

#line 974
            }
            else
            {

#line 974
                _S121 = false;

#line 974
            }

#line 974
            if(_S121)
            {

                (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S188, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 974
            }

#line 979
            float3 cd_0 = (&l_2)->diffuse_0 * liRad_0;
            float3 cs_0 = (&l_2)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 981
                float3 _S240 = float3(_S237) ;


                float3 specular_4 = specular_3 + cs_0 * _S240;

#line 984
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S240;

#line 984
                specular_2 = specular_4;

#line 981
            }
            else
            {

#line 981
                directDiffuse_1 = directDiffuse_2;

#line 981
                specular_2 = specular_3;

#line 981
            }

#line 986
            if(writeLightingCompiled_0)
            {

#line 986
                _S122 = writeLighting_0;

#line 986
            }
            else
            {

#line 986
                _S122 = false;

#line 986
            }

#line 986
            if(_S122)
            {

#line 986
                _S123 = _S236;

#line 986
            }
            else
            {

#line 986
                _S123 = false;

#line 986
            }

#line 986
            if(_S123)
            {
                if(virt_0)
                {

#line 988
                    visLit_1 = 0.0f;

#line 988
                }
                else
                {

#line 988
                    visLit_1 = lum_0(cd_0 + cs_0);

#line 988
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S237 * visLit_1;

#line 990
                float3 _S241 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S241, cs_0 / _S241, wi_1, _S237, _S237 * c_2);

#line 991
                visTotal_1 = visTotal_3;

#line 991
                visLit_1 = visLit_3;

#line 986
            }
            else
            {

#line 986
                visTotal_1 = visTotal_2;

#line 986
                visLit_1 = visLit_2;

#line 986
            }

#line 963
        }
        else
        {

#line 963
            directDiffuse_1 = directDiffuse_2;

#line 963
            specular_2 = specular_3;

#line 963
            visTotal_1 = visTotal_2;

#line 963
            visLit_1 = visLit_2;

#line 963
        }

#line 963
        directDiffuse_2 = directDiffuse_1;

#line 963
        specular_3 = specular_2;

#line 963
        visTotal_2 = visTotal_1;

#line 963
        visLit_2 = visLit_1;

#line 921
        li_0 = li_0 + 1U;

#line 921
    }

#line 997
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 997
    float3 curOrg_0;

#line 997
    float3 waterBodyColor_0;

#line 997
    float lEta_0;

#line 997
    uint layer_1;

#line 997
    uint sli_0;
    if(emitterCount_0 > 0U)
    {
        uint _S242 = pixel_2 * 1973U + (&kernelContext_24)->params_0[4U] * 9277U + 26699U;
        if(emitterCount_0 <= 8U)
        {

#line 1001
            isVolWater_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

#line 1001
        }
        else
        {

#line 1001
            isVolWater_0 = false;

#line 1001
        }

#line 1001
        if(isVolWater_0)
        {

            uint _S243 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1004
            uint _S244 = max(_S243, 1U);
            float _S245 = 1.0f / float(_S244);

#line 1005
            layer_1 = 0U;
            for(;;)
            {

#line 1006
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1006
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S230) == 0U)
                {

#line 1010
                    layer_1 = layer_1 + 1U;

#line 1006
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S246 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S247 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S248 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1016
                sli_0 = 0U;

#line 1016
                directDiffuse_1 = directDiffuse_2;

#line 1016
                specular_2 = specular_3;

#line 1016
                cWrap_0 = visTotal_2;

#line 1016
                visLit_1 = visLit_2;

                for(;;)
                {

#line 1018
                    if(sli_0 < _S244)
                    {
                    }
                    else
                    {

#line 1018
                        break;
                    }

                    float u2_0 = hash01_0(_S242 + layer_1 * 67U + sli_0 * 257U);
                    float su_0 = sqrt(hash01_0(_S242 + layer_1 * 31U + sli_0 * 131U));

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_4;
                    float _S249 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S249);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_7, wi_3);
                    float cosl_0 = abs(dot(_S248, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 1030
                        isVolWater_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1030
                    }
                    else
                    {

#line 1030
                        isVolWater_0 = false;

#line 1030
                    }

#line 1030
                    if(isVolWater_0)
                    {

#line 1030
                        float _S250 = shadowTransmittance_0(_S229, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 1033
                        thread Surface_0 _S251 = surf_0;

#line 1033
                        Lobes_0 _S252 = evalLobes_0(&_S251, woL_1, wiL_2, &kernelContext_24);

#line 1033
                        float3 _S253 = float3((_S247 * cosl_0 / _S249 * _S245)) ;


                        float3 cd_1 = _S252.diffuse_0 * _S246 * _S253;
                        float3 cs_1 = _S252.specular_0 * _S246 * _S253;
                        if(_S250 > 0.0f)
                        {

#line 1038
                            float3 _S254 = float3(_S250) ;


                            float3 specular_5 = specular_2 + cs_1 * _S254;

#line 1041
                            curOrg_0 = directDiffuse_1 + cd_1 * _S254;

#line 1041
                            waterBodyColor_0 = specular_5;

#line 1038
                        }
                        else
                        {

#line 1038
                            curOrg_0 = directDiffuse_1;

#line 1038
                            waterBodyColor_0 = specular_2;

#line 1038
                        }

#line 1043
                        if(writeLightingCompiled_0)
                        {

#line 1043
                            inWater_0 = writeLighting_0;

#line 1043
                        }
                        else
                        {

#line 1043
                            inWater_0 = false;

#line 1043
                        }

#line 1043
                        if(inWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_1);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S250 * vv_0;

#line 1047
                            float3 _S255 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S255, cs_1 / _S255, wi_3, _S250, _S250 * cosi_1);

#line 1048
                            visTotal_1 = visTotal_4;

#line 1048
                            lEta_0 = visLit_4;

#line 1043
                        }
                        else
                        {

#line 1043
                            visTotal_1 = cWrap_0;

#line 1043
                            lEta_0 = visLit_1;

#line 1043
                        }

#line 1043
                        directDiffuse_1 = curOrg_0;

#line 1043
                        specular_2 = waterBodyColor_0;

#line 1043
                        cWrap_0 = visTotal_1;

#line 1043
                        visLit_1 = lEta_0;

#line 1030
                    }

#line 1018
                    sli_0 = sli_0 + 1U;

#line 1018
                }

#line 1018
                directDiffuse_2 = directDiffuse_1;

#line 1018
                specular_3 = specular_2;

#line 1018
                visTotal_2 = cWrap_0;

#line 1018
                visLit_2 = visLit_1;

#line 1006
                layer_1 = layer_1 + 1U;

#line 1006
            }

#line 1001
        }
        else
        {

#line 1057
            uint _S256 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S257 = 1.0f / float(_S256);

#line 1058
            layer_1 = 0U;
            for(;;)
            {

#line 1059
                if(layer_1 < _S256)
                {
                }
                else
                {

#line 1059
                    break;
                }

                float u1_0 = hash01_0(_S242 + layer_1 * 193U + 17U);
                float u2_1 = hash01_0(_S242 + layer_1 * 389U + 53U);

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, hash01_0(_S242 + layer_1 * 97U)) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S230) == 0U)
                {

#line 1067
                    layer_1 = layer_1 + 1U;

#line 1059
                    continue;
                }

#line 1068
                float3 a_5 = float3((&kernelContext_24)->emitters_0[e_1], (&kernelContext_24)->emitters_0[e_1 + 1U], (&kernelContext_24)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_24)->emitters_0[e_1 + 3U], (&kernelContext_24)->emitters_0[e_1 + 4U], (&kernelContext_24)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_24)->emitters_0[e_1 + 6U], (&kernelContext_24)->emitters_0[e_1 + 7U], (&kernelContext_24)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_24)->emitters_0[e_1 + 9U], (&kernelContext_24)->emitters_0[e_1 + 10U], (&kernelContext_24)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_24)->emitters_0[e_1 + 12U];
                float _S258 = max((&kernelContext_24)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_4;
                float _S259 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S259);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_7, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 1083
                    isVolWater_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1083
                }
                else
                {

#line 1083
                    isVolWater_0 = false;

#line 1083
                }

#line 1083
                if(isVolWater_0)
                {

#line 1083
                    float _S260 = shadowTransmittance_0(_S229, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 1086
                    thread Surface_0 _S261 = surf_0;

#line 1086
                    Lobes_0 _S262 = evalLobes_0(&_S261, woL_1, wiL_3, &kernelContext_24);

#line 1086
                    float3 _S263 = float3((area_0 * cosl_1 / (_S259 * _S258) * _S257)) ;


                    float3 cd_2 = _S262.diffuse_0 * le_0 * _S263;
                    float3 cs_2 = _S262.specular_0 * le_0 * _S263;
                    if(_S260 > 0.0f)
                    {

#line 1091
                        float3 _S264 = float3(_S260) ;


                        float3 specular_6 = specular_3 + cs_2 * _S264;

#line 1094
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S264;

#line 1094
                        specular_2 = specular_6;

#line 1091
                    }
                    else
                    {

#line 1091
                        directDiffuse_1 = directDiffuse_2;

#line 1091
                        specular_2 = specular_3;

#line 1091
                    }

#line 1096
                    if(writeLightingCompiled_0)
                    {

#line 1096
                        inWater_0 = writeLighting_0;

#line 1096
                    }
                    else
                    {

#line 1096
                        inWater_0 = false;

#line 1096
                    }

#line 1096
                    if(inWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S260 * vv_1;

#line 1100
                        float3 _S265 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S265, cs_2 / _S265, wi_4, _S260, _S260 * cosi_2);

#line 1101
                        cWrap_0 = visTotal_5;

#line 1101
                        visLit_1 = visLit_5;

#line 1096
                    }
                    else
                    {

#line 1096
                        cWrap_0 = visTotal_2;

#line 1096
                        visLit_1 = visLit_2;

#line 1096
                    }

#line 1083
                }
                else
                {

#line 1083
                    directDiffuse_1 = directDiffuse_2;

#line 1083
                    specular_2 = specular_3;

#line 1083
                    cWrap_0 = visTotal_2;

#line 1083
                    visLit_1 = visLit_2;

#line 1083
                }

#line 1083
                directDiffuse_2 = directDiffuse_1;

#line 1083
                specular_3 = specular_2;

#line 1083
                visTotal_2 = cWrap_0;

#line 1083
                visLit_2 = visLit_1;

#line 1059
                layer_1 = layer_1 + 1U;

#line 1059
            }

#line 1001
        }

#line 998
    }

#line 998
    float _S266 = pf_0(46U, &kernelContext_24);

#line 1110
    bool _S267 = _S266 > 0.0f;

#line 1110
    if(_S267)
    {

#line 1110
        if(hasEnv_0)
        {

#line 1110
            isVolWater_0 = true;

#line 1110
        }
        else
        {

#line 1110
            isVolWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1110
        }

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

        if(hasEnv_0)
        {

#line 1113
            float3 _S268 = envRadiance_0(n_7, &kernelContext_24);

#line 1113
            float3 _S269 = float3(0.5f)  * _S268;

#line 1113
            float3 _S270 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1113
            float3 _S271 = float3(0.25f) ;

#line 1113
            float3 _S272 = _S269 + _S271 * _S270;

#line 1113
            float3 _S273 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1113
            directDiffuse_1 = _S272 + _S271 * _S273;

#line 1113
        }
        else
        {

#line 1113
            directDiffuse_1 = sky_0;

#line 1113
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1116
            float3 _S274 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1116
            specular_2 = _S274;

#line 1116
        }
        else
        {

#line 1116
            specular_2 = sky_0;

#line 1116
        }

#line 1116
        float3 _S275 = float3(_S266) ;

#line 1121
        float3 specular_7 = specular_3 + _S275 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_1) ), _S222) * float3((1.0f - rough_0 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S178, _S188) * specular_2;

#line 1121
        directDiffuse_1 = _S275 * float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1121
        specular_3 = specular_7;

#line 1110
    }
    else
    {

#line 1110
        directDiffuse_1 = _S178;

#line 1110
    }

#line 1110
    float3 emission_3;

#line 1127
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1129
            isVolWater_0 = outside_0;

#line 1129
        }
        else
        {

#line 1129
            isVolWater_0 = false;

#line 1129
        }


        if(_S266 <= 0.0f)
        {

#line 1132
            inWater_0 = !isVolWater_0;

#line 1132
        }
        else
        {

#line 1132
            inWater_0 = false;

#line 1132
        }

#line 1132
        if(inWater_0)
        {

#line 1132
            if(hasEnv_0)
            {

#line 1132
                inWater_0 = true;

#line 1132
            }
            else
            {

#line 1132
                inWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1132
            }

#line 1132
        }
        else
        {

#line 1132
            inWater_0 = false;

#line 1132
        }

#line 1132
        if(inWater_0)
        {

            if(hasEnv_0)
            {

#line 1135
                float3 _S276 = envRadiance_0(n_7, &kernelContext_24);

#line 1135
                float3 _S277 = float3(0.5f)  * _S276;

#line 1135
                float3 _S278 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1135
                float3 _S279 = float3(0.25f) ;

#line 1135
                float3 _S280 = _S277 + _S279 * _S278;

#line 1135
                float3 _S281 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1135
                specular_2 = _S280 + _S279 * _S281;

#line 1135
            }
            else
            {

#line 1135
                specular_2 = sky_0;

#line 1135
            }

#line 1135
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1132
        }

#line 1132
        float3 _S282 = float3(primOp_2) ;

#line 1140
        float3 directDiffuse_3 = directDiffuse_2 * _S282;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S282;
        float3 specular_8 = specular_3 * _S282;
        float3 emission_4 = emission_2 * _S282;
        float3 _S283 = float3((1.0f - primOp_2)) ;
        float3 _S284 = p_4 + _S138 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S285 = hitT_0;



        if(isVolWater_0)
        {

#line 1150
            sssWrap_0 = 1.0f;

#line 1150
        }
        else
        {

#line 1150
            sssWrap_0 = 0.0f;

#line 1150
        }

#line 1150
        float3 _S286 = float3(0.34000000357627869f) ;

#line 1150
        float3 _S287 = float3(0.05000000074505806f) ;

        float3 _S288 = ((_S188 - volAbs_0) * _S286 + _S287) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1154
            layer_1 = 0U;

            for(;;)
            {

#line 1156
                if(layer_1 < _S231)
                {
                }
                else
                {

#line 1156
                    specular_2 = _S178;

#line 1156
                    break;
                }
                uint so_0 = layer_1 * 16U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S289 = sWi_0.y;

#line 1162
                    if(_S289 > 0.0f)
                    {

#line 1162
                        float _S290 = shadowTransmittance_0(p_4 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1162
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S289 * _S290)) , _S178, float3(0.2800000011920929f) );

#line 1162
                    }
                    else
                    {

#line 1162
                        specular_2 = _S178;

#line 1162
                    }

#line 1168
                    break;
                }

#line 1156
                layer_1 = layer_1 + 1U;

#line 1156
            }

#line 1154
        }
        else
        {

#line 1154
            specular_2 = _S178;

#line 1154
        }

#line 1172
        if(hasEnv_0)
        {

#line 1172
            float3 _S291 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1172
            bg_0 = _S291;

#line 1172
        }
        else
        {

#line 1172
            bg_0 = sky_0;

#line 1172
        }

#line 1172
        float3 _S292 = float3(0.045000001788139343f) ;

#line 1172
        float3 _S293 = volAbs_0 * (_S292 * bg_0 + specular_2);

#line 1172
        curOrg_0 = _S284;

#line 1172
        inWater_0 = isVolWater_0;

#line 1172
        waterBodyColor_0 = _S293;

#line 1172
        promotedGuide_0 = isVolWater_0;

#line 1172
        float3 waterSigmaA_0 = _S288;

#line 1172
        cWrap_0 = sssWrap_0;

#line 1172
        layer_1 = 0U;

#line 1172
        float3 remain_0 = _S283;

#line 1172
        directDiffuse_1 = indirectDiffuse_1;

#line 1172
        emission_3 = emission_4;

#line 1172
        visLit_1 = _S285;

#line 1172
        directDiffuse_2 = directDiffuse_3;

#line 1172
        specular_3 = specular_8;

        for(;;)
        {

#line 1174
            if(layer_1 < 4U)
            {

#line 1174
                isVolWater_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1174
            }
            else
            {

#line 1174
                isVolWater_0 = false;

#line 1174
            }

#line 1174
            if(isVolWater_0)
            {
            }
            else
            {

#line 1174
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S138;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_24)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1183
                bool _S294 = ((&cq_0)->next());

#line 1183
                if(_S294)
                {
                }
                else
                {

#line 1183
                    break;
                }

#line 1183
            }
            uint _S295 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1184
            if(_S295 != 1U)
            {
                if(inWater_0)
                {

#line 1186
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1186
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1193
                            float3 _S296 = envRadiance_0(_S138, &kernelContext_24);

#line 1193
                            bg_0 = _S296;

#line 1193
                        }
                        else
                        {

#line 1193
                            bg_0 = sky_0;

#line 1193
                        }

#line 1193
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1191
                    }

#line 1186
                }

#line 1195
                if(!promotedGuide_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S212);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S212);

#line 1198
                    cWrap_0 = 0.0f;

#line 1195
                }

#line 1201
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visLit_1 + stepT_0;

#line 1208
            float3 _S297 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S138 * _S297;
            float3 _S298 = lP_0 + _S138 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

            uint lInst_0 = lInstIdx_0 * 16U;
            uint lVo_0 = (&kernelContext_24)->instances_0[lInst_0];
            uint lTri_0 = (&kernelContext_24)->instances_0[lInst_0 + 1U] + 3U * lPrim_0;
            uint lMatIdx_0 = (&kernelContext_24)->instances_0[lInst_0 + 2U];
            uint lMi_0 = lMatIdx_0 * 32U;
            uint li0_0 = (&kernelContext_24)->indices_0[lTri_0] + lVo_0;
            uint li1_0 = (&kernelContext_24)->indices_0[lTri_0 + 1U] + lVo_0;
            uint li2_0 = (&kernelContext_24)->indices_0[lTri_0 + 2U] + lVo_0;
            float lb1_0 = lBary_0.x;
            float lb2_0 = lBary_0.y;
            float lb0_0 = 1.0f - lb1_0 - lb2_0;

            uint _S299 = 2U * li0_0;

#line 1224
            float2 luv0_0 = float2((&kernelContext_24)->uvs_0[_S299], (&kernelContext_24)->uvs_0[_S299 + 1U]);
            uint _S300 = 2U * li1_0;
            uint _S301 = 2U * li2_0;
            float2 ld1_0 = float2((&kernelContext_24)->uvs_0[_S300], (&kernelContext_24)->uvs_0[_S300 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_24)->uvs_0[_S301], (&kernelContext_24)->uvs_0[_S301 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_24)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1233
                hasSssVol_0 = opL_0 > 0.0f;

#line 1233
            }
            else
            {

#line 1233
                hasSssVol_0 = false;

#line 1233
            }

#line 1233
            if(hasSssVol_0)
            {

#line 1233
                visTotal_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1233
            }
            else
            {

#line 1233
                visTotal_1 = opL_0;

#line 1233
            }

#line 1239
            float opL_1 = clamp(visTotal_1, 0.0f, 1.0f);
            if(opL_1 < 0.004999999888241291f)
            {

#line 1174
                uint _S302 = layer_1 + 1U;

#line 1174
                curOrg_0 = _S298;

#line 1174
                layer_1 = _S302;

#line 1174
                visLit_1 = curT_0;

#line 1174
                continue;
            }

#line 1174
            float3 remain_1;

#line 1174
            float3 indirectDiffuse_2;

#line 1243
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S297);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S188 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1248
                inWater_1 = false;

#line 1248
                remain_1 = remain_2;

#line 1248
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1243
            }
            else
            {

#line 1243
                inWater_1 = inWater_0;

#line 1243
                remain_1 = remain_0;

#line 1243
                indirectDiffuse_2 = directDiffuse_1;

#line 1243
            }

#line 1252
            uint _S303 = lInst_0 + 4U;

#line 1252
            float3 _S304 = vertexPos_0(li0_0, &kernelContext_24);

#line 1252
            float3 _S305 = transformPoint_0(_S303, _S304, &kernelContext_24);

#line 1252
            float3 _S306 = vertexPos_0(li1_0, &kernelContext_24);

#line 1252
            float3 _S307 = transformPoint_0(_S303, _S306, &kernelContext_24);

#line 1252
            float3 _S308 = vertexPos_0(li2_0, &kernelContext_24);

#line 1252
            float3 _S309 = transformPoint_0(_S303, _S308, &kernelContext_24);


            float3 le1_0 = _S307 - _S305;
            float3 le2_0 = _S309 - _S305;

            thread float ltX_0;
            thread float2 lbX_0;
            bool lokX_0 = intersectTriPlane_0(org_1, _S170, _S305, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1258
            thread float ltY_0;
            thread float2 lbY_0;

            bool lokY_0 = intersectTriPlane_0(org_1, _S171, _S305, le1_0, le2_0, &ltY_0, &lbY_0);

#line 1261
            float2 ldUVdx_0;
            if(lokX_0)
            {

#line 1262
                ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1262
            }
            else
            {

#line 1262
                ldUVdx_0 = _S199;

#line 1262
            }

#line 1262
            float2 ldUVdy_0;
            if(lokY_0)
            {

#line 1263
                ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1263
            }
            else
            {

#line 1263
                ldUVdy_0 = _S199;

#line 1263
            }
            float llx_0 = length(ldUVdx_0);

#line 1264
            float2 ldUVdx_1;
            if(llx_0 > 0.5f)
            {

#line 1265
                ldUVdx_1 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1265
            }
            else
            {

#line 1265
                ldUVdx_1 = ldUVdx_0;

#line 1265
            }
            float lly_0 = length(ldUVdy_0);

#line 1266
            float2 ldUVdy_1;
            if(lly_0 > 0.5f)
            {

#line 1267
                ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1267
            }
            else
            {

#line 1267
                ldUVdy_1 = ldUVdy_0;

#line 1267
            }

            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S138)) <= 0.0f;

#line 1270
            float3 lNout_0;
            if(lOut_0)
            {

#line 1271
                lNout_0 = lNg_0;

#line 1271
            }
            else
            {

#line 1271
                lNout_0 = - lNg_0;

#line 1271
            }

#line 1271
            float3 _S310 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S311 = float3(lb0_0)  * _S310;

#line 1273
            float3 _S312 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1273
            float3 _S313 = _S311 + float3(lb1_0)  * _S312;

#line 1273
            float3 _S314 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1273
            float3 lNsObj_0 = _S313 + float3(lb2_0)  * _S314;

#line 1273
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1274
                float3 _S315 = transformNormal_0(_S303, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S315);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1277
                    lNs_0 = - lNs_1;

#line 1277
                }
                else
                {

#line 1277
                    lNs_0 = lNs_1;

#line 1277
                }

#line 1274
            }
            else
            {

#line 1274
                lNs_0 = lNg_0;

#line 1274
            }

#line 1274
            float3 lN_0;

#line 1280
            if(lOut_0)
            {

#line 1280
                lN_0 = lNs_0;

#line 1280
            }
            else
            {

#line 1280
                lN_0 = - lNs_0;

#line 1280
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);
            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1287
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1290
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1290
            }
            else
            {

#line 1290
                lAlb_1 = lAlb_0;

#line 1290
            }

#line 1290
            float2 lTexRM_0;

            if(lTexMR_0 > 0U)
            {

#line 1292
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).yz;

#line 1292
            }
            else
            {

#line 1292
                lTexRM_0 = _S187;

#line 1292
            }

#line 1292
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1294
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1294
            }
            else
            {

#line 1294
                lTexEmCol_0 = _S188;

#line 1294
            }

#line 1294
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S316 = ld1_0.x;

#line 1298
                float _S317 = ld2_0.y;

#line 1298
                float _S318 = ld2_0.x;

#line 1298
                float _S319 = ld1_0.y;

#line 1298
                float detL_0 = _S316 * _S317 - _S318 * _S319;

#line 1298
                float3 _S320 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S317)  - le2_0 * float3(_S319) ) / _S320;
                float3 dPdvL_0 = (le2_0 * float3(_S316)  - le1_0 * float3(_S318) ) / _S320;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1302
                    _S121 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1302
                }
                else
                {

#line 1302
                    _S121 = false;

#line 1302
                }

#line 1302
                if(_S121)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1306
                        lN_1 = - btL_0;

#line 1306
                    }
                    else
                    {

#line 1306
                        lN_1 = btL_0;

#line 1306
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S321 = lMi_0 + 14U;

#line 1309
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S321]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S321]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1310
                        bg_0 = lNs_2;

#line 1310
                    }
                    else
                    {

#line 1310
                        bg_0 = - lNs_2;

#line 1310
                    }

#line 1310
                    lN_1 = bg_0;

#line 1302
                }
                else
                {

#line 1302
                    lN_1 = lN_0;

#line 1302
                }

#line 1296
            }
            else
            {

#line 1296
                lN_1 = lN_0;

#line 1296
            }

#line 1313
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S322 = lSss_0 > 0.0010000000474974513f;

#line 1317
            float3 lNsss_0;

#line 1317
            if(_S322)
            {

#line 1317
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1317
            }
            else
            {

#line 1317
                lNsss_0 = lN_1;

#line 1317
            }
            float _S323 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1322
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1323
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1323
            }
            else
            {

#line 1323
                lN_2 = lN_1;

#line 1323
            }


            thread float3 lT_0;

#line 1326
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S324 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1328
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S324);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];
            if(lOut_0)
            {

#line 1333
                lEta_0 = lIor_0;

#line 1333
            }
            else
            {

#line 1333
                lEta_0 = 1.0f / lIor_0;

#line 1333
            }
            float lFSel_0 = fresnelDielectric_0(_S324, lEta_0);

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

#line 1344
                sssWrap_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1344
            }
            else
            {

#line 1344
                sssWrap_0 = 0.0f;

#line 1344
            }

#line 1344
            (&lSurf_0)->coat_0 = sssWrap_0;
            uint _S325 = lMi_0 + 16U;

#line 1345
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S325] * (&kernelContext_24)->materials_0[_S325], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = sssWrap_0 * fresnelDielectric_0(_S324, 1.5f);
            if(lOut_0)
            {

#line 1347
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1347
            }
            else
            {

#line 1347
                bg_0 = _S178;

#line 1347
            }

#line 1347
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S326 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S327 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S327 * _S327;
            if(_S326 > 0.0f)
            {

#line 1351
                float _S328 = sheenAlbedo_0(_S324, _S327, &kernelContext_24);

#line 1351
                sssDiffMax_0 = _S326 * _S328;

#line 1351
            }
            else
            {

#line 1351
                sssDiffMax_0 = 0.0f;

#line 1351
            }

#line 1351
            (&lSurf_0)->sheenP_0 = sssDiffMax_0;

#line 1356
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S329 = lP_0 + lNout_0 * _S228;

#line 1357
            uint _S330 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1357
            li_0 = 0U;

#line 1357
            float3 lDirect_0 = _S178;

#line 1357
            float3 lSpec_2 = _S178;


            for(;;)
            {

#line 1360
                if(li_0 < _S231)
                {
                }
                else
                {

#line 1360
                    break;
                }
                uint o_10 = li_0 * 16U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1364
                    _S121 = true;

#line 1364
                }
                else
                {

#line 1364
                    _S121 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S330) == 0U;

#line 1364
                }

#line 1364
                if(_S121)
                {

#line 1364
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1365
                    lSpec_2 = lSpec_0;

#line 1360
                    continue;
                }

#line 1366
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1371
                    wi_1 = - normalize(vec_1);

#line 1371
                    dist_0 = 1.00000001504746622e+30f;

#line 1371
                    liRad_0 = col_1;

#line 1371
                }
                else
                {

#line 1379
                    float3 toL_3 = vec_1 - lP_0;
                    float _S331 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S331);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S331) ;
                    uint _S332 = o_10 + 15U;

#line 1384
                    if((&kernelContext_24)->lights_0[_S332] != 0U)
                    {

#line 1384
                        float _S333 = iesFactor_0((&kernelContext_24)->lights_0[_S332] - 1U, - wi_5, &kernelContext_24);

#line 1384
                        wi_1 = liRad_2 * float3(_S333) ;

#line 1384
                    }
                    else
                    {

#line 1384
                        wi_1 = liRad_2;

#line 1384
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1389
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1386
                    }
                    else
                    {

#line 1386
                        liRad_0 = wi_1;

#line 1386
                    }

#line 1386
                    wi_1 = wi_5;

#line 1386
                    dist_0 = dist_4;

#line 1371
                }

#line 1393
                float c_3 = dot(lN_2, wi_1);

#line 1393
                float lcWrap_0;
                if(_S322)
                {

#line 1394
                    float _S334 = 1.0f + _S323;

#line 1394
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S323) / (_S334 * _S334));

#line 1394
                }
                else
                {

#line 1394
                    lcWrap_0 = max(c_3, 0.0f);

#line 1394
                }
                bool _S335 = c_3 > 0.0f;

#line 1395
                if(_S335)
                {

#line 1395
                    _S122 = true;

#line 1395
                }
                else
                {

#line 1395
                    if(_S322)
                    {

#line 1395
                        _S122 = lcWrap_0 > 0.0f;

#line 1395
                    }
                    else
                    {

#line 1395
                        _S122 = false;

#line 1395
                    }

#line 1395
                }

#line 1395
                if(_S122)
                {

#line 1395
                    float _S336 = shadowTransmittance_0(_S329, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);

#line 1395
                    float lLift_0;


                    if(_S322)
                    {

#line 1398
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1398
                    }
                    else
                    {

#line 1398
                        lLift_0 = 0.0f;

#line 1398
                    }

#line 1398
                    float dTr_0;
                    if(_S322)
                    {

#line 1399
                        dTr_0 = mix(_S336, max(_S336, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1399
                    }
                    else
                    {

#line 1399
                        dTr_0 = _S336;

#line 1399
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S178;
                    (&l_3)->specular_0 = _S178;
                    if(_S335)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1405
                        thread Surface_0 _S337 = lSurf_0;

#line 1405
                        Lobes_0 _S338 = evalLobes_0(&_S337, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S338;

#line 1403
                    }

#line 1408
                    if(_S322)
                    {

#line 1408
                        _S123 = lcWrap_0 > 0.0f;

#line 1408
                    }
                    else
                    {

#line 1408
                        _S123 = false;

#line 1408
                    }

#line 1408
                    if(_S123)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1408
                    }

#line 1414
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S336) ;

#line 1414
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1414
                    lSpec_1 = lSpec_3;

#line 1395
                }
                else
                {

#line 1395
                    lSpec_0 = lDirect_0;

#line 1395
                    lSpec_1 = lSpec_2;

#line 1395
                }

#line 1395
                lDirect_0 = lSpec_0;

#line 1395
                lSpec_0 = lSpec_1;

#line 1360
                li_0 = li_0 + 1U;

#line 1360
                lSpec_2 = lSpec_0;

#line 1360
            }

#line 1417
            if(_S267)
            {

#line 1417
                _S121 = true;

#line 1417
            }
            else
            {

#line 1417
                _S121 = promotedGuide_0;

#line 1417
            }

#line 1417
            if(_S121)
            {

#line 1417
                if(hasEnv_0)
                {

#line 1417
                    _S122 = true;

#line 1417
                }
                else
                {

#line 1417
                    _S122 = any(sky_0 > (float3(0.0f) ));

#line 1417
                }

#line 1417
            }
            else
            {

#line 1417
                _S122 = false;

#line 1417
            }

#line 1417
            if(_S122)
            {
                if(_S267)
                {

#line 1419
                    dist_0 = _S266;

#line 1419
                }
                else
                {

#line 1419
                    dist_0 = 0.75f;

#line 1419
                }

                if(hasEnv_0)
                {

#line 1421
                    float3 _S339 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1421
                    float3 _S340 = float3(0.5f)  * _S339;

#line 1421
                    float3 _S341 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1421
                    float3 _S342 = float3(0.25f) ;

#line 1421
                    float3 _S343 = _S340 + _S342 * _S341;

#line 1421
                    float3 _S344 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1421
                    wi_1 = _S343 + _S342 * _S344;

#line 1421
                }
                else
                {

#line 1421
                    wi_1 = sky_0;

#line 1421
                }

                if(hasEnv_0)
                {

#line 1423
                    float3 _S345 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1423
                    liRad_0 = _S345;

#line 1423
                }
                else
                {

#line 1423
                    liRad_0 = sky_0;

#line 1423
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S324) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S178, _S188);

                float3 _S346 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S267)
                {

#line 1428
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1428
                }
                else
                {

#line 1428
                    lSpec_0 = lSpec_2;

#line 1428
                }

#line 1428
                wi_1 = _S346;

#line 1417
            }
            else
            {

#line 1417
                wi_1 = _S178;

#line 1417
                lSpec_0 = lSpec_2;

#line 1417
            }

#line 1432
            float3 wL_0 = remain_1 * float3(opL_1) ;
            float3 directDiffuse_4 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_1)) ;

            if(!promotedGuide_0)
            {

#line 1439
                if(opL_1 >= 0.34999999403953552f)
                {

#line 1439
                    _S123 = true;

#line 1439
                }
                else
                {

#line 1439
                    _S123 = lVolDens_0 > 0.0f;

#line 1439
                }

#line 1439
            }
            else
            {

#line 1439
                _S123 = false;

#line 1439
            }

#line 1439
            bool promotedGuide_1;

#line 1439
            if(_S123)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S322)
                {

#line 1442
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1442
                }
                else
                {

#line 1442
                    liRad_0 = lN_2;

#line 1442
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S282);
                *((&kernelContext_24)->albedoDepth_0+_S207) = compAlb_0.x;
                *((&kernelContext_24)->albedoDepth_0+_S208) = compAlb_0.y;
                *((&kernelContext_24)->albedoDepth_0+_S209) = compAlb_0.z;
                *((&kernelContext_24)->albedoDepth_0+_S210) = lDepth_0;
                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S212);
                uint _S347 = lInstIdx_0 + 1U;

#line 1449
                uint _S348 = lMatIdx_0 + 1U;

#line 1449
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S347, _S348, int(0), int(0)),_S212);
                if(fullGbuf_0)
                {
                    uint _S349 = 3U * pixel_2;

#line 1452
                    *((&kernelContext_24)->normalsOut_0+_S349) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S349 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S349 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S347;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S348;

#line 1450
                }

#line 1459
                if(lVolDens_0 > 0.0f)
                {

#line 1459
                    primOp_1 = lum_0(wL_0 / float3(max(opL_1, 0.0010000000474974513f)) );

#line 1459
                }
                else
                {

#line 1459
                    primOp_1 = lum_0(wL_0);

#line 1459
                }

#line 1459
                promotedGuide_1 = true;

#line 1459
                dist_0 = primOp_1;

#line 1439
            }
            else
            {

#line 1439
                promotedGuide_1 = promotedGuide_0;

#line 1439
                dist_0 = cWrap_0;

#line 1439
            }

#line 1439
            bool _S350;

#line 1462
            if(lVolDens_0 > 0.0f)
            {

#line 1462
                _S350 = lOut_0;

#line 1462
            }
            else
            {

#line 1462
                _S350 = false;

#line 1462
            }

#line 1462
            bool _S351;

#line 1462
            if(_S350)
            {

#line 1462
                _S351 = opL_1 < 0.99500000476837158f;

#line 1462
            }
            else
            {

#line 1462
                _S351 = false;

#line 1462
            }

#line 1462
            bool inWater_2;

#line 1462
            if(_S351)
            {

                float3 _S352 = ((_S188 - lVolAbs_0) * _S286 + _S287) * float3(lVolDens_0) ;

#line 1465
                sli_0 = 0U;

                for(;;)
                {

#line 1467
                    if(sli_0 < _S231)
                    {
                    }
                    else
                    {

#line 1467
                        liRad_0 = _S178;

#line 1467
                        break;
                    }
                    uint so_1 = sli_0 * 16U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S353 = sWi_1.y;

#line 1473
                        if(_S353 > 0.0f)
                        {

#line 1473
                            float _S354 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1473
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S353 * _S354)) , _S178, float3(0.2800000011920929f) );

#line 1473
                        }
                        else
                        {

#line 1473
                            liRad_0 = _S178;

#line 1473
                        }

#line 1479
                        break;
                    }

#line 1467
                    sli_0 = sli_0 + 1U;

#line 1467
                }

#line 1482
                if(hasEnv_0)
                {

#line 1482
                    float3 _S355 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1482
                    ns_0 = _S355;

#line 1482
                }
                else
                {

#line 1482
                    ns_0 = sky_0;

#line 1482
                }

#line 1482
                float3 _S356 = lVolAbs_0 * (_S292 * ns_0 + liRad_0);

#line 1482
                inWater_2 = true;

#line 1482
                liRad_0 = _S356;

#line 1482
                lSpec_1 = _S352;

#line 1462
            }
            else
            {

#line 1462
                inWater_2 = inWater_1;

#line 1462
                liRad_0 = waterBodyColor_0;

#line 1462
                lSpec_1 = waterSigmaA_0;

#line 1462
            }

#line 1484
            if(opL_1 >= 0.99500000476837158f)
            {

#line 1484
                cWrap_0 = dist_0;

#line 1484
                directDiffuse_2 = directDiffuse_4;

#line 1484
                directDiffuse_1 = indirectDiffuse_4;

#line 1484
                specular_3 = specular_9;

#line 1484
                emission_3 = emission_5;
                break;
            }

#line 1485
            inWater_0 = inWater_2;

#line 1485
            waterBodyColor_0 = liRad_0;

#line 1485
            promotedGuide_0 = promotedGuide_1;

#line 1485
            waterSigmaA_0 = lSpec_1;

#line 1485
            cWrap_0 = dist_0;

#line 1485
            remain_0 = remain_3;

#line 1485
            directDiffuse_1 = indirectDiffuse_4;

#line 1485
            emission_3 = emission_5;

#line 1485
            directDiffuse_2 = directDiffuse_4;

#line 1485
            specular_3 = specular_9;

#line 1174
            uint _S302 = layer_1 + 1U;

#line 1174
            curOrg_0 = _S298;

#line 1174
            layer_1 = _S302;

#line 1174
            visLit_1 = curT_0;

#line 1174
        }

#line 1127
    }
    else
    {

#line 1127
        cWrap_0 = 1.0f;

#line 1127
        emission_3 = emission_2;

#line 1127
    }

#line 1489
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S357 = 3U * pixel_2;

#line 1490
    *((&kernelContext_24)->beautyOut_0+_S357) = total_0.x;
    *((&kernelContext_24)->beautyOut_0+(_S357 + 1U)) = total_0.y;
    *((&kernelContext_24)->beautyOut_0+(_S357 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1493
        visLit_1 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1493
    }
    else
    {

#line 1493
        visLit_1 = 1.0f;

#line 1493
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_2, visLit_1),_S212);
    (&kernelContext_24)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S212);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_3, 0.0f),_S212);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S212);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1499
        writeLighting_0 = false;

#line 1499
    }

#line 1499
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1501
        thread array<SlotAccum_0, int(4)> _S358 = slots_2;

#line 1501
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S358, slotMask_1, &kernelContext_24);

#line 1499
    }

#line 1504
    return;
}

