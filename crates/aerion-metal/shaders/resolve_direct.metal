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
    uint device* lights_0;
    float device* prevPositions_0;
    float device* prevInstances_0;
    float device* vfaceSdf_0;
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


#line 496
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 498
    uint i_2 = 0U;
    for(;;)
    {

#line 499
        if(i_2 < 12U)
        {
        }
        else
        {

#line 499
            break;
        }

#line 500
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 499
        i_2 = i_2 + 1U;

#line 499
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 503
    i_2 = 15U;
    for(;;)
    {

#line 504
        if(i_2 < 65U)
        {
        }
        else
        {

#line 504
            break;
        }

#line 505
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 504
        i_2 = i_2 + 1U;

#line 504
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
    if(kernelContext_16->params_0[52U] != 0U)
    {
        uint po_1 = kernelContext_16->lights_0[kernelContext_16->params_0[52U] - 1U + instIdx_1];
        if(po_1 != 0U)
        {

#line 434
            op_1 = op_1 * (as_type<float>((kernelContext_16->lights_0[po_1 + 3U])));

#line 434
        }

#line 431
    }

#line 437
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


#line 440 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{
    bool _S67 = kernelContext_17->params_0[9U] == 0U;

#line 442
    uint layer_0 = 0U;

#line 442
    float3 _S68 = o_6;

#line 442
    float _S69 = tmax_0;

#line 442
    float trans_0 = 1.0f;

    for(;;)
    {

#line 444
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 444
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

#line 453
            bool _S70 = ((&q_1)->next());

#line 453
            if(_S70)
            {
            }
            else
            {

#line 453
                break;
            }

#line 453
        }
        uint _S71 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 454
        if(_S71 != 1U)
        {

#line 455
            return trans_0;
        }

#line 456
        if(_S67)
        {

#line 457
            return 0.0f;
        }

#line 458
        uint _S72 = ((&q_1)->get_committed_instance_id());

#line 458
        uint _S73 = ((&q_1)->get_committed_primitive_id());

#line 458
        float2 _S74 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 458
        float _S75 = opacityAt_0(_S72, _S73, _S74, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S75, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 461
            return 0.0f;
        }

#line 462
        float _S76 = ((&q_1)->get_committed_distance());

#line 462
        float adv_0 = _S76 + 9.9999997473787516e-05f;
        float3 _S77 = _S68 + d_3 * float3(adv_0) ;
        float _S78 = _S69 - adv_0;
        if(_S78 <= 0.0f)
        {

#line 466
            return trans_1;
        }

#line 444
        layer_0 = layer_0 + 1U;

#line 444
        _S68 = _S77;

#line 444
        _S69 = _S78;

#line 444
        trans_0 = trans_1;

#line 444
    }

#line 468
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


#line 471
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

#line 481
    bool _S104;

    if(any(isnan(u_3)))
    {

#line 483
        _S104 = true;

#line 483
    }
    else
    {

#line 483
        _S104 = any(isinf(u_3));

#line 483
    }

#line 483
    if(_S104)
    {

#line 483
        _S104 = true;

#line 483
    }
    else
    {

#line 483
        _S104 = any(isnan(s_7));

#line 483
    }

#line 483
    if(_S104)
    {

#line 483
        _S104 = true;

#line 483
    }
    else
    {

#line 483
        _S104 = any(isinf(s_7));

#line 483
    }

#line 483
    if(_S104)
    {

#line 484
        return;
    }

#line 485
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


#line 508
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, KernelContext_0 thread* kernelContext_23)
{

#line 519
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

#line 536
    uint slot_1 = 0U;
    for(;;)
    {

#line 537
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 537
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 540
            slot_1 = slot_1 + 1U;

#line 537
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 541
        uint _S117 = slot_1;

#line 541
        float3 _S118 = (&(*slots_1)[_S117])->u_2;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S117])->u_2.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S118.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S118.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S117])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S117])->wr_0;

#line 546
        float3 _S119 = (&(*slots_1)[_S117])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S117])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S119.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S119.z;

#line 549
        float3 _S120 = (&(*slots_1)[_S117])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S117])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S120.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S120.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S117])->wdLit_0;

#line 537
        slot_1 = slot_1 + 1U;

#line 537
    }

#line 555
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], float device* materials_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(8)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 559
    bool inWater_0;

#line 559
    bool promotedGuide_0;

#line 559
    bool hasSssVol_0;

#line 559
    bool inWater_1;

#line 559
    bool _S121;

#line 559
    bool _S122;

#line 559
    bool _S123;

#line 559
    float3 directDiffuse_1;

#line 559
    float3 specular_2;

#line 559
    float3 wi_1;

#line 559
    float3 liRad_0;

#line 559
    float cWrap_0;

#line 559
    float visLit_1;

#line 559
    float visTotal_1;

#line 559
    float dist_0;

#line 559
    float3 lSpec_0;

#line 559
    float3 lSpec_1;

#line 559
    thread KernelContext_0 kernelContext_24;

#line 559
    (&kernelContext_24)->params_0 = params_1;

#line 559
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 559
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 559
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 559
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 559
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 559
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 559
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 559
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 559
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 559
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 559
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 559
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 559
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 559
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 559
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 559
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 559
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 559
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 559
    (&kernelContext_24)->instances_0 = instances_1;

#line 559
    (&kernelContext_24)->indices_0 = indices_1;

#line 559
    (&kernelContext_24)->positions_0 = positions_1;

#line 559
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 559
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 559
    (&kernelContext_24)->materials_0 = materials_1;

#line 559
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 559
    (&kernelContext_24)->lights_0 = lights_1;

#line 559
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 559
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 559
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 559
    (&kernelContext_24)->scene_0 = scene_1;

#line 559
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 559
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S124 = tid_0.x;

#line 563
    bool writeLighting_0;

#line 563
    if(_S124 >= w_6)
    {

#line 563
        writeLighting_0 = true;

#line 563
    }
    else
    {

#line 563
        writeLighting_0 = (tid_0.y) >= h_5;

#line 563
    }

#line 563
    if(writeLighting_0)
    {

#line 564
        return;
    }
    uint _S125 = tid_0.y;

#line 566
    uint pixel_2 = _S125 * w_6 + _S124;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 569
        writeLighting_0 = !skipLighting_0;

#line 569
    }
    else
    {

#line 569
        writeLighting_0 = false;

#line 569
    }

#line 569
    if(writeLighting_0)
    {

#line 569
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 569
    }
    else
    {

#line 569
        writeLighting_0 = false;

#line 569
    }
    uint _S126 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S127 = max((&kernelContext_24)->params_0[49U], 1U);

#line 571
    float _S128 = pf_0(50U, &kernelContext_24);

#line 571
    float _S129 = pf_0(51U, &kernelContext_24);

#line 571
    float _S130 = pf_0(2U, &kernelContext_24);



    float aspect_3 = float(_S126) / float(_S127);
    bool _S131 = _S126 == w_6;

#line 576
    bool hasEnv_0;

#line 576
    if(_S131)
    {

#line 576
        hasEnv_0 = _S127 == h_5;

#line 576
    }
    else
    {

#line 576
        hasEnv_0 = false;

#line 576
    }

#line 576
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 577
        vbufCoord_0 = tid_0.xy;

#line 577
    }
    else
    {

#line 579
        uint _S132 = (_S124 * 2U + 1U) * _S126 / (2U * w_6);

#line 579
        uint _S133 = min(_S132, _S126 - 1U);
        uint _S134 = (_S125 * 2U + 1U) * _S127 / (2U * h_5);

#line 580
        vbufCoord_0 = uint2(_S133, min(_S134, _S127 - 1U));

#line 577
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S128, float(vbufCoord_0.y) + 0.5f - _S129);
    float2 pxUnjittered_0 = float2(float(_S124) + 0.5f, float(_S125) + 0.5f);

#line 582
    float _S135 = pf_0(24U, &kernelContext_24);

#line 582
    float _S136 = pf_0(28U, &kernelContext_24);

#line 582
    float _S137 = pf_0(32U, &kernelContext_24);
    float3 org_1 = float3(_S135, _S136, _S137);
    thread float3 camDir_1;

#line 584
    float3 _S138 = pixelRayDir_0(pxNativeRay_0, _S126, _S127, _S130, aspect_3, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 587
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 587
    }
    else
    {

#line 587
        hasEnv_0 = false;

#line 587
    }

#line 587
    float _S139 = pf_0(14U, &kernelContext_24);

#line 587
    float _S140 = pf_0(15U, &kernelContext_24);

#line 587
    float _S141 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S139, _S140, _S141);

    int3 _S142 = int3(int2(vbufCoord_0), int(0));

#line 590
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z)).xy);


    uint _S143 = vis_0.x;

#line 593
    float2 motion_0;

#line 593
    float3 bg_0;

#line 593
    if(_S143 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 595
            float2 _S144 = projectPrevDir_0(_S138, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 595
            motion_0 = _S144;

#line 595
        }
        else
        {

#line 595
            motion_0 = float2(0.0f) ;

#line 595
        }
        if(!skipLighting_0)
        {
            float3 _S145 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 600
                if(hasEnv_0)
                {

#line 600
                    float3 _S146 = envRadiance_0(_S138, &kernelContext_24);

#line 600
                    bg_0 = _S146;

#line 600
                }
                else
                {

#line 600
                    bg_0 = sky_0;

#line 600
                }

#line 599
            }
            else
            {

#line 599
                bg_0 = _S145;

#line 599
            }

            uint _S147 = 3U * pixel_2;

#line 601
            *((&kernelContext_24)->beautyOut_0+_S147) = bg_0.x;
            *((&kernelContext_24)->beautyOut_0+(_S147 + 1U)) = bg_0.y;
            *((&kernelContext_24)->beautyOut_0+(_S147 + 2U)) = bg_0.z;
            uint2 _S148 = tid_0.xy;

#line 604
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S148);
            float4 _S149 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 605
            (&kernelContext_24)->texIndirectOut_0.write(_S149,_S148);
            (&kernelContext_24)->texSpecOut_0.write(_S149,_S148);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S148);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 608
                writeLighting_0 = false;

#line 608
            }

#line 608
            if(writeLighting_0)
            {

#line 608
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 608
            }

#line 596
        }

#line 611
        uint2 _S150 = tid_0.xy;

#line 611
        (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S150);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S150);
        uint _S151 = 3U * pixel_2;

#line 613
        *((&kernelContext_24)->normalsOut_0+_S151) = 0.0f;
        uint _S152 = _S151 + 1U;

#line 614
        *((&kernelContext_24)->normalsOut_0+_S152) = 0.0f;
        uint _S153 = _S151 + 2U;

#line 615
        *((&kernelContext_24)->normalsOut_0+_S153) = 0.0f;
        uint _S154 = 4U * pixel_2;

#line 616
        *((&kernelContext_24)->albedoDepth_0+_S154) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S154 + 1U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S154 + 2U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S154 + 3U)) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        uint _S155 = 2U * pixel_2;

#line 623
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

#line 625
        }

#line 634
        return;
    }

#line 640
    uint inst_1 = _S143 * 16U;
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 32U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 648
    InstXform_0 _S156 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 648
    float3 _S157 = vertexPos_0(i0_0, &kernelContext_24);

#line 648
    thread InstXform_0 _S158 = _S156;

#line 648
    float3 _S159 = xformPoint_0(&_S158, _S157);

#line 648
    float3 _S160 = vertexPos_0(i1_0, &kernelContext_24);

#line 648
    thread InstXform_0 _S161 = _S156;

#line 648
    float3 _S162 = xformPoint_0(&_S161, _S160);

#line 648
    float3 _S163 = vertexPos_0(i2_0, &kernelContext_24);

#line 648
    thread InstXform_0 _S164 = _S156;

#line 648
    float3 _S165 = xformPoint_0(&_S164, _S163);

#line 654
    float3 e1_1 = _S162 - _S159;
    float3 e2_1 = _S165 - _S159;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S166 = intersectTriPlane_0(org_1, _S138, _S159, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 663
    float3 _S167 = float3(b0_0) ;

#line 663
    float3 _S168 = float3(b1_2) ;

#line 663
    float3 _S169 = float3(b2_3) ;

    float3 p_4 = _S167 * _S159 + _S168 * _S162 + _S169 * _S165;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;


    thread float3 camDirX_0;

#line 669
    float3 _S170 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S126, _S127, _S130, aspect_3, &camDirX_0, &kernelContext_24);

#line 669
    thread float3 camDirY_0;

#line 669
    float3 _S171 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S126, _S127, _S130, aspect_3, &camDirY_0, &kernelContext_24);


    thread float tX_0;
    thread float2 baryX_0;
    bool okX_0 = intersectTriPlane_0(org_1, _S170, _S159, e1_1, e2_1, &tX_0, &baryX_0);

#line 672
    thread float tY_0;
    thread float2 baryY_0;

    bool okY_0 = intersectTriPlane_0(org_1, _S171, _S159, e1_1, e2_1, &tY_0, &baryY_0);

    uint _S172 = 2U * i0_0;

#line 677
    float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S172], (&kernelContext_24)->uvs_0[_S172 + 1U]);
    uint _S173 = 2U * i1_0;
    uint _S174 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_24)->uvs_0[_S173], (&kernelContext_24)->uvs_0[_S173 + 1U]) - uv0_1;
    float2 d2_0 = float2((&kernelContext_24)->uvs_0[_S174], (&kernelContext_24)->uvs_0[_S174 + 1U]) - uv0_1;
    float2 uv_1 = uv0_1 + float2(b1_2)  * d1_0 + float2(b2_3)  * d2_0;

#line 682
    float2 dUVdx_0;
    if(okX_0)
    {

#line 683
        dUVdx_0 = uv0_1 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_1;

#line 683
    }
    else
    {

#line 683
        dUVdx_0 = float2(0.0f) ;

#line 683
    }

#line 683
    float2 dUVdy_0;
    if(okY_0)
    {

#line 684
        dUVdy_0 = uv0_1 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_1;

#line 684
    }
    else
    {

#line 684
        dUVdy_0 = float2(0.0f) ;

#line 684
    }


    float lx_0 = length(dUVdx_0);
    if(lx_0 > 0.5f)
    {

#line 688
        dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 688
    }
    float ly_0 = length(dUVdy_0);
    if(ly_0 > 0.5f)
    {

#line 690
        dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 690
    }



    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S138)) <= 0.0f;
    if(outside_0)
    {

#line 696
        bg_0 = ng_1;

#line 696
    }
    else
    {

#line 696
        bg_0 = - ng_1;

#line 696
    }

#line 696
    float3 _S175 = vertexNormal_0(i0_0, &kernelContext_24);

#line 696
    float3 _S176 = vertexNormal_0(i1_0, &kernelContext_24);

#line 696
    float3 _S177 = vertexNormal_0(i2_0, &kernelContext_24);

#line 701
    float3 nsObj_0 = _S167 * _S175 + _S168 * _S176 + _S169 * _S177;
    float3 _S178 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 705
    float3 ns_0;

#line 705
    float3 wn0_0;

#line 705
    float3 wn1_0;

#line 705
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 706
        thread InstXform_0 _S179 = _S156;

#line 706
        NormalXform_0 _S180 = makeNormalXform_0(&_S179);

#line 706
        thread NormalXform_0 _S181 = _S180;

#line 706
        float3 _S182 = xformNormal_0(&_S181, _S175);

#line 706
        thread NormalXform_0 _S183 = _S180;

#line 706
        float3 _S184 = xformNormal_0(&_S183, _S176);

#line 706
        thread NormalXform_0 _S185 = _S180;

#line 706
        float3 _S186 = xformNormal_0(&_S185, _S177);

#line 712
        float3 ns_1 = normalize(_S167 * _S182 + _S168 * _S184 + _S169 * _S186);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 713
            ns_0 = - ns_1;

#line 713
        }
        else
        {

#line 713
            ns_0 = ns_1;

#line 713
        }

#line 713
        wn0_0 = _S182;

#line 713
        wn1_0 = _S184;

#line 713
        wn2_0 = _S186;

#line 706
    }
    else
    {

#line 706
        ns_0 = ng_1;

#line 706
        wn0_0 = _S178;

#line 706
        wn1_0 = _S178;

#line 706
        wn2_0 = _S178;

#line 706
    }

#line 706
    float3 n_6;

#line 716
    if(outside_0)
    {

#line 716
        n_6 = ns_0;

#line 716
    }
    else
    {

#line 716
        n_6 = - ns_0;

#line 716
    }

#line 721
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    float2 _S187 = float2(1.0f) ;
    float3 _S188 = float3(1.0f) ;

#line 727
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 728
        albedo_2 = albedo_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 728
    }
    else
    {

#line 728
        albedo_2 = albedo_1;

#line 728
    }

#line 728
    float2 texRM_0;

#line 734
    if(texMR_0 > 0U)
    {

#line 734
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 734
    }
    else
    {

#line 734
        texRM_0 = _S187;

#line 734
    }

#line 734
    float3 texEmission_0;

#line 740
    if(texEm_0 > 0U)
    {

#line 740
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 740
    }
    else
    {

#line 740
        texEmission_0 = _S188;

#line 740
    }

#line 740
    bool fullGbuf_0;

#line 740
    float3 gbufNormal_0;

#line 740
    float3 n_7;

#line 746
    if(texNm_0 > 0U)
    {
        float _S189 = d1_0.x;

#line 748
        float _S190 = d2_0.y;

#line 748
        float _S191 = d2_0.x;

#line 748
        float _S192 = d1_0.y;

#line 748
        float det_0 = _S189 * _S190 - _S191 * _S192;

#line 748
        float3 _S193 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S190)  - e2_1 * float3(_S192) ) / _S193;
        float3 dPdv_0 = (e2_1 * float3(_S189)  - e1_1 * float3(_S191) ) / _S193;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 752
            fullGbuf_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 752
        }
        else
        {

#line 752
            fullGbuf_0 = false;

#line 752
        }

#line 752
        if(fullGbuf_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 756
                gbufNormal_0 = - bt_0;

#line 756
            }
            else
            {

#line 756
                gbufNormal_0 = bt_0;

#line 756
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S194 = mi_1 + 14U;

#line 761
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S194]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S194]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 762
                n_7 = ns_2;

#line 762
            }
            else
            {

#line 762
                n_7 = - ns_2;

#line 762
            }

#line 752
        }
        else
        {

#line 752
            n_7 = n_6;

#line 752
        }

#line 746
    }
    else
    {

#line 746
        n_7 = n_6;

#line 746
    }

#line 767
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];

#line 773
    bool _S195 = sss_0 > 0.0010000000474974513f;

#line 773
    float3 nSss_0;

#line 773
    float3 sssRadNorm_0;

#line 773
    float sssWrap_0;

#line 773
    float sssDiffMax_0;

#line 773
    if(_S195)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S188 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S196 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_0 * (0.18000000715255737f + _S196 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S197 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 783
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 783
        }
        else
        {

#line 783
            gbufNormal_0 = n_7;

#line 783
        }



        float _S198 = clamp(sss_0 * (0.2199999988079071f + 0.55000001192092896f * _S196), 0.0f, 0.55000001192092896f);
        if(_S196 > 9.9999997473787516e-06f)
        {

#line 788
            ns_0 = sssDiffLen_0 / float3(_S196) ;

#line 788
        }
        else
        {

#line 788
            ns_0 = _S188;

#line 788
        }

#line 788
        nSss_0 = _S197;

#line 788
        sssWrap_0 = _S198;

#line 788
        sssDiffMax_0 = _S196;

#line 788
        sssRadNorm_0 = ns_0;

#line 773
    }
    else
    {

#line 773
        gbufNormal_0 = n_7;

#line 773
        nSss_0 = n_7;

#line 773
        sssWrap_0 = 0.0f;

#line 773
        sssDiffMax_0 = 0.0f;

#line 773
        sssRadNorm_0 = _S188;

#line 773
    }

#line 790
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[mi_1 + 23U]);
    if(texOp_0 > 0U)
    {

#line 795
        fullGbuf_0 = primOp_0 > 0.0f;

#line 795
    }
    else
    {

#line 795
        fullGbuf_0 = false;

#line 795
    }

#line 795
    float primOp_1;

#line 795
    if(fullGbuf_0)
    {

#line 795
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 795
    }
    else
    {

#line 795
        primOp_1 = primOp_0;

#line 795
    }

#line 801
    if((&kernelContext_24)->params_0[52U] != 0U)
    {
        uint po_2 = (&kernelContext_24)->lights_0[(&kernelContext_24)->params_0[52U] - 1U + _S143];
        if(po_2 != 0U)
        {

#line 804
            primOp_1 = primOp_1 * (as_type<float>(((&kernelContext_24)->lights_0[po_2 + 3U])));

#line 804
        }

#line 801
    }

#line 807
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S138;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 811
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 811
    }



    float2 _S199 = float2(0.0f) ;
    if(hasPrev_0)
    {

#line 816
        float3 _S200 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S201 = _S167 * _S200;

#line 818
        float3 _S202 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 818
        float3 _S203 = _S201 + _S168 * _S202;

#line 818
        float3 _S204 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 818
        float3 _S205 = prevTransformPoint_0(_S143, _S203 + _S169 * _S204, &kernelContext_24);

#line 818
        float2 _S206 = projectPrevPoint_0(_S205, float(w_6), float(h_5), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 818
        motion_0 = _S206;

#line 816
    }
    else
    {

#line 816
        motion_0 = _S199;

#line 816
    }

#line 826
    if(_S131)
    {

#line 826
        fullGbuf_0 = _S127 == h_5;

#line 826
    }
    else
    {

#line 826
        fullGbuf_0 = false;

#line 826
    }
    uint _S207 = 4U * pixel_2;

#line 827
    *((&kernelContext_24)->albedoDepth_0+_S207) = albedo_2.x;
    uint _S208 = _S207 + 1U;

#line 828
    *((&kernelContext_24)->albedoDepth_0+_S208) = albedo_2.y;
    uint _S209 = _S207 + 2U;

#line 829
    *((&kernelContext_24)->albedoDepth_0+_S209) = albedo_2.z;
    uint _S210 = _S207 + 3U;

#line 830
    *((&kernelContext_24)->albedoDepth_0+_S210) = depth_0;
    uint _S211 = 2U * pixel_2;

#line 831
    *((&kernelContext_24)->motionOut_0+_S211) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S211 + 1U)) = motion_0.y;
    uint2 _S212 = tid_0.xy;

#line 833
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S212);
    uint _S213 = _S143 + 1U;

#line 834
    uint _S214 = matIdx_0 + 1U;

#line 834
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S213, _S214, int(0), int(0)),_S212);

#line 834
    bool isVolWater_0;

#line 834
    float3 emission_2;

#line 834
    float3 directDiffuse_2;

#line 834
    float eta_2;
    if(fullGbuf_0)
    {
        uint _S215 = 3U * pixel_2;

#line 837
        *((&kernelContext_24)->normalsOut_0+_S215) = gbufNormal_0.x;
        uint _S216 = _S215 + 1U;

#line 838
        float _S217 = gbufNormal_0.y;

#line 838
        *((&kernelContext_24)->normalsOut_0+_S216) = _S217;
        uint _S218 = _S215 + 2U;

#line 839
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

#line 849
                isVolWater_0 = s1_0 >= 0.0f;

#line 849
            }
            else
            {

#line 849
                isVolWater_0 = false;

#line 849
            }

#line 849
            if(isVolWater_0)
            {

#line 849
                isVolWater_0 = s2_1 >= 0.0f;

#line 849
            }
            else
            {

#line 849
                isVolWater_0 = false;

#line 849
            }

#line 849
            if(isVolWater_0)
            {

#line 849
                eta_2 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 849
            }
            else
            {

#line 849
                eta_2 = -1.0f;

#line 849
            }


            float _S219 = d1_0.x;

#line 852
            float _S220 = d2_0.x;

#line 852
            float detT_0 = _S219 * d2_0.y - d1_0.y * _S220;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 854
                emission_2 = (float3(_S219)  * e2_1 - float3(_S220)  * e1_1) / float3(detT_0) ;

#line 854
            }
            else
            {

#line 854
                emission_2 = _S178;

#line 854
            }

            float3 tCand_0 = emission_2 - gbufNormal_0 * float3(dot(emission_2, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S217)) < 0.89999997615814209f)
                {

#line 859
                    directDiffuse_2 = float3(0.0f, 1.0f, 0.0f);

#line 859
                }
                else
                {

#line 859
                    directDiffuse_2 = float3(1.0f, 0.0f, 0.0f);

#line 859
                }

#line 859
                emission_2 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;

#line 857
            }
            else
            {

#line 857
                emission_2 = tCand_0;

#line 857
            }

#line 862
            float3 strandTangent_0 = normalize(emission_2);

            *((&kernelContext_24)->uvSdfOut_0+_S215) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S216) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S218) = eta_2;
            *((&kernelContext_24)->tangentOut_0+_S215) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S216) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S218) = strandTangent_0.z;

#line 843
        }

#line 835
    }

#line 873
    if(skipLighting_0)
    {

#line 874
        return;
    }

    float3 emission_3 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    if((&kernelContext_24)->params_0[52U] != 0U)
    {
        uint po_3 = (&kernelContext_24)->lights_0[(&kernelContext_24)->params_0[52U] - 1U + _S143];
        if(po_3 != 0U)
        {

            float3 emission_4 = emission_3 + float3((as_type<float>(((&kernelContext_24)->lights_0[po_3 + 4U]))), (as_type<float>(((&kernelContext_24)->lights_0[po_3 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[po_3 + 6U]))));

#line 884
            albedo_2 = albedo_2 * float3((as_type<float>(((&kernelContext_24)->lights_0[po_3]))), (as_type<float>(((&kernelContext_24)->lights_0[po_3 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[po_3 + 2U]))));

#line 884
            emission_2 = emission_4;

#line 881
        }
        else
        {

#line 881
            emission_2 = emission_3;

#line 881
        }

#line 878
    }
    else
    {

#line 878
        emission_2 = emission_3;

#line 878
    }

#line 887
    float metallic_1 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_0 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S221 = max(rough_0 * rough_0, 0.0010000000474974513f);
    if(outside_0)
    {

#line 892
        eta_2 = ior_1;

#line 892
    }
    else
    {

#line 892
        eta_2 = 1.0f / ior_1;

#line 892
    }

    thread float3 T_0;

#line 894
    thread float3 B_0;
    basis_0(n_7, &T_0, &B_0);
    float _S222 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 896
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

#line 907
        primOp_1 = (&kernelContext_24)->materials_0[mi_1 + 15U];

#line 907
    }
    else
    {

#line 907
        primOp_1 = 0.0f;

#line 907
    }

#line 907
    (&surf_0)->coat_0 = primOp_1;
    uint _S223 = mi_1 + 16U;

#line 908
    (&surf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S223] * (&kernelContext_24)->materials_0[_S223], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S222, 1.5f);
    if(outside_0)
    {

#line 910
        ns_0 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);

#line 910
    }
    else
    {

#line 910
        ns_0 = _S178;

#line 910
    }

#line 910
    (&surf_0)->sheenColor_0 = ns_0;
    float _S224 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S225 = max((&kernelContext_24)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S225 * _S225;
    if(_S224 > 0.0f)
    {

#line 914
        float _S226 = sheenAlbedo_0(_S222, _S225, &kernelContext_24);

#line 914
        primOp_1 = _S224 * _S226;

#line 914
    }
    else
    {

#line 914
        primOp_1 = 0.0f;

#line 914
    }

#line 914
    (&surf_0)->sheenP_0 = primOp_1;

#line 921
    thread array<SlotAccum_0, int(4)> slots_2;

#line 921
    uint li_0;
    if(writeLightingCompiled_0)
    {

#line 922
        li_0 = 0U;

        for(;;)
        {

#line 924
            if(li_0 < 4U)
            {
            }
            else
            {

#line 924
                break;
            }

#line 924
            uint _S227 = li_0;

            (&slots_2[_S227])->u_2 = _S178;
            (&slots_2[_S227])->w_4 = 0.0f;
            (&slots_2[_S227])->wr_0 = 0.0f;
            (&slots_2[_S227])->s_6 = _S178;
            (&slots_2[_S227])->wdWi_0 = _S178;
            (&slots_2[_S227])->wdLit_0 = 0.0f;

#line 924
            li_0 = li_0 + 1U;

#line 924
        }

#line 922
    }

#line 936
    if(hasSmoothNormals_0)
    {

#line 936
        ns_0 = shadingPointOffset_0(p_4, _S159, _S162, _S165, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 936
    }
    else
    {

#line 936
        ns_0 = p_4;

#line 936
    }

#line 936
    float3 _S228 = float3(9.9999997473787516e-05f) ;
    float3 _S229 = ns_0 + bg_0 * _S228;

#line 937
    uint _S230 = recvMask_0(_S143, &kernelContext_24);



    uint _S231 = (&kernelContext_24)->params_0[5U];

#line 941
    li_0 = 0U;

#line 941
    directDiffuse_2 = _S178;

#line 941
    float3 specular_3 = _S178;

#line 941
    float visTotal_2 = 0.0f;

#line 941
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 942
        if(li_0 < _S231)
        {
        }
        else
        {

#line 942
            break;
        }
        uint o_9 = li_0 * 16U;
        uint kind_0 = (&kernelContext_24)->lights_0[o_9];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 947
            isVolWater_0 = !writeLighting_0;

#line 947
        }
        else
        {

#line 947
            isVolWater_0 = false;

#line 947
        }

#line 947
        if(isVolWater_0)
        {

#line 948
            li_0 = li_0 + 1U;

#line 942
            continue;
        }

#line 949
        if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S230) == 0U)
        {

#line 950
            li_0 = li_0 + 1U;

#line 942
            continue;
        }

#line 952
        float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));



        if(kind_0 == 1U)
        {

#line 957
            inWater_0 = true;

#line 957
        }
        else
        {

#line 957
            inWater_0 = virt_0;

#line 957
        }

#line 957
        if(inWater_0)
        {

#line 957
            wi_1 = - normalize(vec_0);

#line 957
            dist_0 = 1.00000001504746622e+30f;

#line 957
            liRad_0 = col_0;

#line 957
        }
        else
        {

#line 965
            float3 toL_0 = vec_0 - p_4;
            float _S232 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S232);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S232) ;
            uint _S233 = o_9 + 15U;

#line 970
            if((&kernelContext_24)->lights_0[_S233] != 0U)
            {

#line 970
                float _S234 = iesFactor_0((&kernelContext_24)->lights_0[_S233] - 1U, - wi_2, &kernelContext_24);

#line 970
                liRad_0 = liRad_1 * float3(_S234) ;

#line 970
            }
            else
            {

#line 970
                liRad_0 = liRad_1;

#line 970
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 975
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 972
            }
            else
            {

#line 972
                wi_1 = liRad_0;

#line 972
            }

#line 956
            float3 _S235 = wi_1;

#line 956
            wi_1 = wi_2;

#line 956
            dist_0 = dist_1;

#line 956
            liRad_0 = _S235;
        }

#line 979
        float c_2 = dot(n_7, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S195)
        {

#line 981
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 981
        }
        else
        {

#line 981
            cWrap_0 = max(c_2, 0.0f);

#line 981
        }
        if(_S195)
        {

#line 982
            promotedGuide_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 982
        }
        else
        {

#line 982
            promotedGuide_0 = false;

#line 982
        }

#line 982
        if(promotedGuide_0)
        {

#line 982
            hasSssVol_0 = outside_0;

#line 982
        }
        else
        {

#line 982
            hasSssVol_0 = false;

#line 982
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S236 = c_2 > 0.0f;

#line 984
        if(_S236)
        {

#line 984
            inWater_1 = true;

#line 984
        }
        else
        {

#line 984
            if(hasSssVol_0)
            {

#line 984
                inWater_1 = cWrap_0 > 0.0f;

#line 984
            }
            else
            {

#line 984
                inWater_1 = false;

#line 984
            }

#line 984
        }

#line 984
        if(inWater_1)
        {

#line 984
            float _S237 = shadowTransmittance_0(_S229, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


            thread Lobes_0 l_2;
            (&l_2)->diffuse_0 = _S178;
            (&l_2)->specular_0 = _S178;
            if(_S236)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 992
                thread Surface_0 _S238 = surf_0;

#line 992
                Lobes_0 _S239 = evalLobes_0(&_S238, woL_1, wiL_1, &kernelContext_24);
                l_2 = _S239;

#line 990
            }

#line 995
            if(hasSssVol_0)
            {

#line 995
                _S121 = cWrap_0 > 0.0f;

#line 995
            }
            else
            {

#line 995
                _S121 = false;

#line 995
            }

#line 995
            if(_S121)
            {

                (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S188, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 995
            }

#line 1000
            float3 cd_0 = (&l_2)->diffuse_0 * liRad_0;
            float3 cs_0 = (&l_2)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 1002
                float3 _S240 = float3(_S237) ;


                float3 specular_4 = specular_3 + cs_0 * _S240;

#line 1005
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S240;

#line 1005
                specular_2 = specular_4;

#line 1002
            }
            else
            {

#line 1002
                directDiffuse_1 = directDiffuse_2;

#line 1002
                specular_2 = specular_3;

#line 1002
            }

#line 1007
            if(writeLightingCompiled_0)
            {

#line 1007
                _S122 = writeLighting_0;

#line 1007
            }
            else
            {

#line 1007
                _S122 = false;

#line 1007
            }

#line 1007
            if(_S122)
            {

#line 1007
                _S123 = _S236;

#line 1007
            }
            else
            {

#line 1007
                _S123 = false;

#line 1007
            }

#line 1007
            if(_S123)
            {
                if(virt_0)
                {

#line 1009
                    visLit_1 = 0.0f;

#line 1009
                }
                else
                {

#line 1009
                    visLit_1 = lum_0(cd_0 + cs_0);

#line 1009
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S237 * visLit_1;

#line 1011
                float3 _S241 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S241, cs_0 / _S241, wi_1, _S237, _S237 * c_2);

#line 1012
                visTotal_1 = visTotal_3;

#line 1012
                visLit_1 = visLit_3;

#line 1007
            }
            else
            {

#line 1007
                visTotal_1 = visTotal_2;

#line 1007
                visLit_1 = visLit_2;

#line 1007
            }

#line 984
        }
        else
        {

#line 984
            directDiffuse_1 = directDiffuse_2;

#line 984
            specular_2 = specular_3;

#line 984
            visTotal_1 = visTotal_2;

#line 984
            visLit_1 = visLit_2;

#line 984
        }

#line 984
        directDiffuse_2 = directDiffuse_1;

#line 984
        specular_3 = specular_2;

#line 984
        visTotal_2 = visTotal_1;

#line 984
        visLit_2 = visLit_1;

#line 942
        li_0 = li_0 + 1U;

#line 942
    }

#line 1018
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 1018
    float3 curOrg_0;

#line 1018
    float3 waterBodyColor_0;

#line 1018
    float lEta_0;

#line 1018
    uint layer_1;

#line 1018
    uint sli_0;
    if(emitterCount_0 > 0U)
    {
        uint _S242 = pixel_2 * 1973U + (&kernelContext_24)->params_0[4U] * 9277U + 26699U;
        if(emitterCount_0 <= 8U)
        {

#line 1022
            isVolWater_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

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

            uint _S243 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1025
            uint _S244 = max(_S243, 1U);
            float _S245 = 1.0f / float(_S244);

#line 1026
            layer_1 = 0U;
            for(;;)
            {

#line 1027
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1027
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S230) == 0U)
                {

#line 1031
                    layer_1 = layer_1 + 1U;

#line 1027
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S246 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S247 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S248 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1037
                sli_0 = 0U;

#line 1037
                directDiffuse_1 = directDiffuse_2;

#line 1037
                specular_2 = specular_3;

#line 1037
                cWrap_0 = visTotal_2;

#line 1037
                visLit_1 = visLit_2;

                for(;;)
                {

#line 1039
                    if(sli_0 < _S244)
                    {
                    }
                    else
                    {

#line 1039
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

#line 1051
                        isVolWater_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1051
                    }
                    else
                    {

#line 1051
                        isVolWater_0 = false;

#line 1051
                    }

#line 1051
                    if(isVolWater_0)
                    {

#line 1051
                        float _S250 = shadowTransmittance_0(_S229, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 1054
                        thread Surface_0 _S251 = surf_0;

#line 1054
                        Lobes_0 _S252 = evalLobes_0(&_S251, woL_1, wiL_2, &kernelContext_24);

#line 1054
                        float3 _S253 = float3((_S247 * cosl_0 / _S249 * _S245)) ;


                        float3 cd_1 = _S252.diffuse_0 * _S246 * _S253;
                        float3 cs_1 = _S252.specular_0 * _S246 * _S253;
                        if(_S250 > 0.0f)
                        {

#line 1059
                            float3 _S254 = float3(_S250) ;


                            float3 specular_5 = specular_2 + cs_1 * _S254;

#line 1062
                            curOrg_0 = directDiffuse_1 + cd_1 * _S254;

#line 1062
                            waterBodyColor_0 = specular_5;

#line 1059
                        }
                        else
                        {

#line 1059
                            curOrg_0 = directDiffuse_1;

#line 1059
                            waterBodyColor_0 = specular_2;

#line 1059
                        }

#line 1064
                        if(writeLightingCompiled_0)
                        {

#line 1064
                            inWater_0 = writeLighting_0;

#line 1064
                        }
                        else
                        {

#line 1064
                            inWater_0 = false;

#line 1064
                        }

#line 1064
                        if(inWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_1);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S250 * vv_0;

#line 1068
                            float3 _S255 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S255, cs_1 / _S255, wi_3, _S250, _S250 * cosi_1);

#line 1069
                            visTotal_1 = visTotal_4;

#line 1069
                            lEta_0 = visLit_4;

#line 1064
                        }
                        else
                        {

#line 1064
                            visTotal_1 = cWrap_0;

#line 1064
                            lEta_0 = visLit_1;

#line 1064
                        }

#line 1064
                        directDiffuse_1 = curOrg_0;

#line 1064
                        specular_2 = waterBodyColor_0;

#line 1064
                        cWrap_0 = visTotal_1;

#line 1064
                        visLit_1 = lEta_0;

#line 1051
                    }

#line 1039
                    sli_0 = sli_0 + 1U;

#line 1039
                }

#line 1039
                directDiffuse_2 = directDiffuse_1;

#line 1039
                specular_3 = specular_2;

#line 1039
                visTotal_2 = cWrap_0;

#line 1039
                visLit_2 = visLit_1;

#line 1027
                layer_1 = layer_1 + 1U;

#line 1027
            }

#line 1022
        }
        else
        {

#line 1078
            uint _S256 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S257 = 1.0f / float(_S256);

#line 1079
            layer_1 = 0U;
            for(;;)
            {

#line 1080
                if(layer_1 < _S256)
                {
                }
                else
                {

#line 1080
                    break;
                }

                float u1_0 = hash01_0(_S242 + layer_1 * 193U + 17U);
                float u2_1 = hash01_0(_S242 + layer_1 * 389U + 53U);

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, hash01_0(_S242 + layer_1 * 97U)) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S230) == 0U)
                {

#line 1088
                    layer_1 = layer_1 + 1U;

#line 1080
                    continue;
                }

#line 1089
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

#line 1104
                    isVolWater_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1104
                }
                else
                {

#line 1104
                    isVolWater_0 = false;

#line 1104
                }

#line 1104
                if(isVolWater_0)
                {

#line 1104
                    float _S260 = shadowTransmittance_0(_S229, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 1107
                    thread Surface_0 _S261 = surf_0;

#line 1107
                    Lobes_0 _S262 = evalLobes_0(&_S261, woL_1, wiL_3, &kernelContext_24);

#line 1107
                    float3 _S263 = float3((area_0 * cosl_1 / (_S259 * _S258) * _S257)) ;


                    float3 cd_2 = _S262.diffuse_0 * le_0 * _S263;
                    float3 cs_2 = _S262.specular_0 * le_0 * _S263;
                    if(_S260 > 0.0f)
                    {

#line 1112
                        float3 _S264 = float3(_S260) ;


                        float3 specular_6 = specular_3 + cs_2 * _S264;

#line 1115
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S264;

#line 1115
                        specular_2 = specular_6;

#line 1112
                    }
                    else
                    {

#line 1112
                        directDiffuse_1 = directDiffuse_2;

#line 1112
                        specular_2 = specular_3;

#line 1112
                    }

#line 1117
                    if(writeLightingCompiled_0)
                    {

#line 1117
                        inWater_0 = writeLighting_0;

#line 1117
                    }
                    else
                    {

#line 1117
                        inWater_0 = false;

#line 1117
                    }

#line 1117
                    if(inWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_2);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S260 * vv_1;

#line 1121
                        float3 _S265 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S265, cs_2 / _S265, wi_4, _S260, _S260 * cosi_2);

#line 1122
                        cWrap_0 = visTotal_5;

#line 1122
                        visLit_1 = visLit_5;

#line 1117
                    }
                    else
                    {

#line 1117
                        cWrap_0 = visTotal_2;

#line 1117
                        visLit_1 = visLit_2;

#line 1117
                    }

#line 1104
                }
                else
                {

#line 1104
                    directDiffuse_1 = directDiffuse_2;

#line 1104
                    specular_2 = specular_3;

#line 1104
                    cWrap_0 = visTotal_2;

#line 1104
                    visLit_1 = visLit_2;

#line 1104
                }

#line 1104
                directDiffuse_2 = directDiffuse_1;

#line 1104
                specular_3 = specular_2;

#line 1104
                visTotal_2 = cWrap_0;

#line 1104
                visLit_2 = visLit_1;

#line 1080
                layer_1 = layer_1 + 1U;

#line 1080
            }

#line 1022
        }

#line 1019
    }

#line 1019
    float _S266 = pf_0(46U, &kernelContext_24);

#line 1131
    bool _S267 = _S266 > 0.0f;

#line 1131
    if(_S267)
    {

#line 1131
        if(hasEnv_0)
        {

#line 1131
            isVolWater_0 = true;

#line 1131
        }
        else
        {

#line 1131
            isVolWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1131
        }

#line 1131
    }
    else
    {

#line 1131
        isVolWater_0 = false;

#line 1131
    }

#line 1131
    if(isVolWater_0)
    {

        if(hasEnv_0)
        {

#line 1134
            float3 _S268 = envRadiance_0(n_7, &kernelContext_24);

#line 1134
            float3 _S269 = float3(0.5f)  * _S268;

#line 1134
            float3 _S270 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1134
            float3 _S271 = float3(0.25f) ;

#line 1134
            float3 _S272 = _S269 + _S271 * _S270;

#line 1134
            float3 _S273 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1134
            directDiffuse_1 = _S272 + _S271 * _S273;

#line 1134
        }
        else
        {

#line 1134
            directDiffuse_1 = sky_0;

#line 1134
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1137
            float3 _S274 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1137
            specular_2 = _S274;

#line 1137
        }
        else
        {

#line 1137
            specular_2 = sky_0;

#line 1137
        }

#line 1137
        float3 _S275 = float3(_S266) ;

#line 1142
        float3 specular_7 = specular_3 + _S275 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_1) ), _S222) * float3((1.0f - rough_0 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S178, _S188) * specular_2;

#line 1142
        directDiffuse_1 = _S275 * float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1142
        specular_3 = specular_7;

#line 1131
    }
    else
    {

#line 1131
        directDiffuse_1 = _S178;

#line 1131
    }

#line 1148
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1150
            isVolWater_0 = outside_0;

#line 1150
        }
        else
        {

#line 1150
            isVolWater_0 = false;

#line 1150
        }


        if(_S266 <= 0.0f)
        {

#line 1153
            inWater_0 = !isVolWater_0;

#line 1153
        }
        else
        {

#line 1153
            inWater_0 = false;

#line 1153
        }

#line 1153
        if(inWater_0)
        {

#line 1153
            if(hasEnv_0)
            {

#line 1153
                inWater_0 = true;

#line 1153
            }
            else
            {

#line 1153
                inWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1153
            }

#line 1153
        }
        else
        {

#line 1153
            inWater_0 = false;

#line 1153
        }

#line 1153
        if(inWater_0)
        {

            if(hasEnv_0)
            {

#line 1156
                float3 _S276 = envRadiance_0(n_7, &kernelContext_24);

#line 1156
                float3 _S277 = float3(0.5f)  * _S276;

#line 1156
                float3 _S278 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1156
                float3 _S279 = float3(0.25f) ;

#line 1156
                float3 _S280 = _S277 + _S279 * _S278;

#line 1156
                float3 _S281 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1156
                specular_2 = _S280 + _S279 * _S281;

#line 1156
            }
            else
            {

#line 1156
                specular_2 = sky_0;

#line 1156
            }

#line 1156
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1153
        }

#line 1153
        float3 _S282 = float3(primOp_2) ;

#line 1161
        float3 directDiffuse_3 = directDiffuse_2 * _S282;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S282;
        float3 specular_8 = specular_3 * _S282;
        float3 emission_5 = emission_2 * _S282;
        float3 _S283 = float3((1.0f - primOp_2)) ;
        float3 _S284 = p_4 + _S138 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S285 = hitT_0;



        if(isVolWater_0)
        {

#line 1171
            sssWrap_0 = 1.0f;

#line 1171
        }
        else
        {

#line 1171
            sssWrap_0 = 0.0f;

#line 1171
        }

#line 1171
        float3 _S286 = float3(0.34000000357627869f) ;

#line 1171
        float3 _S287 = float3(0.05000000074505806f) ;

        float3 _S288 = ((_S188 - volAbs_0) * _S286 + _S287) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1175
            layer_1 = 0U;

            for(;;)
            {

#line 1177
                if(layer_1 < _S231)
                {
                }
                else
                {

#line 1177
                    specular_2 = _S178;

#line 1177
                    break;
                }
                uint so_0 = layer_1 * 16U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S289 = sWi_0.y;

#line 1183
                    if(_S289 > 0.0f)
                    {

#line 1183
                        float _S290 = shadowTransmittance_0(p_4 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1183
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S289 * _S290)) , _S178, float3(0.2800000011920929f) );

#line 1183
                    }
                    else
                    {

#line 1183
                        specular_2 = _S178;

#line 1183
                    }

#line 1189
                    break;
                }

#line 1177
                layer_1 = layer_1 + 1U;

#line 1177
            }

#line 1175
        }
        else
        {

#line 1175
            specular_2 = _S178;

#line 1175
        }

#line 1193
        if(hasEnv_0)
        {

#line 1193
            float3 _S291 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1193
            bg_0 = _S291;

#line 1193
        }
        else
        {

#line 1193
            bg_0 = sky_0;

#line 1193
        }

#line 1193
        float3 _S292 = float3(0.045000001788139343f) ;

#line 1193
        float3 _S293 = volAbs_0 * (_S292 * bg_0 + specular_2);

#line 1193
        curOrg_0 = _S284;

#line 1193
        inWater_0 = isVolWater_0;

#line 1193
        waterBodyColor_0 = _S293;

#line 1193
        promotedGuide_0 = isVolWater_0;

#line 1193
        float3 waterSigmaA_0 = _S288;

#line 1193
        cWrap_0 = sssWrap_0;

#line 1193
        layer_1 = 0U;

#line 1193
        float3 remain_0 = _S283;

#line 1193
        directDiffuse_1 = indirectDiffuse_1;

#line 1193
        emission_2 = emission_5;

#line 1193
        visLit_1 = _S285;

#line 1193
        directDiffuse_2 = directDiffuse_3;

#line 1193
        specular_3 = specular_8;

        for(;;)
        {

#line 1195
            if(layer_1 < 4U)
            {

#line 1195
                isVolWater_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1195
            }
            else
            {

#line 1195
                isVolWater_0 = false;

#line 1195
            }

#line 1195
            if(isVolWater_0)
            {
            }
            else
            {

#line 1195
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

#line 1204
                bool _S294 = ((&cq_0)->next());

#line 1204
                if(_S294)
                {
                }
                else
                {

#line 1204
                    break;
                }

#line 1204
            }
            uint _S295 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1205
            if(_S295 != 1U)
            {
                if(inWater_0)
                {

#line 1207
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1207
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1214
                            float3 _S296 = envRadiance_0(_S138, &kernelContext_24);

#line 1214
                            bg_0 = _S296;

#line 1214
                        }
                        else
                        {

#line 1214
                            bg_0 = sky_0;

#line 1214
                        }

#line 1214
                        emission_2 = emission_2 + remain_0 * bg_0;

#line 1212
                    }

#line 1207
                }

#line 1216
                if(!promotedGuide_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S212);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S212);

#line 1219
                    cWrap_0 = 0.0f;

#line 1216
                }

#line 1222
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visLit_1 + stepT_0;

#line 1229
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

#line 1245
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

#line 1254
                hasSssVol_0 = opL_0 > 0.0f;

#line 1254
            }
            else
            {

#line 1254
                hasSssVol_0 = false;

#line 1254
            }

#line 1254
            if(hasSssVol_0)
            {

#line 1254
                visTotal_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1254
            }
            else
            {

#line 1254
                visTotal_1 = opL_0;

#line 1254
            }

#line 1260
            float opL_1 = clamp(visTotal_1, 0.0f, 1.0f);
            if(opL_1 < 0.004999999888241291f)
            {

#line 1195
                uint _S302 = layer_1 + 1U;

#line 1195
                curOrg_0 = _S298;

#line 1195
                layer_1 = _S302;

#line 1195
                visLit_1 = curT_0;

#line 1195
                continue;
            }

#line 1195
            float3 remain_1;

#line 1195
            float3 indirectDiffuse_2;

#line 1264
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S297);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S188 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1269
                inWater_1 = false;

#line 1269
                remain_1 = remain_2;

#line 1269
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1264
            }
            else
            {

#line 1264
                inWater_1 = inWater_0;

#line 1264
                remain_1 = remain_0;

#line 1264
                indirectDiffuse_2 = directDiffuse_1;

#line 1264
            }

#line 1273
            uint _S303 = lInst_0 + 4U;

#line 1273
            float3 _S304 = vertexPos_0(li0_0, &kernelContext_24);

#line 1273
            float3 _S305 = transformPoint_0(_S303, _S304, &kernelContext_24);

#line 1273
            float3 _S306 = vertexPos_0(li1_0, &kernelContext_24);

#line 1273
            float3 _S307 = transformPoint_0(_S303, _S306, &kernelContext_24);

#line 1273
            float3 _S308 = vertexPos_0(li2_0, &kernelContext_24);

#line 1273
            float3 _S309 = transformPoint_0(_S303, _S308, &kernelContext_24);


            float3 le1_0 = _S307 - _S305;
            float3 le2_0 = _S309 - _S305;

            thread float ltX_0;
            thread float2 lbX_0;
            bool lokX_0 = intersectTriPlane_0(org_1, _S170, _S305, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1279
            thread float ltY_0;
            thread float2 lbY_0;

            bool lokY_0 = intersectTriPlane_0(org_1, _S171, _S305, le1_0, le2_0, &ltY_0, &lbY_0);

#line 1282
            float2 ldUVdx_0;
            if(lokX_0)
            {

#line 1283
                ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1283
            }
            else
            {

#line 1283
                ldUVdx_0 = _S199;

#line 1283
            }

#line 1283
            float2 ldUVdy_0;
            if(lokY_0)
            {

#line 1284
                ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1284
            }
            else
            {

#line 1284
                ldUVdy_0 = _S199;

#line 1284
            }
            float llx_0 = length(ldUVdx_0);

#line 1285
            float2 ldUVdx_1;
            if(llx_0 > 0.5f)
            {

#line 1286
                ldUVdx_1 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1286
            }
            else
            {

#line 1286
                ldUVdx_1 = ldUVdx_0;

#line 1286
            }
            float lly_0 = length(ldUVdy_0);

#line 1287
            float2 ldUVdy_1;
            if(lly_0 > 0.5f)
            {

#line 1288
                ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1288
            }
            else
            {

#line 1288
                ldUVdy_1 = ldUVdy_0;

#line 1288
            }

            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S138)) <= 0.0f;

#line 1291
            float3 lNout_0;
            if(lOut_0)
            {

#line 1292
                lNout_0 = lNg_0;

#line 1292
            }
            else
            {

#line 1292
                lNout_0 = - lNg_0;

#line 1292
            }

#line 1292
            float3 _S310 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S311 = float3(lb0_0)  * _S310;

#line 1294
            float3 _S312 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1294
            float3 _S313 = _S311 + float3(lb1_0)  * _S312;

#line 1294
            float3 _S314 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1294
            float3 lNsObj_0 = _S313 + float3(lb2_0)  * _S314;

#line 1294
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1295
                float3 _S315 = transformNormal_0(_S303, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S315);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1298
                    lNs_0 = - lNs_1;

#line 1298
                }
                else
                {

#line 1298
                    lNs_0 = lNs_1;

#line 1298
                }

#line 1295
            }
            else
            {

#line 1295
                lNs_0 = lNg_0;

#line 1295
            }

#line 1295
            float3 lN_0;

#line 1301
            if(lOut_0)
            {

#line 1301
                lN_0 = lNs_0;

#line 1301
            }
            else
            {

#line 1301
                lN_0 = - lNs_0;

#line 1301
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);
            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1308
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1311
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1311
            }
            else
            {

#line 1311
                lAlb_1 = lAlb_0;

#line 1311
            }

#line 1311
            float2 lTexRM_0;

            if(lTexMR_0 > 0U)
            {

#line 1313
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).yz;

#line 1313
            }
            else
            {

#line 1313
                lTexRM_0 = _S187;

#line 1313
            }

#line 1313
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1315
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1315
            }
            else
            {

#line 1315
                lTexEmCol_0 = _S188;

#line 1315
            }

#line 1315
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S316 = ld1_0.x;

#line 1319
                float _S317 = ld2_0.y;

#line 1319
                float _S318 = ld2_0.x;

#line 1319
                float _S319 = ld1_0.y;

#line 1319
                float detL_0 = _S316 * _S317 - _S318 * _S319;

#line 1319
                float3 _S320 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S317)  - le2_0 * float3(_S319) ) / _S320;
                float3 dPdvL_0 = (le2_0 * float3(_S316)  - le1_0 * float3(_S318) ) / _S320;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1323
                    _S121 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1323
                }
                else
                {

#line 1323
                    _S121 = false;

#line 1323
                }

#line 1323
                if(_S121)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1327
                        lN_1 = - btL_0;

#line 1327
                    }
                    else
                    {

#line 1327
                        lN_1 = btL_0;

#line 1327
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S321 = lMi_0 + 14U;

#line 1330
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S321]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S321]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1331
                        bg_0 = lNs_2;

#line 1331
                    }
                    else
                    {

#line 1331
                        bg_0 = - lNs_2;

#line 1331
                    }

#line 1331
                    lN_1 = bg_0;

#line 1323
                }
                else
                {

#line 1323
                    lN_1 = lN_0;

#line 1323
                }

#line 1317
            }
            else
            {

#line 1317
                lN_1 = lN_0;

#line 1317
            }

#line 1334
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S322 = lSss_0 > 0.0010000000474974513f;

#line 1338
            float3 lNsss_0;

#line 1338
            if(_S322)
            {

#line 1338
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1338
            }
            else
            {

#line 1338
                lNsss_0 = lN_1;

#line 1338
            }
            float _S323 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1343
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1344
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1344
            }
            else
            {

#line 1344
                lN_2 = lN_1;

#line 1344
            }


            thread float3 lT_0;

#line 1347
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S324 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1349
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S324);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];
            if(lOut_0)
            {

#line 1354
                lEta_0 = lIor_0;

#line 1354
            }
            else
            {

#line 1354
                lEta_0 = 1.0f / lIor_0;

#line 1354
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

#line 1365
                sssWrap_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1365
            }
            else
            {

#line 1365
                sssWrap_0 = 0.0f;

#line 1365
            }

#line 1365
            (&lSurf_0)->coat_0 = sssWrap_0;
            uint _S325 = lMi_0 + 16U;

#line 1366
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S325] * (&kernelContext_24)->materials_0[_S325], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = sssWrap_0 * fresnelDielectric_0(_S324, 1.5f);
            if(lOut_0)
            {

#line 1368
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1368
            }
            else
            {

#line 1368
                bg_0 = _S178;

#line 1368
            }

#line 1368
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S326 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S327 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S327 * _S327;
            if(_S326 > 0.0f)
            {

#line 1372
                float _S328 = sheenAlbedo_0(_S324, _S327, &kernelContext_24);

#line 1372
                sssDiffMax_0 = _S326 * _S328;

#line 1372
            }
            else
            {

#line 1372
                sssDiffMax_0 = 0.0f;

#line 1372
            }

#line 1372
            (&lSurf_0)->sheenP_0 = sssDiffMax_0;

#line 1377
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S329 = lP_0 + lNout_0 * _S228;

#line 1378
            uint _S330 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1378
            li_0 = 0U;

#line 1378
            float3 lDirect_0 = _S178;

#line 1378
            float3 lSpec_2 = _S178;


            for(;;)
            {

#line 1381
                if(li_0 < _S231)
                {
                }
                else
                {

#line 1381
                    break;
                }
                uint o_10 = li_0 * 16U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1385
                    _S121 = true;

#line 1385
                }
                else
                {

#line 1385
                    _S121 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S330) == 0U;

#line 1385
                }

#line 1385
                if(_S121)
                {

#line 1385
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1386
                    lSpec_2 = lSpec_0;

#line 1381
                    continue;
                }

#line 1387
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1392
                    wi_1 = - normalize(vec_1);

#line 1392
                    dist_0 = 1.00000001504746622e+30f;

#line 1392
                    liRad_0 = col_1;

#line 1392
                }
                else
                {

#line 1400
                    float3 toL_3 = vec_1 - lP_0;
                    float _S331 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S331);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S331) ;
                    uint _S332 = o_10 + 15U;

#line 1405
                    if((&kernelContext_24)->lights_0[_S332] != 0U)
                    {

#line 1405
                        float _S333 = iesFactor_0((&kernelContext_24)->lights_0[_S332] - 1U, - wi_5, &kernelContext_24);

#line 1405
                        wi_1 = liRad_2 * float3(_S333) ;

#line 1405
                    }
                    else
                    {

#line 1405
                        wi_1 = liRad_2;

#line 1405
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1410
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1407
                    }
                    else
                    {

#line 1407
                        liRad_0 = wi_1;

#line 1407
                    }

#line 1407
                    wi_1 = wi_5;

#line 1407
                    dist_0 = dist_4;

#line 1392
                }

#line 1414
                float c_3 = dot(lN_2, wi_1);

#line 1414
                float lcWrap_0;
                if(_S322)
                {

#line 1415
                    float _S334 = 1.0f + _S323;

#line 1415
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S323) / (_S334 * _S334));

#line 1415
                }
                else
                {

#line 1415
                    lcWrap_0 = max(c_3, 0.0f);

#line 1415
                }
                bool _S335 = c_3 > 0.0f;

#line 1416
                if(_S335)
                {

#line 1416
                    _S122 = true;

#line 1416
                }
                else
                {

#line 1416
                    if(_S322)
                    {

#line 1416
                        _S122 = lcWrap_0 > 0.0f;

#line 1416
                    }
                    else
                    {

#line 1416
                        _S122 = false;

#line 1416
                    }

#line 1416
                }

#line 1416
                if(_S122)
                {

#line 1416
                    float _S336 = shadowTransmittance_0(_S329, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);

#line 1416
                    float lLift_0;


                    if(_S322)
                    {

#line 1419
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1419
                    }
                    else
                    {

#line 1419
                        lLift_0 = 0.0f;

#line 1419
                    }

#line 1419
                    float dTr_0;
                    if(_S322)
                    {

#line 1420
                        dTr_0 = mix(_S336, max(_S336, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1420
                    }
                    else
                    {

#line 1420
                        dTr_0 = _S336;

#line 1420
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S178;
                    (&l_3)->specular_0 = _S178;
                    if(_S335)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1426
                        thread Surface_0 _S337 = lSurf_0;

#line 1426
                        Lobes_0 _S338 = evalLobes_0(&_S337, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S338;

#line 1424
                    }

#line 1429
                    if(_S322)
                    {

#line 1429
                        _S123 = lcWrap_0 > 0.0f;

#line 1429
                    }
                    else
                    {

#line 1429
                        _S123 = false;

#line 1429
                    }

#line 1429
                    if(_S123)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1429
                    }

#line 1435
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S336) ;

#line 1435
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1435
                    lSpec_1 = lSpec_3;

#line 1416
                }
                else
                {

#line 1416
                    lSpec_0 = lDirect_0;

#line 1416
                    lSpec_1 = lSpec_2;

#line 1416
                }

#line 1416
                lDirect_0 = lSpec_0;

#line 1416
                lSpec_0 = lSpec_1;

#line 1381
                li_0 = li_0 + 1U;

#line 1381
                lSpec_2 = lSpec_0;

#line 1381
            }

#line 1438
            if(_S267)
            {

#line 1438
                _S121 = true;

#line 1438
            }
            else
            {

#line 1438
                _S121 = promotedGuide_0;

#line 1438
            }

#line 1438
            if(_S121)
            {

#line 1438
                if(hasEnv_0)
                {

#line 1438
                    _S122 = true;

#line 1438
                }
                else
                {

#line 1438
                    _S122 = any(sky_0 > (float3(0.0f) ));

#line 1438
                }

#line 1438
            }
            else
            {

#line 1438
                _S122 = false;

#line 1438
            }

#line 1438
            if(_S122)
            {
                if(_S267)
                {

#line 1440
                    dist_0 = _S266;

#line 1440
                }
                else
                {

#line 1440
                    dist_0 = 0.75f;

#line 1440
                }

                if(hasEnv_0)
                {

#line 1442
                    float3 _S339 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1442
                    float3 _S340 = float3(0.5f)  * _S339;

#line 1442
                    float3 _S341 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1442
                    float3 _S342 = float3(0.25f) ;

#line 1442
                    float3 _S343 = _S340 + _S342 * _S341;

#line 1442
                    float3 _S344 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1442
                    wi_1 = _S343 + _S342 * _S344;

#line 1442
                }
                else
                {

#line 1442
                    wi_1 = sky_0;

#line 1442
                }

                if(hasEnv_0)
                {

#line 1444
                    float3 _S345 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1444
                    liRad_0 = _S345;

#line 1444
                }
                else
                {

#line 1444
                    liRad_0 = sky_0;

#line 1444
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S324) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S178, _S188);

                float3 _S346 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S267)
                {

#line 1449
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1449
                }
                else
                {

#line 1449
                    lSpec_0 = lSpec_2;

#line 1449
                }

#line 1449
                wi_1 = _S346;

#line 1438
            }
            else
            {

#line 1438
                wi_1 = _S178;

#line 1438
                lSpec_0 = lSpec_2;

#line 1438
            }

#line 1453
            float3 wL_0 = remain_1 * float3(opL_1) ;
            float3 directDiffuse_4 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_6 = emission_2 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_1)) ;

            if(!promotedGuide_0)
            {

#line 1460
                if(opL_1 >= 0.34999999403953552f)
                {

#line 1460
                    _S123 = true;

#line 1460
                }
                else
                {

#line 1460
                    _S123 = lVolDens_0 > 0.0f;

#line 1460
                }

#line 1460
            }
            else
            {

#line 1460
                _S123 = false;

#line 1460
            }

#line 1460
            bool promotedGuide_1;

#line 1460
            if(_S123)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S322)
                {

#line 1463
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1463
                }
                else
                {

#line 1463
                    liRad_0 = lN_2;

#line 1463
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S282);
                *((&kernelContext_24)->albedoDepth_0+_S207) = compAlb_0.x;
                *((&kernelContext_24)->albedoDepth_0+_S208) = compAlb_0.y;
                *((&kernelContext_24)->albedoDepth_0+_S209) = compAlb_0.z;
                *((&kernelContext_24)->albedoDepth_0+_S210) = lDepth_0;
                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S212);
                uint _S347 = lInstIdx_0 + 1U;

#line 1470
                uint _S348 = lMatIdx_0 + 1U;

#line 1470
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S347, _S348, int(0), int(0)),_S212);
                if(fullGbuf_0)
                {
                    uint _S349 = 3U * pixel_2;

#line 1473
                    *((&kernelContext_24)->normalsOut_0+_S349) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S349 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S349 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S347;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S348;

#line 1471
                }

#line 1480
                if(lVolDens_0 > 0.0f)
                {

#line 1480
                    primOp_1 = lum_0(wL_0 / float3(max(opL_1, 0.0010000000474974513f)) );

#line 1480
                }
                else
                {

#line 1480
                    primOp_1 = lum_0(wL_0);

#line 1480
                }

#line 1480
                promotedGuide_1 = true;

#line 1480
                dist_0 = primOp_1;

#line 1460
            }
            else
            {

#line 1460
                promotedGuide_1 = promotedGuide_0;

#line 1460
                dist_0 = cWrap_0;

#line 1460
            }

#line 1460
            bool _S350;

#line 1483
            if(lVolDens_0 > 0.0f)
            {

#line 1483
                _S350 = lOut_0;

#line 1483
            }
            else
            {

#line 1483
                _S350 = false;

#line 1483
            }

#line 1483
            bool _S351;

#line 1483
            if(_S350)
            {

#line 1483
                _S351 = opL_1 < 0.99500000476837158f;

#line 1483
            }
            else
            {

#line 1483
                _S351 = false;

#line 1483
            }

#line 1483
            bool inWater_2;

#line 1483
            if(_S351)
            {

                float3 _S352 = ((_S188 - lVolAbs_0) * _S286 + _S287) * float3(lVolDens_0) ;

#line 1486
                sli_0 = 0U;

                for(;;)
                {

#line 1488
                    if(sli_0 < _S231)
                    {
                    }
                    else
                    {

#line 1488
                        liRad_0 = _S178;

#line 1488
                        break;
                    }
                    uint so_1 = sli_0 * 16U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S353 = sWi_1.y;

#line 1494
                        if(_S353 > 0.0f)
                        {

#line 1494
                            float _S354 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1494
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S353 * _S354)) , _S178, float3(0.2800000011920929f) );

#line 1494
                        }
                        else
                        {

#line 1494
                            liRad_0 = _S178;

#line 1494
                        }

#line 1500
                        break;
                    }

#line 1488
                    sli_0 = sli_0 + 1U;

#line 1488
                }

#line 1503
                if(hasEnv_0)
                {

#line 1503
                    float3 _S355 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1503
                    ns_0 = _S355;

#line 1503
                }
                else
                {

#line 1503
                    ns_0 = sky_0;

#line 1503
                }

#line 1503
                float3 _S356 = lVolAbs_0 * (_S292 * ns_0 + liRad_0);

#line 1503
                inWater_2 = true;

#line 1503
                liRad_0 = _S356;

#line 1503
                lSpec_1 = _S352;

#line 1483
            }
            else
            {

#line 1483
                inWater_2 = inWater_1;

#line 1483
                liRad_0 = waterBodyColor_0;

#line 1483
                lSpec_1 = waterSigmaA_0;

#line 1483
            }

#line 1505
            if(opL_1 >= 0.99500000476837158f)
            {

#line 1505
                cWrap_0 = dist_0;

#line 1505
                directDiffuse_2 = directDiffuse_4;

#line 1505
                directDiffuse_1 = indirectDiffuse_4;

#line 1505
                specular_3 = specular_9;

#line 1505
                emission_2 = emission_6;
                break;
            }

#line 1506
            inWater_0 = inWater_2;

#line 1506
            waterBodyColor_0 = liRad_0;

#line 1506
            promotedGuide_0 = promotedGuide_1;

#line 1506
            waterSigmaA_0 = lSpec_1;

#line 1506
            cWrap_0 = dist_0;

#line 1506
            remain_0 = remain_3;

#line 1506
            directDiffuse_1 = indirectDiffuse_4;

#line 1506
            emission_2 = emission_6;

#line 1506
            directDiffuse_2 = directDiffuse_4;

#line 1506
            specular_3 = specular_9;

#line 1195
            uint _S302 = layer_1 + 1U;

#line 1195
            curOrg_0 = _S298;

#line 1195
            layer_1 = _S302;

#line 1195
            visLit_1 = curT_0;

#line 1195
        }

#line 1148
    }
    else
    {

#line 1148
        cWrap_0 = 1.0f;

#line 1148
    }

#line 1510
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_2;
    uint _S357 = 3U * pixel_2;

#line 1511
    *((&kernelContext_24)->beautyOut_0+_S357) = total_0.x;
    *((&kernelContext_24)->beautyOut_0+(_S357 + 1U)) = total_0.y;
    *((&kernelContext_24)->beautyOut_0+(_S357 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1514
        visLit_1 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1514
    }
    else
    {

#line 1514
        visLit_1 = 1.0f;

#line 1514
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_2, visLit_1),_S212);
    (&kernelContext_24)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S212);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_3, 0.0f),_S212);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_2, 0.0f),_S212);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1520
        writeLighting_0 = false;

#line 1520
    }

#line 1520
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1522
        thread array<SlotAccum_0, int(4)> _S358 = slots_2;

#line 1522
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_2, visLit_2, visTotal_2, &_S358, slotMask_1, &kernelContext_24);

#line 1520
    }

#line 1525
    return;
}

