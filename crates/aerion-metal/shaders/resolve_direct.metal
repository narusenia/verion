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
            

#line 1368 "core.meta.slang"
float float_getPi_0()
{

#line 1368
    return 3.1415927410125732f;
}


#line 10545 "hlsl.meta.slang"
float degrees_0(float x_0)
{

#line 10556
    return x_0 * (180.0f / float_getPi_0());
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
    float device* materials_0;
    float device* uvs_0;
    float device* vnormals_0;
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


#line 253
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_3)
{
    uint o_2 = 3U * (j_0 * kernelContext_3->params_0[7U] + i_1);
    return float3(kernelContext_3->envPixels_0[o_2], kernelContext_3->envPixels_0[o_2 + 1U], kernelContext_3->envPixels_0[o_2 + 2U]);
}

float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_4)
{
    uint w_2 = kernelContext_4->params_0[7U];
    uint h_2 = kernelContext_4->params_0[8U];


    float fx_0 = (atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2) - 0.5f;
    uint _S22 = h_2 - 1U;

#line 266
    float fy_0 = clamp(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S22));

    int _S23 = int(w_2);

#line 268
    int _S24 = int(floor(fx_0)) % _S23;

#line 268
    int _S25 = (_S24 + _S23) % _S23;

#line 268
    uint x0_0 = uint(_S25);
    uint x1_0 = (x0_0 + 1U) % w_2;
    uint _S26 = min(uint(floor(fy_0)), _S22);
    uint _S27 = min(_S26 + 1U, _S22);
    float tx_0 = fract(fx_0);
    float ty_0 = fy_0 - float(_S26);

#line 273
    float3 _S28 = envTexel_0(x0_0, _S26, kernelContext_4);

#line 273
    float3 _S29 = envTexel_0(x1_0, _S26, kernelContext_4);
    float3 _S30 = float3(tx_0) ;

#line 274
    float3 c0_0 = mix(_S28, _S29, _S30);

#line 274
    float3 _S31 = envTexel_0(x0_0, _S27, kernelContext_4);

#line 274
    float3 _S32 = envTexel_0(x1_0, _S27, kernelContext_4);

    return mix(c0_0, mix(_S31, _S32, _S30), float3(ty_0) );
}


#line 564
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 566
    uint i_2 = 0U;
    for(;;)
    {

#line 567
        if(i_2 < 12U)
        {
        }
        else
        {

#line 567
            break;
        }

#line 568
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 567
        i_2 = i_2 + 1U;

#line 567
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 571
    i_2 = 15U;
    for(;;)
    {

#line 572
        if(i_2 < 65U)
        {
        }
        else
        {

#line 572
            break;
        }

#line 573
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 572
        i_2 = i_2 + 1U;

#line 572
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
    uint _S33 = 3U * v_1;

#line 66
    return float3(kernelContext_7->positions_0[_S33], kernelContext_7->positions_0[_S33 + 1U], kernelContext_7->positions_0[_S33 + 2U]);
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
    float _S34 = max(b_0.x, 0.0f);
    float _S35 = max(b_0.y, 0.0f);
    float sum_0 = _S34 + _S35;

#line 218
    float b1_0;

#line 218
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S35 / sum_0;

#line 222
        b1_0 = _S34 / sum_0;

#line 222
        b2_0 = b2_1;

#line 219
    }
    else
    {

#line 219
        b1_0 = _S34;

#line 219
        b2_0 = _S35;

#line 219
    }

#line 224
    return float2(b1_0, b2_0);
}


#line 68
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 68
    uint _S36 = 3U * v_3;

#line 68
    return float3(kernelContext_8->vnormals_0[_S36], kernelContext_8->vnormals_0[_S36 + 1U], kernelContext_8->vnormals_0[_S36 + 2U]);
}


#line 77
struct NormalXform_0
{
    float3 c0_1;
    float3 c1_0;
    float3 c2_0;
};


#line 101
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S37 = xf_2->r1_0.xyz;

#line 103
    float3 _S38 = xf_2->r2_0.xyz;

#line 103
    float3 c0_2 = cross(_S37, _S38);
    float3 _S39 = xf_2->r0_0.xyz;

#line 104
    float s_1;

#line 104
    if((dot(_S39, c0_2)) < 0.0f)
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
    (&nx_0)->c0_1 = float3(s_1)  * c0_2;
    (&nx_0)->c1_0 = float3(s_1)  * cross(_S38, _S39);
    (&nx_0)->c2_0 = float3(s_1)  * cross(_S39, _S37);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_1, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 67
float3 prevVertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_9)
{

#line 67
    uint _S40 = 3U * v_4;

#line 67
    return float3(kernelContext_9->prevPositions_0[_S40], kernelContext_9->prevPositions_0[_S40 + 1U], kernelContext_9->prevPositions_0[_S40 + 2U]);
}


#line 122
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_10)
{
    uint _S41 = instIdx_0 * 12U;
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
        uint o_3 = _S41 + 4U * row_0;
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
        uint _S42 = r_3;

#line 161
        float _S43 = pf_0(o_4, kernelContext_11);
        float _S44 = _S43 * pPrevWorld_0.x;

#line 162
        float _S45 = pf_0(o_4 + 1U, kernelContext_11);

#line 162
        float _S46 = _S44 + _S45 * pPrevWorld_0.y;

#line 162
        float _S47 = pf_0(o_4 + 2U, kernelContext_11);

#line 162
        float _S48 = _S46 + _S47 * pPrevWorld_0.z;

#line 162
        float _S49 = pf_0(o_4 + 3U, kernelContext_11);

#line 162
        pc_1[_S42] = _S48 + _S49;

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
    float _S50 = pf_0(13U, kernelContext_11);


    float v_5 = pc_1.y / - pc_1.z;
    float _S51 = pc_1.x / - pc_1.z / (aspect_2 * _S50);

#line 169
    float _S52 = pf_0(19U, kernelContext_11);

#line 169
    float ndcX_1 = _S51 - _S52;
    float _S53 = v_5 / _S50;

#line 170
    float _S54 = pf_0(20U, kernelContext_11);

    return float2(0.5f * (ndcX_1 + 1.0f) * w_3, 0.5f * (1.0f - (_S53 - _S54)) * h_4) - curPx_1;
}


#line 371
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S55 = n_1.z;

#line 373
    float s_2;

#line 373
    if(_S55 >= 0.0f)
    {

#line 373
        s_2 = 1.0f;

#line 373
    }
    else
    {

#line 373
        s_2 = -1.0f;

#line 373
    }
    float a_1 = -1.0f / (s_2 + _S55);
    float _S56 = n_1.x;

#line 375
    float _S57 = n_1.y;

#line 375
    float k_0 = _S56 * _S57 * a_1;
    *t_2 = float3(1.0f + s_2 * _S56 * _S56 * a_1, s_2 * k_0, - s_2 * _S56);
    *b_1 = float3(k_0, s_2 + _S57 * _S57 * a_1, - _S57);
    return;
}


#line 360
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 364
        return 1.0f;
    }

#line 365
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S58 = eta_0 * cost_0;

#line 366
    float rs_0 = (cosi_0 - _S58) / (cosi_0 + _S58);
    float _S59 = eta_0 * cosi_0;

#line 367
    float rp_0 = (_S59 - cost_0) / (_S59 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 227
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_12)
{

#line 227
    return (as_type<float>((kernelContext_12->lights_0[kernelContext_12->params_0[5U] * 16U + i_3])));
}


#line 394
float sheenAlbedo_0(float cosO_0, float r_4, KernelContext_0 thread* kernelContext_13)
{
    float x_1 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_4, 0.0f, 1.0f) * 15.0f;
    uint _S60 = min(uint(x_1), 14U);
    uint _S61 = min(uint(y_0), 14U);
    float fx_1 = x_1 - float(_S60);
    float fy_1 = y_0 - float(_S61);
    uint o_5 = 1024U + _S61 * 16U + _S60;

#line 402
    float _S62 = albedoAt_0(o_5, kernelContext_13);

#line 402
    float _S63 = albedoAt_0(o_5 + 1U, kernelContext_13);
    float a_2 = mix(_S62, _S63, fx_1);
    uint _S64 = o_5 + 16U;

#line 404
    float _S65 = albedoAt_0(_S64, kernelContext_13);

#line 404
    float _S66 = albedoAt_0(_S64 + 1U, kernelContext_13);
    return mix(a_2, mix(_S65, _S66, fx_1), fy_1);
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
    float3 _S67 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S67), 0.0f))  * _S67;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_1, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_1, float b2_2, float3 ng_0)
{

#line 20
    float3 _S68 = float3((1.0f - b1_1 - b2_2)) ;

#line 20
    float3 _S69 = float3(b1_1) ;

#line 20
    float3 _S70 = float3(b2_2) ;

#line 20
    float s_3;



    if((dot(_S68 * n0_0 + _S69 * n1_0 + _S70 * n2_0, ng_0)) < 0.0f)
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
    return p_2 + _S68 * terminatorLift_0(p_2 - p0_1, float3(s_3)  * n0_0) + _S69 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S70 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 228 "shaders/aerion/resolve_direct.slang"
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_14)
{

#line 228
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 16U + 5888U + 2U * inst_0];
}



float iesFactor_0(uint po_0, float3 d_2, KernelContext_0 thread* kernelContext_15)
{

    float _S71 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U])))));
    float _S72 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 239
    float ph_0;
    if((abs(_S71) + abs(_S72)) > 1.00000001168609742e-07f)
    {

#line 240
        ph_0 = degrees_0(atan2(_S72, _S71));

#line 240
    }
    else
    {

#line 240
        ph_0 = 0.0f;

#line 240
    }
    if(ph_0 < 0.0f)
    {

#line 241
        ph_0 = ph_0 + 360.0f;

#line 241
    }

    uint _S73 = min(uint(th_0), 179U);
    uint _S74 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S73);

    uint t_3 = po_0 + 9U;
    uint _S75 = t_3 + _S74 * 181U + _S73;
    uint _S76 = t_3 + (_S74 + 1U) * 181U + _S73;
    return mix(mix((as_type<float>((kernelContext_15->lights_0[_S75]))), (as_type<float>((kernelContext_15->lights_0[_S75 + 1U]))), ft_0), mix((as_type<float>((kernelContext_15->lights_0[_S76]))), (as_type<float>((kernelContext_15->lights_0[_S76 + 1U]))), ft_0), ph_0 - float(_S74));
}


#line 475
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_16)
{
    uint _S77 = instIdx_1 * 16U;

#line 477
    uint mi_0 = kernelContext_16->instances_0[_S77 + 2U] * 36U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 479
    bool _S78;
    if(tex_0 > 0U)
    {

#line 480
        _S78 = op_0 > 0.0f;

#line 480
    }
    else
    {

#line 480
        _S78 = false;

#line 480
    }

#line 480
    float op_1;

#line 480
    if(_S78)
    {
        uint tri_0 = kernelContext_16->instances_0[_S77 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S77];



        uint _S79 = 2U * (kernelContext_16->indices_0[tri_0] + vo_0);

#line 487
        float2 uv0_0 = float2(kernelContext_16->uvs_0[_S79], kernelContext_16->uvs_0[_S79 + 1U]);
        uint _S80 = 2U * (kernelContext_16->indices_0[tri_0 + 1U] + vo_0);
        uint _S81 = 2U * (kernelContext_16->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_16->uvs_0[_S80], kernelContext_16->uvs_0[_S80 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_16->uvs_0[_S81], kernelContext_16->uvs_0[_S81 + 1U]) - uv0_0);

#line 490
        op_1 = op_0 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 480
    }
    else
    {

#line 480
        op_1 = op_0;

#line 480
    }

#line 495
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


#line 498 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{

#line 498
    float _S82;

    if(kernelContext_17->params_0[9U] == 0U)
    {

        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_6;
        (&ray_0)->Direction_0 = d_3;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_17->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 510
            bool _S83 = ((&q_1)->next());

#line 510
            if(_S83)
            {
            }
            else
            {

#line 510
                break;
            }

#line 510
        }
        uint _S84 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 511
        if(_S84 == 1U)
        {

#line 511
            _S82 = 0.0f;

#line 511
        }
        else
        {

#line 511
            _S82 = 1.0f;

#line 511
        }

#line 511
        return _S82;
    }

#line 511
    uint layer_0 = 0U;

#line 511
    float3 _S85 = o_6;

#line 511
    _S82 = tmax_0;

#line 511
    float trans_0 = 1.0f;


    for(;;)
    {

#line 514
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 514
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S85;
        (&ray_1)->Direction_0 = d_3;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S82;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_17->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 523
            bool _S86 = ((&q_2)->next());

#line 523
            if(_S86)
            {
            }
            else
            {

#line 523
                break;
            }

#line 523
        }
        uint _S87 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 524
        if(_S87 != 1U)
        {

#line 525
            return trans_0;
        }

#line 526
        uint _S88 = ((&q_2)->get_committed_instance_id());

#line 526
        uint _S89 = ((&q_2)->get_committed_primitive_id());

#line 526
        float2 _S90 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 526
        float _S91 = opacityAt_0(_S88, _S89, _S90, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S91, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 529
            return 0.0f;
        }

#line 530
        float _S92 = ((&q_2)->get_committed_distance());

#line 530
        float adv_0 = _S92 + 9.9999997473787516e-05f;
        float3 _S93 = _S85 + d_3 * float3(adv_0) ;
        float _S94 = _S82 - adv_0;
        if(_S94 <= 0.0f)
        {

#line 534
            return trans_1;
        }

#line 514
        layer_0 = layer_0 + 1U;

#line 514
        _S85 = _S93;

#line 514
        _S82 = _S94;

#line 514
        trans_0 = trans_1;

#line 514
    }

#line 536
    return 0.0f;
}


#line 345
float DAniso_0(float3 h_5, float ax_0, float ay_0)
{
    float hx_0 = h_5.x / ax_0;
    float hy_0 = h_5.y / ay_0;
    float _S95 = h_5.z;

#line 349
    float d_4 = hx_0 * hx_0 + hy_0 * hy_0 + _S95 * _S95;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_4 * d_4);
}


#line 332
float G1Aniso_0(float3 v_6, float ax_1, float ay_1)
{
    float _S96 = max(abs(v_6.z), 9.9999997473787516e-06f);
    float _S97 = v_6.x;

#line 335
    float _S98 = v_6.y;

#line 335
    return 2.0f * _S96 / (_S96 + sqrt(ax_1 * ax_1 * _S97 * _S97 + ay_1 * ay_1 * _S98 * _S98 + _S96 * _S96));
}


#line 353
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 380
float ggxAlbedo_0(float cosO_1, float alpha_0, KernelContext_0 thread* kernelContext_18)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S99 = min(uint(x_2), 30U);
    uint _S100 = min(uint(y_1), 30U);
    float fx_2 = x_2 - float(_S99);
    float fy_2 = y_1 - float(_S100);
    uint o_7 = _S100 * 32U + _S99;

#line 388
    float _S101 = albedoAt_0(o_7, kernelContext_18);

#line 388
    float _S102 = albedoAt_0(o_7 + 1U, kernelContext_18);
    float a_3 = mix(_S101, _S102, fx_2);
    uint _S103 = o_7 + 32U;

#line 390
    float _S104 = albedoAt_0(_S103, kernelContext_18);

#line 390
    float _S105 = albedoAt_0(_S103 + 1U, kernelContext_18);
    return mix(a_3, mix(_S104, _S105, fx_2), fy_2);
}


#line 417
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


#line 442
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_19)
{
    if(kernelContext_19->params_0[10U] == 0U)
    {

#line 445
        return float3(1.0f) ;
    }

#line 445
    float _S106 = ggxAlbedo_0(cosO_2, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_19);

    float _S107 = max(_S106, 0.10000000149011612f);
    return float3(1.0f)  + s_4->albedo_0 * float3(((1.0f - _S107) / _S107)) ;
}


#line 408
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{
    float invA_0 = 1.0f / alpha_2;



    return (2.0f + invA_0) * pow(max(1.0f - hz_0 * hz_0, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 338
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_5 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 325
float G1_0(float cosT_0, float alpha_4)
{
    float a2_1 = alpha_4 * alpha_4;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 436
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 451
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_20)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S108 = max(dot(woL_0, hh_0), 0.0f);
    float _S109 = woL_0.z;

#line 455
    float _S110 = 4.0f * _S109;

#line 455
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S110;

#line 455
    float _S111 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 457
    float _S112 = s_5->metallic_0;

#line 457
    float3 _S113 = s_5->albedo_0;
    float3 _S114 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S108);

#line 458
    float3 _S115 = multiscatterFactor_0(s_5, _S109, kernelContext_20);
    float _S116 = 1.0f - _S112;

#line 459
    float _S117 = 1.0f - _S111;

#line 458
    (&l_1)->specular_0 = _S114 * _S115 * float3(core_0)  + float3((_S116 * (_S111 * fresnelDielectric_0(_S108, s_5->eta_1) + _S117 * fresnelDielectric_0(_S108, s_5->ior_0)) * core_0)) ;

    float _S118 = wiL_0.z;

#line 460
    (&l_1)->diffuse_0 = float3((_S116 * _S117 * (1.0f - s_5->fSel_0)))  * _S113 * float3((_S118 / 3.1415927410125732f)) ;

#line 460
    float _S119 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 461
        float3 _S120 = float3((1.0f - _S119)) ;

        (&l_1)->specular_0 = _S120 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S109, _S118, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S120;

#line 461
    }

#line 461
    float _S121 = s_5->coat_0;

#line 466
    if((s_5->coat_0) > 0.0f)
    {

#line 466
        float3 _S122 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S122 * (&l_1)->specular_0 + float3((_S121 * fresnelDielectric_0(_S108, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S109, s_5->coatAlpha_0) * G1_0(_S118, s_5->coatAlpha_0) / _S110))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S122;

#line 466
    }

#line 472
    return l_1;
}


#line 64
float lum_0(float3 c_1)
{

#line 64
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 539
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

#line 549
    bool _S123;

    if(any(isnan(u_3)))
    {

#line 551
        _S123 = true;

#line 551
    }
    else
    {

#line 551
        _S123 = any(isinf(u_3));

#line 551
    }

#line 551
    if(_S123)
    {

#line 551
        _S123 = true;

#line 551
    }
    else
    {

#line 551
        _S123 = any(isnan(s_7));

#line 551
    }

#line 551
    if(_S123)
    {

#line 551
        _S123 = true;

#line 551
    }
    else
    {

#line 551
        _S123 = any(isinf(s_7));

#line 551
    }

#line 551
    if(_S123)
    {

#line 552
        return;
    }

#line 553
    uint _S124 = min(slot_0, 3U);
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S124])->u_2 = (&(*slots_0)[_S124])->u_2 + u_3;
    (&(*slots_0)[_S124])->w_4 = (&(*slots_0)[_S124])->w_4 + w_5;
    (&(*slots_0)[_S124])->wr_0 = (&(*slots_0)[_S124])->wr_0 + w_5 * r_5;
    (&(*slots_0)[_S124])->s_6 = (&(*slots_0)[_S124])->s_6 + s_7;
    (&(*slots_0)[_S124])->wdWi_0 = (&(*slots_0)[_S124])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S124])->wdLit_0 = (&(*slots_0)[_S124])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 279
float ignNoise_0(float2 p_3)
{
    return fract(52.982917785644531f * fract(dot(p_3, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 stBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_1 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_1 * 5.5882377624511719f, f_1 * 1.6180340051651001f);
    float _S125 = float(dim_0);

    float n_3 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(ignNoise_0(fp_0 + float2(_S125 * 17.0f, _S125 * 31.0f)) + n_3 * 0.75487768650054932f), fract(ignNoise_0(fp_0 + float2(_S125 * 43.0f + 11.0f, _S125 * 23.0f + 7.0f)) + n_3 * 0.56984031200408936f));
}


#line 305
uint sampleAlias_0(float device* table_0, uint base_1, uint n_4, float u_4)
{
    float x_3 = u_4 * float(n_4);
    uint _S126 = min(uint(x_3), n_4 - 1U);

    uint _S127 = base_1 + 2U * _S126;

#line 310
    uint _S128;

#line 310
    if((x_3 - float(_S126)) < table_0[_S127])
    {

#line 310
        _S128 = _S126;

#line 310
    }
    else
    {

#line 310
        _S128 = (as_type<uint>((table_0[_S127 + 1U])));

#line 310
    }

#line 310
    return _S128;
}


#line 117
float3 transformPoint_0(uint base_2, float3 p_4, KernelContext_0 thread* kernelContext_21)
{

#line 117
    InstXform_0 _S129 = loadInstXform_0(base_2, kernelContext_21);

#line 117
    thread InstXform_0 _S130 = _S129;

#line 117
    float3 _S131 = xformPoint_0(&_S130, p_4);

    return _S131;
}


#line 137
float3 transformNormal_0(uint base_3, float3 n_5, KernelContext_0 thread* kernelContext_22)
{

#line 137
    InstXform_0 _S132 = loadInstXform_0(base_3, kernelContext_22);

#line 137
    thread InstXform_0 _S133 = _S132;

#line 137
    NormalXform_0 _S134 = makeNormalXform_0(&_S133);

#line 137
    thread NormalXform_0 _S135 = _S134;

#line 137
    float3 _S136 = xformNormal_0(&_S135, n_5);

    return _S136;
}


#line 296
float packRoughMetal_0(float rough_0, float metallic_1, bool active_0)
{
    if(!active_0)
    {

#line 299
        return -1.0f;
    }

    return float(uint(clamp(saturate(metallic_1) * 31.0f + 0.5f, 0.0f, 31.0f)) * 64U + uint(clamp(sqrt(saturate(rough_0)) * 63.0f + 0.5f, 0.0f, 63.0f)));
}


#line 576
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, KernelContext_0 thread* kernelContext_23)
{

#line 587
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

#line 604
    uint slot_1 = 0U;
    for(;;)
    {

#line 605
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 605
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 608
            slot_1 = slot_1 + 1U;

#line 605
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 609
        uint _S137 = slot_1;

#line 609
        float3 _S138 = (&(*slots_1)[_S137])->u_2;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S137])->u_2.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S138.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S138.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S137])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S137])->wr_0;

#line 614
        float3 _S139 = (&(*slots_1)[_S137])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S137])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S139.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S139.z;

#line 617
        float3 _S140 = (&(*slots_1)[_S137])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S137])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S140.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S140.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S137])->wdLit_0;

#line 605
        slot_1 = slot_1 + 1U;

#line 605
    }

#line 623
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(7)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 627
    bool isVolWater_0;

#line 627
    bool inWater_0;

#line 627
    bool hasSssVol_0;

#line 627
    bool hasTexturedRM_0;

#line 627
    bool inWater_1;

#line 627
    bool _S141;

#line 627
    bool _S142;

#line 627
    float3 directDiffuse_1;

#line 627
    float3 specular_2;

#line 627
    float3 wi_1;

#line 627
    float3 liRad_0;

#line 627
    float cWrap_0;

#line 627
    float visLit_1;

#line 627
    float visTotal_1;

#line 627
    float dist_0;

#line 627
    bool _S143;

#line 627
    float3 lSpec_0;

#line 627
    float3 lSpec_1;

#line 627
    float lcWrap_0;

#line 627
    float lLift_0;

#line 627
    thread KernelContext_0 kernelContext_24;

#line 627
    (&kernelContext_24)->params_0 = params_1;

#line 627
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 627
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 627
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 627
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 627
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 627
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 627
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 627
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 627
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 627
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 627
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 627
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 627
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 627
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 627
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 627
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 627
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 627
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 627
    (&kernelContext_24)->instances_0 = instances_1;

#line 627
    (&kernelContext_24)->indices_0 = indices_1;

#line 627
    (&kernelContext_24)->positions_0 = positions_1;

#line 627
    (&kernelContext_24)->materials_0 = materials_1;

#line 627
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 627
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 627
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 627
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 627
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 627
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 627
    (&kernelContext_24)->lights_0 = lights_1;

#line 627
    (&kernelContext_24)->scene_0 = scene_1;

#line 627
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 627
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_6 = params_1[1U];
    uint _S144 = tid_0.x;

#line 631
    bool writeLighting_0;

#line 631
    if(_S144 >= w_6)
    {

#line 631
        writeLighting_0 = true;

#line 631
    }
    else
    {

#line 631
        writeLighting_0 = (tid_0.y) >= h_6;

#line 631
    }

#line 631
    if(writeLighting_0)
    {

#line 632
        return;
    }
    uint _S145 = tid_0.y;

#line 634
    uint pixel_2 = _S145 * w_6 + _S144;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 637
        writeLighting_0 = !skipLighting_0;

#line 637
    }
    else
    {

#line 637
        writeLighting_0 = false;

#line 637
    }

#line 637
    if(writeLighting_0)
    {

#line 637
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 637
    }
    else
    {

#line 637
        writeLighting_0 = false;

#line 637
    }
    uint _S146 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S147 = max((&kernelContext_24)->params_0[49U], 1U);

#line 639
    float _S148 = pf_0(50U, &kernelContext_24);

#line 639
    float _S149 = pf_0(51U, &kernelContext_24);

#line 639
    float _S150 = pf_0(2U, &kernelContext_24);



    float aspect_3 = float(_S146) / float(_S147);
    bool _S151 = _S146 == w_6;

#line 644
    bool hasEnv_0;

#line 644
    if(_S151)
    {

#line 644
        hasEnv_0 = _S147 == h_6;

#line 644
    }
    else
    {

#line 644
        hasEnv_0 = false;

#line 644
    }

#line 644
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 645
        vbufCoord_0 = tid_0.xy;

#line 645
    }
    else
    {

#line 647
        uint _S152 = (_S144 * 2U + 1U) * _S146 / (2U * w_6);

#line 647
        uint _S153 = min(_S152, _S146 - 1U);
        uint _S154 = (_S145 * 2U + 1U) * _S147 / (2U * h_6);

#line 648
        vbufCoord_0 = uint2(_S153, min(_S154, _S147 - 1U));

#line 645
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S148, float(vbufCoord_0.y) + 0.5f - _S149);
    float2 pxUnjittered_0 = float2(float(_S144) + 0.5f, float(_S145) + 0.5f);

#line 650
    float _S155 = pf_0(24U, &kernelContext_24);

#line 650
    float _S156 = pf_0(28U, &kernelContext_24);

#line 650
    float _S157 = pf_0(32U, &kernelContext_24);
    float3 org_1 = float3(_S155, _S156, _S157);
    thread float3 camDir_1;

#line 652
    float3 _S158 = pixelRayDir_0(pxNativeRay_0, _S146, _S147, _S150, aspect_3, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 655
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 655
    }
    else
    {

#line 655
        hasEnv_0 = false;

#line 655
    }

#line 655
    float _S159 = pf_0(14U, &kernelContext_24);

#line 655
    float _S160 = pf_0(15U, &kernelContext_24);

#line 655
    float _S161 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S159, _S160, _S161);

    int3 _S162 = int3(int2(vbufCoord_0), int(0));

#line 658
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S162)).xy), uint(((_S162)).z)).xy);


    uint _S163 = vis_0.x;

#line 661
    float2 motion_0;

#line 661
    float3 bg_0;

#line 661
    if(_S163 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 663
            float2 _S164 = projectPrevDir_0(_S158, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 663
            motion_0 = _S164;

#line 663
        }
        else
        {

#line 663
            motion_0 = float2(0.0f) ;

#line 663
        }
        if(!skipLighting_0)
        {
            float3 _S165 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 668
                if(hasEnv_0)
                {

#line 668
                    float3 _S166 = envRadiance_0(_S158, &kernelContext_24);

#line 668
                    bg_0 = _S166;

#line 668
                }
                else
                {

#line 668
                    bg_0 = sky_0;

#line 668
                }

#line 667
            }
            else
            {

#line 667
                bg_0 = _S165;

#line 667
            }

            uint _S167 = 3U * pixel_2;

#line 669
            *((&kernelContext_24)->beautyOut_0+_S167) = bg_0.x;
            *((&kernelContext_24)->beautyOut_0+(_S167 + 1U)) = bg_0.y;
            *((&kernelContext_24)->beautyOut_0+(_S167 + 2U)) = bg_0.z;
            uint2 _S168 = tid_0.xy;

#line 672
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S168);
            float4 _S169 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 673
            (&kernelContext_24)->texIndirectOut_0.write(_S169,_S168);
            (&kernelContext_24)->texSpecOut_0.write(_S169,_S168);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S168);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 676
                writeLighting_0 = false;

#line 676
            }

#line 676
            if(writeLighting_0)
            {

#line 676
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 676
            }

#line 664
        }

#line 679
        uint2 _S170 = tid_0.xy;

#line 679
        (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S170);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S170);
        uint _S171 = 3U * pixel_2;

#line 681
        *((&kernelContext_24)->normalsOut_0+_S171) = 0.0f;
        uint _S172 = _S171 + 1U;

#line 682
        *((&kernelContext_24)->normalsOut_0+_S172) = 0.0f;
        uint _S173 = _S171 + 2U;

#line 683
        *((&kernelContext_24)->normalsOut_0+_S173) = 0.0f;
        uint _S174 = 4U * pixel_2;

#line 684
        *((&kernelContext_24)->albedoDepth_0+_S174) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S174 + 1U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S174 + 2U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S174 + 3U)) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        uint _S175 = 2U * pixel_2;

#line 691
        *((&kernelContext_24)->motionOut_0+_S175) = motion_0.x;
        *((&kernelContext_24)->motionOut_0+(_S175 + 1U)) = motion_0.y;
        if(needExtra_0)
        {
            *((&kernelContext_24)->uvSdfOut_0+_S171) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S172) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S173) = -1.0f;
            *((&kernelContext_24)->tangentOut_0+_S171) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S172) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S173) = 0.0f;

#line 693
        }

#line 702
        return;
    }

#line 708
    uint inst_1 = _S163 * 16U;
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * vis_0.y;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 36U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 716
    InstXform_0 _S176 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 716
    float3 _S177 = vertexPos_0(i0_0, &kernelContext_24);

#line 716
    thread InstXform_0 _S178 = _S176;

#line 716
    float3 _S179 = xformPoint_0(&_S178, _S177);

#line 716
    float3 _S180 = vertexPos_0(i1_0, &kernelContext_24);

#line 716
    thread InstXform_0 _S181 = _S176;

#line 716
    float3 _S182 = xformPoint_0(&_S181, _S180);

#line 716
    float3 _S183 = vertexPos_0(i2_0, &kernelContext_24);

#line 716
    thread InstXform_0 _S184 = _S176;

#line 716
    float3 _S185 = xformPoint_0(&_S184, _S183);

#line 722
    float3 e1_1 = _S182 - _S179;
    float3 e2_1 = _S185 - _S179;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S186 = intersectTriPlane_0(org_1, _S158, _S179, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 731
    float3 _S187 = float3(b0_0) ;

#line 731
    float3 _S188 = float3(b1_2) ;

#line 731
    float3 _S189 = float3(b2_3) ;

    float3 p_5 = _S187 * _S179 + _S188 * _S182 + _S189 * _S185;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    uint _S190 = mi_1 + 23U;
    uint _S191 = mi_1 + 34U;
    bool hasAnyTex_0 = (((((texBase_0 | texMR_0) | texEm_0) | texNm_0) | uint((&kernelContext_24)->materials_0[_S190])) | uint((&kernelContext_24)->materials_0[_S191])) != 0U;

#line 742
    bool needUv_0;
    if(hasAnyTex_0)
    {

#line 743
        needUv_0 = true;

#line 743
    }
    else
    {

#line 743
        needUv_0 = needExtra_0;

#line 743
    }

#line 743
    if(needUv_0)
    {

#line 743
        needUv_0 = true;

#line 743
    }
    else
    {

#line 743
        needUv_0 = (&kernelContext_24)->materials_0[mi_1 + 32U] > 9.9999997473787516e-05f;

#line 743
    }

    float2 _S192 = float2(0.0f) ;

#line 745
    float2 uv_1;

#line 745
    float2 d1_0;

#line 745
    float2 d2_0;

#line 745
    float2 dUVdx_0;

#line 745
    float2 dUVdy_0;

#line 751
    if(needUv_0)
    {
        uint _S193 = 2U * i0_0;

#line 753
        float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S193], (&kernelContext_24)->uvs_0[_S193 + 1U]);
        uint _S194 = 2U * i1_0;
        uint _S195 = 2U * i2_0;
        float2 d1_1 = float2((&kernelContext_24)->uvs_0[_S194], (&kernelContext_24)->uvs_0[_S194 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_24)->uvs_0[_S195], (&kernelContext_24)->uvs_0[_S195 + 1U]) - uv0_1;
        float2 uv_2 = uv0_1 + float2(b1_2)  * d1_1 + float2(b2_3)  * d2_1;
        if(hasAnyTex_0)
        {

            thread float3 camDirX_0;

#line 762
            float3 _S196 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S146, _S147, _S150, aspect_3, &camDirX_0, &kernelContext_24);

#line 762
            thread float3 camDirY_0;

#line 762
            float3 _S197 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S146, _S147, _S150, aspect_3, &camDirY_0, &kernelContext_24);


            thread float tX_0;
            thread float2 baryX_0;
            bool okX_0 = intersectTriPlane_0(org_1, _S196, _S179, e1_1, e2_1, &tX_0, &baryX_0);

#line 765
            thread float tY_0;
            thread float2 baryY_0;

            bool okY_0 = intersectTriPlane_0(org_1, _S197, _S179, e1_1, e2_1, &tY_0, &baryY_0);
            if(okX_0)
            {

#line 769
                uv_1 = uv0_1 + float2(baryX_0.x)  * d1_1 + float2(baryX_0.y)  * d2_1 - uv_2;

#line 769
            }
            else
            {

#line 769
                uv_1 = _S192;

#line 769
            }
            if(okY_0)
            {

#line 770
                d1_0 = uv0_1 + float2(baryY_0.x)  * d1_1 + float2(baryY_0.y)  * d2_1 - uv_2;

#line 770
            }
            else
            {

#line 770
                d1_0 = _S192;

#line 770
            }

            float lx_0 = length(uv_1);
            if(lx_0 > 0.5f)
            {

#line 773
                uv_1 = uv_1 * float2((0.5f / lx_0)) ;

#line 773
            }
            float ly_0 = length(d1_0);
            if(ly_0 > 0.5f)
            {

#line 775
                d1_0 = d1_0 * float2((0.5f / ly_0)) ;

#line 775
            }

#line 759
        }
        else
        {

#line 759
            uv_1 = _S192;

#line 759
            d1_0 = _S192;

#line 759
        }

#line 748
        float2 _S198 = uv_1;
        float2 _S199 = d1_0;

#line 749
        uv_1 = uv_2;

#line 749
        d1_0 = d1_1;

#line 749
        d2_0 = d2_1;

#line 749
        dUVdx_0 = _S198;

#line 749
        dUVdy_0 = _S199;

    }
    else
    {

#line 751
        uv_1 = _S192;

#line 751
        d1_0 = _S192;

#line 751
        d2_0 = _S192;

#line 751
        dUVdx_0 = _S192;

#line 751
        dUVdy_0 = _S192;

#line 751
    }

#line 781
    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S158)) <= 0.0f;
    if(outside_0)
    {

#line 783
        bg_0 = ng_1;

#line 783
    }
    else
    {

#line 783
        bg_0 = - ng_1;

#line 783
    }

#line 783
    float3 _S200 = vertexNormal_0(i0_0, &kernelContext_24);

#line 783
    float3 _S201 = vertexNormal_0(i1_0, &kernelContext_24);

#line 783
    float3 _S202 = vertexNormal_0(i2_0, &kernelContext_24);

#line 788
    float3 nsObj_0 = _S187 * _S200 + _S188 * _S201 + _S189 * _S202;
    float3 _S203 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 792
    float3 ns_0;

#line 792
    float3 wn0_0;

#line 792
    float3 wn1_0;

#line 792
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 793
        thread InstXform_0 _S204 = _S176;

#line 793
        NormalXform_0 _S205 = makeNormalXform_0(&_S204);

#line 793
        thread NormalXform_0 _S206 = _S205;

#line 793
        float3 _S207 = xformNormal_0(&_S206, _S200);

#line 793
        thread NormalXform_0 _S208 = _S205;

#line 793
        float3 _S209 = xformNormal_0(&_S208, _S201);

#line 793
        thread NormalXform_0 _S210 = _S205;

#line 793
        float3 _S211 = xformNormal_0(&_S210, _S202);

#line 799
        float3 ns_1 = normalize(_S187 * _S207 + _S188 * _S209 + _S189 * _S211);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 800
            ns_0 = - ns_1;

#line 800
        }
        else
        {

#line 800
            ns_0 = ns_1;

#line 800
        }

#line 800
        wn0_0 = _S207;

#line 800
        wn1_0 = _S209;

#line 800
        wn2_0 = _S211;

#line 793
    }
    else
    {

#line 793
        ns_0 = ng_1;

#line 793
        wn0_0 = _S203;

#line 793
        wn1_0 = _S203;

#line 793
        wn2_0 = _S203;

#line 793
    }

#line 793
    float3 n_6;

#line 803
    if(outside_0)
    {

#line 803
        n_6 = ns_0;

#line 803
    }
    else
    {

#line 803
        n_6 = - ns_0;

#line 803
    }

#line 808
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);
    float2 _S212 = float2(1.0f) ;
    float3 _S213 = float3(1.0f) ;

#line 810
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 811
        albedo_2 = albedo_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 811
    }
    else
    {

#line 811
        albedo_2 = albedo_1;

#line 811
    }

#line 817
    bool _S214 = texMR_0 > 0U;

#line 817
    float2 texRM_0;

#line 817
    if(_S214)
    {

#line 817
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 817
    }
    else
    {

#line 817
        texRM_0 = _S212;

#line 817
    }

#line 817
    float3 texEmission_0;

#line 823
    if(texEm_0 > 0U)
    {

#line 823
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 823
    }
    else
    {

#line 823
        texEmission_0 = _S213;

#line 823
    }

#line 823
    float3 gbufNormal_0;

#line 823
    float3 n_7;

#line 829
    if(texNm_0 > 0U)
    {
        float _S215 = d1_0.x;

#line 831
        float _S216 = d2_0.y;

#line 831
        float _S217 = d2_0.x;

#line 831
        float _S218 = d1_0.y;

#line 831
        float det_0 = _S215 * _S216 - _S217 * _S218;

#line 831
        float3 _S219 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S216)  - e2_1 * float3(_S218) ) / _S219;
        float3 dPdv_0 = (e2_1 * float3(_S215)  - e1_1 * float3(_S217) ) / _S219;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 835
            needUv_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 835
        }
        else
        {

#line 835
            needUv_0 = false;

#line 835
        }

#line 835
        if(needUv_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 839
                gbufNormal_0 = - bt_0;

#line 839
            }
            else
            {

#line 839
                gbufNormal_0 = bt_0;

#line 839
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S220 = mi_1 + 14U;

#line 844
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S220]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S220]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 845
                n_7 = ns_2;

#line 845
            }
            else
            {

#line 845
                n_7 = - ns_2;

#line 845
            }

#line 835
        }
        else
        {

#line 835
            n_7 = n_6;

#line 835
        }

#line 829
    }
    else
    {

#line 829
        n_7 = n_6;

#line 829
    }

#line 850
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];

#line 856
    bool _S221 = sss_0 > 0.0010000000474974513f;

#line 856
    float3 nSss_0;

#line 856
    float3 sssRadNorm_0;

#line 856
    float sssWrap_0;

#line 856
    float sssDiffMax_0;

#line 856
    if(_S221)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S213 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S222 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_0 * (0.18000000715255737f + _S222 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S223 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 866
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 866
        }
        else
        {

#line 866
            gbufNormal_0 = n_7;

#line 866
        }



        float _S224 = clamp(sss_0 * (0.2199999988079071f + 0.55000001192092896f * _S222), 0.0f, 0.55000001192092896f);
        if(_S222 > 9.9999997473787516e-06f)
        {

#line 871
            ns_0 = sssDiffLen_0 / float3(_S222) ;

#line 871
        }
        else
        {

#line 871
            ns_0 = _S213;

#line 871
        }

#line 871
        nSss_0 = _S223;

#line 871
        sssWrap_0 = _S224;

#line 871
        sssDiffMax_0 = _S222;

#line 871
        sssRadNorm_0 = ns_0;

#line 856
    }
    else
    {

#line 856
        gbufNormal_0 = n_7;

#line 856
        nSss_0 = n_7;

#line 856
        sssWrap_0 = 0.0f;

#line 856
        sssDiffMax_0 = 0.0f;

#line 856
        sssRadNorm_0 = _S213;

#line 856
    }

#line 873
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[_S190]);
    if(texOp_0 > 0U)
    {

#line 878
        needUv_0 = primOp_0 > 0.0f;

#line 878
    }
    else
    {

#line 878
        needUv_0 = false;

#line 878
    }

#line 878
    float primOp_1;

#line 878
    if(needUv_0)
    {

#line 878
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 878
    }
    else
    {

#line 878
        primOp_1 = primOp_0;

#line 878
    }

#line 884
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S158;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 888
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 888
    }

#line 893
    if(hasPrev_0)
    {

#line 893
        float3 _S225 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S226 = _S187 * _S225;

#line 895
        float3 _S227 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 895
        float3 _S228 = _S226 + _S188 * _S227;

#line 895
        float3 _S229 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 895
        float3 _S230 = prevTransformPoint_0(_S163, _S228 + _S189 * _S229, &kernelContext_24);

#line 895
        float2 _S231 = projectPrevPoint_0(_S230, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 895
        motion_0 = _S231;

#line 893
    }
    else
    {

#line 893
        motion_0 = _S192;

#line 893
    }

#line 893
    bool fullGbuf_0;

#line 903
    if(_S151)
    {

#line 903
        fullGbuf_0 = _S147 == h_6;

#line 903
    }
    else
    {

#line 903
        fullGbuf_0 = false;

#line 903
    }
    uint _S232 = 4U * pixel_2;

#line 904
    *((&kernelContext_24)->albedoDepth_0+_S232) = albedo_2.x;
    uint _S233 = _S232 + 1U;

#line 905
    *((&kernelContext_24)->albedoDepth_0+_S233) = albedo_2.y;
    uint _S234 = _S232 + 2U;

#line 906
    *((&kernelContext_24)->albedoDepth_0+_S234) = albedo_2.z;
    uint _S235 = _S232 + 3U;

#line 907
    *((&kernelContext_24)->albedoDepth_0+_S235) = depth_0;
    uint _S236 = 2U * pixel_2;

#line 908
    *((&kernelContext_24)->motionOut_0+_S236) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S236 + 1U)) = motion_0.y;
    uint2 _S237 = tid_0.xy;

#line 910
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S237);
    uint _S238 = _S163 + 1U;

#line 911
    uint _S239 = matIdx_0 + 1U;

#line 911
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S238, _S239, int(0), int(0)),_S237);

#line 911
    float3 directDiffuse_2;

#line 911
    float3 specular_3;

#line 911
    float eta_2;
    if(fullGbuf_0)
    {
        uint _S240 = 3U * pixel_2;

#line 914
        *((&kernelContext_24)->normalsOut_0+_S240) = gbufNormal_0.x;
        uint _S241 = _S240 + 1U;

#line 915
        float _S242 = gbufNormal_0.y;

#line 915
        *((&kernelContext_24)->normalsOut_0+_S241) = _S242;
        uint _S243 = _S240 + 2U;

#line 916
        *((&kernelContext_24)->normalsOut_0+_S243) = gbufNormal_0.z;
        *((&kernelContext_24)->objectIds_0+pixel_2) = _S238;
        *((&kernelContext_24)->materialIds_0+pixel_2) = _S239;
        *((&kernelContext_24)->coverage_0+pixel_2) = 1.0f;
        if(needExtra_0)
        {

            float s0_0 = (&kernelContext_24)->vfaceSdf_0[i0_0];
            float s1_0 = (&kernelContext_24)->vfaceSdf_0[i1_0];
            float s2_1 = (&kernelContext_24)->vfaceSdf_0[i2_0];
            if(s0_0 >= 0.0f)
            {

#line 926
                needUv_0 = s1_0 >= 0.0f;

#line 926
            }
            else
            {

#line 926
                needUv_0 = false;

#line 926
            }

#line 926
            if(needUv_0)
            {

#line 926
                needUv_0 = s2_1 >= 0.0f;

#line 926
            }
            else
            {

#line 926
                needUv_0 = false;

#line 926
            }

#line 926
            if(needUv_0)
            {

#line 926
                eta_2 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 926
            }
            else
            {

#line 926
                eta_2 = -1.0f;

#line 926
            }


            float _S244 = d1_0.x;

#line 929
            float _S245 = d2_0.x;

#line 929
            float detT_0 = _S244 * d2_0.y - d1_0.y * _S245;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 931
                directDiffuse_2 = (float3(_S244)  * e2_1 - float3(_S245)  * e1_1) / float3(detT_0) ;

#line 931
            }
            else
            {

#line 931
                directDiffuse_2 = _S203;

#line 931
            }

            float3 tCand_0 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S242)) < 0.89999997615814209f)
                {

#line 936
                    specular_3 = float3(0.0f, 1.0f, 0.0f);

#line 936
                }
                else
                {

#line 936
                    specular_3 = float3(1.0f, 0.0f, 0.0f);

#line 936
                }

#line 936
                directDiffuse_2 = specular_3 - gbufNormal_0 * float3(dot(specular_3, gbufNormal_0)) ;

#line 934
            }
            else
            {

#line 934
                directDiffuse_2 = tCand_0;

#line 934
            }

#line 939
            float3 strandTangent_0 = normalize(directDiffuse_2);

            *((&kernelContext_24)->uvSdfOut_0+_S240) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S241) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S243) = eta_2;
            *((&kernelContext_24)->tangentOut_0+_S240) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S241) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S243) = strandTangent_0.z;

#line 920
        }

#line 912
    }

#line 950
    if(skipLighting_0)
    {

#line 951
        return;
    }

    float3 emission_2 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_2 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_1 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S246 = max(rough_1 * rough_1, 0.0010000000474974513f);
    if(outside_0)
    {

#line 960
        eta_2 = ior_1;

#line 960
    }
    else
    {

#line 960
        eta_2 = 1.0f / ior_1;

#line 960
    }

    thread float3 T_0;

#line 962
    thread float3 B_0;
    float aniso_0 = clamp((&kernelContext_24)->materials_0[mi_1 + 32U], 0.0f, 1.0f);

#line 963
    float2 ldUVdx_0;

#line 963
    float alphaX_1;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        float _S247 = d2_0.y;

#line 968
        float _S248 = d1_0.y;

#line 968
        float detA_0 = d1_0.x * _S247 - d2_0.x * _S248;
        if((abs(detA_0)) > 9.99999968265522539e-21f)
        {

#line 969
            directDiffuse_2 = (e1_1 * float3(_S247)  - e2_1 * float3(_S248) ) / float3(detA_0) ;

#line 969
        }
        else
        {

#line 969
            directDiffuse_2 = _S203;

#line 969
        }
        float3 tgA_0 = directDiffuse_2 - n_7 * float3(dot(n_7, directDiffuse_2)) ;
        if((dot(tgA_0, tgA_0)) > 9.999999960041972e-13f)
        {
            float3 _S249 = normalize(tgA_0);

#line 973
            T_0 = _S249;
            B_0 = cross(n_7, _S249);

#line 971
        }
        else
        {

#line 978
            basis_0(n_7, &T_0, &B_0);

#line 971
        }

#line 980
        float anisoRot_0 = (&kernelContext_24)->materials_0[mi_1 + 33U];
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S250 = float2(cs_0, sn_0);
        uint texAniso_0 = uint((&kernelContext_24)->materials_0[_S191]);
        if(texAniso_0 > 0U)
        {


            float3 aTex_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texAniso_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;
            float2 mapDir_0 = aTex_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S251 = mapDir_1.x;

#line 995
                float _S252 = mapDir_1.y;

#line 995
                ldUVdx_0 = float2(cs_0 * _S251 - sn_0 * _S252, sn_0 * _S251 + cs_0 * _S252);

#line 992
            }
            else
            {

#line 992
                ldUVdx_0 = _S250;

#line 992
            }

#line 992
            alphaX_1 = clamp(aniso_0 * aTex_0.z, 0.0f, 1.0f);

#line 985
        }
        else
        {

#line 985
            ldUVdx_0 = _S250;

#line 985
            alphaX_1 = aniso_0;

#line 985
        }

#line 999
        float3 _S253 = normalize(float3(ldUVdx_0.x)  * T_0 + float3(ldUVdx_0.y)  * B_0);

#line 999
        T_0 = _S253;
        B_0 = cross(n_7, _S253);

#line 1000
        alphaX_1 = max(mix(_S246, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 966
    }
    else
    {

#line 1006
        basis_0(n_7, &T_0, &B_0);

#line 1006
        alphaX_1 = _S246;

#line 966
    }

#line 1008
    float _S254 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 1008
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S254);
    float fSel_1 = fresnelDielectric_0(_S254, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_2;
    (&surf_0)->alpha_1 = _S246;
    (&surf_0)->alphaX_0 = alphaX_1;
    (&surf_0)->alphaY_0 = _S246;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 1021
        primOp_1 = (&kernelContext_24)->materials_0[mi_1 + 15U];

#line 1021
    }
    else
    {

#line 1021
        primOp_1 = 0.0f;

#line 1021
    }

#line 1021
    (&surf_0)->coat_0 = primOp_1;
    uint _S255 = mi_1 + 16U;

#line 1022
    (&surf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S255] * (&kernelContext_24)->materials_0[_S255], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = primOp_1 * fresnelDielectric_0(_S254, 1.5f);
    if(outside_0)
    {

#line 1024
        ns_0 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);

#line 1024
    }
    else
    {

#line 1024
        ns_0 = _S203;

#line 1024
    }

#line 1024
    (&surf_0)->sheenColor_0 = ns_0;
    float _S256 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S257 = max((&kernelContext_24)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S257 * _S257;
    if(_S256 > 0.0f)
    {

#line 1028
        float _S258 = sheenAlbedo_0(_S254, _S257, &kernelContext_24);

#line 1028
        primOp_1 = _S256 * _S258;

#line 1028
    }
    else
    {

#line 1028
        primOp_1 = 0.0f;

#line 1028
    }

#line 1028
    (&surf_0)->sheenP_0 = primOp_1;

#line 1035
    thread array<SlotAccum_0, int(4)> slots_2;

#line 1035
    uint li_0;
    if(writeLightingCompiled_0)
    {

#line 1036
        li_0 = 0U;

        for(;;)
        {

#line 1038
            if(li_0 < 4U)
            {
            }
            else
            {

#line 1038
                break;
            }

#line 1038
            uint _S259 = li_0;

            (&slots_2[_S259])->u_2 = _S203;
            (&slots_2[_S259])->w_4 = 0.0f;
            (&slots_2[_S259])->wr_0 = 0.0f;
            (&slots_2[_S259])->s_6 = _S203;
            (&slots_2[_S259])->wdWi_0 = _S203;
            (&slots_2[_S259])->wdLit_0 = 0.0f;

#line 1038
            li_0 = li_0 + 1U;

#line 1038
        }

#line 1036
    }

#line 1050
    if(hasSmoothNormals_0)
    {

#line 1050
        ns_0 = shadingPointOffset_0(p_5, _S179, _S182, _S185, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 1050
    }
    else
    {

#line 1050
        ns_0 = p_5;

#line 1050
    }

#line 1050
    float3 _S260 = float3(9.9999997473787516e-05f) ;
    float3 _S261 = ns_0 + bg_0 * _S260;

#line 1051
    uint _S262 = recvMask_0(_S163, &kernelContext_24);



    uint _S263 = (&kernelContext_24)->params_0[5U];

#line 1055
    li_0 = 0U;

#line 1055
    directDiffuse_2 = _S203;

#line 1055
    specular_3 = _S203;

#line 1055
    float visTotal_2 = 0.0f;

#line 1055
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 1056
        if(li_0 < _S263)
        {
        }
        else
        {

#line 1056
            break;
        }
        uint o_9 = li_0 * 16U;
        uint kind_0 = (&kernelContext_24)->lights_0[o_9];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 1061
            needUv_0 = !writeLighting_0;

#line 1061
        }
        else
        {

#line 1061
            needUv_0 = false;

#line 1061
        }

#line 1061
        if(needUv_0)
        {

#line 1062
            li_0 = li_0 + 1U;

#line 1056
            continue;
        }

#line 1063
        if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S262) == 0U)
        {

#line 1064
            li_0 = li_0 + 1U;

#line 1056
            continue;
        }

#line 1066
        float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));



        if(kind_0 == 1U)
        {

#line 1071
            isVolWater_0 = true;

#line 1071
        }
        else
        {

#line 1071
            isVolWater_0 = virt_0;

#line 1071
        }

#line 1071
        if(isVolWater_0)
        {

#line 1071
            wi_1 = - normalize(vec_0);

#line 1071
            dist_0 = 1.00000001504746622e+30f;

#line 1071
            liRad_0 = col_0;

#line 1071
        }
        else
        {

#line 1079
            float3 toL_0 = vec_0 - p_5;
            float _S264 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S264);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S264) ;
            uint _S265 = o_9 + 15U;

#line 1084
            if((&kernelContext_24)->lights_0[_S265] != 0U)
            {

#line 1084
                float _S266 = iesFactor_0((&kernelContext_24)->lights_0[_S265] - 1U, - wi_2, &kernelContext_24);

#line 1084
                liRad_0 = liRad_1 * float3(_S266) ;

#line 1084
            }
            else
            {

#line 1084
                liRad_0 = liRad_1;

#line 1084
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 1089
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 1086
            }
            else
            {

#line 1086
                wi_1 = liRad_0;

#line 1086
            }

#line 1070
            float3 _S267 = wi_1;

#line 1070
            wi_1 = wi_2;

#line 1070
            dist_0 = dist_1;

#line 1070
            liRad_0 = _S267;
        }

#line 1093
        float c_2 = dot(n_7, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S221)
        {

#line 1095
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 1095
        }
        else
        {

#line 1095
            cWrap_0 = max(c_2, 0.0f);

#line 1095
        }
        if(_S221)
        {

#line 1096
            inWater_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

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

#line 1096
            hasSssVol_0 = outside_0;

#line 1096
        }
        else
        {

#line 1096
            hasSssVol_0 = false;

#line 1096
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S268 = c_2 > 0.0f;

#line 1098
        if(_S268)
        {

#line 1098
            hasTexturedRM_0 = true;

#line 1098
        }
        else
        {

#line 1098
            if(hasSssVol_0)
            {

#line 1098
                hasTexturedRM_0 = cWrap_0 > 0.0f;

#line 1098
            }
            else
            {

#line 1098
                hasTexturedRM_0 = false;

#line 1098
            }

#line 1098
        }

#line 1098
        if(hasTexturedRM_0)
        {

#line 1098
            float _S269 = shadowTransmittance_0(_S261, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


            thread Lobes_0 l_2;
            (&l_2)->diffuse_0 = _S203;
            (&l_2)->specular_0 = _S203;
            if(_S268)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 1106
                thread Surface_0 _S270 = surf_0;

#line 1106
                Lobes_0 _S271 = evalLobes_0(&_S270, woL_1, wiL_1, &kernelContext_24);
                l_2 = _S271;

#line 1104
            }

#line 1109
            if(hasSssVol_0)
            {

#line 1109
                inWater_1 = cWrap_0 > 0.0f;

#line 1109
            }
            else
            {

#line 1109
                inWater_1 = false;

#line 1109
            }

#line 1109
            if(inWater_1)
            {

                (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S213, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 1109
            }

#line 1114
            float3 cd_0 = (&l_2)->diffuse_0 * liRad_0;
            float3 cs_1 = (&l_2)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 1116
                float3 _S272 = float3(_S269) ;


                float3 specular_4 = specular_3 + cs_1 * _S272;

#line 1119
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S272;

#line 1119
                specular_2 = specular_4;

#line 1116
            }
            else
            {

#line 1116
                directDiffuse_1 = directDiffuse_2;

#line 1116
                specular_2 = specular_3;

#line 1116
            }

#line 1121
            if(writeLightingCompiled_0)
            {

#line 1121
                _S141 = writeLighting_0;

#line 1121
            }
            else
            {

#line 1121
                _S141 = false;

#line 1121
            }

#line 1121
            if(_S141)
            {

#line 1121
                _S142 = _S268;

#line 1121
            }
            else
            {

#line 1121
                _S142 = false;

#line 1121
            }

#line 1121
            if(_S142)
            {
                if(virt_0)
                {

#line 1123
                    visLit_1 = 0.0f;

#line 1123
                }
                else
                {

#line 1123
                    visLit_1 = lum_0(cd_0 + cs_1);

#line 1123
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S269 * visLit_1;

#line 1125
                float3 _S273 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S273, cs_1 / _S273, wi_1, _S269, _S269 * c_2);

#line 1126
                visTotal_1 = visTotal_3;

#line 1126
                visLit_1 = visLit_3;

#line 1121
            }
            else
            {

#line 1121
                visTotal_1 = visTotal_2;

#line 1121
                visLit_1 = visLit_2;

#line 1121
            }

#line 1098
        }
        else
        {

#line 1098
            directDiffuse_1 = directDiffuse_2;

#line 1098
            specular_2 = specular_3;

#line 1098
            visTotal_1 = visTotal_2;

#line 1098
            visLit_1 = visLit_2;

#line 1098
        }

#line 1098
        directDiffuse_2 = directDiffuse_1;

#line 1098
        specular_3 = specular_2;

#line 1098
        visTotal_2 = visTotal_1;

#line 1098
        visLit_2 = visLit_1;

#line 1056
        li_0 = li_0 + 1U;

#line 1056
    }

#line 1132
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 1132
    float3 curOrg_0;

#line 1132
    float3 waterBodyColor_0;

#line 1132
    float visRatio_0;

#line 1132
    uint layer_1;

#line 1132
    uint sli_0;
    if(emitterCount_0 > 0U)
    {

        if(emitterCount_0 <= 8U)
        {

#line 1136
            needUv_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

#line 1136
        }
        else
        {

#line 1136
            needUv_0 = false;

#line 1136
        }

#line 1136
        if(needUv_0)
        {

            uint _S274 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1139
            uint _S275 = max(_S274, 1U);
            float _S276 = 1.0f / float(_S275);

#line 1140
            layer_1 = 0U;
            for(;;)
            {

#line 1141
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1141
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S262) == 0U)
                {

#line 1145
                    layer_1 = layer_1 + 1U;

#line 1141
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S277 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S278 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S279 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1151
                sli_0 = 0U;

#line 1151
                directDiffuse_1 = directDiffuse_2;

#line 1151
                specular_2 = specular_3;

#line 1151
                cWrap_0 = visTotal_2;

#line 1151
                visLit_1 = visLit_2;

                for(;;)
                {

#line 1153
                    if(sli_0 < _S275)
                    {
                    }
                    else
                    {

#line 1153
                        break;
                    }
                    float2 bn_0 = stBlueNoise2_0(_S237, (&kernelContext_24)->params_0[4U], layer_1 * 8U + sli_0);

                    float u2_0 = bn_0.y;
                    float su_0 = sqrt(bn_0.x);

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_5;
                    float _S280 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S280);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_7, wi_3);
                    float cosl_0 = abs(dot(_S279, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 1166
                        needUv_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1166
                    }
                    else
                    {

#line 1166
                        needUv_0 = false;

#line 1166
                    }

#line 1166
                    if(needUv_0)
                    {

#line 1166
                        float _S281 = shadowTransmittance_0(_S261, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 1169
                        thread Surface_0 _S282 = surf_0;

#line 1169
                        Lobes_0 _S283 = evalLobes_0(&_S282, woL_1, wiL_2, &kernelContext_24);

#line 1169
                        float3 _S284 = float3((_S278 * cosl_0 / _S280 * _S276)) ;


                        float3 cd_1 = _S283.diffuse_0 * _S277 * _S284;
                        float3 cs_2 = _S283.specular_0 * _S277 * _S284;
                        if(_S281 > 0.0f)
                        {

#line 1174
                            float3 _S285 = float3(_S281) ;


                            float3 specular_5 = specular_2 + cs_2 * _S285;

#line 1177
                            curOrg_0 = directDiffuse_1 + cd_1 * _S285;

#line 1177
                            waterBodyColor_0 = specular_5;

#line 1174
                        }
                        else
                        {

#line 1174
                            curOrg_0 = directDiffuse_1;

#line 1174
                            waterBodyColor_0 = specular_2;

#line 1174
                        }

#line 1179
                        if(writeLightingCompiled_0)
                        {

#line 1179
                            isVolWater_0 = writeLighting_0;

#line 1179
                        }
                        else
                        {

#line 1179
                            isVolWater_0 = false;

#line 1179
                        }

#line 1179
                        if(isVolWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_2);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S281 * vv_0;

#line 1183
                            float3 _S286 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S286, cs_2 / _S286, wi_3, _S281, _S281 * cosi_1);

#line 1184
                            visTotal_1 = visTotal_4;

#line 1184
                            visRatio_0 = visLit_4;

#line 1179
                        }
                        else
                        {

#line 1179
                            visTotal_1 = cWrap_0;

#line 1179
                            visRatio_0 = visLit_1;

#line 1179
                        }

#line 1179
                        directDiffuse_1 = curOrg_0;

#line 1179
                        specular_2 = waterBodyColor_0;

#line 1179
                        cWrap_0 = visTotal_1;

#line 1179
                        visLit_1 = visRatio_0;

#line 1166
                    }

#line 1153
                    sli_0 = sli_0 + 1U;

#line 1153
                }

#line 1153
                directDiffuse_2 = directDiffuse_1;

#line 1153
                specular_3 = specular_2;

#line 1153
                visTotal_2 = cWrap_0;

#line 1153
                visLit_2 = visLit_1;

#line 1141
                layer_1 = layer_1 + 1U;

#line 1141
            }

#line 1136
        }
        else
        {

#line 1193
            uint _S287 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S288 = 1.0f / float(_S287);

#line 1194
            layer_1 = 0U;
            for(;;)
            {

#line 1195
                if(layer_1 < _S287)
                {
                }
                else
                {

#line 1195
                    break;
                }
                uint _S289 = layer_1 * 2U;
                float2 bn1_0 = stBlueNoise2_0(_S237, (&kernelContext_24)->params_0[4U], _S289 + 1U);

                float u1_0 = bn1_0.x;
                float u2_1 = bn1_0.y;

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, stBlueNoise2_0(_S237, (&kernelContext_24)->params_0[4U], _S289).x) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S262) == 0U)
                {

#line 1205
                    layer_1 = layer_1 + 1U;

#line 1195
                    continue;
                }

#line 1206
                float3 a_5 = float3((&kernelContext_24)->emitters_0[e_1], (&kernelContext_24)->emitters_0[e_1 + 1U], (&kernelContext_24)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_24)->emitters_0[e_1 + 3U], (&kernelContext_24)->emitters_0[e_1 + 4U], (&kernelContext_24)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_24)->emitters_0[e_1 + 6U], (&kernelContext_24)->emitters_0[e_1 + 7U], (&kernelContext_24)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_24)->emitters_0[e_1 + 9U], (&kernelContext_24)->emitters_0[e_1 + 10U], (&kernelContext_24)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_24)->emitters_0[e_1 + 12U];
                float _S290 = max((&kernelContext_24)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_5;
                float _S291 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S291);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_7, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 1221
                    needUv_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1221
                }
                else
                {

#line 1221
                    needUv_0 = false;

#line 1221
                }

#line 1221
                if(needUv_0)
                {

#line 1221
                    float _S292 = shadowTransmittance_0(_S261, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 1224
                    thread Surface_0 _S293 = surf_0;

#line 1224
                    Lobes_0 _S294 = evalLobes_0(&_S293, woL_1, wiL_3, &kernelContext_24);

#line 1224
                    float3 _S295 = float3((area_0 * cosl_1 / (_S291 * _S290) * _S288)) ;


                    float3 cd_2 = _S294.diffuse_0 * le_0 * _S295;
                    float3 cs_3 = _S294.specular_0 * le_0 * _S295;
                    if(_S292 > 0.0f)
                    {

#line 1229
                        float3 _S296 = float3(_S292) ;


                        float3 specular_6 = specular_3 + cs_3 * _S296;

#line 1232
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S296;

#line 1232
                        specular_2 = specular_6;

#line 1229
                    }
                    else
                    {

#line 1229
                        directDiffuse_1 = directDiffuse_2;

#line 1229
                        specular_2 = specular_3;

#line 1229
                    }

#line 1234
                    if(writeLightingCompiled_0)
                    {

#line 1234
                        isVolWater_0 = writeLighting_0;

#line 1234
                    }
                    else
                    {

#line 1234
                        isVolWater_0 = false;

#line 1234
                    }

#line 1234
                    if(isVolWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S292 * vv_1;

#line 1238
                        float3 _S297 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S297, cs_3 / _S297, wi_4, _S292, _S292 * cosi_2);

#line 1239
                        cWrap_0 = visTotal_5;

#line 1239
                        visLit_1 = visLit_5;

#line 1234
                    }
                    else
                    {

#line 1234
                        cWrap_0 = visTotal_2;

#line 1234
                        visLit_1 = visLit_2;

#line 1234
                    }

#line 1221
                }
                else
                {

#line 1221
                    directDiffuse_1 = directDiffuse_2;

#line 1221
                    specular_2 = specular_3;

#line 1221
                    cWrap_0 = visTotal_2;

#line 1221
                    visLit_1 = visLit_2;

#line 1221
                }

#line 1221
                directDiffuse_2 = directDiffuse_1;

#line 1221
                specular_3 = specular_2;

#line 1221
                visTotal_2 = cWrap_0;

#line 1221
                visLit_2 = visLit_1;

#line 1195
                layer_1 = layer_1 + 1U;

#line 1195
            }

#line 1136
        }

#line 1133
    }

#line 1133
    float _S298 = pf_0(46U, &kernelContext_24);

#line 1248
    bool _S299 = _S298 > 0.0f;

#line 1248
    if(_S299)
    {

#line 1248
        if(hasEnv_0)
        {

#line 1248
            needUv_0 = true;

#line 1248
        }
        else
        {

#line 1248
            needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1248
        }

#line 1248
    }
    else
    {

#line 1248
        needUv_0 = false;

#line 1248
    }

#line 1248
    if(needUv_0)
    {

        if(hasEnv_0)
        {

#line 1251
            float3 _S300 = envRadiance_0(n_7, &kernelContext_24);

#line 1251
            float3 _S301 = float3(0.5f)  * _S300;

#line 1251
            float3 _S302 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1251
            float3 _S303 = float3(0.25f) ;

#line 1251
            float3 _S304 = _S301 + _S303 * _S302;

#line 1251
            float3 _S305 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1251
            directDiffuse_1 = _S304 + _S303 * _S305;

#line 1251
        }
        else
        {

#line 1251
            directDiffuse_1 = sky_0;

#line 1251
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1254
            float3 _S306 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1254
            specular_2 = _S306;

#line 1254
        }
        else
        {

#line 1254
            specular_2 = sky_0;

#line 1254
        }

#line 1254
        float3 _S307 = float3(_S298) ;

#line 1259
        float3 specular_7 = specular_3 + _S307 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_2) ), _S254) * float3((1.0f - rough_1 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S203, _S213) * specular_2;

#line 1259
        directDiffuse_1 = _S307 * float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1259
        specular_3 = specular_7;

#line 1248
    }
    else
    {

#line 1248
        directDiffuse_1 = _S203;

#line 1248
    }

#line 1248
    float3 emission_3;

#line 1268
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1270
            isVolWater_0 = outside_0;

#line 1270
        }
        else
        {

#line 1270
            isVolWater_0 = false;

#line 1270
        }


        if(_S298 <= 0.0f)
        {

#line 1273
            needUv_0 = !isVolWater_0;

#line 1273
        }
        else
        {

#line 1273
            needUv_0 = false;

#line 1273
        }

#line 1273
        if(needUv_0)
        {

#line 1273
            if(hasEnv_0)
            {

#line 1273
                needUv_0 = true;

#line 1273
            }
            else
            {

#line 1273
                needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1273
            }

#line 1273
        }
        else
        {

#line 1273
            needUv_0 = false;

#line 1273
        }

#line 1273
        if(needUv_0)
        {

            if(hasEnv_0)
            {

#line 1276
                float3 _S308 = envRadiance_0(n_7, &kernelContext_24);

#line 1276
                float3 _S309 = float3(0.5f)  * _S308;

#line 1276
                float3 _S310 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1276
                float3 _S311 = float3(0.25f) ;

#line 1276
                float3 _S312 = _S309 + _S311 * _S310;

#line 1276
                float3 _S313 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1276
                specular_2 = _S312 + _S311 * _S313;

#line 1276
            }
            else
            {

#line 1276
                specular_2 = sky_0;

#line 1276
            }

#line 1276
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1273
        }

#line 1273
        float3 _S314 = float3(primOp_2) ;

#line 1281
        float3 directDiffuse_3 = directDiffuse_2 * _S314;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S314;
        float3 specular_8 = specular_3 * _S314;
        float3 emission_4 = emission_2 * _S314;
        float3 _S315 = float3((1.0f - primOp_2)) ;
        float3 _S316 = p_5 + _S158 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S317 = hitT_0;



        if(isVolWater_0)
        {

#line 1291
            sssWrap_0 = 1.0f;

#line 1291
        }
        else
        {

#line 1291
            sssWrap_0 = 0.0f;

#line 1291
        }

#line 1291
        float3 _S318 = float3(0.34000000357627869f) ;

#line 1291
        float3 _S319 = float3(0.05000000074505806f) ;

        float3 _S320 = ((_S213 - volAbs_0) * _S318 + _S319) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1295
            layer_1 = 0U;

            for(;;)
            {

#line 1297
                if(layer_1 < _S263)
                {
                }
                else
                {

#line 1297
                    specular_2 = _S203;

#line 1297
                    break;
                }
                uint so_0 = layer_1 * 16U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S321 = sWi_0.y;

#line 1303
                    if(_S321 > 0.0f)
                    {

#line 1303
                        float _S322 = shadowTransmittance_0(p_5 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1303
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S321 * _S322)) , _S203, float3(0.2800000011920929f) );

#line 1303
                    }
                    else
                    {

#line 1303
                        specular_2 = _S203;

#line 1303
                    }

#line 1309
                    break;
                }

#line 1297
                layer_1 = layer_1 + 1U;

#line 1297
            }

#line 1295
        }
        else
        {

#line 1295
            specular_2 = _S203;

#line 1295
        }

#line 1313
        if(hasEnv_0)
        {

#line 1313
            float3 _S323 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1313
            bg_0 = _S323;

#line 1313
        }
        else
        {

#line 1313
            bg_0 = sky_0;

#line 1313
        }

#line 1313
        float3 _S324 = float3(0.045000001788139343f) ;

#line 1313
        float3 _S325 = volAbs_0 * (_S324 * bg_0 + specular_2);
        thread float3 lCamDirX_0;

#line 1314
        float3 _S326 = pixelRayDir_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S146, _S147, _S150, aspect_3, &lCamDirX_0, &kernelContext_24);

#line 1314
        thread float3 lCamDirY_0;

#line 1314
        float3 _S327 = pixelRayDir_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S146, _S147, _S150, aspect_3, &lCamDirY_0, &kernelContext_24);

#line 1314
        curOrg_0 = _S316;

#line 1314
        inWater_0 = isVolWater_0;

#line 1314
        waterBodyColor_0 = _S325;

#line 1314
        hasSssVol_0 = isVolWater_0;

#line 1314
        float3 waterSigmaA_0 = _S320;

#line 1314
        cWrap_0 = sssWrap_0;

#line 1314
        visLit_1 = rough_1;

#line 1314
        visTotal_1 = metallic_2;

#line 1314
        hasTexturedRM_0 = _S214;

#line 1314
        layer_1 = 0U;

#line 1314
        float3 remain_0 = _S315;

#line 1314
        directDiffuse_1 = indirectDiffuse_1;

#line 1314
        emission_3 = emission_4;

#line 1314
        visRatio_0 = _S317;

#line 1314
        directDiffuse_2 = directDiffuse_3;

#line 1314
        specular_3 = specular_8;



        for(;;)
        {

#line 1318
            if(layer_1 < 4U)
            {

#line 1318
                needUv_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1318
            }
            else
            {

#line 1318
                needUv_0 = false;

#line 1318
            }

#line 1318
            if(needUv_0)
            {
            }
            else
            {

#line 1318
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S158;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_24)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1327
                bool _S328 = ((&cq_0)->next());

#line 1327
                if(_S328)
                {
                }
                else
                {

#line 1327
                    break;
                }

#line 1327
            }
            uint _S329 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1328
            if(_S329 != 1U)
            {
                if(inWater_0)
                {

#line 1330
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1330
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1337
                            float3 _S330 = envRadiance_0(_S158, &kernelContext_24);

#line 1337
                            bg_0 = _S330;

#line 1337
                        }
                        else
                        {

#line 1337
                            bg_0 = sky_0;

#line 1337
                        }

#line 1337
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1335
                    }

#line 1330
                }

#line 1339
                if(!hasSssVol_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S237);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S237);

#line 1342
                    cWrap_0 = 0.0f;

#line 1339
                }

#line 1345
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visRatio_0 + stepT_0;

#line 1352
            float3 _S331 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S158 * _S331;
            float3 _S332 = lP_0 + _S158 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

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

            uint _S333 = 2U * li0_0;

#line 1368
            float2 luv0_0 = float2((&kernelContext_24)->uvs_0[_S333], (&kernelContext_24)->uvs_0[_S333 + 1U]);
            uint _S334 = 2U * li1_0;
            uint _S335 = 2U * li2_0;
            float2 ld1_0 = float2((&kernelContext_24)->uvs_0[_S334], (&kernelContext_24)->uvs_0[_S334 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_24)->uvs_0[_S335], (&kernelContext_24)->uvs_0[_S335 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_24)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1377
                isVolWater_0 = opL_0 > 0.0f;

#line 1377
            }
            else
            {

#line 1377
                isVolWater_0 = false;

#line 1377
            }

#line 1377
            float opL_1;

#line 1377
            if(isVolWater_0)
            {

#line 1377
                opL_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1377
            }
            else
            {

#line 1377
                opL_1 = opL_0;

#line 1377
            }

#line 1383
            float opL_2 = clamp(opL_1, 0.0f, 1.0f);
            if(opL_2 < 0.004999999888241291f)
            {

#line 1318
                uint _S336 = layer_1 + 1U;

#line 1318
                curOrg_0 = _S332;

#line 1318
                layer_1 = _S336;

#line 1318
                visRatio_0 = curT_0;

#line 1318
                continue;
            }

#line 1318
            float3 remain_1;

#line 1318
            float3 indirectDiffuse_2;

#line 1387
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S331);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S213 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1392
                inWater_1 = false;

#line 1392
                remain_1 = remain_2;

#line 1392
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1387
            }
            else
            {

#line 1387
                inWater_1 = inWater_0;

#line 1387
                remain_1 = remain_0;

#line 1387
                indirectDiffuse_2 = directDiffuse_1;

#line 1387
            }

#line 1396
            uint _S337 = lInst_0 + 4U;

#line 1396
            float3 _S338 = vertexPos_0(li0_0, &kernelContext_24);

#line 1396
            float3 _S339 = transformPoint_0(_S337, _S338, &kernelContext_24);

#line 1396
            float3 _S340 = vertexPos_0(li1_0, &kernelContext_24);

#line 1396
            float3 _S341 = transformPoint_0(_S337, _S340, &kernelContext_24);

#line 1396
            float3 _S342 = vertexPos_0(li2_0, &kernelContext_24);

#line 1396
            float3 _S343 = transformPoint_0(_S337, _S342, &kernelContext_24);


            float3 le1_0 = _S341 - _S339;
            float3 le2_0 = _S343 - _S339;

            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1405
            float2 ldUVdy_0;

#line 1405
            float2 lTexRM_0;


            if((((lTexBase_0 | lTexMR_0) | lTexEm_0) | lTexNm_0) != 0U)
            {
                thread float ltX_0;
                thread float2 lbX_0;
                bool lokX_0 = intersectTriPlane_0(org_1, _S326, _S339, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1410
                thread float ltY_0;
                thread float2 lbY_0;

                bool lokY_0 = intersectTriPlane_0(org_1, _S327, _S339, le1_0, le2_0, &ltY_0, &lbY_0);
                if(lokX_0)
                {

#line 1414
                    ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1414
                }
                else
                {

#line 1414
                    ldUVdx_0 = _S192;

#line 1414
                }
                if(lokY_0)
                {

#line 1415
                    ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1415
                }
                else
                {

#line 1415
                    ldUVdy_0 = _S192;

#line 1415
                }
                float llx_0 = length(ldUVdx_0);
                if(llx_0 > 0.5f)
                {

#line 1417
                    lTexRM_0 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1417
                }
                else
                {

#line 1417
                    lTexRM_0 = ldUVdx_0;

#line 1417
                }
                float lly_0 = length(ldUVdy_0);

#line 1418
                float2 ldUVdy_1;
                if(lly_0 > 0.5f)
                {

#line 1419
                    ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1419
                }
                else
                {

#line 1419
                    ldUVdy_1 = ldUVdy_0;

#line 1419
                }

#line 1419
                ldUVdx_0 = lTexRM_0;

#line 1419
                ldUVdy_0 = ldUVdy_1;

#line 1408
            }
            else
            {

#line 1408
                ldUVdx_0 = _S192;

#line 1408
                ldUVdy_0 = _S192;

#line 1408
            }

#line 1422
            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S158)) <= 0.0f;

#line 1423
            float3 lNout_0;
            if(lOut_0)
            {

#line 1424
                lNout_0 = lNg_0;

#line 1424
            }
            else
            {

#line 1424
                lNout_0 = - lNg_0;

#line 1424
            }

#line 1424
            float3 _S344 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S345 = float3(lb0_0)  * _S344;

#line 1426
            float3 _S346 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1426
            float3 _S347 = _S345 + float3(lb1_0)  * _S346;

#line 1426
            float3 _S348 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1426
            float3 lNsObj_0 = _S347 + float3(lb2_0)  * _S348;

#line 1426
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1427
                float3 _S349 = transformNormal_0(_S337, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S349);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1430
                    lNs_0 = - lNs_1;

#line 1430
                }
                else
                {

#line 1430
                    lNs_0 = lNs_1;

#line 1430
                }

#line 1427
            }
            else
            {

#line 1427
                lNs_0 = lNg_0;

#line 1427
            }

#line 1427
            float3 lN_0;

#line 1433
            if(lOut_0)
            {

#line 1433
                lN_0 = lNs_0;

#line 1433
            }
            else
            {

#line 1433
                lN_0 = - lNs_0;

#line 1433
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);

#line 1436
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1439
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1439
            }
            else
            {

#line 1439
                lAlb_1 = lAlb_0;

#line 1439
            }

            if(lTexMR_0 > 0U)
            {

#line 1441
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).yz;

#line 1441
            }
            else
            {

#line 1441
                lTexRM_0 = _S212;

#line 1441
            }

#line 1441
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1443
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1443
            }
            else
            {

#line 1443
                lTexEmCol_0 = _S213;

#line 1443
            }

#line 1443
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S350 = ld1_0.x;

#line 1447
                float _S351 = ld2_0.y;

#line 1447
                float _S352 = ld2_0.x;

#line 1447
                float _S353 = ld1_0.y;

#line 1447
                float detL_0 = _S350 * _S351 - _S352 * _S353;

#line 1447
                float3 _S354 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S351)  - le2_0 * float3(_S353) ) / _S354;
                float3 dPdvL_0 = (le2_0 * float3(_S350)  - le1_0 * float3(_S352) ) / _S354;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1451
                    _S141 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1451
                }
                else
                {

#line 1451
                    _S141 = false;

#line 1451
                }

#line 1451
                if(_S141)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1455
                        lN_1 = - btL_0;

#line 1455
                    }
                    else
                    {

#line 1455
                        lN_1 = btL_0;

#line 1455
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S355 = lMi_0 + 14U;

#line 1458
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S355]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S355]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1459
                        bg_0 = lNs_2;

#line 1459
                    }
                    else
                    {

#line 1459
                        bg_0 = - lNs_2;

#line 1459
                    }

#line 1459
                    lN_1 = bg_0;

#line 1451
                }
                else
                {

#line 1451
                    lN_1 = lN_0;

#line 1451
                }

#line 1445
            }
            else
            {

#line 1445
                lN_1 = lN_0;

#line 1445
            }

#line 1462
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S356 = lSss_0 > 0.0010000000474974513f;

#line 1466
            float3 lNsss_0;

#line 1466
            if(_S356)
            {

#line 1466
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1466
            }
            else
            {

#line 1466
                lNsss_0 = lN_1;

#line 1466
            }
            float _S357 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1471
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1472
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1472
            }
            else
            {

#line 1472
                lN_2 = lN_1;

#line 1472
            }


            thread float3 lT_0;

#line 1475
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S358 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1477
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S358);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];

#line 1481
            float lEta_0;
            if(lOut_0)
            {

#line 1482
                lEta_0 = lIor_0;

#line 1482
            }
            else
            {

#line 1482
                lEta_0 = 1.0f / lIor_0;

#line 1482
            }
            float lFSel_0 = fresnelDielectric_0(_S358, lEta_0);

            thread Surface_0 lSurf_0;
            (&lSurf_0)->albedo_0 = lAlb_1;
            (&lSurf_0)->metallic_0 = lMetal_0;
            float _S359 = max(lRough_0 * lRough_0, 0.0010000000474974513f);

#line 1488
            (&lSurf_0)->alpha_1 = _S359;
            (&lSurf_0)->alphaX_0 = _S359;
            (&lSurf_0)->alphaY_0 = _S359;
            (&lSurf_0)->transmission_0 = lTrans_0;
            (&lSurf_0)->ior_0 = lIor_0;
            (&lSurf_0)->eta_1 = lEta_0;
            (&lSurf_0)->fSel_0 = lFSel_0;
            if(lOut_0)
            {

#line 1495
                sssWrap_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1495
            }
            else
            {

#line 1495
                sssWrap_0 = 0.0f;

#line 1495
            }

#line 1495
            (&lSurf_0)->coat_0 = sssWrap_0;
            uint _S360 = lMi_0 + 16U;

#line 1496
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S360] * (&kernelContext_24)->materials_0[_S360], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = sssWrap_0 * fresnelDielectric_0(_S358, 1.5f);
            if(lOut_0)
            {

#line 1498
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1498
            }
            else
            {

#line 1498
                bg_0 = _S203;

#line 1498
            }

#line 1498
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S361 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S362 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S362 * _S362;
            if(_S361 > 0.0f)
            {

#line 1502
                float _S363 = sheenAlbedo_0(_S358, _S362, &kernelContext_24);

#line 1502
                sssDiffMax_0 = _S361 * _S363;

#line 1502
            }
            else
            {

#line 1502
                sssDiffMax_0 = 0.0f;

#line 1502
            }

#line 1502
            (&lSurf_0)->sheenP_0 = sssDiffMax_0;

#line 1507
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S364 = lP_0 + lNout_0 * _S260;

#line 1508
            uint _S365 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1508
            li_0 = 0U;

#line 1508
            float3 lDirect_0 = _S203;

#line 1508
            float3 lSpec_2 = _S203;


            for(;;)
            {

#line 1511
                if(li_0 < _S263)
                {
                }
                else
                {

#line 1511
                    break;
                }
                uint o_10 = li_0 * 16U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1515
                    _S141 = true;

#line 1515
                }
                else
                {

#line 1515
                    _S141 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S365) == 0U;

#line 1515
                }

#line 1515
                if(_S141)
                {

#line 1515
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1516
                    lSpec_2 = lSpec_0;

#line 1511
                    continue;
                }

#line 1517
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1522
                    wi_1 = - normalize(vec_1);

#line 1522
                    dist_0 = 1.00000001504746622e+30f;

#line 1522
                    liRad_0 = col_1;

#line 1522
                }
                else
                {

#line 1530
                    float3 toL_3 = vec_1 - lP_0;
                    float _S366 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S366);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S366) ;
                    uint _S367 = o_10 + 15U;

#line 1535
                    if((&kernelContext_24)->lights_0[_S367] != 0U)
                    {

#line 1535
                        float _S368 = iesFactor_0((&kernelContext_24)->lights_0[_S367] - 1U, - wi_5, &kernelContext_24);

#line 1535
                        wi_1 = liRad_2 * float3(_S368) ;

#line 1535
                    }
                    else
                    {

#line 1535
                        wi_1 = liRad_2;

#line 1535
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1540
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1537
                    }
                    else
                    {

#line 1537
                        liRad_0 = wi_1;

#line 1537
                    }

#line 1537
                    wi_1 = wi_5;

#line 1537
                    dist_0 = dist_4;

#line 1522
                }

#line 1544
                float c_3 = dot(lN_2, wi_1);
                if(_S356)
                {

#line 1545
                    float _S369 = 1.0f + _S357;

#line 1545
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S357) / (_S369 * _S369));

#line 1545
                }
                else
                {

#line 1545
                    lcWrap_0 = max(c_3, 0.0f);

#line 1545
                }
                bool _S370 = c_3 > 0.0f;

#line 1546
                if(_S370)
                {

#line 1546
                    _S142 = true;

#line 1546
                }
                else
                {

#line 1546
                    if(_S356)
                    {

#line 1546
                        _S142 = lcWrap_0 > 0.0f;

#line 1546
                    }
                    else
                    {

#line 1546
                        _S142 = false;

#line 1546
                    }

#line 1546
                }

#line 1546
                if(_S142)
                {

#line 1546
                    float _S371 = shadowTransmittance_0(_S364, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


                    if(_S356)
                    {

#line 1549
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1549
                    }
                    else
                    {

#line 1549
                        lLift_0 = 0.0f;

#line 1549
                    }

#line 1549
                    float dTr_0;
                    if(_S356)
                    {

#line 1550
                        dTr_0 = mix(_S371, max(_S371, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1550
                    }
                    else
                    {

#line 1550
                        dTr_0 = _S371;

#line 1550
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S203;
                    (&l_3)->specular_0 = _S203;
                    if(_S370)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1556
                        thread Surface_0 _S372 = lSurf_0;

#line 1556
                        Lobes_0 _S373 = evalLobes_0(&_S372, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S373;

#line 1554
                    }

#line 1559
                    if(_S356)
                    {

#line 1559
                        _S143 = lcWrap_0 > 0.0f;

#line 1559
                    }
                    else
                    {

#line 1559
                        _S143 = false;

#line 1559
                    }

#line 1559
                    if(_S143)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1559
                    }

#line 1565
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S371) ;

#line 1565
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1565
                    lSpec_1 = lSpec_3;

#line 1546
                }
                else
                {

#line 1546
                    lSpec_0 = lDirect_0;

#line 1546
                    lSpec_1 = lSpec_2;

#line 1546
                }

#line 1546
                lDirect_0 = lSpec_0;

#line 1546
                lSpec_0 = lSpec_1;

#line 1511
                li_0 = li_0 + 1U;

#line 1511
                lSpec_2 = lSpec_0;

#line 1511
            }

#line 1568
            if(_S299)
            {

#line 1568
                _S141 = true;

#line 1568
            }
            else
            {

#line 1568
                _S141 = hasSssVol_0;

#line 1568
            }

#line 1568
            if(_S141)
            {

#line 1568
                if(hasEnv_0)
                {

#line 1568
                    _S142 = true;

#line 1568
                }
                else
                {

#line 1568
                    _S142 = any(sky_0 > (float3(0.0f) ));

#line 1568
                }

#line 1568
            }
            else
            {

#line 1568
                _S142 = false;

#line 1568
            }

#line 1568
            if(_S142)
            {
                if(_S299)
                {

#line 1570
                    dist_0 = _S298;

#line 1570
                }
                else
                {

#line 1570
                    dist_0 = 0.75f;

#line 1570
                }

                if(hasEnv_0)
                {

#line 1572
                    float3 _S374 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1572
                    float3 _S375 = float3(0.5f)  * _S374;

#line 1572
                    float3 _S376 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1572
                    float3 _S377 = float3(0.25f) ;

#line 1572
                    float3 _S378 = _S375 + _S377 * _S376;

#line 1572
                    float3 _S379 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1572
                    wi_1 = _S378 + _S377 * _S379;

#line 1572
                }
                else
                {

#line 1572
                    wi_1 = sky_0;

#line 1572
                }

                if(hasEnv_0)
                {

#line 1574
                    float3 _S380 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1574
                    liRad_0 = _S380;

#line 1574
                }
                else
                {

#line 1574
                    liRad_0 = sky_0;

#line 1574
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S358) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S203, _S213);

                float3 _S381 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S299)
                {

#line 1579
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1579
                }
                else
                {

#line 1579
                    lSpec_0 = lSpec_2;

#line 1579
                }

#line 1579
                wi_1 = _S381;

#line 1568
            }
            else
            {

#line 1568
                wi_1 = _S203;

#line 1568
                lSpec_0 = lSpec_2;

#line 1568
            }

#line 1583
            float3 wL_0 = remain_1 * float3(opL_2) ;
            float3 directDiffuse_4 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_2)) ;

            if(!hasSssVol_0)
            {

#line 1590
                if(opL_2 >= 0.34999999403953552f)
                {

#line 1590
                    _S143 = true;

#line 1590
                }
                else
                {

#line 1590
                    _S143 = lVolDens_0 > 0.0f;

#line 1590
                }

#line 1590
            }
            else
            {

#line 1590
                _S143 = false;

#line 1590
            }

#line 1590
            bool promotedGuide_0;

#line 1590
            bool hasTexturedRM_1;

#line 1590
            if(_S143)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S356)
                {

#line 1593
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1593
                }
                else
                {

#line 1593
                    liRad_0 = lN_2;

#line 1593
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S314);
                *((&kernelContext_24)->albedoDepth_0+_S232) = compAlb_0.x;
                *((&kernelContext_24)->albedoDepth_0+_S233) = compAlb_0.y;
                *((&kernelContext_24)->albedoDepth_0+_S234) = compAlb_0.z;
                *((&kernelContext_24)->albedoDepth_0+_S235) = lDepth_0;
                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S237);
                uint _S382 = lInstIdx_0 + 1U;

#line 1600
                uint _S383 = lMatIdx_0 + 1U;

#line 1600
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S382, _S383, int(0), int(0)),_S237);
                if(fullGbuf_0)
                {
                    uint _S384 = 3U * pixel_2;

#line 1603
                    *((&kernelContext_24)->normalsOut_0+_S384) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S384 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S384 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S382;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S383;

#line 1601
                }

#line 1610
                if(lVolDens_0 > 0.0f)
                {

#line 1610
                    primOp_1 = lum_0(wL_0 / float3(max(opL_2, 0.0010000000474974513f)) );

#line 1610
                }
                else
                {

#line 1610
                    primOp_1 = lum_0(wL_0);

#line 1610
                }

#line 1610
                promotedGuide_0 = true;

#line 1610
                dist_0 = primOp_1;

#line 1610
                lcWrap_0 = lRough_0;

#line 1610
                lLift_0 = lMetal_0;

#line 1610
                hasTexturedRM_1 = true;

#line 1590
            }
            else
            {

#line 1590
                promotedGuide_0 = hasSssVol_0;

#line 1590
                dist_0 = cWrap_0;

#line 1590
                lcWrap_0 = visLit_1;

#line 1590
                lLift_0 = visTotal_1;

#line 1590
                hasTexturedRM_1 = hasTexturedRM_0;

#line 1590
            }

#line 1590
            bool _S385;

#line 1616
            if(lVolDens_0 > 0.0f)
            {

#line 1616
                _S385 = lOut_0;

#line 1616
            }
            else
            {

#line 1616
                _S385 = false;

#line 1616
            }

#line 1616
            bool _S386;

#line 1616
            if(_S385)
            {

#line 1616
                _S386 = opL_2 < 0.99500000476837158f;

#line 1616
            }
            else
            {

#line 1616
                _S386 = false;

#line 1616
            }

#line 1616
            bool inWater_2;

#line 1616
            if(_S386)
            {

                float3 _S387 = ((_S213 - lVolAbs_0) * _S318 + _S319) * float3(lVolDens_0) ;

#line 1619
                sli_0 = 0U;

                for(;;)
                {

#line 1621
                    if(sli_0 < _S263)
                    {
                    }
                    else
                    {

#line 1621
                        liRad_0 = _S203;

#line 1621
                        break;
                    }
                    uint so_1 = sli_0 * 16U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S388 = sWi_1.y;

#line 1627
                        if(_S388 > 0.0f)
                        {

#line 1627
                            float _S389 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1627
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S388 * _S389)) , _S203, float3(0.2800000011920929f) );

#line 1627
                        }
                        else
                        {

#line 1627
                            liRad_0 = _S203;

#line 1627
                        }

#line 1633
                        break;
                    }

#line 1621
                    sli_0 = sli_0 + 1U;

#line 1621
                }

#line 1636
                if(hasEnv_0)
                {

#line 1636
                    float3 _S390 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1636
                    ns_0 = _S390;

#line 1636
                }
                else
                {

#line 1636
                    ns_0 = sky_0;

#line 1636
                }

#line 1636
                float3 _S391 = lVolAbs_0 * (_S324 * ns_0 + liRad_0);

#line 1636
                inWater_2 = true;

#line 1636
                liRad_0 = _S391;

#line 1636
                lSpec_1 = _S387;

#line 1616
            }
            else
            {

#line 1616
                inWater_2 = inWater_1;

#line 1616
                liRad_0 = waterBodyColor_0;

#line 1616
                lSpec_1 = waterSigmaA_0;

#line 1616
            }

#line 1638
            if(opL_2 >= 0.99500000476837158f)
            {

#line 1638
                cWrap_0 = dist_0;

#line 1638
                visLit_1 = lcWrap_0;

#line 1638
                visTotal_1 = lLift_0;

#line 1638
                hasTexturedRM_0 = hasTexturedRM_1;

#line 1638
                directDiffuse_2 = directDiffuse_4;

#line 1638
                directDiffuse_1 = indirectDiffuse_4;

#line 1638
                specular_3 = specular_9;

#line 1638
                emission_3 = emission_5;
                break;
            }

#line 1639
            inWater_0 = inWater_2;

#line 1639
            waterBodyColor_0 = liRad_0;

#line 1639
            hasSssVol_0 = promotedGuide_0;

#line 1639
            waterSigmaA_0 = lSpec_1;

#line 1639
            cWrap_0 = dist_0;

#line 1639
            visLit_1 = lcWrap_0;

#line 1639
            visTotal_1 = lLift_0;

#line 1639
            hasTexturedRM_0 = hasTexturedRM_1;

#line 1639
            remain_0 = remain_3;

#line 1639
            directDiffuse_1 = indirectDiffuse_4;

#line 1639
            emission_3 = emission_5;

#line 1639
            directDiffuse_2 = directDiffuse_4;

#line 1639
            specular_3 = specular_9;

#line 1318
            uint _S336 = layer_1 + 1U;

#line 1318
            curOrg_0 = _S332;

#line 1318
            layer_1 = _S336;

#line 1318
            visRatio_0 = curT_0;

#line 1318
        }

#line 1268
    }
    else
    {

#line 1268
        cWrap_0 = 1.0f;

#line 1268
        visLit_1 = rough_1;

#line 1268
        visTotal_1 = metallic_2;

#line 1268
        hasTexturedRM_0 = _S214;

#line 1268
        emission_3 = emission_2;

#line 1268
    }

#line 1643
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S392 = 3U * pixel_2;

#line 1644
    *((&kernelContext_24)->beautyOut_0+_S392) = total_0.x;
    *((&kernelContext_24)->beautyOut_0+(_S392 + 1U)) = total_0.y;
    *((&kernelContext_24)->beautyOut_0+(_S392 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1647
        visRatio_0 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1647
    }
    else
    {

#line 1647
        visRatio_0 = 1.0f;

#line 1647
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_2, visRatio_0),_S237);
    (&kernelContext_24)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S237);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_3, packRoughMetal_0(visLit_1, visTotal_1, hasTexturedRM_0)),_S237);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S237);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1653
        writeLighting_0 = false;

#line 1653
    }

#line 1653
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1655
        thread array<SlotAccum_0, int(4)> _S393 = slots_2;

#line 1655
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S393, slotMask_1, &kernelContext_24);

#line 1653
    }

#line 1658
    return;
}

