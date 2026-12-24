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
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 144
    float _S2 = pf_0(17U, kernelContext_1);

#line 144
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 145
    float _S4 = pf_0(18U, kernelContext_1);

#line 145
    float v_0 = (_S3 + _S4) * t_0;

#line 145
    float3 _S5;
    if(isOrtho_0)
    {

#line 146
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 146
    }
    else
    {

#line 146
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 146
    }

#line 146
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 147
        _S5 = float3(u_0, v_0, 0.0f);

#line 147
    }
    else
    {

#line 147
        _S5 = float3(0.0f) ;

#line 147
    }
    thread float3 worldDir_0;

#line 148
    uint r_0 = 0U;
    for(;;)
    {

#line 149
        if(r_0 < 3U)
        {
        }
        else
        {

#line 149
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 151
        uint _S6 = r_0;

#line 151
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 152
        uint _S9 = o_0 + 1U;

#line 152
        float _S10 = pf_0(_S9, kernelContext_1);

#line 152
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 152
        uint _S12 = o_0 + 2U;

#line 152
        float _S13 = pf_0(_S12, kernelContext_1);

#line 152
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 152
        uint _S14 = r_0;

#line 152
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 153
        float _S17 = pf_0(_S9, kernelContext_1);

#line 153
        float _S18 = _S16 + _S17 * _S5.y;

#line 153
        float _S19 = pf_0(_S12, kernelContext_1);

#line 153
        float _S20 = _S18 + _S19 * _S5.z;

#line 153
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 153
        (*org_0)[_S14] = _S20 + _S21;

#line 149
        r_0 = r_0 + 1U;

#line 149
    }

#line 155
    return normalize(worldDir_0);
}


#line 178
float2 projectPrevDir_0(float3 worldDir_1, float w_1, float h_1, float aspect_1, float2 curPx_0, KernelContext_0 thread* kernelContext_2)
{
    if((kernelContext_2->params_0[58U] & 2U) != 0U)
    {

#line 181
        return float2(0.0f, 0.0f);
    }

#line 182
    thread float3 pc_0;

#line 182
    uint r_1 = 0U;
    for(;;)
    {

#line 183
        if(r_1 < 3U)
        {
        }
        else
        {

#line 183
            break;
        }
        uint o_1 = 33U + 4U * r_1;

#line 185
        uint _S22 = r_1;

#line 185
        float _S23 = pf_0(o_1, kernelContext_2);
        float _S24 = _S23 * worldDir_1.x;

#line 186
        float _S25 = pf_0(o_1 + 1U, kernelContext_2);

#line 186
        float _S26 = _S24 + _S25 * worldDir_1.y;

#line 186
        float _S27 = pf_0(o_1 + 2U, kernelContext_2);

#line 186
        pc_0[_S22] = _S26 + _S27 * worldDir_1.z;

#line 183
        r_1 = r_1 + 1U;

#line 183
    }

#line 188
    if((pc_0.z) >= -9.99999997475242708e-07f)
    {

#line 189
        return float2(0.0f, 0.0f);
    }

#line 189
    float _S28 = pf_0(13U, kernelContext_2);


    float v_1 = pc_0.y / - pc_0.z;
    float _S29 = pc_0.x / - pc_0.z / (aspect_1 * _S28);

#line 193
    float _S30 = pf_0(19U, kernelContext_2);

#line 193
    float ndcX_0 = _S29 - _S30;
    float _S31 = v_1 / _S28;

#line 194
    float _S32 = pf_0(20U, kernelContext_2);

    return float2(0.5f * (ndcX_0 + 1.0f) * w_1, 0.5f * (1.0f - (_S31 - _S32)) * h_1) - curPx_0;
}


#line 273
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
    uint _S33 = h_2 - 1U;

#line 286
    float fy_0 = clamp(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S33));

    int _S34 = int(w_2);

#line 288
    int _S35 = int(floor(fx_0)) % _S34;

#line 288
    int _S36 = (_S35 + _S34) % _S34;

#line 288
    uint x0_0 = uint(_S36);
    uint x1_0 = (x0_0 + 1U) % w_2;
    uint _S37 = min(uint(floor(fy_0)), _S33);
    uint _S38 = min(_S37 + 1U, _S33);
    float tx_0 = fract(fx_0);
    float ty_0 = fy_0 - float(_S37);

#line 293
    float3 _S39 = envTexel_0(x0_0, _S37, kernelContext_4);

#line 293
    float3 _S40 = envTexel_0(x1_0, _S37, kernelContext_4);
    float3 _S41 = float3(tx_0) ;

#line 294
    float3 c0_0 = mix(_S39, _S40, _S41);

#line 294
    float3 _S42 = envTexel_0(x0_0, _S38, kernelContext_4);

#line 294
    float3 _S43 = envTexel_0(x1_0, _S38, kernelContext_4);

    return mix(c0_0, mix(_S42, _S43, _S41), float3(ty_0) );
}


#line 584
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 89U * pixel_0;

#line 586
    uint i_2 = 0U;
    for(;;)
    {

#line 587
        if(i_2 < 12U)
        {
        }
        else
        {

#line 587
            break;
        }

#line 588
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 587
        i_2 = i_2 + 1U;

#line 587
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 591
    i_2 = 15U;
    for(;;)
    {

#line 592
        if(i_2 < 89U)
        {
        }
        else
        {

#line 592
            break;
        }

#line 593
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 592
        i_2 = i_2 + 1U;

#line 592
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
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_7)
{

#line 66
    uint _S44 = 3U * v_2;

#line 66
    return float3(kernelContext_7->positions_0[_S44], kernelContext_7->positions_0[_S44 + 1U], kernelContext_7->positions_0[_S44 + 2U]);
}


#line 93
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 199
bool intersectTriPlane_0(float3 org_1, float3 dir_0, float3 p0_0, float3 e1_0, float3 e2_0, float thread* t_1, float2 thread* bary_0)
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
    float3 s_0 = org_1 - p0_0;
    float u_1 = f_0 * dot(s_0, h_3);
    float3 q_0 = cross(s_0, e1_0);
    float v_3 = f_0 * dot(dir_0, q_0);
    *t_1 = f_0 * dot(e2_0, q_0);
    *bary_0 = float2(u_1, v_3);
    return true;
}

float2 clampBary_0(float2 b_0)
{
    float _S45 = max(b_0.x, 0.0f);
    float _S46 = max(b_0.y, 0.0f);
    float sum_0 = _S45 + _S46;

#line 223
    float b1_0;

#line 223
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S46 / sum_0;

#line 227
        b1_0 = _S45 / sum_0;

#line 227
        b2_0 = b2_1;

#line 224
    }
    else
    {

#line 224
        b1_0 = _S45;

#line 224
        b2_0 = _S46;

#line 224
    }

#line 229
    return float2(b1_0, b2_0);
}


#line 68
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_8)
{

#line 68
    uint _S47 = 3U * v_4;

#line 68
    return float3(kernelContext_8->vnormals_0[_S47], kernelContext_8->vnormals_0[_S47 + 1U], kernelContext_8->vnormals_0[_S47 + 2U]);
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
    float3 _S48 = xf_2->r1_0.xyz;

#line 103
    float3 _S49 = xf_2->r2_0.xyz;

#line 103
    float3 c0_2 = cross(_S48, _S49);
    float3 _S50 = xf_2->r0_0.xyz;

#line 104
    float s_1;

#line 104
    if((dot(_S50, c0_2)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_1)  * cross(_S49, _S50);
    (&nx_0)->c2_0 = float3(s_1)  * cross(_S50, _S48);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_1, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 67
float3 prevVertexPos_0(uint v_5, KernelContext_0 thread* kernelContext_9)
{

#line 67
    uint _S51 = 3U * v_5;

#line 67
    return float3(kernelContext_9->prevPositions_0[_S51], kernelContext_9->prevPositions_0[_S51 + 1U], kernelContext_9->prevPositions_0[_S51 + 2U]);
}


#line 122
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_10)
{
    uint _S52 = instIdx_0 * 12U;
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
        uint o_3 = _S52 + 4U * row_0;
        r_2[row_0] = kernelContext_10->prevInstances_0[o_3] * p_1.x + kernelContext_10->prevInstances_0[o_3 + 1U] * p_1.y + kernelContext_10->prevInstances_0[o_3 + 2U] * p_1.z + kernelContext_10->prevInstances_0[o_3 + 3U];

#line 126
        row_0 = row_0 + 1U;

#line 126
    }

#line 134
    return r_2;
}


#line 158
float2 projectPrevPoint_0(float3 pPrevWorld_0, float w_3, float h_4, float aspect_2, float2 curPx_1, KernelContext_0 thread* kernelContext_11)
{
    bool prevOrtho_0 = (kernelContext_11->params_0[58U] & 2U) != 0U;
    thread float3 pc_1;

#line 161
    uint r_3 = 0U;
    for(;;)
    {

#line 162
        if(r_3 < 3U)
        {
        }
        else
        {

#line 162
            break;
        }
        uint o_4 = 33U + 4U * r_3;

#line 164
        uint _S53 = r_3;

#line 164
        float _S54 = pf_0(o_4, kernelContext_11);
        float _S55 = _S54 * pPrevWorld_0.x;

#line 165
        float _S56 = pf_0(o_4 + 1U, kernelContext_11);

#line 165
        float _S57 = _S55 + _S56 * pPrevWorld_0.y;

#line 165
        float _S58 = pf_0(o_4 + 2U, kernelContext_11);

#line 165
        float _S59 = _S57 + _S58 * pPrevWorld_0.z;

#line 165
        float _S60 = pf_0(o_4 + 3U, kernelContext_11);

#line 165
        pc_1[_S53] = _S59 + _S60;

#line 162
        r_3 = r_3 + 1U;

#line 162
    }

#line 167
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 168
        return float2(0.0f, 0.0f);
    }

#line 168
    float _S61 = pf_0(13U, kernelContext_11);

#line 168
    float u_2;

    if(prevOrtho_0)
    {

#line 170
        u_2 = pc_1.x;

#line 170
    }
    else
    {

#line 170
        u_2 = pc_1.x / - pc_1.z;

#line 170
    }

#line 170
    float v_6;
    if(prevOrtho_0)
    {

#line 171
        v_6 = pc_1.y;

#line 171
    }
    else
    {

#line 171
        v_6 = pc_1.y / - pc_1.z;

#line 171
    }
    float _S62 = u_2 / (aspect_2 * _S61);

#line 172
    float _S63 = pf_0(19U, kernelContext_11);

#line 172
    float ndcX_1 = _S62 - _S63;
    float _S64 = v_6 / _S61;

#line 173
    float _S65 = pf_0(20U, kernelContext_11);

    return float2(0.5f * (ndcX_1 + 1.0f) * w_3, 0.5f * (1.0f - (_S64 - _S65)) * h_4) - curPx_1;
}


#line 391
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S66 = n_1.z;

#line 393
    float s_2;

#line 393
    if(_S66 >= 0.0f)
    {

#line 393
        s_2 = 1.0f;

#line 393
    }
    else
    {

#line 393
        s_2 = -1.0f;

#line 393
    }
    float a_1 = -1.0f / (s_2 + _S66);
    float _S67 = n_1.x;

#line 395
    float _S68 = n_1.y;

#line 395
    float k_0 = _S67 * _S68 * a_1;
    *t_2 = float3(1.0f + s_2 * _S67 * _S67 * a_1, s_2 * k_0, - s_2 * _S67);
    *b_1 = float3(k_0, s_2 + _S68 * _S68 * a_1, - _S68);
    return;
}


#line 380
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 384
        return 1.0f;
    }

#line 385
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S69 = eta_0 * cost_0;

#line 386
    float rs_0 = (cosi_0 - _S69) / (cosi_0 + _S69);
    float _S70 = eta_0 * cosi_0;

#line 387
    float rp_0 = (_S70 - cost_0) / (_S70 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 232
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_12)
{

#line 232
    return (as_type<float>((kernelContext_12->lights_0[kernelContext_12->params_0[5U] * 20U + i_3])));
}


#line 414
float sheenAlbedo_0(float cosO_0, float r_4, KernelContext_0 thread* kernelContext_13)
{
    float x_1 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_4, 0.0f, 1.0f) * 15.0f;
    uint _S71 = min(uint(x_1), 14U);
    uint _S72 = min(uint(y_0), 14U);
    float fx_1 = x_1 - float(_S71);
    float fy_1 = y_0 - float(_S72);
    uint o_5 = 1024U + _S72 * 16U + _S71;

#line 422
    float _S73 = albedoAt_0(o_5, kernelContext_13);

#line 422
    float _S74 = albedoAt_0(o_5 + 1U, kernelContext_13);
    float a_2 = mix(_S73, _S74, fx_1);
    uint _S75 = o_5 + 16U;

#line 424
    float _S76 = albedoAt_0(_S75, kernelContext_13);

#line 424
    float _S77 = albedoAt_0(_S75 + 1U, kernelContext_13);
    return mix(a_2, mix(_S76, _S77, fx_1), fy_1);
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
    float3 _S78 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S78), 0.0f))  * _S78;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_1, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_1, float b2_2, float3 ng_0)
{

#line 20
    float3 _S79 = float3((1.0f - b1_1 - b2_2)) ;

#line 20
    float3 _S80 = float3(b1_1) ;

#line 20
    float3 _S81 = float3(b2_2) ;

#line 20
    float s_3;



    if((dot(_S79 * n0_0 + _S80 * n1_0 + _S81 * n2_0, ng_0)) < 0.0f)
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
    return p_2 + _S79 * terminatorLift_0(p_2 - p0_1, float3(s_3)  * n0_0) + _S80 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S81 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 233 "shaders/aerion/resolve_direct.slang"
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_14)
{

#line 233
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 20U + 5888U + 2U * inst_0];
}


#line 299
float ignNoise_0(float2 p_3)
{
    return fract(52.982917785644531f * fract(dot(p_3, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 stBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_1 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_1 * 5.5882377624511719f, f_1 * 1.6180340051651001f);
    float _S82 = float(dim_0);

    float n_3 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(ignNoise_0(fp_0 + float2(_S82 * 17.0f, _S82 * 31.0f)) + n_3 * 0.75487768650054932f), fract(ignNoise_0(fp_0 + float2(_S82 * 43.0f + 11.0f, _S82 * 23.0f + 7.0f)) + n_3 * 0.56984031200408936f));
}


#line 253
float iesFactor_0(uint po_0, float3 d_2, KernelContext_0 thread* kernelContext_15)
{

    float _S83 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U])))));
    float _S84 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 259
    float ph_0;
    if((abs(_S83) + abs(_S84)) > 1.00000001168609742e-07f)
    {

#line 260
        ph_0 = degrees_0(atan2(_S84, _S83));

#line 260
    }
    else
    {

#line 260
        ph_0 = 0.0f;

#line 260
    }
    if(ph_0 < 0.0f)
    {

#line 261
        ph_0 = ph_0 + 360.0f;

#line 261
    }

    uint _S85 = min(uint(th_0), 179U);
    uint _S86 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S85);

    uint t_3 = po_0 + 9U;
    uint _S87 = t_3 + _S86 * 181U + _S85;
    uint _S88 = t_3 + (_S86 + 1U) * 181U + _S85;
    return mix(mix((as_type<float>((kernelContext_15->lights_0[_S87]))), (as_type<float>((kernelContext_15->lights_0[_S87 + 1U]))), ft_0), mix((as_type<float>((kernelContext_15->lights_0[_S88]))), (as_type<float>((kernelContext_15->lights_0[_S88 + 1U]))), ft_0), ph_0 - float(_S86));
}


#line 495
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_16)
{
    uint _S89 = instIdx_1 * 16U;

#line 497
    uint mi_0 = kernelContext_16->instances_0[_S89 + 2U] * 44U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 499
    bool _S90;
    if(tex_0 > 0U)
    {

#line 500
        _S90 = op_0 > 0.0f;

#line 500
    }
    else
    {

#line 500
        _S90 = false;

#line 500
    }

#line 500
    float op_1;

#line 500
    if(_S90)
    {
        uint tri_0 = kernelContext_16->instances_0[_S89 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S89];



        uint _S91 = 8U * (kernelContext_16->indices_0[tri_0] + vo_0);

#line 507
        float2 uv0_0 = float2(kernelContext_16->uvs_0[_S91], kernelContext_16->uvs_0[_S91 + 1U]);
        uint _S92 = 8U * (kernelContext_16->indices_0[tri_0 + 1U] + vo_0);
        uint _S93 = 8U * (kernelContext_16->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_16->uvs_0[_S92], kernelContext_16->uvs_0[_S92 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_16->uvs_0[_S93], kernelContext_16->uvs_0[_S93 + 1U]) - uv0_0);

#line 510
        op_1 = op_0 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 500
    }
    else
    {

#line 500
        op_1 = op_0;

#line 500
    }

#line 515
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


#line 518 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{

#line 518
    float _S94;

    if(kernelContext_17->params_0[9U] == 0U)
    {

        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_6;
        (&ray_0)->Direction_0 = d_3;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_17->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 530
            bool _S95 = ((&q_1)->next());

#line 530
            if(_S95)
            {
            }
            else
            {

#line 530
                break;
            }

#line 530
        }
        uint _S96 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 531
        if(_S96 == 1U)
        {

#line 531
            _S94 = 0.0f;

#line 531
        }
        else
        {

#line 531
            _S94 = 1.0f;

#line 531
        }

#line 531
        return _S94;
    }

#line 531
    uint layer_0 = 0U;

#line 531
    float3 _S97 = o_6;

#line 531
    _S94 = tmax_0;

#line 531
    float trans_0 = 1.0f;


    for(;;)
    {

#line 534
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 534
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S97;
        (&ray_1)->Direction_0 = d_3;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S94;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_17->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 543
            bool _S98 = ((&q_2)->next());

#line 543
            if(_S98)
            {
            }
            else
            {

#line 543
                break;
            }

#line 543
        }
        uint _S99 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 544
        if(_S99 != 1U)
        {

#line 545
            return trans_0;
        }

#line 546
        uint _S100 = ((&q_2)->get_committed_instance_id());

#line 546
        uint _S101 = ((&q_2)->get_committed_primitive_id());

#line 546
        float2 _S102 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 546
        float _S103 = opacityAt_0(_S100, _S101, _S102, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S103, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 549
            return 0.0f;
        }

#line 550
        float _S104 = ((&q_2)->get_committed_distance());

#line 550
        float adv_0 = _S104 + 9.9999997473787516e-05f;
        float3 _S105 = _S97 + d_3 * float3(adv_0) ;
        float _S106 = _S94 - adv_0;
        if(_S106 <= 0.0f)
        {

#line 554
            return trans_1;
        }

#line 534
        layer_0 = layer_0 + 1U;

#line 534
        _S97 = _S105;

#line 534
        _S94 = _S106;

#line 534
        trans_0 = trans_1;

#line 534
    }

#line 556
    return 0.0f;
}


#line 365
float DAniso_0(float3 h_5, float ax_0, float ay_0)
{
    float hx_0 = h_5.x / ax_0;
    float hy_0 = h_5.y / ay_0;
    float _S107 = h_5.z;

#line 369
    float d_4 = hx_0 * hx_0 + hy_0 * hy_0 + _S107 * _S107;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_4 * d_4);
}


#line 352
float G1Aniso_0(float3 v_7, float ax_1, float ay_1)
{
    float _S108 = max(abs(v_7.z), 9.9999997473787516e-06f);
    float _S109 = v_7.x;

#line 355
    float _S110 = v_7.y;

#line 355
    return 2.0f * _S108 / (_S108 + sqrt(ax_1 * ax_1 * _S109 * _S109 + ay_1 * ay_1 * _S110 * _S110 + _S108 * _S108));
}


#line 373
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 400
float ggxAlbedo_0(float cosO_1, float alpha_0, KernelContext_0 thread* kernelContext_18)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S111 = min(uint(x_2), 30U);
    uint _S112 = min(uint(y_1), 30U);
    float fx_2 = x_2 - float(_S111);
    float fy_2 = y_1 - float(_S112);
    uint o_7 = _S112 * 32U + _S111;

#line 408
    float _S113 = albedoAt_0(o_7, kernelContext_18);

#line 408
    float _S114 = albedoAt_0(o_7 + 1U, kernelContext_18);
    float a_3 = mix(_S113, _S114, fx_2);
    uint _S115 = o_7 + 32U;

#line 410
    float _S116 = albedoAt_0(_S115, kernelContext_18);

#line 410
    float _S117 = albedoAt_0(_S115 + 1U, kernelContext_18);
    return mix(a_3, mix(_S116, _S117, fx_2), fy_2);
}


#line 437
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


#line 462
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_19)
{
    if(kernelContext_19->params_0[10U] == 0U)
    {

#line 465
        return float3(1.0f) ;
    }

#line 465
    float _S118 = ggxAlbedo_0(cosO_2, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_19);

    float _S119 = max(_S118, 0.10000000149011612f);
    return float3(1.0f)  + s_4->albedo_0 * float3(((1.0f - _S119) / _S119)) ;
}


#line 428
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{
    float invA_0 = 1.0f / alpha_2;



    return (2.0f + invA_0) * pow(max(1.0f - hz_0 * hz_0, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 358
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_5 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 345
float G1_0(float cosT_0, float alpha_4)
{
    float a2_1 = alpha_4 * alpha_4;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 456
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 471
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_20)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S120 = max(dot(woL_0, hh_0), 0.0f);
    float _S121 = woL_0.z;

#line 475
    float _S122 = 4.0f * _S121;

#line 475
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S122;

#line 475
    float _S123 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 477
    float _S124 = s_5->metallic_0;

#line 477
    float3 _S125 = s_5->albedo_0;
    float3 _S126 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S120);

#line 478
    float3 _S127 = multiscatterFactor_0(s_5, _S121, kernelContext_20);
    float _S128 = 1.0f - _S124;

#line 479
    float _S129 = 1.0f - _S123;

#line 478
    (&l_1)->specular_0 = _S126 * _S127 * float3(core_0)  + float3((_S128 * (_S123 * fresnelDielectric_0(_S120, s_5->eta_1) + _S129 * fresnelDielectric_0(_S120, s_5->ior_0)) * core_0)) ;

    float _S130 = wiL_0.z;

#line 480
    (&l_1)->diffuse_0 = float3((_S128 * _S129 * (1.0f - s_5->fSel_0)))  * _S125 * float3((_S130 / 3.1415927410125732f)) ;

#line 480
    float _S131 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 481
        float3 _S132 = float3((1.0f - _S131)) ;

        (&l_1)->specular_0 = _S132 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S121, _S130, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S132;

#line 481
    }

#line 481
    float _S133 = s_5->coat_0;

#line 486
    if((s_5->coat_0) > 0.0f)
    {

#line 486
        float3 _S134 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S134 * (&l_1)->specular_0 + float3((_S133 * fresnelDielectric_0(_S120, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S121, s_5->coatAlpha_0) * G1_0(_S130, s_5->coatAlpha_0) / _S122))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S134;

#line 486
    }

#line 492
    return l_1;
}


#line 64
float lum_0(float3 c_1)
{

#line 64
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 559
struct SlotAccum_0
{
    float3 u_3;
    float w_4;
    float wr_0;
    float3 s_6;
    float3 wdWi_0;
    float wdLit_0;
};

void accumSlot_0(array<SlotAccum_0, int(4)> thread* slots_0, uint slot_0, float3 u_4, float3 s_7, float3 wi_0, float lit_0, float r_5)
{

#line 569
    bool _S135;

    if(any(isnan(u_4)))
    {

#line 571
        _S135 = true;

#line 571
    }
    else
    {

#line 571
        _S135 = any(isinf(u_4));

#line 571
    }

#line 571
    if(_S135)
    {

#line 571
        _S135 = true;

#line 571
    }
    else
    {

#line 571
        _S135 = any(isnan(s_7));

#line 571
    }

#line 571
    if(_S135)
    {

#line 571
        _S135 = true;

#line 571
    }
    else
    {

#line 571
        _S135 = any(isinf(s_7));

#line 571
    }

#line 571
    if(_S135)
    {

#line 572
        return;
    }

#line 573
    uint _S136 = min(slot_0, 3U);
    float w_5 = lum_0(u_4);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S136])->u_3 = (&(*slots_0)[_S136])->u_3 + u_4;
    (&(*slots_0)[_S136])->w_4 = (&(*slots_0)[_S136])->w_4 + w_5;
    (&(*slots_0)[_S136])->wr_0 = (&(*slots_0)[_S136])->wr_0 + w_5 * r_5;
    (&(*slots_0)[_S136])->s_6 = (&(*slots_0)[_S136])->s_6 + s_7;
    (&(*slots_0)[_S136])->wdWi_0 = (&(*slots_0)[_S136])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S136])->wdLit_0 = (&(*slots_0)[_S136])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 235
uint emitterLightGroup_0(float packed_0)
{

#line 235
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 236
float emitterSpreadCos_0(float packed_1)
{

#line 236
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}


#line 238
float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 242
        return 1.0f;
    }

#line 243
    if(cosOut_0 <= cosHalf_0)
    {

#line 244
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 325
uint sampleAlias_0(float device* table_0, uint base_1, uint n_4, float u_5)
{
    float x_3 = u_5 * float(n_4);
    uint _S137 = min(uint(x_3), n_4 - 1U);

    uint _S138 = base_1 + 2U * _S137;

#line 330
    uint _S139;

#line 330
    if((x_3 - float(_S137)) < table_0[_S138])
    {

#line 330
        _S139 = _S137;

#line 330
    }
    else
    {

#line 330
        _S139 = (as_type<uint>((table_0[_S138 + 1U])));

#line 330
    }

#line 330
    return _S139;
}


#line 117
float3 transformPoint_0(uint base_2, float3 p_4, KernelContext_0 thread* kernelContext_21)
{

#line 117
    InstXform_0 _S140 = loadInstXform_0(base_2, kernelContext_21);

#line 117
    thread InstXform_0 _S141 = _S140;

#line 117
    float3 _S142 = xformPoint_0(&_S141, p_4);

    return _S142;
}


#line 137
float3 transformNormal_0(uint base_3, float3 n_5, KernelContext_0 thread* kernelContext_22)
{

#line 137
    InstXform_0 _S143 = loadInstXform_0(base_3, kernelContext_22);

#line 137
    thread InstXform_0 _S144 = _S143;

#line 137
    NormalXform_0 _S145 = makeNormalXform_0(&_S144);

#line 137
    thread NormalXform_0 _S146 = _S145;

#line 137
    float3 _S147 = xformNormal_0(&_S146, n_5);

    return _S147;
}


#line 316
float packRoughMetal_0(float rough_0, float metallic_1, bool active_0)
{
    if(!active_0)
    {

#line 319
        return -1.0f;
    }

    return float(uint(clamp(saturate(metallic_1) * 31.0f + 0.5f, 0.0f, 31.0f)) * 64U + uint(clamp(sqrt(saturate(rough_0)) * 63.0f + 0.5f, 0.0f, 63.0f)));
}


#line 596
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, const array<float3, int(8)> thread* lightGroups_0, KernelContext_0 thread* kernelContext_23)
{

#line 608
    uint lo_1 = 89U * pixel_1;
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

#line 625
    uint slot_1 = 0U;
    for(;;)
    {

#line 626
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 626
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 629
            slot_1 = slot_1 + 1U;

#line 626
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 630
        uint _S148 = slot_1;

#line 630
        float3 _S149 = (&(*slots_1)[_S148])->u_3;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S148])->u_3.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S149.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S149.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S148])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S148])->wr_0;

#line 635
        float3 _S150 = (&(*slots_1)[_S148])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S148])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S150.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S150.z;

#line 638
        float3 _S151 = (&(*slots_1)[_S148])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S148])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S151.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S151.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S148])->wdLit_0;

#line 626
        slot_1 = slot_1 + 1U;

#line 626
    }

#line 626
    uint g_0 = 0U;

#line 644
    for(;;)
    {

#line 644
        if(g_0 < 8U)
        {
        }
        else
        {

#line 644
            break;
        }
        uint go_0 = lo_1 + 65U + g_0 * 3U;

#line 646
        float3 _S152 = (*lightGroups_0)[g_0];
        *(kernelContext_23->lightingOut_0+go_0) = (*lightGroups_0)[g_0].x;
        *(kernelContext_23->lightingOut_0+(go_0 + 1U)) = _S152.y;
        *(kernelContext_23->lightingOut_0+(go_0 + 2U)) = _S152.z;

#line 644
        g_0 = g_0 + 1U;

#line 644
    }

#line 651
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(7)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 655
    bool isVolWater_0;

#line 655
    bool inWater_0;

#line 655
    bool hasSssVol_0;

#line 655
    bool hasTexturedRM_0;

#line 655
    bool inWater_1;

#line 655
    bool _S153;

#line 655
    bool _S154;

#line 655
    float cWrap_0;

#line 655
    float visLit_1;

#line 655
    float visTotal_1;

#line 655
    float dist_0;

#line 655
    float3 directDiffuse_1;

#line 655
    float3 specular_2;

#line 655
    float3 wi_1;

#line 655
    float3 liRad_0;

#line 655
    bool _S155;

#line 655
    float lcWrap_0;

#line 655
    float lLift_0;

#line 655
    float3 lSpec_0;

#line 655
    float3 lSpec_1;

#line 655
    thread KernelContext_0 kernelContext_24;

#line 655
    (&kernelContext_24)->params_0 = params_1;

#line 655
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 655
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 655
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 655
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 655
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 655
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 655
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 655
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 655
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 655
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 655
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 655
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 655
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 655
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 655
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 655
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 655
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 655
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 655
    (&kernelContext_24)->instances_0 = instances_1;

#line 655
    (&kernelContext_24)->indices_0 = indices_1;

#line 655
    (&kernelContext_24)->positions_0 = positions_1;

#line 655
    (&kernelContext_24)->materials_0 = materials_1;

#line 655
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 655
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 655
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 655
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 655
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 655
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 655
    (&kernelContext_24)->lights_0 = lights_1;

#line 655
    (&kernelContext_24)->scene_0 = scene_1;

#line 655
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 655
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_6 = params_1[1U];
    uint _S156 = tid_0.x;

#line 659
    bool writeLighting_0;

#line 659
    if(_S156 >= w_6)
    {

#line 659
        writeLighting_0 = true;

#line 659
    }
    else
    {

#line 659
        writeLighting_0 = (tid_0.y) >= h_6;

#line 659
    }

#line 659
    if(writeLighting_0)
    {

#line 660
        return;
    }
    uint _S157 = tid_0.y;

#line 662
    uint pixel_2 = _S157 * w_6 + _S156;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 665
        writeLighting_0 = !skipLighting_0;

#line 665
    }
    else
    {

#line 665
        writeLighting_0 = false;

#line 665
    }

#line 665
    if(writeLighting_0)
    {

#line 665
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 665
    }
    else
    {

#line 665
        writeLighting_0 = false;

#line 665
    }
    uint _S158 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S159 = max((&kernelContext_24)->params_0[49U], 1U);

#line 667
    float _S160 = pf_0(50U, &kernelContext_24);

#line 667
    float _S161 = pf_0(51U, &kernelContext_24);

#line 667
    float _S162 = pf_0(2U, &kernelContext_24);



    bool isOrtho_1 = ((&kernelContext_24)->params_0[58U] & 1U) != 0U;

#line 671
    float _S163 = pf_0(59U, &kernelContext_24);

#line 671
    float pixelAspect_0;
    if(_S163 > 0.0f)
    {

#line 672
        float _S164 = pf_0(59U, &kernelContext_24);

#line 672
        pixelAspect_0 = _S164;

#line 672
    }
    else
    {

#line 672
        pixelAspect_0 = 1.0f;

#line 672
    }
    float aspect_3 = float(_S158) / float(_S159) * pixelAspect_0;
    bool _S165 = _S158 == w_6;

#line 674
    bool hasEnv_0;

#line 674
    if(_S165)
    {

#line 674
        hasEnv_0 = _S159 == h_6;

#line 674
    }
    else
    {

#line 674
        hasEnv_0 = false;

#line 674
    }

#line 674
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 675
        vbufCoord_0 = tid_0.xy;

#line 675
    }
    else
    {

#line 677
        uint _S166 = (_S156 * 2U + 1U) * _S158 / (2U * w_6);

#line 677
        uint _S167 = min(_S166, _S158 - 1U);
        uint _S168 = (_S157 * 2U + 1U) * _S159 / (2U * h_6);

#line 678
        vbufCoord_0 = uint2(_S167, min(_S168, _S159 - 1U));

#line 675
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S160, float(vbufCoord_0.y) + 0.5f - _S161);
    float2 pxUnjittered_0 = float2(float(_S156) + 0.5f, float(_S157) + 0.5f);
    thread float3 org_2;

#line 681
    thread float3 camDir_1;

#line 681
    float3 _S169 = pixelRay_0(pxNativeRay_0, _S158, _S159, _S162, aspect_3, isOrtho_1, &org_2, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 684
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 684
    }
    else
    {

#line 684
        hasEnv_0 = false;

#line 684
    }

#line 684
    float _S170 = pf_0(14U, &kernelContext_24);

#line 684
    float _S171 = pf_0(15U, &kernelContext_24);

#line 684
    float _S172 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S170, _S171, _S172);

    int3 _S173 = int3(int2(vbufCoord_0), int(0));

#line 687
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S173)).xy), uint(((_S173)).z)).xy);


    uint _S174 = vis_0.x;

#line 690
    float2 motion_0;

#line 690
    float3 bg_0;

#line 690
    if(_S174 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 692
            float2 _S175 = projectPrevDir_0(_S169, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 692
            motion_0 = _S175;

#line 692
        }
        else
        {

#line 692
            motion_0 = float2(0.0f) ;

#line 692
        }
        if(!skipLighting_0)
        {
            float3 _S176 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 697
                if(hasEnv_0)
                {

#line 697
                    float3 _S177 = envRadiance_0(_S169, &kernelContext_24);

#line 697
                    bg_0 = _S177;

#line 697
                }
                else
                {

#line 697
                    bg_0 = sky_0;

#line 697
                }

#line 696
            }
            else
            {

#line 696
                bg_0 = _S176;

#line 696
            }

            uint _S178 = 3U * pixel_2;

#line 698
            *((&kernelContext_24)->beautyOut_0+_S178) = bg_0.x;
            *((&kernelContext_24)->beautyOut_0+(_S178 + 1U)) = bg_0.y;
            *((&kernelContext_24)->beautyOut_0+(_S178 + 2U)) = bg_0.z;
            uint2 _S179 = tid_0.xy;

#line 701
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S179);
            float4 _S180 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 702
            (&kernelContext_24)->texIndirectOut_0.write(_S180,_S179);
            (&kernelContext_24)->texSpecOut_0.write(_S180,_S179);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S179);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 705
                writeLighting_0 = false;

#line 705
            }

#line 705
            if(writeLighting_0)
            {

#line 705
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 705
            }

#line 693
        }

#line 708
        uint2 _S181 = tid_0.xy;

#line 708
        (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S181);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S181);
        uint _S182 = 3U * pixel_2;

#line 710
        *((&kernelContext_24)->normalsOut_0+_S182) = 0.0f;
        uint _S183 = _S182 + 1U;

#line 711
        *((&kernelContext_24)->normalsOut_0+_S183) = 0.0f;
        uint _S184 = _S182 + 2U;

#line 712
        *((&kernelContext_24)->normalsOut_0+_S184) = 0.0f;
        uint _S185 = 4U * pixel_2;

#line 713
        *((&kernelContext_24)->albedoDepth_0+_S185) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S185 + 1U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S185 + 2U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S185 + 3U)) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        uint _S186 = 2U * pixel_2;

#line 720
        *((&kernelContext_24)->motionOut_0+_S186) = motion_0.x;
        *((&kernelContext_24)->motionOut_0+(_S186 + 1U)) = motion_0.y;
        if(needExtra_0)
        {
            *((&kernelContext_24)->uvSdfOut_0+_S182) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S183) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S184) = -1.0f;
            *((&kernelContext_24)->tangentOut_0+_S182) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S183) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S184) = 0.0f;

#line 722
        }

#line 731
        return;
    }



    uint prim_1 = vis_0.y;
    uint inst_1 = _S174 * 16U;
    if((((&kernelContext_24)->instances_0[inst_1 + 3U] >> 24U) & 32U) != 0U)
    {
        uint _S187 = 3U * pixel_2;

#line 740
        *((&kernelContext_24)->beautyOut_0+_S187) = 0.0f;
        *((&kernelContext_24)->beautyOut_0+(_S187 + 1U)) = 0.0f;
        *((&kernelContext_24)->beautyOut_0+(_S187 + 2U)) = 0.0f;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        uint2 _S188 = tid_0.xy;

#line 746
        float4 _S189 = float4(0.0f) ;

#line 746
        (&kernelContext_24)->texDirectOut_0.write(_S189,_S188);
        (&kernelContext_24)->texIndirectOut_0.write(_S189,_S188);
        (&kernelContext_24)->texSpecOut_0.write(float4(0.0f, 0.0f, 0.0f, -1.0f),_S188);
        (&kernelContext_24)->texEmissiveOut_0.write(_S189,_S188);
        (&kernelContext_24)->texGuideOut_0.write(_S189,_S188);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S188);
        return;
    }
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * prim_1;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 44U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 761
    InstXform_0 _S190 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 761
    float3 _S191 = vertexPos_0(i0_0, &kernelContext_24);

#line 761
    thread InstXform_0 _S192 = _S190;

#line 761
    float3 _S193 = xformPoint_0(&_S192, _S191);

#line 761
    float3 _S194 = vertexPos_0(i1_0, &kernelContext_24);

#line 761
    thread InstXform_0 _S195 = _S190;

#line 761
    float3 _S196 = xformPoint_0(&_S195, _S194);

#line 761
    float3 _S197 = vertexPos_0(i2_0, &kernelContext_24);

#line 761
    thread InstXform_0 _S198 = _S190;

#line 761
    float3 _S199 = xformPoint_0(&_S198, _S197);

#line 767
    float3 e1_1 = _S196 - _S193;
    float3 e2_1 = _S199 - _S193;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S200 = intersectTriPlane_0(org_2, _S169, _S193, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 776
    float3 _S201 = float3(b0_0) ;

#line 776
    float3 _S202 = float3(b1_2) ;

#line 776
    float3 _S203 = float3(b2_3) ;

    float3 p_5 = _S201 * _S193 + _S202 * _S196 + _S203 * _S199;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    uint _S204 = mi_1 + 23U;
    uint _S205 = mi_1 + 34U;
    uint texCoat_0 = uint((&kernelContext_24)->materials_0[mi_1 + 36U]);
    uint texCoatRough_0 = uint((&kernelContext_24)->materials_0[mi_1 + 37U]);
    uint texSheenCol_0 = uint((&kernelContext_24)->materials_0[mi_1 + 38U]);
    uint texSheenRough_0 = uint((&kernelContext_24)->materials_0[mi_1 + 39U]);
    uint texTrans_0 = uint((&kernelContext_24)->materials_0[mi_1 + 40U]);
    uint texSss_0 = uint((&kernelContext_24)->materials_0[mi_1 + 41U]);
    bool hasAnyTex_0 = (((((((((((texBase_0 | texMR_0) | texEm_0) | texNm_0) | uint((&kernelContext_24)->materials_0[_S204])) | uint((&kernelContext_24)->materials_0[_S205])) | texCoat_0) | texCoatRough_0) | texSheenCol_0) | texSheenRough_0) | texTrans_0) | texSss_0) != 0U;

#line 793
    bool needUv_0;
    if(hasAnyTex_0)
    {

#line 794
        needUv_0 = true;

#line 794
    }
    else
    {

#line 794
        needUv_0 = needExtra_0;

#line 794
    }

#line 794
    if(needUv_0)
    {

#line 794
        needUv_0 = true;

#line 794
    }
    else
    {

#line 794
        needUv_0 = (&kernelContext_24)->materials_0[mi_1 + 32U] > 9.9999997473787516e-05f;

#line 794
    }

    float2 _S206 = float2(0.0f) ;

#line 796
    float2 uv_1;

#line 796
    float2 d1_0;

#line 796
    float2 d2_0;

#line 796
    float2 dUVdx_0;

#line 796
    float2 dUVdy_0;

#line 802
    if(needUv_0)
    {
        uint _S207 = 8U * i0_0;

#line 804
        float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S207], (&kernelContext_24)->uvs_0[_S207 + 1U]);
        uint _S208 = 8U * i1_0;
        uint _S209 = 8U * i2_0;
        float2 d1_1 = float2((&kernelContext_24)->uvs_0[_S208], (&kernelContext_24)->uvs_0[_S208 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_24)->uvs_0[_S209], (&kernelContext_24)->uvs_0[_S209 + 1U]) - uv0_1;
        float2 uv_2 = uv0_1 + float2(b1_2)  * d1_1 + float2(b2_3)  * d2_1;
        if(hasAnyTex_0)
        {

            thread float3 orgX_0;

#line 813
            thread float3 camDirX_0;

#line 813
            float3 _S210 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S158, _S159, _S162, aspect_3, isOrtho_1, &orgX_0, &camDirX_0, &kernelContext_24);

#line 813
            thread float3 orgY_0;

#line 813
            thread float3 camDirY_0;

#line 813
            float3 _S211 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S158, _S159, _S162, aspect_3, isOrtho_1, &orgY_0, &camDirY_0, &kernelContext_24);


            thread float tX_0;
            thread float2 baryX_0;
            bool okX_0 = intersectTriPlane_0(orgX_0, _S210, _S193, e1_1, e2_1, &tX_0, &baryX_0);

#line 816
            thread float tY_0;
            thread float2 baryY_0;

            bool okY_0 = intersectTriPlane_0(orgY_0, _S211, _S193, e1_1, e2_1, &tY_0, &baryY_0);
            if(okX_0)
            {

#line 820
                uv_1 = uv0_1 + float2(baryX_0.x)  * d1_1 + float2(baryX_0.y)  * d2_1 - uv_2;

#line 820
            }
            else
            {

#line 820
                uv_1 = _S206;

#line 820
            }
            if(okY_0)
            {

#line 821
                d1_0 = uv0_1 + float2(baryY_0.x)  * d1_1 + float2(baryY_0.y)  * d2_1 - uv_2;

#line 821
            }
            else
            {

#line 821
                d1_0 = _S206;

#line 821
            }

            float lx_0 = length(uv_1);
            if(lx_0 > 0.5f)
            {

#line 824
                uv_1 = uv_1 * float2((0.5f / lx_0)) ;

#line 824
            }
            float ly_0 = length(d1_0);
            if(ly_0 > 0.5f)
            {

#line 826
                d1_0 = d1_0 * float2((0.5f / ly_0)) ;

#line 826
            }

#line 810
        }
        else
        {

#line 810
            uv_1 = _S206;

#line 810
            d1_0 = _S206;

#line 810
        }

#line 799
        float2 _S212 = uv_1;
        float2 _S213 = d1_0;

#line 800
        uv_1 = uv_2;

#line 800
        d1_0 = d1_1;

#line 800
        d2_0 = d2_1;

#line 800
        dUVdx_0 = _S212;

#line 800
        dUVdy_0 = _S213;

    }
    else
    {

#line 802
        uv_1 = _S206;

#line 802
        d1_0 = _S206;

#line 802
        d2_0 = _S206;

#line 802
        dUVdx_0 = _S206;

#line 802
        dUVdy_0 = _S206;

#line 802
    }

#line 832
    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S169)) <= 0.0f;
    if(outside_0)
    {

#line 834
        bg_0 = ng_1;

#line 834
    }
    else
    {

#line 834
        bg_0 = - ng_1;

#line 834
    }

#line 834
    float3 _S214 = vertexNormal_0(i0_0, &kernelContext_24);

#line 834
    float3 _S215 = vertexNormal_0(i1_0, &kernelContext_24);

#line 834
    float3 _S216 = vertexNormal_0(i2_0, &kernelContext_24);

#line 839
    float3 nsObj_0 = _S201 * _S214 + _S202 * _S215 + _S203 * _S216;
    float3 _S217 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 843
    float3 ns_0;

#line 843
    float3 wn0_0;

#line 843
    float3 wn1_0;

#line 843
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 844
        thread InstXform_0 _S218 = _S190;

#line 844
        NormalXform_0 _S219 = makeNormalXform_0(&_S218);

#line 844
        thread NormalXform_0 _S220 = _S219;

#line 844
        float3 _S221 = xformNormal_0(&_S220, _S214);

#line 844
        thread NormalXform_0 _S222 = _S219;

#line 844
        float3 _S223 = xformNormal_0(&_S222, _S215);

#line 844
        thread NormalXform_0 _S224 = _S219;

#line 844
        float3 _S225 = xformNormal_0(&_S224, _S216);

#line 850
        float3 ns_1 = normalize(_S201 * _S221 + _S202 * _S223 + _S203 * _S225);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 851
            ns_0 = - ns_1;

#line 851
        }
        else
        {

#line 851
            ns_0 = ns_1;

#line 851
        }

#line 851
        wn0_0 = _S221;

#line 851
        wn1_0 = _S223;

#line 851
        wn2_0 = _S225;

#line 844
    }
    else
    {

#line 844
        ns_0 = ng_1;

#line 844
        wn0_0 = _S217;

#line 844
        wn1_0 = _S217;

#line 844
        wn2_0 = _S217;

#line 844
    }

#line 844
    float3 n_6;

#line 854
    if(outside_0)
    {

#line 854
        n_6 = ns_0;

#line 854
    }
    else
    {

#line 854
        n_6 = - ns_0;

#line 854
    }

#line 859
    uint matFlags_0 = (as_type<uint>(((&kernelContext_24)->materials_0[mi_1 + 35U])));
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);

#line 860
    float3 albedo_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S226 = 8U * i0_0;
        uint _S227 = 8U * i1_0;
        uint _S228 = 8U * i2_0;

#line 865
        albedo_2 = albedo_1 * (_S201 * float3((&kernelContext_24)->uvs_0[_S226 + 4U], (&kernelContext_24)->uvs_0[_S226 + 5U], (&kernelContext_24)->uvs_0[_S226 + 6U]) + _S202 * float3((&kernelContext_24)->uvs_0[_S227 + 4U], (&kernelContext_24)->uvs_0[_S227 + 5U], (&kernelContext_24)->uvs_0[_S227 + 6U]) + _S203 * float3((&kernelContext_24)->uvs_0[_S228 + 4U], (&kernelContext_24)->uvs_0[_S228 + 5U], (&kernelContext_24)->uvs_0[_S228 + 6U]));

#line 861
    }
    else
    {

#line 861
        albedo_2 = albedo_1;

#line 861
    }

#line 868
    float2 _S229 = float2(1.0f) ;
    float3 _S230 = float3(1.0f) ;

#line 869
    float2 texRM_0;
    if(texBase_0 > 0U)
    {

        if((matFlags_0 & 2U) != 0U)
        {
            uint _S231 = 8U * i0_0;
            uint _S232 = 8U * i1_0;
            uint _S233 = 8U * i2_0;

#line 877
            texRM_0 = float2(b0_0)  * float2((&kernelContext_24)->uvs_0[_S231 + 2U], (&kernelContext_24)->uvs_0[_S231 + 3U]) + float2(b1_2)  * float2((&kernelContext_24)->uvs_0[_S232 + 2U], (&kernelContext_24)->uvs_0[_S232 + 3U]) + float2(b2_3)  * float2((&kernelContext_24)->uvs_0[_S233 + 2U], (&kernelContext_24)->uvs_0[_S233 + 3U]);

#line 873
        }
        else
        {

#line 873
            texRM_0 = uv_1;

#line 873
        }

#line 873
        albedo_2 = albedo_2 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (texRM_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 870
    }

#line 884
    bool _S234 = texMR_0 > 0U;

#line 884
    if(_S234)
    {

#line 884
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 884
    }
    else
    {

#line 884
        texRM_0 = _S229;

#line 884
    }

#line 884
    float3 texEmission_0;

#line 890
    if(texEm_0 > 0U)
    {

#line 890
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 890
    }
    else
    {

#line 890
        texEmission_0 = _S230;

#line 890
    }

#line 890
    float3 gbufNormal_0;

#line 890
    float3 n_7;

#line 896
    if(texNm_0 > 0U)
    {
        float _S235 = d1_0.x;

#line 898
        float _S236 = d2_0.y;

#line 898
        float _S237 = d2_0.x;

#line 898
        float _S238 = d1_0.y;

#line 898
        float det_0 = _S235 * _S236 - _S237 * _S238;

#line 898
        float3 _S239 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S236)  - e2_1 * float3(_S238) ) / _S239;
        float3 dPdv_0 = (e2_1 * float3(_S235)  - e1_1 * float3(_S237) ) / _S239;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 902
            needUv_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 902
        }
        else
        {

#line 902
            needUv_0 = false;

#line 902
        }

#line 902
        if(needUv_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 906
                gbufNormal_0 = - bt_0;

#line 906
            }
            else
            {

#line 906
                gbufNormal_0 = bt_0;

#line 906
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S240 = mi_1 + 14U;

#line 911
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S240]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S240]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 912
                n_7 = ns_2;

#line 912
            }
            else
            {

#line 912
                n_7 = - ns_2;

#line 912
            }

#line 902
        }
        else
        {

#line 902
            n_7 = n_6;

#line 902
        }

#line 896
    }
    else
    {

#line 896
        n_7 = n_6;

#line 896
    }

#line 917
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];
    if(texSss_0 > 0U)
    {

#line 918
        needUv_0 = sss_0 > 0.0f;

#line 918
    }
    else
    {

#line 918
        needUv_0 = false;

#line 918
    }

#line 918
    float sss_1;

#line 918
    if(needUv_0)
    {

#line 918
        sss_1 = clamp(sss_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSss_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 918
    }
    else
    {

#line 918
        sss_1 = sss_0;

#line 918
    }

#line 932
    bool _S241 = sss_1 > 0.0010000000474974513f;

#line 932
    float sssWrap_0;

#line 932
    float sssDiffMax_0;

#line 932
    float3 nSss_0;

#line 932
    float3 sssRadNorm_0;

#line 932
    if(_S241)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S230 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S242 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_1 * (0.18000000715255737f + _S242 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S243 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 942
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 942
        }
        else
        {

#line 942
            gbufNormal_0 = n_7;

#line 942
        }



        float _S244 = clamp(sss_1 * (0.2199999988079071f + 0.55000001192092896f * _S242), 0.0f, 0.55000001192092896f);
        if(_S242 > 9.9999997473787516e-06f)
        {

#line 947
            ns_0 = sssDiffLen_0 / float3(_S242) ;

#line 947
        }
        else
        {

#line 947
            ns_0 = _S230;

#line 947
        }

#line 947
        nSss_0 = _S243;

#line 947
        sssWrap_0 = _S244;

#line 947
        sssDiffMax_0 = _S242;

#line 947
        sssRadNorm_0 = ns_0;

#line 932
    }
    else
    {

#line 932
        gbufNormal_0 = n_7;

#line 932
        nSss_0 = n_7;

#line 932
        sssWrap_0 = 0.0f;

#line 932
        sssDiffMax_0 = 0.0f;

#line 932
        sssRadNorm_0 = _S230;

#line 932
    }

#line 949
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[_S204]);
    if(texOp_0 > 0U)
    {

#line 954
        needUv_0 = primOp_0 > 0.0f;

#line 954
    }
    else
    {

#line 954
        needUv_0 = false;

#line 954
    }

#line 954
    float primOp_1;

#line 954
    if(needUv_0)
    {

#line 954
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 954
    }
    else
    {

#line 954
        primOp_1 = primOp_0;

#line 954
    }

#line 960
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S169;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 964
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 964
    }

#line 969
    if(hasPrev_0)
    {

#line 969
        float3 _S245 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S246 = _S201 * _S245;

#line 971
        float3 _S247 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 971
        float3 _S248 = _S246 + _S202 * _S247;

#line 971
        float3 _S249 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 971
        float3 _S250 = prevTransformPoint_0(_S174, _S248 + _S203 * _S249, &kernelContext_24);

#line 971
        float2 _S251 = projectPrevPoint_0(_S250, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 971
        motion_0 = _S251;

#line 969
    }
    else
    {

#line 969
        motion_0 = _S206;

#line 969
    }

#line 969
    bool fullGbuf_0;

#line 979
    if(_S165)
    {

#line 979
        fullGbuf_0 = _S159 == h_6;

#line 979
    }
    else
    {

#line 979
        fullGbuf_0 = false;

#line 979
    }
    uint _S252 = 4U * pixel_2;

#line 980
    *((&kernelContext_24)->albedoDepth_0+_S252) = albedo_2.x;
    uint _S253 = _S252 + 1U;

#line 981
    *((&kernelContext_24)->albedoDepth_0+_S253) = albedo_2.y;
    uint _S254 = _S252 + 2U;

#line 982
    *((&kernelContext_24)->albedoDepth_0+_S254) = albedo_2.z;
    uint _S255 = _S252 + 3U;

#line 983
    *((&kernelContext_24)->albedoDepth_0+_S255) = depth_0;
    uint _S256 = 2U * pixel_2;

#line 984
    *((&kernelContext_24)->motionOut_0+_S256) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S256 + 1U)) = motion_0.y;
    uint2 _S257 = tid_0.xy;

#line 986
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S257);
    uint _S258 = _S174 + 1U;

#line 987
    uint _S259 = matIdx_0 + 1U;

#line 987
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S258, _S259, int(0), int(0)),_S257);

#line 987
    float transmission_1;

#line 987
    float3 sheenColVal_0;

#line 987
    float3 directDiffuse_2;
    if(fullGbuf_0)
    {
        uint _S260 = 3U * pixel_2;

#line 990
        *((&kernelContext_24)->normalsOut_0+_S260) = gbufNormal_0.x;
        uint _S261 = _S260 + 1U;

#line 991
        float _S262 = gbufNormal_0.y;

#line 991
        *((&kernelContext_24)->normalsOut_0+_S261) = _S262;
        uint _S263 = _S260 + 2U;

#line 992
        *((&kernelContext_24)->normalsOut_0+_S263) = gbufNormal_0.z;
        *((&kernelContext_24)->objectIds_0+pixel_2) = _S258;
        *((&kernelContext_24)->materialIds_0+pixel_2) = _S259;
        *((&kernelContext_24)->coverage_0+pixel_2) = 1.0f;
        if(needExtra_0)
        {

            float s0_0 = (&kernelContext_24)->vfaceSdf_0[i0_0];
            float s1_0 = (&kernelContext_24)->vfaceSdf_0[i1_0];
            float s2_1 = (&kernelContext_24)->vfaceSdf_0[i2_0];
            if(s0_0 >= 0.0f)
            {

#line 1002
                needUv_0 = s1_0 >= 0.0f;

#line 1002
            }
            else
            {

#line 1002
                needUv_0 = false;

#line 1002
            }

#line 1002
            if(needUv_0)
            {

#line 1002
                needUv_0 = s2_1 >= 0.0f;

#line 1002
            }
            else
            {

#line 1002
                needUv_0 = false;

#line 1002
            }

#line 1002
            if(needUv_0)
            {

#line 1002
                transmission_1 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 1002
            }
            else
            {

#line 1002
                transmission_1 = -1.0f;

#line 1002
            }


            float _S264 = d1_0.x;

#line 1005
            float _S265 = d2_0.x;

#line 1005
            float detT_0 = _S264 * d2_0.y - d1_0.y * _S265;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 1007
                sheenColVal_0 = (float3(_S264)  * e2_1 - float3(_S265)  * e1_1) / float3(detT_0) ;

#line 1007
            }
            else
            {

#line 1007
                sheenColVal_0 = _S217;

#line 1007
            }

            float3 tCand_0 = sheenColVal_0 - gbufNormal_0 * float3(dot(sheenColVal_0, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S262)) < 0.89999997615814209f)
                {

#line 1012
                    directDiffuse_2 = float3(0.0f, 1.0f, 0.0f);

#line 1012
                }
                else
                {

#line 1012
                    directDiffuse_2 = float3(1.0f, 0.0f, 0.0f);

#line 1012
                }

#line 1012
                sheenColVal_0 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;

#line 1010
            }
            else
            {

#line 1010
                sheenColVal_0 = tCand_0;

#line 1010
            }

#line 1015
            float3 strandTangent_0 = normalize(sheenColVal_0);

            *((&kernelContext_24)->uvSdfOut_0+_S260) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S261) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S263) = transmission_1;
            *((&kernelContext_24)->tangentOut_0+_S260) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S261) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S263) = strandTangent_0.z;

#line 996
        }

#line 988
    }

#line 1026
    if(skipLighting_0)
    {

#line 1027
        return;
    }

    float3 emission_2 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_2 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_1 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_2 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    if(texTrans_0 > 0U)
    {

#line 1034
        needUv_0 = transmission_2 > 0.0f;

#line 1034
    }
    else
    {

#line 1034
        needUv_0 = false;

#line 1034
    }

#line 1034
    if(needUv_0)
    {

#line 1034
        transmission_1 = clamp(transmission_2 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texTrans_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 1034
    }
    else
    {

#line 1034
        transmission_1 = transmission_2;

#line 1034
    }

#line 1043
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S266 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 1044
    float eta_2;
    if(outside_0)
    {

#line 1045
        eta_2 = ior_1;

#line 1045
    }
    else
    {

#line 1045
        eta_2 = 1.0f / ior_1;

#line 1045
    }

    thread float3 T_0;

#line 1047
    thread float3 B_0;
    float aniso_0 = clamp((&kernelContext_24)->materials_0[mi_1 + 32U], 0.0f, 1.0f);

#line 1048
    float alphaX_1;

#line 1048
    float2 ldUVdx_0;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        float _S267 = d2_0.y;

#line 1053
        float _S268 = d1_0.y;

#line 1053
        float detA_0 = d1_0.x * _S267 - d2_0.x * _S268;
        if((abs(detA_0)) > 9.99999968265522539e-21f)
        {

#line 1054
            sheenColVal_0 = (e1_1 * float3(_S267)  - e2_1 * float3(_S268) ) / float3(detA_0) ;

#line 1054
        }
        else
        {

#line 1054
            sheenColVal_0 = _S217;

#line 1054
        }
        float3 tgA_0 = sheenColVal_0 - n_7 * float3(dot(n_7, sheenColVal_0)) ;
        if((dot(tgA_0, tgA_0)) > 9.999999960041972e-13f)
        {
            float3 _S269 = normalize(tgA_0);

#line 1058
            T_0 = _S269;
            B_0 = cross(n_7, _S269);

#line 1056
        }
        else
        {

#line 1063
            basis_0(n_7, &T_0, &B_0);

#line 1056
        }

#line 1065
        float anisoRot_0 = (&kernelContext_24)->materials_0[mi_1 + 33U];
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S270 = float2(cs_0, sn_0);
        uint texAniso_0 = uint((&kernelContext_24)->materials_0[_S205]);
        if(texAniso_0 > 0U)
        {


            float3 aTex_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texAniso_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;
            float2 mapDir_0 = aTex_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S271 = mapDir_1.x;

#line 1080
                float _S272 = mapDir_1.y;

#line 1080
                ldUVdx_0 = float2(cs_0 * _S271 - sn_0 * _S272, sn_0 * _S271 + cs_0 * _S272);

#line 1077
            }
            else
            {

#line 1077
                ldUVdx_0 = _S270;

#line 1077
            }

#line 1077
            alphaX_1 = clamp(aniso_0 * aTex_0.z, 0.0f, 1.0f);

#line 1070
        }
        else
        {

#line 1070
            ldUVdx_0 = _S270;

#line 1070
            alphaX_1 = aniso_0;

#line 1070
        }

#line 1084
        float3 _S273 = normalize(float3(ldUVdx_0.x)  * T_0 + float3(ldUVdx_0.y)  * B_0);

#line 1084
        T_0 = _S273;
        B_0 = cross(n_7, _S273);

#line 1085
        alphaX_1 = max(mix(_S266, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1051
    }
    else
    {

#line 1091
        basis_0(n_7, &T_0, &B_0);

#line 1091
        alphaX_1 = _S266;

#line 1051
    }

#line 1093
    float _S274 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 1093
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S274);
    float fSel_1 = fresnelDielectric_0(_S274, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_2;
    (&surf_0)->alpha_1 = _S266;
    (&surf_0)->alphaX_0 = alphaX_1;
    (&surf_0)->alphaY_0 = _S266;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    float coatVal_0 = (&kernelContext_24)->materials_0[mi_1 + 15U];
    if(texCoat_0 > 0U)
    {

#line 1107
        needUv_0 = coatVal_0 > 0.0f;

#line 1107
    }
    else
    {

#line 1107
        needUv_0 = false;

#line 1107
    }

#line 1107
    float coatVal_1;

#line 1107
    if(needUv_0)
    {

#line 1107
        coatVal_1 = clamp(coatVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texCoat_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 1107
    }
    else
    {

#line 1107
        coatVal_1 = coatVal_0;

#line 1107
    }

#line 1116
    float coatRoughVal_0 = (&kernelContext_24)->materials_0[mi_1 + 16U];
    if(texCoatRough_0 > 0U)
    {

#line 1117
        needUv_0 = coatRoughVal_0 > 0.0f;

#line 1117
    }
    else
    {

#line 1117
        needUv_0 = false;

#line 1117
    }

#line 1117
    float coatRoughVal_1;

#line 1117
    if(needUv_0)
    {

#line 1117
        coatRoughVal_1 = clamp(coatRoughVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texCoatRough_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).y, 0.0f, 1.0f);

#line 1117
    }
    else
    {

#line 1117
        coatRoughVal_1 = coatRoughVal_0;

#line 1117
    }

#line 1126
    if(outside_0)
    {

#line 1126
        pixelAspect_0 = coatVal_1;

#line 1126
    }
    else
    {

#line 1126
        pixelAspect_0 = 0.0f;

#line 1126
    }

#line 1126
    (&surf_0)->coat_0 = pixelAspect_0;
    (&surf_0)->coatAlpha_0 = max(coatRoughVal_1 * coatRoughVal_1, 0.0010000000474974513f);
    (&surf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S274, 1.5f);
    float3 sheenColVal_1 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);
    if(texSheenCol_0 > 0U)
    {

#line 1130
        needUv_0 = any(sheenColVal_1 > (float3(0.0f) ));

#line 1130
    }
    else
    {

#line 1130
        needUv_0 = false;

#line 1130
    }

#line 1130
    if(needUv_0)
    {

#line 1130
        sheenColVal_0 = sheenColVal_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSheenCol_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 1130
    }
    else
    {

#line 1130
        sheenColVal_0 = sheenColVal_1;

#line 1130
    }

#line 1136
    if(outside_0)
    {

#line 1136
        ns_0 = sheenColVal_0;

#line 1136
    }
    else
    {

#line 1136
        ns_0 = _S217;

#line 1136
    }

#line 1136
    (&surf_0)->sheenColor_0 = ns_0;
    float _S275 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float sheenRoughVal_0 = (&kernelContext_24)->materials_0[mi_1 + 17U];
    if(texSheenRough_0 > 0U)
    {

#line 1139
        needUv_0 = sheenRoughVal_0 > 0.0f;

#line 1139
    }
    else
    {

#line 1139
        needUv_0 = false;

#line 1139
    }

#line 1139
    float sheenRoughVal_1;

#line 1139
    if(needUv_0)
    {

#line 1139
        sheenRoughVal_1 = sheenRoughVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSheenRough_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 1139
    }
    else
    {

#line 1139
        sheenRoughVal_1 = sheenRoughVal_0;

#line 1139
    }

#line 1145
    float _S276 = max(sheenRoughVal_1, 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S276 * _S276;
    if(_S275 > 0.0f)
    {

#line 1147
        float _S277 = sheenAlbedo_0(_S274, _S276, &kernelContext_24);

#line 1147
        pixelAspect_0 = _S275 * _S277;

#line 1147
    }
    else
    {

#line 1147
        pixelAspect_0 = 0.0f;

#line 1147
    }

#line 1147
    (&surf_0)->sheenP_0 = pixelAspect_0;

#line 1154
    thread array<SlotAccum_0, int(4)> slots_2;
    thread array<float3, int(8)> lightGroups_1;

#line 1155
    uint g_1 = 0U;
    for(;;)
    {

#line 1156
        if(g_1 < 8U)
        {
        }
        else
        {

#line 1156
            break;
        }

#line 1157
        lightGroups_1[g_1] = _S217;

#line 1156
        g_1 = g_1 + 1U;

#line 1156
    }

#line 1156
    uint li_0;

    if(writeLightingCompiled_0)
    {

#line 1158
        li_0 = 0U;

        for(;;)
        {

#line 1160
            if(li_0 < 4U)
            {
            }
            else
            {

#line 1160
                break;
            }

#line 1160
            uint _S278 = li_0;

            (&slots_2[_S278])->u_3 = _S217;
            (&slots_2[_S278])->w_4 = 0.0f;
            (&slots_2[_S278])->wr_0 = 0.0f;
            (&slots_2[_S278])->s_6 = _S217;
            (&slots_2[_S278])->wdWi_0 = _S217;
            (&slots_2[_S278])->wdLit_0 = 0.0f;

#line 1160
            li_0 = li_0 + 1U;

#line 1160
        }

#line 1158
    }

#line 1172
    if(hasSmoothNormals_0)
    {

#line 1172
        ns_0 = shadingPointOffset_0(p_5, _S193, _S196, _S199, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 1172
    }
    else
    {

#line 1172
        ns_0 = p_5;

#line 1172
    }

#line 1172
    float3 _S279 = float3(9.9999997473787516e-05f) ;
    float3 _S280 = ns_0 + bg_0 * _S279;

#line 1173
    uint _S281 = recvMask_0(_S174, &kernelContext_24);



    uint _S282 = (&kernelContext_24)->params_0[5U];

#line 1177
    li_0 = 0U;

#line 1177
    directDiffuse_2 = _S217;

#line 1177
    float3 specular_3 = _S217;

#line 1177
    float visTotal_2 = 0.0f;

#line 1177
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 1178
        if(li_0 < _S282)
        {
        }
        else
        {

#line 1178
            break;
        }
        uint o_9 = li_0 * 20U;
        uint kind_0 = (&kernelContext_24)->lights_0[o_9];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 1183
            needUv_0 = !writeLighting_0;

#line 1183
        }
        else
        {

#line 1183
            needUv_0 = false;

#line 1183
        }

#line 1183
        if(needUv_0)
        {

#line 1184
            li_0 = li_0 + 1U;

#line 1178
            continue;
        }

#line 1185
        if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S281) == 0U)
        {

#line 1186
            li_0 = li_0 + 1U;

#line 1178
            continue;
        }

#line 1188
        float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));
        float lRadius_0 = (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 16U])));



        bool _S283 = kind_0 == 1U;

#line 1194
        if(_S283)
        {

#line 1194
            isVolWater_0 = true;

#line 1194
        }
        else
        {

#line 1194
            isVolWater_0 = virt_0;

#line 1194
        }

#line 1194
        if(isVolWater_0)
        {
            float3 wi_2 = - normalize(vec_0);
            if(_S283)
            {

#line 1197
                inWater_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 1197
            }
            else
            {

#line 1197
                inWater_0 = false;

#line 1197
            }

#line 1197
            if(inWater_0)
            {
                float2 bnL_0 = stBlueNoise2_0(_S257, (&kernelContext_24)->params_0[4U], 64U + li_0);

                float cosT_1 = mix(cos(min(lRadius_0, 1.5697963237762451f)), 1.0f, bnL_0.x);
                float sinT_0 = sqrt(max(1.0f - cosT_1 * cosT_1, 0.0f));
                float phi_0 = 6.2831854820251465f * bnL_0.y;
                thread float3 lt_0;

#line 1204
                thread float3 lb_0;
                basis_0(wi_2, &lt_0, &lb_0);

#line 1205
                wi_1 = normalize(lt_0 * float3((cos(phi_0) * sinT_0))  + lb_0 * float3((sin(phi_0) * sinT_0))  + wi_2 * float3(cosT_1) );

#line 1197
            }
            else
            {

#line 1197
                wi_1 = wi_2;

#line 1197
            }

#line 1197
            dist_0 = 1.00000001504746622e+30f;

#line 1197
            liRad_0 = col_0;

#line 1194
        }
        else
        {

#line 1213
            float3 toL_0 = vec_0 - p_5;
            float _S284 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S284);
            float3 wi_3 = toL_0 / float3(dist_1) ;
            if(lRadius_0 > 9.9999997473787516e-06f)
            {

#line 1217
                inWater_0 = dist_1 > lRadius_0;

#line 1217
            }
            else
            {

#line 1217
                inWater_0 = false;

#line 1217
            }

#line 1217
            if(inWater_0)
            {
                float2 bnL_1 = stBlueNoise2_0(_S257, (&kernelContext_24)->params_0[4U], 64U + li_0);
                float r_6 = lRadius_0 * sqrt(bnL_1.x);
                float phi_1 = 6.2831854820251465f * bnL_1.y;
                thread float3 lt_1;

#line 1222
                thread float3 lb_1;
                basis_0(wi_3, &lt_1, &lb_1);

                float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_1))  + lb_1 * float3(sin(phi_1)) ) * float3(r_6)  - p_5;

                float dist_2 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 1227
                wi_1 = toS_0 / float3(dist_2) ;

#line 1227
                dist_0 = dist_2;

#line 1217
            }
            else
            {

#line 1217
                wi_1 = wi_3;

#line 1217
                dist_0 = dist_1;

#line 1217
            }

#line 1230
            float3 liRad_1 = col_0 / float3(_S284) ;
            uint _S285 = o_9 + 15U;

#line 1231
            if((&kernelContext_24)->lights_0[_S285] != 0U)
            {

#line 1231
                float _S286 = iesFactor_0((&kernelContext_24)->lights_0[_S285] - 1U, - wi_1, &kernelContext_24);

#line 1231
                liRad_0 = liRad_1 * float3(_S286) ;

#line 1231
            }
            else
            {

#line 1231
                liRad_0 = liRad_1;

#line 1231
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - wi_1) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 1236
                directDiffuse_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 1233
            }
            else
            {

#line 1233
                directDiffuse_1 = liRad_0;

#line 1233
            }

#line 1233
            liRad_0 = directDiffuse_1;

#line 1194
        }

#line 1240
        float c_2 = dot(n_7, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S241)
        {

#line 1242
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 1242
        }
        else
        {

#line 1242
            cWrap_0 = max(c_2, 0.0f);

#line 1242
        }
        if(_S241)
        {

#line 1243
            inWater_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 1243
        }
        else
        {

#line 1243
            inWater_0 = false;

#line 1243
        }

#line 1243
        if(inWater_0)
        {

#line 1243
            hasSssVol_0 = outside_0;

#line 1243
        }
        else
        {

#line 1243
            hasSssVol_0 = false;

#line 1243
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S287 = c_2 > 0.0f;

#line 1245
        if(_S287)
        {

#line 1245
            hasTexturedRM_0 = true;

#line 1245
        }
        else
        {

#line 1245
            if(hasSssVol_0)
            {

#line 1245
                hasTexturedRM_0 = cWrap_0 > 0.0f;

#line 1245
            }
            else
            {

#line 1245
                hasTexturedRM_0 = false;

#line 1245
            }

#line 1245
        }

#line 1245
        if(hasTexturedRM_0)
        {

#line 1245
            float _S288 = shadowTransmittance_0(_S280, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


            thread Lobes_0 l_2;
            (&l_2)->diffuse_0 = _S217;
            (&l_2)->specular_0 = _S217;
            if(_S287)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 1253
                thread Surface_0 _S289 = surf_0;

#line 1253
                Lobes_0 _S290 = evalLobes_0(&_S289, woL_1, wiL_1, &kernelContext_24);
                l_2 = _S290;

#line 1251
            }

#line 1256
            if(hasSssVol_0)
            {

#line 1256
                inWater_1 = cWrap_0 > 0.0f;

#line 1256
            }
            else
            {

#line 1256
                inWater_1 = false;

#line 1256
            }

#line 1256
            if(inWater_1)
            {

                (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S230, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_1 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_1) );

#line 1256
            }

#line 1261
            float3 cd_0 = (&l_2)->diffuse_0 * liRad_0;
            float3 cs_1 = (&l_2)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 1263
                float3 _S291 = float3(_S288) ;

                float3 directDiffuse_3 = directDiffuse_2 + cd_0 * _S291;
                float3 specular_4 = specular_3 + cs_1 * _S291;
                if(writeLightingCompiled_0)
                {

#line 1267
                    _S153 = writeLighting_0;

#line 1267
                }
                else
                {

#line 1267
                    _S153 = false;

#line 1267
                }

#line 1267
                if(_S153)
                {

#line 1268
                    lightGroups_1[(&kernelContext_24)->lights_0[o_9 + 17U] & 7U] = lightGroups_1[(&kernelContext_24)->lights_0[o_9 + 17U] & 7U] + (cd_0 + cs_1) * _S291;

#line 1267
                }

#line 1267
                directDiffuse_1 = directDiffuse_3;

#line 1267
                specular_2 = specular_4;

#line 1263
            }
            else
            {

#line 1263
                directDiffuse_1 = directDiffuse_2;

#line 1263
                specular_2 = specular_3;

#line 1263
            }

#line 1270
            if(writeLightingCompiled_0)
            {

#line 1270
                _S153 = writeLighting_0;

#line 1270
            }
            else
            {

#line 1270
                _S153 = false;

#line 1270
            }

#line 1270
            if(_S153)
            {

#line 1270
                _S154 = _S287;

#line 1270
            }
            else
            {

#line 1270
                _S154 = false;

#line 1270
            }

#line 1270
            if(_S154)
            {
                if(virt_0)
                {

#line 1272
                    visLit_1 = 0.0f;

#line 1272
                }
                else
                {

#line 1272
                    visLit_1 = lum_0(cd_0 + cs_1);

#line 1272
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S288 * visLit_1;

#line 1274
                float3 _S292 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S292, cs_1 / _S292, wi_1, _S288, _S288 * c_2);

#line 1275
                visTotal_1 = visTotal_3;

#line 1275
                visLit_1 = visLit_3;

#line 1270
            }
            else
            {

#line 1270
                visTotal_1 = visTotal_2;

#line 1270
                visLit_1 = visLit_2;

#line 1270
            }

#line 1245
        }
        else
        {

#line 1245
            directDiffuse_1 = directDiffuse_2;

#line 1245
            specular_2 = specular_3;

#line 1245
            visTotal_1 = visTotal_2;

#line 1245
            visLit_1 = visLit_2;

#line 1245
        }

#line 1245
        directDiffuse_2 = directDiffuse_1;

#line 1245
        specular_3 = specular_2;

#line 1245
        visTotal_2 = visTotal_1;

#line 1245
        visLit_2 = visLit_1;

#line 1178
        li_0 = li_0 + 1U;

#line 1178
    }

#line 1281
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 1281
    float visRatio_0;

#line 1281
    float3 curOrg_0;

#line 1281
    float3 waterBodyColor_0;

#line 1281
    uint layer_1;

#line 1281
    uint sli_0;
    if(emitterCount_0 > 0U)
    {

        if(emitterCount_0 <= 8U)
        {

#line 1285
            needUv_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

#line 1285
        }
        else
        {

#line 1285
            needUv_0 = false;

#line 1285
        }

#line 1285
        if(needUv_0)
        {

            uint _S293 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1288
            uint _S294 = max(_S293, 1U);
            float _S295 = 1.0f / float(_S294);

#line 1289
            layer_1 = 0U;
            for(;;)
            {

#line 1290
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1290
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S281) == 0U)
                {

#line 1294
                    layer_1 = layer_1 + 1U;

#line 1290
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S296 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S297 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S298 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1300
                sli_0 = 0U;

#line 1300
                directDiffuse_1 = directDiffuse_2;

#line 1300
                specular_2 = specular_3;

#line 1300
                cWrap_0 = visTotal_2;

#line 1300
                visLit_1 = visLit_2;

                for(;;)
                {

#line 1302
                    if(sli_0 < _S294)
                    {
                    }
                    else
                    {

#line 1302
                        break;
                    }
                    float2 bn_0 = stBlueNoise2_0(_S257, (&kernelContext_24)->params_0[4U], layer_1 * 8U + sli_0);

                    float u2_0 = bn_0.y;
                    float su_0 = sqrt(bn_0.x);

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_5;
                    float _S299 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_3 = sqrt(_S299);
                    float3 wi_4 = toL_1 / float3(dist_3) ;
                    float cosi_1 = dot(n_7, wi_4);
                    float cosl_0 = abs(dot(_S298, wi_4));
                    uint _S300 = e_0 + 15U;

#line 1315
                    float sp_0 = areaSpreadFactor_0(cosl_0, (&kernelContext_24)->emitters_0[_S300]);
                    if(cosi_1 > 0.0f)
                    {

#line 1316
                        needUv_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1316
                    }
                    else
                    {

#line 1316
                        needUv_0 = false;

#line 1316
                    }

#line 1316
                    if(needUv_0)
                    {

#line 1316
                        isVolWater_0 = sp_0 > 0.0f;

#line 1316
                    }
                    else
                    {

#line 1316
                        isVolWater_0 = false;

#line 1316
                    }

#line 1316
                    if(isVolWater_0)
                    {

#line 1316
                        float _S301 = shadowTransmittance_0(_S280, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_1);

#line 1319
                        thread Surface_0 _S302 = surf_0;

#line 1319
                        Lobes_0 _S303 = evalLobes_0(&_S302, woL_1, wiL_2, &kernelContext_24);

#line 1319
                        float3 _S304 = float3((_S297 * cosl_0 * sp_0 / _S299 * _S295)) ;


                        float3 cd_1 = _S303.diffuse_0 * _S296 * _S304;
                        float3 cs_2 = _S303.specular_0 * _S296 * _S304;
                        if(_S301 > 0.0f)
                        {

#line 1324
                            float3 _S305 = float3(_S301) ;

                            float3 directDiffuse_4 = directDiffuse_1 + cd_1 * _S305;
                            float3 specular_5 = specular_2 + cs_2 * _S305;
                            if(writeLightingCompiled_0)
                            {

#line 1328
                                inWater_0 = writeLighting_0;

#line 1328
                            }
                            else
                            {

#line 1328
                                inWater_0 = false;

#line 1328
                            }

#line 1328
                            if(inWater_0)
                            {

#line 1329
                                lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S300])] = lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S300])] + (cd_1 + cs_2) * _S305;

#line 1328
                            }

#line 1328
                            curOrg_0 = directDiffuse_4;

#line 1328
                            waterBodyColor_0 = specular_5;

#line 1324
                        }
                        else
                        {

#line 1324
                            curOrg_0 = directDiffuse_1;

#line 1324
                            waterBodyColor_0 = specular_2;

#line 1324
                        }

#line 1331
                        if(writeLightingCompiled_0)
                        {

#line 1331
                            inWater_0 = writeLighting_0;

#line 1331
                        }
                        else
                        {

#line 1331
                            inWater_0 = false;

#line 1331
                        }

#line 1331
                        if(inWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_2);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S301 * vv_0;

#line 1335
                            float3 _S306 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S306, cs_2 / _S306, wi_4, _S301, _S301 * cosi_1);

#line 1336
                            visTotal_1 = visTotal_4;

#line 1336
                            visRatio_0 = visLit_4;

#line 1331
                        }
                        else
                        {

#line 1331
                            visTotal_1 = cWrap_0;

#line 1331
                            visRatio_0 = visLit_1;

#line 1331
                        }

#line 1331
                        directDiffuse_1 = curOrg_0;

#line 1331
                        specular_2 = waterBodyColor_0;

#line 1331
                        cWrap_0 = visTotal_1;

#line 1331
                        visLit_1 = visRatio_0;

#line 1316
                    }

#line 1302
                    sli_0 = sli_0 + 1U;

#line 1302
                }

#line 1302
                directDiffuse_2 = directDiffuse_1;

#line 1302
                specular_3 = specular_2;

#line 1302
                visTotal_2 = cWrap_0;

#line 1302
                visLit_2 = visLit_1;

#line 1290
                layer_1 = layer_1 + 1U;

#line 1290
            }

#line 1285
        }
        else
        {

#line 1345
            uint _S307 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S308 = 1.0f / float(_S307);

#line 1346
            layer_1 = 0U;
            for(;;)
            {

#line 1347
                if(layer_1 < _S307)
                {
                }
                else
                {

#line 1347
                    break;
                }
                uint _S309 = layer_1 * 2U;
                float2 bn1_0 = stBlueNoise2_0(_S257, (&kernelContext_24)->params_0[4U], _S309 + 1U);

                float u1_0 = bn1_0.x;
                float u2_1 = bn1_0.y;

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, stBlueNoise2_0(_S257, (&kernelContext_24)->params_0[4U], _S309).x) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S281) == 0U)
                {

#line 1357
                    layer_1 = layer_1 + 1U;

#line 1347
                    continue;
                }

#line 1358
                float3 a_5 = float3((&kernelContext_24)->emitters_0[e_1], (&kernelContext_24)->emitters_0[e_1 + 1U], (&kernelContext_24)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_24)->emitters_0[e_1 + 3U], (&kernelContext_24)->emitters_0[e_1 + 4U], (&kernelContext_24)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_24)->emitters_0[e_1 + 6U], (&kernelContext_24)->emitters_0[e_1 + 7U], (&kernelContext_24)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_24)->emitters_0[e_1 + 9U], (&kernelContext_24)->emitters_0[e_1 + 10U], (&kernelContext_24)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_24)->emitters_0[e_1 + 12U];
                float _S310 = max((&kernelContext_24)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_5;
                float _S311 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_4 = sqrt(_S311);
                float3 wi_5 = toL_2 / float3(dist_4) ;
                float cosi_2 = dot(n_7, wi_5);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_5));
                uint _S312 = e_1 + 15U;

#line 1373
                float sp_1 = areaSpreadFactor_0(cosl_1, (&kernelContext_24)->emitters_0[_S312]);
                if(cosi_2 > 0.0f)
                {

#line 1374
                    needUv_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1374
                }
                else
                {

#line 1374
                    needUv_0 = false;

#line 1374
                }

#line 1374
                if(needUv_0)
                {

#line 1374
                    isVolWater_0 = sp_1 > 0.0f;

#line 1374
                }
                else
                {

#line 1374
                    isVolWater_0 = false;

#line 1374
                }

#line 1374
                if(isVolWater_0)
                {

#line 1374
                    float _S313 = shadowTransmittance_0(_S280, wi_5, dist_4 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_5, T_0), dot(wi_5, B_0), cosi_2);

#line 1377
                    thread Surface_0 _S314 = surf_0;

#line 1377
                    Lobes_0 _S315 = evalLobes_0(&_S314, woL_1, wiL_3, &kernelContext_24);

#line 1377
                    float3 _S316 = float3((area_0 * cosl_1 * sp_1 / (_S311 * _S310) * _S308)) ;


                    float3 cd_2 = _S315.diffuse_0 * le_0 * _S316;
                    float3 cs_3 = _S315.specular_0 * le_0 * _S316;
                    if(_S313 > 0.0f)
                    {

#line 1382
                        float3 _S317 = float3(_S313) ;

                        float3 directDiffuse_5 = directDiffuse_2 + cd_2 * _S317;
                        float3 specular_6 = specular_3 + cs_3 * _S317;
                        if(writeLightingCompiled_0)
                        {

#line 1386
                            inWater_0 = writeLighting_0;

#line 1386
                        }
                        else
                        {

#line 1386
                            inWater_0 = false;

#line 1386
                        }

#line 1386
                        if(inWater_0)
                        {

#line 1387
                            lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S312])] = lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S312])] + (cd_2 + cs_3) * _S317;

#line 1386
                        }

#line 1386
                        directDiffuse_1 = directDiffuse_5;

#line 1386
                        specular_2 = specular_6;

#line 1382
                    }
                    else
                    {

#line 1382
                        directDiffuse_1 = directDiffuse_2;

#line 1382
                        specular_2 = specular_3;

#line 1382
                    }

#line 1389
                    if(writeLightingCompiled_0)
                    {

#line 1389
                        inWater_0 = writeLighting_0;

#line 1389
                    }
                    else
                    {

#line 1389
                        inWater_0 = false;

#line 1389
                    }

#line 1389
                    if(inWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S313 * vv_1;

#line 1393
                        float3 _S318 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S318, cs_3 / _S318, wi_5, _S313, _S313 * cosi_2);

#line 1394
                        cWrap_0 = visTotal_5;

#line 1394
                        visLit_1 = visLit_5;

#line 1389
                    }
                    else
                    {

#line 1389
                        cWrap_0 = visTotal_2;

#line 1389
                        visLit_1 = visLit_2;

#line 1389
                    }

#line 1374
                }
                else
                {

#line 1374
                    directDiffuse_1 = directDiffuse_2;

#line 1374
                    specular_2 = specular_3;

#line 1374
                    cWrap_0 = visTotal_2;

#line 1374
                    visLit_1 = visLit_2;

#line 1374
                }

#line 1374
                directDiffuse_2 = directDiffuse_1;

#line 1374
                specular_3 = specular_2;

#line 1374
                visTotal_2 = cWrap_0;

#line 1374
                visLit_2 = visLit_1;

#line 1347
                layer_1 = layer_1 + 1U;

#line 1347
            }

#line 1285
        }

#line 1282
    }

#line 1282
    float _S319 = pf_0(46U, &kernelContext_24);

#line 1403
    bool _S320 = _S319 > 0.0f;

#line 1403
    if(_S320)
    {

#line 1403
        if(hasEnv_0)
        {

#line 1403
            needUv_0 = true;

#line 1403
        }
        else
        {

#line 1403
            needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1403
        }

#line 1403
    }
    else
    {

#line 1403
        needUv_0 = false;

#line 1403
    }

#line 1403
    if(needUv_0)
    {

        if(hasEnv_0)
        {

#line 1406
            float3 _S321 = envRadiance_0(n_7, &kernelContext_24);

#line 1406
            float3 _S322 = float3(0.5f)  * _S321;

#line 1406
            float3 _S323 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1406
            float3 _S324 = float3(0.25f) ;

#line 1406
            float3 _S325 = _S322 + _S324 * _S323;

#line 1406
            float3 _S326 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1406
            directDiffuse_1 = _S325 + _S324 * _S326;

#line 1406
        }
        else
        {

#line 1406
            directDiffuse_1 = sky_0;

#line 1406
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1409
            float3 _S327 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1409
            specular_2 = _S327;

#line 1409
        }
        else
        {

#line 1409
            specular_2 = sky_0;

#line 1409
        }

        float3 kS_0 = clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_2) ), _S274) * float3((1.0f - rough_1 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S217, _S230);
        float3 kD_1 = float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1))) ;

#line 1412
        float3 _S328 = float3(_S319) ;
        float3 _S329 = _S328 * kD_1 * albedo_2 * directDiffuse_1;
        float3 specular_7 = specular_3 + _S328 * kS_0 * specular_2;
        if(writeLightingCompiled_0)
        {

#line 1415
            needUv_0 = writeLighting_0;

#line 1415
        }
        else
        {

#line 1415
            needUv_0 = false;

#line 1415
        }

#line 1415
        if(needUv_0)
        {

#line 1416
            lightGroups_1[0U] = lightGroups_1[0U] + _S328 * (kD_1 * albedo_2 * directDiffuse_1 + kS_0 * specular_2);

#line 1415
        }

#line 1415
        directDiffuse_1 = _S329;

#line 1415
        specular_3 = specular_7;

#line 1403
    }
    else
    {

#line 1403
        directDiffuse_1 = _S217;

#line 1403
    }

#line 1403
    float3 emission_3;

#line 1425
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1427
            isVolWater_0 = outside_0;

#line 1427
        }
        else
        {

#line 1427
            isVolWater_0 = false;

#line 1427
        }


        if(_S319 <= 0.0f)
        {

#line 1430
            needUv_0 = !isVolWater_0;

#line 1430
        }
        else
        {

#line 1430
            needUv_0 = false;

#line 1430
        }

#line 1430
        if(needUv_0)
        {

#line 1430
            if(hasEnv_0)
            {

#line 1430
                needUv_0 = true;

#line 1430
            }
            else
            {

#line 1430
                needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1430
            }

#line 1430
        }
        else
        {

#line 1430
            needUv_0 = false;

#line 1430
        }

#line 1430
        if(needUv_0)
        {

            if(hasEnv_0)
            {

#line 1433
                float3 _S330 = envRadiance_0(n_7, &kernelContext_24);

#line 1433
                float3 _S331 = float3(0.5f)  * _S330;

#line 1433
                float3 _S332 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1433
                float3 _S333 = float3(0.25f) ;

#line 1433
                float3 _S334 = _S331 + _S333 * _S332;

#line 1433
                float3 _S335 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1433
                specular_2 = _S334 + _S333 * _S335;

#line 1433
            }
            else
            {

#line 1433
                specular_2 = sky_0;

#line 1433
            }

#line 1433
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1430
        }

#line 1430
        float3 _S336 = float3(primOp_2) ;

#line 1438
        float3 directDiffuse_6 = directDiffuse_2 * _S336;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S336;
        float3 specular_8 = specular_3 * _S336;
        float3 emission_4 = emission_2 * _S336;
        float3 _S337 = float3((1.0f - primOp_2)) ;
        float3 _S338 = p_5 + _S169 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S339 = hitT_0;



        if(isVolWater_0)
        {

#line 1448
            pixelAspect_0 = 1.0f;

#line 1448
        }
        else
        {

#line 1448
            pixelAspect_0 = 0.0f;

#line 1448
        }

#line 1448
        float3 _S340 = float3(0.34000000357627869f) ;

#line 1448
        float3 _S341 = float3(0.05000000074505806f) ;

        float3 _S342 = ((_S230 - volAbs_0) * _S340 + _S341) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1452
            layer_1 = 0U;

            for(;;)
            {

#line 1454
                if(layer_1 < _S282)
                {
                }
                else
                {

#line 1454
                    specular_2 = _S217;

#line 1454
                    break;
                }
                uint so_0 = layer_1 * 20U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S343 = sWi_0.y;

#line 1460
                    if(_S343 > 0.0f)
                    {

#line 1460
                        float _S344 = shadowTransmittance_0(p_5 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1460
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S343 * _S344)) , _S217, float3(0.2800000011920929f) );

#line 1460
                    }
                    else
                    {

#line 1460
                        specular_2 = _S217;

#line 1460
                    }

#line 1466
                    break;
                }

#line 1454
                layer_1 = layer_1 + 1U;

#line 1454
            }

#line 1452
        }
        else
        {

#line 1452
            specular_2 = _S217;

#line 1452
        }

#line 1470
        if(hasEnv_0)
        {

#line 1470
            float3 _S345 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1470
            bg_0 = _S345;

#line 1470
        }
        else
        {

#line 1470
            bg_0 = sky_0;

#line 1470
        }

#line 1470
        float3 _S346 = float3(0.045000001788139343f) ;

#line 1470
        float3 _S347 = volAbs_0 * (_S346 * bg_0 + specular_2);
        thread float3 lOrgX_0;

#line 1471
        thread float3 lCamDirX_0;

#line 1471
        float3 _S348 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S158, _S159, _S162, aspect_3, isOrtho_1, &lOrgX_0, &lCamDirX_0, &kernelContext_24);

#line 1471
        thread float3 lOrgY_0;

#line 1471
        thread float3 lCamDirY_0;

#line 1471
        float3 _S349 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S158, _S159, _S162, aspect_3, isOrtho_1, &lOrgY_0, &lCamDirY_0, &kernelContext_24);

#line 1471
        curOrg_0 = _S338;

#line 1471
        inWater_0 = isVolWater_0;

#line 1471
        waterBodyColor_0 = _S347;

#line 1471
        hasSssVol_0 = isVolWater_0;

#line 1471
        float3 waterSigmaA_0 = _S342;

#line 1471
        cWrap_0 = pixelAspect_0;

#line 1471
        visLit_1 = rough_1;

#line 1471
        visTotal_1 = metallic_2;

#line 1471
        hasTexturedRM_0 = _S234;

#line 1471
        layer_1 = 0U;

#line 1471
        float3 remain_0 = _S337;

#line 1471
        directDiffuse_1 = indirectDiffuse_1;

#line 1471
        emission_3 = emission_4;

#line 1471
        visRatio_0 = _S339;

#line 1471
        directDiffuse_2 = directDiffuse_6;

#line 1471
        specular_3 = specular_8;



        for(;;)
        {

#line 1475
            if(layer_1 < 4U)
            {

#line 1475
                needUv_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1475
            }
            else
            {

#line 1475
                needUv_0 = false;

#line 1475
            }

#line 1475
            if(needUv_0)
            {
            }
            else
            {

#line 1475
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S169;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_24)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1484
                bool _S350 = ((&cq_0)->next());

#line 1484
                if(_S350)
                {
                }
                else
                {

#line 1484
                    break;
                }

#line 1484
            }
            uint _S351 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1485
            if(_S351 != 1U)
            {
                if(inWater_0)
                {

#line 1487
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1487
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1494
                            float3 _S352 = envRadiance_0(_S169, &kernelContext_24);

#line 1494
                            bg_0 = _S352;

#line 1494
                        }
                        else
                        {

#line 1494
                            bg_0 = sky_0;

#line 1494
                        }

#line 1494
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1492
                    }

#line 1487
                }

#line 1496
                if(!hasSssVol_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S257);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S257);

#line 1499
                    cWrap_0 = 0.0f;

#line 1496
                }

#line 1502
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visRatio_0 + stepT_0;

#line 1509
            float3 _S353 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S169 * _S353;
            float3 _S354 = lP_0 + _S169 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

            uint lInst_0 = lInstIdx_0 * 16U;
            uint lVo_0 = (&kernelContext_24)->instances_0[lInst_0];
            uint lTri_0 = (&kernelContext_24)->instances_0[lInst_0 + 1U] + 3U * lPrim_0;
            uint lMatIdx_0 = (&kernelContext_24)->instances_0[lInst_0 + 2U];
            uint lMi_0 = lMatIdx_0 * 44U;
            uint li0_0 = (&kernelContext_24)->indices_0[lTri_0] + lVo_0;
            uint li1_0 = (&kernelContext_24)->indices_0[lTri_0 + 1U] + lVo_0;
            uint li2_0 = (&kernelContext_24)->indices_0[lTri_0 + 2U] + lVo_0;
            float lb1_0 = lBary_0.x;
            float lb2_0 = lBary_0.y;
            float lb0_0 = 1.0f - lb1_0 - lb2_0;

            uint _S355 = 8U * li0_0;

#line 1525
            float2 luv0_0 = float2((&kernelContext_24)->uvs_0[_S355], (&kernelContext_24)->uvs_0[_S355 + 1U]);
            uint _S356 = 8U * li1_0;
            uint _S357 = 8U * li2_0;
            float2 ld1_0 = float2((&kernelContext_24)->uvs_0[_S356], (&kernelContext_24)->uvs_0[_S356 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_24)->uvs_0[_S357], (&kernelContext_24)->uvs_0[_S357 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_24)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1534
                isVolWater_0 = opL_0 > 0.0f;

#line 1534
            }
            else
            {

#line 1534
                isVolWater_0 = false;

#line 1534
            }

#line 1534
            float opL_1;

#line 1534
            if(isVolWater_0)
            {

#line 1534
                opL_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1534
            }
            else
            {

#line 1534
                opL_1 = opL_0;

#line 1534
            }

#line 1540
            float opL_2 = clamp(opL_1, 0.0f, 1.0f);
            if(opL_2 < 0.004999999888241291f)
            {

#line 1475
                uint _S358 = layer_1 + 1U;

#line 1475
                curOrg_0 = _S354;

#line 1475
                layer_1 = _S358;

#line 1475
                visRatio_0 = curT_0;

#line 1475
                continue;
            }

#line 1475
            float3 remain_1;

#line 1475
            float3 indirectDiffuse_2;

#line 1544
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S353);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S230 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1549
                inWater_1 = false;

#line 1549
                remain_1 = remain_2;

#line 1549
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1544
            }
            else
            {

#line 1544
                inWater_1 = inWater_0;

#line 1544
                remain_1 = remain_0;

#line 1544
                indirectDiffuse_2 = directDiffuse_1;

#line 1544
            }

#line 1553
            uint _S359 = lInst_0 + 4U;

#line 1553
            float3 _S360 = vertexPos_0(li0_0, &kernelContext_24);

#line 1553
            float3 _S361 = transformPoint_0(_S359, _S360, &kernelContext_24);

#line 1553
            float3 _S362 = vertexPos_0(li1_0, &kernelContext_24);

#line 1553
            float3 _S363 = transformPoint_0(_S359, _S362, &kernelContext_24);

#line 1553
            float3 _S364 = vertexPos_0(li2_0, &kernelContext_24);

#line 1553
            float3 _S365 = transformPoint_0(_S359, _S364, &kernelContext_24);


            float3 le1_0 = _S363 - _S361;
            float3 le2_0 = _S365 - _S361;

            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1562
            float2 ldUVdy_0;

#line 1562
            float2 lTexRM_0;


            if((((lTexBase_0 | lTexMR_0) | lTexEm_0) | lTexNm_0) != 0U)
            {
                thread float ltX_0;
                thread float2 lbX_0;
                bool lokX_0 = intersectTriPlane_0(lOrgX_0, _S348, _S361, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1567
                thread float ltY_0;
                thread float2 lbY_0;

                bool lokY_0 = intersectTriPlane_0(lOrgY_0, _S349, _S361, le1_0, le2_0, &ltY_0, &lbY_0);
                if(lokX_0)
                {

#line 1571
                    ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1571
                }
                else
                {

#line 1571
                    ldUVdx_0 = _S206;

#line 1571
                }
                if(lokY_0)
                {

#line 1572
                    ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1572
                }
                else
                {

#line 1572
                    ldUVdy_0 = _S206;

#line 1572
                }
                float llx_0 = length(ldUVdx_0);
                if(llx_0 > 0.5f)
                {

#line 1574
                    lTexRM_0 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1574
                }
                else
                {

#line 1574
                    lTexRM_0 = ldUVdx_0;

#line 1574
                }
                float lly_0 = length(ldUVdy_0);

#line 1575
                float2 ldUVdy_1;
                if(lly_0 > 0.5f)
                {

#line 1576
                    ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1576
                }
                else
                {

#line 1576
                    ldUVdy_1 = ldUVdy_0;

#line 1576
                }

#line 1576
                ldUVdx_0 = lTexRM_0;

#line 1576
                ldUVdy_0 = ldUVdy_1;

#line 1565
            }
            else
            {

#line 1565
                ldUVdx_0 = _S206;

#line 1565
                ldUVdy_0 = _S206;

#line 1565
            }

#line 1579
            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S169)) <= 0.0f;

#line 1580
            float3 lNout_0;
            if(lOut_0)
            {

#line 1581
                lNout_0 = lNg_0;

#line 1581
            }
            else
            {

#line 1581
                lNout_0 = - lNg_0;

#line 1581
            }

#line 1581
            float3 _S366 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S367 = float3(lb0_0)  * _S366;

#line 1583
            float3 _S368 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1583
            float3 _S369 = _S367 + float3(lb1_0)  * _S368;

#line 1583
            float3 _S370 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1583
            float3 lNsObj_0 = _S369 + float3(lb2_0)  * _S370;

#line 1583
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1584
                float3 _S371 = transformNormal_0(_S359, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S371);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1587
                    lNs_0 = - lNs_1;

#line 1587
                }
                else
                {

#line 1587
                    lNs_0 = lNs_1;

#line 1587
                }

#line 1584
            }
            else
            {

#line 1584
                lNs_0 = lNg_0;

#line 1584
            }

#line 1584
            float3 lN_0;

#line 1590
            if(lOut_0)
            {

#line 1590
                lN_0 = lNs_0;

#line 1590
            }
            else
            {

#line 1590
                lN_0 = - lNs_0;

#line 1590
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);

#line 1593
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1596
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1596
            }
            else
            {

#line 1596
                lAlb_1 = lAlb_0;

#line 1596
            }

            if(lTexMR_0 > 0U)
            {

#line 1598
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).yz;

#line 1598
            }
            else
            {

#line 1598
                lTexRM_0 = _S229;

#line 1598
            }

#line 1598
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1600
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1600
            }
            else
            {

#line 1600
                lTexEmCol_0 = _S230;

#line 1600
            }

#line 1600
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S372 = ld1_0.x;

#line 1604
                float _S373 = ld2_0.y;

#line 1604
                float _S374 = ld2_0.x;

#line 1604
                float _S375 = ld1_0.y;

#line 1604
                float detL_0 = _S372 * _S373 - _S374 * _S375;

#line 1604
                float3 _S376 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S373)  - le2_0 * float3(_S375) ) / _S376;
                float3 dPdvL_0 = (le2_0 * float3(_S372)  - le1_0 * float3(_S374) ) / _S376;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1608
                    _S153 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1608
                }
                else
                {

#line 1608
                    _S153 = false;

#line 1608
                }

#line 1608
                if(_S153)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1612
                        lN_1 = - btL_0;

#line 1612
                    }
                    else
                    {

#line 1612
                        lN_1 = btL_0;

#line 1612
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S377 = lMi_0 + 14U;

#line 1615
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S377]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S377]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1616
                        bg_0 = lNs_2;

#line 1616
                    }
                    else
                    {

#line 1616
                        bg_0 = - lNs_2;

#line 1616
                    }

#line 1616
                    lN_1 = bg_0;

#line 1608
                }
                else
                {

#line 1608
                    lN_1 = lN_0;

#line 1608
                }

#line 1602
            }
            else
            {

#line 1602
                lN_1 = lN_0;

#line 1602
            }

#line 1619
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S378 = lSss_0 > 0.0010000000474974513f;

#line 1623
            float3 lNsss_0;

#line 1623
            if(_S378)
            {

#line 1623
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1623
            }
            else
            {

#line 1623
                lNsss_0 = lN_1;

#line 1623
            }
            float _S379 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1628
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1629
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1629
            }
            else
            {

#line 1629
                lN_2 = lN_1;

#line 1629
            }


            thread float3 lT_0;

#line 1632
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S380 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1634
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S380);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];

#line 1638
            float lEta_0;
            if(lOut_0)
            {

#line 1639
                lEta_0 = lIor_0;

#line 1639
            }
            else
            {

#line 1639
                lEta_0 = 1.0f / lIor_0;

#line 1639
            }
            float lFSel_0 = fresnelDielectric_0(_S380, lEta_0);

            thread Surface_0 lSurf_0;
            (&lSurf_0)->albedo_0 = lAlb_1;
            (&lSurf_0)->metallic_0 = lMetal_0;
            float _S381 = max(lRough_0 * lRough_0, 0.0010000000474974513f);

#line 1645
            (&lSurf_0)->alpha_1 = _S381;
            (&lSurf_0)->alphaX_0 = _S381;
            (&lSurf_0)->alphaY_0 = _S381;
            (&lSurf_0)->transmission_0 = lTrans_0;
            (&lSurf_0)->ior_0 = lIor_0;
            (&lSurf_0)->eta_1 = lEta_0;
            (&lSurf_0)->fSel_0 = lFSel_0;
            if(lOut_0)
            {

#line 1652
                pixelAspect_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1652
            }
            else
            {

#line 1652
                pixelAspect_0 = 0.0f;

#line 1652
            }

#line 1652
            (&lSurf_0)->coat_0 = pixelAspect_0;
            uint _S382 = lMi_0 + 16U;

#line 1653
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S382] * (&kernelContext_24)->materials_0[_S382], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S380, 1.5f);
            if(lOut_0)
            {

#line 1655
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1655
            }
            else
            {

#line 1655
                bg_0 = _S217;

#line 1655
            }

#line 1655
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S383 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S384 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S384 * _S384;
            if(_S383 > 0.0f)
            {

#line 1659
                float _S385 = sheenAlbedo_0(_S380, _S384, &kernelContext_24);

#line 1659
                sss_1 = _S383 * _S385;

#line 1659
            }
            else
            {

#line 1659
                sss_1 = 0.0f;

#line 1659
            }

#line 1659
            (&lSurf_0)->sheenP_0 = sss_1;

#line 1664
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S386 = lP_0 + lNout_0 * _S279;

#line 1665
            uint _S387 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1665
            li_0 = 0U;

#line 1665
            float3 lDirect_0 = _S217;

#line 1665
            float3 lSpec_2 = _S217;


            for(;;)
            {

#line 1668
                if(li_0 < _S282)
                {
                }
                else
                {

#line 1668
                    break;
                }
                uint o_10 = li_0 * 20U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1672
                    _S153 = true;

#line 1672
                }
                else
                {

#line 1672
                    _S153 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S387) == 0U;

#line 1672
                }

#line 1672
                if(_S153)
                {

#line 1672
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1673
                    lSpec_2 = lSpec_0;

#line 1668
                    continue;
                }

#line 1674
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1679
                    wi_1 = - normalize(vec_1);

#line 1679
                    dist_0 = 1.00000001504746622e+30f;

#line 1679
                    liRad_0 = col_1;

#line 1679
                }
                else
                {

#line 1687
                    float3 toL_3 = vec_1 - lP_0;
                    float _S388 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_5 = sqrt(_S388);
                    float3 wi_6 = toL_3 / float3(dist_5) ;
                    float3 liRad_2 = col_1 / float3(_S388) ;
                    uint _S389 = o_10 + 15U;

#line 1692
                    if((&kernelContext_24)->lights_0[_S389] != 0U)
                    {

#line 1692
                        float _S390 = iesFactor_0((&kernelContext_24)->lights_0[_S389] - 1U, - wi_6, &kernelContext_24);

#line 1692
                        wi_1 = liRad_2 * float3(_S390) ;

#line 1692
                    }
                    else
                    {

#line 1692
                        wi_1 = liRad_2;

#line 1692
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_6) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1697
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1694
                    }
                    else
                    {

#line 1694
                        liRad_0 = wi_1;

#line 1694
                    }

#line 1694
                    wi_1 = wi_6;

#line 1694
                    dist_0 = dist_5;

#line 1679
                }

#line 1701
                float c_3 = dot(lN_2, wi_1);
                if(_S378)
                {

#line 1702
                    float _S391 = 1.0f + _S379;

#line 1702
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S379) / (_S391 * _S391));

#line 1702
                }
                else
                {

#line 1702
                    lcWrap_0 = max(c_3, 0.0f);

#line 1702
                }
                bool _S392 = c_3 > 0.0f;

#line 1703
                if(_S392)
                {

#line 1703
                    _S154 = true;

#line 1703
                }
                else
                {

#line 1703
                    if(_S378)
                    {

#line 1703
                        _S154 = lcWrap_0 > 0.0f;

#line 1703
                    }
                    else
                    {

#line 1703
                        _S154 = false;

#line 1703
                    }

#line 1703
                }

#line 1703
                if(_S154)
                {

#line 1703
                    float _S393 = shadowTransmittance_0(_S386, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


                    if(_S378)
                    {

#line 1706
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1706
                    }
                    else
                    {

#line 1706
                        lLift_0 = 0.0f;

#line 1706
                    }

#line 1706
                    float dTr_0;
                    if(_S378)
                    {

#line 1707
                        dTr_0 = mix(_S393, max(_S393, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1707
                    }
                    else
                    {

#line 1707
                        dTr_0 = _S393;

#line 1707
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S217;
                    (&l_3)->specular_0 = _S217;
                    if(_S392)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1713
                        thread Surface_0 _S394 = lSurf_0;

#line 1713
                        Lobes_0 _S395 = evalLobes_0(&_S394, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S395;

#line 1711
                    }

#line 1716
                    if(_S378)
                    {

#line 1716
                        _S155 = lcWrap_0 > 0.0f;

#line 1716
                    }
                    else
                    {

#line 1716
                        _S155 = false;

#line 1716
                    }

#line 1716
                    if(_S155)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1716
                    }

#line 1722
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S393) ;

#line 1722
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1722
                    lSpec_1 = lSpec_3;

#line 1703
                }
                else
                {

#line 1703
                    lSpec_0 = lDirect_0;

#line 1703
                    lSpec_1 = lSpec_2;

#line 1703
                }

#line 1703
                lDirect_0 = lSpec_0;

#line 1703
                lSpec_0 = lSpec_1;

#line 1668
                li_0 = li_0 + 1U;

#line 1668
                lSpec_2 = lSpec_0;

#line 1668
            }

#line 1725
            if(_S320)
            {

#line 1725
                _S153 = true;

#line 1725
            }
            else
            {

#line 1725
                _S153 = hasSssVol_0;

#line 1725
            }

#line 1725
            if(_S153)
            {

#line 1725
                if(hasEnv_0)
                {

#line 1725
                    _S154 = true;

#line 1725
                }
                else
                {

#line 1725
                    _S154 = any(sky_0 > (float3(0.0f) ));

#line 1725
                }

#line 1725
            }
            else
            {

#line 1725
                _S154 = false;

#line 1725
            }

#line 1725
            if(_S154)
            {
                if(_S320)
                {

#line 1727
                    dist_0 = _S319;

#line 1727
                }
                else
                {

#line 1727
                    dist_0 = 0.75f;

#line 1727
                }

                if(hasEnv_0)
                {

#line 1729
                    float3 _S396 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1729
                    float3 _S397 = float3(0.5f)  * _S396;

#line 1729
                    float3 _S398 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1729
                    float3 _S399 = float3(0.25f) ;

#line 1729
                    float3 _S400 = _S397 + _S399 * _S398;

#line 1729
                    float3 _S401 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1729
                    wi_1 = _S400 + _S399 * _S401;

#line 1729
                }
                else
                {

#line 1729
                    wi_1 = sky_0;

#line 1729
                }

                if(hasEnv_0)
                {

#line 1731
                    float3 _S402 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1731
                    liRad_0 = _S402;

#line 1731
                }
                else
                {

#line 1731
                    liRad_0 = sky_0;

#line 1731
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S380) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S217, _S230);

                float3 _S403 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S320)
                {

#line 1736
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1736
                }
                else
                {

#line 1736
                    lSpec_0 = lSpec_2;

#line 1736
                }

#line 1736
                wi_1 = _S403;

#line 1725
            }
            else
            {

#line 1725
                wi_1 = _S217;

#line 1725
                lSpec_0 = lSpec_2;

#line 1725
            }

#line 1740
            float3 wL_0 = remain_1 * float3(opL_2) ;
            float3 directDiffuse_7 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_2)) ;

            if(!hasSssVol_0)
            {

#line 1747
                if(opL_2 >= 0.34999999403953552f)
                {

#line 1747
                    _S155 = true;

#line 1747
                }
                else
                {

#line 1747
                    _S155 = lVolDens_0 > 0.0f;

#line 1747
                }

#line 1747
            }
            else
            {

#line 1747
                _S155 = false;

#line 1747
            }

#line 1747
            bool promotedGuide_0;

#line 1747
            bool hasTexturedRM_1;

#line 1747
            if(_S155)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S378)
                {

#line 1750
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1750
                }
                else
                {

#line 1750
                    liRad_0 = lN_2;

#line 1750
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S336);
                *((&kernelContext_24)->albedoDepth_0+_S252) = compAlb_0.x;
                *((&kernelContext_24)->albedoDepth_0+_S253) = compAlb_0.y;
                *((&kernelContext_24)->albedoDepth_0+_S254) = compAlb_0.z;
                *((&kernelContext_24)->albedoDepth_0+_S255) = lDepth_0;
                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S257);
                uint _S404 = lInstIdx_0 + 1U;

#line 1757
                uint _S405 = lMatIdx_0 + 1U;

#line 1757
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S404, _S405, int(0), int(0)),_S257);
                if(fullGbuf_0)
                {
                    uint _S406 = 3U * pixel_2;

#line 1760
                    *((&kernelContext_24)->normalsOut_0+_S406) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S406 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S406 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S404;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S405;

#line 1758
                }

#line 1767
                if(lVolDens_0 > 0.0f)
                {

#line 1767
                    sssWrap_0 = lum_0(wL_0 / float3(max(opL_2, 0.0010000000474974513f)) );

#line 1767
                }
                else
                {

#line 1767
                    sssWrap_0 = lum_0(wL_0);

#line 1767
                }

#line 1767
                promotedGuide_0 = true;

#line 1767
                dist_0 = sssWrap_0;

#line 1767
                lcWrap_0 = lRough_0;

#line 1767
                lLift_0 = lMetal_0;

#line 1767
                hasTexturedRM_1 = true;

#line 1747
            }
            else
            {

#line 1747
                promotedGuide_0 = hasSssVol_0;

#line 1747
                dist_0 = cWrap_0;

#line 1747
                lcWrap_0 = visLit_1;

#line 1747
                lLift_0 = visTotal_1;

#line 1747
                hasTexturedRM_1 = hasTexturedRM_0;

#line 1747
            }

#line 1747
            bool _S407;

#line 1773
            if(lVolDens_0 > 0.0f)
            {

#line 1773
                _S407 = lOut_0;

#line 1773
            }
            else
            {

#line 1773
                _S407 = false;

#line 1773
            }

#line 1773
            bool _S408;

#line 1773
            if(_S407)
            {

#line 1773
                _S408 = opL_2 < 0.99500000476837158f;

#line 1773
            }
            else
            {

#line 1773
                _S408 = false;

#line 1773
            }

#line 1773
            bool inWater_2;

#line 1773
            if(_S408)
            {

                float3 _S409 = ((_S230 - lVolAbs_0) * _S340 + _S341) * float3(lVolDens_0) ;

#line 1776
                sli_0 = 0U;

                for(;;)
                {

#line 1778
                    if(sli_0 < _S282)
                    {
                    }
                    else
                    {

#line 1778
                        liRad_0 = _S217;

#line 1778
                        break;
                    }
                    uint so_1 = sli_0 * 20U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S410 = sWi_1.y;

#line 1784
                        if(_S410 > 0.0f)
                        {

#line 1784
                            float _S411 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1784
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S410 * _S411)) , _S217, float3(0.2800000011920929f) );

#line 1784
                        }
                        else
                        {

#line 1784
                            liRad_0 = _S217;

#line 1784
                        }

#line 1790
                        break;
                    }

#line 1778
                    sli_0 = sli_0 + 1U;

#line 1778
                }

#line 1793
                if(hasEnv_0)
                {

#line 1793
                    float3 _S412 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1793
                    ns_0 = _S412;

#line 1793
                }
                else
                {

#line 1793
                    ns_0 = sky_0;

#line 1793
                }

#line 1793
                float3 _S413 = lVolAbs_0 * (_S346 * ns_0 + liRad_0);

#line 1793
                inWater_2 = true;

#line 1793
                liRad_0 = _S413;

#line 1793
                lSpec_1 = _S409;

#line 1773
            }
            else
            {

#line 1773
                inWater_2 = inWater_1;

#line 1773
                liRad_0 = waterBodyColor_0;

#line 1773
                lSpec_1 = waterSigmaA_0;

#line 1773
            }

#line 1795
            if(opL_2 >= 0.99500000476837158f)
            {

#line 1795
                cWrap_0 = dist_0;

#line 1795
                visLit_1 = lcWrap_0;

#line 1795
                visTotal_1 = lLift_0;

#line 1795
                hasTexturedRM_0 = hasTexturedRM_1;

#line 1795
                directDiffuse_2 = directDiffuse_7;

#line 1795
                directDiffuse_1 = indirectDiffuse_4;

#line 1795
                specular_3 = specular_9;

#line 1795
                emission_3 = emission_5;
                break;
            }

#line 1796
            inWater_0 = inWater_2;

#line 1796
            waterBodyColor_0 = liRad_0;

#line 1796
            hasSssVol_0 = promotedGuide_0;

#line 1796
            waterSigmaA_0 = lSpec_1;

#line 1796
            cWrap_0 = dist_0;

#line 1796
            visLit_1 = lcWrap_0;

#line 1796
            visTotal_1 = lLift_0;

#line 1796
            hasTexturedRM_0 = hasTexturedRM_1;

#line 1796
            remain_0 = remain_3;

#line 1796
            directDiffuse_1 = indirectDiffuse_4;

#line 1796
            emission_3 = emission_5;

#line 1796
            directDiffuse_2 = directDiffuse_7;

#line 1796
            specular_3 = specular_9;

#line 1475
            uint _S358 = layer_1 + 1U;

#line 1475
            curOrg_0 = _S354;

#line 1475
            layer_1 = _S358;

#line 1475
            visRatio_0 = curT_0;

#line 1475
        }

#line 1425
    }
    else
    {

#line 1425
        cWrap_0 = 1.0f;

#line 1425
        visLit_1 = rough_1;

#line 1425
        visTotal_1 = metallic_2;

#line 1425
        hasTexturedRM_0 = _S234;

#line 1425
        emission_3 = emission_2;

#line 1425
    }

#line 1800
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S414 = 3U * pixel_2;

#line 1801
    *((&kernelContext_24)->beautyOut_0+_S414) = total_0.x;
    *((&kernelContext_24)->beautyOut_0+(_S414 + 1U)) = total_0.y;
    *((&kernelContext_24)->beautyOut_0+(_S414 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1804
        visRatio_0 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1804
    }
    else
    {

#line 1804
        visRatio_0 = 1.0f;

#line 1804
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_2, visRatio_0),_S257);
    (&kernelContext_24)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S257);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_3, packRoughMetal_0(visLit_1, visTotal_1, hasTexturedRM_0)),_S257);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S257);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1810
        writeLighting_0 = false;

#line 1810
    }

#line 1810
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1812
        thread array<SlotAccum_0, int(4)> _S415 = slots_2;

#line 1812
        thread array<float3, int(8)> _S416 = lightGroups_1;

#line 1812
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S415, slotMask_1, &_S416, &kernelContext_24);

#line 1810
    }

#line 1815
    return;
}

