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


#line 507
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 509
    uint i_2 = 0U;
    for(;;)
    {

#line 510
        if(i_2 < 12U)
        {
        }
        else
        {

#line 510
            break;
        }

#line 511
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 510
        i_2 = i_2 + 1U;

#line 510
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 514
    i_2 = 15U;
    for(;;)
    {

#line 515
        if(i_2 < 65U)
        {
        }
        else
        {

#line 515
            break;
        }

#line 516
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 515
        i_2 = i_2 + 1U;

#line 515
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


#line 324
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S45 = n_1.z;

#line 326
    float s_2;

#line 326
    if(_S45 >= 0.0f)
    {

#line 326
        s_2 = 1.0f;

#line 326
    }
    else
    {

#line 326
        s_2 = -1.0f;

#line 326
    }
    float a_1 = -1.0f / (s_2 + _S45);
    float _S46 = n_1.x;

#line 328
    float _S47 = n_1.y;

#line 328
    float k_0 = _S46 * _S47 * a_1;
    *t_2 = float3(1.0f + s_2 * _S46 * _S46 * a_1, s_2 * k_0, - s_2 * _S46);
    *b_1 = float3(k_0, s_2 + _S47 * _S47 * a_1, - _S47);
    return;
}


#line 313
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 317
        return 1.0f;
    }

#line 318
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S48 = eta_0 * cost_0;

#line 319
    float rs_0 = (cosi_0 - _S48) / (cosi_0 + _S48);
    float _S49 = eta_0 * cosi_0;

#line 320
    float rp_0 = (_S49 - cost_0) / (_S49 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 227
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_12)
{

#line 227
    return (as_type<float>((kernelContext_12->lights_0[kernelContext_12->params_0[5U] * 16U + i_3])));
}


#line 347
float sheenAlbedo_0(float cosO_0, float r_4, KernelContext_0 thread* kernelContext_13)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_4, 0.0f, 1.0f) * 15.0f;
    uint _S50 = min(uint(x_0), 14U);
    uint _S51 = min(uint(y_0), 14U);
    float fx_0 = x_0 - float(_S50);
    float fy_0 = y_0 - float(_S51);
    uint o_5 = 1024U + _S51 * 16U + _S50;

#line 355
    float _S52 = albedoAt_0(o_5, kernelContext_13);

#line 355
    float _S53 = albedoAt_0(o_5 + 1U, kernelContext_13);
    float a_2 = mix(_S52, _S53, fx_0);
    uint _S54 = o_5 + 16U;

#line 357
    float _S55 = albedoAt_0(_S54, kernelContext_13);

#line 357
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


#line 428
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_16)
{
    uint _S62 = instIdx_1 * 16U;

#line 430
    uint mi_0 = kernelContext_16->instances_0[_S62 + 2U] * 36U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 432
    bool _S63;
    if(tex_0 > 0U)
    {

#line 433
        _S63 = op_0 > 0.0f;

#line 433
    }
    else
    {

#line 433
        _S63 = false;

#line 433
    }

#line 433
    float op_1;

#line 433
    if(_S63)
    {
        uint tri_0 = kernelContext_16->instances_0[_S62 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S62];



        uint _S64 = 2U * (kernelContext_16->indices_0[tri_0] + vo_0);

#line 440
        float2 uv0_0 = float2(kernelContext_16->uvs_0[_S64], kernelContext_16->uvs_0[_S64 + 1U]);
        uint _S65 = 2U * (kernelContext_16->indices_0[tri_0 + 1U] + vo_0);
        uint _S66 = 2U * (kernelContext_16->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_16->uvs_0[_S65], kernelContext_16->uvs_0[_S65 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_16->uvs_0[_S66], kernelContext_16->uvs_0[_S66 + 1U]) - uv0_0);

#line 443
        op_1 = op_0 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 433
    }
    else
    {

#line 433
        op_1 = op_0;

#line 433
    }

#line 448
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


#line 451 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{
    bool _S67 = kernelContext_17->params_0[9U] == 0U;

#line 453
    uint layer_0 = 0U;

#line 453
    float3 _S68 = o_6;

#line 453
    float _S69 = tmax_0;

#line 453
    float trans_0 = 1.0f;

    for(;;)
    {

#line 455
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 455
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

#line 464
            bool _S70 = ((&q_1)->next());

#line 464
            if(_S70)
            {
            }
            else
            {

#line 464
                break;
            }

#line 464
        }
        uint _S71 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 465
        if(_S71 != 1U)
        {

#line 466
            return trans_0;
        }

#line 467
        if(_S67)
        {

#line 468
            return 0.0f;
        }

#line 469
        uint _S72 = ((&q_1)->get_committed_instance_id());

#line 469
        uint _S73 = ((&q_1)->get_committed_primitive_id());

#line 469
        float2 _S74 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 469
        float _S75 = opacityAt_0(_S72, _S73, _S74, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S75, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 472
            return 0.0f;
        }

#line 473
        float _S76 = ((&q_1)->get_committed_distance());

#line 473
        float adv_0 = _S76 + 9.9999997473787516e-05f;
        float3 _S77 = _S68 + d_3 * float3(adv_0) ;
        float _S78 = _S69 - adv_0;
        if(_S78 <= 0.0f)
        {

#line 477
            return trans_1;
        }

#line 455
        layer_0 = layer_0 + 1U;

#line 455
        _S68 = _S77;

#line 455
        _S69 = _S78;

#line 455
        trans_0 = trans_1;

#line 455
    }

#line 479
    return 0.0f;
}


#line 298
float DAniso_0(float3 h_5, float ax_0, float ay_0)
{
    float hx_0 = h_5.x / ax_0;
    float hy_0 = h_5.y / ay_0;
    float _S79 = h_5.z;

#line 302
    float d_4 = hx_0 * hx_0 + hy_0 * hy_0 + _S79 * _S79;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_4 * d_4);
}


#line 285
float G1Aniso_0(float3 v_6, float ax_1, float ay_1)
{
    float _S80 = max(abs(v_6.z), 9.9999997473787516e-06f);
    float _S81 = v_6.x;

#line 288
    float _S82 = v_6.y;

#line 288
    return 2.0f * _S80 / (_S80 + sqrt(ax_1 * ax_1 * _S81 * _S81 + ay_1 * ay_1 * _S82 * _S82 + _S80 * _S80));
}


#line 306
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 333
float ggxAlbedo_0(float cosO_1, float alpha_0, KernelContext_0 thread* kernelContext_18)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S83 = min(uint(x_2), 30U);
    uint _S84 = min(uint(y_1), 30U);
    float fx_1 = x_2 - float(_S83);
    float fy_1 = y_1 - float(_S84);
    uint o_7 = _S84 * 32U + _S83;

#line 341
    float _S85 = albedoAt_0(o_7, kernelContext_18);

#line 341
    float _S86 = albedoAt_0(o_7 + 1U, kernelContext_18);
    float a_3 = mix(_S85, _S86, fx_1);
    uint _S87 = o_7 + 32U;

#line 343
    float _S88 = albedoAt_0(_S87, kernelContext_18);

#line 343
    float _S89 = albedoAt_0(_S87 + 1U, kernelContext_18);
    return mix(a_3, mix(_S88, _S89, fx_1), fy_1);
}


#line 370
struct Surface_0
{
    float3 albedo_0;
    float metallic_0;
    float alpha_1;
    float alphaX_0;
    float alphaY_0;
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


#line 395
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_19)
{
    if(kernelContext_19->params_0[10U] == 0U)
    {

#line 398
        return float3(1.0f) ;
    }

#line 398
    float _S90 = ggxAlbedo_0(cosO_2, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_19);

    float _S91 = max(_S90, 0.10000000149011612f);
    return float3(1.0f)  + s_4->albedo_0 * float3(((1.0f - _S91) / _S91)) ;
}


#line 361
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{
    float invA_0 = 1.0f / alpha_2;



    return (2.0f + invA_0) * pow(max(1.0f - hz_0 * hz_0, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 291
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_5 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 278
float G1_0(float cosT_0, float alpha_4)
{
    float a2_1 = alpha_4 * alpha_4;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 389
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 404
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_20)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S92 = max(dot(woL_0, hh_0), 0.0f);
    float _S93 = woL_0.z;

#line 408
    float _S94 = 4.0f * _S93;

#line 408
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S94;

#line 408
    float _S95 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 410
    float _S96 = s_5->metallic_0;

#line 410
    float3 _S97 = s_5->albedo_0;
    float3 _S98 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S92);

#line 411
    float3 _S99 = multiscatterFactor_0(s_5, _S93, kernelContext_20);
    float _S100 = 1.0f - _S96;

#line 412
    float _S101 = 1.0f - _S95;

#line 411
    (&l_1)->specular_0 = _S98 * _S99 * float3(core_0)  + float3((_S100 * (_S95 * fresnelDielectric_0(_S92, s_5->eta_1) + _S101 * fresnelDielectric_0(_S92, s_5->ior_0)) * core_0)) ;

    float _S102 = wiL_0.z;

#line 413
    (&l_1)->diffuse_0 = float3((_S100 * _S101 * (1.0f - s_5->fSel_0)))  * _S97 * float3((_S102 / 3.1415927410125732f)) ;

#line 413
    float _S103 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 414
        float3 _S104 = float3((1.0f - _S103)) ;

        (&l_1)->specular_0 = _S104 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S93, _S102, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S104;

#line 414
    }

#line 414
    float _S105 = s_5->coat_0;

#line 419
    if((s_5->coat_0) > 0.0f)
    {

#line 419
        float3 _S106 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S106 * (&l_1)->specular_0 + float3((_S105 * fresnelDielectric_0(_S92, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S93, s_5->coatAlpha_0) * G1_0(_S102, s_5->coatAlpha_0) / _S94))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S106;

#line 419
    }

#line 425
    return l_1;
}


#line 64
float lum_0(float3 c_1)
{

#line 64
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 482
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

#line 492
    bool _S107;

    if(any(isnan(u_3)))
    {

#line 494
        _S107 = true;

#line 494
    }
    else
    {

#line 494
        _S107 = any(isinf(u_3));

#line 494
    }

#line 494
    if(_S107)
    {

#line 494
        _S107 = true;

#line 494
    }
    else
    {

#line 494
        _S107 = any(isnan(s_7));

#line 494
    }

#line 494
    if(_S107)
    {

#line 494
        _S107 = true;

#line 494
    }
    else
    {

#line 494
        _S107 = any(isinf(s_7));

#line 494
    }

#line 494
    if(_S107)
    {

#line 495
        return;
    }

#line 496
    uint _S108 = min(slot_0, 3U);
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S108])->u_2 = (&(*slots_0)[_S108])->u_2 + u_3;
    (&(*slots_0)[_S108])->w_4 = (&(*slots_0)[_S108])->w_4 + w_5;
    (&(*slots_0)[_S108])->wr_0 = (&(*slots_0)[_S108])->wr_0 + w_5 * r_5;
    (&(*slots_0)[_S108])->s_6 = (&(*slots_0)[_S108])->s_6 + s_7;
    (&(*slots_0)[_S108])->wdWi_0 = (&(*slots_0)[_S108])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S108])->wdLit_0 = (&(*slots_0)[_S108])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 266
uint pcgHash_0(uint v_7)
{
    uint state_0 = v_7 * 747796405U + 2891336453U;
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
    uint _S109 = min(uint(x_3), n_4 - 1U);

    uint _S110 = base_1 + 2U * _S109;

#line 263
    uint _S111;

#line 263
    if((x_3 - float(_S109)) < table_0[_S110])
    {

#line 263
        _S111 = _S109;

#line 263
    }
    else
    {

#line 263
        _S111 = (as_type<uint>((table_0[_S110 + 1U])));

#line 263
    }

#line 263
    return _S111;
}


#line 117
float3 transformPoint_0(uint base_2, float3 p_3, KernelContext_0 thread* kernelContext_21)
{

#line 117
    InstXform_0 _S112 = loadInstXform_0(base_2, kernelContext_21);

#line 117
    thread InstXform_0 _S113 = _S112;

#line 117
    float3 _S114 = xformPoint_0(&_S113, p_3);

    return _S114;
}


#line 137
float3 transformNormal_0(uint base_3, float3 n_5, KernelContext_0 thread* kernelContext_22)
{

#line 137
    InstXform_0 _S115 = loadInstXform_0(base_3, kernelContext_22);

#line 137
    thread InstXform_0 _S116 = _S115;

#line 137
    NormalXform_0 _S117 = makeNormalXform_0(&_S116);

#line 137
    thread NormalXform_0 _S118 = _S117;

#line 137
    float3 _S119 = xformNormal_0(&_S118, n_5);

    return _S119;
}


#line 519
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, KernelContext_0 thread* kernelContext_23)
{

#line 530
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

#line 547
    uint slot_1 = 0U;
    for(;;)
    {

#line 548
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 548
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 551
            slot_1 = slot_1 + 1U;

#line 548
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 552
        uint _S120 = slot_1;

#line 552
        float3 _S121 = (&(*slots_1)[_S120])->u_2;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S120])->u_2.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S121.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S121.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S120])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S120])->wr_0;

#line 557
        float3 _S122 = (&(*slots_1)[_S120])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S120])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S122.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S122.z;

#line 560
        float3 _S123 = (&(*slots_1)[_S120])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S120])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S123.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S123.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S120])->wdLit_0;

#line 548
        slot_1 = slot_1 + 1U;

#line 548
    }

#line 566
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], float device* materials_1 [[buffer(7)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 570
    bool inWater_0;

#line 570
    bool promotedGuide_0;

#line 570
    bool hasSssVol_0;

#line 570
    bool inWater_1;

#line 570
    bool _S124;

#line 570
    bool _S125;

#line 570
    bool _S126;

#line 570
    float3 directDiffuse_1;

#line 570
    float3 specular_2;

#line 570
    float3 wi_1;

#line 570
    float3 liRad_0;

#line 570
    float cWrap_0;

#line 570
    float visLit_1;

#line 570
    float visTotal_1;

#line 570
    float dist_0;

#line 570
    float3 lSpec_0;

#line 570
    float3 lSpec_1;

#line 570
    thread KernelContext_0 kernelContext_24;

#line 570
    (&kernelContext_24)->params_0 = params_1;

#line 570
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 570
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 570
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 570
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 570
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 570
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 570
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 570
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 570
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 570
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 570
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 570
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 570
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 570
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 570
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 570
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 570
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 570
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 570
    (&kernelContext_24)->instances_0 = instances_1;

#line 570
    (&kernelContext_24)->indices_0 = indices_1;

#line 570
    (&kernelContext_24)->positions_0 = positions_1;

#line 570
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 570
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 570
    (&kernelContext_24)->materials_0 = materials_1;

#line 570
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 570
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 570
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 570
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 570
    (&kernelContext_24)->lights_0 = lights_1;

#line 570
    (&kernelContext_24)->scene_0 = scene_1;

#line 570
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 570
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_6 = params_1[1U];
    uint _S127 = tid_0.x;

#line 574
    bool writeLighting_0;

#line 574
    if(_S127 >= w_6)
    {

#line 574
        writeLighting_0 = true;

#line 574
    }
    else
    {

#line 574
        writeLighting_0 = (tid_0.y) >= h_6;

#line 574
    }

#line 574
    if(writeLighting_0)
    {

#line 575
        return;
    }
    uint _S128 = tid_0.y;

#line 577
    uint pixel_2 = _S128 * w_6 + _S127;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 580
        writeLighting_0 = !skipLighting_0;

#line 580
    }
    else
    {

#line 580
        writeLighting_0 = false;

#line 580
    }

#line 580
    if(writeLighting_0)
    {

#line 580
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 580
    }
    else
    {

#line 580
        writeLighting_0 = false;

#line 580
    }
    uint _S129 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S130 = max((&kernelContext_24)->params_0[49U], 1U);

#line 582
    float _S131 = pf_0(50U, &kernelContext_24);

#line 582
    float _S132 = pf_0(51U, &kernelContext_24);

#line 582
    float _S133 = pf_0(2U, &kernelContext_24);



    float aspect_3 = float(_S129) / float(_S130);
    bool _S134 = _S129 == w_6;

#line 587
    bool hasEnv_0;

#line 587
    if(_S134)
    {

#line 587
        hasEnv_0 = _S130 == h_6;

#line 587
    }
    else
    {

#line 587
        hasEnv_0 = false;

#line 587
    }

#line 587
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 588
        vbufCoord_0 = tid_0.xy;

#line 588
    }
    else
    {

#line 590
        uint _S135 = (_S127 * 2U + 1U) * _S129 / (2U * w_6);

#line 590
        uint _S136 = min(_S135, _S129 - 1U);
        uint _S137 = (_S128 * 2U + 1U) * _S130 / (2U * h_6);

#line 591
        vbufCoord_0 = uint2(_S136, min(_S137, _S130 - 1U));

#line 588
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S131, float(vbufCoord_0.y) + 0.5f - _S132);
    float2 pxUnjittered_0 = float2(float(_S127) + 0.5f, float(_S128) + 0.5f);

#line 593
    float _S138 = pf_0(24U, &kernelContext_24);

#line 593
    float _S139 = pf_0(28U, &kernelContext_24);

#line 593
    float _S140 = pf_0(32U, &kernelContext_24);
    float3 org_1 = float3(_S138, _S139, _S140);
    thread float3 camDir_1;

#line 595
    float3 _S141 = pixelRayDir_0(pxNativeRay_0, _S129, _S130, _S133, aspect_3, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 598
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 598
    }
    else
    {

#line 598
        hasEnv_0 = false;

#line 598
    }

#line 598
    float _S142 = pf_0(14U, &kernelContext_24);

#line 598
    float _S143 = pf_0(15U, &kernelContext_24);

#line 598
    float _S144 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S142, _S143, _S144);

    int3 _S145 = int3(int2(vbufCoord_0), int(0));

#line 601
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S145)).xy), uint(((_S145)).z)).xy);


    uint _S146 = vis_0.x;

#line 604
    float2 motion_0;

#line 604
    float3 bg_0;

#line 604
    if(_S146 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 606
            float2 _S147 = projectPrevDir_0(_S141, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 606
            motion_0 = _S147;

#line 606
        }
        else
        {

#line 606
            motion_0 = float2(0.0f) ;

#line 606
        }
        if(!skipLighting_0)
        {
            float3 _S148 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 611
                if(hasEnv_0)
                {

#line 611
                    float3 _S149 = envRadiance_0(_S141, &kernelContext_24);

#line 611
                    bg_0 = _S149;

#line 611
                }
                else
                {

#line 611
                    bg_0 = sky_0;

#line 611
                }

#line 610
            }
            else
            {

#line 610
                bg_0 = _S148;

#line 610
            }

            uint _S150 = 3U * pixel_2;

#line 612
            *((&kernelContext_24)->beautyOut_0+_S150) = bg_0.x;
            *((&kernelContext_24)->beautyOut_0+(_S150 + 1U)) = bg_0.y;
            *((&kernelContext_24)->beautyOut_0+(_S150 + 2U)) = bg_0.z;
            uint2 _S151 = tid_0.xy;

#line 615
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S151);
            float4 _S152 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 616
            (&kernelContext_24)->texIndirectOut_0.write(_S152,_S151);
            (&kernelContext_24)->texSpecOut_0.write(_S152,_S151);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S151);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 619
                writeLighting_0 = false;

#line 619
            }

#line 619
            if(writeLighting_0)
            {

#line 619
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 619
            }

#line 607
        }

#line 622
        uint2 _S153 = tid_0.xy;

#line 622
        (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S153);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S153);
        uint _S154 = 3U * pixel_2;

#line 624
        *((&kernelContext_24)->normalsOut_0+_S154) = 0.0f;
        uint _S155 = _S154 + 1U;

#line 625
        *((&kernelContext_24)->normalsOut_0+_S155) = 0.0f;
        uint _S156 = _S154 + 2U;

#line 626
        *((&kernelContext_24)->normalsOut_0+_S156) = 0.0f;
        uint _S157 = 4U * pixel_2;

#line 627
        *((&kernelContext_24)->albedoDepth_0+_S157) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S157 + 1U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S157 + 2U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S157 + 3U)) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        uint _S158 = 2U * pixel_2;

#line 634
        *((&kernelContext_24)->motionOut_0+_S158) = motion_0.x;
        *((&kernelContext_24)->motionOut_0+(_S158 + 1U)) = motion_0.y;
        if(needExtra_0)
        {
            *((&kernelContext_24)->uvSdfOut_0+_S154) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S155) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S156) = -1.0f;
            *((&kernelContext_24)->tangentOut_0+_S154) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S155) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S156) = 0.0f;

#line 636
        }

#line 645
        return;
    }

#line 651
    uint inst_1 = _S146 * 16U;
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 36U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 659
    InstXform_0 _S159 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 659
    float3 _S160 = vertexPos_0(i0_0, &kernelContext_24);

#line 659
    thread InstXform_0 _S161 = _S159;

#line 659
    float3 _S162 = xformPoint_0(&_S161, _S160);

#line 659
    float3 _S163 = vertexPos_0(i1_0, &kernelContext_24);

#line 659
    thread InstXform_0 _S164 = _S159;

#line 659
    float3 _S165 = xformPoint_0(&_S164, _S163);

#line 659
    float3 _S166 = vertexPos_0(i2_0, &kernelContext_24);

#line 659
    thread InstXform_0 _S167 = _S159;

#line 659
    float3 _S168 = xformPoint_0(&_S167, _S166);

#line 665
    float3 e1_1 = _S165 - _S162;
    float3 e2_1 = _S168 - _S162;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S169 = intersectTriPlane_0(org_1, _S141, _S162, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 674
    float3 _S170 = float3(b0_0) ;

#line 674
    float3 _S171 = float3(b1_2) ;

#line 674
    float3 _S172 = float3(b2_3) ;

    float3 p_4 = _S170 * _S162 + _S171 * _S165 + _S172 * _S168;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;


    thread float3 camDirX_0;

#line 680
    float3 _S173 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S129, _S130, _S133, aspect_3, &camDirX_0, &kernelContext_24);

#line 680
    thread float3 camDirY_0;

#line 680
    float3 _S174 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S129, _S130, _S133, aspect_3, &camDirY_0, &kernelContext_24);


    thread float tX_0;
    thread float2 baryX_0;
    bool okX_0 = intersectTriPlane_0(org_1, _S173, _S162, e1_1, e2_1, &tX_0, &baryX_0);

#line 683
    thread float tY_0;
    thread float2 baryY_0;

    bool okY_0 = intersectTriPlane_0(org_1, _S174, _S162, e1_1, e2_1, &tY_0, &baryY_0);

    uint _S175 = 2U * i0_0;

#line 688
    float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S175], (&kernelContext_24)->uvs_0[_S175 + 1U]);
    uint _S176 = 2U * i1_0;
    uint _S177 = 2U * i2_0;
    float2 d1_0 = float2((&kernelContext_24)->uvs_0[_S176], (&kernelContext_24)->uvs_0[_S176 + 1U]) - uv0_1;
    float2 d2_0 = float2((&kernelContext_24)->uvs_0[_S177], (&kernelContext_24)->uvs_0[_S177 + 1U]) - uv0_1;
    float2 uv_1 = uv0_1 + float2(b1_2)  * d1_0 + float2(b2_3)  * d2_0;

#line 693
    float2 dUVdx_0;
    if(okX_0)
    {

#line 694
        dUVdx_0 = uv0_1 + float2(baryX_0.x)  * d1_0 + float2(baryX_0.y)  * d2_0 - uv_1;

#line 694
    }
    else
    {

#line 694
        dUVdx_0 = float2(0.0f) ;

#line 694
    }

#line 694
    float2 dUVdy_0;
    if(okY_0)
    {

#line 695
        dUVdy_0 = uv0_1 + float2(baryY_0.x)  * d1_0 + float2(baryY_0.y)  * d2_0 - uv_1;

#line 695
    }
    else
    {

#line 695
        dUVdy_0 = float2(0.0f) ;

#line 695
    }


    float lx_0 = length(dUVdx_0);
    if(lx_0 > 0.5f)
    {

#line 699
        dUVdx_0 = dUVdx_0 * float2((0.5f / lx_0)) ;

#line 699
    }
    float ly_0 = length(dUVdy_0);
    if(ly_0 > 0.5f)
    {

#line 701
        dUVdy_0 = dUVdy_0 * float2((0.5f / ly_0)) ;

#line 701
    }



    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S141)) <= 0.0f;
    if(outside_0)
    {

#line 707
        bg_0 = ng_1;

#line 707
    }
    else
    {

#line 707
        bg_0 = - ng_1;

#line 707
    }

#line 707
    float3 _S178 = vertexNormal_0(i0_0, &kernelContext_24);

#line 707
    float3 _S179 = vertexNormal_0(i1_0, &kernelContext_24);

#line 707
    float3 _S180 = vertexNormal_0(i2_0, &kernelContext_24);

#line 712
    float3 nsObj_0 = _S170 * _S178 + _S171 * _S179 + _S172 * _S180;
    float3 _S181 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 716
    float3 ns_0;

#line 716
    float3 wn0_0;

#line 716
    float3 wn1_0;

#line 716
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 717
        thread InstXform_0 _S182 = _S159;

#line 717
        NormalXform_0 _S183 = makeNormalXform_0(&_S182);

#line 717
        thread NormalXform_0 _S184 = _S183;

#line 717
        float3 _S185 = xformNormal_0(&_S184, _S178);

#line 717
        thread NormalXform_0 _S186 = _S183;

#line 717
        float3 _S187 = xformNormal_0(&_S186, _S179);

#line 717
        thread NormalXform_0 _S188 = _S183;

#line 717
        float3 _S189 = xformNormal_0(&_S188, _S180);

#line 723
        float3 ns_1 = normalize(_S170 * _S185 + _S171 * _S187 + _S172 * _S189);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 724
            ns_0 = - ns_1;

#line 724
        }
        else
        {

#line 724
            ns_0 = ns_1;

#line 724
        }

#line 724
        wn0_0 = _S185;

#line 724
        wn1_0 = _S187;

#line 724
        wn2_0 = _S189;

#line 717
    }
    else
    {

#line 717
        ns_0 = ng_1;

#line 717
        wn0_0 = _S181;

#line 717
        wn1_0 = _S181;

#line 717
        wn2_0 = _S181;

#line 717
    }

#line 717
    float3 n_6;

#line 727
    if(outside_0)
    {

#line 727
        n_6 = ns_0;

#line 727
    }
    else
    {

#line 727
        n_6 = - ns_0;

#line 727
    }

#line 732
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    float2 _S190 = float2(1.0f) ;
    float3 _S191 = float3(1.0f) ;

#line 738
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 739
        albedo_2 = albedo_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 739
    }
    else
    {

#line 739
        albedo_2 = albedo_1;

#line 739
    }

#line 739
    float2 texRM_0;

#line 745
    if(texMR_0 > 0U)
    {

#line 745
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 745
    }
    else
    {

#line 745
        texRM_0 = _S190;

#line 745
    }

#line 745
    float3 texEmission_0;

#line 751
    if(texEm_0 > 0U)
    {

#line 751
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 751
    }
    else
    {

#line 751
        texEmission_0 = _S191;

#line 751
    }

#line 751
    bool fullGbuf_0;

#line 751
    float3 gbufNormal_0;

#line 751
    float3 n_7;

#line 757
    if(texNm_0 > 0U)
    {
        float _S192 = d1_0.x;

#line 759
        float _S193 = d2_0.y;

#line 759
        float _S194 = d2_0.x;

#line 759
        float _S195 = d1_0.y;

#line 759
        float det_0 = _S192 * _S193 - _S194 * _S195;

#line 759
        float3 _S196 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S193)  - e2_1 * float3(_S195) ) / _S196;
        float3 dPdv_0 = (e2_1 * float3(_S192)  - e1_1 * float3(_S194) ) / _S196;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 763
            fullGbuf_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 763
        }
        else
        {

#line 763
            fullGbuf_0 = false;

#line 763
        }

#line 763
        if(fullGbuf_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 767
                gbufNormal_0 = - bt_0;

#line 767
            }
            else
            {

#line 767
                gbufNormal_0 = bt_0;

#line 767
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S197 = mi_1 + 14U;

#line 772
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S197]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S197]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 773
                n_7 = ns_2;

#line 773
            }
            else
            {

#line 773
                n_7 = - ns_2;

#line 773
            }

#line 763
        }
        else
        {

#line 763
            n_7 = n_6;

#line 763
        }

#line 757
    }
    else
    {

#line 757
        n_7 = n_6;

#line 757
    }

#line 778
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];

#line 784
    bool _S198 = sss_0 > 0.0010000000474974513f;

#line 784
    float3 nSss_0;

#line 784
    float3 sssRadNorm_0;

#line 784
    float sssWrap_0;

#line 784
    float sssDiffMax_0;

#line 784
    if(_S198)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S191 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S199 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_0 * (0.18000000715255737f + _S199 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S200 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 794
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 794
        }
        else
        {

#line 794
            gbufNormal_0 = n_7;

#line 794
        }



        float _S201 = clamp(sss_0 * (0.2199999988079071f + 0.55000001192092896f * _S199), 0.0f, 0.55000001192092896f);
        if(_S199 > 9.9999997473787516e-06f)
        {

#line 799
            ns_0 = sssDiffLen_0 / float3(_S199) ;

#line 799
        }
        else
        {

#line 799
            ns_0 = _S191;

#line 799
        }

#line 799
        nSss_0 = _S200;

#line 799
        sssWrap_0 = _S201;

#line 799
        sssDiffMax_0 = _S199;

#line 799
        sssRadNorm_0 = ns_0;

#line 784
    }
    else
    {

#line 784
        gbufNormal_0 = n_7;

#line 784
        nSss_0 = n_7;

#line 784
        sssWrap_0 = 0.0f;

#line 784
        sssDiffMax_0 = 0.0f;

#line 784
        sssRadNorm_0 = _S191;

#line 784
    }

#line 801
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[mi_1 + 23U]);
    if(texOp_0 > 0U)
    {

#line 806
        fullGbuf_0 = primOp_0 > 0.0f;

#line 806
    }
    else
    {

#line 806
        fullGbuf_0 = false;

#line 806
    }

#line 806
    float primOp_1;

#line 806
    if(fullGbuf_0)
    {

#line 806
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 806
    }
    else
    {

#line 806
        primOp_1 = primOp_0;

#line 806
    }

#line 812
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S141;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 816
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 816
    }



    float2 _S202 = float2(0.0f) ;
    if(hasPrev_0)
    {

#line 821
        float3 _S203 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S204 = _S170 * _S203;

#line 823
        float3 _S205 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 823
        float3 _S206 = _S204 + _S171 * _S205;

#line 823
        float3 _S207 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 823
        float3 _S208 = prevTransformPoint_0(_S146, _S206 + _S172 * _S207, &kernelContext_24);

#line 823
        float2 _S209 = projectPrevPoint_0(_S208, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 823
        motion_0 = _S209;

#line 821
    }
    else
    {

#line 821
        motion_0 = _S202;

#line 821
    }

#line 831
    if(_S134)
    {

#line 831
        fullGbuf_0 = _S130 == h_6;

#line 831
    }
    else
    {

#line 831
        fullGbuf_0 = false;

#line 831
    }
    uint _S210 = 4U * pixel_2;

#line 832
    *((&kernelContext_24)->albedoDepth_0+_S210) = albedo_2.x;
    uint _S211 = _S210 + 1U;

#line 833
    *((&kernelContext_24)->albedoDepth_0+_S211) = albedo_2.y;
    uint _S212 = _S210 + 2U;

#line 834
    *((&kernelContext_24)->albedoDepth_0+_S212) = albedo_2.z;
    uint _S213 = _S210 + 3U;

#line 835
    *((&kernelContext_24)->albedoDepth_0+_S213) = depth_0;
    uint _S214 = 2U * pixel_2;

#line 836
    *((&kernelContext_24)->motionOut_0+_S214) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S214 + 1U)) = motion_0.y;
    uint2 _S215 = tid_0.xy;

#line 838
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S215);
    uint _S216 = _S146 + 1U;

#line 839
    uint _S217 = matIdx_0 + 1U;

#line 839
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S216, _S217, int(0), int(0)),_S215);

#line 839
    bool isVolWater_0;

#line 839
    float3 directDiffuse_2;

#line 839
    float3 specular_3;

#line 839
    float eta_2;
    if(fullGbuf_0)
    {
        uint _S218 = 3U * pixel_2;

#line 842
        *((&kernelContext_24)->normalsOut_0+_S218) = gbufNormal_0.x;
        uint _S219 = _S218 + 1U;

#line 843
        float _S220 = gbufNormal_0.y;

#line 843
        *((&kernelContext_24)->normalsOut_0+_S219) = _S220;
        uint _S221 = _S218 + 2U;

#line 844
        *((&kernelContext_24)->normalsOut_0+_S221) = gbufNormal_0.z;
        *((&kernelContext_24)->objectIds_0+pixel_2) = _S216;
        *((&kernelContext_24)->materialIds_0+pixel_2) = _S217;
        *((&kernelContext_24)->coverage_0+pixel_2) = 1.0f;
        if(needExtra_0)
        {

            float s0_0 = (&kernelContext_24)->vfaceSdf_0[i0_0];
            float s1_0 = (&kernelContext_24)->vfaceSdf_0[i1_0];
            float s2_1 = (&kernelContext_24)->vfaceSdf_0[i2_0];
            if(s0_0 >= 0.0f)
            {

#line 854
                isVolWater_0 = s1_0 >= 0.0f;

#line 854
            }
            else
            {

#line 854
                isVolWater_0 = false;

#line 854
            }

#line 854
            if(isVolWater_0)
            {

#line 854
                isVolWater_0 = s2_1 >= 0.0f;

#line 854
            }
            else
            {

#line 854
                isVolWater_0 = false;

#line 854
            }

#line 854
            if(isVolWater_0)
            {

#line 854
                eta_2 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 854
            }
            else
            {

#line 854
                eta_2 = -1.0f;

#line 854
            }


            float _S222 = d1_0.x;

#line 857
            float _S223 = d2_0.x;

#line 857
            float detT_0 = _S222 * d2_0.y - d1_0.y * _S223;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 859
                directDiffuse_2 = (float3(_S222)  * e2_1 - float3(_S223)  * e1_1) / float3(detT_0) ;

#line 859
            }
            else
            {

#line 859
                directDiffuse_2 = _S181;

#line 859
            }

            float3 tCand_0 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S220)) < 0.89999997615814209f)
                {

#line 864
                    specular_3 = float3(0.0f, 1.0f, 0.0f);

#line 864
                }
                else
                {

#line 864
                    specular_3 = float3(1.0f, 0.0f, 0.0f);

#line 864
                }

#line 864
                directDiffuse_2 = specular_3 - gbufNormal_0 * float3(dot(specular_3, gbufNormal_0)) ;

#line 862
            }
            else
            {

#line 862
                directDiffuse_2 = tCand_0;

#line 862
            }

#line 867
            float3 strandTangent_0 = normalize(directDiffuse_2);

            *((&kernelContext_24)->uvSdfOut_0+_S218) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S219) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S221) = eta_2;
            *((&kernelContext_24)->tangentOut_0+_S218) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S219) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S221) = strandTangent_0.z;

#line 848
        }

#line 840
    }

#line 878
    if(skipLighting_0)
    {

#line 879
        return;
    }

    float3 emission_2 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_1 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_0 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S224 = max(rough_0 * rough_0, 0.0010000000474974513f);
    if(outside_0)
    {

#line 888
        eta_2 = ior_1;

#line 888
    }
    else
    {

#line 888
        eta_2 = 1.0f / ior_1;

#line 888
    }

    thread float3 T_0;

#line 890
    thread float3 B_0;
    float aniso_0 = clamp((&kernelContext_24)->materials_0[mi_1 + 32U], 0.0f, 1.0f);

#line 891
    float2 ldUVdx_0;

#line 891
    float alphaX_1;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        float _S225 = d2_0.y;

#line 896
        float _S226 = d1_0.y;

#line 896
        float detA_0 = d1_0.x * _S225 - d2_0.x * _S226;
        if((abs(detA_0)) > 9.99999968265522539e-21f)
        {

#line 897
            directDiffuse_2 = (e1_1 * float3(_S225)  - e2_1 * float3(_S226) ) / float3(detA_0) ;

#line 897
        }
        else
        {

#line 897
            directDiffuse_2 = _S181;

#line 897
        }
        float3 tgA_0 = directDiffuse_2 - n_7 * float3(dot(n_7, directDiffuse_2)) ;
        if((dot(tgA_0, tgA_0)) > 9.999999960041972e-13f)
        {
            float3 _S227 = normalize(tgA_0);

#line 901
            T_0 = _S227;
            B_0 = cross(n_7, _S227);

#line 899
        }
        else
        {

#line 906
            basis_0(n_7, &T_0, &B_0);

#line 899
        }

#line 908
        float anisoRot_0 = (&kernelContext_24)->materials_0[mi_1 + 33U];
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S228 = float2(cs_0, sn_0);
        uint texAniso_0 = uint((&kernelContext_24)->materials_0[mi_1 + 34U]);
        if(texAniso_0 > 0U)
        {


            float3 aTex_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texAniso_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;
            float2 mapDir_0 = aTex_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S229 = mapDir_1.x;

#line 923
                float _S230 = mapDir_1.y;

#line 923
                ldUVdx_0 = float2(cs_0 * _S229 - sn_0 * _S230, sn_0 * _S229 + cs_0 * _S230);

#line 920
            }
            else
            {

#line 920
                ldUVdx_0 = _S228;

#line 920
            }

#line 920
            alphaX_1 = clamp(aniso_0 * aTex_0.z, 0.0f, 1.0f);

#line 913
        }
        else
        {

#line 913
            ldUVdx_0 = _S228;

#line 913
            alphaX_1 = aniso_0;

#line 913
        }

#line 927
        float3 _S231 = normalize(float3(ldUVdx_0.x)  * T_0 + float3(ldUVdx_0.y)  * B_0);

#line 927
        T_0 = _S231;
        B_0 = cross(n_7, _S231);

#line 928
        alphaX_1 = max(mix(_S224, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 894
    }
    else
    {

#line 934
        basis_0(n_7, &T_0, &B_0);

#line 934
        alphaX_1 = _S224;

#line 894
    }

#line 936
    float _S232 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 936
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S232);
    float fSel_1 = fresnelDielectric_0(_S232, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_1;
    (&surf_0)->alpha_1 = _S224;
    (&surf_0)->alphaX_0 = alphaX_1;
    (&surf_0)->alphaY_0 = _S224;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 949
        primOp_1 = (&kernelContext_24)->materials_0[mi_1 + 15U];

#line 949
    }
    else
    {

#line 949
        primOp_1 = 0.0f;

#line 949
    }

#line 949
    (&surf_0)->coat_0 = primOp_1;
    uint _S233 = mi_1 + 16U;

#line 950
    (&surf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S233] * (&kernelContext_24)->materials_0[_S233], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S232, 1.5f);
    if(outside_0)
    {

#line 952
        ns_0 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);

#line 952
    }
    else
    {

#line 952
        ns_0 = _S181;

#line 952
    }

#line 952
    (&surf_0)->sheenColor_0 = ns_0;
    float _S234 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S235 = max((&kernelContext_24)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S235 * _S235;
    if(_S234 > 0.0f)
    {

#line 956
        float _S236 = sheenAlbedo_0(_S232, _S235, &kernelContext_24);

#line 956
        primOp_1 = _S234 * _S236;

#line 956
    }
    else
    {

#line 956
        primOp_1 = 0.0f;

#line 956
    }

#line 956
    (&surf_0)->sheenP_0 = primOp_1;

#line 963
    thread array<SlotAccum_0, int(4)> slots_2;

#line 963
    uint li_0;
    if(writeLightingCompiled_0)
    {

#line 964
        li_0 = 0U;

        for(;;)
        {

#line 966
            if(li_0 < 4U)
            {
            }
            else
            {

#line 966
                break;
            }

#line 966
            uint _S237 = li_0;

            (&slots_2[_S237])->u_2 = _S181;
            (&slots_2[_S237])->w_4 = 0.0f;
            (&slots_2[_S237])->wr_0 = 0.0f;
            (&slots_2[_S237])->s_6 = _S181;
            (&slots_2[_S237])->wdWi_0 = _S181;
            (&slots_2[_S237])->wdLit_0 = 0.0f;

#line 966
            li_0 = li_0 + 1U;

#line 966
        }

#line 964
    }

#line 978
    if(hasSmoothNormals_0)
    {

#line 978
        ns_0 = shadingPointOffset_0(p_4, _S162, _S165, _S168, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 978
    }
    else
    {

#line 978
        ns_0 = p_4;

#line 978
    }

#line 978
    float3 _S238 = float3(9.9999997473787516e-05f) ;
    float3 _S239 = ns_0 + bg_0 * _S238;

#line 979
    uint _S240 = recvMask_0(_S146, &kernelContext_24);



    uint _S241 = (&kernelContext_24)->params_0[5U];

#line 983
    li_0 = 0U;

#line 983
    directDiffuse_2 = _S181;

#line 983
    specular_3 = _S181;

#line 983
    float visTotal_2 = 0.0f;

#line 983
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 984
        if(li_0 < _S241)
        {
        }
        else
        {

#line 984
            break;
        }
        uint o_9 = li_0 * 16U;
        uint kind_0 = (&kernelContext_24)->lights_0[o_9];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 989
            isVolWater_0 = !writeLighting_0;

#line 989
        }
        else
        {

#line 989
            isVolWater_0 = false;

#line 989
        }

#line 989
        if(isVolWater_0)
        {

#line 990
            li_0 = li_0 + 1U;

#line 984
            continue;
        }

#line 991
        if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S240) == 0U)
        {

#line 992
            li_0 = li_0 + 1U;

#line 984
            continue;
        }

#line 994
        float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));



        if(kind_0 == 1U)
        {

#line 999
            inWater_0 = true;

#line 999
        }
        else
        {

#line 999
            inWater_0 = virt_0;

#line 999
        }

#line 999
        if(inWater_0)
        {

#line 999
            wi_1 = - normalize(vec_0);

#line 999
            dist_0 = 1.00000001504746622e+30f;

#line 999
            liRad_0 = col_0;

#line 999
        }
        else
        {

#line 1007
            float3 toL_0 = vec_0 - p_4;
            float _S242 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S242);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S242) ;
            uint _S243 = o_9 + 15U;

#line 1012
            if((&kernelContext_24)->lights_0[_S243] != 0U)
            {

#line 1012
                float _S244 = iesFactor_0((&kernelContext_24)->lights_0[_S243] - 1U, - wi_2, &kernelContext_24);

#line 1012
                liRad_0 = liRad_1 * float3(_S244) ;

#line 1012
            }
            else
            {

#line 1012
                liRad_0 = liRad_1;

#line 1012
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 1017
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 1014
            }
            else
            {

#line 1014
                wi_1 = liRad_0;

#line 1014
            }

#line 998
            float3 _S245 = wi_1;

#line 998
            wi_1 = wi_2;

#line 998
            dist_0 = dist_1;

#line 998
            liRad_0 = _S245;
        }

#line 1021
        float c_2 = dot(n_7, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S198)
        {

#line 1023
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 1023
        }
        else
        {

#line 1023
            cWrap_0 = max(c_2, 0.0f);

#line 1023
        }
        if(_S198)
        {

#line 1024
            promotedGuide_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 1024
        }
        else
        {

#line 1024
            promotedGuide_0 = false;

#line 1024
        }

#line 1024
        if(promotedGuide_0)
        {

#line 1024
            hasSssVol_0 = outside_0;

#line 1024
        }
        else
        {

#line 1024
            hasSssVol_0 = false;

#line 1024
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S246 = c_2 > 0.0f;

#line 1026
        if(_S246)
        {

#line 1026
            inWater_1 = true;

#line 1026
        }
        else
        {

#line 1026
            if(hasSssVol_0)
            {

#line 1026
                inWater_1 = cWrap_0 > 0.0f;

#line 1026
            }
            else
            {

#line 1026
                inWater_1 = false;

#line 1026
            }

#line 1026
        }

#line 1026
        if(inWater_1)
        {

#line 1026
            float _S247 = shadowTransmittance_0(_S239, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


            thread Lobes_0 l_2;
            (&l_2)->diffuse_0 = _S181;
            (&l_2)->specular_0 = _S181;
            if(_S246)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 1034
                thread Surface_0 _S248 = surf_0;

#line 1034
                Lobes_0 _S249 = evalLobes_0(&_S248, woL_1, wiL_1, &kernelContext_24);
                l_2 = _S249;

#line 1032
            }

#line 1037
            if(hasSssVol_0)
            {

#line 1037
                _S124 = cWrap_0 > 0.0f;

#line 1037
            }
            else
            {

#line 1037
                _S124 = false;

#line 1037
            }

#line 1037
            if(_S124)
            {

                (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S191, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 1037
            }

#line 1042
            float3 cd_0 = (&l_2)->diffuse_0 * liRad_0;
            float3 cs_1 = (&l_2)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 1044
                float3 _S250 = float3(_S247) ;


                float3 specular_4 = specular_3 + cs_1 * _S250;

#line 1047
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S250;

#line 1047
                specular_2 = specular_4;

#line 1044
            }
            else
            {

#line 1044
                directDiffuse_1 = directDiffuse_2;

#line 1044
                specular_2 = specular_3;

#line 1044
            }

#line 1049
            if(writeLightingCompiled_0)
            {

#line 1049
                _S125 = writeLighting_0;

#line 1049
            }
            else
            {

#line 1049
                _S125 = false;

#line 1049
            }

#line 1049
            if(_S125)
            {

#line 1049
                _S126 = _S246;

#line 1049
            }
            else
            {

#line 1049
                _S126 = false;

#line 1049
            }

#line 1049
            if(_S126)
            {
                if(virt_0)
                {

#line 1051
                    visLit_1 = 0.0f;

#line 1051
                }
                else
                {

#line 1051
                    visLit_1 = lum_0(cd_0 + cs_1);

#line 1051
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S247 * visLit_1;

#line 1053
                float3 _S251 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S251, cs_1 / _S251, wi_1, _S247, _S247 * c_2);

#line 1054
                visTotal_1 = visTotal_3;

#line 1054
                visLit_1 = visLit_3;

#line 1049
            }
            else
            {

#line 1049
                visTotal_1 = visTotal_2;

#line 1049
                visLit_1 = visLit_2;

#line 1049
            }

#line 1026
        }
        else
        {

#line 1026
            directDiffuse_1 = directDiffuse_2;

#line 1026
            specular_2 = specular_3;

#line 1026
            visTotal_1 = visTotal_2;

#line 1026
            visLit_1 = visLit_2;

#line 1026
        }

#line 1026
        directDiffuse_2 = directDiffuse_1;

#line 1026
        specular_3 = specular_2;

#line 1026
        visTotal_2 = visTotal_1;

#line 1026
        visLit_2 = visLit_1;

#line 984
        li_0 = li_0 + 1U;

#line 984
    }

#line 1060
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 1060
    float3 curOrg_0;

#line 1060
    float3 waterBodyColor_0;

#line 1060
    float lEta_0;

#line 1060
    uint layer_1;

#line 1060
    uint sli_0;
    if(emitterCount_0 > 0U)
    {
        uint _S252 = pixel_2 * 1973U + (&kernelContext_24)->params_0[4U] * 9277U + 26699U;
        if(emitterCount_0 <= 8U)
        {

#line 1064
            isVolWater_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

#line 1064
        }
        else
        {

#line 1064
            isVolWater_0 = false;

#line 1064
        }

#line 1064
        if(isVolWater_0)
        {

            uint _S253 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1067
            uint _S254 = max(_S253, 1U);
            float _S255 = 1.0f / float(_S254);

#line 1068
            layer_1 = 0U;
            for(;;)
            {

#line 1069
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1069
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S240) == 0U)
                {

#line 1073
                    layer_1 = layer_1 + 1U;

#line 1069
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S256 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S257 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S258 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1079
                sli_0 = 0U;

#line 1079
                directDiffuse_1 = directDiffuse_2;

#line 1079
                specular_2 = specular_3;

#line 1079
                cWrap_0 = visTotal_2;

#line 1079
                visLit_1 = visLit_2;

                for(;;)
                {

#line 1081
                    if(sli_0 < _S254)
                    {
                    }
                    else
                    {

#line 1081
                        break;
                    }

                    float u2_0 = hash01_0(_S252 + layer_1 * 67U + sli_0 * 257U);
                    float su_0 = sqrt(hash01_0(_S252 + layer_1 * 31U + sli_0 * 131U));

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_4;
                    float _S259 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S259);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_7, wi_3);
                    float cosl_0 = abs(dot(_S258, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 1093
                        isVolWater_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1093
                    }
                    else
                    {

#line 1093
                        isVolWater_0 = false;

#line 1093
                    }

#line 1093
                    if(isVolWater_0)
                    {

#line 1093
                        float _S260 = shadowTransmittance_0(_S239, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 1096
                        thread Surface_0 _S261 = surf_0;

#line 1096
                        Lobes_0 _S262 = evalLobes_0(&_S261, woL_1, wiL_2, &kernelContext_24);

#line 1096
                        float3 _S263 = float3((_S257 * cosl_0 / _S259 * _S255)) ;


                        float3 cd_1 = _S262.diffuse_0 * _S256 * _S263;
                        float3 cs_2 = _S262.specular_0 * _S256 * _S263;
                        if(_S260 > 0.0f)
                        {

#line 1101
                            float3 _S264 = float3(_S260) ;


                            float3 specular_5 = specular_2 + cs_2 * _S264;

#line 1104
                            curOrg_0 = directDiffuse_1 + cd_1 * _S264;

#line 1104
                            waterBodyColor_0 = specular_5;

#line 1101
                        }
                        else
                        {

#line 1101
                            curOrg_0 = directDiffuse_1;

#line 1101
                            waterBodyColor_0 = specular_2;

#line 1101
                        }

#line 1106
                        if(writeLightingCompiled_0)
                        {

#line 1106
                            inWater_0 = writeLighting_0;

#line 1106
                        }
                        else
                        {

#line 1106
                            inWater_0 = false;

#line 1106
                        }

#line 1106
                        if(inWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_2);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S260 * vv_0;

#line 1110
                            float3 _S265 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S265, cs_2 / _S265, wi_3, _S260, _S260 * cosi_1);

#line 1111
                            visTotal_1 = visTotal_4;

#line 1111
                            lEta_0 = visLit_4;

#line 1106
                        }
                        else
                        {

#line 1106
                            visTotal_1 = cWrap_0;

#line 1106
                            lEta_0 = visLit_1;

#line 1106
                        }

#line 1106
                        directDiffuse_1 = curOrg_0;

#line 1106
                        specular_2 = waterBodyColor_0;

#line 1106
                        cWrap_0 = visTotal_1;

#line 1106
                        visLit_1 = lEta_0;

#line 1093
                    }

#line 1081
                    sli_0 = sli_0 + 1U;

#line 1081
                }

#line 1081
                directDiffuse_2 = directDiffuse_1;

#line 1081
                specular_3 = specular_2;

#line 1081
                visTotal_2 = cWrap_0;

#line 1081
                visLit_2 = visLit_1;

#line 1069
                layer_1 = layer_1 + 1U;

#line 1069
            }

#line 1064
        }
        else
        {

#line 1120
            uint _S266 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S267 = 1.0f / float(_S266);

#line 1121
            layer_1 = 0U;
            for(;;)
            {

#line 1122
                if(layer_1 < _S266)
                {
                }
                else
                {

#line 1122
                    break;
                }

                float u1_0 = hash01_0(_S252 + layer_1 * 193U + 17U);
                float u2_1 = hash01_0(_S252 + layer_1 * 389U + 53U);

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, hash01_0(_S252 + layer_1 * 97U)) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S240) == 0U)
                {

#line 1130
                    layer_1 = layer_1 + 1U;

#line 1122
                    continue;
                }

#line 1131
                float3 a_5 = float3((&kernelContext_24)->emitters_0[e_1], (&kernelContext_24)->emitters_0[e_1 + 1U], (&kernelContext_24)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_24)->emitters_0[e_1 + 3U], (&kernelContext_24)->emitters_0[e_1 + 4U], (&kernelContext_24)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_24)->emitters_0[e_1 + 6U], (&kernelContext_24)->emitters_0[e_1 + 7U], (&kernelContext_24)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_24)->emitters_0[e_1 + 9U], (&kernelContext_24)->emitters_0[e_1 + 10U], (&kernelContext_24)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_24)->emitters_0[e_1 + 12U];
                float _S268 = max((&kernelContext_24)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_4;
                float _S269 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S269);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_7, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 1146
                    isVolWater_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1146
                }
                else
                {

#line 1146
                    isVolWater_0 = false;

#line 1146
                }

#line 1146
                if(isVolWater_0)
                {

#line 1146
                    float _S270 = shadowTransmittance_0(_S239, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 1149
                    thread Surface_0 _S271 = surf_0;

#line 1149
                    Lobes_0 _S272 = evalLobes_0(&_S271, woL_1, wiL_3, &kernelContext_24);

#line 1149
                    float3 _S273 = float3((area_0 * cosl_1 / (_S269 * _S268) * _S267)) ;


                    float3 cd_2 = _S272.diffuse_0 * le_0 * _S273;
                    float3 cs_3 = _S272.specular_0 * le_0 * _S273;
                    if(_S270 > 0.0f)
                    {

#line 1154
                        float3 _S274 = float3(_S270) ;


                        float3 specular_6 = specular_3 + cs_3 * _S274;

#line 1157
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S274;

#line 1157
                        specular_2 = specular_6;

#line 1154
                    }
                    else
                    {

#line 1154
                        directDiffuse_1 = directDiffuse_2;

#line 1154
                        specular_2 = specular_3;

#line 1154
                    }

#line 1159
                    if(writeLightingCompiled_0)
                    {

#line 1159
                        inWater_0 = writeLighting_0;

#line 1159
                    }
                    else
                    {

#line 1159
                        inWater_0 = false;

#line 1159
                    }

#line 1159
                    if(inWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S270 * vv_1;

#line 1163
                        float3 _S275 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S275, cs_3 / _S275, wi_4, _S270, _S270 * cosi_2);

#line 1164
                        cWrap_0 = visTotal_5;

#line 1164
                        visLit_1 = visLit_5;

#line 1159
                    }
                    else
                    {

#line 1159
                        cWrap_0 = visTotal_2;

#line 1159
                        visLit_1 = visLit_2;

#line 1159
                    }

#line 1146
                }
                else
                {

#line 1146
                    directDiffuse_1 = directDiffuse_2;

#line 1146
                    specular_2 = specular_3;

#line 1146
                    cWrap_0 = visTotal_2;

#line 1146
                    visLit_1 = visLit_2;

#line 1146
                }

#line 1146
                directDiffuse_2 = directDiffuse_1;

#line 1146
                specular_3 = specular_2;

#line 1146
                visTotal_2 = cWrap_0;

#line 1146
                visLit_2 = visLit_1;

#line 1122
                layer_1 = layer_1 + 1U;

#line 1122
            }

#line 1064
        }

#line 1061
    }

#line 1061
    float _S276 = pf_0(46U, &kernelContext_24);

#line 1173
    bool _S277 = _S276 > 0.0f;

#line 1173
    if(_S277)
    {

#line 1173
        if(hasEnv_0)
        {

#line 1173
            isVolWater_0 = true;

#line 1173
        }
        else
        {

#line 1173
            isVolWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1173
        }

#line 1173
    }
    else
    {

#line 1173
        isVolWater_0 = false;

#line 1173
    }

#line 1173
    if(isVolWater_0)
    {

        if(hasEnv_0)
        {

#line 1176
            float3 _S278 = envRadiance_0(n_7, &kernelContext_24);

#line 1176
            float3 _S279 = float3(0.5f)  * _S278;

#line 1176
            float3 _S280 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1176
            float3 _S281 = float3(0.25f) ;

#line 1176
            float3 _S282 = _S279 + _S281 * _S280;

#line 1176
            float3 _S283 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1176
            directDiffuse_1 = _S282 + _S281 * _S283;

#line 1176
        }
        else
        {

#line 1176
            directDiffuse_1 = sky_0;

#line 1176
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1179
            float3 _S284 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1179
            specular_2 = _S284;

#line 1179
        }
        else
        {

#line 1179
            specular_2 = sky_0;

#line 1179
        }

#line 1179
        float3 _S285 = float3(_S276) ;

#line 1184
        float3 specular_7 = specular_3 + _S285 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_1) ), _S232) * float3((1.0f - rough_0 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S181, _S191) * specular_2;

#line 1184
        directDiffuse_1 = _S285 * float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1184
        specular_3 = specular_7;

#line 1173
    }
    else
    {

#line 1173
        directDiffuse_1 = _S181;

#line 1173
    }

#line 1173
    float3 emission_3;

#line 1190
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1192
            isVolWater_0 = outside_0;

#line 1192
        }
        else
        {

#line 1192
            isVolWater_0 = false;

#line 1192
        }


        if(_S276 <= 0.0f)
        {

#line 1195
            inWater_0 = !isVolWater_0;

#line 1195
        }
        else
        {

#line 1195
            inWater_0 = false;

#line 1195
        }

#line 1195
        if(inWater_0)
        {

#line 1195
            if(hasEnv_0)
            {

#line 1195
                inWater_0 = true;

#line 1195
            }
            else
            {

#line 1195
                inWater_0 = any(sky_0 > (float3(0.0f) ));

#line 1195
            }

#line 1195
        }
        else
        {

#line 1195
            inWater_0 = false;

#line 1195
        }

#line 1195
        if(inWater_0)
        {

            if(hasEnv_0)
            {

#line 1198
                float3 _S286 = envRadiance_0(n_7, &kernelContext_24);

#line 1198
                float3 _S287 = float3(0.5f)  * _S286;

#line 1198
                float3 _S288 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1198
                float3 _S289 = float3(0.25f) ;

#line 1198
                float3 _S290 = _S287 + _S289 * _S288;

#line 1198
                float3 _S291 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1198
                specular_2 = _S290 + _S289 * _S291;

#line 1198
            }
            else
            {

#line 1198
                specular_2 = sky_0;

#line 1198
            }

#line 1198
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_1) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1195
        }

#line 1195
        float3 _S292 = float3(primOp_2) ;

#line 1203
        float3 directDiffuse_3 = directDiffuse_2 * _S292;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S292;
        float3 specular_8 = specular_3 * _S292;
        float3 emission_4 = emission_2 * _S292;
        float3 _S293 = float3((1.0f - primOp_2)) ;
        float3 _S294 = p_4 + _S141 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S295 = hitT_0;



        if(isVolWater_0)
        {

#line 1213
            sssWrap_0 = 1.0f;

#line 1213
        }
        else
        {

#line 1213
            sssWrap_0 = 0.0f;

#line 1213
        }

#line 1213
        float3 _S296 = float3(0.34000000357627869f) ;

#line 1213
        float3 _S297 = float3(0.05000000074505806f) ;

        float3 _S298 = ((_S191 - volAbs_0) * _S296 + _S297) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1217
            layer_1 = 0U;

            for(;;)
            {

#line 1219
                if(layer_1 < _S241)
                {
                }
                else
                {

#line 1219
                    specular_2 = _S181;

#line 1219
                    break;
                }
                uint so_0 = layer_1 * 16U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S299 = sWi_0.y;

#line 1225
                    if(_S299 > 0.0f)
                    {

#line 1225
                        float _S300 = shadowTransmittance_0(p_4 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1225
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S299 * _S300)) , _S181, float3(0.2800000011920929f) );

#line 1225
                    }
                    else
                    {

#line 1225
                        specular_2 = _S181;

#line 1225
                    }

#line 1231
                    break;
                }

#line 1219
                layer_1 = layer_1 + 1U;

#line 1219
            }

#line 1217
        }
        else
        {

#line 1217
            specular_2 = _S181;

#line 1217
        }

#line 1235
        if(hasEnv_0)
        {

#line 1235
            float3 _S301 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1235
            bg_0 = _S301;

#line 1235
        }
        else
        {

#line 1235
            bg_0 = sky_0;

#line 1235
        }

#line 1235
        float3 _S302 = float3(0.045000001788139343f) ;

#line 1235
        float3 _S303 = volAbs_0 * (_S302 * bg_0 + specular_2);

#line 1235
        curOrg_0 = _S294;

#line 1235
        inWater_0 = isVolWater_0;

#line 1235
        waterBodyColor_0 = _S303;

#line 1235
        promotedGuide_0 = isVolWater_0;

#line 1235
        float3 waterSigmaA_0 = _S298;

#line 1235
        cWrap_0 = sssWrap_0;

#line 1235
        layer_1 = 0U;

#line 1235
        float3 remain_0 = _S293;

#line 1235
        directDiffuse_1 = indirectDiffuse_1;

#line 1235
        emission_3 = emission_4;

#line 1235
        visLit_1 = _S295;

#line 1235
        directDiffuse_2 = directDiffuse_3;

#line 1235
        specular_3 = specular_8;

        for(;;)
        {

#line 1237
            if(layer_1 < 4U)
            {

#line 1237
                isVolWater_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1237
            }
            else
            {

#line 1237
                isVolWater_0 = false;

#line 1237
            }

#line 1237
            if(isVolWater_0)
            {
            }
            else
            {

#line 1237
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S141;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_24)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1246
                bool _S304 = ((&cq_0)->next());

#line 1246
                if(_S304)
                {
                }
                else
                {

#line 1246
                    break;
                }

#line 1246
            }
            uint _S305 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1247
            if(_S305 != 1U)
            {
                if(inWater_0)
                {

#line 1249
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1249
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1256
                            float3 _S306 = envRadiance_0(_S141, &kernelContext_24);

#line 1256
                            bg_0 = _S306;

#line 1256
                        }
                        else
                        {

#line 1256
                            bg_0 = sky_0;

#line 1256
                        }

#line 1256
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1254
                    }

#line 1249
                }

#line 1258
                if(!promotedGuide_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S215);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S215);

#line 1261
                    cWrap_0 = 0.0f;

#line 1258
                }

#line 1264
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visLit_1 + stepT_0;

#line 1271
            float3 _S307 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S141 * _S307;
            float3 _S308 = lP_0 + _S141 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

            uint lInst_0 = lInstIdx_0 * 16U;
            uint lVo_0 = (&kernelContext_24)->instances_0[lInst_0];
            uint lTri_0 = (&kernelContext_24)->instances_0[lInst_0 + 1U] + 3U * lPrim_0;
            uint lMatIdx_0 = (&kernelContext_24)->instances_0[lInst_0 + 2U];
            uint lMi_0 = lMatIdx_0 * 36U;
            uint li0_0 = (&kernelContext_24)->indices_0[lTri_0] + lVo_0;
            uint li1_0 = (&kernelContext_24)->indices_0[lTri_0 + 1U] + lVo_0;
            uint li2_0 = (&kernelContext_24)->indices_0[lTri_0 + 2U] + lVo_0;
            float lb1_0 = lBary_0.x;
            float lb2_0 = lBary_0.y;
            float lb0_0 = 1.0f - lb1_0 - lb2_0;

            uint _S309 = 2U * li0_0;

#line 1287
            float2 luv0_0 = float2((&kernelContext_24)->uvs_0[_S309], (&kernelContext_24)->uvs_0[_S309 + 1U]);
            uint _S310 = 2U * li1_0;
            uint _S311 = 2U * li2_0;
            float2 ld1_0 = float2((&kernelContext_24)->uvs_0[_S310], (&kernelContext_24)->uvs_0[_S310 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_24)->uvs_0[_S311], (&kernelContext_24)->uvs_0[_S311 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_24)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1296
                hasSssVol_0 = opL_0 > 0.0f;

#line 1296
            }
            else
            {

#line 1296
                hasSssVol_0 = false;

#line 1296
            }

#line 1296
            if(hasSssVol_0)
            {

#line 1296
                visTotal_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1296
            }
            else
            {

#line 1296
                visTotal_1 = opL_0;

#line 1296
            }

#line 1302
            float opL_1 = clamp(visTotal_1, 0.0f, 1.0f);
            if(opL_1 < 0.004999999888241291f)
            {

#line 1237
                uint _S312 = layer_1 + 1U;

#line 1237
                curOrg_0 = _S308;

#line 1237
                layer_1 = _S312;

#line 1237
                visLit_1 = curT_0;

#line 1237
                continue;
            }

#line 1237
            float3 remain_1;

#line 1237
            float3 indirectDiffuse_2;

#line 1306
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S307);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S191 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1311
                inWater_1 = false;

#line 1311
                remain_1 = remain_2;

#line 1311
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1306
            }
            else
            {

#line 1306
                inWater_1 = inWater_0;

#line 1306
                remain_1 = remain_0;

#line 1306
                indirectDiffuse_2 = directDiffuse_1;

#line 1306
            }

#line 1315
            uint _S313 = lInst_0 + 4U;

#line 1315
            float3 _S314 = vertexPos_0(li0_0, &kernelContext_24);

#line 1315
            float3 _S315 = transformPoint_0(_S313, _S314, &kernelContext_24);

#line 1315
            float3 _S316 = vertexPos_0(li1_0, &kernelContext_24);

#line 1315
            float3 _S317 = transformPoint_0(_S313, _S316, &kernelContext_24);

#line 1315
            float3 _S318 = vertexPos_0(li2_0, &kernelContext_24);

#line 1315
            float3 _S319 = transformPoint_0(_S313, _S318, &kernelContext_24);


            float3 le1_0 = _S317 - _S315;
            float3 le2_0 = _S319 - _S315;

            thread float ltX_0;
            thread float2 lbX_0;
            bool lokX_0 = intersectTriPlane_0(org_1, _S173, _S315, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1321
            thread float ltY_0;
            thread float2 lbY_0;

            bool lokY_0 = intersectTriPlane_0(org_1, _S174, _S315, le1_0, le2_0, &ltY_0, &lbY_0);
            if(lokX_0)
            {

#line 1325
                ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1325
            }
            else
            {

#line 1325
                ldUVdx_0 = _S202;

#line 1325
            }

#line 1325
            float2 ldUVdy_0;
            if(lokY_0)
            {

#line 1326
                ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1326
            }
            else
            {

#line 1326
                ldUVdy_0 = _S202;

#line 1326
            }
            float llx_0 = length(ldUVdx_0);

#line 1327
            float2 ldUVdx_1;
            if(llx_0 > 0.5f)
            {

#line 1328
                ldUVdx_1 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1328
            }
            else
            {

#line 1328
                ldUVdx_1 = ldUVdx_0;

#line 1328
            }
            float lly_0 = length(ldUVdy_0);

#line 1329
            float2 ldUVdy_1;
            if(lly_0 > 0.5f)
            {

#line 1330
                ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1330
            }
            else
            {

#line 1330
                ldUVdy_1 = ldUVdy_0;

#line 1330
            }

            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S141)) <= 0.0f;

#line 1333
            float3 lNout_0;
            if(lOut_0)
            {

#line 1334
                lNout_0 = lNg_0;

#line 1334
            }
            else
            {

#line 1334
                lNout_0 = - lNg_0;

#line 1334
            }

#line 1334
            float3 _S320 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S321 = float3(lb0_0)  * _S320;

#line 1336
            float3 _S322 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1336
            float3 _S323 = _S321 + float3(lb1_0)  * _S322;

#line 1336
            float3 _S324 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1336
            float3 lNsObj_0 = _S323 + float3(lb2_0)  * _S324;

#line 1336
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1337
                float3 _S325 = transformNormal_0(_S313, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S325);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1340
                    lNs_0 = - lNs_1;

#line 1340
                }
                else
                {

#line 1340
                    lNs_0 = lNs_1;

#line 1340
                }

#line 1337
            }
            else
            {

#line 1337
                lNs_0 = lNg_0;

#line 1337
            }

#line 1337
            float3 lN_0;

#line 1343
            if(lOut_0)
            {

#line 1343
                lN_0 = lNs_0;

#line 1343
            }
            else
            {

#line 1343
                lN_0 = - lNs_0;

#line 1343
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);
            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1350
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1353
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1353
            }
            else
            {

#line 1353
                lAlb_1 = lAlb_0;

#line 1353
            }

#line 1353
            float2 lTexRM_0;

            if(lTexMR_0 > 0U)
            {

#line 1355
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).yz;

#line 1355
            }
            else
            {

#line 1355
                lTexRM_0 = _S190;

#line 1355
            }

#line 1355
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1357
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz;

#line 1357
            }
            else
            {

#line 1357
                lTexEmCol_0 = _S191;

#line 1357
            }

#line 1357
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S326 = ld1_0.x;

#line 1361
                float _S327 = ld2_0.y;

#line 1361
                float _S328 = ld2_0.x;

#line 1361
                float _S329 = ld1_0.y;

#line 1361
                float detL_0 = _S326 * _S327 - _S328 * _S329;

#line 1361
                float3 _S330 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S327)  - le2_0 * float3(_S329) ) / _S330;
                float3 dPdvL_0 = (le2_0 * float3(_S326)  - le1_0 * float3(_S328) ) / _S330;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1365
                    _S124 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1365
                }
                else
                {

#line 1365
                    _S124 = false;

#line 1365
                }

#line 1365
                if(_S124)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1369
                        lN_1 = - btL_0;

#line 1369
                    }
                    else
                    {

#line 1369
                        lN_1 = btL_0;

#line 1369
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_1), (ldUVdy_1)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S331 = lMi_0 + 14U;

#line 1372
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S331]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S331]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1373
                        bg_0 = lNs_2;

#line 1373
                    }
                    else
                    {

#line 1373
                        bg_0 = - lNs_2;

#line 1373
                    }

#line 1373
                    lN_1 = bg_0;

#line 1365
                }
                else
                {

#line 1365
                    lN_1 = lN_0;

#line 1365
                }

#line 1359
            }
            else
            {

#line 1359
                lN_1 = lN_0;

#line 1359
            }

#line 1376
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S332 = lSss_0 > 0.0010000000474974513f;

#line 1380
            float3 lNsss_0;

#line 1380
            if(_S332)
            {

#line 1380
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1380
            }
            else
            {

#line 1380
                lNsss_0 = lN_1;

#line 1380
            }
            float _S333 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1385
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1386
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1386
            }
            else
            {

#line 1386
                lN_2 = lN_1;

#line 1386
            }


            thread float3 lT_0;

#line 1389
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S334 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1391
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S334);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];
            if(lOut_0)
            {

#line 1396
                lEta_0 = lIor_0;

#line 1396
            }
            else
            {

#line 1396
                lEta_0 = 1.0f / lIor_0;

#line 1396
            }
            float lFSel_0 = fresnelDielectric_0(_S334, lEta_0);

            thread Surface_0 lSurf_0;
            (&lSurf_0)->albedo_0 = lAlb_1;
            (&lSurf_0)->metallic_0 = lMetal_0;
            float _S335 = max(lRough_0 * lRough_0, 0.0010000000474974513f);

#line 1402
            (&lSurf_0)->alpha_1 = _S335;
            (&lSurf_0)->alphaX_0 = _S335;
            (&lSurf_0)->alphaY_0 = _S335;
            (&lSurf_0)->transmission_0 = lTrans_0;
            (&lSurf_0)->ior_0 = lIor_0;
            (&lSurf_0)->eta_1 = lEta_0;
            (&lSurf_0)->fSel_0 = lFSel_0;
            if(lOut_0)
            {

#line 1409
                sssWrap_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1409
            }
            else
            {

#line 1409
                sssWrap_0 = 0.0f;

#line 1409
            }

#line 1409
            (&lSurf_0)->coat_0 = sssWrap_0;
            uint _S336 = lMi_0 + 16U;

#line 1410
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S336] * (&kernelContext_24)->materials_0[_S336], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = sssWrap_0 * fresnelDielectric_0(_S334, 1.5f);
            if(lOut_0)
            {

#line 1412
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1412
            }
            else
            {

#line 1412
                bg_0 = _S181;

#line 1412
            }

#line 1412
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S337 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S338 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S338 * _S338;
            if(_S337 > 0.0f)
            {

#line 1416
                float _S339 = sheenAlbedo_0(_S334, _S338, &kernelContext_24);

#line 1416
                sssDiffMax_0 = _S337 * _S339;

#line 1416
            }
            else
            {

#line 1416
                sssDiffMax_0 = 0.0f;

#line 1416
            }

#line 1416
            (&lSurf_0)->sheenP_0 = sssDiffMax_0;

#line 1421
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S340 = lP_0 + lNout_0 * _S238;

#line 1422
            uint _S341 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1422
            li_0 = 0U;

#line 1422
            float3 lDirect_0 = _S181;

#line 1422
            float3 lSpec_2 = _S181;


            for(;;)
            {

#line 1425
                if(li_0 < _S241)
                {
                }
                else
                {

#line 1425
                    break;
                }
                uint o_10 = li_0 * 16U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1429
                    _S124 = true;

#line 1429
                }
                else
                {

#line 1429
                    _S124 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S341) == 0U;

#line 1429
                }

#line 1429
                if(_S124)
                {

#line 1429
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1430
                    lSpec_2 = lSpec_0;

#line 1425
                    continue;
                }

#line 1431
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1436
                    wi_1 = - normalize(vec_1);

#line 1436
                    dist_0 = 1.00000001504746622e+30f;

#line 1436
                    liRad_0 = col_1;

#line 1436
                }
                else
                {

#line 1444
                    float3 toL_3 = vec_1 - lP_0;
                    float _S342 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S342);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S342) ;
                    uint _S343 = o_10 + 15U;

#line 1449
                    if((&kernelContext_24)->lights_0[_S343] != 0U)
                    {

#line 1449
                        float _S344 = iesFactor_0((&kernelContext_24)->lights_0[_S343] - 1U, - wi_5, &kernelContext_24);

#line 1449
                        wi_1 = liRad_2 * float3(_S344) ;

#line 1449
                    }
                    else
                    {

#line 1449
                        wi_1 = liRad_2;

#line 1449
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1454
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1451
                    }
                    else
                    {

#line 1451
                        liRad_0 = wi_1;

#line 1451
                    }

#line 1451
                    wi_1 = wi_5;

#line 1451
                    dist_0 = dist_4;

#line 1436
                }

#line 1458
                float c_3 = dot(lN_2, wi_1);

#line 1458
                float lcWrap_0;
                if(_S332)
                {

#line 1459
                    float _S345 = 1.0f + _S333;

#line 1459
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S333) / (_S345 * _S345));

#line 1459
                }
                else
                {

#line 1459
                    lcWrap_0 = max(c_3, 0.0f);

#line 1459
                }
                bool _S346 = c_3 > 0.0f;

#line 1460
                if(_S346)
                {

#line 1460
                    _S125 = true;

#line 1460
                }
                else
                {

#line 1460
                    if(_S332)
                    {

#line 1460
                        _S125 = lcWrap_0 > 0.0f;

#line 1460
                    }
                    else
                    {

#line 1460
                        _S125 = false;

#line 1460
                    }

#line 1460
                }

#line 1460
                if(_S125)
                {

#line 1460
                    float _S347 = shadowTransmittance_0(_S340, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);

#line 1460
                    float lLift_0;


                    if(_S332)
                    {

#line 1463
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1463
                    }
                    else
                    {

#line 1463
                        lLift_0 = 0.0f;

#line 1463
                    }

#line 1463
                    float dTr_0;
                    if(_S332)
                    {

#line 1464
                        dTr_0 = mix(_S347, max(_S347, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1464
                    }
                    else
                    {

#line 1464
                        dTr_0 = _S347;

#line 1464
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S181;
                    (&l_3)->specular_0 = _S181;
                    if(_S346)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1470
                        thread Surface_0 _S348 = lSurf_0;

#line 1470
                        Lobes_0 _S349 = evalLobes_0(&_S348, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S349;

#line 1468
                    }

#line 1473
                    if(_S332)
                    {

#line 1473
                        _S126 = lcWrap_0 > 0.0f;

#line 1473
                    }
                    else
                    {

#line 1473
                        _S126 = false;

#line 1473
                    }

#line 1473
                    if(_S126)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1473
                    }

#line 1479
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S347) ;

#line 1479
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1479
                    lSpec_1 = lSpec_3;

#line 1460
                }
                else
                {

#line 1460
                    lSpec_0 = lDirect_0;

#line 1460
                    lSpec_1 = lSpec_2;

#line 1460
                }

#line 1460
                lDirect_0 = lSpec_0;

#line 1460
                lSpec_0 = lSpec_1;

#line 1425
                li_0 = li_0 + 1U;

#line 1425
                lSpec_2 = lSpec_0;

#line 1425
            }

#line 1482
            if(_S277)
            {

#line 1482
                _S124 = true;

#line 1482
            }
            else
            {

#line 1482
                _S124 = promotedGuide_0;

#line 1482
            }

#line 1482
            if(_S124)
            {

#line 1482
                if(hasEnv_0)
                {

#line 1482
                    _S125 = true;

#line 1482
                }
                else
                {

#line 1482
                    _S125 = any(sky_0 > (float3(0.0f) ));

#line 1482
                }

#line 1482
            }
            else
            {

#line 1482
                _S125 = false;

#line 1482
            }

#line 1482
            if(_S125)
            {
                if(_S277)
                {

#line 1484
                    dist_0 = _S276;

#line 1484
                }
                else
                {

#line 1484
                    dist_0 = 0.75f;

#line 1484
                }

                if(hasEnv_0)
                {

#line 1486
                    float3 _S350 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1486
                    float3 _S351 = float3(0.5f)  * _S350;

#line 1486
                    float3 _S352 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1486
                    float3 _S353 = float3(0.25f) ;

#line 1486
                    float3 _S354 = _S351 + _S353 * _S352;

#line 1486
                    float3 _S355 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1486
                    wi_1 = _S354 + _S353 * _S355;

#line 1486
                }
                else
                {

#line 1486
                    wi_1 = sky_0;

#line 1486
                }

                if(hasEnv_0)
                {

#line 1488
                    float3 _S356 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1488
                    liRad_0 = _S356;

#line 1488
                }
                else
                {

#line 1488
                    liRad_0 = sky_0;

#line 1488
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S334) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S181, _S191);

                float3 _S357 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S277)
                {

#line 1493
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1493
                }
                else
                {

#line 1493
                    lSpec_0 = lSpec_2;

#line 1493
                }

#line 1493
                wi_1 = _S357;

#line 1482
            }
            else
            {

#line 1482
                wi_1 = _S181;

#line 1482
                lSpec_0 = lSpec_2;

#line 1482
            }

#line 1497
            float3 wL_0 = remain_1 * float3(opL_1) ;
            float3 directDiffuse_4 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_1)) ;

            if(!promotedGuide_0)
            {

#line 1504
                if(opL_1 >= 0.34999999403953552f)
                {

#line 1504
                    _S126 = true;

#line 1504
                }
                else
                {

#line 1504
                    _S126 = lVolDens_0 > 0.0f;

#line 1504
                }

#line 1504
            }
            else
            {

#line 1504
                _S126 = false;

#line 1504
            }

#line 1504
            bool promotedGuide_1;

#line 1504
            if(_S126)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S332)
                {

#line 1507
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1507
                }
                else
                {

#line 1507
                    liRad_0 = lN_2;

#line 1507
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S292);
                *((&kernelContext_24)->albedoDepth_0+_S210) = compAlb_0.x;
                *((&kernelContext_24)->albedoDepth_0+_S211) = compAlb_0.y;
                *((&kernelContext_24)->albedoDepth_0+_S212) = compAlb_0.z;
                *((&kernelContext_24)->albedoDepth_0+_S213) = lDepth_0;
                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S215);
                uint _S358 = lInstIdx_0 + 1U;

#line 1514
                uint _S359 = lMatIdx_0 + 1U;

#line 1514
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S358, _S359, int(0), int(0)),_S215);
                if(fullGbuf_0)
                {
                    uint _S360 = 3U * pixel_2;

#line 1517
                    *((&kernelContext_24)->normalsOut_0+_S360) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S360 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S360 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S358;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S359;

#line 1515
                }

#line 1524
                if(lVolDens_0 > 0.0f)
                {

#line 1524
                    primOp_1 = lum_0(wL_0 / float3(max(opL_1, 0.0010000000474974513f)) );

#line 1524
                }
                else
                {

#line 1524
                    primOp_1 = lum_0(wL_0);

#line 1524
                }

#line 1524
                promotedGuide_1 = true;

#line 1524
                dist_0 = primOp_1;

#line 1504
            }
            else
            {

#line 1504
                promotedGuide_1 = promotedGuide_0;

#line 1504
                dist_0 = cWrap_0;

#line 1504
            }

#line 1504
            bool _S361;

#line 1527
            if(lVolDens_0 > 0.0f)
            {

#line 1527
                _S361 = lOut_0;

#line 1527
            }
            else
            {

#line 1527
                _S361 = false;

#line 1527
            }

#line 1527
            bool _S362;

#line 1527
            if(_S361)
            {

#line 1527
                _S362 = opL_1 < 0.99500000476837158f;

#line 1527
            }
            else
            {

#line 1527
                _S362 = false;

#line 1527
            }

#line 1527
            bool inWater_2;

#line 1527
            if(_S362)
            {

                float3 _S363 = ((_S191 - lVolAbs_0) * _S296 + _S297) * float3(lVolDens_0) ;

#line 1530
                sli_0 = 0U;

                for(;;)
                {

#line 1532
                    if(sli_0 < _S241)
                    {
                    }
                    else
                    {

#line 1532
                        liRad_0 = _S181;

#line 1532
                        break;
                    }
                    uint so_1 = sli_0 * 16U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S364 = sWi_1.y;

#line 1538
                        if(_S364 > 0.0f)
                        {

#line 1538
                            float _S365 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1538
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S364 * _S365)) , _S181, float3(0.2800000011920929f) );

#line 1538
                        }
                        else
                        {

#line 1538
                            liRad_0 = _S181;

#line 1538
                        }

#line 1544
                        break;
                    }

#line 1532
                    sli_0 = sli_0 + 1U;

#line 1532
                }

#line 1547
                if(hasEnv_0)
                {

#line 1547
                    float3 _S366 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1547
                    ns_0 = _S366;

#line 1547
                }
                else
                {

#line 1547
                    ns_0 = sky_0;

#line 1547
                }

#line 1547
                float3 _S367 = lVolAbs_0 * (_S302 * ns_0 + liRad_0);

#line 1547
                inWater_2 = true;

#line 1547
                liRad_0 = _S367;

#line 1547
                lSpec_1 = _S363;

#line 1527
            }
            else
            {

#line 1527
                inWater_2 = inWater_1;

#line 1527
                liRad_0 = waterBodyColor_0;

#line 1527
                lSpec_1 = waterSigmaA_0;

#line 1527
            }

#line 1549
            if(opL_1 >= 0.99500000476837158f)
            {

#line 1549
                cWrap_0 = dist_0;

#line 1549
                directDiffuse_2 = directDiffuse_4;

#line 1549
                directDiffuse_1 = indirectDiffuse_4;

#line 1549
                specular_3 = specular_9;

#line 1549
                emission_3 = emission_5;
                break;
            }

#line 1550
            inWater_0 = inWater_2;

#line 1550
            waterBodyColor_0 = liRad_0;

#line 1550
            promotedGuide_0 = promotedGuide_1;

#line 1550
            waterSigmaA_0 = lSpec_1;

#line 1550
            cWrap_0 = dist_0;

#line 1550
            remain_0 = remain_3;

#line 1550
            directDiffuse_1 = indirectDiffuse_4;

#line 1550
            emission_3 = emission_5;

#line 1550
            directDiffuse_2 = directDiffuse_4;

#line 1550
            specular_3 = specular_9;

#line 1237
            uint _S312 = layer_1 + 1U;

#line 1237
            curOrg_0 = _S308;

#line 1237
            layer_1 = _S312;

#line 1237
            visLit_1 = curT_0;

#line 1237
        }

#line 1190
    }
    else
    {

#line 1190
        cWrap_0 = 1.0f;

#line 1190
        emission_3 = emission_2;

#line 1190
    }

#line 1554
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S368 = 3U * pixel_2;

#line 1555
    *((&kernelContext_24)->beautyOut_0+_S368) = total_0.x;
    *((&kernelContext_24)->beautyOut_0+(_S368 + 1U)) = total_0.y;
    *((&kernelContext_24)->beautyOut_0+(_S368 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1558
        visLit_1 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1558
    }
    else
    {

#line 1558
        visLit_1 = 1.0f;

#line 1558
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_2, visLit_1),_S215);
    (&kernelContext_24)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S215);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_3, 0.0f),_S215);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S215);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1564
        writeLighting_0 = false;

#line 1564
    }

#line 1564
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1566
        thread array<SlotAccum_0, int(4)> _S369 = slots_2;

#line 1566
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S369, slotMask_1, &kernelContext_24);

#line 1564
    }

#line 1569
    return;
}

